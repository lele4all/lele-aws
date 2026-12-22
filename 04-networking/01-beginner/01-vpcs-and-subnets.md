# VPCs and subnets

A **VPC** (Virtual Private Cloud) is your own private network inside an AWS region. Nothing gets in or out unless you
build the way. This lesson creates one and divides it.

## Learning objectives

- Explain how a VPC, a region, a subnet, and an Availability Zone relate.
- Create a VPC with subnets in two zones.
- Predict which address ranges AWS refuses.

## Explanation

```mermaid
flowchart TB
  subgraph region["Region us-east-1"]
    subgraph vpc["VPC 10.30.0.0/16"]
      subgraph a["Zone us-east-1a"]
        s1["Subnet 10.30.1.0/24"]
      end
      subgraph b["Zone us-east-1b"]
        s2["Subnet 10.30.2.0/24"]
      end
    end
  end
```

- A **VPC** belongs to one region and spans all its Availability Zones. Its address range is between `/16` and `/28`.
- A **subnet** is a part of that range in exactly **one** zone. Servers, databases, and load balancers are placed in
  subnets.
- One zone can fail. An application that must survive that needs subnets in at least two.

AWS keeps **five addresses of every subnet** for itself: the first four (network, router, DNS, future use) and the last.
A `/24` therefore has 251 usable addresses, and a `/28` only 11.

Each region of a new account comes with a **default VPC**, `172.31.0.0/16`, whose subnets are all public. It is handy
for a quick test. For anything real, create your own, so that "public" is a decision and not the default.

You can add a second range to a VPC later, but you cannot change or shrink the first.

## Example

The script is [`examples/vpc-and-subnets.sh`](examples/vpc-and-subnets.sh). First, what is already there:

```bash
aws ec2 describe-vpcs --query "Vpcs[].[VpcId, CidrBlock, IsDefault]" --output text
```

```text
vpc-00000000000000001   172.31.0.0/16   True
```

Create a VPC and keep its ID in a variable. Networking has many resources that refer to each other by ID, so give every
one a `Name` tag, or you will not recognise them tomorrow:

```bash
vpc=$(aws ec2 create-vpc --cidr-block 10.30.0.0/16 \
  --tag-specifications "ResourceType=vpc,Tags=[{Key=Name,Value=lele-first-vpc}]" --query Vpc.VpcId --output text)
aws ec2 create-subnet --vpc-id "$vpc" --cidr-block 10.30.1.0/24 --availability-zone us-east-1a \
  --query "Subnet.[CidrBlock, AvailabilityZone, AvailableIpAddressCount]" --output text
aws ec2 create-subnet --vpc-id "$vpc" --cidr-block 10.30.2.0/24 --availability-zone us-east-1b \
  --query "Subnet.[CidrBlock, AvailabilityZone, AvailableIpAddressCount]" --output text
```

```text
10.30.1.0/24    us-east-1a      251
10.30.2.0/24    us-east-1b      251
```

Now three ranges that cannot work:

```bash
for block in 10.30.1.128/25 10.31.0.0/24 10.30.3.0/29; do
  aws ec2 create-subnet --vpc-id "$vpc" --cidr-block $block || echo "exit code: $?"
done
```

```text
aws: [ERROR]: An error occurred (InvalidSubnet.Conflict) when calling the CreateSubnet operation: The CIDR '10.30.1.128/25' conflicts with another subnet
exit code: 254
aws: [ERROR]: An error occurred (InvalidSubnet.Range) when calling the CreateSubnet operation: The CIDR '10.31.0.0/24' is invalid.
exit code: 254
aws: [ERROR]: An error occurred (InvalidSubnet.Range) when calling the CreateSubnet operation: The CIDR '10.30.3.0/29' is invalid.
exit code: 254
```

The first overlaps a subnet. The second is outside the VPC. The third is smaller than a `/28`.

Deleting goes from the inside out. A VPC with subnets stays:

```bash
aws ec2 delete-vpc --vpc-id "$vpc" || echo "exit code: $?"
```

```text
aws: [ERROR]: An error occurred (DependencyViolation) when calling the DeleteVpc operation: The vpc 'vpc-0000000000000008f' has dependencies and cannot be deleted.
exit code: 254
```

`DependencyViolation` is the most common networking error during cleanup. It means "something still uses this". The
script deletes the subnets and then the VPC.

## Common mistakes

- **All subnets in one zone.** It works until that zone has a bad day. Some services, such as Application Load
  Balancers, demand two.
- **Subnets that are too small.** Containers, Lambda functions in a VPC, and load balancers take many addresses. Use
  `/24` or larger unless you know better.
- **Using the whole range at once.** Leave free blocks for the subnets that you do not know about yet.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--vpcs-and-subnets).

## Further reading

- [VPC and subnet address ranges](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-ip-addressing.html)
- [Default VPCs](https://docs.aws.amazon.com/vpc/latest/userguide/default-vpc.html)
