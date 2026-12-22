---
status: accepted
date: 2026-12-22
decision-makers: LeLe maintainer
---

# 0001 — Topics, levels per topic, and the shared emulator profiles

## Context and Problem Statement

`lele-aws` must teach AWS from the first CLI call to production concerns, with levels `00`–`05` applied per topic
([lele-playground ADR-0005](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0005-learning-content-structure.md)).
AWS has more than 200 services, so the repository needs a small, ordered set of topics that match how a developer meets AWS
at work and in interviews. Every lesson also needs the same emulator setup, which should not be repeated in each lesson.

## Decision Drivers

- Realistic scope for one maintainer: core services only.
- Each topic builds on the previous one.
- Interview relevance: IAM, networking, storage, and serverless design come up most.
- No duplicated setup across lessons.

## Considered Options

1. Six topics, the first five in the first milestone, and a shared `emulator/` folder at the root.
2. One topic per service (S3, IAM, Lambda, and so on).
3. Fold networking into foundations, and put emulator setup in `01-cloud-foundations/00-prerequisites`.

## Decision Outcome

Chosen option: **1**.

| Topic | First milestone | Later |
| --- | --- | --- |
| `01-cloud-foundations` | `00`–`02` | `03` real AWS sandbox account, budgets, CloudFormation intro; `04` multi-account |
| `02-identity-and-access` | `00`–`02` | `03` Access Analyzer and CloudTrail; `04` permission boundaries, SCPs, cross-account |
| `03-storage-and-databases` | `00`–`02` | `03` RDS PostgreSQL on real AWS; `04` data modelling trade-offs |
| `04-networking` | `00`–`02` | `03` NAT and its cost, load balancers, Route 53; `04` multi-VPC |
| `05-serverless-and-messaging` | `00`–`02` and the guided project | `03` idempotency, retries, observability; `04` event-driven trade-offs; `05` the guided project on real AWS |
| `06-containers-on-aws` | none | `03` ECR, ECS on Fargate, EKS overview; `05` the LeLe Shop catalog on ECS and RDS |

- **Security is taught in every level** (no long-lived keys, least-privilege roles, encryption by default), not in a separate topic.
- **`emulator/` is the one addition to the layout convention.** It holds one profile per emulator, the compatibility check,
  and pinned Python packages. Lessons source a profile instead of repeating setup.
- **Topic folders are created with their README outline** in phase 0; level folders only when their first lesson is written.
  `06-containers-on-aws` gets its folder with its first lesson.

### Consequences

- Good, because the first milestone covers what most AWS interviews ask about, in five topics.
- Good, because a change of emulator touches `emulator/` only.
- Bad, because many services (Kinesis, Step Functions, RDS details) wait for later levels or other repositories.
