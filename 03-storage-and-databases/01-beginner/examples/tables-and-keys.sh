#!/usr/bin/env bash
# DynamoDB tables: a table with a partition key, and one with a partition key and a sort key.
set -euo pipefail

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

# Items of one table can have different attributes. Only the key is required.
aws dynamodb put-item --table-name lele-shop-products \
  --item '{"product_id": {"S": "p01"}, "name": {"S": "Mug"}, "price": {"N": "10.00"}, "tags": {"SS": ["kitchen", "gift"]}}'
aws dynamodb put-item --table-name lele-shop-products \
  --item '{"product_id": {"S": "p02"}, "name": {"S": "Poster"}, "price": {"N": "15.50"}, "size": {"M": {"w": {"N": "50"}, "h": {"N": "70"}}}}'

# Without the key, or with the wrong type for it, DynamoDB refuses the item.
aws dynamodb put-item --table-name lele-shop-products --item '{"name": {"S": "No key"}}' || echo "exit code: $?"

# One customer's cart is an item collection: same partition key, sorted by the sort key.
for line in c01:p02:1 c01:p01:2 c02:p01:1; do
  IFS=: read -r customer product quantity <<< "$line"
  aws dynamodb put-item --table-name lele-shop-carts \
    --item "{\"customer_id\": {\"S\": \"$customer\"}, \"product_id\": {\"S\": \"$product\"}, \"quantity\": {\"N\": \"$quantity\"}}"
done
aws dynamodb query --table-name lele-shop-carts --key-condition-expression "customer_id = :c" \
  --expression-attribute-values '{":c": {"S": "c01"}}' --query "Items[].[product_id.S, quantity.N]" --output text

# The full primary key is needed to get one item.
aws dynamodb get-item --table-name lele-shop-carts --key '{"customer_id": {"S": "c01"}}' || echo "exit code: $?"

aws dynamodb delete-table --table-name lele-shop-products > /dev/null
aws dynamodb delete-table --table-name lele-shop-carts > /dev/null
aws dynamodb wait table-not-exists --table-name lele-shop-products
aws dynamodb wait table-not-exists --table-name lele-shop-carts
