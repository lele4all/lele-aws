# Exercises — 02 Intermediate

One exercise per lesson. Try each one before you open the solution. Run the commands from the repository root, with AWS
Emulator running and the profile sourced.

## Exercise 1 — Lifecycle and storage classes

Lesson: [Lifecycle rules and storage classes](../01-lifecycle-and-storage-classes.md)

Use the prices in the lesson.

1. The shop keeps 2,000 GB of original product photos, 4 MB each. It reads 100 GB of them a month. Compare the monthly
   bill in Standard, Standard-IA, and Glacier Instant Retrieval. How long until the move to the cheapest one pays off?
   Moving to Glacier Instant Retrieval costs 0.02 per 1,000 objects.
2. The website reads 3,000 GB of the photos a month instead of 100. What now?
3. Write a rule that moves objects under `photos/` to Glacier Instant Retrieval after 30 days, only if they are larger
   than 1 MB. Apply it to a bucket on the emulator.

<details>
<summary>Solution</summary>

- **1.**

  | | Storage | Retrieval | USD per month |
  | --- | --- | --- | --- |
  | Standard | 2,000 × 0.023 = 46.00 | 0 | 46.00 |
  | Standard-IA | 2,000 × 0.0125 = 25.00 | 100 × 0.01 = 1.00 | 26.00 |
  | Glacier Instant Retrieval | 2,000 × 0.004 = 8.00 | 100 × 0.03 = 3.00 | 11.00 |

  2,000 GB in files of 4 MB is about 500,000 objects, so the move costs 500 × 0.02 = 10.00. It saves 35.00 a month and
  pays off in about nine days. The photos must then stay at least 90 days.
- **2.** Glacier Instant Retrieval: 8.00 + 3,000 × 0.03 = 98.00. Standard: 46.00. The "cheap" class costs twice as much.
  Better still, put CloudFront in front, so that most reads never reach S3.
- **3.** Save as `photos.json`:

  ```json
  {
    "Rules": [
      {
        "ID": "photos-get-cheaper",
        "Status": "Enabled",
        "Filter": { "And": { "Prefix": "photos/", "ObjectSizeGreaterThan": 1048576 } },
        "Transitions": [{ "Days": 30, "StorageClass": "GLACIER_IR" }]
      }
    ]
  }
  ```

  ```bash
  aws s3api create-bucket --bucket lele-shop-exercise
  aws s3api put-bucket-lifecycle-configuration --bucket lele-shop-exercise --lifecycle-configuration file://photos.json
  aws s3api get-bucket-lifecycle-configuration --bucket lele-shop-exercise --query "Rules[0].Filter"
  ```

  Two conditions need `And`. The size is in bytes. Keep the bucket for exercise 2.

</details>

## Exercise 2 — Presigned URLs

Lesson: [Presigned URLs](../02-presigned-urls.md)

1. In `lele-shop-exercise`, create a presigned URL for `missing.txt`, an object that does not exist. Does
   `aws s3 presign` complain? Does the URL work?
2. Upload `x.txt` and create a presigned URL for it. Use the URL with the method `DELETE`. What protects the object?
3. Ask for a URL that lasts 14 days. When do you find out that this is not allowed?
4. A Lambda function creates URLs with `ExpiresIn=86400` (one day). Customers report that they stop working after a few
   hours. Why?

<details>
<summary>Solution</summary>

```bash
url=$(aws s3 presign s3://lele-shop-exercise/missing.txt)
curl -sS --cacert "$AWS_CA_BUNDLE" -w '\nHTTP %{http_code}\n' "$url"
echo x | aws s3 cp - s3://lele-shop-exercise/x.txt
url=$(aws s3 presign s3://lele-shop-exercise/x.txt)
curl -sS --cacert "$AWS_CA_BUNDLE" -X DELETE -w '\nHTTP %{http_code}\n' "$url"
url=$(aws s3 presign s3://lele-shop-exercise/x.txt --expires-in 1209600)
curl -sS --cacert "$AWS_CA_BUNDLE" -w '\nHTTP %{http_code}\n' "$url"
aws s3 rb s3://lele-shop-exercise --force
```

| Attempt | Code | HTTP |
| --- | --- | --- |
| Missing object | `NoSuchKey` | 404 |
| `DELETE` | `SignatureDoesNotMatch` | 403 |
| 14 days | `AuthorizationQueryParametersError` | 400 |

- **1.** `presign` does not complain: it calculates a signature locally and never asks S3. The URL answers 404.
- **2.** The method is part of the signature. A URL for `GET` is only good for `GET`.
- **3.** Only when somebody uses the URL. The limit is 604,800 seconds, which is 7 days.
- **4.** The function signs with the temporary credentials of its role. When those expire, so does the URL. Create the
  URL when the customer clicks, instead of sending one that must last a day.

</details>

## Exercise 3 — Queries and indexes

Lesson: [Queries, scans, and indexes](../03-queries-scans-and-indexes.md)

Use the table `lele-shop-orders`. Run
[`setup-orders-table.sh`](../examples/setup-orders-table.sh) again to start clean.

1. Customer support only has the order number, `o123`. Try to query the table for it. Then add the smallest index that
   finds the order, and use it.
2. Your index has only keys. How does support get the address?
3. The index `by-status` from the lesson receives a write for every delivered order, forever. Design an index that
   contains only open orders. Hint: an item without the index key is not in the index.

<details>
<summary>Solution</summary>

**1.** A query without the partition key is refused:

```bash
aws dynamodb query --table-name lele-shop-orders --key-condition-expression "order_id = :o" \
  --expression-attribute-values '{":o": {"S": "o123"}}'
```

```text
aws: [ERROR]: An error occurred (ValidationException) when calling the Query operation: Query condition missed key schema element: customer_id
```

```bash
aws dynamodb update-table --table-name lele-shop-orders \
  --attribute-definitions AttributeName=order_id,AttributeType=S \
  --global-secondary-index-updates '[{"Create": {"IndexName": "by-order",
    "KeySchema": [{"AttributeName": "order_id", "KeyType": "HASH"}], "Projection": {"ProjectionType": "KEYS_ONLY"}}}]' \
  --query TableDescription.TableStatus
# Repeat until it prints ACTIVE:
aws dynamodb describe-table --table-name lele-shop-orders \
  --query "Table.GlobalSecondaryIndexes[?IndexName=='by-order'] | [0].IndexStatus"
aws dynamodb query --table-name lele-shop-orders --index-name by-order --key-condition-expression "order_id = :o" \
  --expression-attribute-values '{":o": {"S": "o123"}}' --query "Items[0]"
```

```text
{
    "order_id": {
        "S": "o123"
    },
    "placed_at": {
        "S": "2026-04-11T10:00:00Z"
    },
    "customer_id": {
        "S": "c03"
    }
}
```

**2.** With a second request: `get-item` on the table with the `customer_id` and `placed_at` that the index returned.
That is cheaper than copying every address into the index, as long as support does it rarely.

**3.** Use a separate attribute that exists only while the order is open, for example `open_status`, and index that.
Delivering the order removes it:

```bash
aws dynamodb update-table --table-name lele-shop-orders \
  --attribute-definitions AttributeName=open_status,AttributeType=S AttributeName=placed_at,AttributeType=S \
  --global-secondary-index-updates '[{"Create": {"IndexName": "open-orders",
    "KeySchema": [{"AttributeName": "open_status", "KeyType": "HASH"}, {"AttributeName": "placed_at", "KeyType": "RANGE"}],
    "Projection": {"ProjectionType": "INCLUDE", "NonKeyAttributes": ["order_id"]}}}]'
# Wait until the index is ACTIVE, as above. Then open one order and look at the index:
key='{"customer_id": {"S": "c08"}, "placed_at": {"S": "2026-01-08T10:00:00Z"}}'
aws dynamodb update-item --table-name lele-shop-orders --key "$key" \
  --update-expression "SET open_status = :o" --expression-attribute-values '{":o": {"S": "OPEN"}}'
open_orders() {
  aws dynamodb query --table-name lele-shop-orders --index-name open-orders \
    --key-condition-expression "open_status = :o" --expression-attribute-values '{":o": {"S": "OPEN"}}' \
    --query "Items[].order_id.S" --output text
}
open_orders
# Deliver it: it leaves the index.
aws dynamodb update-item --table-name lele-shop-orders --key "$key" \
  --update-expression "SET #s = :d REMOVE open_status" --expression-attribute-names '{"#s": "status"}' \
  --expression-attribute-values '{":d": {"S": "DELIVERED"}}'
open_orders
```

The first `open_orders` prints `o008`, and the second prints an empty line. The index stays as small as today's work,
whatever the size of the table.

</details>

## Exercise 4 — Conditional writes

Lesson: [Conditional writes and optimistic locking](../04-conditional-writes.md)

The coupon `WINTER` may be used three times in total.

1. Create a table `lele-shop-coupons` and an item with `uses` = 0 and `max_uses` = 3.
2. Write one request that uses the coupon, and refuses the fourth use. Run it five times **at the same time**.
3. What does your request do for a coupon that does not exist?
4. The same customer must not use the coupon twice. What do you add?

<details>
<summary>Solution</summary>

```bash
aws dynamodb create-table --table-name lele-shop-coupons --billing-mode PAY_PER_REQUEST \
  --attribute-definitions AttributeName=code,AttributeType=S --key-schema AttributeName=code,KeyType=HASH
aws dynamodb wait table-exists --table-name lele-shop-coupons
aws dynamodb put-item --table-name lele-shop-coupons \
  --item '{"code": {"S": "WINTER"}, "uses": {"N": "0"}, "max_uses": {"N": "3"}}'
use_coupon() {
  aws dynamodb update-item --table-name lele-shop-coupons --key '{"code": {"S": "WINTER"}}' \
    --update-expression "SET uses = uses + :one" --condition-expression "uses < max_uses" \
    --expression-attribute-values '{":one": {"N": "1"}}' \
    --return-values UPDATED_NEW --query Attributes.uses.N --output text
}
for _ in 1 2 3 4 5; do use_coupon & done; wait
aws dynamodb delete-table --table-name lele-shop-coupons
```

```text
1
2
3
aws: [ERROR]: An error occurred (ConditionalCheckFailedException) when calling the UpdateItem operation: The conditional request failed
aws: [ERROR]: An error occurred (ConditionalCheckFailedException) when calling the UpdateItem operation: The conditional request failed
```

- **2.** Five requests, three winners, in any order. A condition can compare two attributes of the item.
- **3.** It fails with the same exception, because a missing `uses` is not smaller than anything. Without the condition,
  an `update-item` that only sets values would create the coupon.
- **4.** A second item per use, with the key `code` + `customer_id`, written with `attribute_not_exists`. Put it in one
  transaction with the counter, so that both happen or neither does. The table then needs a sort key, or a key such as
  `WINTER#c08`.

</details>

## Exercise 5 — DynamoDB or RDS

Lesson: [DynamoDB or RDS?](../05-dynamodb-or-rds.md)

1. Choose a database for each case, and name what would change your mind:
   - a. Short links: a code maps to a URL. 50 million links, 2,000 reads per second, traffic changes by the hour.
   - b. The back office of a clinic: patients, doctors, appointments, invoices, and a new report every week. 40 users.
   - c. Game scores: the top 100 players of each game, updated all the time.
2. For (a), estimate the read cost in DynamoDB for 30 days, with items under 1 KB.
3. A team says: "We chose DynamoDB because our PostgreSQL was slow." Which questions do you ask?

<details>
<summary>Solution</summary>

- **1a.** DynamoDB: one access pattern, by key, with changing load. If marketing wants to analyse links in many ways,
  export the data to an analytics tool instead of changing the database.
- **1b.** RDS: many relations, changing questions, and little traffic. Nothing here needs DynamoDB.
- **1c.** DynamoDB with an index on `game_id` and `score` works: "top 100 of a game" is one query. If the game needs the
  exact rank of every player, look at a sorted set in Redis or Valkey (ElastiCache), because DynamoDB cannot count
  positions cheaply.
- **2.** 2,000 × 86,400 × 30 = 5,184 million reads. Eventually consistent, that is 2,592 million read units × 0.125 per
  million = **324 a month**. Links never change, so a cache such as CloudFront would remove most of it.
- **3.** Which queries were slow, and what did `EXPLAIN` say? Was an index missing? How many connections were open? What
  are the access patterns? A missing index is fixed in minutes, a migration takes months, and a scan is slow in DynamoDB
  too.

</details>
