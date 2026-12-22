# 01 — Cloud foundations

Make your first AWS calls from the command line and from Python, and learn how AWS is organized and how it charges.
Everything runs on a local emulator; no AWS account is needed.

## Levels

Lessons are being written. This outline lists what each level will contain
([ADR-0011](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0011-repository-creation-and-work-in-progress-limit.md)).

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| 00 — Prerequisites | Install the AWS CLI, Python, and AWS Emulator, and point them at the emulator | 2–3 h |
| 01 — Beginner | Explain regions, Availability Zones, the shared responsibility model, and ARNs, and create your first S3 bucket | 3–4 h |
| 02 — Intermediate | Filter CLI output with `--query`, page through results, tag resources, and estimate costs | 4–5 h |
| Interview preparation | Answer common interview questions about AWS fundamentals | 1–2 h |

Levels `03-advanced` (a real AWS sandbox account: MFA, no root use, budgets, cleanup; a first CloudFormation stack)
and `04-expert` (multi-account setups and Well-Architected trade-offs) are planned after the first milestone.

## Planned lessons

### 00 — Prerequisites

1. What you need from [`lele-docker`](https://github.com/lele4all/lele-docker): the command line, Git, and Docker.
2. What the cloud is, what AWS offers, and why these lessons start on an emulator.
3. Install the AWS CLI v2, Python, and boto3.
4. Install and start AWS Emulator, and source the emulator profile ([emulator/README.md](../emulator/README.md)).
5. How the CLI finds credentials, region, and endpoint: profiles and environment variables.

### 01 — Beginner

1. Regions, Availability Zones, and global services.
2. The shared responsibility model: what AWS secures and what you secure.
3. ARNs and account IDs: how AWS names everything.
4. Your first bucket with the CLI: create, upload, list, download, delete.
5. The same steps in Python with boto3.

### 02 — Intermediate

1. CLI output formats and `--query` (JMESPath).
2. Pagination in the CLI and in boto3.
3. Tags: why every resource needs them, and tag-based cost reports.
4. How AWS charges: pricing dimensions, the free plan, and the Pricing Calculator.
5. Reading AWS errors: error codes, retries, and throttling.

Challenge: write a script that lists every bucket with its tags and object count, and flags buckets without a `project` tag.
