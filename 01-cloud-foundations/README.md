# 01 — Cloud foundations

Make your first AWS calls from the command line and from Python, and learn how AWS is organized and how it charges.
Everything runs on a local emulator; no AWS account is needed.

## Levels

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| [00 — Prerequisites](00-prerequisites/README.md) | Install the AWS CLI, Python, and AWS Emulator, and point them at the emulator | 2–3 h |
| [01 — Beginner](01-beginner/README.md) | Explain regions, Availability Zones, the shared responsibility model, and ARNs, and create your first S3 bucket | 3–4 h |
| [02 — Intermediate](02-intermediate/README.md) | Filter CLI output with `--query`, page through results, tag resources, estimate costs, and read errors | 4–5 h |
| [Interview preparation](interview/README.md) | Answer common interview questions about AWS fundamentals | 1–2 h |

Levels `03-advanced` (a real AWS sandbox account: MFA, no root use, budgets, cleanup; a first CloudFormation stack)
and `04-expert` (multi-account setups and Well-Architected trade-offs) are planned after the first milestone.

## How to work through this topic

1. Do the levels in order. Each level README lists its lessons, and every lesson ends with an exercise.
2. Keep AWS Emulator running in one terminal and work in another, with `source emulator/aws-emulator.sh`.
3. Run the commands yourself before reading the output in the lesson. Your dates, keys, and ETags may differ.
4. Finish level 02 with the [bucket inventory challenge](02-intermediate/challenges/01-bucket-inventory.md), then try the
   [interview questions](interview/README.md) out loud.

Every script in the `examples/` folders runs against AWS Emulator in CI on each change, so the commands stay correct.
