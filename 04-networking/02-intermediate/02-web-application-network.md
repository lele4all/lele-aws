# A network for a web application

A load balancer, an application, and a database: most systems you will meet have this shape, and most cloud interviews
ask you to draw it. This lesson builds its rules and tests the paths that must exist, and the ones that must not.

## Learning objectives

- Place each tier in the right kind of subnet.
- Connect tiers with security groups that name each other.
- Weigh the ways a private subnet can reach the outside.

## Explanation

```mermaid
flowchart TB
  user(["Customers"]) -->|443| lb
  subgraph vpc["VPC lele-shop, in two Availability Zones"]
    subgraph public["Public subnets"]
      lb["Load balancer<br/>group lb"]
    end
    subgraph private["Private subnets"]
      app["Application<br/>group app"]
      db[("PostgreSQL<br/>group db")]
    end
    lb -->|8000| app
    app -->|5432| db
  end
```

**Only the load balancer is public.** It is the one part that customers must reach. The application gets requests from
it and needs no public address. The database is reached by the application alone. A database in a public subnet is one
wrong rule away from the whole internet. In a private subnet it takes two mistakes.

**Everything exists twice**, once per Availability Zone. If one zone fails, the load balancer sends all requests to the
other.

**Groups name groups.** The rule of the database does not say "from 10.20.10.0/24". It says "from members of the group
`app`". Servers come and go and change their addresses, and the rule stays right. It is also narrower: something else in
the same subnet does not get in.

### Ways out for private subnets

The application may need the internet, for example to call a payment provider:

| Way out | Fixed cost per month | Per GB | Good for |
| --- | --- | --- | --- |
| None | 0 | 0 | Databases, and everything that needs nothing |
| Gateway endpoint (next lesson) | 0 | 0 | S3 and DynamoDB only |
| Interface endpoint | 7.30 per service and zone | 0.01 | A few other AWS services |
| NAT gateway | 32.85 per zone | 0.045 | The internet, and everything else |
| Public address on the server | 3.65 per address | 0 | Small tests. The server is then one rule away from the internet |

(730 hours a month. Data transfer to the internet costs extra in every case.)

A classic NAT gateway lives in one zone, so a resilient design has one in each. A newer **regional** NAT gateway covers
the zones of the VPC by itself and needs no public subnet. Level 03 builds one on real AWS.

## Example

The script is [`examples/web-and-database.sh`](examples/web-and-database.sh). It creates the three groups. The source of
the second and third rules is a group:

```bash
aws ec2 authorize-security-group-ingress --group-id "$app" --ip-permissions \
  "IpProtocol=tcp,FromPort=8000,ToPort=8000,UserIdGroupPairs=[{GroupId=$lb,Description=\"From the load balancer\"}]"
aws ec2 authorize-security-group-ingress --group-id "$db" --ip-permissions \
  "IpProtocol=tcp,FromPort=5432,ToPort=5432,UserIdGroupPairs=[{GroupId=$app,Description=\"From the application\"}]"
aws ec2 describe-security-group-rules --filters "Name=group-id,Values=$lb,$app,$db" \
  --query "SecurityGroupRules[?!IsEgress].[Description, FromPort, CidrIpv4 || 'a group']" --output text | sort
```

```text
Customers               443     0.0.0.0/0
From the application    5432    a group
From the load balancer  8000    a group
```

Three rules, and the list reads like the diagram. Follow a request from the application to the database, in the other
zone:

```bash
python3 04-networking/02-intermediate/examples/tools/can_reach.py --port 5432 --from private-b:app --to private-a:db
```

```text
private-b:app -> private-a:db port 5432
  ok      client security group, outbound 5432: allows 0.0.0.0/0
  ok      client network ACL, outbound 5432: rule 100
  ok      route: local
  ok      server network ACL, inbound 5432: rule 100
  ok      server security group, inbound 5432: allows the group app
  ok      server network ACL, answer to port 50000: rule 100
  ok      client network ACL, answer to port 50000: rule 100
  reachable
```

The paths that must **not** exist matter more. The internet and the load balancer try to reach the database:

```text
203.0.113.10 -> private-a:db port 5432
  BLOCKED route to an internet gateway: the subnet is private
public-a:lb -> private-a:db port 5432
  ok      client security group, outbound 5432: allows 0.0.0.0/0
  ok      client network ACL, outbound 5432: rule 100
  ok      route: local
  ok      server network ACL, inbound 5432: rule 100
  BLOCKED server security group, inbound 5432: no rule allows it
```

Two different walls. If somebody takes over the load balancer, the database is still closed. Notice the `route: local`
line: inside a VPC, **every** subnet can route to every other one. Private does not mean isolated from its neighbours.
Between tiers, only the rules protect you.

Groups that name each other must be deleted in order. The script tries the wrong one first:

```text
aws: [ERROR]: An error occurred (DependencyViolation) when calling the DeleteSecurityGroup operation: resource sg-000000000000000ae has a dependent object
exit code: 254
```

## Common mistakes

- **Address ranges between tiers.** They break when a subnet is added, and they let neighbours in. Name the group.
- **One group for everything.** `app` and `db` in the same group means that no rule can separate them.
- **A NAT gateway by reflex.** First list what the application really calls. Often it is S3 and two AWS services.
- **Forgetting traffic between zones.** It costs USD 0.01 per GB in each direction. It is the price of resilience, and
  it belongs in the estimate.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--design).

## Further reading

- [Example: VPC with servers in private subnets and NAT](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-example-private-subnets-nat.html)
- [Regional NAT gateways](https://docs.aws.amazon.com/vpc/latest/userguide/nat-gateways-regional.html)
- [Amazon VPC pricing](https://aws.amazon.com/vpc/pricing/)
