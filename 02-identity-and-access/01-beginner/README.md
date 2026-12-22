# 01 — Beginner

Create identities, give them permissions, and see AWS refuse everything else. Then replace long-lived keys with roles and
temporary credentials, which is how AWS is used in professional teams.

## Learning objectives

By the end of this level you will be able to:

- Tell the root user, IAM users, groups, and roles apart, and choose the right one.
- Attach identity-based and resource-based policies, and explain the difference.
- Assume a role with the CLI and with boto3, and explain what STS returns.
- Explain why long-lived access keys are a risk, respond to a leaked one, and name the alternatives.

## Expected outcome

You can give a user access to one prefix of a bucket through a role, prove that everything else is denied, and explain
which policy made each decision.

## Prerequisites

[00 — Prerequisites](../00-prerequisites/README.md). This topic needs **AWS Emulator**: it checks permissions on every
call. The Moto fallback accepts them all by default. Start the emulator, source the profile, and create the lab:

```bash
source emulator/aws-emulator.sh
bash 02-identity-and-access/01-beginner/examples/setup-identity-lab.sh
```

## Estimated time

4–5 hours.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [Identities: root, users, groups, and roles](01-identities.md) | 45 min |
| 2 | [Policies: who can do what](02-policies.md) | 60 min |
| 3 | [Roles and temporary credentials](03-roles-and-temporary-credentials.md) | 60 min |
| 4 | [Why long-lived access keys are a risk](04-access-keys.md) | 45 min |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md). Delete the lab at the end with
[`examples/cleanup-identity-lab.sh`](examples/cleanup-identity-lab.sh).

Outputs in this topic come from AWS Emulator 1.0.1358 with AWS CLI 2.44 and boto3 1.45. IAM and STS are free on real AWS.
