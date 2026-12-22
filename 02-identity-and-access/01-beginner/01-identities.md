# Identities: root, users, groups, and roles

Every AWS call is made by **someone**. AWS calls that someone a **principal**, and IAM (Identity and Access Management) is
where principals are defined. The first question about any permission problem is therefore: who is calling?

## Learning objectives

- Tell the root user, IAM users, groups, and roles apart.
- Choose between a user and a role.
- Find out which identity a command uses.

## Explanation

| Identity | Credentials | Use it for |
| --- | --- | --- |
| **Root user** | The e-mail and password that opened the account | Almost nothing. It can do everything, and identity policies cannot limit it. Protect it with MFA and create no access keys for it |
| **IAM user** | Long-lived: a password, access keys | A last resort, when nothing below works |
| **IAM group** | None: a group cannot sign in or call AWS | Giving the same permissions to several users |
| **IAM role** | Temporary, issued by STS for each session | People, applications, and AWS services: the default choice |

```mermaid
flowchart LR
  person["Person"] -->|"signs in"| role
  lambda["Lambda function"] -->|"runs as"| role
  ci["CI pipeline"] -->|"OIDC token"| role
  role["IAM role<br/>permissions, no password"] -->|"temporary credentials"| aws["AWS APIs"]
```

Think of a user as **a person's badge** and of a role as **a uniform**: anybody who is authorized can put it on, it gives
the permissions of the job, and it comes off at the end of the session.

A role has two kinds of policy, which people often confuse:

- The **trust policy** says **who may use** the role.
- The **permissions policies** say **what the role may do**.

IAM is a global service: identities have no region in their ARN. On real AWS a change can take a few seconds to
reach every region, so a call right after a change may still fail. On the emulator it applies at once.

## Example

The script is [`examples/identities.sh`](examples/identities.sh). It creates a user, puts them in a group, and creates a
role that only the Lambda service may use:

```bash
aws iam create-user --user-name bruno --query User.Arn --output text
aws iam create-group --group-name lele-developers --query Group.Arn --output text
aws iam add-user-to-group --user-name bruno --group-name lele-developers
aws iam list-groups-for-user --user-name bruno --query "Groups[].GroupName" --output text
aws iam create-role --role-name lele-thumbnailer \
  --assume-role-policy-document '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"lambda.amazonaws.com"},"Action":"sts:AssumeRole"}]}' \
  --query Role.Arn --output text
```

```text
arn:aws:iam::000000000000:user/bruno
arn:aws:iam::000000000000:group/lele-developers
lele-developers
arn:aws:iam::000000000000:role/lele-thumbnailer
```

The setup script also created a user, `ana`, and a CLI profile with the same name. Ask AWS who you are, twice:

```bash
aws sts get-caller-identity --query Arn --output text
aws sts get-caller-identity --profile ana --query Arn --output text
```

```text
arn:aws:iam::000000000000:user/emulator
arn:aws:iam::000000000000:user/ana
```

`user/emulator` is the emulator's administrator, and it is what your commands use by default. `--profile ana` runs one
command as Ana. `get-caller-identity` is the one call that needs no permission, so it always answers. Use it first when
something is denied.

## Common mistakes

- **Working as root.** Create an administrator identity on day one and put the root credentials away.
- **Sharing one user between people.** Nobody can tell later who did what. One identity per person.
- **Naming a group as a `Principal`.** Groups are not principals. Name a role or a user.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--identities).

## Further reading

- [IAM identities](https://docs.aws.amazon.com/IAM/latest/UserGuide/id.html)
- [Root user best practices](https://docs.aws.amazon.com/IAM/latest/UserGuide/root-user-best-practices.html)
