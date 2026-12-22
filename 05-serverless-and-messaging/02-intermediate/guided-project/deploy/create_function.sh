#!/usr/bin/env bash
# Create one function with its own role, its own log group, and no other permissions than its policy file.
# Usage: create_function.sh <record-media|list-media> <environment variables>
set -euo pipefail
cd "$(dirname "$0")/.."
name=lele-shop-$1
work=$(mktemp -d)

aws iam create-role --role-name "$name" --assume-role-policy-document file://policies/trust-lambda.json > /dev/null
aws iam put-role-policy --role-name "$name" --policy-name "$1" --policy-document "file://policies/$1.json"

# The script creates the log group, so the function does not need that permission and the retention is set from the start.
aws logs create-log-group --log-group-name "/aws/lambda/$name" --tags project=lele-aws
aws logs put-retention-policy --log-group-name "/aws/lambda/$name" --retention-in-days 14

python3 -m zipfile -c "$work/function.zip" "functions/${1//-/_}/app.py"
create() {
  aws lambda create-function --function-name "$name" --runtime python3.13 --handler app.handler \
    --timeout 10 --memory-size 256 --zip-file "fileb://$work/function.zip" --tags project=lele-aws \
    --role "arn:aws:iam::000000000000:role/$name" --environment "Variables={$2}" > /dev/null
}
# On AWS, a new role takes some seconds to be usable everywhere, and Lambda refuses it until then.
for attempt in 1 2 3 4 5; do
  create "$@" && break
  [ "$attempt" -lt 5 ] || exit 1
  sleep 5
done
aws lambda wait function-active-v2 --function-name "$name"
rm -r "$work"
echo "created the function $name"
