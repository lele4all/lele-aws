#!/usr/bin/env bash
# Security groups remember connections, network ACLs do not. Break and repair one web server to see it.
# Needs the VPC from setup-network-lab.sh.
set -euo pipefail
reach() { python3 "$(dirname "$0")/tools/can_reach.py" "$@"; }
id() { aws ec2 "$1" --filters "Name=tag:Name,Values=$2" --query "$3" --output text; }
vpc=$(id describe-vpcs lele-shop "Vpcs[0].VpcId")
subnet=$(aws ec2 describe-subnets --filters "Name=vpc-id,Values=$vpc" "Name=tag:Name,Values=public-a" \
  --query "Subnets[0].SubnetId" --output text)

# A new security group lets nothing in and everything out.
web=$(aws ec2 create-security-group --group-name web --description "Web servers" --vpc-id "$vpc" --query GroupId --output text)
aws ec2 describe-security-groups --group-ids "$web" \
  --query "SecurityGroups[0].{In: IpPermissions, Out: IpPermissionsEgress[].[IpProtocol, IpRanges[0].CidrIp]}" --output json
reach --port 443 --from 203.0.113.10 --to public-a:web

aws ec2 authorize-security-group-ingress --group-id "$web" --ip-permissions \
  'IpProtocol=tcp,FromPort=443,ToPort=443,IpRanges=[{CidrIp=0.0.0.0/0,Description="HTTPS from anywhere"}]' > /dev/null
reach --port 443 --from 203.0.113.10 --to public-a:web

# The default network ACL allows everything. A new one denies everything until you add rules.
acl=$(aws ec2 create-network-acl --vpc-id "$vpc" --query NetworkAcl.NetworkAclId --output text)
aws ec2 create-network-acl-entry --network-acl-id "$acl" --ingress --rule-number 100 --protocol tcp \
  --port-range From=443,To=443 --cidr-block 0.0.0.0/0 --rule-action allow
association=$(aws ec2 describe-network-acls --filters "Name=association.subnet-id,Values=$subnet" \
  --query "NetworkAcls[0].Associations[?SubnetId=='$subnet'].NetworkAclAssociationId" --output text)
aws ec2 replace-network-acl-association --association-id "$association" --network-acl-id "$acl" > /dev/null
reach --port 443 --from 203.0.113.10 --to public-a:web

# The request came in and the answer cannot leave: a network ACL needs a rule for each direction.
aws ec2 create-network-acl-entry --network-acl-id "$acl" --egress --rule-number 100 --protocol tcp \
  --port-range From=1024,To=65535 --cidr-block 0.0.0.0/0 --rule-action allow
reach --port 443 --from 203.0.113.10 --to public-a:web

# What only a network ACL can do: deny one address range. The lower number is read first.
aws ec2 create-network-acl-entry --network-acl-id "$acl" --ingress --rule-number 90 --protocol tcp \
  --port-range From=443,To=443 --cidr-block 203.0.113.0/24 --rule-action deny
reach --port 443 --from 203.0.113.10 --to public-a:web
reach --port 443 --from 198.51.100.7 --to public-a:web
aws ec2 describe-network-acls --network-acl-ids "$acl" \
  --query "sort_by(NetworkAcls[0].Entries, &RuleNumber)[].[Egress, RuleNumber, RuleAction, CidrBlock, PortRange.From, PortRange.To]" --output text

# Put the subnet back on the default network ACL, and delete what this script created.
default=$(aws ec2 describe-network-acls --filters "Name=vpc-id,Values=$vpc" "Name=default,Values=true" \
  --query "NetworkAcls[0].NetworkAclId" --output text)
association=$(aws ec2 describe-network-acls --network-acl-ids "$acl" \
  --query "NetworkAcls[0].Associations[0].NetworkAclAssociationId" --output text)
aws ec2 replace-network-acl-association --association-id "$association" --network-acl-id "$default" > /dev/null
aws ec2 delete-network-acl --network-acl-id "$acl"
aws ec2 delete-security-group --group-id "$web" > /dev/null
