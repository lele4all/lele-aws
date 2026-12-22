# AGENTS.md

Instructions for AI coding agents (any provider) working in `lele-aws`.
The ecosystem-wide rules in [lele-playground/AGENTS.md](https://github.com/lele4all/lele-playground/blob/main/AGENTS.md) also apply.

## Project context

- `lele-aws` teaches AWS services and concepts with the AWS CLI and the Python SDK (boto3). Infrastructure as code belongs
  to `lele-terraform`, Kubernetes to `lele-kubernetes`, and application code to `lele-docker`: link to them, never copy them here.
- Topics are ordered folders (`01-cloud-foundations` to `06-containers-on-aws`). Levels `00`–`05` live **inside each topic**
  ([ADR-0001](docs/adr/0001-topics-levels-and-emulator-profiles.md)).
- Levels `00`–`02` run only on a local emulator. No lesson before level `03` needs an AWS account
  ([ADR-0003](docs/adr/0003-learner-environment-and-local-emulators.md)).
- Lessons are emulator-agnostic: they select an emulator only by sourcing a profile from `emulator/`.

## Rules

1. Write all repository content in English.
2. Do not change accepted ADRs silently. If a task conflicts with one, stop and explain the conflict.
3. Do not create empty level folders or placeholder lesson files. Topic READMEs list the planned lessons instead.
4. Never hard-code an endpoint, a region, or credentials in examples. Use the environment set by the `emulator/` profiles.
5. Write commands and permissions as real AWS requires them, even where an emulator would accept less
   (queue policies, Lambda execution roles, resource policies). Say in the lesson what the emulator does not check.
6. Every command in a lesson must have been executed against the default emulator. Never claim a command ran if it did not.
   If a flow needs the Moto fallback, the lesson says so in one line and `emulator/known-gaps.json` lists the gap.
7. Never commit real credentials, account IDs, or `.env` files. Emulator credentials stay under `~/.aws/emulator/`.
8. Real AWS resources appear only from level `03`, with a cost box, tags `project = lele-aws`, a cleanup script, a check
   that nothing is left, and an emulator-only alternative. CI never uses AWS credentials
   ([ADR-0005](docs/adr/0005-ci-checks-and-real-aws-cost-policy.md)).
9. Pin Python packages in `emulator/requirements.txt`, images by version tag (never `latest`), and GitHub Actions by commit SHA.
10. Do not add maturity labels (Planning, Beta, Stable, Deprecated).

## Content conventions

- [Repository layout](https://github.com/lele4all/lele-playground/blob/main/docs/conventions/repository-layout.md)
- [Content style guide](https://github.com/lele4all/lele-playground/blob/main/docs/conventions/content-style-guide.md)
- [Naming conventions](https://github.com/lele4all/lele-playground/blob/main/docs/conventions/naming.md)
- When a level is completed, update the progress table in [README.md](README.md) and ask the maintainer to update the playground catalog.

## Checks in this repository

```bash
npx markdownlint-cli2 "**/*.md"
lychee --config lychee.toml --offline .
shellcheck --shell=bash emulator/*.sh
# With an emulator running:
source emulator/aws-emulator.sh
python3 emulator/check-compatibility.py --profile aws-emulator
```

The `docs-quality` and `aws` GitHub Actions workflows run the same checks.

## Workflow

- Trunk-based development: short-lived branches from `main`, one pull request per lesson group.
- Commit messages follow Conventional Commits (`docs:`, `feat:`, `fix:`, `ci:`, `chore:`).
- Report what changed, why, the files touched, the checks run with their results, known limitations, and next steps.
