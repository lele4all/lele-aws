#!/usr/bin/env bash
# Publish one order event to an SNS topic and deliver it to several queues, with a filter for one of them.
set -euo pipefail
cd "$(dirname "$0")"

topic=$(aws sns create-topic --name lele-lab-orders --query TopicArn --output text)
for name in invoices shipping; do
  aws sqs create-queue --queue-name lele-lab-$name > /dev/null
  aws sns subscribe --topic-arn "$topic" --protocol sqs --attributes RawMessageDelivery=true \
    --notification-endpoint arn:aws:sqs:us-east-1:000000000000:lele-lab-$name > /dev/null
done
receive() {
  local url
  url=$(aws sqs get-queue-url --queue-name "lele-lab-$1" --query QueueUrl --output text)
  echo "$1: $(aws sqs receive-message --queue-url "$url" --max-number-of-messages 10 --wait-time-seconds 2 \
    --query "Messages[].Body" --output text)"
}
publish() {
  aws sns publish --topic-arn "$topic" --message "$1" \
    --message-attributes "{\"delivery\": {\"DataType\": \"String\", \"StringValue\": \"$2\"}}" > /dev/null
}

# Only one queue has a policy that lets the topic send to it. The other message is lost without an error.
python3 tools/allow_sender.py lele-lab-invoices sns.amazonaws.com "$topic"
publish '{"order_id": "1001"}' parcel
receive invoices
receive shipping

python3 tools/allow_sender.py lele-lab-shipping sns.amazonaws.com "$topic"

# Digital orders are not shipped, so the shipping subscription filters by a message attribute.
shipping=$(aws sns list-subscriptions-by-topic --topic-arn "$topic" --output text \
  --query "Subscriptions[?ends_with(Endpoint, 'lele-lab-shipping')].SubscriptionArn")
aws sns set-subscription-attributes --subscription-arn "$shipping" --attribute-name FilterPolicy \
  --attribute-value '{"delivery": ["parcel"]}'
# On AWS, a new filter policy can take up to 15 minutes to work everywhere.
publish '{"order_id": "1002"}' parcel
publish '{"order_id": "1003"}' download
receive invoices
receive shipping

aws sns delete-topic --topic-arn "$topic"
for name in invoices shipping; do
  aws sqs delete-queue --queue-url "$(aws sqs get-queue-url --queue-name lele-lab-$name --query QueueUrl --output text)"
done
