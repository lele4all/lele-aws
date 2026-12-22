---
status: accepted
date: 2026-12-22
decision-makers: LeLe maintainer
---

# 0004 — Guided project: the LeLe Shop media pipeline

## Context and Problem Statement

The first milestone needs one guided project that uses every topic and gives a portfolio result. LeLe uses one e-commerce
domain, the LeLe Shop. The catalog service from `lele-docker` already exists, but deploying it on AWS needs ECS and RDS,
which cannot run on an emulator and cost money on AWS.

## Decision Drivers

- Teach AWS services, not application code.
- Zero cost: everything runs on the emulator and in CI.
- Show senior signals: event-driven design, least privilege, failure handling, automated tests.

## Considered Options

1. A new media pipeline for the LeLe Shop: S3 upload, Lambda, DynamoDB, API Gateway, dead-letter queue.
2. The catalog service on ECS with RDS.
3. A command-line tool that manages S3 and DynamoDB, without Lambda.

## Decision Outcome

Chosen option: **1**.

- **Flow:** an image uploaded to an S3 bucket triggers a Python Lambda function, which stores the image metadata in a
  DynamoDB table. A second function, behind an API Gateway route, returns a product's media. Failed events go to an SQS
  dead-letter queue.
- **Every topic is used:** CLI and tagging (01), execution roles with least privilege (02), S3 and DynamoDB (03), the
  network design written as a decision for real AWS (04), and Lambda, events, and API Gateway (05).
- **Location:** `05-serverless-and-messaging/02-intermediate/guided-project/`, with pytest tests for the handlers, a deploy
  script, an end-to-end test, a cleanup script, Engineering Decisions, C4 diagrams in Mermaid, and Interview Talking Points.
- **Python and boto3**, the same language as the catalog service
  ([lele-docker ADR-0004](https://github.com/lele4all/lele-docker/blob/main/docs/adr/0004-guided-project-application-stack.md)).
- A challenge follows: generate a thumbnail and publish a `ProductMediaAdded` event to SNS.
- The same pipeline on real AWS is the level `05` project, and the catalog service on ECS is a later `06-containers-on-aws` project.

### Consequences

- Good, because the project runs for free in CI and on a laptop, and its main flow passed the phase 0 check on AWS Emulator.
- Good, because it becomes the LeLe Shop media bounded context for the integrated project.
- Bad, because the catalog service is not deployed to AWS in the first milestone. That is planned for `06-containers-on-aws`.
