#!/usr/bin/env bash
# Read and write items: put replaces, update changes, get returns, delete removes.
set -euo pipefail
table=lele-shop-products

aws dynamodb create-table --table-name $table --billing-mode PAY_PER_REQUEST \
  --attribute-definitions AttributeName=product_id,AttributeType=S \
  --key-schema AttributeName=product_id,KeyType=HASH > /dev/null
aws dynamodb wait table-exists --table-name $table

aws dynamodb put-item --table-name $table \
  --item '{"product_id": {"S": "p01"}, "name": {"S": "Mug"}, "price": {"N": "10.00"}, "stock": {"N": "5"}}'
aws dynamodb get-item --table-name $table --key '{"product_id": {"S": "p01"}}' --query Item --output json

# update-item changes only what you name. "name" is a reserved word, so it needs a placeholder.
aws dynamodb update-item --table-name $table --key '{"product_id": {"S": "p01"}}' \
  --update-expression "SET #n = :name, stock = stock - :one" \
  --expression-attribute-names '{"#n": "name"}' \
  --expression-attribute-values '{":name": {"S": "Blue mug"}, ":one": {"N": "1"}}' \
  --return-values ALL_NEW --query "Attributes.[name.S, price.N, stock.N]" --output text

# put-item replaces the WHOLE item: name and stock are gone.
aws dynamodb put-item --table-name $table --item '{"product_id": {"S": "p01"}, "price": {"N": "12.00"}}'
aws dynamodb get-item --table-name $table --key '{"product_id": {"S": "p01"}}' --query "Item | keys(@)" --output text

# A missing item is an empty answer, not an error.
aws dynamodb delete-item --table-name $table --key '{"product_id": {"S": "p01"}}'
aws dynamodb get-item --table-name $table --key '{"product_id": {"S": "p01"}}' --query Item

aws dynamodb delete-table --table-name $table > /dev/null
aws dynamodb wait table-not-exists --table-name $table
