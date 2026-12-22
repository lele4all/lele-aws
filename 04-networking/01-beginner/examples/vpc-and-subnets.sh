#!/usr/bin/env bash
# Create a VPC with one subnet in each of two Availability Zones, and see which address ranges AWS refuses.
set -euo pipefail

# Every region comes with a default VPC. The lessons leave it alone.
aws ec2 describe-vpcs --query "Vpcs[].[VpcId, CidrBlock, IsDefault]" --output text

vpc=$(aws ec2 create-vpc --cidr-block 10.30.0.0/16 \
  --tag-specifications "ResourceType=vpc,Tags=[{Key=Name,Value=lele-first-vpc}]" --query Vpc.VpcId --output text)
aws ec2 wait vpc-available --vpc-ids "$vpc"

for zone in a b; do
  number=$([ $zone = a ] && echo 1 || echo 2)
  aws ec2 create-subnet --vpc-id "$vpc" --cidr-block "10.30.$number.0/24" --availability-zone "us-east-1$zone" \
    --tag-specifications "ResourceType=subnet,Tags=[{Key=Name,Value=first-$zone}]" \
    --query "Subnet.[CidrBlock, AvailabilityZone, AvailableIpAddressCount]" --output text
done

# Overlapping, outside the VPC, and too small: all refused.
for block in 10.30.1.128/25 10.31.0.0/24 10.30.3.0/29; do
  aws ec2 create-subnet --vpc-id "$vpc" --cidr-block $block || echo "exit code: $?"
done

# A VPC cannot be deleted while something is in it.
aws ec2 delete-vpc --vpc-id "$vpc" || echo "exit code: $?"
for subnet in $(aws ec2 describe-subnets --filters "Name=vpc-id,Values=$vpc" --query "Subnets[].SubnetId" --output text); do
  aws ec2 delete-subnet --subnet-id "$subnet"
done
aws ec2 delete-vpc --vpc-id "$vpc"
