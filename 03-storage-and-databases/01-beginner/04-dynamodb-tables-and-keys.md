# DynamoDB tables and keys

DynamoDB is a database without a server to manage: you create a table and send requests. It answers in a few
milliseconds with ten items or ten billion, **if** you ask by key. Choosing the key is therefore the most important
decision, and it cannot be changed later.

## Learning objectives

- Name the parts of a table: items, attributes, and the primary key.
- Explain what the partition key and the sort key do.
- Create both kinds of tables, and choose a key from an access pattern.

## Explanation

| Term | Meaning | Close to, in SQL |
| --- | --- | --- |
| **Table** | A set of items | Table |
| **Item** | One record, up to 400 KB, identified by its primary key | Row |
| **Attribute** | A named, typed value. Items of one table can have different attributes | Column |
| **Primary key** | What makes an item unique, and the way to read it | Primary key |

There are two kinds of primary key:

- **Partition key only**: one item per value. Good for "get product p01".
- **Partition key and sort key**: many items per partition key, stored together and sorted by the sort key. Good for "get
  everything in the cart of customer c01".

```mermaid
flowchart LR
  k1["customer_id = c01"] --> h(("hash"))
  k2["customer_id = c02"] --> h
  h --> pa["Partition A<br/>c01 / p01<br/>c01 / p02"]
  h --> pb["Partition B<br/>c02 / p01"]
```

DynamoDB hashes the partition key to decide which **partition** stores the item. All items with the same partition key are
an **item collection**. Each partition serves up to 3,000 read units and 1,000 write units per second, so a good partition
key has many different values that are used evenly. `customer_id` is good. `country` is not: most traffic hits one value.

You declare only the key attributes when you create a table. The types are `S` (string), `N` (number), `B` (binary),
`BOOL`, `NULL`, `L` (list), `M` (map), and the sets `SS`, `NS`, and `BS`. Keys can only be `S`, `N`, or `B`.

**Billing mode.** `PAY_PER_REQUEST` (on-demand) bills each read and write, and nothing for an idle table except storage.
It is the simplest choice, and the lessons use it. `PROVISIONED` reserves capacity per hour and can be cheaper for
steady traffic.

## Example

The script is [`examples/tables-and-keys.sh`](examples/tables-and-keys.sh). It creates one table of each kind:

```bash
aws dynamodb create-table --table-name lele-shop-products --billing-mode PAY_PER_REQUEST \
  --attribute-definitions AttributeName=product_id,AttributeType=S \
  --key-schema AttributeName=product_id,KeyType=HASH \
  --query "TableDescription.[TableName, TableStatus]" --output text
aws dynamodb create-table --table-name lele-shop-carts --billing-mode PAY_PER_REQUEST \
  --attribute-definitions AttributeName=customer_id,AttributeType=S AttributeName=product_id,AttributeType=S \
  --key-schema AttributeName=customer_id,KeyType=HASH AttributeName=product_id,KeyType=RANGE \
  --query "TableDescription.[TableName, TableStatus]" --output text
aws dynamodb wait table-exists --table-name lele-shop-products
aws dynamodb wait table-exists --table-name lele-shop-carts
```

```text
lele-shop-products  CREATING
lele-shop-carts     CREATING
```

`HASH` is the API's old name for the partition key, and `RANGE` for the sort key. Creating a table takes a moment, so wait
before you write. The CLI's `wait` checks every 20 seconds, so it can seem stuck.

Two products with different attributes fit in one table. An item without its key does not:

```bash
aws dynamodb put-item --table-name lele-shop-products \
  --item '{"product_id": {"S": "p01"}, "name": {"S": "Mug"}, "price": {"N": "10.00"}, "tags": {"SS": ["kitchen", "gift"]}}'
aws dynamodb put-item --table-name lele-shop-products \
  --item '{"product_id": {"S": "p02"}, "name": {"S": "Poster"}, "price": {"N": "15.50"}, "size": {"M": {"w": {"N": "50"}, "h": {"N": "70"}}}}'
aws dynamodb put-item --table-name lele-shop-products --item '{"name": {"S": "No key"}}' || echo "exit code: $?"
```

```text
aws: [ERROR]: An error occurred (ValidationException) when calling the PutItem operation: One or more parameter values were invalid: Missing the key product_id in the item
exit code: 254
```

The script puts three lines into two carts. One **query** reads one cart, sorted by the sort key:

```bash
aws dynamodb query --table-name lele-shop-carts --key-condition-expression "customer_id = :c" \
  --expression-attribute-values '{":c": {"S": "c01"}}' --query "Items[].[product_id.S, quantity.N]" --output text
aws dynamodb get-item --table-name lele-shop-carts --key '{"customer_id": {"S": "c01"}}' || echo "exit code: $?"
```

```text
p01     2
p02     1
aws: [ERROR]: An error occurred (ValidationException) when calling the GetItem operation: The provided key element does not match the schema
exit code: 254
```

`p02` was written first and comes second: the sort key decides the order. `get-item` failed because it returns exactly
one item, so it needs the **complete** key. `:c` is a placeholder for a value, like a parameter in a prepared SQL
statement.

## Common mistakes

- **Designing the table like SQL.** Start from the questions the application asks, not from the entities.
- **A date or a status as the partition key.** All of today's writes go to one partition.
- **Declaring every attribute.** `--attribute-definitions` is only for key attributes; anything else is an error.
- **Planning to change the key later.** You cannot. You create a new table and copy the data.

## Exercise

Do [exercise 4](exercises/README.md#exercise-4--tables-and-keys).

## Further reading

- [Core components of DynamoDB](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/HowItWorks.CoreComponents.html)
- [Best practices for partition keys](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/bp-partition-key-design.html)
