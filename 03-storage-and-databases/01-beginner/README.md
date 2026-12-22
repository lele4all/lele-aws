# 01 — Beginner

Store files in S3 without losing them or publishing them by accident, and store small records in DynamoDB.

## Learning objectives

By the end of this level you will be able to:

- Design object keys, and list them by prefix.
- Recover an object that was overwritten or deleted, using versioning.
- Explain what makes a bucket public, and what Block Public Access does about it.
- Create a DynamoDB table with the right key, and read, write, and change items from the CLI and from Python.

## Expected outcome

You can keep the LeLe Shop's price list in a versioned, private bucket, undo a bad upload, and store carts in a table
where one request returns one customer's cart.

## Prerequisites

[00 — Prerequisites](../00-prerequisites/README.md). This topic needs **AWS Emulator**, because the lesson on bucket
access depends on permission checks. Start the emulator and source the profile:

```bash
source emulator/aws-emulator.sh
```

Each script creates what it needs and deletes it at the end. If one stops halfway, restart the emulator to start clean.

## Estimated time

4–5 hours.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [Objects, keys, and prefixes](01-objects-keys-and-prefixes.md) | 45 min |
| 2 | [Versioning and deleting safely](02-versioning.md) | 45 min |
| 3 | [Bucket policies and Block Public Access](03-bucket-access.md) | 45 min |
| 4 | [DynamoDB tables and keys](04-dynamodb-tables-and-keys.md) | 60 min |
| 5 | [Reading and writing items](05-reading-and-writing-items.md) | 60 min |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md).

Outputs in this topic come from AWS Emulator 1.0.1358 with AWS CLI 2.44 and boto3 1.45. Version IDs, dates, and signatures
will be different on your computer.
