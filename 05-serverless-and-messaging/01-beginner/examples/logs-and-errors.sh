#!/usr/bin/env bash
# Read a function's logs, see how an error looks from outside and inside, and set a retention. Needs first-function.sh.
set -euo pipefail
work=$(mktemp -d)
cd "$work"
group=/aws/lambda/lele-order-total

echo '{"items": [{"price_cents": 1999, "quantity": 2}]}' > good.json
echo '{"items": [{"price_cents": 1999, "quantity": 0}]}' > bad.json

aws lambda invoke --function-name lele-order-total --payload fileb://good.json answer.json > /dev/null

# A failed function is a successful API call: exit code 0, status 200, and a FunctionError.
aws lambda invoke --function-name lele-order-total --payload fileb://bad.json answer.json
echo "exit code: $?"
python3 -m json.tool answer.json

# The end of the log comes with the answer when you ask for it.
aws lambda invoke --function-name lele-order-total --payload fileb://good.json --log-type Tail \
  --query LogResult --output text answer.json | base64 --decode

# All logs, and only the errors.
sleep 2
aws logs tail $group --format short
aws logs filter-log-events --log-group-name $group --filter-pattern '"[ERROR]"' --query "events[].message" --output text

# Logs are kept forever by default.
aws logs describe-log-groups --log-group-name-prefix $group --query "logGroups[].retentionInDays"
aws logs put-retention-policy --log-group-name $group --retention-in-days 14
aws logs describe-log-groups --log-group-name-prefix $group --query "logGroups[].retentionInDays"
rm -r "$work"
