#!/usr/bin/env bash
# Let Lambda read a queue in batches, with one bad message in the batch. Needs setup-events-lab.sh.
set -euo pipefail
cd "$(dirname "$0")"

bash tools/deploy_function.sh lele-lab-emails emails

# A visibility timeout below the function's timeout is refused.
queue=$(aws sqs create-queue --queue-name lele-lab-emails --attributes VisibilityTimeout=2 --query QueueUrl --output text)
aws lambda create-event-source-mapping --function-name lele-lab-emails --batch-size 10 \
  --event-source-arn arn:aws:sqs:us-east-1:000000000000:lele-lab-emails || echo "exit code: $?"

# AWS recommends six times the function's timeout. This lab uses 10 seconds, so that the retry comes soon.
aws sqs set-queue-attributes --queue-url "$queue" --attributes VisibilityTimeout=10
mapping=$(aws lambda create-event-source-mapping --function-name lele-lab-emails --batch-size 10 \
  --event-source-arn arn:aws:sqs:us-east-1:000000000000:lele-lab-emails \
  --function-response-types ReportBatchItemFailures --query UUID --output text)

aws sqs send-message-batch --queue-url "$queue" --query "length(Successful)" --entries '[
  {"Id": "1", "MessageBody": "{\"order_id\": \"1001\", \"email\": \"ana@example.com\"}"},
  {"Id": "2", "MessageBody": "{\"order_id\": \"1002\"}"},
  {"Id": "3", "MessageBody": "{\"order_id\": \"1003\", \"email\": \"rui@example.com\"}"}]'
sleep 20
aws logs filter-log-events --log-group-name /aws/lambda/lele-lab-emails --filter-pattern '?batch ?sent ?failed' \
  --query "events[].[message]" --output text | sed '/^$/d'

aws lambda delete-event-source-mapping --uuid "$mapping" > /dev/null
aws lambda delete-function --function-name lele-lab-emails > /dev/null
aws sqs delete-queue --queue-url "$queue"
