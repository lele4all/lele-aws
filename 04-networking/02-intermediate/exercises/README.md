# Exercises — 02 Intermediate

One exercise per lesson. Try each one before you open the solution. Run
[`setup-network-lab.sh`](../examples/setup-network-lab.sh) first, and the commands from the repository root.

The solutions use this shortcut:

```bash
reach() { python3 04-networking/02-intermediate/examples/tools/can_reach.py "$@"; }
vpc=$(aws ec2 describe-vpcs --filters "Name=tag:Name,Values=lele-shop" --query "Vpcs[0].VpcId" --output text)
```

## Exercise 1 — Firewalls

Lesson: [Security groups and network ACLs](../01-security-groups-and-network-acls.md)

1. Create the groups `app` and `db`, and let `app` reach `db` on port 5432. Check it from `private-a` to `private-b`.
2. The security team wants a second wall: a network ACL on `private-b` that accepts port 5432 only from `private-a`.
   Create it with **one** rule, and check again. What is missing?
3. With your network ACL in place, can an application server in `private-b` reach a database in the same subnet? Predict
   first.

<details>
<summary>Solution</summary>

```bash
app=$(aws ec2 create-security-group --group-name app --description "Application" --vpc-id "$vpc" --query GroupId --output text)
db=$(aws ec2 create-security-group --group-name db --description "Database" --vpc-id "$vpc" --query GroupId --output text)
aws ec2 authorize-security-group-ingress --group-id "$db" --protocol tcp --port 5432 --source-group "$app"
reach --port 5432 --from private-a:app --to private-b:db     # reachable

acl=$(aws ec2 create-network-acl --vpc-id "$vpc" --query NetworkAcl.NetworkAclId --output text)
aws ec2 create-network-acl-entry --network-acl-id "$acl" --ingress --rule-number 100 --protocol tcp \
  --port-range From=5432,To=5432 --cidr-block 10.20.10.0/24 --rule-action allow
subnet=$(aws ec2 describe-subnets --filters "Name=vpc-id,Values=$vpc" "Name=tag:Name,Values=private-b" \
  --query "Subnets[0].SubnetId" --output text)
association=$(aws ec2 describe-network-acls --filters "Name=association.subnet-id,Values=$subnet" \
  --query "NetworkAcls[0].Associations[?SubnetId=='$subnet'].NetworkAclAssociationId" --output text)
aws ec2 replace-network-acl-association --association-id "$association" --network-acl-id "$acl"
reach --port 5432 --from private-a:app --to private-b:db
```

```text
private-a:app -> private-b:db port 5432
  ok      client security group, outbound 5432: allows 0.0.0.0/0
  ok      client network ACL, outbound 5432: rule 100
  ok      route: local
  ok      server network ACL, inbound 5432: rule 100
  ok      server security group, inbound 5432: allows the group app
  BLOCKED server network ACL, answer to port 50000: rule *
```

**2.** The answer. Add the outbound rule:

```bash
aws ec2 create-network-acl-entry --network-acl-id "$acl" --egress --rule-number 100 --protocol tcp \
  --port-range From=1024,To=65535 --cidr-block 10.20.10.0/24 --rule-action allow
reach --port 5432 --from private-a:app --to private-b:db     # reachable
```

**3.** Yes. A network ACL guards the border of the subnet, and this traffic does not cross it. Only the security group
is asked:

```text
private-b:app -> private-b:db port 5432
  ok      client security group, outbound 5432: allows 0.0.0.0/0
  ok      route: local
  ok      server security group, inbound 5432: allows the group app
  reachable
```

Run `setup-network-lab.sh` again to reset the network.

</details>

## Exercise 2 — Design

Lesson: [A network for a web application](../02-web-application-network.md)

No commands here. Write the answers as if a colleague will review them.

1. The shop adds a **worker** that reads jobs from SQS, writes to the database, and accepts no connections. In which
   subnet does it go, and which security group rules does it need?
2. The worker also sends emails through a provider on the internet. The company allows no public addresses on servers.
   Name two designs, and compare the cost per month for two zones and 20 GB.
3. A colleague wants to connect to the production database from their laptop, and proposes to move it to a public subnet
   with a rule for the office address. What do you answer?

<details>
<summary>Solution</summary>

- **1.** A private subnet. A group `worker` with **no** inbound rules, because it starts every connection itself. The
  group `db` gets a second inbound rule: 5432 from `worker`. The worker needs a way to SQS: an interface endpoint, or a
  NAT gateway.
- **2.** NAT gateways in both zones: 65.70 + 20 × 0.045 = 66.60, and they also carry the SQS traffic. Or Amazon SES
  through an interface endpoint instead of the outside provider: two endpoints (SES and SQS) in two zones are 4 × 7.30 =
  29.20 plus a few cents. One NAT gateway in a single zone, 33.75, is a third option, and a failure of that zone then
  stops the emails of both.
- **3.** No. The database would depend on one rule that somebody will widen on a bad day, and an office address is
  shared by everybody in the office. Use Session Manager port forwarding through a server in the private subnet, or a
  VPN. Both check a person's identity and leave a log. And ask what they need: often it is a read-only copy.

</details>

## Exercise 3 — Endpoints

Lesson: [VPC endpoints](../03-vpc-endpoints.md)

1. Create a gateway endpoint for DynamoDB for the private route table. Which policy does it have if you do not name one?
2. The application in `private-a` still gets a timeout for a table in `eu-west-1`. Why?
3. An audit finds that a server could copy customer data to any bucket on the internet, using keys that an attacker
   brings along. The server only needs `lele-shop-media`. What stops it?

<details>
<summary>Solution</summary>

```bash
table=$(aws ec2 describe-route-tables --filters "Name=vpc-id,Values=$vpc" "Name=tag:Name,Values=private" \
  --query "RouteTables[0].RouteTableId" --output text)
endpoint=$(aws ec2 create-vpc-endpoint --vpc-id "$vpc" --vpc-endpoint-type Gateway \
  --service-name com.amazonaws.us-east-1.dynamodb --route-table-ids "$table" --query VpcEndpoint.VpcEndpointId --output text)
aws ec2 describe-vpc-endpoints --vpc-endpoint-ids "$endpoint" --query "VpcEndpoints[0].PolicyDocument" --output text
```

```text
{"Version":"2008-10-17","Statement":[{"Effect":"Allow","Principal":"*","Action":"*","Resource":"*"}]}
```

- **1.** Everything is allowed.
- **2.** A gateway endpoint covers its own region. Traffic to another region needs a NAT gateway, or a design that keeps
  the table in the same region.
- **3.** An endpoint policy that allows only `lele-shop-media`, on a subnet with no other way out. IAM policies on the
  server's role do not help, because the attacker uses other credentials. The endpoint policy applies to every request
  that passes through, whoever signed it.

Delete the lab with `bash 04-networking/02-intermediate/examples/cleanup-network-lab.sh`.

</details>
