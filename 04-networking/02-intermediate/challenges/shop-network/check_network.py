"""Check your solution of the shop network challenge. Do not change this file.

It reads the VPC named lele-shop-prod with describe calls and changes nothing: python3 check_network.py
"""

import sys
from ipaddress import ip_network

import boto3

TAKEN = {"the office": "10.0.0.0/16", "the VPC lele-shop": "10.20.0.0/16"}
TIERS = ("public", "app", "data")
EVERYWHERE = ("0.0.0.0/0", "::/0")
ec2 = boto3.client("ec2")
failures = 0


def check(name: str, ok: bool, detail: object = "") -> bool:
    global failures
    failures += not ok
    print(("ok    " if ok else "FAIL  ") + name + ("" if ok else f": {detail}"))
    return ok


def tag(resource: dict, key: str) -> str:
    return next((item["Value"] for item in resource.get("Tags", []) if item["Key"] == key), "")


vpcs = ec2.describe_vpcs(Filters=[{"Name": "tag:Name", "Values": ["lele-shop-prod"]}])["Vpcs"]
if not check("there is one VPC named lele-shop-prod", len(vpcs) == 1, f"found {len(vpcs)}"):
    sys.exit(1)
vpc = vpcs[0]
here = [{"Name": "vpc-id", "Values": [vpc["VpcId"]]}]
block = ip_network(vpc["CidrBlock"])
clashes = [who for who, cidr in TAKEN.items() if block.overlaps(ip_network(cidr))]
check("its address range overlaps no other network", not clashes, f"overlaps {clashes}")

# Subnets
subnets = {tier: [] for tier in TIERS}
strays = []
for subnet in ec2.describe_subnets(Filters=here)["Subnets"]:
    subnets.get(tag(subnet, "Tier"), strays).append(subnet)
check("every subnet has the tag Tier: public, app, or data", not strays, [s["SubnetId"] for s in strays])
for tier in TIERS:
    zones = {subnet["AvailabilityZone"] for subnet in subnets[tier]}
    check(f"the {tier} tier is in two Availability Zones", len(zones) >= 2, sorted(zones))
small = [s["CidrBlock"] for s in subnets["app"] if ip_network(s["CidrBlock"]).num_addresses - 5 < 1000]
check("each app subnet has room for 1,000 addresses", bool(subnets["app"]) and not small, small)

# Routes
tables = ec2.describe_route_tables(Filters=here)["RouteTables"]
main = next(table for table in tables if any(a["Main"] for a in table["Associations"]))
table_of = {a["SubnetId"]: table for table in tables for a in table["Associations"] if "SubnetId" in a}


def reaches_internet(table: dict) -> bool:
    return any(
        route.get("DestinationCidrBlock") in EVERYWHERE and route.get("GatewayId", "").startswith("igw-")
        for route in table["Routes"]
    )


def tables_for(tier: str) -> list[dict]:
    return [table_of.get(subnet["SubnetId"], main) for subnet in subnets[tier]]


check("public subnets have a route to an internet gateway", bool(subnets["public"]) and all(map(reaches_internet, tables_for("public"))), "missing")
exposed = [tier for tier in ("app", "data") if any(map(reaches_internet, tables_for(tier)))]
check("app and data subnets have none", not exposed, f"{exposed} can reach the internet gateway")
check("a subnet that somebody adds later is private by default", not reaches_internet(main), "the main route table is public")

# Endpoint
endpoints = [
    endpoint
    for endpoint in ec2.describe_vpc_endpoints(Filters=here)["VpcEndpoints"]
    if endpoint["ServiceName"].endswith(".s3") and endpoint["VpcEndpointType"] == "Gateway"
]
connected = {table for endpoint in endpoints for table in endpoint.get("RouteTableIds", [])}
app_tables = {table["RouteTableId"] for table in tables_for("app")}
data_tables = {table["RouteTableId"] for table in tables_for("data")}
check("app subnets reach S3 through a gateway endpoint", bool(app_tables) and app_tables <= connected, "not all of them do")
check("data subnets do not", bool(data_tables) and not data_tables & connected, "they share a route table or an endpoint")

# Security groups
groups = {group["GroupName"]: group for group in ec2.describe_security_groups(Filters=here)["SecurityGroups"]}
missing = [name for name in ("lb", "app", "db") if name not in groups]
if check("the security groups lb, app, and db exist", not missing, f"missing {missing}"):

    def sources(name: str, port: int) -> list[str] | str:
        """The sources that may use this port. A text instead, if the group has no rule or opens anything else."""
        rules = groups[name]["IpPermissions"]
        if not rules or any((r["IpProtocol"], r.get("FromPort"), r.get("ToPort")) != ("tcp", port, port) for r in rules):
            return "no inbound rule, or a rule for something else"
        found = [item["CidrIp"] for rule in rules for item in rule.get("IpRanges", [])]
        found += [item["CidrIpv6"] for rule in rules for item in rule.get("Ipv6Ranges", [])]
        found += [item["PrefixListId"] for rule in rules for item in rule.get("PrefixListIds", [])]
        return found + [item["GroupId"] for rule in rules for item in rule.get("UserIdGroupPairs", [])]

    lb = sources("lb", 443)
    check("lb accepts 443 from the internet and nothing else", isinstance(lb, list) and set(lb) <= set(EVERYWHERE), lb)
    app = sources("app", 8000)
    check("app accepts 8000 from lb and nothing else", app == [groups["lb"]["GroupId"]], app)
    db = sources("db", 5432)
    check("db accepts 5432 from app and nothing else", db == [groups["app"]["GroupId"]], db)
    check("db cannot start connections", not groups["db"]["IpPermissionsEgress"], "it has outbound rules")
    rules = ec2.describe_security_group_rules(
        Filters=[{"Name": "group-id", "Values": [groups[name]["GroupId"] for name in ("lb", "app", "db")]}]
    )["SecurityGroupRules"]
    silent = [rule["SecurityGroupRuleId"] for rule in rules if not rule["IsEgress"] and not rule.get("Description")]
    check("every inbound rule says why it exists", not silent, silent)
sys.exit(1 if failures else 0)
