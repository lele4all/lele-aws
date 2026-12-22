# Exercises — 01 Beginner

One exercise per lesson. Source the emulator profile first, try each exercise before you open the solution, and delete
what you create.

## Exercise 1 — Regions and Availability Zones

Lesson: [Regions and Availability Zones](../01-regions-and-availability-zones.md)

1. Print the names of the Availability Zones of `eu-west-1`, one per line, without changing your profile.
2. Is `sa-east-1` in the list of regions the emulator returns? Is `ap-south-2`? Why might the answers differ on a new real
   account?
3. The LeLe Shop sells only in Brazil, and its legal team wants customer data to stay in the country. Which region do you
   choose, and what do you give up?

<details>
<summary>Solution</summary>

```bash
aws ec2 describe-availability-zones --region eu-west-1 \
  --query "AvailabilityZones[].ZoneName" --output text | tr '\t' '\n'
aws ec2 describe-regions --query "Regions[?RegionName=='sa-east-1'].RegionName" --output text
aws ec2 describe-regions --query "Regions[?RegionName=='ap-south-2'].RegionName" --output text
```

1. `--region` on one command beats the profile's `AWS_REGION`.
2. `sa-east-1` is listed; `ap-south-2` is not. `ap-south-2` launched after March 2019, so it is opt-in: a real account
   sees it only after someone enables it. `describe-regions --all-regions` lists disabled regions too: 34 on the
   emulator.
3. `sa-east-1` (São Paulo): the data stays in Brazil and latency for Brazilian users is lowest. You pay more than in
   `us-east-1` for most services, and some new services arrive later.

</details>

## Exercise 2 — Shared responsibility

Lesson: [The shared responsibility model](../02-shared-responsibility.md)

For each incident, say whether AWS or the customer was responsible, and what would have prevented it.

1. An EC2 instance is taken over through a web server bug that was patched upstream six months ago.
2. A disk fails in an S3 data center. No object is lost.
3. An access key is found in a public GitHub repository and used to start expensive instances.
4. An RDS database is reachable from the internet with a weak password.

<details>
<summary>Solution</summary>

1. **Customer.** On EC2 you patch the operating system and your software. Automate patching, or use a more managed
   service.
2. **AWS**, and AWS did its job: durability of the storage is AWS's side.
3. **Customer.** Credentials are always yours. Use roles and temporary credentials instead of long-lived keys, and scan
   repositories for secrets.
4. **Customer.** Network rules and database users are yours even on a managed database. Keep databases in private subnets
   and allow only the application's security group.

</details>

## Exercise 3 — ARNs

Lesson: [ARNs and account IDs](../03-arns-and-account-ids.md)

1. Name each part of `arn:aws:dynamodb:sa-east-1:123456789012:table/lele-shop-orders`.
2. Write the ARN of the object `invoices/2026/12/0001.pdf` in the bucket `lele-shop-invoices`.
3. Create an SNS topic named `lele-shop-alerts` in `eu-west-1`, print its ARN, and delete it.

<details>
<summary>Solution</summary>

1. Partition `aws`, service `dynamodb`, region `sa-east-1`, account `123456789012`, resource type `table`, resource name
   `lele-shop-orders`.
2. `arn:aws:s3:::lele-shop-invoices/invoices/2026/12/0001.pdf` (S3 ARNs have no region and no account).

    ```bash
    arn=$(aws sns create-topic --name lele-shop-alerts --region eu-west-1 --query TopicArn --output text)
    echo "$arn"                                     # arn:aws:sns:eu-west-1:000000000000:lele-shop-alerts
    aws sns delete-topic --topic-arn "$arn" --region eu-west-1
    ```

3. The region in the ARN changes with `--region`; the account stays `000000000000`.

</details>

## Exercise 4 — Your first bucket

Lesson: [Your first bucket with the CLI](../04-your-first-bucket.md)

1. Create a bucket named `lele-exercise-4`.
2. Create a local folder `site/` with `index.html` and `css/style.css`, and copy the whole folder to the bucket under the
   prefix `site/` with one command.
3. List only the objects under `site/css/`.
4. Try to delete the bucket. What happens? Then delete it with its contents.

<details>
<summary>Solution</summary>

```bash
aws s3api create-bucket --bucket lele-exercise-4
mkdir -p site/css && echo "<h1>LeLe Shop</h1>" > site/index.html && echo "h1 { color: teal; }" > site/css/style.css
aws s3 cp site/ s3://lele-exercise-4/site/ --recursive    # or: aws s3 sync site/ s3://lele-exercise-4/site/
aws s3 ls s3://lele-exercise-4/site/css/
aws s3api delete-bucket --bucket lele-exercise-4          # BucketNotEmpty
aws s3 rb s3://lele-exercise-4 --force
```

`delete-bucket` fails with `BucketNotEmpty`: S3 never deletes objects as a side effect. `rb --force` deletes every
object first, then the bucket.

</details>

## Exercise 5 — Buckets with boto3

Lesson: [The same steps in Python with boto3](../05-buckets-with-boto3.md)

Write `count_objects.py` that takes a bucket name as its first argument, uploads three objects `a.txt`, `b.txt`, and
`c.txt` with any content, and prints the number of objects and their total size. It must work unchanged on the emulator
and on real AWS.

<details>
<summary>Solution</summary>

```python
import sys

import boto3

bucket = sys.argv[1]
s3 = boto3.client("s3")
s3.create_bucket(Bucket=bucket)
for name in ("a.txt", "b.txt", "c.txt"):
    s3.put_object(Bucket=bucket, Key=name, Body=f"object {name}\n".encode())

contents = s3.list_objects_v2(Bucket=bucket).get("Contents", [])
print(len(contents), "objects,", sum(item["Size"] for item in contents), "bytes")
```

```bash
python count_objects.py lele-exercise-5      # 3 objects, 39 bytes
aws s3 rb s3://lele-exercise-5 --force
```

It works on real AWS unchanged because nothing in it names an endpoint, region, or key. On real AWS outside `us-east-1`,
`create_bucket` also needs `CreateBucketConfiguration={"LocationConstraint": region}`. `.get("Contents", [])` matters:
an empty bucket's answer has no `Contents` key at all. `list_objects_v2` returns at most 1,000 keys; level 02 shows how to
page through more.

</details>
