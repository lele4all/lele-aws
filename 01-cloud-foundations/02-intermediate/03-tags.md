# Tags: why every resource needs them

A **tag** is a key-value label on a resource, such as `project=lele-shop`. Tags cost nothing, and without them nobody
can answer three questions every AWS account eventually gets asked: what is this, who owns it, and what does it cost?

## Learning objectives

- Add, read, and replace tags on an S3 bucket.
- Find every resource with a given tag, across services.
- Design a small tagging standard.
- Explain how tags feed cost reports.

## Explanation

A tagging standard is a short list of keys that every resource must have. LeLe uses:

| Key | Example | Answers |
| --- | --- | --- |
| `project` | `lele-shop` | What is it part of? Which bill does it go on? |
| `team` | `catalog` | Who do I ask before deleting it? |
| `environment` | `dev`, `prod` | How careful must I be? |

Rules worth knowing:

- Keys and values are **case-sensitive**: `Project` and `project` are two different tags. Pick lowercase and stick to it.
- Keys starting with `aws:` are reserved for AWS.
- Tags are **not secret** and not access control by themselves. Never put passwords or personal data in them.
- In the Billing console you can activate tag keys as **cost allocation tags**; from then on, Cost Explorer can group the
  bill by `project` or `team`. It only works for costs from after activation, so tag from day one.

## Example

The script is [`examples/tags.sh`](examples/tags.sh), and it uses the buckets from
[`setup-shop-buckets.sh`](examples/setup-shop-buckets.sh).

```bash
aws s3api get-bucket-tagging --bucket lele-shop-assets --output table
```

```text
----------------------------
|     GetBucketTagging     |
+--------------------------+
||         TagSet         ||
|+----------+-------------+|
||    Key   |    Value    ||
|+----------+-------------+|
||  project |  lele-shop  ||
||  team    |  catalog    ||
|+----------+-------------+|
```

`put-bucket-tagging` **replaces** the whole tag set, so send the old tags together with the new one:

```bash
aws s3api put-bucket-tagging --bucket lele-shop-assets \
  --tagging 'TagSet=[{Key=project,Value=lele-shop},{Key=team,Value=catalog},{Key=environment,Value=dev}]'
aws s3api get-bucket-tagging --bucket lele-shop-assets --query "TagSet[].Key"
```

```text
[
    "project",
    "team",
    "environment"
]
```

A bucket with no tags answers with an **error**, not an empty list. Scripts must expect it:

```bash
aws s3api get-bucket-tagging --bucket lele-shop-logs || echo "exit code: $?"
```

```text
aws: [ERROR]: An error occurred (NoSuchTagSet) when calling the GetBucketTagging operation: The TagSet does not exist
exit code: 254
```

The **Resource Groups Tagging API** finds tagged resources of every type at once:

```bash
aws resourcegroupstaggingapi get-resources --tag-filters Key=project,Values=lele-shop \
  --query "ResourceTagMappingList[].ResourceARN"
```

```text
[
    "arn:aws:s3:::lele-shop-assets",
    "arn:aws:s3:::lele-shop-invoices"
]
```

`lele-shop-logs` is missing from the list. It belongs to the project, but nothing says so: on a real bill its cost would
land in "untagged".

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--tags).

## Further reading

- [Best practices for tagging AWS resources](https://docs.aws.amazon.com/whitepapers/latest/tagging-best-practices/tagging-best-practices.html)
- [Cost allocation tags](https://docs.aws.amazon.com/awsaccountbilling/latest/aboutv2/cost-alloc-tags.html)
