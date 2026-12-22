# Reading and writing items

Four operations cover most of what an application does with DynamoDB: put, get, update, and delete. One of them can
erase data without an error, and this lesson shows which.

## Learning objectives

- Choose between `put-item` and `update-item`.
- Write update expressions with placeholders.
- Convert between DynamoDB's typed JSON and Python values, including money.

## Explanation

| Operation | What it does | Watch out |
| --- | --- | --- |
| `put-item` | Writes a **whole** item. If the key exists, the old item is replaced | Attributes you did not send are gone |
| `get-item` | Reads one item by its complete key | A missing item is an empty answer, not an error |
| `update-item` | Changes the attributes you name | Creates the item if the key does not exist |
| `delete-item` | Removes one item | Deleting a missing item succeeds |

An **update expression** has up to four clauses: `SET` (assign, add, subtract), `REMOVE` (delete an attribute), `ADD`
(count, or extend a set), and `DELETE` (take values out of a set). Values are always placeholders that start with `:`.
Attribute names can be placeholders that start with `#`, which you need when the name is one of DynamoDB's
[reserved words](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/ReservedWords.html), such as `name`,
`status`, or `size`.

**Consistency.** `get-item`, `query`, and `scan` are *eventually consistent* by default: for a moment after a write they
may return the old value. `--consistent-read` always returns the latest value and costs twice as much.

**Cost.** One read unit covers 4 KB with a consistent read, or 8 KB with an eventually consistent one. One write unit
covers 1 KB. Sizes are rounded up for each item.

## Example with the CLI

The script is [`examples/items.sh`](examples/items.sh). Write an item and read it:

```bash
aws dynamodb put-item --table-name lele-shop-products \
  --item '{"product_id": {"S": "p01"}, "name": {"S": "Mug"}, "price": {"N": "10.00"}, "stock": {"N": "5"}}'
aws dynamodb get-item --table-name lele-shop-products --key '{"product_id": {"S": "p01"}}' --query Item --output json
```

```text
{
    "stock": {
        "N": "5"
    },
    "price": {
        "N": "10"
    },
    "product_id": {
        "S": "p01"
    },
    "name": {
        "S": "Mug"
    }
}
```

Numbers travel as strings, so no digit is lost on the way. `10.00` came back as `10`: DynamoDB stores the number, not
how it was written. Now sell one mug and rename the product:

```bash
aws dynamodb update-item --table-name lele-shop-products --key '{"product_id": {"S": "p01"}}' \
  --update-expression "SET #n = :name, stock = stock - :one" \
  --expression-attribute-names '{"#n": "name"}' \
  --expression-attribute-values '{":name": {"S": "Blue mug"}, ":one": {"N": "1"}}' \
  --return-values ALL_NEW --query "Attributes.[name.S, price.N, stock.N]" --output text
```

```text
Blue mug    10    4
```

`stock = stock - :one` runs inside DynamoDB. Two sales at the same time both count, which is not true if you read the
stock, subtract in your code, and write it back. Next, change the price the **wrong** way:

```bash
aws dynamodb put-item --table-name lele-shop-products --item '{"product_id": {"S": "p01"}, "price": {"N": "12.00"}}'
aws dynamodb get-item --table-name lele-shop-products --key '{"product_id": {"S": "p01"}}' \
  --query "Item | keys(@)" --output text
```

```text
price   product_id
```

The name and the stock are gone, without a warning. `put-item` replaces; `update-item` changes.

## Example with Python

[`examples/items.py`](examples/items.py) uses the same boto3 client as the other lessons. `TypeSerializer` and
`TypeDeserializer` convert between Python values and typed JSON:

```python
def get_product(product_id: str) -> dict | None:
    """Return the product, or None. A missing item is an answer without "Item", not an exception."""
    answer = ddb.get_item(TableName=TABLE, Key=to_item({"product_id": product_id}))
    return from_item(answer["Item"]) if "Item" in answer else None
```

```bash
python3 03-storage-and-databases/01-beginner/examples/items.py
```

```text
typed JSON: {'N': '10.00'} {'BOOL': True}
read back:  {'name': 'Mug', 'price': Decimal('10'), 'product_id': 'p01', 'tags': {'gift'}, 'in_stock': True}
missing:    None
float:      Float types are not supported. Use Decimal types instead.
```

boto3 refuses `float`, because `0.1 + 0.2` is not `0.3` in binary floating point. Use `Decimal("10.00")`, or store cents
as an integer.

You will also see `boto3.resource("dynamodb").Table(...)` in older code. It converts types for you, and AWS no longer adds
features to that interface.

## Common mistakes

- **`put-item` to change one attribute.** Use `update-item`.
- **`answer["Item"]` without a check.** It raises `KeyError` when the item does not exist.
- **Assuming that `update-item` fails for a missing key.** It creates a half-empty item. Level 02 prevents that with a
  condition.

## Exercise

Do [exercise 5](exercises/README.md#exercise-5--items).

## Further reading

- [Update expressions](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/Expressions.UpdateExpressions.html)
- [DynamoDB read consistency](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/HowItWorks.ReadConsistency.html)
