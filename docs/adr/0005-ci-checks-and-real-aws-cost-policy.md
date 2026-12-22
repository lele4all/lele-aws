---
status: accepted
date: 2026-12-22
decision-makers: LeLe maintainer
---

# 0005 — CI checks and real AWS cost policy

## Context and Problem Statement

Lessons and the guided project must keep working as AWS, the emulators, and the tools change. Real AWS can cost money,
and a leaked key or a forgotten resource is the most common way learners get a bill.

## Decision Drivers

- Pull requests from forks must run every check, so CI cannot use secrets.
- Costs must be visible before a learner creates anything on real AWS.
- One maintainer: few, automated, scheduled checks.

## Considered Options

1. Emulator-only CI with a weekly compatibility check; real AWS only in lessons from level `03`, under fixed cost rules.
2. A real AWS account for CI with short-lived credentials (OIDC).
3. No scheduled checks; test on each change only.

## Decision Outcome

Chosen option: **1**.

| Workflow | Check | Runs when | Fails on |
| --- | --- | --- | --- |
| `docs-quality` | Markdown lint and links, [shared workflow](https://github.com/lele4all/.github/blob/main/.github/workflows/reusable-docs-quality.yml) | every pull request, push to `main`, weekly | rule violation or broken link |
| `aws` | ShellCheck on the profiles; Python compile | changes under `emulator/` | any finding |
| `aws` | Compatibility check on AWS Emulator and Moto | changes under `emulator/`, weekly | a failure not listed in `known-gaps.json` |

- A `lesson-examples` job is added with the first lesson: it runs each lesson's example scripts against AWS Emulator.
  The guided project adds an end-to-end job.
- Actions are pinned by commit SHA, permissions default to `contents: read`, and Dependabot updates actions weekly and the
  Python packages monthly. The AWS CLI and AWS Emulator are installed from their latest signed releases; their versions
  are printed in every run and reviewed quarterly.
- **CI never uses AWS credentials or a LocalStack token.**

### Real AWS rules, from level `03`

- A cost box at the top of the lesson: expected cost, expected time, and the resources created.
- An AWS Budgets alert at $1, set up once in `01-cloud-foundations/03-advanced`, before any other real-AWS lesson.
- One region (`us-east-1`), and every resource tagged `project = lele-aws`.
- A cleanup script, and a check command that shows nothing is left.
- An emulator-only alternative for learners without an account.
- Known traps are taught where they first appear: NAT gateways ($0.045 per hour plus traffic), public IPv4 addresses
  ($0.005 per hour), and EKS control planes ($0.10 per hour), with prices re-checked when each lesson is written.

### Consequences

- Good, because no secret can leak from CI and fork pull requests are fully tested.
- Good, because cost rules are the same in every lesson.
- Bad, because behaviour that only real AWS shows (full IAM evaluation, service limits) is never tested in CI. Those
  lessons are verified by hand when written, and their dates are shown.
