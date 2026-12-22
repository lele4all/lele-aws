"""Delete a VPC, found by its Name tag, with the network resources in it. This cannot be undone.

AWS refuses to delete a VPC that is in use, so the order matters: first what uses the subnets, then the subnets,
then what belongs to the VPC. Instances, load balancers, and databases are not handled: AWS stops the script instead.
"""

import sys

import boto3

if len(sys.argv) != 2:
    sys.exit("usage: delete_vpc.py NAME")
ec2 = boto3.client("ec2")


def in_vpc(operation: str, result: str, key: str = "vpc-id") -> list[dict]:
    """Return every resource of one kind that is in the VPC, over all pages."""
    pages = ec2.get_paginator(operation).paginate(Filters=[{"Name": key, "Values": [vpc]}])
    return [item for page in pages for item in page[result]]


vpcs = ec2.describe_vpcs(Filters=[{"Name": "tag:Name", "Values": [sys.argv[1]]}])["Vpcs"]
if len(vpcs) > 1:
    sys.exit(f"{len(vpcs)} VPCs are named {sys.argv[1]}: delete them one by one")
for vpc in [found["VpcId"] for found in vpcs]:
    endpoints = [item["VpcEndpointId"] for item in in_vpc("describe_vpc_endpoints", "VpcEndpoints")]
    if endpoints:
        ec2.delete_vpc_endpoints(VpcEndpointIds=endpoints)
    for subnet in in_vpc("describe_subnets", "Subnets"):
        ec2.delete_subnet(SubnetId=subnet["SubnetId"])
    for table in in_vpc("describe_route_tables", "RouteTables"):
        if not any(association["Main"] for association in table["Associations"]):
            ec2.delete_route_table(RouteTableId=table["RouteTableId"])
    for acl in in_vpc("describe_network_acls", "NetworkAcls"):
        if not acl["IsDefault"]:
            ec2.delete_network_acl(NetworkAclId=acl["NetworkAclId"])
    # Groups can refer to each other, so remove all their inbound rules before deleting any group.
    groups = [group for group in in_vpc("describe_security_groups", "SecurityGroups") if group["GroupName"] != "default"]
    for group in groups:
        if group["IpPermissions"]:
            ec2.revoke_security_group_ingress(GroupId=group["GroupId"], IpPermissions=group["IpPermissions"])
    for group in groups:
        ec2.delete_security_group(GroupId=group["GroupId"])
    for gateway in in_vpc("describe_internet_gateways", "InternetGateways", "attachment.vpc-id"):
        ec2.detach_internet_gateway(InternetGatewayId=gateway["InternetGatewayId"], VpcId=vpc)
        ec2.delete_internet_gateway(InternetGatewayId=gateway["InternetGatewayId"])
    ec2.delete_vpc(VpcId=vpc)
    print(f"deleted the VPC {sys.argv[1]}")
