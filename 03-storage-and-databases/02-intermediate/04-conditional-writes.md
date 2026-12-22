# Conditional writes and optimistic locking

Two customers buy the last mug in the same second. Both requests read "1 in stock", and both sell it. This lesson makes
the second one fail, without locks and without a queue.

## Learning objectives

- Use a condition to create an item only once and to protect a limit.
- Detect concurrent changes with a version number.
- Change two items together with a transaction, and say when it is worth it.

## Explanation

The bug has a name, the **lost update**, and it comes from "read, decide in my code, write". A **conditional write**
moves the decision into DynamoDB: it checks a condition on the current item and writes in one step. If the condition is
false, nothing changes and you get a `ConditionalCheckFailedException`.

| Need | Condition |
| --- | --- |
| Create, never overwrite | `attribute_not_exists(pk)` |
| Change only what exists | `attribute_exists(pk)` |
| Never go below zero | `stock >= :n` |
| Nobody changed it since I read it | `version = :expected` |

**Optimistic locking** is the last row. "Optimistic" means that you do not lock: you assume that conflicts are rare,
detect them, and try again. If conflicts are common, all those retries cost more than they save, and you should
redesign, for example with an atomic `stock = stock - :one`.

**Transactions** (`transact-write-items`) apply up to 100 writes together or not at all, across tables. They cost twice
the write units. Use them when two items must agree, and a single conditional write when one item is enough.

## Example: conditions and a transaction

The script is [`examples/conditional-writes.sh`](examples/conditional-writes.sh). It creates a product with a stock of
2, and tries to create it again:

```bash
aws dynamodb put-item --table-name lele-shop-stock --condition-expression "attribute_not_exists(pk)" \
  --item '{"pk": {"S": "product#p01"}, "stock": {"N": "99"}}' || echo "exit code: $?"
```

```text
aws: [ERROR]: An error occurred (ConditionalCheckFailedException) when calling the PutItem operation: The conditional request failed
exit code: 254
```

`attribute_not_exists(pk)` reads as "no item with this key exists". Now sell one, three times:

```bash
sell() {
  aws dynamodb update-item --table-name lele-shop-stock --key '{"pk": {"S": "product#p01"}}' \
    --update-expression "SET stock = stock - :one" --condition-expression "stock >= :one" \
    --expression-attribute-values '{":one": {"N": "1"}}' \
    --return-values UPDATED_NEW --query "Attributes.stock.N" --output text
}
sell
sell
sell || echo "exit code: $?"
```

```text
1
0
aws: [ERROR]: An error occurred (ConditionalCheckFailedException) when calling the UpdateItem operation: The conditional request failed
exit code: 254
```

A sale should also record an order. The transaction writes the order **and** takes the stock, and the stock is empty:

```bash
aws dynamodb transact-write-items --transact-items '[
  {"Put": {"TableName": "lele-shop-stock", "Item": {"pk": {"S": "order#o01"}, "product": {"S": "p01"}}}},
  {"Update": {"TableName": "lele-shop-stock", "Key": {"pk": {"S": "product#p01"}},
    "UpdateExpression": "SET stock = stock - :one", "ConditionExpression": "stock >= :one",
    "ExpressionAttributeValues": {":one": {"N": "1"}}}}]' || echo "exit code: $?"
aws dynamodb get-item --table-name lele-shop-stock --key '{"pk": {"S": "order#o01"}}' --query Item
```

```text
aws: [ERROR]: An error occurred (TransactionCanceledException) when calling the TransactWriteItems operation: Transaction cancelled, please refer cancellation reasons for specific reasons [None, ConditionalCheckFailed]

Additional error details:
CancellationReasons: <complex value>
Use "--cli-error-format json" or another error format to see the full details.
exit code: 254
null
```

The reasons come in the order of your writes: `None` for the order, `ConditionalCheckFailed` for the stock. The order
was not written either.

## Example: optimistic locking

In [`examples/optimistic_locking.py`](examples/optimistic_locking.py), Ana and Bruno edit the same page. The page has a
`version`, and saving requires the version that was read:

```python
ddb.update_item(
    TableName=TABLE,
    Key=KEY,
    UpdateExpression="SET #t = :text, version = :next",
    ConditionExpression="version = :expected",
    ...
)
```

```bash
python3 03-storage-and-databases/02-intermediate/examples/optimistic_locking.py
```

```text
Ana saves:          True
Bruno saves:        False
Bruno tries again:  ('We sell mugs and posters since 2020', 3)
```

Without the condition, Bruno would have erased "and posters", and nobody would know. The retry reads again and applies the
change to the **new** text. Repeating the old write with the new version number would only hide the lost update.

## Common mistakes

- **Read, check in code, then write.** The check is out of date when you write. Put it in the condition.
- **Treating the exception as a failure to log and forget.** It is an expected answer: "sold out", or "read again".
- **Retrying forever.** Limit the attempts, and tell the user after the last one.
- **Transactions everywhere.** One conditional update is cheaper and simpler.

## Exercise

Do [exercise 4](exercises/README.md#exercise-4--conditional-writes).

## Further reading

- [Condition expressions](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/Expressions.ConditionExpressions.html)
- [Optimistic locking with version number](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/BestPractices_OptimisticLocking.html)
- [DynamoDB transactions](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/transactions.html)
