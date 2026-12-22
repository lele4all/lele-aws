# 01 — Beginner

Write your first Lambda functions, find out why one failed, and put work into a queue.

## Learning objectives

By the end of this level you will be able to:

- Say what serverless takes off your hands, what it does not, and when it costs more than a server.
- Package, create, invoke, and update a Python function with its own role.
- Find an error in CloudWatch Logs, and explain why the call that failed returned status 200.
- Send, receive, and delete messages, and explain the visibility timeout.

## Expected outcome

You have a function that calculates an order's total, and a worker that processes a queue without losing a message.

## Prerequisites

[00 — Prerequisites](../00-prerequisites/README.md). Start AWS Emulator, source the profile, and create the role for the
functions:

```bash
source emulator/aws-emulator.sh
bash 05-serverless-and-messaging/01-beginner/examples/setup-function-lab.sh
```

## Estimated time

4–5 hours.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [What serverless means](01-what-serverless-means.md) | 45 min |
| 2 | [Your first Lambda function](02-your-first-function.md) | 75 min |
| 3 | [Logs and errors](03-logs-and-errors.md) | 60 min |
| 4 | [SQS queues](04-sqs-queues.md) | 75 min |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md).

Delete the lab at the end with [`examples/cleanup-function-lab.sh`](examples/cleanup-function-lab.sh).

> **Costs on real AWS.** Everything here is free on the emulator. Prices in the lessons are us-east-1 list prices in USD, checked in
> December 2026.
