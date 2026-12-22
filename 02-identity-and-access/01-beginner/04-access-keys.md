# Why long-lived access keys are a risk

An access key is a user name and password for the API that never expires. It works from anywhere in the world until someone
deletes it. Leaked keys are one of the most common ways into AWS accounts, and the fix is mostly to stop creating them.

## Learning objectives

- Explain why a long-lived key is more dangerous than temporary credentials.
- Respond to a leaked key in the right order.
- Name what to use instead for people, applications, and pipelines.

## Explanation

| | Access key of a user | Temporary credentials of a role |
| --- | --- | --- |
| Expires | Never | After 15 minutes to 12 hours |
| Where it lives | Files, laptops, CI settings, chat messages | In memory or a local cache |
| If it leaks | It works until someone notices | It works until it expires |
| Rotation | By hand, on every machine that has a copy | Automatic |

You can recognize them: long-lived key IDs on real AWS start with `AKIA`, temporary ones with `ASIA`. A key ID in a log is
not a disaster. The secret next to it is.

What to use instead:

| Who needs access | Use |
| --- | --- |
| A person, in a company | IAM Identity Center: single sign-on, one role per account (`aws sso login`) |
| A person, in their own account | `aws login`: temporary CLI credentials from a console sign-in |
| Code on Lambda, ECS, EKS, or EC2 | The role attached to the function, task, pod, or instance |
| GitHub Actions and other pipelines | OIDC federation: the pipeline exchanges its own token for a role session |
| A server outside AWS | IAM Roles Anywhere, with certificates |

If a key really is the only option, give its user the smallest possible policy, keep one key per use, and check
regularly when it was last used.

**When a key leaks**, for example in a public commit:

1. **Deactivate it now.** Do not wait to understand what happened.
2. **Look at what it did**, in every region, with CloudTrail: new users, new keys, instances you did not start.
3. **Remove what the attacker created**, then delete the key.
4. **Replace the key with a role**, so there is nothing to leak next time.

Deleting the commit does not help: the key has already been copied. Credentials that were exposed must be revoked.

## Example

The script is [`examples/access-keys.sh`](examples/access-keys.sh). Find Ana's key and see where it was last used:

```bash
aws iam list-access-keys --user-name ana --query "AccessKeyMetadata[].[Status, CreateDate]" --output text
key_id=$(aws iam list-access-keys --user-name ana --query "AccessKeyMetadata[0].AccessKeyId" --output text)
aws iam get-access-key-last-used --access-key-id "$key_id" --query "AccessKeyLastUsed.[ServiceName, Region]" --output text
```

```text
Active  2026-12-22T17:36:14.141000+00:00
sts us-east-1
```

Now practise the first response. Deactivating stops the key and can be undone, so you can act before you are sure:

```bash
aws iam update-access-key --user-name ana --access-key-id "$key_id" --status Inactive
aws sts get-caller-identity --profile ana || echo "exit code: $?"
aws iam update-access-key --user-name ana --access-key-id "$key_id" --status Active
aws sts get-caller-identity --profile ana --query Arn --output text
```

```text
aws: [ERROR]: An error occurred (InvalidClientTokenId) when calling the GetCallerIdentity operation: The security token included in the request is invalid.
exit code: 254
arn:aws:iam::000000000000:user/ana
```

Even `get-caller-identity`, which needs no permission, fails: AWS no longer knows who is calling. That is the difference
between `InvalidClientTokenId` (bad credentials) and `AccessDenied` (good credentials, missing permission).

One warning for real incidents: deactivating a user's key does **not** end role sessions that were started with it. They
stay valid until they expire, or until you revoke the role's active sessions.

## Common mistakes

- **Deleting the key first.** If it was the wrong key, production is down and you cannot undo it. Deactivate, check, delete.
- **Creating access keys for the root user.** Never. Identity policies cannot limit them.
- **Putting keys in environment files "just for now".** Use a profile and a role from the first day.

## Exercise

Do [exercise 4](exercises/README.md#exercise-4--access-keys).

## Further reading

- [Alternatives to long-term access keys](https://docs.aws.amazon.com/IAM/latest/UserGuide/security-creds-programmatic-access.html)
- [Sign in to the CLI with console credentials](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sign-in.html)
- [Security best practices in IAM](https://docs.aws.amazon.com/IAM/latest/UserGuide/best-practices.html)
