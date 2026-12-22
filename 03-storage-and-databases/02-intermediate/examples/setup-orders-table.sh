#!/usr/bin/env bash
# Create the table lele-shop-orders with 400 orders: 40 customers with 10 orders each, 8 orders still open.
# Lesson 3 uses it. Safe to run again.
set -euo pipefail
table=lele-shop-orders

if aws dynamodb delete-table --table-name $table > /dev/null 2>&1; then
  aws dynamodb wait table-not-exists --table-name $table
fi
aws dynamodb create-table --table-name $table --billing-mode PAY_PER_REQUEST \
  --attribute-definitions AttributeName=customer_id,AttributeType=S AttributeName=placed_at,AttributeType=S \
  --key-schema AttributeName=customer_id,KeyType=HASH AttributeName=placed_at,KeyType=RANGE > /dev/null
aws dynamodb wait table-exists --table-name $table

python3 - "$table" <<'PY'
import sys

import boto3

ddb, table = boto3.client("dynamodb"), sys.argv[1]
puts = []
for number in range(400):
    customer, month = number % 40 + 1, number // 40 + 1
    item = {
        "customer_id": {"S": f"c{customer:02}"},
        "placed_at": {"S": f"2026-{month:02}-{number % 28 + 1:02}T10:00:00Z"},
        "order_id": {"S": f"o{number + 1:03}"},
        "status": {"S": "OPEN" if number % 50 == 7 else "DELIVERED"},
        "total": {"N": str(10 + number % 90)},
        "address": {"S": "1 Example Street, " + "x" * 300},
    }
    puts.append({"PutRequest": {"Item": item}})
for start in range(0, len(puts), 25):  # batch-write-item accepts at most 25 writes
    request = {table: puts[start : start + 25]}
    while request:  # DynamoDB may return part of the batch: send that part again
        request = ddb.batch_write_item(RequestItems=request)["UnprocessedItems"]
PY
echo "ready: table $table with 400 orders"
