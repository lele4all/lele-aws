#!/usr/bin/env bash
# A gateway endpoint: private subnets reach S3 without an internet gateway or a NAT gateway.
# Needs the VPC from setup-network-lab.sh.
set -euo pipefail
cd "$(dirname "$0")/policies"
vpc=$(aws ec2 describe-vpcs --filters "Name=tag:Name,Values=lele-shop" --query "Vpcs[0].VpcId" --output text)
table=$(aws ec2 describe-route-tables --filters "Name=vpc-id,Values=$vpc" "Name=tag:Name,Values=private" \
  --query "RouteTables[0].RouteTableId" --output text)
routes() {
  aws ec2 describe-route-tables --route-table-ids "$table" \
    --query "RouteTables[0].Routes[].[DestinationCidrBlock || DestinationPrefixListId, GatewayId]" --output text
}
routes

# The endpoint adds a route to the tables you name. Its policy limits what can go through.
endpoint=$(aws ec2 create-vpc-endpoint --vpc-id "$vpc" --vpc-endpoint-type Gateway --service-name com.amazonaws.us-east-1.s3 \
  --route-table-ids "$table" --policy-document file://endpoint-media-only.json --query VpcEndpoint.VpcEndpointId --output text)
routes

# The destination is a prefix list: the address ranges of S3 in this region, kept up to date by AWS.
aws ec2 describe-prefix-lists --filters "Name=prefix-list-name,Values=com.amazonaws.us-east-1.s3" \
  --query "PrefixLists[0].[PrefixListName, length(Cidrs)]" --output text

# Which kind of endpoint does a service offer?
for service in s3 dynamodb secretsmanager; do
  aws ec2 describe-vpc-endpoint-services --service-names "com.amazonaws.us-east-1.$service" \
    --query "ServiceDetails[].[ServiceName, ServiceType[0].ServiceType]" --output text
done

aws ec2 delete-vpc-endpoints --vpc-endpoint-ids "$endpoint" --query Unsuccessful
routes
