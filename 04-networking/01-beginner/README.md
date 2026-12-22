# 01 — Beginner

Build a small network by hand, one resource at a time, until you can say exactly what makes a subnet public.

## Learning objectives

By the end of this level you will be able to:

- Create a VPC and place its subnets in two Availability Zones.
- Explain how a route table decides where a packet goes.
- Connect a subnet to the internet, and keep another one private.
- Draw an existing network from what AWS reports.

## Expected outcome

You can open an AWS account that you have never seen, list its network with `describe` commands, and draw which parts
can be reached from the internet.

## Prerequisites

[00 — Prerequisites](../00-prerequisites/README.md). Start AWS Emulator and source the profile:

```bash
source emulator/aws-emulator.sh
```

> **What the emulator does here.** It stores the network and checks its rules, such as overlapping ranges and the order of
> deletion. It does not move packets. Whenever a lesson says what traffic would do, it describes real AWS.

## Estimated time

3–4 hours.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [VPCs and subnets](01-vpcs-and-subnets.md) | 60 min |
| 2 | [Route tables and the internet gateway](02-route-tables-and-internet-gateway.md) | 60 min |
| 3 | [Drawing a network](03-drawing-a-network.md) | 45 min |

Exercises for every lesson, with solutions, are in [exercises/](exercises/README.md).

Outputs in this topic come from AWS Emulator 1.0.1358 with AWS CLI 2.44 and boto3 1.45. Resource IDs will be different
on your computer. VPCs, subnets, route tables, and internet gateways are free on real AWS; what you put in them is not.
