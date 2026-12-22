# 02 — Identity and access

Control who can do what in AWS: users, roles, policies, and temporary credentials, then keys and secrets.
This is the topic interviews test most. AWS Emulator checks permissions on every call, so you will see real denials, and the
lessons say where real AWS is stricter.

## Levels

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| [00 — Prerequisites](00-prerequisites/README.md) | Read a JSON policy document and check it | under 1 h |
| [01 — Beginner](01-beginner/README.md) | Create users, groups, roles, and policies, and use temporary credentials from STS | 4–5 h |
| [02 — Intermediate](02-intermediate/README.md) | Apply least privilege, explain policy evaluation, and protect data with KMS, Secrets Manager, and Parameter Store | 5–6 h |
| [Interview preparation](interview/README.md) | Answer common interview questions about IAM, encryption, and secrets | 1–2 h |

Levels `03-advanced` (IAM Access Analyzer and CloudTrail on real AWS) and `04-expert` (permission boundaries,
service control policies, cross-account access) are planned after the first milestone.

## How to work through this topic

1. Finish [`01-cloud-foundations`](../01-cloud-foundations/README.md) first.
2. Use **AWS Emulator**. The Moto fallback does not check permissions by default, so denials would not appear.
3. Each level has a setup script that creates its lab, and a cleanup script that removes it.
4. Finish level 02 with the [order recorder challenge](02-intermediate/challenges/01-order-recorder.md), then try the
   [interview questions](interview/README.md) out loud.

Every script in the `examples/` folders runs against AWS Emulator in CI on each change.
