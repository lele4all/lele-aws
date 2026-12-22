# Interview preparation — Cloud foundations

Ten questions interviewers ask about AWS fundamentals, from junior to senior roles. For each one: the reasoning a good
answer shows, a common wrong answer, and the follow-up you are likely to get.

Try to answer out loud before you read. Interviewers care more about **why** and about trade-offs than about service
names.

| # | Question | Level |
| --- | --- | --- |
| 1 | [Regions versus Availability Zones](#1-what-is-the-difference-between-a-region-and-an-availability-zone) | 01 |
| 2 | [Choosing a region](#2-how-do-you-choose-a-region-for-a-new-application) | 01 |
| 3 | [Shared responsibility](#3-explain-the-shared-responsibility-model-with-an-example) | 01 |
| 4 | [Reading an ARN](#4-what-is-an-arn-and-why-do-some-arns-have-no-region-or-account) | 01 |
| 5 | [Global bucket names](#5-why-must-s3-bucket-names-be-globally-unique-and-what-follows-from-it) | 01 |
| 6 | [Which credentials does the CLI use?](#6-a-script-ran-against-the-wrong-account-how-does-the-cli-decide-which-credentials-to-use) | 00 |
| 7 | [A script misses resources](#7-an-inventory-script-reports-1000-objects-but-the-bucket-has-more-what-is-wrong) | 02 |
| 8 | [Tagging strategy](#8-how-would-you-design-a-tagging-strategy-for-a-company) | 02 |
| 9 | [A surprise bill](#9-the-monthly-bill-doubled-how-do-you-investigate) | 02 |
| 10 | [Errors and retries](#10-which-aws-errors-should-your-code-retry-and-how) | 02 |

## 1. What is the difference between a region and an Availability Zone?

**A good answer:** a region is a separate geographic area, such as `sa-east-1`, isolated from other regions; data stays in
it unless you copy it. An Availability Zone is one or more data centers inside a region, with independent power and
network, linked to the other zones by low-latency private links. You spread an application over several AZs to survive a
data center failure, and over regions to survive a regional outage or to serve users far away, at a much higher cost in
complexity.

**Common wrong answer:** "An AZ is a data center and a region is a group of them," with nothing about failure isolation.
The point of both is **what fails together**.

**Follow-ups:** Is `us-east-1a` the same place in every account? (No: names are shuffled per account; AZ IDs like
`use1-az1` are not.) Which services are global? (IAM, Route 53, CloudFront.)

## 2. How do you choose a region for a new application?

**A good answer:** in order: legal and data-residency rules (LGPD, GDPR, customer contracts); latency to the users;
whether the needed services and instance types exist there; price, which differs by region; and, for disaster recovery,
which second region to pair it with. A Brazilian shop with a data-residency requirement goes to `sa-east-1` and accepts
higher prices.

**Common wrong answer:** "The cheapest one" or "the one closest to me as a developer."

**Follow-ups:** What changes if half the users move to Europe? (Latency and data rules per user group: a second region,
a CDN, or both.) Why do many teams still run some things in `us-east-1`? (New services start there, and some global
services, such as CloudFront certificates, live there.)

## 3. Explain the shared responsibility model with an example

**A good answer:** AWS secures **the cloud** (facilities, hardware, the virtualization layer, the services' own software);
the customer secures what they put **in the cloud** (data, identities and permissions, service configuration, their own
code). The split moves with the service: on EC2 you patch the operating system; on Lambda AWS does, but your code, its
libraries, and the function's role are still yours. Identity, configuration, and data are always the customer's.

**Common wrong answer:** "AWS is responsible for security." Most public cloud incidents are customer-side
misconfigurations: public buckets, leaked keys, wide-open security groups.

**Follow-ups:** Who is responsible if an RDS database is reachable from the internet with a weak password? (The
customer.) How do you prove your side to an auditor? (AWS Artifact for AWS's reports; your own logs, policies, and
AWS Config rules for yours.)

## 4. What is an ARN, and why do some ARNs have no region or account?

**A good answer:** an Amazon Resource Name identifies one resource across all of AWS:
`arn:partition:service:region:account:resource`. Global services such as IAM leave the region empty
(`arn:aws:iam::123456789012:role/app`). S3 bucket names are unique across all accounts, so bucket ARNs have neither region
nor account (`arn:aws:s3:::bucket`). ARNs matter most in policies, where a wrong ARN silently grants nothing, or too
much.

**Common wrong answer:** confusing an ARN with an ID or a URL, for example using an SQS queue URL where a policy needs the
queue ARN.

**Follow-ups:** What does `arn:aws:s3:::bucket/*` match that `arn:aws:s3:::bucket` does not? (The objects, versus the
bucket itself; a policy usually needs both.) Is an account ID secret? (Not a secret, but not something to publish
without reason.)

## 5. Why must S3 bucket names be globally unique, and what follows from it?

**A good answer:** buckets are addressed by DNS names such as `bucket.s3.amazonaws.com`, so a name can exist only once in
the partition. Consequences: names can be squatted or guessed; a deleted name can be taken by someone else, so code that
writes to a bucket by name can end up writing to a stranger's bucket; names should not contain secrets; and teams add a
unique part, such as the account ID, to names.

**Common wrong answer:** "It is unique per account" or "per region."

**Follow-ups:** How do you protect a pipeline from writing to a bucket you no longer own? (Use `--expected-bucket-owner`
or the `ExpectedBucketOwner` parameter.) Why does `create-bucket` outside `us-east-1` need a location constraint? (The
request must state the region; it must match the endpoint.)

## 6. A script ran against the wrong account. How does the CLI decide which credentials to use?

**A good answer:** the first source that has a value wins: command-line options (`--profile`), then environment variables
(`AWS_ACCESS_KEY_ID`, `AWS_PROFILE`, `AWS_REGION`), then the shared config and credentials files, then the instance or
container role on AWS compute. A forgotten exported variable beats every file. Prevent it with `aws sts
get-caller-identity` and `aws configure list` before anything destructive, named profiles per account, and short-lived
credentials (IAM Identity Center) instead of long-lived keys.

**Common wrong answer:** "It uses `~/.aws/credentials`." Only if nothing earlier in the chain is set.

**Follow-ups:** How would a CI job get credentials without stored keys? (OIDC federation to an IAM role, topic 02.) How
do you make a script refuse to run in production? (Check the account ID from STS against an allow-list.)

## 7. An inventory script reports 1,000 objects, but the bucket has more. What is wrong?

**A good answer:** the script reads one page. `ListObjectsV2` returns at most 1,000 keys per call with `IsTruncated` and a
continuation token. In boto3, use a paginator; in the CLI, let it paginate automatically and do not add
`--no-paginate`. Every list or describe call can paginate, often with much smaller pages, so this is a general rule, not
an S3 quirk.

**Common wrong answer:** "Increase `MaxKeys`." S3 caps it at 1,000.

**Follow-ups:** What is the difference between `--page-size` and `--max-items`? (Items per API call versus items in
total.) How would you count objects in a bucket with 500 million keys? (Not by listing: S3 Inventory or CloudWatch storage
metrics.)

## 8. How would you design a tagging strategy for a company?

**A good answer:** a short mandatory set, such as `project`, `team` (or `owner`), `environment`, and `cost-center`,
lowercase and documented, with allowed values. Activate them as cost allocation tags so bills can be grouped. Enforce
them where resources are created: infrastructure as code defaults, tag policies in AWS Organizations, and checks in CI.
Report untagged resources weekly and give each one an owner.

**Common wrong answer:** "Tag everything with lots of information." Long optional lists are applied inconsistently; three
enforced keys beat twenty optional ones.

**Follow-ups:** Can tags control access? (Yes, with attribute-based access control in IAM conditions, topic 02, but then
who may change tags matters.) What about costs that cannot be tagged? (Shared costs need an allocation rule.)

## 9. The monthly bill doubled. How do you investigate?

**A good answer:** Cost Explorer grouped by service, then by region, then by usage type and tag, to find what changed and
since when. Typical causes: resources billed per hour left running (NAT gateways, load balancers, instances, public IPv4
addresses), growth without limits (logs without retention, old snapshots), data transfer out or between regions, and
compromised credentials starting instances in unused regions. Then prevent it: budgets with alerts, anomaly detection,
tags, and cleanup automation.

**Common wrong answer:** "Turn off the biggest thing." Without finding the cause and the owner, it comes back next month.

**Follow-ups:** How do you notice before the end of the month? (AWS Budgets alerts on forecast, Cost Anomaly Detection.)
What is your first step if you suspect a leaked key? (Deactivate the key, check CloudTrail for what it did, and look at
every region.)

## 10. Which AWS errors should your code retry, and how?

**A good answer:** retry throttling (`ThrottlingException`, `SlowDown`, HTTP 429) and server errors (500, 503) with
exponential backoff and jitter, a maximum number of attempts, and only for idempotent operations, or with an idempotency
token. Do not retry client errors such as `ValidationException`, `AccessDenied`, or `NoSuchKey`: they will fail the same
way. The SDKs already retry; configure the retry mode (`standard` or `adaptive`) instead of writing your own loop, and
catch only the error codes you expect.

**Common wrong answer:** "Wrap the call in `try/except` and retry until it works." That turns an `AccessDenied` into an
endless loop and a throttle into a self-inflicted outage.

**Follow-ups:** Why add jitter? (So that many clients do not retry at the same moment.) What makes an operation safe to
retry? (Idempotency: the same request twice has the same effect as once.)
