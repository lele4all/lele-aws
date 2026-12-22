#!/usr/bin/env bash
# Send, receive, and delete messages, and watch the visibility timeout.
set -euo pipefail

queue=$(aws sqs create-queue --queue-name lele-emails --attributes VisibilityTimeout=5 --query QueueUrl --output text)
echo "$queue"

aws sqs send-message --queue-url "$queue" --message-body '{"order_id": "1001", "template": "receipt"}' --query MessageId
count() {
  aws sqs get-queue-attributes --queue-url "$queue" --query "Attributes" \
    --attribute-names ApproximateNumberOfMessages ApproximateNumberOfMessagesNotVisible
}
count

# Receiving hides the message. It does not remove it.
aws sqs receive-message --queue-url "$queue" --query "Messages[].Body" --output text
aws sqs receive-message --queue-url "$queue" --query "Messages[].Body" --output text
count

# Nobody deleted it, so it comes back after 5 seconds.
sleep 6
aws sqs receive-message --queue-url "$queue" --message-system-attribute-names ApproximateReceiveCount \
  --query "Messages[0].{body: Body, receives: Attributes.ApproximateReceiveCount}"

# Delete with the receipt handle of the last receive, not with the message ID.
sleep 6
handle=$(aws sqs receive-message --queue-url "$queue" --query "Messages[0].ReceiptHandle" --output text)
aws sqs delete-message --queue-url "$queue" --receipt-handle "$handle"
count

# Long polling: wait up to 2 seconds for a message instead of returning at once.
time aws sqs receive-message --queue-url "$queue" --wait-time-seconds 2

# A FIFO queue keeps the order inside a group and drops duplicates that arrive within 5 minutes.
fifo=$(aws sqs create-queue --queue-name lele-payments.fifo --query QueueUrl --output text \
  --attributes FifoQueue=true,ContentBasedDeduplication=true)
for body in charge-1001 charge-1001 refund-1001; do
  aws sqs send-message --queue-url "$fifo" --message-body $body --message-group-id order-1001 > /dev/null
done
aws sqs receive-message --queue-url "$fifo" --max-number-of-messages 10 --query "Messages[].Body" --output text

aws sqs delete-queue --queue-url "$queue"
aws sqs delete-queue --queue-url "$fifo"
