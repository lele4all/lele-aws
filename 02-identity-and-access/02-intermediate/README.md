# 02 — Intermediate

Write policies that give exactly what a job needs, predict what AWS will decide, and protect data with encryption keys and
managed secrets.

## Learning objectives

By the end of this level you will be able to:

- Build a least-privilege policy step by step from `AccessDenied` errors, and prove what it refuses.
- Explain how AWS combines several policies into one decision, and simulate it before you deploy.
- Encrypt data with KMS, and explain envelope encryption and encryption context.
- Choose between Secrets Manager and Parameter Store, and read a secret from code safely.

## Expected outcome

You can take an application, list the calls it makes, and give it a role that allows those calls and nothing else, with its
secrets out of the code.

## Prerequisites

[01 — Beginner](../01-beginner/README.md). This level needs **AWS Emulator**, because Moto does not check permissions by
default. Start the emulator, source the profile, and create the lab:

```bash
source emulator/aws-emulator.sh
bash 02-identity-and-access/02-intermediate/examples/setup-role-lab.sh
```

Lesson 3 uses the `cryptography` package. Run `pip install -r emulator/requirements.txt` again inside your virtual
environment to get it.

## Estimated time

5–6 hours, plus 1–2 hours for the challenge.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [Least privilege in practice](01-least-privilege.md) | 60 min |
| 2 | [How AWS decides: policy evaluation](02-policy-evaluation.md) | 60 min |
| 3 | [KMS and envelope encryption](03-kms-and-envelope-encryption.md) | 75 min |
| 4 | [Secrets Manager and Parameter Store](04-secrets-and-parameters.md) | 60 min |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md).

## Challenge

[Order recorder](challenges/01-order-recorder.md): give a Lambda function exactly the permissions it needs, and prove that
everything else is denied.

Delete the lab at the end with [`examples/cleanup-role-lab.sh`](examples/cleanup-role-lab.sh).

> **Costs on real AWS.** Everything here is free on the emulator. On a real account (us-east-1 list prices in USD, checked
> December 2026), a customer managed KMS key costs 1.00 per month and a secret 0.40 per month, from the moment they exist.
> IAM and standard parameters are free.
