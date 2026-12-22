#!/usr/bin/env bash
# Create the network that lesson 3 and level 02 use: the VPC lele-shop with a public and a private subnet
# in each of two Availability Zones. Safe to run again: it deletes the old one first.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
python3 "$here/tools/delete_vpc.py" lele-shop

name() { echo "ResourceType=$1,Tags=[{Key=Name,Value=$2}]"; }

vpc=$(aws ec2 create-vpc --cidr-block 10.20.0.0/16 --tag-specifications "$(name vpc lele-shop)" --query Vpc.VpcId --output text)
aws ec2 wait vpc-available --vpc-ids "$vpc"
igw=$(aws ec2 create-internet-gateway --tag-specifications "$(name internet-gateway lele-shop)" \
  --query InternetGateway.InternetGatewayId --output text)
aws ec2 attach-internet-gateway --internet-gateway-id "$igw" --vpc-id "$vpc"

public_table=$(aws ec2 create-route-table --vpc-id "$vpc" --tag-specifications "$(name route-table public)" \
  --query RouteTable.RouteTableId --output text)
private_table=$(aws ec2 create-route-table --vpc-id "$vpc" --tag-specifications "$(name route-table private)" \
  --query RouteTable.RouteTableId --output text)
aws ec2 create-route --route-table-id "$public_table" --destination-cidr-block 0.0.0.0/0 --gateway-id "$igw" > /dev/null

subnet() { # name, address block, zone, route table
  local id
  id=$(aws ec2 create-subnet --vpc-id "$vpc" --cidr-block "$2" --availability-zone "$3" \
    --tag-specifications "$(name subnet "$1")" --query Subnet.SubnetId --output text)
  aws ec2 associate-route-table --route-table-id "$4" --subnet-id "$id" > /dev/null
}
subnet public-a 10.20.0.0/24 us-east-1a "$public_table"
subnet public-b 10.20.1.0/24 us-east-1b "$public_table"
subnet private-a 10.20.10.0/24 us-east-1a "$private_table"
subnet private-b 10.20.11.0/24 us-east-1b "$private_table"
echo "ready: VPC lele-shop with 4 subnets"
