# Exercises — 01 Beginner

One exercise per lesson. Try each one before you open the solution. Run the commands from the repository root, with AWS
Emulator running and the profile sourced. The exercises build one VPC, `lele-exercise`, and exercise 3 deletes it.

## Exercise 1 — VPCs and subnets

Lesson: [VPCs and subnets](../01-vpcs-and-subnets.md)

1. Create a VPC with the range `10.0.0.0/8`. Why does it fail?
2. Create the VPC `lele-exercise` with `10.50.0.0/24`, and fill it with four equal subnets. How many usable addresses do
   you have in total, and how many did the split cost?
3. The VPC is full. Make room for a subnet of 251 addresses without creating a new VPC.

<details>
<summary>Solution</summary>

```bash
aws ec2 create-vpc --cidr-block 10.0.0.0/8
vpc=$(aws ec2 create-vpc --cidr-block 10.50.0.0/24 \
  --tag-specifications "ResourceType=vpc,Tags=[{Key=Name,Value=lele-exercise}]" --query Vpc.VpcId --output text)
for block in 10.50.0.0/26 10.50.0.64/26 10.50.0.128/26 10.50.0.192/26; do
  aws ec2 create-subnet --vpc-id "$vpc" --cidr-block $block --query Subnet.AvailableIpAddressCount
done
aws ec2 associate-vpc-cidr-block --vpc-id "$vpc" --cidr-block 10.51.0.0/16 --query CidrBlockAssociation.CidrBlock
aws ec2 create-subnet --vpc-id "$vpc" --cidr-block 10.51.1.0/24 --query Subnet.CidrBlock
```

```text
aws: [ERROR]: An error occurred (InvalidVpc.Range) when calling the CreateVpc operation: The CIDR '10.0.0.0/8' is invalid.
59
59
59
59
"10.51.0.0/16"
"10.51.1.0/24"
```

- **1.** A VPC is at most a `/16`.
- **2.** 4 × 59 = 236. One `/24` subnet would have 251. Each subnet costs five addresses, so 15 more are gone.
- **3.** Add a second address range to the VPC. The first one stays as it is.

</details>

## Exercise 2 — Routes

Lesson: [Route tables and the internet gateway](../02-route-tables-and-internet-gateway.md)

1. Attach an internet gateway to `lele-exercise`, and add the internet route to its **main** route table. Which subnets
   are public now?
2. Detach the gateway without deleting the route. What does the route table say, and what would a user of a web server
   notice?
3. A route table has `10.50.0.0/24 → local`, `0.0.0.0/0 → igw`, and `192.0.2.0/24 → vgw` (a VPN to the office). Where
   does a packet go to `10.50.0.9`, to `192.0.2.77`, and to `8.8.8.8`?

<details>
<summary>Solution</summary>

```bash
igw=$(aws ec2 create-internet-gateway --query InternetGateway.InternetGatewayId --output text)
aws ec2 attach-internet-gateway --internet-gateway-id "$igw" --vpc-id "$vpc"
main=$(aws ec2 describe-route-tables --filters "Name=vpc-id,Values=$vpc" --query "RouteTables[0].RouteTableId" --output text)
aws ec2 create-route --route-table-id "$main" --destination-cidr-block 0.0.0.0/0 --gateway-id "$igw"
aws ec2 detach-internet-gateway --internet-gateway-id "$igw" --vpc-id "$vpc"
aws ec2 describe-route-tables --route-table-ids "$main" \
  --query "RouteTables[0].Routes[].[DestinationCidrBlock, GatewayId, State]" --output text
aws ec2 attach-internet-gateway --internet-gateway-id "$igw" --vpc-id "$vpc"
```

```text
10.50.0.0/24    local                   active
0.0.0.0/0       igw-000000000000000a3   blackhole
```

- **1.** All five, at once, because none has an association of its own. This is the mistake that the lesson warns about.
- **2.** The state is `blackhole`: the route exists and its target is gone. Users see a timeout, not an error. On real
  AWS, the detach is refused while the VPC still has public addresses in use.
- **3.** Local, the VPN, and the internet gateway. The most specific route wins, whatever the order in the list.

On real AWS you also see a second `local` route, for the range that you added in exercise 1. AWS Emulator 1.0.1358 does
not list it.

</details>

## Exercise 3 — Drawing

Lesson: [Drawing a network](../03-drawing-a-network.md)

1. Draw `lele-exercise` with the script. What does the picture tell you about its availability?
2. Without the script: which command shows whether a subnet has an association of its own?
3. Delete the VPC. In which order must the resources go?

<details>
<summary>Solution</summary>

```bash
python3 04-networking/01-beginner/examples/draw_network.py lele-exercise
python3 04-networking/01-beginner/examples/tools/delete_vpc.py lele-exercise
```

- **1.** All subnets are in one zone and all are public. The commands in exercise 1 did not name a zone, so AWS chose one.
- **2.** `aws ec2 describe-route-tables --filters "Name=association.subnet-id,Values=SUBNET_ID"`. An empty list means
  that the subnet uses the main route table.
- **3.** Subnets first. Then detach the internet gateway and delete it. Then the VPC, and its main route table goes with
  it.

</details>
