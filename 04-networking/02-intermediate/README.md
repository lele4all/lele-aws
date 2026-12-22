# 02 — Intermediate

Decide who may talk to whom, design the network of a web application, and keep private traffic off the internet.

## Learning objectives

By the end of this level you will be able to:

- Explain the difference between security groups and network ACLs, and debug a connection that times out.
- Design public and private subnets for a load balancer, an application, and a database.
- Reach S3 and DynamoDB from private subnets without a NAT gateway, and calculate what that saves.

## Expected outcome

You can draw a three-tier network on a whiteboard, justify every rule in it, and say what it costs per month.

## Prerequisites

[01 — Beginner](../01-beginner/README.md). Start AWS Emulator, source the profile, and create the network:

```bash
source emulator/aws-emulator.sh
bash 04-networking/02-intermediate/examples/setup-network-lab.sh
```

## Estimated time

4–5 hours, plus 1–2 hours for the challenge.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [Security groups and network ACLs](01-security-groups-and-network-acls.md) | 75 min |
| 2 | [A network for a web application](02-web-application-network.md) | 75 min |
| 3 | [VPC endpoints](03-vpc-endpoints.md) | 60 min |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md).

## Testing connections without traffic

The emulator moves no packets, so you cannot try a connection. The script
[`examples/tools/can_reach.py`](examples/tools/can_reach.py) reads the routes, network ACLs, and security groups,
applies them in the order that AWS does, and prints each decision. It is a learning tool for the cases in these lessons.
On real AWS, use
[VPC Reachability Analyzer](https://docs.aws.amazon.com/vpc/latest/reachability/what-is-reachability-analyzer.html).

## Challenge

[The shop network](challenges/01-shop-network.md): design and create the VPC of the LeLe Shop, and say why each rule
exists. A checker script tests your solution.

Delete the lab at the end with [`examples/cleanup-network-lab.sh`](examples/cleanup-network-lab.sh).

> **Costs on real AWS.** Security groups, network ACLs, and gateway endpoints are free. NAT gateways, interface endpoints, and public IPv4
> addresses are billed per hour. Prices in the lessons are us-east-1 list prices in USD, checked in December 2026.
