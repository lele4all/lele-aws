---
status: accepted
date: 2026-12-22
decision-makers: LeLe maintainer
---

# 0002 — Definition of "levels 00–02 complete"

## Context and Problem Statement

`lele-aws` holds a content slot under the work-in-progress limit until levels `00`–`02` are complete in every topic that
plans them ([lele-playground ADR-0011](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0011-repository-creation-and-work-in-progress-limit.md)).
That point also closes the repository's first milestone, so it needs a testable definition.

## Decision Outcome

Levels `00`–`02` are complete when **topics `01` to `05` have them published**, as listed in
[ADR-0001](0001-topics-levels-and-emulator-profiles.md), and:

- Each level has a `README.md` with learning objectives, expected outcomes, and estimated time.
- Each lesson has an explanation, a runnable example, and an exercise with a solution.
- Every command was run by the author against AWS Emulator on Linux or WSL2, with no AWS account.
- Each of those topics has an `interview/` folder.
- The guided project in `05-serverless-and-messaging/02-intermediate/` runs from a clean clone and passes its tests.
- The `docs-quality` and `aws` workflows are green on `main`, with no AWS credentials or tokens in CI.

`06-containers-on-aws` starts at level `03`, so it does not block the milestone.

### Consequences

- Good, because the milestone is checked against a list, not judged.
- Good, because it frees the content slot for the next repository at a clear point.
