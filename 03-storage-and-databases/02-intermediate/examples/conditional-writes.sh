#!/usr/bin/env bash
# Conditional writes: DynamoDB checks and writes in one step, so two clients cannot both win.
set -euo pipefail
table=lele-shop-stock

aws dynamodb create-table --table-name $table --billing-mode PAY_PER_REQUEST \
  --attribute-definitions AttributeName=pk,AttributeType=S \
  --key-schema AttributeName=pk,KeyType=HASH > /dev/null
aws dynamodb wait table-exists --table-name $table

# Create only if it does not exist yet. The second attempt must not overwrite the first.
create() {
  aws dynamodb put-item --table-name $table --condition-expression "attribute_not_exists(pk)" \
    --item "{\"pk\": {\"S\": \"product#p01\"}, \"stock\": {\"N\": \"$1\"}}"
}
create 2
create 99 || echo "exit code: $?"

# Sell one, only while there is stock.
sell() {
  aws dynamodb update-item --table-name $table --key '{"pk": {"S": "product#p01"}}' \
    --update-expression "SET stock = stock - :one" --condition-expression "stock >= :one" \
    --expression-attribute-values '{":one": {"N": "1"}}' \
    --return-values UPDATED_NEW --query "Attributes.stock.N" --output text
}
sell
sell
sell || echo "exit code: $?"

# A transaction: the order and the stock change together, or not at all.
aws dynamodb transact-write-items --transact-items '[
  {"Put": {"TableName": "lele-shop-stock", "Item": {"pk": {"S": "order#o01"}, "product": {"S": "p01"}}}},
  {"Update": {"TableName": "lele-shop-stock", "Key": {"pk": {"S": "product#p01"}},
    "UpdateExpression": "SET stock = stock - :one", "ConditionExpression": "stock >= :one",
    "ExpressionAttributeValues": {":one": {"N": "1"}}}}]' || echo "exit code: $?"
aws dynamodb get-item --table-name $table --key '{"pk": {"S": "order#o01"}}' --query Item

aws dynamodb delete-table --table-name $table > /dev/null
aws dynamodb wait table-not-exists --table-name $table
