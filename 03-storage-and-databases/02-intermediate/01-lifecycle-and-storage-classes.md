# Lifecycle rules and storage classes

Most stored data is read a few times and then almost never again, but it is billed every month. S3 offers cheaper
**storage classes** for data that rests, and **lifecycle rules** that move and delete objects by age. The cheapest class
per gigabyte is not always the cheapest bill.

## Learning objectives

- Compare storage classes by storage price, retrieval price, and minimum duration.
- Write lifecycle rules for current versions, old versions, and unfinished uploads.
- Calculate when a move pays off.

## Explanation

| Class | Storage, per GB-month | Retrieval, per GB | Minimum duration | Access |
| --- | --- | --- | --- | --- |
| Standard | 0.023 | 0 | none | Immediate |
| Standard-IA (infrequent access) | 0.0125 | 0.01 | 30 days | Immediate |
| One Zone-IA | 0.01 | 0.01 | 30 days | Immediate, stored in a single Availability Zone |
| Glacier Instant Retrieval | 0.004 | 0.03 | 90 days | Immediate |
| Glacier Flexible Retrieval | 0.0036 | depends on the speed | 90 days | Minutes to hours, after a restore request |
| Glacier Deep Archive | about 0.001 | depends on the speed | 180 days | Hours, after a restore request |

There is also **Intelligent-Tiering**: S3 watches each object and moves it between tiers by itself, for a monitoring fee
of 0.0025 per 1,000 objects a month and no retrieval fee. It is a good default when you cannot predict the access
pattern.

Three rules decide whether a cheap class is cheap for you:

1. **Minimum duration.** Delete an object from Glacier Instant Retrieval after 10 days, and you still pay for 90.
2. **Minimum size.** The IA classes and Glacier Instant Retrieval bill at least 128 KB per object. Lifecycle rules
   therefore skip smaller objects by default.
3. **Requests.** Moving objects costs money per object: 0.01 per 1,000 to Standard-IA, 0.05 per 1,000 to Deep Archive.

### A worked estimate

The LeLe Shop has 500 GB of old invoices, in 1,000,000 files of 0.5 MB, and reads 10 GB of them a month:

| | Standard | Standard-IA |
| --- | --- | --- |
| Storage | 500 × 0.023 = 11.50 | 500 × 0.0125 = 6.25 |
| Retrieval | 0 | 10 × 0.01 = 0.10 |
| **Per month** | **11.50** | **6.35** |
| Moving them, once | | 1,000,000 / 1,000 × 0.01 = 10.00 |

The move saves 5.15 a month and costs 10.00, so it pays off after two months. With files of 5 KB instead, it never would.
(GET requests are left out: a few cents.)

### Lifecycle rules

A rule has a **filter** (a prefix, a tag, or an object size) and **actions**:

| Action | Applies to |
| --- | --- |
| `Transitions` | Current versions, after a number of days |
| `Expiration` | Current versions. In a versioned bucket it adds a delete marker, so the data is still there |
| `NoncurrentVersionTransitions`, `NoncurrentVersionExpiration` | Old versions, days after they were replaced |
| `AbortIncompleteMultipartUpload` | Parts of uploads that never finished. You pay for them, and normal listings do not show them |

S3 applies rules in the background, usually about once a day. They are not a precise timer.

## Example

[`examples/lifecycle.json`](examples/lifecycle.json) has three rules: invoices move to Standard-IA after 90 days and to
Deep Archive after a year, and are deleted after seven years; exports are deleted after a week; and the whole bucket
cleans up old versions and unfinished uploads. The last one belongs in almost every versioned bucket:

```json
{
  "ID": "clean-up-everywhere",
  "Status": "Enabled",
  "Filter": {},
  "NoncurrentVersionExpiration": { "NoncurrentDays": 30 },
  "AbortIncompleteMultipartUpload": { "DaysAfterInitiation": 7 }
}
```

The script is [`examples/lifecycle.sh`](examples/lifecycle.sh):

```bash
aws s3api put-bucket-lifecycle-configuration --bucket lele-shop-archive \
  --lifecycle-configuration file://lifecycle.json
aws s3api get-bucket-lifecycle-configuration --bucket lele-shop-archive \
  --query "Rules[].[ID, Filter.Prefix, Expiration.Days]" --output text
```

```text
invoices-get-cheaper    invoices/   2555
exports-expire          exports/    7
clean-up-everywhere     None        None
```

You do not have to wait a week to test a rule. S3 answers with the date and the rule that will delete an object:

```bash
echo "export" | aws s3 cp - s3://lele-shop-archive/exports/orders.csv
aws s3api head-object --bucket lele-shop-archive --key exports/orders.csv --query Expiration --output text
```

```text
expiry-date="Wed, 30 Dec 2026 00:00:00 GMT", rule-id="exports-expire"
```

The object was written on 22 December. Seven days later is the 29th, and S3 rounds up to the next midnight UTC.

You can also choose a class at upload time. A wrong name is refused:

```bash
echo "invoice" | aws s3 cp - s3://lele-shop-archive/invoices/i01.txt --storage-class STANDARD_IA
aws s3api head-object --bucket lele-shop-archive --key invoices/i01.txt --query StorageClass --output text
aws s3api put-object --bucket lele-shop-archive --key invoices/i02.txt --storage-class COLD || echo "exit code: $?"
```

```text
STANDARD_IA
aws: [ERROR]: An error occurred (InvalidStorageClass) when calling the PutObject operation: The storage class you specified is not valid
exit code: 254
```

This lesson does not wait for a transition to happen. The emulator accepts and reports the rules, and that is what you
check here.

## Common mistakes

- **Comparing only the storage column.** Data that is read often is cheaper in Standard.
- **Replacing the configuration by accident.** `put-bucket-lifecycle-configuration` overwrites all rules. Read them
  first, and keep the file in Git.
- **Expiration without a rule for old versions.** In a versioned bucket nothing is freed, and the bill stays the same.
- **Archiving what you may need in a minute.** Deep Archive answers in hours.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--lifecycle-and-storage-classes).

## Further reading

- [S3 storage classes](https://docs.aws.amazon.com/AmazonS3/latest/userguide/storage-class-intro.html)
- [Transitioning objects with S3 Lifecycle](https://docs.aws.amazon.com/AmazonS3/latest/userguide/lifecycle-transition-general-considerations.html)
- [Amazon S3 pricing](https://aws.amazon.com/s3/pricing/)
