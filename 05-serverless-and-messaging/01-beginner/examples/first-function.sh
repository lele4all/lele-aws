#!/usr/bin/env bash
# Package a Python function, create it, invoke it, and change its configuration. Needs setup-function-lab.sh.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
cd "$work"

# The package is a ZIP file with app.py at its root.
python3 -m zipfile -c function.zip "$here/functions/order_total/app.py"
python3 -m zipfile -l function.zip

aws lambda delete-function --function-name lele-order-total > /dev/null 2>&1 || true
aws lambda create-function --function-name lele-order-total --runtime python3.13 --handler app.handler \
  --zip-file fileb://function.zip --role arn:aws:iam::000000000000:role/lele-function \
  --query "[State, MemorySize, Timeout]" --output text
aws lambda wait function-active-v2 --function-name lele-order-total

# Two calls. The second one reuses the execution environment.
echo '{"items": [{"price_cents": 1999, "quantity": 2}, {"price_cents": 500, "quantity": 1}]}' > order.json
aws lambda invoke --function-name lele-order-total --payload fileb://order.json answer.json
cat answer.json; echo
aws lambda invoke --function-name lele-order-total --payload fileb://order.json answer.json > /dev/null
cat answer.json; echo

# Change the configuration without touching the code. New settings need a new environment.
aws lambda update-function-configuration --function-name lele-order-total --environment "Variables={CURRENCY=EUR}" \
  --memory-size 256 --query "[MemorySize, LastUpdateStatus]" --output text
aws lambda wait function-updated-v2 --function-name lele-order-total
aws lambda invoke --function-name lele-order-total --payload fileb://order.json answer.json > /dev/null
cat answer.json; echo

# New code is a new package.
aws lambda update-function-code --function-name lele-order-total --zip-file fileb://function.zip \
  --query "[LastUpdateStatus, Handler]" --output text
aws lambda wait function-updated-v2 --function-name lele-order-total
rm -r "$work"
