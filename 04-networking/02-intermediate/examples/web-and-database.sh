#!/usr/bin/env bash
# A load balancer, an application, and a database: three security groups that name each other.
# Needs the VPC from setup-network-lab.sh.
set -euo pipefail
reach() { python3 "$(dirname "$0")/tools/can_reach.py" "$@"; }
vpc=$(aws ec2 describe-vpcs --filters "Name=tag:Name,Values=lele-shop" --query "Vpcs[0].VpcId" --output text)

group() { aws ec2 create-security-group --group-name "$1" --description "$2" --vpc-id "$vpc" --query GroupId --output text; }
lb=$(group lb "Load balancer")
app=$(group app "Application servers")
db=$(group db "PostgreSQL")

# The source of the second and third rules is a group, not an address range.
aws ec2 authorize-security-group-ingress --group-id "$lb" --ip-permissions \
  'IpProtocol=tcp,FromPort=443,ToPort=443,IpRanges=[{CidrIp=0.0.0.0/0,Description="Customers"}]' > /dev/null
aws ec2 authorize-security-group-ingress --group-id "$app" --ip-permissions \
  "IpProtocol=tcp,FromPort=8000,ToPort=8000,UserIdGroupPairs=[{GroupId=$lb,Description=\"From the load balancer\"}]" > /dev/null
aws ec2 authorize-security-group-ingress --group-id "$db" --ip-permissions \
  "IpProtocol=tcp,FromPort=5432,ToPort=5432,UserIdGroupPairs=[{GroupId=$app,Description=\"From the application\"}]" > /dev/null
aws ec2 describe-security-group-rules --filters "Name=group-id,Values=$lb,$app,$db" \
  --query "SecurityGroupRules[?!IsEgress].[Description, FromPort, CidrIpv4 || 'a group']" --output text | sort

# The path of a customer's request, hop by hop.
reach --port 443 --from 203.0.113.10 --to public-a:lb
reach --port 8000 --from public-a:lb --to private-b:app
reach --port 5432 --from private-b:app --to private-a:db

# And the shortcuts that must not exist.
reach --port 5432 --from 203.0.113.10 --to private-a:db
reach --port 5432 --from public-a:lb --to private-a:db

# A group that another group names cannot be deleted first.
aws ec2 delete-security-group --group-id "$app" || echo "exit code: $?"
for id in "$db" "$app" "$lb"; do aws ec2 delete-security-group --group-id "$id" > /dev/null; done
