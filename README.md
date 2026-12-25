# lele-aws

<p align="center">
  <img src="docs/assets/lele-aws-logo.png" alt="LeLe logo: an open book drawn as a network of nodes above a cloud with a cube, with the text lele, Let's Learn!" width="280">
</p>

**lele-aws = Let's Learn AWS.**

lele-aws helps students and technology professionals learn Amazon Web Services through practice and walk into
technical interviews with confidence. You will use the AWS CLI and the Python SDK to work with identities, storage,
databases, networks, and serverless services, step by step, until you build an event-driven feature of the LeLe Shop.
Every topic includes hands-on exercises, challenges, and interview questions that focus on understanding *why*, not
memorizing commands.

*Learn by doing. Build by practicing. Grow by sharing.*

Part of [LeLe (Let's Learn)](https://github.com/lele4all/lele-playground). Start at the playground if you are new to LeLe.

## Who is it for

- **Developers** who use AWS at work without being sure what happens behind each call.
- **Students and career changers** who finished [`lele-docker`](https://github.com/lele4all/lele-docker) and want the next step.
- **Professionals preparing for interviews** who need to explain IAM, VPCs, and serverless designs with confidence.

You need the basics of the command line, Git, and Docker. If you do not have them yet, start with
[`lele-docker`](https://github.com/lele4all/lele-docker): everything there is free and local too.

## Topics

Work through the topics in order. Each topic has its own levels, from `00-prerequisites` to `05-real-world-projects`,
and skips the levels that do not apply ([ADR-0001](docs/adr/0001-topics-levels-and-emulator-profiles.md)).

| Topic | What you will learn |
| --- | --- |
| [`01-cloud-foundations`](01-cloud-foundations/README.md) | The AWS CLI and SDK, regions and Availability Zones, ARNs, your first bucket, and how AWS charges |
| [`02-identity-and-access`](02-identity-and-access/README.md) | Users, roles, policies, temporary credentials, least privilege, KMS, and secrets |
| [`03-storage-and-databases`](03-storage-and-databases/README.md) | S3 objects, versioning, lifecycle, and presigned URLs; DynamoDB tables, keys, and indexes |
| [`04-networking`](04-networking/README.md) | VPCs, subnets, route tables, gateways, security groups, network ACLs, and endpoints |
| [`05-serverless-and-messaging`](05-serverless-and-messaging/README.md) | Lambda, SQS, SNS, EventBridge, API Gateway, and the guided project |
| `06-containers-on-aws` | ECR, ECS on Fargate, and an EKS overview (advanced levels and later) |

Topics are written in order. Each topic README lists its lessons, or the lessons planned for levels `00` to `02`.
Progress is shown by level, not by maturity labels:

| Topic | 00 | 01 | 02 | 03 | 04 | 05 |
| --- | :-: | :-: | :-: | :-: | :-: | :-: |
| `01-cloud-foundations` | ✅ | ✅ | ✅ | | | |
| `02-identity-and-access` | ✅ | ✅ | ✅ | | | |
| `03-storage-and-databases` | ✅ | ✅ | ✅ | | | |
| `04-networking` | ✅ | ✅ | ✅ | | | |
| `05-serverless-and-messaging` | ✅ | ✅ | ✅ | | | |
| `06-containers-on-aws` | | | | | | |

Levels: `00` prerequisites · `01` beginner · `02` intermediate · `03` advanced · `04` expert · `05` real-world projects.
See [what you achieve at each level](https://github.com/lele4all/lele-playground/blob/main/docs/conventions/repository-layout.md#levels-are-applied-per-topic).

Status: ✅ available · 🚧 in progress · blank: not started.

## Learning environment

Levels `00` to `02` run on your own computer, for free, with **no AWS account**. The AWS CLI and the Python SDK talk to
a local AWS emulator instead of the real cloud ([ADR-0003](docs/adr/0003-learner-environment-and-local-emulators.md)).

| What | Supported setup |
| --- | --- |
| Local AWS | [AWS Emulator](emulator/README.md) (default); Moto server as the fallback; LocalStack optional |
| Tools | AWS CLI v2, Python 3 with boto3 |
| Container runtime | Docker, set up as in [`lele-docker`](https://github.com/lele4all/lele-docker#learning-environment); Moto runs Lambda functions in containers |
| Platform | Linux and Windows with WSL2 (tested), macOS (best effort) |
| Real AWS | Optional, from level `03` only, with a cost estimate and cleanup steps in every lesson ([ADR-0005](docs/adr/0005-ci-checks-and-real-aws-cost-policy.md)) |

Start with [emulator/README.md](emulator/README.md) to install the emulator and point the CLI at it.

## Interview preparation

Each topic has an `interview/` folder with questions, the reasoning behind good answers, and likely follow-up questions.

## Decisions

Decisions specific to this repository are recorded in [docs/adr/](docs/adr/README.md).
Ecosystem-wide decisions live in [lele-playground](https://github.com/lele4all/lele-playground/tree/main/docs/adr),
including [ADR-0013 on local AWS emulation](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0013-local-aws-emulation.md).

## Contributing

Questions and ideas are welcome in [Discussions](https://github.com/lele4all/lele-playground/discussions), and problems in issues.
Pull requests are welcome too: fix a typo or a broken command directly, and open an issue first for a new lesson or exercise.
See the [contribution guide](https://github.com/lele4all/.github/blob/main/CONTRIBUTING.md).
AI coding agents should read [AGENTS.md](AGENTS.md).

## License

- Code: [MIT License](LICENSE)
- Educational content and documentation: [Creative Commons Attribution 4.0 International](LICENSE-DOCS)

## Trademarks

lele-aws is an independent, open-source learning project. It is not affiliated with, sponsored by, or endorsed by Amazon
Web Services. AWS and related names are trademarks of Amazon.com, Inc. or its affiliates, and are used here only to
describe the services the lessons teach.
