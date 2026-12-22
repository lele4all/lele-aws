#!/usr/bin/env bash
# Package functions/<folder>/app.py and create the Lambda function <name> with it, replacing an older one.
# Usage: deploy_function.sh <name> <folder>
set -euo pipefail
name=$1
app="$(cd "$(dirname "$0")/.." && pwd)/functions/$2/app.py"
work=$(mktemp -d)
python3 -m zipfile -c "$work/function.zip" "$app"
aws lambda delete-function --function-name "$name" > /dev/null 2>&1 || true
aws lambda create-function --function-name "$name" --runtime python3.13 --handler app.handler --timeout 5 \
  --zip-file "fileb://$work/function.zip" --role arn:aws:iam::000000000000:role/lele-lab-function > /dev/null
aws lambda wait function-active-v2 --function-name "$name"
rm -r "$work"
echo "deployed $name"
