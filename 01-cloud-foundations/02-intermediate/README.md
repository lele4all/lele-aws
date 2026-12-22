# 02 — Intermediate

Work like you will on real AWS: shape CLI output for scripts, read every page of a listing, tag resources so they can be
owned and billed, estimate what a design costs, and read errors instead of guessing.

## Learning objectives

By the end of this level you will be able to:

- Choose an output format and filter answers with `--query` (JMESPath).
- Page through long listings in the CLI and with boto3 paginators.
- Tag resources with a small standard and find resources by tag.
- Estimate a monthly bill and name the resources that cause surprise bills.
- Read AWS errors, use CLI exit codes in scripts, and handle `ClientError` in Python.

## Expected outcome

You can write a short inventory script, in Bash or Python, that is correct for any number of resources, reports missing
tags, and fails clearly when AWS returns an error.

## Prerequisites

[01 — Beginner](../01-beginner/README.md). Start AWS Emulator, source the profile, and create the practice buckets:

```bash
bash 01-cloud-foundations/02-intermediate/examples/setup-shop-buckets.sh
```

## Estimated time

4–5 hours, plus 1–2 hours for the challenge.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [CLI output formats and `--query`](01-output-and-query.md) | 50 min |
| 2 | [Pagination in the CLI and in boto3](02-pagination.md) | 50 min |
| 3 | [Tags: why every resource needs them](03-tags.md) | 40 min |
| 4 | [How AWS charges](04-how-aws-charges.md) | 45 min |
| 5 | [Reading AWS errors](05-reading-aws-errors.md) | 45 min |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md).

## Challenge

[Bucket inventory](challenges/01-bucket-inventory.md): list every bucket with its tags and object count, and flag the
ones without a `project` tag.

Outputs in this level come from AWS Emulator 1.0.1358 with AWS CLI 2.44 and boto3 1.45. Remove the practice buckets with
[`examples/cleanup.sh`](examples/cleanup.sh) when you finish.
