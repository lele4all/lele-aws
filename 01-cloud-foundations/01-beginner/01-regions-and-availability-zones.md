# Regions and Availability Zones

AWS runs in **regions**, and every region is split into **Availability Zones**. Where you create a resource decides its
latency, its price, which laws apply to its data, and what survives when a data center fails.

## Learning objectives

- Explain what a region and an Availability Zone are, and why both exist.
- List regions and Availability Zones with the CLI.
- Tell regional, zonal, and global services apart.
- Choose a region for a workload.

## Explanation

```mermaid
flowchart TB
    subgraph region["Region us-east-1 (N. Virginia)"]
        az1["Availability Zone<br/>us-east-1a"]
        az2["Availability Zone<br/>us-east-1b"]
        az3["Availability Zone<br/>us-east-1c"]
    end
    az1 <-- "low-latency private links" --> az2
    az2 <-- "low-latency private links" --> az3
```

- A **region** is a geographic area, such as `us-east-1` (N. Virginia) or `sa-east-1` (São Paulo). Regions are
  independent: a resource lives in one region, and data does not leave it unless you copy it.
- An **Availability Zone (AZ)** is one or more data centers inside a region, with its own power and network, a few
  kilometres from the others. An application spread over two or three AZs survives the loss of one.
- AZ **names** such as `us-east-1a` are shuffled per account: your `us-east-1a` may be another account's `us-east-1c`.
  The AZ **ID** (`use1-az1`) is the same for everyone. Use IDs when you compare with another account.

| Scope | Examples | What it means |
| --- | --- | --- |
| Zonal | EC2 instances, subnets, EBS volumes | Lives in one AZ. Fails with that AZ |
| Regional | S3 buckets, DynamoDB tables, Lambda functions, SQS queues | AWS spreads it over the region's AZs for you |
| Global | IAM, Route 53, CloudFront | One for the whole account |

## Example

Source the emulator profile first ([00-prerequisites](../00-prerequisites/README.md)). The script is
[`examples/regions-and-zones.sh`](examples/regions-and-zones.sh).

```bash
aws ec2 describe-regions --query "Regions[].RegionName" --output text | tr '\t' '\n' | sort | head -n 5
aws ec2 describe-regions --query "length(Regions)"
```

```text
ap-northeast-1
ap-northeast-2
ap-northeast-3
ap-south-1
ap-southeast-1
17
```

`describe-regions` lists the regions enabled for the account. The 17 regions shown are the ones every account has by
default; regions launched since March 2019, such as `af-south-1` or `ap-south-2`, must be enabled ("opt-in") first, so real
accounts can show more.

```bash
aws ec2 describe-availability-zones \
  --query "AvailabilityZones[].[ZoneName, ZoneId, State]" --output table
```

```text
-----------------------------------------
|       DescribeAvailabilityZones       |
+------------+------------+-------------+
|  us-east-1a|  use1-az1  |  available  |
|  us-east-1b|  use1-az2  |  available  |
|  us-east-1c|  use1-az3  |  available  |
|  us-east-1d|  use1-az4  |  available  |
|  us-east-1e|  use1-az5  |  available  |
|  us-east-1f|  use1-az6  |  available  |
+------------+------------+-------------+
```

`us-east-1` has six AZs; most regions have three. On the emulator the names and IDs line up; on a real account they
usually do not.

## Choosing a region

Ask, in this order:

1. **Data rules.** Must the data stay in a country (for example under Brazil's LGPD or the EU's GDPR)?
2. **Latency.** Where are the users? São Paulo users reach `sa-east-1` in a few milliseconds, `us-east-1` in more than 100.
3. **Services.** Not every service or instance type exists in every region. New services usually start in `us-east-1`.
4. **Price.** The same resource costs different amounts per region. `sa-east-1` is among the most expensive.

LeLe lessons use `us-east-1`, because it has every service and the emulator serves it.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--regions-and-availability-zones).

## Further reading

- [Regions and Availability Zones](https://docs.aws.amazon.com/global-infrastructure/latest/regions/aws-regions.html).
- [AZ IDs for your resources](https://docs.aws.amazon.com/ram/latest/userguide/working-with-az-ids.html).
