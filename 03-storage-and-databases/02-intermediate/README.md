# 02 — Intermediate

Keep storage cheap, share files safely, and make DynamoDB fast and correct when many clients write at the same time.

## Learning objectives

By the end of this level you will be able to:

- Choose a storage class with arithmetic, and automate it with lifecycle rules.
- Let a browser download or upload one object with a presigned URL.
- Replace a scan with a query by designing a secondary index, and show the difference in read units.
- Prevent lost updates and overselling with conditional writes, version numbers, and transactions.
- Defend the choice between DynamoDB and a relational database.

## Expected outcome

You can take a list of access patterns, design a DynamoDB table and its indexes, and show that each pattern is one
query. You can also explain when you would not use DynamoDB at all.

## Prerequisites

[01 — Beginner](../01-beginner/README.md). Start AWS Emulator, source the profile, and create the table for lesson 3:

```bash
source emulator/aws-emulator.sh
bash 03-storage-and-databases/02-intermediate/examples/setup-orders-table.sh
```

## Estimated time

5–6 hours, plus 1–2 hours for the challenge.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [Lifecycle rules and storage classes](01-lifecycle-and-storage-classes.md) | 60 min |
| 2 | [Presigned URLs](02-presigned-urls.md) | 60 min |
| 3 | [Queries, scans, and indexes](03-queries-scans-and-indexes.md) | 75 min |
| 4 | [Conditional writes and optimistic locking](04-conditional-writes.md) | 60 min |
| 5 | [DynamoDB or RDS?](05-dynamodb-or-rds.md) | 45 min |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md).

## Challenge

[Product reviews](challenges/01-product-reviews.md): design a table where a product's latest reviews and a user's
reviews are each one query. A checker script tests your solution.

Delete the lab at the end with [`examples/cleanup-orders-table.sh`](examples/cleanup-orders-table.sh).

> **Costs on real AWS.** Everything here is free on the emulator, and the prices in the lessons are for learning to
> estimate. They are us-east-1 list prices in USD, checked in December 2026.
