# How AWS charges

AWS bills by use: per hour, per gigabyte, per request. That is cheap for small experiments and dangerous when something
keeps running unnoticed. This lesson teaches you to read a pricing page and estimate a bill **before** you create
anything on a real account. There is nothing to run on the emulator: it never charges.

## Learning objectives

- Name the pricing dimensions of a service.
- Estimate a monthly bill with simple arithmetic and with the AWS Pricing Calculator.
- Explain what the AWS free plan covers and when it ends.
- Name the resources that most often cause surprise bills.

## Explanation

Almost every price is one of four dimensions:

| Dimension | Example (us-east-1, list prices in USD, checked December 2026) |
| --- | --- |
| **Time** a resource exists | NAT gateway: 0.045 per hour, whether you use it or not |
| **Storage** per GB-month | S3 Standard: about 0.023 per GB-month |
| **Requests** | S3 Standard: about 0.005 per 1,000 PUT requests, 0.0004 per 1,000 GET requests |
| **Data transfer** | Out to the internet: about 0.09 per GB after the first 100 GB each month; in from the internet: free |

Prices differ by region; `sa-east-1` usually costs more than `us-east-1`. Always check the service's pricing page.

### A worked estimate

The LeLe Shop stores 20 GB of product images in S3 Standard, uploads 10,000 images a month, and serves 500,000 image
downloads (about 50 GB) a month:

| Item | Arithmetic | USD per month |
| --- | --- | --- |
| Storage | 20 GB × 0.023 | 0.46 |
| Uploads | 10,000 / 1,000 × 0.005 | 0.05 |
| Downloads | 500,000 / 1,000 × 0.0004 | 0.20 |
| Transfer out | 50 GB, within the first 100 GB | 0.00 |
| **Total** | | **about 0.71** |

Now add one forgotten NAT gateway: 730 hours × 0.045 = **32.85**, more than 40 times the whole S3 bill. That is why idle
resources, not traffic, are the usual surprise.

### The free plan

New AWS accounts can choose a **free plan**: up to USD 200 in credits (100 at sign-up, up to 100 more for trying
services) for six months. The plan ends when the credits run out or the six months pass, whichever comes first; to keep
using the account you upgrade it to a paid plan, and AWS closes free-plan accounts that are not upgraded. Some services also have an always-free monthly allowance. Read the current terms on the
[Free Tier page](https://aws.amazon.com/free/) before level 03.

### Surprise-bill checklist

- **Things billed per hour**: NAT gateways, load balancers, EC2 instances, RDS databases, EKS clusters (0.10 per hour),
  public IPv4 addresses (0.005 per hour each).
- **Things that grow**: logs without a retention period, S3 buckets without lifecycle rules, old snapshots.
- **Data leaving AWS**: large downloads, cross-region copies.
- **Leaked keys**: attackers start expensive instances in every region. Protect credentials (topic 02).

At level 03 you will create a **budget with an alert** before anything else. Budgets and Cost Explorer only mean
something on a real account: AWS Emulator accepts budget calls but never sees a bill, and answers Cost Explorer calls
with `NotImplemented`.

## Example: the Pricing Calculator

Open the [AWS Pricing Calculator](https://calculator.aws/), choose **Create estimate**, add **Amazon S3**, pick
`US East (N. Virginia)`, and enter the numbers from the worked estimate: 20 GB of S3 Standard storage, 10,000 PUT
requests, 500,000 GET requests, and 50 GB of data transfer out. Compare its total with the table above. The calculator
needs no account, and you can share an estimate by link.

## Exercise

Do [exercise 4](exercises/README.md#exercise-4--how-aws-charges).

## Further reading

- [Amazon S3 pricing](https://aws.amazon.com/s3/pricing/)
- [Amazon VPC pricing](https://aws.amazon.com/vpc/pricing/) (NAT gateways and public IPv4)
- [AWS Pricing Calculator](https://calculator.aws/)
- [AWS Free Tier](https://aws.amazon.com/free/)
