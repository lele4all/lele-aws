# Drawing a network

Diagrams in a wiki show what somebody planned. The API shows what exists. In this lesson you read a network from
`describe` commands, draw it, and let a script do the same.

## Learning objectives

- Explore an unknown VPC with a few commands, in a sensible order.
- Tell public from private subnets by their routes.
- Generate a diagram that is never out of date.

## Explanation

When you meet a VPC for the first time, ask in this order:

| # | Question | Command |
| --- | --- | --- |
| 1 | Which VPCs are there, and with which ranges? | `describe-vpcs` |
| 2 | Which subnets, in which zones? | `describe-subnets` |
| 3 | Which route table does each subnet use? | `describe-route-tables` |
| 4 | Which gateways and endpoints lead out? | the targets in those routes |
| 5 | Who may talk to whom? | `describe-security-groups` (level 02) |

Question 3 has a trap. A subnet with no association is not listed in any route table, and it uses the **main** one. If
you only look at associations, you miss exactly the subnets that nobody thought about.

## Example

Create the network of the LeLe Shop. Level 02 uses it too:

```bash
bash 04-networking/01-beginner/examples/setup-shop-network.sh
```

```text
ready: VPC lele-shop with 4 subnets
```

Use the filters to stay in one VPC, and draw what you see on paper before you go on:

```bash
vpc=$(aws ec2 describe-vpcs --filters "Name=tag:Name,Values=lele-shop" --query "Vpcs[0].VpcId" --output text)
aws ec2 describe-subnets --filters "Name=vpc-id,Values=$vpc" \
  --query "sort_by(Subnets, &CidrBlock)[].[Tags[0].Value, CidrBlock, AvailabilityZone]" --output text
aws ec2 describe-route-tables --filters "Name=vpc-id,Values=$vpc" \
  --query "RouteTables[].{Name: Tags[0].Value, Subnets: length(Associations[?SubnetId]), Targets: Routes[].GatewayId}"
```

Then compare your drawing with the script's. [`examples/draw_network.py`](examples/draw_network.py) prints a diagram in
[Mermaid](https://mermaid.js.org/), which GitHub shows as a picture:

```bash
python3 04-networking/01-beginner/examples/draw_network.py lele-shop
```

```mermaid
flowchart TB
  internet(("Internet"))
  subgraph vpc["lele-shop 10.20.0.0/16"]
    subgraph us-east-1a["us-east-1a"]
      us-east-1a-0["public-a<br/>10.20.0.0/24<br/>public"]
      us-east-1a-1["private-a<br/>10.20.10.0/24<br/>private"]
    end
    subgraph us-east-1b["us-east-1b"]
      us-east-1b-0["public-b<br/>10.20.1.0/24<br/>public"]
      us-east-1b-1["private-b<br/>10.20.11.0/24<br/>private"]
    end
  end
  us-east-1a-0 <--> internet
  us-east-1b-0 <--> internet
```

The heart of the script is the rule from the last lesson, including the trap:

```python
table = table_of.get(subnet["SubnetId"], main)  # no association of its own: the main route table
gateways = [route.get("GatewayId", "") for route in table["Routes"] if route.get("DestinationCidrBlock") == "0.0.0.0/0"]
public = any(gateway.startswith("igw-") for gateway in gateways)
```

It ignores the names of the subnets. If somebody adds an internet route to the private table, the next drawing says so.

Delete the network with [`examples/cleanup-shop-network.sh`](examples/cleanup-shop-network.sh), or keep it for level 02.
The cleanup uses [`examples/tools/delete_vpc.py`](examples/tools/delete_vpc.py), which deletes a VPC and its network
resources in the right order. Read it before you use it on anything that matters.

## Common mistakes

- **Forgetting the VPC filter.** The default VPC and every other VPC in the region appear in the same list.
- **Forgetting the region.** An empty answer often means that you look in the wrong one.
- **Keeping the diagram by hand.** Generate it, or accept that it is wrong.

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--drawing).

## Further reading

- [How Amazon VPC works](https://docs.aws.amazon.com/vpc/latest/userguide/how-it-works.html)
- [`aws ec2 describe-route-tables`](https://docs.aws.amazon.com/cli/latest/reference/ec2/describe-route-tables.html)
