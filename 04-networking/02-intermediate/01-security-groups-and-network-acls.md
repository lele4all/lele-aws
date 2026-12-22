# Security groups and network ACLs

AWS has two firewalls in every VPC. They look alike, and they behave differently in one important way. Most connections
that "just time out" are explained in this lesson.

## Learning objectives

- Compare the two in scope, state, and rules.
- Explain why a network ACL needs a rule for the answer.
- Follow a connection step by step, and find what blocks it.

## Explanation

| | Security group | Network ACL |
| --- | --- | --- |
| Protects | A network interface: a server, a load balancer, a database | A whole subnet, at its border |
| State | **Stateful**: the answer to an allowed connection is allowed | **Stateless**: every packet is checked, answers too |
| Rules | Allow only | Allow and deny |
| Order | All rules together | By number; the first match decides |
| A source can be | An address range, a prefix list, or **another security group** | An address range only |
| When new | Nothing in, everything out | Denies everything. The VPC's *default* one allows everything |

**What "stateless" means in practice.** A browser connects from a random high port, for example 50000, to port 443. The
answer goes from 443 back to 50000. A security group remembers the connection and lets the answer out. A network ACL has
no memory. It needs an outbound rule for the **ephemeral ports** where answers go, 1024 to 65535.

```mermaid
sequenceDiagram
  participant C as Client, port 50000
  participant N as Network ACL (stateless)
  participant S as Security group (stateful)
  participant W as Web server, port 443
  C->>N: to port 443
  Note over N: inbound rule for 443?
  N->>S: passed on
  Note over S: inbound rule for 443?
  S->>W: request
  W->>S: answer to port 50000
  Note over S: known connection: allowed
  S->>N: passed on
  Note over N: outbound rule for 50000?
  N->>C: answer
```

**Which one should you use?** Security groups, for almost everything. They sit close to what they protect, and they can
name each other. Leave the default network ACL as it is. Add your own for the two things that security groups cannot do:
**deny** a specific range, and set a rule for a whole subnet that no server owner can bypass.

## Example

The script is [`examples/security-groups-and-nacls.sh`](examples/security-groups-and-nacls.sh). It creates a group for
web servers. A client on the internet, `203.0.113.10`, wants to reach a server in `public-a`:

```bash
web=$(aws ec2 create-security-group --group-name web --description "Web servers" --vpc-id "$vpc" --query GroupId --output text)
python3 04-networking/02-intermediate/examples/tools/can_reach.py --port 443 --from 203.0.113.10 --to public-a:web
```

```text
203.0.113.10 -> public-a:web port 443
  ok      route to an internet gateway: 0.0.0.0/0
  ok      server network ACL, inbound 443: rule 100
  BLOCKED server security group, inbound 443: no rule allows it
```

**Open port 443.** Write a description into every rule. In a year it is the only explanation left:

```bash
aws ec2 authorize-security-group-ingress --group-id "$web" --ip-permissions \
  'IpProtocol=tcp,FromPort=443,ToPort=443,IpRanges=[{CidrIp=0.0.0.0/0,Description="HTTPS from anywhere"}]'
```

```text
203.0.113.10 -> public-a:web port 443
  ok      route to an internet gateway: 0.0.0.0/0
  ok      server network ACL, inbound 443: rule 100
  ok      server security group, inbound 443: allows 0.0.0.0/0
  ok      server network ACL, answer to port 50000: rule 100
  reachable
```

Nobody wrote a rule for the answer in the security group, and none is needed.

**Now break it.** Replace the subnet's network ACL with a new one that has a single rule: allow 443 in.

```bash
acl=$(aws ec2 create-network-acl --vpc-id "$vpc" --query NetworkAcl.NetworkAclId --output text)
aws ec2 create-network-acl-entry --network-acl-id "$acl" --ingress --rule-number 100 --protocol tcp \
  --port-range From=443,To=443 --cidr-block 0.0.0.0/0 --rule-action allow
aws ec2 replace-network-acl-association --association-id "$association" --network-acl-id "$acl"
```

```text
203.0.113.10 -> public-a:web port 443
  ok      route to an internet gateway: 0.0.0.0/0
  ok      server network ACL, inbound 443: rule 100
  ok      server security group, inbound 443: allows 0.0.0.0/0
  BLOCKED server network ACL, answer to port 50000: rule *
```

The request arrives, the server answers, and the answer dies at the border of the subnet. The browser sees a timeout,
and the server's log shows a normal request. Rule `*` is the last rule of every network ACL: deny what nothing else
matched. An outbound rule for ephemeral ports repairs it:

```bash
aws ec2 create-network-acl-entry --network-acl-id "$acl" --egress --rule-number 100 --protocol tcp \
  --port-range From=1024,To=65535 --cidr-block 0.0.0.0/0 --rule-action allow
```

**Block an attacker.** A rule with a lower number is read first:

```bash
aws ec2 create-network-acl-entry --network-acl-id "$acl" --ingress --rule-number 90 --protocol tcp \
  --port-range From=443,To=443 --cidr-block 203.0.113.0/24 --rule-action deny
```

```text
203.0.113.10 -> public-a:web port 443
  ok      route to an internet gateway: 0.0.0.0/0
  BLOCKED server network ACL, inbound 443: rule 90
198.51.100.7 -> public-a:web port 443
  ok      route to an internet gateway: 0.0.0.0/0
  ok      server network ACL, inbound 443: rule 100
  ok      server security group, inbound 443: allows 0.0.0.0/0
  ok      server network ACL, answer to port 50000: rule 100
  reachable
```

The security group still says "from anywhere". It has no way to say "except". Against real attacks on a website, AWS WAF
is the better tool, because attackers change addresses.

### When a connection times out

A **timeout** usually means that a firewall or a route dropped the packet. **Connection refused** means that the packet
arrived and nothing listens on that port, so stop looking at the network. For a timeout, check in this order: the route,
the security group of the server, the security group of the client, the network ACLs in both directions. VPC Flow Logs
show accepted and rejected packets on real AWS.

## Common mistakes

- **SSH or a database open to `0.0.0.0/0` "for a minute".** Scanners find it within that minute. Use Session Manager
  instead of SSH.
- **A custom network ACL without the ephemeral ports.** The classic.
- **Numbering network ACL rules 1, 2, 3.** Use 100, 200, 300, so that something fits in between.
- **Using the default security group.** Its members may all talk to each other. Create one group per role.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--firewalls).

## Further reading

- [Security groups](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-security-groups.html)
- [Network ACLs](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-network-acls.html)
- [Security group connection tracking](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/security-group-connection-tracking.html)
