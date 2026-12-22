# 05 — Serverless and messaging

Run code without servers and connect services with events: Lambda, SQS, SNS, EventBridge, and API Gateway. The topic
ends with the guided project, the media pipeline of the LeLe Shop, which uses everything from topics `01` to `05`.

## Levels

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| [00 — Prerequisites](00-prerequisites/README.md) | Check that you are ready | under 1 h |
| [01 — Beginner](01-beginner/README.md) | Write and deploy Python Lambda functions, read their logs, and use SQS queues | 4–5 h |
| [02 — Intermediate](02-intermediate/README.md) | Trigger functions from S3 and SQS, fan out with SNS, route events with EventBridge, expose a function with API Gateway, and build the [guided project](02-intermediate/guided-project/README.md) | 10–12 h |
| [Interview preparation](interview/README.md) | Answer common interview questions about serverless and event-driven design | 1–2 h |

Levels `03-advanced` (idempotency, retries, dead-letter queues in depth, observability), `04-expert` (event-driven
architecture trade-offs), and `05-real-world-projects` (the media pipeline on real AWS, with cost notes) are planned after
the first milestone.

## How to work through this topic

1. Finish topics [`01`](../01-cloud-foundations/README.md) to [`03`](../03-storage-and-databases/README.md) first. From
   [`04-networking`](../04-networking/README.md) you need only one design decision.
2. Use **AWS Emulator**. It really runs your functions, delivers events, waits between retries, and checks permissions.
3. For each lesson, ask two questions: "Who calls whom, and where is the permission?" and "What happens if this fails?"
4. Build the [guided project](02-intermediate/guided-project/README.md) step by step, and read its
   [engineering decisions](02-intermediate/guided-project/engineering-decisions.md) at the end.
5. Finish with the [thumbnails challenge](02-intermediate/challenges/01-thumbnails.md) and the
   [interview questions](interview/README.md).

Every script in the `examples/` folders, and the guided project from deployment to cleanup, run against AWS Emulator in
CI on each change.
