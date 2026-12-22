#!/usr/bin/env bash
# Keep events that fail: an on-failure destination for a function, and a dead-letter queue for a queue.
# Needs setup-events-lab.sh.
set -euo pipefail
cd "$(dirname "$0")"

# --- An asynchronous event that fails ends in the failures queue, with the error.
bash tools/deploy_function.sh lele-lab-stock flaky
aws lambda update-function-configuration --function-name lele-lab-stock --environment "Variables={WAREHOUSE=down}" > /dev/null
aws lambda wait function-updated-v2 --function-name lele-lab-stock
failures=$(aws sqs create-queue --queue-name lele-lab-failures --query QueueUrl --output text)

# By default Lambda tries twice more, after 1 and 2 minutes. This lab does not wait: no retries.
aws lambda put-function-event-invoke-config --function-name lele-lab-stock --maximum-retry-attempts 0 \
  --destination-config '{"OnFailure": {"Destination": "arn:aws:sqs:us-east-1:000000000000:lele-lab-failures"}}' > /dev/null
aws lambda invoke --function-name lele-lab-stock --invocation-type Event --cli-binary-format raw-in-base64-out \
  --payload '{"order_id": "1001"}' /dev/null
aws sqs receive-message --queue-url "$failures" --wait-time-seconds 20 --query "Messages[0].Body" --output text |
  python3 -m json.tool

# --- A message that fails twice moves to the dead-letter queue.
aws sqs create-queue --queue-name lele-lab-stock-dlq --attributes MessageRetentionPeriod=1209600 > /dev/null
queue=$(aws sqs create-queue --queue-name lele-lab-stock --query QueueUrl --output text --attributes '{
  "VisibilityTimeout": "1",
  "RedrivePolicy": "{\"deadLetterTargetArn\": \"arn:aws:sqs:us-east-1:000000000000:lele-lab-stock-dlq\", \"maxReceiveCount\": \"2\"}"}')
dlq=$(aws sqs get-queue-url --queue-name lele-lab-stock-dlq --query QueueUrl --output text)
aws sqs send-message --queue-url "$queue" --message-body '{"order_id": "1002"}' > /dev/null
for _ in 1 2 3; do
  echo "received: $(aws sqs receive-message --queue-url "$queue" --query "Messages[].Body" --output text)"
  sleep 2
done
echo "in the dead-letter queue: $(aws sqs get-queue-attributes --queue-url "$dlq" \
  --attribute-names ApproximateNumberOfMessages --query Attributes.ApproximateNumberOfMessages --output text)"

# After the fix, move the messages back to the queue they came from.
aws sqs start-message-move-task --source-arn arn:aws:sqs:us-east-1:000000000000:lele-lab-stock-dlq > /dev/null
sleep 5
echo "received again: $(aws sqs receive-message --queue-url "$queue" --wait-time-seconds 5 --query "Messages[].Body" --output text)"

aws lambda delete-function --function-name lele-lab-stock > /dev/null
for url in "$failures" "$queue" "$dlq"; do aws sqs delete-queue --queue-url "$url"; done
