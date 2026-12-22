# 00 — Prerequisites

Every network on AWS starts with a range of addresses. Learn to read one, size one, and split one.

## Learning objectives

By the end of this level you will be able to:

- Read a CIDR block and say how many addresses it has.
- Recognise private ranges, and spot two ranges that overlap.
- Split a range into subnets.

## Expected outcome

Given `10.20.0.0/16`, you can plan six subnets for it on paper, and check your plan with a few lines of Python.

## Prerequisites

- [`01-cloud-foundations`](../../01-cloud-foundations/README.md): regions, Availability Zones, and the AWS CLI.
- Ports and container networks, as in topic 03 of [`lele-docker`](https://github.com/lele4all/lele-docker).

## Estimated time

1–2 hours.

## Lessons

| # | Lesson | Time |
| --- | --- | --- |
| 1 | [IP addresses and CIDR blocks](01-ip-addresses-and-cidr.md) | 60 min |

Exercises, with solutions, are in [exercises/](exercises/README.md).
