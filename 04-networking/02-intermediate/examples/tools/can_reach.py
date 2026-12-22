"""Can a client open a TCP connection to a server in the VPC lele-shop? Answer from the rules, without sending traffic.

The emulator stores network rules and moves no packets, so this tool reads the rules and applies them in the order that
AWS does. It covers what the lessons use: IPv4, TCP, one VPC, and security group rules with address ranges or groups.
On real AWS, use VPC Reachability Analyzer.

  can_reach.py --port 443 --from 203.0.113.10 --to public-a:web
  can_reach.py --port 5432 --from private-a:app --to private-b:db

A place inside the VPC is SUBNET:SECURITY-GROUP. The client's own port is a random high one: 50000 stands for it here.
"""

import argparse
import sys
from ipaddress import ip_address, ip_network

import boto3

VPC_NAME = "lele-shop"
CLIENT_PORT = 50000
ec2 = boto3.client("ec2")


def one(items: list[dict], what: str) -> dict:
    if len(items) != 1:
        sys.exit(f"expected one {what}, found {len(items)}")
    return items[0]


class Place:
    """One end of the connection: an address on the internet, or a subnet and a security group in the VPC."""

    def __init__(self, text: str):
        self.text, self.inside = text, ":" in text
        if not self.inside:
            self.address = ip_address(text)
            return
        subnet_name, group_name = text.split(":")
        vpc = one(ec2.describe_vpcs(Filters=[{"Name": "tag:Name", "Values": [VPC_NAME]}])["Vpcs"], f"VPC {VPC_NAME}")
        here = {"Name": "vpc-id", "Values": [vpc["VpcId"]]}
        subnets = ec2.describe_subnets(Filters=[here, {"Name": "tag:Name", "Values": [subnet_name]}])["Subnets"]
        self.subnet = one(subnets, f"subnet {subnet_name}")
        self.address = ip_network(self.subnet["CidrBlock"])[10]  # any usable address of the subnet
        groups = ec2.describe_security_groups(Filters=[here, {"Name": "group-name", "Values": [group_name]}])
        self.group = one(groups["SecurityGroups"], f"security group {group_name}")
        by_subnet = {"Name": "association.subnet-id", "Values": [self.subnet["SubnetId"]]}
        self.acl = one(ec2.describe_network_acls(Filters=[by_subnet])["NetworkAcls"], "network ACL")
        tables = ec2.describe_route_tables(Filters=[by_subnet])["RouteTables"]
        if not tables:  # no association of its own: the main route table
            tables = ec2.describe_route_tables(Filters=[here, {"Name": "association.main", "Values": ["true"]}])["RouteTables"]
        self.table = one(tables, "route table")

    def has_internet_route(self) -> bool:
        return any(
            route.get("DestinationCidrBlock") == "0.0.0.0/0" and route.get("GatewayId", "").startswith("igw-")
            for route in self.table["Routes"]
        )

    def acl_allows(self, other: "Place", port: int, outbound: bool) -> tuple[bool, str]:
        """Network ACL: the first matching rule decides, in number order."""
        for rule in sorted(self.acl["Entries"], key=lambda entry: entry["RuleNumber"]):
            ports = rule.get("PortRange", {"From": 0, "To": 65535})
            if (
                rule["Egress"] == outbound
                and rule["Protocol"] in ("-1", "6")
                and "CidrBlock" in rule
                and other.address in ip_network(rule["CidrBlock"])
                and ports["From"] <= port <= ports["To"]
            ):
                number = "*" if rule["RuleNumber"] == 32767 else rule["RuleNumber"]
                return rule["RuleAction"] == "allow", f"rule {number}"
        return False, "no rule"

    def group_allows(self, other: "Place", port: int, outbound: bool) -> tuple[bool, str]:
        """Security group: any matching rule allows, and there are no deny rules."""
        for rule in self.group["IpPermissionsEgress" if outbound else "IpPermissions"]:
            if rule["IpProtocol"] != "-1" and not (rule["IpProtocol"] == "tcp" and rule["FromPort"] <= port <= rule["ToPort"]):
                continue
            for block in rule.get("IpRanges", []):
                if other.address in ip_network(block["CidrIp"]):
                    return True, f"allows {block['CidrIp']}"
            for pair in rule.get("UserIdGroupPairs", []):
                if other.inside and pair["GroupId"] == other.group["GroupId"]:
                    return True, f"allows the group {other.group['GroupName']}"
        return False, "no rule allows it"


def checks(client: Place, server: Place, port: int):
    """Yield every check on the way there and back, as (name, passed, reason)."""
    crosses_subnets = not client.inside or client.subnet["SubnetId"] != server.subnet["SubnetId"]
    if client.inside:
        yield f"client security group, outbound {port}", *client.group_allows(server, port, outbound=True)
        if crosses_subnets:
            yield f"client network ACL, outbound {port}", *client.acl_allows(server, port, outbound=True)
        yield "route", True, "local"
    else:
        routed = server.has_internet_route()
        yield "route to an internet gateway", routed, "0.0.0.0/0" if routed else "the subnet is private"
    if crosses_subnets:  # network ACLs guard the border of a subnet, not the traffic inside it
        yield f"server network ACL, inbound {port}", *server.acl_allows(client, port, outbound=False)
    yield f"server security group, inbound {port}", *server.group_allows(client, port, outbound=False)
    # The answer. Security groups remember the connection; network ACLs do not.
    if crosses_subnets:
        yield f"server network ACL, answer to port {CLIENT_PORT}", *server.acl_allows(client, CLIENT_PORT, outbound=True)
        if client.inside:
            yield f"client network ACL, answer to port {CLIENT_PORT}", *client.acl_allows(server, CLIENT_PORT, outbound=False)


parser = argparse.ArgumentParser(description="Can a client open a TCP connection to a server in the VPC lele-shop?")
parser.add_argument("--port", type=int, required=True)
parser.add_argument("--from", dest="client", required=True, help="an address, or SUBNET:SECURITY-GROUP")
parser.add_argument("--to", dest="server", required=True, help="SUBNET:SECURITY-GROUP")
options = parser.parse_args()
if ":" not in options.server:
    parser.error("--to must be SUBNET:SECURITY-GROUP")
print(f"{options.client} -> {options.server} port {options.port}")
for check, passed, reason in checks(Place(options.client), Place(options.server), options.port):
    print(f"  {'ok     ' if passed else 'BLOCKED'} {check}: {reason}")
    if not passed:
        break
else:
    print("  reachable")
