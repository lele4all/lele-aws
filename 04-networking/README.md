# 04 — Networking

Design a network on AWS: a VPC with public and private subnets, the routes between them, and the rules that let traffic in.
On the emulator you create and inspect every resource; the lessons explain how traffic would flow on real AWS.

## Levels

Lessons are being written. This outline lists what each level will contain
([ADR-0011](https://github.com/lele4all/lele-playground/blob/main/docs/adr/0011-repository-creation-and-work-in-progress-limit.md)).

| Level | You will be able to | Estimated time |
| --- | --- | --- |
| 00 — Prerequisites | Read IP addresses and CIDR blocks, and split a range into subnets | 1–2 h |
| 01 — Beginner | Create a VPC, subnets, route tables, and an internet gateway | 3–4 h |
| 02 — Intermediate | Compare security groups with network ACLs, design public and private subnets, and use VPC endpoints | 4–5 h |
| Interview preparation | Answer common interview questions about VPC design | 1–2 h |

Levels `03-advanced` (NAT gateways and their cost, load balancers, Route 53, on real AWS) and `04-expert`
(multi-VPC and hybrid connectivity) are planned after the first milestone.

## Planned lessons

### 00 — Prerequisites

1. IP addresses, CIDR notation, and private ranges.

### 01 — Beginner

1. VPCs and subnets across Availability Zones.
2. Route tables and the internet gateway: what makes a subnet public.
3. Drawing the network you built, from `describe` commands.

### 02 — Intermediate

1. Security groups and network ACLs: stateful and stateless rules.
2. Public and private subnets for a web application and its database.
3. VPC endpoints: reach S3 and DynamoDB without the internet.

Challenge: design and create the VPC for the LeLe Shop, with two Availability Zones, and document why each rule exists.
