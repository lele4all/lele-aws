---
status: accepted
date: 2026-12-22
decision-makers: LeLe maintainer
---

# 0003 — Learner environment and local emulators

## Context and Problem Statement

Levels `00`–`02` must run with no AWS account. The ecosystem decision
[ADR-0013](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0013-local-aws-emulation.md) chose AWS Emulator
as the default, Moto server as the fallback, and LocalStack as optional, provided a phase 0 check showed that the
first-milestone operations work. This ADR records that check and the supported setup.

## Decision Drivers

- No account, token, or card for levels `00`–`02`, locally or in CI.
- Learners should hit the same errors real AWS returns.
- One maintainer tests every command: few supported setups.

## Considered Options

1. AWS Emulator by default, Moto as the fallback, LocalStack optional, all through sourced profiles.
2. Moto by default.
3. LocalStack Hobby by default.

## Decision Outcome

Chosen option: **1**, confirmed by the phase 0 compatibility check.

### Phase 0 check, 22 December 2026

[`emulator/check-compatibility.py`](../../emulator/check-compatibility.py) ran 26 operations from the five
first-milestone topics in GitHub Actions (Ubuntu runner, AWS CLI 2.44.0, boto3 1.45.6).

| Emulator | Version | Passed | Failed |
| --- | --- | --- | --- |
| AWS Emulator | 1.0.1358 (LTS) | 26 of 26 | none |
| Moto server | 5.2.7 | 23 of 26 | invalid bucket names are accepted; `iam simulate-custom-policy` and API Gateway `test-invoke-method` are not implemented |

Two findings shaped the decision:

- **AWS Emulator enforced what AWS enforces.** The first run failed because the check itself was wrong: SQS queues had no
  policy allowing S3, SNS, and EventBridge to send, the Lambda role had no permissions for logs or SQS, and API Gateway had
  no permission to invoke the function. AWS Emulator rejected each one as AWS would; Moto accepted them all. This is the
  strongest reason to keep it as the default for learning.
- **The reported Lambda gap is closed in this version.** A Lambda function triggered by S3 wrote to DynamoDB, which is
  the guided project's main flow. Earlier public reports said functions could not call other services.

### Supported setup

| Platform | Setup | Tested |
| --- | --- | --- |
| Linux | AWS Emulator from the signed AWS `.deb` or `.rpm` package; Docker for Moto | Yes, in CI and by the maintainer |
| Windows | The same, inside WSL2 (Ubuntu) | Yes, by the maintainer |
| macOS | AWS Emulator in the Docker image built from the AWS Dockerfile | Best effort |

- Tools: AWS CLI v2 and Python 3 with the packages in `emulator/requirements.txt`.
- Profiles in `emulator/` set `AWS_ENDPOINT_URL`, the credentials file, and the CA bundle, and unset real credentials first.
- Telemetry is turned off (`aws-emulator --telemetry off`, or `EMULATOR_TELEMETRY=off` in CI).
- The emulator binds to `127.0.0.1` only. Its keys are generated per run and never committed.
- AWS Emulator is installed from its latest LTS release, verified with the AWS publishing key; the weekly check shows
  when a release changes behaviour.

### Consequences

- Good, because learners need no account and see real AWS validation errors.
- Good, because the weekly check turns emulator changes into visible CI results, and `known-gaps.json` documents them.
- Bad, because "latest LTS" is not a pinned version. A breaking release can fail the weekly job; the fix is a lesson update
  or a known gap, reviewed like any other change.
- Bad, because the AWS Emulator package is about 300 MB. The download is a one-time step in `00-prerequisites`.
