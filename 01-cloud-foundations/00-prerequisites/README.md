# 00 — Prerequisites

Get your computer ready for AWS without an AWS account: the AWS CLI, Python with boto3, and AWS Emulator running locally,
with a clear picture of how the tools decide where each call goes.

## Learning objectives

By the end of this level you will be able to:

- Check that you have the terminal, Git, and Docker skills from `lele-docker`.
- Explain what a cloud provider sells and why LeLe starts on a local emulator.
- Install the AWS CLI v2 and boto3 in a Python virtual environment.
- Install, verify, and start AWS Emulator, and point the CLI and SDK at it.
- Explain where the CLI takes credentials, region, and endpoint from, and override them.

## Expected outcome

`aws sts get-caller-identity` answers with the emulator account `000000000000`, and you can tell from `aws configure
list` where every setting came from.

## Prerequisites

A computer with Linux, macOS, or Windows with WSL2, and the basics from
[`lele-docker`](https://github.com/lele4all/lele-docker) (lesson 1 tells you which ones).

## Estimated time

2–3 hours.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [What you need from lele-docker](01-what-you-need.md) | 15 min |
| 2 | [The cloud, AWS, and why we start on an emulator](02-cloud-and-emulators.md) | 30 min |
| 3 | [Install the AWS CLI, Python, and boto3](03-install-the-tools.md) | 30 min |
| 4 | [Install and start AWS Emulator](04-start-the-emulator.md) | 40 min |
| 5 | [How the CLI finds credentials, region, and endpoint](05-credentials-region-and-endpoint.md) | 40 min |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md).

Outputs in this level come from AWS Emulator 1.0.1358 with AWS CLI 2.44 and boto3 1.45 on Ubuntu.
