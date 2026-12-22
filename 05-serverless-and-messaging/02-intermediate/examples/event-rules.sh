#!/usr/bin/env bash
# Route events with EventBridge: test a pattern, create a bus and a rule, and send events to a queue.
set -euo pipefail
cd "$(dirname "$0")"

# A pattern is a filter in JSON. Test it before you create anything.
for total in 25000 900; do
  aws events test-event-pattern --event-pattern file://policies/large-orders.json --query Result --event "{
    \"id\": \"1\", \"account\": \"000000000000\", \"region\": \"us-east-1\", \"time\": \"2026-12-22T10:00:00Z\",
    \"resources\": [], \"source\": \"lele.shop.orders\", \"detail-type\": \"OrderPlaced\",
    \"detail\": {\"order_id\": \"1001\", \"total_cents\": $total}}"
done

aws events create-event-bus --name lele-lab > /dev/null
rule=$(aws events put-rule --name large-orders --event-bus-name lele-lab --query RuleArn --output text \
  --event-pattern file://policies/large-orders.json)
aws sqs create-queue --queue-name lele-lab-review > /dev/null
python3 tools/allow_sender.py lele-lab-review events.amazonaws.com "$rule"
aws events put-targets --rule large-orders --event-bus-name lele-lab \
  --targets Id=review-queue,Arn=arn:aws:sqs:us-east-1:000000000000:lele-lab-review

order() {
  echo "{\"EventBusName\": \"lele-lab\", \"Source\": \"lele.shop.orders\", \"DetailType\": \"OrderPlaced\",
    \"Detail\": \"{\\\"order_id\\\": \\\"$1\\\", \\\"total_cents\\\": $2}\"}"
}
aws events put-events --entries "[$(order 1001 25000), $(order 1002 900)]" --query FailedEntryCount

queue=$(aws sqs get-queue-url --queue-name lele-lab-review --query QueueUrl --output text)
aws sqs receive-message --queue-url "$queue" --max-number-of-messages 10 --wait-time-seconds 5 \
  --query "Messages[].Body" --output text | python3 -m json.tool

# A malformed entry does not fail the command. Always look at FailedEntryCount.
aws events put-events --entries '[{"EventBusName": "lele-lab", "Source": "lele.shop.orders"}]'
echo "exit code: $?"

aws events remove-targets --rule large-orders --event-bus-name lele-lab --ids review-queue > /dev/null
aws events delete-rule --name large-orders --event-bus-name lele-lab
aws events delete-event-bus --name lele-lab
aws sqs delete-queue --queue-url "$queue"
