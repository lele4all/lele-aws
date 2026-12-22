#!/usr/bin/env bash
# Delete the table that setup-orders-table.sh created.
set -euo pipefail
aws dynamodb delete-table --table-name lele-shop-orders > /dev/null
aws dynamodb wait table-not-exists --table-name lele-shop-orders
echo "clean"
