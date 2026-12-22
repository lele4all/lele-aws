# 02 — Intermediate

Connect services with events, put an API in front of a function, and build the first real feature of the LeLe Shop on AWS.

## Learning objectives

By the end of this level you will be able to:

- Run functions from S3 events and SQS messages, and give each side the permission it needs.
- Deliver one event to several consumers with SNS, and route events by their content with EventBridge.
- Expose a function through API Gateway, and debug a 403, a 500, and a 502.
- Decide what happens to an event that fails, and bring it back after the fix.

## Expected outcome

The [guided project](guided-project/README.md) runs on your computer: you upload a photo, and an API returns it with its
metadata. You can explain every permission in it, and what happens when each part fails.

## Prerequisites

[01 — Beginner](../01-beginner/README.md). Start AWS Emulator, source the profile, and create the role that the lesson
functions share:

```bash
source emulator/aws-emulator.sh
bash 05-serverless-and-messaging/02-intermediate/examples/setup-events-lab.sh
```

The lessons share one role to keep the scripts short. The guided project gives each function its own.

## Estimated time

10–12 hours: 5 for the lessons, 4–5 for the guided project, and 1–2 for the challenge.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [Event sources: S3 and SQS](01-event-sources.md) | 75 min |
| 2 | [SNS topics and fan-out](02-sns-fan-out.md) | 45 min |
| 3 | [EventBridge rules](03-eventbridge-rules.md) | 60 min |
| 4 | [API Gateway](04-api-gateway.md) | 60 min |
| 5 | [When events fail](05-when-events-fail.md) | 60 min |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md).

## Guided project

[The LeLe Shop media pipeline](guided-project/README.md): S3, Lambda, DynamoDB, API Gateway, and a queue for failures,
with unit tests, an end-to-end test, and a decision record that you can show in an interview.

## Challenge

[Thumbnails](challenges/01-thumbnails.md): add a second function to the pipeline that reacts to an event of the first. A
checker script tests your solution.

Delete the lab of the lessons with [`examples/cleanup-events-lab.sh`](examples/cleanup-events-lab.sh).

> **Costs on real AWS.** Everything here is free on the emulator. Prices in the lessons are us-east-1 list prices in USD, checked in December 2026.
