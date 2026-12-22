# Queries, scans, and indexes

DynamoDB is fast when you ask by key and slow, and expensive, when you do not. This lesson measures the difference, then
adds an index for a question that the key cannot answer.

## Learning objectives

- Query an item collection with conditions on the sort key.
- Explain why a filter does not make a scan cheaper.
- Design a global secondary index, and name its limits.

## Explanation

| Operation | Reads | Use it for |
| --- | --- | --- |
| `get-item` | One item by its full key | "Order o123 of customer c03" |
| `query` | One partition key, optionally a range of the sort key | "The orders of customer c08 in the second quarter" |
| `scan` | The **whole** table | Exports and one-off jobs. Not a page that a user waits for |

A `--filter-expression` runs **after** the items are read. You pay for everything that was read, not for what is
returned. The answer says so: `ScannedCount` is what was read and `Count` is what was left.

Both `query` and `scan` return at most 1 MB per request, before the filter. The answer then has a `LastEvaluatedKey`,
which you send as the start of the next request. The CLI and boto3's paginators do that for you.

### Secondary indexes

A **global secondary index** (GSI) is a copy of the table with a different key, which DynamoDB maintains. You query it
like a table.

| Property | What it means for you |
| --- | --- |
| Its key does not have to be unique | Many orders can share the status `OPEN` |
| It is updated a moment after the table | A GSI query cannot be strongly consistent |
| It contains only **projected** attributes | `KEYS_ONLY`, `INCLUDE` some, or `ALL`. Other attributes are missing from the answer |
| It costs storage and writes | Each write to the table may also write to each index |
| An item without the index key is not in the index | A **sparse** index: small and cheap |

An index key can use up to four attributes for its partition key and four for its sort key. In older code and articles
you will see them joined into one text attribute instead, such as `OPEN#2026-12-01`.

A **local secondary index** (LSI) keeps the table's partition key and changes only the sort key. It can be strongly
consistent, but you must create it with the table, and it limits each item collection to 10 GB. Prefer a GSI unless you
need that consistency.

## Example

The setup script created `lele-shop-orders`: 400 orders of 40 customers, with `customer_id` as the partition key and
`placed_at` as the sort key. The commands are in [`examples/queries-and-indexes.sh`](examples/queries-and-indexes.sh).

**A customer's three newest orders.** The sort key gives the order, and `--limit` stops the reading:

```bash
aws dynamodb query --table-name lele-shop-orders --key-condition-expression "customer_id = :c" \
  --expression-attribute-values '{":c": {"S": "c08"}}' --no-scan-index-forward --limit 3 --no-paginate \
  --query "Items[].[placed_at.S, order_id.S, status.S]" --output text
```

```text
2026-10-04T10:00:00Z    o368    DELIVERED
2026-09-20T10:00:00Z    o328    DELIVERED
2026-08-08T10:00:00Z    o288    DELIVERED
```

**A range.** Timestamps in ISO 8601 sort correctly as text, so `BETWEEN` works on them. Ask what the request cost:

```bash
aws dynamodb query --table-name lele-shop-orders \
  --key-condition-expression "customer_id = :c AND placed_at BETWEEN :from AND :to" \
  --expression-attribute-values '{":c": {"S": "c08"}, ":from": {"S": "2026-04"}, ":to": {"S": "2026-07"}}' \
  --return-consumed-capacity TOTAL \
  --query "{Count: Count, Scanned: ScannedCount, Units: ConsumedCapacity.CapacityUnits}"
```

```text
{
    "Count": 3,
    "Scanned": 3,
    "Units": 0.5
}
```

**All open orders.** Neither key helps, so this is a scan with a filter:

```bash
aws dynamodb scan --table-name lele-shop-orders --filter-expression "#s = :open" \
  --expression-attribute-names '{"#s": "status"}' --expression-attribute-values '{":open": {"S": "OPEN"}}' \
  --return-consumed-capacity TOTAL \
  --query "{Count: Count, Scanned: ScannedCount, Units: ConsumedCapacity.CapacityUnits}"
```

```text
{
    "Count": 8,
    "Scanned": 400,
    "Units": 20.0
}
```

It read 400 orders to return 8. With four million orders it would read four million, and still return the few that are
open.

**With an index.** Add a GSI to the existing table, wait until it is `ACTIVE`, and ask again:

```bash
aws dynamodb update-table --table-name lele-shop-orders \
  --attribute-definitions AttributeName=status,AttributeType=S AttributeName=placed_at,AttributeType=S \
  --global-secondary-index-updates '[{"Create": {"IndexName": "by-status",
    "KeySchema": [{"AttributeName": "status", "KeyType": "HASH"}, {"AttributeName": "placed_at", "KeyType": "RANGE"}],
    "Projection": {"ProjectionType": "INCLUDE", "NonKeyAttributes": ["order_id", "total"]}}}]'
aws dynamodb query --table-name lele-shop-orders --index-name by-status --key-condition-expression "#s = :open" \
  --expression-attribute-names '{"#s": "status"}' --expression-attribute-values '{":open": {"S": "OPEN"}}' \
  --return-consumed-capacity TOTAL \
  --query "{Count: Count, Scanned: ScannedCount, Units: ConsumedCapacity.CapacityUnits}"
```

```text
{
    "Count": 8,
    "Scanned": 8,
    "Units": 0.5
}
```

Half a unit instead of 20, and it stays small as the table grows. The items have the projected attributes and all keys
(`placed_at`, `order_id`, `customer_id`, `status`, `total`), and no address. Asking the index for a consistent read fails:

```text
aws: [ERROR]: An error occurred (ValidationException) when calling the Query operation: Consistent reads are not supported on global secondary indexes
```

One weakness remains. Almost every order ends as `DELIVERED`, so one index partition key receives nearly all writes. A
busy shop can hit the limit of 1,000 write units per second there, and that slows down writes to the table itself.
Exercise 3 fixes it with a sparse index.

## Common mistakes

- **Adding a filter and calling it a query.** Compare `ScannedCount` with `Count`. If they are far apart, you need a key
  or an index.
- **`--limit` with a filter.** The limit counts items **read**, so a page can be empty although matches exist later.
- **One index per question, without thinking.** Each index is paid for on writes. Look for one that answers several
  questions.

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--queries-and-indexes).

## Further reading

- [Using global secondary indexes](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/GSI.html)
- [Best practices for querying and scanning](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/bp-query-scan.html)
