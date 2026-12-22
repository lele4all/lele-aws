# Interview preparation — Networking

Ten questions interviewers ask about VPC design, from junior to senior roles. For each one: the reasoning a good answer
shows, a common wrong answer, and the follow-up you are likely to get.

Try to answer out loud before you read, with a pen in your hand. Most networking questions are easier with a drawing.

| # | Question | Level |
| --- | --- | --- |
| 1 | [CIDR blocks](#1-how-many-addresses-does-a-24-subnet-have-on-aws) | 00 |
| 2 | [Choosing an address range](#2-how-do-you-choose-the-address-range-of-a-new-vpc) | 00 |
| 3 | [Public and private subnets](#3-what-makes-a-subnet-public) | 01 |
| 4 | [The server nobody can reach](#4-a-new-web-server-does-not-answer-from-the-internet-how-do-you-debug-it) | 01 |
| 5 | [Availability Zones](#5-why-do-you-use-more-than-one-availability-zone) | 01 |
| 6 | [Security group or network ACL](#6-what-is-the-difference-between-a-security-group-and-a-network-acl) | 02 |
| 7 | [Three tiers](#7-how-do-you-design-the-network-for-a-web-application-with-a-database) | 02 |
| 8 | [Private subnets and the internet](#8-how-does-a-server-in-a-private-subnet-download-updates) | 02 |
| 9 | [VPC endpoints](#9-what-is-a-vpc-endpoint-and-when-do-you-use-one) | 02 |
| 10 | [An expensive network](#10-the-nat-gateway-is-the-largest-line-on-the-bill-what-do-you-do) | 02 |

## 1. How many addresses does a `/24` subnet have on AWS?

**A good answer:** 256 addresses, and 251 that you can use, because AWS reserves the first four and the last one in
every subnet. The number after the slash is the count of fixed bits, so each step up halves the block.

**Common wrong answer:** "254, without the network and broadcast addresses." That is true for a normal network. AWS
takes five.

**Follow-ups:** What is the smallest subnet? (`/28`, with 11 usable addresses.) Where do addresses run out first? (Where
containers or Lambda functions each take one.)

## 2. How do you choose the address range of a new VPC?

**A good answer:** a private range that overlaps nothing that it may ever connect to: other VPCs, offices, partners. I
look at the company's list of ranges, or start one. I choose a size with room to grow, often a `/16`, because the first
range cannot be changed later, and I leave gaps between the subnets.

**Common wrong answer:** "`10.0.0.0/16`, it does not matter." It matters on the day two networks must be connected.

**Follow-ups:** The VPC is full. What now? (Add a second range.) Two VPCs overlap and must share one service. What now?
(PrivateLink works across overlapping ranges, because it connects a service and not the networks.)

## 3. What makes a subnet public?

**A good answer:** its route table has a route to an internet gateway. Nothing else: not its name, and not the setting
that assigns public addresses. A server in it also needs a public address and rules that allow the traffic.

**Common wrong answer:** "It has public IP addresses."

**Follow-ups:** Which route table does a new subnet use? (The main one, so keep that one private.) Can private subnets
of the same VPC talk to public ones? (Yes, through the local route. Only firewalls separate them.)

## 4. A new web server does not answer from the internet. How do you debug it?

**A good answer:** I ask what the client sees. A timeout means that something dropped the packet; "connection refused"
means it arrived and nothing listens. For a timeout I follow the path: an internet gateway that is attached, a route to
it, a public address, the security group, the network ACL in **both** directions. Then the server itself. Reachability
Analyzer and VPC Flow Logs confirm it.

**Common wrong answer:** "Open all ports and see if it works."

**Follow-ups:** The server's log shows the request, and the client still times out. Why? (The answer is blocked: a
network ACL without the ephemeral ports, or no route back.) Why does a security group not have that problem? (It is
stateful.)

## 5. Why do you use more than one Availability Zone?

**A good answer:** a zone is one or more data centers with their own power and network, and it can fail as a whole. With
two, the load balancer sends traffic to the healthy one. That needs subnets, servers, and a database copy in both, and
enough capacity in one to carry the load. It costs more: double resources and traffic between zones.

**Common wrong answer:** "For lower latency." Zones of a region are close together. Regions are about latency.

**Follow-ups:** Does two zones mean no downtime? (Only if every part is in both, including NAT gateways and the
database.) When is one zone fine? (Development, and work that can wait.)

## 6. What is the difference between a security group and a network ACL?

**A good answer:** a security group protects a network interface, is stateful, has only allow rules, and can name other
groups. A network ACL protects a subnet, is stateless, has allow and deny rules, and evaluates them by number. I use
security groups for everything, and a network ACL only for an explicit deny or as a second wall for a whole subnet.

**Common wrong answer:** "They do the same thing at different levels." Stateless changes how you write the rules.

**Follow-ups:** Which rules does a network ACL need for a web server? (In: 443. Out: 1024 to 65535 for the answers.) How
do you block one address? (With a network ACL. For a website, better with AWS WAF.)

## 7. How do you design the network for a web application with a database?

**A good answer:** I ask about the traffic, the availability target, and what the application calls. Then: one VPC, two
or three zones, public subnets with only the load balancer, private subnets for the application and for the database.
Security groups form a chain: the internet to `lb` on 443, `lb` to `app`, `app` to `db`. A gateway endpoint for S3. A
NAT gateway only if something must reach the internet.

**Common wrong answer:** starting with instance types. Or putting the database in a public subnet "with a strict
security group".

**Follow-ups:** Why name groups instead of address ranges? (Servers change, and neighbours in the subnet stay out.) How
do developers reach the database? (Session Manager or a VPN, never a public address.)

## 8. How does a server in a private subnet download updates?

**A good answer:** through a NAT gateway: the private route table sends `0.0.0.0/0` to it, and it lets connections out
and none in. A zonal one sits in a public subnet, and I use one per zone; a regional one covers the zones by itself.
Before I add one, I check whether endpoints or prebuilt images remove the need.

**Common wrong answer:** "Through the internet gateway." Without a public address, the server cannot use it.

**Follow-ups:** One NAT gateway for two zones: what is the risk? (If its zone fails, both lose the internet, and traffic
between zones is billed.) What about IPv6? (There is an egress-only internet gateway, without an hourly price.)

## 9. What is a VPC endpoint, and when do you use one?

**A good answer:** a private way to an AWS service. A gateway endpoint is a free route to S3 or DynamoDB, so I add it to
every VPC. An interface endpoint is a private address for one service, billed per hour and zone. I use it when traffic
must not leave AWS's network, or when it is cheaper than a NAT gateway. An endpoint policy limits which resources can be
reached.

**Common wrong answer:** "It makes S3 private." The bucket's own policy and Block Public Access do that. The endpoint
only changes the path.

**Follow-ups:** How do you allow a bucket only from your VPC? (A deny in the bucket policy unless `aws:SourceVpce`
matches, and be careful not to lock yourself out.) Can the office use your gateway endpoint over a VPN? (No. That needs
an interface endpoint.)

## 10. The NAT gateway is the largest line on the bill. What do you do?

**A good answer:** find out what goes through it. The bill separates hours from gigabytes, and VPC Flow Logs show the
destinations. Often it is S3, container images, or logs to CloudWatch. S3 and DynamoDB move to free gateway endpoints,
and busy AWS services to interface endpoints. Then I ask whether development environments need one gateway per zone.

**Common wrong answer:** "Move the servers to public subnets." It saves money and removes a wall.

**Follow-ups:** What does 1 TB through a NAT gateway cost? (About USD 45 for processing, plus the hours and any transfer
to the internet.) When is an interface endpoint more expensive? (With many services, several zones, and little traffic.)
