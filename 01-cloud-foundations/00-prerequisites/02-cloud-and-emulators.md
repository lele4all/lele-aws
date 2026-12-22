# The cloud, AWS, and why we start on an emulator

"The cloud" means renting computing from a provider by API call instead of buying servers. AWS is the largest provider,
with more than 200 services. This lesson explains what you are renting, and why the first levels of LeLe never touch a
real AWS account.

## Learning objectives

- Explain what a cloud provider sells and how it differs from your own servers.
- Name the service families you will meet in this repository.
- Explain what a local AWS emulator is, and what it can and cannot teach.

## Explanation

Everything in AWS is an **API**. The web console, the CLI, the SDKs, and tools like Terraform all send the same signed
HTTPS requests to service endpoints such as `s3.us-east-1.amazonaws.com`.

```mermaid
flowchart LR
  cli["AWS CLI"] --> api
  sdk["boto3 in your code"] --> api
  console["Web console"] --> api
  api{"HTTPS API request"} -->|"no endpoint set"| aws["Real AWS<br/>s3.us-east-1.amazonaws.com"]
  api -->|"AWS_ENDPOINT_URL set"| emu["AWS Emulator<br/>https://127.0.0.1:9297"]
```

An **emulator** answers the same API on your own computer. Because the CLI and boto3 let you change the endpoint, you
learn with the real tools, and the commands you practise are the commands you will run on AWS later.

| Service family | Examples | Topic in this repository |
| --- | --- | --- |
| Identity | IAM, STS | [02-identity-and-access](../../02-identity-and-access/README.md) |
| Storage and databases | S3, DynamoDB, RDS | [03-storage-and-databases](../../03-storage-and-databases/README.md) |
| Networking | VPC, subnets, security groups | [04-networking](../../04-networking/README.md) |
| Serverless and messaging | Lambda, API Gateway, SQS, SNS, EventBridge | [05-serverless-and-messaging](../../05-serverless-and-messaging/README.md) |

Why an emulator first:

- **No cost, no card.** A forgotten NAT gateway costs about USD 33 a month; a leaked key can cost thousands. On the
  emulator, a mistake costs nothing.
- **No account risk.** You cannot lock yourself out or expose data to the internet.
- **Fast reset.** Stop the emulator and everything is gone.

What it cannot teach: real permission evaluation in every case, real networking and latency, quotas, billing, and the
web console. Level `03-advanced` of each topic moves to a real sandbox account, with cost warnings and cleanup steps
([ADR-0005](../../docs/adr/0005-ci-checks-and-real-aws-cost-policy.md)).

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--cloud-and-emulators).

## Further reading

- [What is cloud computing?](https://aws.amazon.com/what-is-cloud-computing/)
- [ADR-0003: Learner environment and local emulators](../../docs/adr/0003-learner-environment-and-local-emulators.md)
