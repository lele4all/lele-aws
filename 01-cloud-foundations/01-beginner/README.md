# 01 — Beginner

Learn how AWS is organized, who secures what, and how AWS names every resource. Then create your first S3 bucket, from
the command line and from Python.

## Learning objectives

By the end of this level you will be able to:

- Explain regions and Availability Zones, and tell zonal, regional, and global services apart.
- Explain the shared responsibility model and name the security tasks that are always yours.
- Read an ARN and get the ARN of a resource from the CLI.
- Create a bucket, upload, list, download, and delete objects with the AWS CLI.
- Do the same with boto3, without writing any endpoint, region, or credential in the code.

## Expected outcome

You can create and clean up an S3 bucket from the CLI and from a Python script, and explain where it lives and who is
responsible for keeping it private.

## Prerequisites

[00 — Prerequisites](../00-prerequisites/README.md): the AWS CLI, Python with boto3, and AWS Emulator running with the
profile sourced.

## Estimated time

3–4 hours.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [Regions and Availability Zones](01-regions-and-availability-zones.md) | 40 min |
| 2 | [The shared responsibility model](02-shared-responsibility.md) | 30 min |
| 3 | [ARNs and account IDs](03-arns-and-account-ids.md) | 30 min |
| 4 | [Your first bucket with the CLI](04-your-first-bucket.md) | 45 min |
| 5 | [The same steps in Python with boto3](05-buckets-with-boto3.md) | 45 min |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md). The scripts in
[examples/](examples/) are run against AWS Emulator in CI on every change.

Outputs in this level come from AWS Emulator 1.0.1358 with AWS CLI 2.44 and boto3 1.45.
