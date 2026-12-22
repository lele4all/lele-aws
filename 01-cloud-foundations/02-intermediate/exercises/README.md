# Exercises — 02 Intermediate

One exercise per lesson. Run [`setup-shop-buckets.sh`](../examples/setup-shop-buckets.sh) first, try each exercise before
you open the solution, and run [`cleanup.sh`](../examples/cleanup.sh) at the end.

## Exercise 1 — Output and query

Lesson: [CLI output formats and `--query`](../01-output-and-query.md)

1. Print only the names of buckets that start with `lele-shop`, on one line.
2. Print the value of the `team` tag of `lele-shop-invoices`, and nothing else.
3. List the objects under the prefix `nothing/` with `--query "Contents"`. What do you get, and how would a script tell
   "no objects" apart from an error?

<details>
<summary>Solution</summary>

```bash
aws s3api list-buckets --query "Buckets[?starts_with(Name, 'lele-shop')].Name" --output text
aws s3api get-bucket-tagging --bucket lele-shop-invoices --query "TagSet[?Key=='team'].Value | [0]" --output text
aws s3api list-objects-v2 --bucket lele-shop-assets --prefix nothing/ --query "Contents"
aws s3api list-objects-v2 --bucket lele-shop-assets --prefix nothing/ --query "KeyCount"
```

```text
lele-shop-assets    lele-shop-invoices    lele-shop-logs
billing
null
null
```

- **3.** `null`: an empty answer has no `Contents` field at all. The exit code (`0`) is what tells "no objects" apart from an
   error (`254`). Use `length(Contents || \`[]\`)` if you need a number.

</details>

## Exercise 2 — Pagination

Lesson: [Pagination in the CLI and in boto3](../02-pagination.md)

1. Print the `NextToken` of a listing limited to 10 items, once with `--output text` and once with `--output json`. Why
   are they different?
2. Does `--page-size 100 --max-items 30` return 30 or 25 items from `lele-shop-assets`? Why?
3. Write a Python function `count_objects(bucket, prefix="")` that is correct for any number of objects.

<details>
<summary>Solution</summary>

```bash
aws s3api list-objects-v2 --bucket lele-shop-assets --max-items 10 --query NextToken --output text
aws s3api list-objects-v2 --bucket lele-shop-assets --max-items 10 --query NextToken --output json
aws s3api list-objects-v2 --bucket lele-shop-assets --page-size 100 --max-items 30 --query "length(Contents)"
```

```text
None
eyJDb250aW51YXRpb25Ub2tlbiI6IG51bGwsICJib3RvX3RydW5jYXRlX2Ftb3VudCI6IDEwfQ==
"eyJDb250aW51YXRpb25Ub2tlbiI6IG51bGwsICJib3RvX3RydW5jYXRlX2Ftb3VudCI6IDEwfQ=="
25
```

- **1.** With `text`, the query runs on each page, and the first page has no token (`None`). JSON applies it to the merged
   result.
- **2.** 25: `--max-items` is an upper limit, and the bucket has only 25 objects.

```python
import boto3

s3 = boto3.client("s3")


def count_objects(bucket: str, prefix: str = "") -> int:
    pages = s3.get_paginator("list_objects_v2").paginate(Bucket=bucket, Prefix=prefix)
    return sum(page["KeyCount"] for page in pages)
```

</details>

## Exercise 3 — Tags

Lesson: [Tags: why every resource needs them](../03-tags.md)

1. Add the tag `environment=dev` to `lele-shop-invoices` **without** losing its other tags.
2. Tag `lele-shop-logs` with `project=lele-shop` and `team=platform`, then list every resource of the `billing` team.
3. Try to add a tag with the key `aws:owner`. What happens?

<details>
<summary>Solution</summary>

```bash
aws s3api get-bucket-tagging --bucket lele-shop-invoices --query TagSet --output text   # read what is there first
aws s3api put-bucket-tagging --bucket lele-shop-invoices \
  --tagging 'TagSet=[{Key=project,Value=lele-shop},{Key=team,Value=billing},{Key=environment,Value=dev}]'
aws s3api get-bucket-tagging --bucket lele-shop-invoices --query "TagSet[].Key" --output text

aws s3api put-bucket-tagging --bucket lele-shop-logs \
  --tagging 'TagSet=[{Key=project,Value=lele-shop},{Key=team,Value=platform}]'
aws resourcegroupstaggingapi get-resources --tag-filters Key=team,Values=billing \
  --query "ResourceTagMappingList[].ResourceARN" --output text      # arn:aws:s3:::lele-shop-invoices

aws s3api put-bucket-tagging --bucket lele-shop-logs --tagging 'TagSet=[{Key=aws:owner,Value=someone}]'
```

- **1.** Read the tag set, then write it back with the new tag added: `put-bucket-tagging` always replaces the whole set.
- **3.** `InvalidTag: System tags cannot be added/updated by requester`. The `aws:` prefix belongs to AWS.

</details>

## Exercise 4 — How AWS charges

Lesson: [How AWS charges](../04-how-aws-charges.md)

The LeLe Shop wants to keep 500 GB of order invoices (PDFs) in S3 Standard in `us-east-1`, adding 200,000 new invoices
and serving 1,000,000 downloads (300 GB) a month.

1. Estimate the monthly bill with the prices from the lesson.
2. Which item dominates? What would you look into to make it cheaper?
3. Check your estimate with the AWS Pricing Calculator.

<details>
<summary>Solution</summary>

| Item | Arithmetic | USD per month |
| --- | --- | --- |
| Storage | 500 × 0.023 | 11.50 |
| Uploads | 200,000 / 1,000 × 0.005 | 1.00 |
| Downloads | 1,000,000 / 1,000 × 0.0004 | 0.40 |
| Transfer out | (300 − 100 free) × 0.09 | 18.00 |
| **Total** | | **about 30.90** |

- **2.** Data transfer out. Options: a CDN such as CloudFront in front of the bucket, and, for storage, a cheaper storage class
   (such as S3 Standard-IA or Glacier) for old invoices that are rarely read, which topic
   [03-storage-and-databases](../../../03-storage-and-databases/README.md) covers. The calculator's total may differ by a
   few cents because it applies tiered and current prices.

</details>

## Exercise 5 — Reading AWS errors

Lesson: [Reading AWS errors](../05-reading-aws-errors.md)

1. Run `head-object` and `get-object` for the missing key `products/missing.txt`. Why do the errors look different?
2. Create `lele-shop-assets` again, once in `us-east-1` and once with `--region eu-west-1` and a `LocationConstraint`.
   Compare the answers.
3. Write a Bash function `bucket_exists NAME` that returns `0` if the bucket exists and `1` if it does not, and stops the
   script on any other error.

<details>
<summary>Solution</summary>

```bash
aws s3api head-object --bucket lele-shop-assets --key products/missing.txt
aws s3api get-object --bucket lele-shop-assets --key products/missing.txt /dev/null
aws s3api create-bucket --bucket lele-shop-assets
aws s3api create-bucket --bucket lele-shop-assets --region eu-west-1 \
  --create-bucket-configuration LocationConstraint=eu-west-1
```

```text
aws: [ERROR]: An error occurred (404) when calling the HeadObject operation: Not Found
aws: [ERROR]: An error occurred (NoSuchKey) when calling the GetObject operation: The specified key does not exist.
aws: [ERROR]: An error occurred (BucketAlreadyOwnedByYou) when calling the CreateBucket operation: Your previous request to create the named bucket succeeded and you already own it.
```

- **1.** A `HEAD` response has no body, so only the status code `404` comes back.
- **2.** `us-east-1` answers with success for a bucket you already own; other regions answer `BucketAlreadyOwnedByYou`.

```bash
bucket_exists() {
  local output
  if output=$(aws s3api head-bucket --bucket "$1" 2>&1); then
    return 0
  elif [[ $output == *"(404)"* ]]; then
    return 1
  else
    echo "unexpected error: $output" >&2
    exit 2
  fi
}

bucket_exists lele-shop-assets && echo "exists"
bucket_exists lele-shop-missing || echo "missing"
```

`head-bucket` answers `403` when the bucket exists but belongs to someone else: treating every failure as "missing" would
hide that.

</details>
