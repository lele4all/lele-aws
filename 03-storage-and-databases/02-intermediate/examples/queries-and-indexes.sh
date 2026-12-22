#!/usr/bin/env bash
# Query, scan, and a global secondary index, with the read units that each one consumes.
# Needs the table from setup-orders-table.sh.
set -euo pipefail
table=lele-shop-orders

# Query: one customer, newest order first. DynamoDB reads only the items it returns.
aws dynamodb query --table-name $table --key-condition-expression "customer_id = :c" \
  --expression-attribute-values '{":c": {"S": "c08"}}' --no-scan-index-forward --limit 3 --no-paginate \
  --query "Items[].[placed_at.S, order_id.S, status.S]" --output text

# A range on the sort key: the orders of one quarter.
aws dynamodb query --table-name $table \
  --key-condition-expression "customer_id = :c AND placed_at BETWEEN :from AND :to" \
  --expression-attribute-values '{":c": {"S": "c08"}, ":from": {"S": "2026-04"}, ":to": {"S": "2026-07"}}' \
  --return-consumed-capacity TOTAL \
  --query "{Count: Count, Scanned: ScannedCount, Units: ConsumedCapacity.CapacityUnits}"

# "All open orders" is not in the key, so the only way is to read the whole table and filter afterwards.
aws dynamodb scan --table-name $table --filter-expression "#s = :open" \
  --expression-attribute-names '{"#s": "status"}' --expression-attribute-values '{":open": {"S": "OPEN"}}' \
  --return-consumed-capacity TOTAL \
  --query "{Count: Count, Scanned: ScannedCount, Units: ConsumedCapacity.CapacityUnits}"

# A global secondary index is a copy of the table with another key, which DynamoDB keeps up to date.
aws dynamodb update-table --table-name $table \
  --attribute-definitions AttributeName=status,AttributeType=S AttributeName=placed_at,AttributeType=S \
  --global-secondary-index-updates '[{"Create": {"IndexName": "by-status",
    "KeySchema": [{"AttributeName": "status", "KeyType": "HASH"}, {"AttributeName": "placed_at", "KeyType": "RANGE"}],
    "Projection": {"ProjectionType": "INCLUDE", "NonKeyAttributes": ["order_id", "total"]}}}]' > /dev/null
until [ "$(aws dynamodb describe-table --table-name $table \
  --query "Table.GlobalSecondaryIndexes[0].IndexStatus" --output text)" = ACTIVE ]; do sleep 1; done

aws dynamodb query --table-name $table --index-name by-status --key-condition-expression "#s = :open" \
  --expression-attribute-names '{"#s": "status"}' --expression-attribute-values '{":open": {"S": "OPEN"}}' \
  --return-consumed-capacity TOTAL \
  --query "{Count: Count, Scanned: ScannedCount, Units: ConsumedCapacity.CapacityUnits}"

# An index answers with its own copy: attributes that were not projected are missing.
aws dynamodb query --table-name $table --index-name by-status --key-condition-expression "#s = :open" \
  --expression-attribute-names '{"#s": "status"}' --expression-attribute-values '{":open": {"S": "OPEN"}}' \
  --query "Items[0] | keys(@)" --output text

# An index is updated a moment after the table, so it cannot promise the newest data.
aws dynamodb query --table-name $table --index-name by-status --consistent-read --key-condition-expression "#s = :open" \
  --expression-attribute-names '{"#s": "status"}' --expression-attribute-values '{":open": {"S": "OPEN"}}' \
  || echo "exit code: $?"
