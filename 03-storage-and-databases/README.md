# 03 — Storage and databases

Store objects in S3 and items in DynamoDB, and learn when a relational database on RDS is the better choice.

## Levels

Lessons are being written. This outline lists what each level will contain
([ADR-0011](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0011-repository-creation-and-work-in-progress-limit.md)).

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| 00 — Prerequisites | Link to `01-cloud-foundations` and `02-identity-and-access` | under 1 h |
| 01 — Beginner | Work with S3 objects, prefixes, and versioning, and create DynamoDB tables and items | 4–5 h |
| 02 — Intermediate | Use S3 lifecycle rules and presigned URLs, design DynamoDB keys and indexes, use conditional writes, and choose between DynamoDB and RDS | 5–6 h |
| Interview preparation | Answer common interview questions about S3 and DynamoDB | 1–2 h |

Levels `03-advanced` (RDS PostgreSQL on real AWS: backups and encryption) and `04-expert` (data modelling trade-offs
and single-table design) are planned after the first milestone.

## Planned lessons

### 01 — Beginner

1. S3 concepts: buckets, objects, keys, and prefixes.
2. Versioning and deleting safely.
3. Bucket policies and Block Public Access.
4. DynamoDB concepts: tables, items, and attributes; partition and sort keys.
5. Reading and writing items with the CLI and boto3.

### 02 — Intermediate

1. S3 lifecycle rules and storage classes.
2. Presigned URLs: share an object without making it public.
3. DynamoDB queries, scans, and secondary indexes.
4. Conditional writes and optimistic locking.
5. DynamoDB or RDS: choosing a database for a use case.

Challenge: store LeLe Shop product reviews in DynamoDB so that a product's latest reviews and a user's reviews are each
one query.
