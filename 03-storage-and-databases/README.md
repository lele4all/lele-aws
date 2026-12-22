# 03 — Storage and databases

Store objects in S3 and items in DynamoDB, and learn when a relational database on RDS is the better choice. You will
measure what a request costs, so "it scales" becomes a number instead of a slogan.

## Levels

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| [00 — Prerequisites](00-prerequisites/README.md) | Tell object storage, a key-value database, and a relational database apart | under 1 h |
| [01 — Beginner](01-beginner/README.md) | Work with S3 objects, versioning, and bucket access, and create DynamoDB tables and items | 4–5 h |
| [02 — Intermediate](02-intermediate/README.md) | Use S3 lifecycle rules and presigned URLs, design DynamoDB keys and indexes, use conditional writes, and choose between DynamoDB and RDS | 5–6 h |
| [Interview preparation](interview/README.md) | Answer common interview questions about S3 and DynamoDB | 1–2 h |

Levels `03-advanced` (RDS PostgreSQL on real AWS: backups and encryption) and `04-expert` (data modelling trade-offs
and single-table design) are planned after the first milestone.

## How to work through this topic

1. Finish [`01-cloud-foundations`](../01-cloud-foundations/README.md) and
   [`02-identity-and-access`](../02-identity-and-access/README.md) first.
2. Use **AWS Emulator**. The lesson on bucket access needs permission checks, which the Moto fallback does not do by
   default.
3. Read the numbers. Several lessons show `ConsumedCapacity` or a price table: predict the value before you look.
4. Finish level 02 with the [product reviews challenge](02-intermediate/challenges/01-product-reviews.md), then try the
   [interview questions](interview/README.md) out loud.

Every script in the `examples/` folders runs against AWS Emulator in CI on each change.
