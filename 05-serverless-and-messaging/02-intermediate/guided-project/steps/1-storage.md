# Step 1 — Storage

Two places for two kinds of data: the photos in S3, and what we know about them in DynamoDB.

## Decide the keys first

**The object key** is `products/<product_id>/<file name>`, for example `products/p01/front view.png`. It carries the
product, so the function needs no other source to know where a photo belongs. The prefix `products/` also separates
photos from anything that we add later, such as `thumbnails/`.

**The table** must answer one question: "Which photos does product p01 have?" That is one query:

| | Attribute | Example |
| --- | --- | --- |
| Partition key | `product_id` | `p01` |
| Sort key | `object_key` | `products/p01/front view.png` |

The pair is unique for each photo. If S3 delivers an event twice, the second write meets the same item and does not add
another one.

> **Question.** Why not use the file name as the partition key?
>
> <details>
> <summary>Answer</summary>
>
> Listing a product's photos would then need a scan or an index. And two products with a `front.png` would overwrite each other.
>
> </details>

## Create them

Read [`deploy/1-storage.sh`](../deploy/1-storage.sh), then run it:

```bash
bash deploy/1-storage.sh
```

```text
created the bucket and the table lele-shop-media
```

Three details are worth a look:

- **Block Public Access** is on. Customers will see photos through links that expire, never through a public bucket.
- **Both have the tag** `project=lele-aws`. In step 5, the tag answers "is anything left?".
- **The table is on demand.** Nobody knows yet how many uploads there will be, and an idle table costs only its storage.

## Check

```bash
aws s3api get-public-access-block --bucket lele-shop-media --query "PublicAccessBlockConfiguration.BlockPublicPolicy"
aws dynamodb describe-table --table-name lele-shop-media --query "Table.KeySchema[].[KeyType, AttributeName]" --output text
```

```text
true
HASH    product_id
RANGE   object_key
```

Next: [Step 2 — Record each photo](2-record-media.md)
