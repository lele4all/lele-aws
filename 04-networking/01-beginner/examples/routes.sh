#!/usr/bin/env bash
# Route tables and the internet gateway: turn one of two identical subnets into a public one.
set -euo pipefail

name() { echo "ResourceType=$1,Tags=[{Key=Name,Value=$2}]"; }
routes() {
  aws ec2 describe-route-tables --route-table-ids "$1" \
    --query "RouteTables[0].Routes[].[DestinationCidrBlock, GatewayId, State]" --output text
}

vpc=$(aws ec2 create-vpc --cidr-block 10.31.0.0/16 --tag-specifications "$(name vpc lele-routes)" \
  --query Vpc.VpcId --output text)
public=$(aws ec2 create-subnet --vpc-id "$vpc" --cidr-block 10.31.1.0/24 \
  --tag-specifications "$(name subnet public)" --query Subnet.SubnetId --output text)
private=$(aws ec2 create-subnet --vpc-id "$vpc" --cidr-block 10.31.2.0/24 \
  --tag-specifications "$(name subnet private)" --query Subnet.SubnetId --output text)

# The VPC came with a main route table. Both subnets use it, and it only knows the VPC itself.
main=$(aws ec2 describe-route-tables --filters "Name=vpc-id,Values=$vpc" "Name=association.main,Values=true" \
  --query "RouteTables[0].RouteTableId" --output text)
routes "$main"

# A door to the internet: created on its own, then attached to the VPC.
igw=$(aws ec2 create-internet-gateway --tag-specifications "$(name internet-gateway lele-routes)" \
  --query InternetGateway.InternetGatewayId --output text)
table=$(aws ec2 create-route-table --vpc-id "$vpc" --tag-specifications "$(name route-table public)" \
  --query RouteTable.RouteTableId --output text)
aws ec2 create-route --route-table-id "$table" --destination-cidr-block 0.0.0.0/0 --gateway-id "$igw" || echo "exit code: $?"
aws ec2 attach-internet-gateway --internet-gateway-id "$igw" --vpc-id "$vpc"

# The route sends everything that is not for the VPC to the door, and the association gives it to one subnet.
aws ec2 create-route --route-table-id "$table" --destination-cidr-block 0.0.0.0/0 --gateway-id "$igw" --query Return
association=$(aws ec2 associate-route-table --route-table-id "$table" --subnet-id "$public" --query AssociationId --output text)
aws ec2 modify-subnet-attribute --subnet-id "$public" --map-public-ip-on-launch
routes "$table"
aws ec2 describe-subnets --subnet-ids "$public" "$private" \
  --query "Subnets[].[Tags[0].Value, CidrBlock, MapPublicIpOnLaunch]" --output text

# Clean up, in the reverse order.
aws ec2 disassociate-route-table --association-id "$association"
aws ec2 delete-route-table --route-table-id "$table"
aws ec2 detach-internet-gateway --internet-gateway-id "$igw" --vpc-id "$vpc"
aws ec2 delete-internet-gateway --internet-gateway-id "$igw"
aws ec2 delete-subnet --subnet-id "$public"
aws ec2 delete-subnet --subnet-id "$private"
aws ec2 delete-vpc --vpc-id "$vpc"
