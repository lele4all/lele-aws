# VPC endpoints

S3 and DynamoDB have public addresses. A server in a private subnet therefore cannot reach them without a way to the
internet, and many teams pay for a NAT gateway only for that. A **VPC endpoint** is a private door to an AWS service.

## Learning objectives

- Tell gateway endpoints from interface endpoints.
- Create an endpoint for S3, and find it in the route table.
- Restrict what passes through it, and calculate the saving.

## Explanation

| | Gateway endpoint | Interface endpoint (AWS PrivateLink) |
| --- | --- | --- |
| Services | S3 and DynamoDB only | Most AWS services, S3 and DynamoDB too, and services of other companies |
| How it works | A **route** to the service's public addresses that stays inside AWS | A **network interface** with a private address in your subnet |
| Protected by | An endpoint policy | An endpoint policy and a security group |
| Reachable from | This VPC only | Also from an office over VPN, and from connected VPCs |
| Price | Free | 0.01 per hour and zone, plus 0.01 per GB |

A gateway endpoint works in one region: for buckets in the same region as the VPC. The rule of thumb: create a gateway
endpoint for S3 in **every** VPC. It costs nothing.

An **endpoint policy** says what may pass through the door. It grants nothing by itself: the caller still needs its own
permissions. The default policy allows everything. A narrow one stops a hacked server from copying your data to the
attacker's own bucket, which its own credentials would allow.

### What it saves

The application runs in two zones and reads 500 GB a month from S3:

| | Fixed | Traffic | USD per month |
| --- | --- | --- | --- |
| Through NAT gateways | 2 × 32.85 = 65.70 | 500 × 0.045 = 22.50 | 88.20 |
| Interface endpoint | 2 × 7.30 = 14.60 | 500 × 0.01 = 5.00 | 19.60 |
| Gateway endpoint | 0 | 0 | **0** |

If the NAT gateways must stay for other traffic, the gateway endpoint still saves the 22.50.

## Example

The script is [`examples/endpoints.sh`](examples/endpoints.sh). The private route table knows only the VPC. Create the
endpoint for it, with a policy for one bucket
([`endpoint-media-only.json`](examples/policies/endpoint-media-only.json)):

```bash
aws ec2 create-vpc-endpoint --vpc-id "$vpc" --vpc-endpoint-type Gateway --service-name com.amazonaws.us-east-1.s3 \
  --route-table-ids "$table" --policy-document file://endpoint-media-only.json --query VpcEndpoint.VpcEndpointId --output text
aws ec2 describe-route-tables --route-table-ids "$table" \
  --query "RouteTables[0].Routes[].[DestinationCidrBlock || DestinationPrefixListId, GatewayId]" --output text
```

```text
10.20.0.0/16    local
pl-63a5400a     vpce-000000000000000b5
```

AWS added a route. Its destination is not a range but a **prefix list**: all address ranges of S3 in this region, which
AWS keeps up to date. It is more specific than `0.0.0.0/0`, so S3 traffic takes this door even when the table also has a
NAT gateway.

The application does not change at all: same bucket names, same code. On real AWS, creating the endpoint interrupts
connections to S3 that are open at that moment, so do it at a quiet time.

Ask which kinds a service offers:

```bash
for service in s3 dynamodb secretsmanager; do
  aws ec2 describe-vpc-endpoint-services --service-names "com.amazonaws.us-east-1.$service" \
    --query "ServiceDetails[].[ServiceName, ServiceType[0].ServiceType]" --output text
done
```

```text
com.amazonaws.us-east-1.s3              Gateway
com.amazonaws.us-east-1.s3              Interface
com.amazonaws.us-east-1.dynamodb        Gateway
com.amazonaws.us-east-1.secretsmanager  Interface
```

Real AWS also lists an interface endpoint for DynamoDB; the emulator does not.

### The other direction

A bucket policy can demand that requests come through your endpoint. This statement refuses everything else, even with
valid credentials:

```json
{
  "Effect": "Deny",
  "Principal": "*",
  "Action": "s3:GetObject",
  "Resource": "arn:aws:s3:::lele-shop-reports/*",
  "Condition": { "StringNotEquals": { "aws:SourceVpce": "vpce-000000000000000b5" } }
}
```

Read it twice before you use it: it also locks **you** out, on your laptop and in the console. AWS Emulator 1.0.1358
stores this policy and does not apply the condition, so you cannot test it there.

## Common mistakes

- **Creating the endpoint without route tables.** It exists, and nobody uses it. Check the routes.
- **A policy that is too narrow.** Package managers and container registries keep files in S3 too. If image downloads
  from ECR start to fail after you add an endpoint policy, that is why.
- **Blocking it in the security group.** With a gateway endpoint, S3 still has public addresses. A strict outbound rule
  must allow the prefix list.
- **An interface endpoint for everything.** Ten services in two zones cost 146 a month. A NAT gateway may be cheaper by
  then.

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--endpoints).

## Further reading

- [Gateway endpoints](https://docs.aws.amazon.com/vpc/latest/privatelink/gateway-endpoints.html)
- [Gateway endpoints for Amazon S3](https://docs.aws.amazon.com/vpc/latest/privatelink/vpc-endpoints-s3.html)
- [AWS PrivateLink pricing](https://aws.amazon.com/privatelink/pricing/)
