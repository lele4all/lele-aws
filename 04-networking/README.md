# 04 — Networking

Design a network on AWS: a VPC with public and private subnets, the routes between them, and the rules that let traffic
in. On the emulator you create and inspect every resource; the lessons explain how traffic would flow on real AWS.

## Levels

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| [00 — Prerequisites](00-prerequisites/README.md) | Read IP addresses and CIDR blocks, and split a range into subnets | 1–2 h |
| [01 — Beginner](01-beginner/README.md) | Create a VPC, subnets, route tables, and an internet gateway, and draw what exists | 3–4 h |
| [02 — Intermediate](02-intermediate/README.md) | Compare security groups with network ACLs, design public and private subnets, and use VPC endpoints | 4–5 h |
| [Interview preparation](interview/README.md) | Answer common interview questions about VPC design | 1–2 h |

Levels `03-advanced` (NAT gateways and their cost, load balancers, Route 53, on real AWS) and `04-expert`
(multi-VPC and hybrid connectivity) are planned after the first milestone.

## How to work through this topic

1. Finish [`01-cloud-foundations`](../01-cloud-foundations/README.md) first. Lesson 3 of level 02 also uses policies from
   [`02-identity-and-access`](../02-identity-and-access/README.md) and buckets from
   [`03-storage-and-databases`](../03-storage-and-databases/README.md).
2. Draw. Before each script, sketch what you expect; afterwards, compare.
3. The emulator moves no packets. The script [`can_reach.py`](02-intermediate/examples/tools/can_reach.py) reads the
   rules and tells you what AWS would do with a connection.
4. Finish level 02 with the [shop network challenge](02-intermediate/challenges/01-shop-network.md), then try the
   [interview questions](interview/README.md) out loud.

Every script in the `examples/` folders runs against AWS Emulator in CI on each change.
