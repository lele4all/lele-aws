# Exercises — 01 Beginner

One exercise per lesson. Try each one before you open the solution. Run the commands from the repository root, with AWS
Emulator running and the profile sourced.

## Exercise 1 — Objects, keys, and prefixes

Lesson: [Objects, keys, and prefixes](../01-objects-keys-and-prefixes.md)

1. Create the bucket `lele-shop-exercise` and upload three small objects: `logs/a.txt`, `logs/b.txt`, and
   `logs-old/a.txt`.
2. List only the two objects "inside `logs`". Which prefix gives you three?
3. With one command, print how many objects the bucket has and their total size.
4. The shop will store PDF invoices. Finance downloads one month at a time, and each customer may read only their own.
   Design the key.

<details>
<summary>Solution</summary>

```bash
aws s3api create-bucket --bucket lele-shop-exercise
for key in logs/a.txt logs/b.txt logs-old/a.txt; do echo "$key" | aws s3 cp - "s3://lele-shop-exercise/$key"; done
aws s3api list-objects-v2 --bucket lele-shop-exercise --prefix logs --query "Contents[].Key" --output text
aws s3api list-objects-v2 --bucket lele-shop-exercise --prefix logs/ --query "Contents[].Key" --output text
aws s3api list-objects-v2 --bucket lele-shop-exercise --query "[length(Contents), sum(Contents[].Size)]" --output text
```

```text
logs-old/a.txt  logs/a.txt      logs/b.txt
logs/a.txt      logs/b.txt
3       37
```

- **2.** `logs` matches three keys. `logs/` matches two.
- **4.** The two needs pull in different directions, because a key has one order. `invoices/2026/12/c01/i0001.pdf` lists
  a month with one prefix. `invoices/c01/2026/12/i0001.pdf` lets a policy allow one customer's prefix. A good answer
  picks one and solves the other elsewhere: list by month in S3, and let the application check the customer and hand out
  a presigned URL (level 02).

Keep the bucket for exercise 2.

</details>

## Exercise 2 — Versioning

Lesson: [Versioning and deleting safely](../02-versioning.md)

1. In `lele-shop-exercise`, upload `v.txt` with the text `one`. Then enable versioning and upload `two` to the same key.
   What is the version ID of the first upload?
2. Suspend versioning and upload `three`. How many versions exist now, and which one was lost?
3. Delete the bucket.

<details>
<summary>Solution</summary>

```bash
echo one | aws s3 cp - s3://lele-shop-exercise/v.txt
aws s3api put-bucket-versioning --bucket lele-shop-exercise --versioning-configuration Status=Enabled
echo two | aws s3 cp - s3://lele-shop-exercise/v.txt
aws s3api list-object-versions --bucket lele-shop-exercise --prefix v.txt --query "Versions[].[IsLatest, VersionId]" --output text
aws s3api put-bucket-versioning --bucket lele-shop-exercise --versioning-configuration Status=Suspended
echo three | aws s3 cp - s3://lele-shop-exercise/v.txt
aws s3api list-object-versions --bucket lele-shop-exercise --prefix v.txt --query "Versions[].[IsLatest, VersionId]" --output text
python3 03-storage-and-databases/01-beginner/examples/tools/empty_bucket.py lele-shop-exercise
```

```text
True    NbeUtqWC1qYHizKBptKoBr30wFduVPsJ
False   null
True    null
False   NbeUtqWC1qYHizKBptKoBr30wFduVPsJ
False   null
deleted 6 versions and markers, and the bucket lele-shop-exercise
```

- **1.** `null`: it was written before versioning.
- **2.** On real AWS, two. While versioning is suspended, writes use the version ID `null` and replace whatever has it, so
  `one` is lost. `two` is safe, because it has a real version ID. AWS Emulator 1.0.1358 differs here: it lists a third
  version and keeps the old `null` one. Do not count on that on AWS.

</details>

## Exercise 3 — Bucket policies

Lesson: [Bucket policies and Block Public Access](../03-bucket-access.md)

1. Create the bucket `lele-shop-legal` with the objects `contracts/c01.txt` and `drafts/d01.txt`.
2. Write a bucket policy so that nobody can delete anything under `contracts/`, not even the administrator. Prove it.
3. The administrator can still destroy the contracts. How, and what would you do about it on real AWS?
4. Which of these policies does S3 call public? (a) Allow `*` to read. (b) Allow `*` to read, with the condition
   `aws:SourceIp` = `203.0.113.0/24`. (c) Deny `*` everything.

<details>
<summary>Solution</summary>

Save as `keep-contracts.json`:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "KeepContracts",
      "Effect": "Deny",
      "Principal": "*",
      "Action": ["s3:DeleteObject", "s3:DeleteObjectVersion"],
      "Resource": "arn:aws:s3:::lele-shop-legal/contracts/*"
    }
  ]
}
```

```bash
aws s3api create-bucket --bucket lele-shop-legal
echo contract | aws s3 cp - s3://lele-shop-legal/contracts/c01.txt
echo draft | aws s3 cp - s3://lele-shop-legal/drafts/d01.txt
aws s3api put-bucket-policy --bucket lele-shop-legal --policy file://keep-contracts.json
aws s3 rm s3://lele-shop-legal/drafts/d01.txt
aws s3 rm s3://lele-shop-legal/contracts/c01.txt
```

```text
delete: s3://lele-shop-legal/drafts/d01.txt
delete failed: s3://lele-shop-legal/contracts/c01.txt An error occurred (AccessDenied) when calling the DeleteObject operation: User: arn:aws:iam::000000000000:user/emulator is not authorized to perform: s3:DeleteObject on resource: "arn:aws:s3:::lele-shop-legal/contracts/c01.txt" with an explicit deny in a resource-based policy
```

- **3.** They can delete the policy first, or **overwrite** the object, which the policy does not stop. Enable versioning
  against overwrites, and use S3 Object Lock for data that nobody may delete before a date.
- **4.** Only (a). In (b) a fixed, narrow address range makes it non-public. (c) allows nothing.

```bash
aws s3api delete-bucket-policy --bucket lele-shop-legal
aws s3 rb s3://lele-shop-legal --force
```

</details>

## Exercise 4 — Tables and keys

Lesson: [DynamoDB tables and keys](../04-dynamodb-tables-and-keys.md)

1. Choose a primary key for each case: (a) the session of a signed-in customer; (b) the messages of a support ticket,
   oldest first; (c) the number of views of each product for each day, shown as a chart for one product.
2. For (c), a colleague proposes `day` as the partition key and `product_id` as the sort key. What works, and what goes
   wrong?
3. Create the table for (c) as `lele-shop-views`. Then try to put an item whose `day` is a number.

<details>
<summary>Solution</summary>

- **1a.** Partition key `session_id`.
- **1b.** Partition key `ticket_id`, sort key `sent_at` (an ISO 8601 timestamp sorts correctly as text). If two messages
  can have the same timestamp, add an ID: `2026-12-01T10:00:00Z#m17`.
- **1c.** Partition key `product_id`, sort key `day`.
- **2.** "All products of one day" becomes one query. The chart for one product then needs one request per day, and every
  write of today goes to one partition key value.

```bash
aws dynamodb create-table --table-name lele-shop-views --billing-mode PAY_PER_REQUEST \
  --attribute-definitions AttributeName=product_id,AttributeType=S AttributeName=day,AttributeType=S \
  --key-schema AttributeName=product_id,KeyType=HASH AttributeName=day,KeyType=RANGE
aws dynamodb wait table-exists --table-name lele-shop-views
aws dynamodb put-item --table-name lele-shop-views --item '{"product_id": {"S": "p01"}, "day": {"N": "5"}}'
```

```text
aws: [ERROR]: An error occurred (ValidationException) when calling the PutItem operation: One or more parameter values were invalid: Type mismatch for key day expected: S actual: N
```

Keep the table for exercise 5.

</details>

## Exercise 5 — Items

Lesson: [Reading and writing items](../05-reading-and-writing-items.md)

Use the table `lele-shop-views` from exercise 4.

1. Count one view of `p01` on `2026-12-01` with a **single** request that works the first time and every other time.
   Run it three times.
2. Why is that better than `get-item`, add one, `put-item`?
3. Try to change the `day` of the item with `update-item`. What happens, and how do you move an item to another key?

<details>
<summary>Solution</summary>

```bash
view() {
  aws dynamodb update-item --table-name lele-shop-views \
    --key '{"product_id": {"S": "p01"}, "day": {"S": "2026-12-01"}}' \
    --update-expression "ADD #v :one" --expression-attribute-names '{"#v": "views"}' \
    --expression-attribute-values '{":one": {"N": "1"}}' \
    --return-values UPDATED_NEW --query Attributes.views.N --output text
}
view; view; view
aws dynamodb update-item --table-name lele-shop-views \
  --key '{"product_id": {"S": "p01"}, "day": {"S": "2026-12-01"}}' \
  --update-expression "SET #d = :new" --expression-attribute-names '{"#d": "day"}' \
  --expression-attribute-values '{":new": {"S": "2026-12-02"}}'
aws dynamodb delete-table --table-name lele-shop-views
```

```text
1
2
3
aws: [ERROR]: An error occurred (ValidationException) when calling the UpdateItem operation: One or more parameter values were invalid: Cannot update attribute day. This attribute is part of the key
```

- **1.** `ADD` treats a missing number as 0, and `update-item` creates the item when it does not exist. `views` is a
  reserved word, so it needs a `#` placeholder.
- **2.** The addition happens inside DynamoDB. With read, add, and write, two visitors at the same moment can both read
  7 and both write 8.
- **3.** Key attributes cannot be updated. Put a new item with the new key and delete the old one, in one transaction if
  both must happen together (level 02).

</details>
