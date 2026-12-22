# 02 — Identity and access

Control who can do what in AWS: users, roles, policies, and temporary credentials, then keys and secrets.
This is the topic interviews test most, and the one emulators check least, so every lesson explains what real AWS would do.

## Levels

Lessons are being written. This outline lists what each level will contain
([ADR-0011](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0011-repository-creation-and-work-in-progress-limit.md)).

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| 00 — Prerequisites | Link to `01-cloud-foundations`; read a JSON policy document | under 1 h |
| 01 — Beginner | Create users, groups, roles, and policies, and use temporary credentials from STS | 4–5 h |
| 02 — Intermediate | Apply least privilege, explain policy evaluation, and protect data with KMS, Secrets Manager, and Parameter Store | 5–6 h |
| Interview preparation | Answer common interview questions about IAM and secrets | 1–2 h |

Levels `03-advanced` (IAM Access Analyzer and CloudTrail on real AWS) and `04-expert` (permission boundaries,
service control policies, cross-account access) are planned after the first milestone.

## Planned lessons

### 00 — Prerequisites

1. JSON for policies: documents, statements, and conditions.

### 01 — Beginner

1. Identities in AWS: the root user, IAM users, groups, and roles.
2. Policies: identity-based and resource-based, managed and inline.
3. Roles and STS: assume a role and use temporary credentials.
4. Why long-lived access keys are a risk, and what to use instead.

### 02 — Intermediate

1. Least privilege in practice: start from nothing and add only what fails.
2. Policy evaluation logic: explicit deny, allow, and the implicit deny, with `simulate-custom-policy`.
3. KMS: keys, encryption, and envelope encryption.
4. Secrets Manager and Parameter Store: where each fits.

Challenge: give a Lambda function exactly the permissions it needs to read one secret and write to one table, and prove
that every other action is denied.
