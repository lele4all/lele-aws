# 05 — Serverless and messaging

Run code without servers and connect services with events: Lambda, SQS, SNS, EventBridge, and API Gateway.
The topic ends with the guided project, the LeLe Shop media pipeline.

## Levels

Lessons are being written. This outline lists what each level will contain
([ADR-0011](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0011-repository-creation-and-work-in-progress-limit.md)).

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| 00 — Prerequisites | Link to topics `01` to `03` | under 1 h |
| 01 — Beginner | Write and deploy Python Lambda functions, read their logs, and use SQS queues | 4–5 h |
| 02 — Intermediate | Trigger functions from S3 and SQS, fan out with SNS, route events with EventBridge, expose a function with API Gateway, and build the guided project | 10–12 h |
| Interview preparation | Answer common interview questions about serverless and event-driven design | 1–2 h |

Levels `03-advanced` (idempotency, retries, dead-letter queues in depth, observability), `04-expert` (event-driven
architecture trade-offs), and `05-real-world-projects` (the media pipeline on real AWS, with cost notes) are planned after
the first milestone.

## Planned lessons

### 01 — Beginner

1. What serverless means, and when it is the wrong choice.
2. Your first Lambda function in Python: package, execution role, invoke.
3. Logs and errors in CloudWatch Logs.
4. SQS queues: send, receive, delete, and visibility timeout.

### 02 — Intermediate

1. Event sources: S3 notifications and SQS triggers, and the permissions each needs.
2. SNS topics and fan-out to queues.
3. EventBridge rules and event patterns.
4. API Gateway: a REST route in front of a function.
5. Dead-letter queues: where failed events go.

Guided project ([ADR-0004](../docs/adr/0004-guided-project-media-pipeline.md)): the LeLe Shop media pipeline. An image
uploaded to S3 triggers a function that records its metadata in DynamoDB, and an API returns a product's media.
Challenge: generate a thumbnail and publish a `ProductMediaAdded` event.
