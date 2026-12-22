# Guided project — The LeLe Shop media pipeline

Sellers upload product photos, and the shop shows them. You build the part in between: from a file in S3 to an answer of
an API, with nothing running while nobody uploads.

## What you will build

```mermaid
flowchart LR
  seller(["Seller"]) -->|upload| s3[("S3 bucket<br/>products/...")]
  s3 -->|"object created"| record["Lambda<br/>record-media"]
  record -->|"first bytes"| s3
  record -->|metadata| table[("DynamoDB<br/>lele-shop-media")]
  record -.->|"after the retries"| failures[("SQS<br/>failures")]
  shop(["Shop page"]) -->|"GET /products/p01/media"| api["API Gateway"]
  api --> list["Lambda<br/>list-media"]
  list -->|query| table
  shop -->|"presigned link"| s3
```

| Topic | Where you use it |
| --- | --- |
| [`01-cloud-foundations`](../../../01-cloud-foundations/README.md) | The CLI, tags, and finding what is left after a cleanup |
| [`02-identity-and-access`](../../../02-identity-and-access/README.md) | One role for each function, with least privilege |
| [`03-storage-and-databases`](../../../03-storage-and-databases/README.md) | Key design, conditional writes, and presigned URLs |
| [`04-networking`](../../../04-networking/README.md) | The decision not to put the functions into a VPC |
| `05-serverless-and-messaging` | Everything else |

## Learning objectives

- Build an event-driven feature in steps, and test each step before the next.
- Handle duplicates, events in the wrong order, and files that are not what they say.
- Test a cloud application at two levels: handlers in memory, and the deployed system from outside.
- Explain the design, its cost, and its limits, as you would in an interview.

## Prerequisites

The five lessons of [02 — Intermediate](../README.md). From the repository root, with AWS Emulator running and your
virtual environment active:

```bash
source emulator/aws-emulator.sh
pip install -r 05-serverless-and-messaging/02-intermediate/guided-project/requirements-dev.txt
cd 05-serverless-and-messaging/02-intermediate/guided-project
```

All commands of the project run from this folder.

## Estimated time

4–5 hours. Read the code of each step before you run it, and answer the questions.

## Steps

| # | Step | Time |
| --- | --- | --- |
| 1 | [Storage](steps/1-storage.md): the bucket, the table, and the key design | 40 min |
| 2 | [Record each photo](steps/2-record-media.md): the function, its role, and the trigger | 75 min |
| 3 | [The API](steps/3-media-api.md): list a product's photos with links | 45 min |
| 4 | [Failures](steps/4-failures.md): break it, find out why, and replay | 45 min |
| 5 | [Test and review](steps/5-test-and-review.md): tests at two levels, cost, and a design review | 60 min |

Then read the [engineering decisions](engineering-decisions.md), with diagrams and interview talking points.

## In a hurry

```bash
RETRIES=0 bash deploy.sh
python3 end_to_end.py
bash cleanup.sh
```

## Files

| Path | What it is |
| --- | --- |
| [`functions/`](functions) | The two handlers |
| [`policies/`](policies) | Every permission and configuration, as JSON files that you can review |
| [`deploy/`](deploy), [`deploy.sh`](deploy.sh), [`cleanup.sh`](cleanup.sh) | One script for each step, all steps, and the way back |
| [`tests/`](tests) | Unit tests of the handlers |
| [`end_to_end.py`](end_to_end.py) | A test of the deployed pipeline |
| [`replay_failures.py`](replay_failures.py) | Lists failed events, and sends them again |

> **Costs on real AWS.** The project runs only on the emulator, and costs nothing. Step 5 estimates its price on AWS. Running it there, with cost controls, is planned for level `05-real-world-projects`.
