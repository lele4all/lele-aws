"""Draw a VPC as a Mermaid diagram, from what AWS says is there and not from what we think we created.

Usage: draw_network.py [NAME]. The default is lele-shop, which setup-shop-network.sh creates.
"""

import sys
from collections import defaultdict
from ipaddress import ip_network

import boto3

ec2 = boto3.client("ec2")


def name(resource: dict, fallback: str) -> str:
    return next((tag["Value"] for tag in resource.get("Tags", []) if tag["Key"] == "Name"), fallback)


wanted = sys.argv[1] if len(sys.argv) > 1 else "lele-shop"
vpcs = ec2.describe_vpcs(Filters=[{"Name": "tag:Name", "Values": [wanted]}])["Vpcs"]
if len(vpcs) != 1:
    sys.exit(f"expected one VPC named {wanted}, found {len(vpcs)}")
vpc = vpcs[0]
here = [{"Name": "vpc-id", "Values": [vpc["VpcId"]]}]
tables = ec2.describe_route_tables(Filters=here)["RouteTables"]
main = next(table for table in tables if any(a["Main"] for a in table["Associations"]))
table_of = {a["SubnetId"]: table for table in tables for a in table["Associations"] if "SubnetId" in a}

zones = defaultdict(list)
for subnet in ec2.describe_subnets(Filters=here)["Subnets"]:
    zones[subnet["AvailabilityZone"]].append(subnet)

print("flowchart TB")
print('  internet(("Internet"))')
print(f'  subgraph vpc["{wanted} {vpc["CidrBlock"]}"]')
edges = []
for zone, subnets in sorted(zones.items()):
    print(f'    subgraph {zone}["{zone}"]')
    for number, subnet in enumerate(sorted(subnets, key=lambda s: ip_network(s["CidrBlock"]))):
        node = f"{zone}-{number}"
        table = table_of.get(subnet["SubnetId"], main)  # no association of its own: the main route table
        gateways = [route.get("GatewayId", "") for route in table["Routes"] if route.get("DestinationCidrBlock") == "0.0.0.0/0"]
        public = any(gateway.startswith("igw-") for gateway in gateways)
        print(f'      {node}["{name(subnet, "no name")}<br/>{subnet["CidrBlock"]}<br/>{"public" if public else "private"}"]')
        if public:
            edges.append(f"  {node} <--> internet")
    print("    end")
print("  end")
print("\n".join(edges))
