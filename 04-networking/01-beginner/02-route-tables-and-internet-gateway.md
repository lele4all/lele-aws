# Route tables and the internet gateway

There is no "public" switch on a subnet. A subnet is public because of **one route**. This lesson adds that route to one
of two identical subnets.

## Learning objectives

- Read a route table, and say which route a packet takes.
- List everything a server needs before the internet can reach it.
- Explain what the main route table does, and why to leave it alone.

## Explanation

A **route table** is a list of destinations and targets. When a packet leaves a subnet, AWS picks the **most specific**
route that matches its destination:

| Destination | Target | Meaning |
| --- | --- | --- |
| `10.31.0.0/16` | `local` | Inside the VPC: deliver directly. This route always exists |
| `0.0.0.0/0` | `igw-…` | Everything else: to the internet gateway |

A packet to `10.31.2.9` matches both, and `/16` is more specific than `/0`, so it stays inside.

An **internet gateway** (IGW) connects a VPC to the internet. A VPC has at most one. It is redundant and free, and it
does nothing until a route points to it.

- A subnet is **public** if its route table has a route to an internet gateway.
- A subnet is **private** if it does not.

Every VPC has a **main route table**, used by each subnet without an association of its own. Keep it without an internet
route. Then a subnet that somebody creates in a hurry is private, and not public by accident.

For a server to be reachable from the internet, **all** of this must be true:

```mermaid
flowchart LR
  a["Internet gateway<br/>attached to the VPC"] --> b["Route 0.0.0.0/0<br/>to the gateway"] --> c["Public IP address<br/>on the server"] --> d["Security group and<br/>network ACL allow it"]
```

Miss one, and the connection times out without an error message. That is why this list is worth knowing by heart.

## Example

The script is [`examples/routes.sh`](examples/routes.sh). It creates a VPC with two subnets, and reads the main route
table that came with it:

```bash
main=$(aws ec2 describe-route-tables --filters "Name=vpc-id,Values=$vpc" "Name=association.main,Values=true" \
  --query "RouteTables[0].RouteTableId" --output text)
aws ec2 describe-route-tables --route-table-ids "$main" \
  --query "RouteTables[0].Routes[].[DestinationCidrBlock, GatewayId, State]" --output text
```

```text
10.31.0.0/16    local   active
```

Create the gateway and a route table for public subnets. The order matters: before the gateway is attached, AWS refuses
the route:

```bash
igw=$(aws ec2 create-internet-gateway --query InternetGateway.InternetGatewayId --output text)
table=$(aws ec2 create-route-table --vpc-id "$vpc" --query RouteTable.RouteTableId --output text)
aws ec2 create-route --route-table-id "$table" --destination-cidr-block 0.0.0.0/0 --gateway-id "$igw" || echo "exit code: $?"
```

```text
aws: [ERROR]: An error occurred (InvalidParameterValue) when calling the CreateRoute operation: route table rtb-000000000000000a8 and network gateway igw-000000000000000a7 belong to different networks
exit code: 254
```

Attach it, add the route, and give the table to **one** subnet:

```bash
aws ec2 attach-internet-gateway --internet-gateway-id "$igw" --vpc-id "$vpc"
aws ec2 create-route --route-table-id "$table" --destination-cidr-block 0.0.0.0/0 --gateway-id "$igw" --query Return
aws ec2 associate-route-table --route-table-id "$table" --subnet-id "$public"
aws ec2 modify-subnet-attribute --subnet-id "$public" --map-public-ip-on-launch
```

```text
true
```

The route table and the two subnets now look like this:

```text
10.31.0.0/16    local                   active
0.0.0.0/0       igw-000000000000000a7   active

public      10.31.1.0/24    True
private     10.31.2.0/24    False
```

`--map-public-ip-on-launch` gives a public address to each server that starts in the subnet. It does not make the subnet
public: without the route, that address is useless. On real AWS, every public IPv4 address costs USD 0.005 per hour,
about 3.65 a month, used or not.

### What about private subnets that need to download something?

A server in a private subnet cannot reach the internet either, and it may need software updates. A **NAT gateway** lets
connections out and none in. It costs about USD 33 a month before the first byte (topic 01), so level 02 first shows
when you can avoid it, and level 03 builds one on real AWS.

## Common mistakes

- **Adding `0.0.0.0/0` to the main route table.** Every subnet without its own association becomes public.
- **A route table without an association.** It exists, looks right, and does nothing.
- **Trusting the name.** A subnet called `private-a` with a route to an internet gateway is public. Look at the route.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--routes).

## Further reading

- [Route tables](https://docs.aws.amazon.com/vpc/latest/userguide/VPC_Route_Tables.html)
- [Internet gateways](https://docs.aws.amazon.com/vpc/latest/userguide/VPC_Internet_Gateway.html)
