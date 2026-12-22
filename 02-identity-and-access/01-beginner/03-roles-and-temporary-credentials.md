# Roles and temporary credentials

A role has permissions but no password and no keys. To use one, you **assume** it: AWS STS (Security Token Service) checks
that you are trusted and hands you credentials that expire. This is the most important mechanism in AWS security.

## Learning objectives

- Write a trust policy that names who may assume a role.
- Assume a role with the CLI, with a profile, and with boto3.
- Explain the three parts of temporary credentials and what happens when they expire.

## Explanation

```mermaid
sequenceDiagram
  participant A as Ana
  participant S as STS
  participant B as S3
  A->>S: AssumeRole lele-catalog-reader, signed with Ana's key
  S->>S: does the trust policy allow Ana?
  S-->>A: key ID, secret key, session token, expiration
  A->>B: GetObject, signed with the temporary credentials
  B->>B: does the role's permissions policy allow it?
  B-->>A: product 01
```

Two checks, two policies: the **trust policy** when you assume the role, and the **permissions policy** on every call after
that. During the session you have **only** the role's permissions, not yours plus the role's.

Temporary credentials have the two familiar parts, plus a **session token** that every request must include. They last one
hour by default. You can ask for 15 minutes up to the role's maximum, which is between 1 and 12 hours. When they expire,
calls fail with `ExpiredToken`, and you assume the role again.

The trust policy, [`trust-ana.json`](examples/policies/trust-ana.json), names one user:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": { "AWS": "arn:aws:iam::000000000000:user/ana" },
      "Action": "sts:AssumeRole"
    }
  ]
}
```

> **What the emulator does differently.** You will often see `"AWS": "arn:aws:iam::<account>:root"` in a trust policy. It
> does not mean the root user. It means "this account decides": on real AWS, a user then **also** needs an identity-based
> policy that allows `sts:AssumeRole` on the role. AWS Emulator skips that second check and lets every user of the account
> in. Name the exact user or role, as here, and both behave the same.

## Example

The script is [`examples/assume-role.sh`](examples/assume-role.sh). Create the role with both policies, then assume it as Ana:

```bash
aws iam create-role --role-name lele-catalog-reader \
  --assume-role-policy-document file://trust-ana.json --query Role.Arn --output text
aws iam put-role-policy --role-name lele-catalog-reader --policy-name read-products \
  --policy-document file://read-products.json
aws sts assume-role --role-arn arn:aws:iam::000000000000:role/lele-catalog-reader \
  --role-session-name ana-laptop --duration-seconds 900 --profile ana \
  --query "{Role: AssumedRoleUser.Arn, KeyId: Credentials.AccessKeyId, Expires: Credentials.Expiration}"
```

```text
arn:aws:iam::000000000000:role/lele-catalog-reader
{
    "Role": "arn:aws:sts::000000000000:assumed-role/lele-catalog-reader/ana-laptop",
    "KeyId": "EMULATORASPATONJLW7E",
    "Expires": "2026-12-22T17:51:30+00:00"
}
```

The **session name** is part of the ARN and of every log entry, so choose one that says who is behind the role.

Copying credentials around by hand is tedious. A profile does it for you: the CLI assumes the role, caches the credentials,
and renews them when they expire:

```bash
aws configure set role_arn arn:aws:iam::000000000000:role/lele-catalog-reader --profile catalog-reader
aws configure set source_profile ana --profile catalog-reader
aws configure set role_session_name "ana-$(date +%s)" --profile catalog-reader
aws sts get-caller-identity --profile catalog-reader --query Arn --output text
aws s3 cp s3://lele-shop-assets/products/p01.txt - --profile catalog-reader
```

```text
arn:aws:sts::000000000000:assumed-role/lele-catalog-reader/ana-1797961320
product 01
```

Without the role, Ana still has nothing. And the trust policy names only her, so even the administrator is refused:

```bash
aws s3api get-object --bucket lele-shop-assets --key products/p01.txt /dev/null --profile ana || echo "exit code: $?"
aws sts assume-role --role-arn arn:aws:iam::000000000000:role/lele-catalog-reader \
  --role-session-name admin || echo "exit code: $?"
```

```text
aws: [ERROR]: An error occurred (AccessDenied) when calling the GetObject operation: User: arn:aws:iam::000000000000:user/ana is not authorized to perform: s3:GetObject on resource: "arn:aws:s3:::lele-shop-assets/products/p01.txt" because no identity-based policy allows the s3:GetObject action
exit code: 254
aws: [ERROR]: An error occurred (AccessDenied) when calling the AssumeRole operation: User: arn:aws:iam::000000000000:user/emulator is not authorized to perform: sts:AssumeRole on resource: arn:aws:iam::000000000000:role/lele-catalog-reader
exit code: 254
```

In Python, [`examples/assume_role.py`](examples/assume_role.py) does the same steps. The part that matters:

```python
answer = ana.client("sts").assume_role(RoleArn=role_arn, RoleSessionName="ana-script", DurationSeconds=900)
credentials = answer["Credentials"]

s3 = boto3.client(
    "s3",
    aws_access_key_id=credentials["AccessKeyId"],
    aws_secret_access_key=credentials["SecretAccessKey"],
    aws_session_token=credentials["SessionToken"],
)
```

```text
Session: arn:aws:sts::000000000000:assumed-role/lele-catalog-reader-py/ana-script
Fields: ["AccessKeyId", "Expiration", "SecretAccessKey", "SessionToken"]
Read: product 01
Write: AccessDenied
```

You rarely write this. Code that runs on Lambda, ECS, or EC2 gets a role from AWS, and boto3 finds and renews its temporary
credentials by itself.

## Common mistakes

- **Forgetting the session token.** The key and the secret alone are rejected.
- **Changing the permissions policy when the trust policy is the problem.** If the error names `sts:AssumeRole`, look at the
  trust policy first.
- **Stale cached credentials.** The CLI caches role sessions in `~/.aws/cli/cache/`. If you delete and recreate a role, or
  restart the emulator, the cached session is no longer valid. A new session name, as in the script, avoids it.

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--roles-and-temporary-credentials).

## Further reading

- [IAM roles](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles.html)
- [Use a role in the AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-role.html)
- [How to use trust policies with IAM roles](https://aws.amazon.com/blogs/security/how-to-use-trust-policies-with-iam-roles/)
