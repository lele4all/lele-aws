# SNS topics and fan-out

An order is placed. Billing needs to know, shipping needs to know, and next month the loyalty program does too. The shop
should not call all three, and it should not change when the third one arrives.

## Learning objectives

- Say when a topic fits better than a queue.
- Deliver one message to several queues, with a policy on each queue.
- Send a subscriber only the messages that it needs.

## Explanation

| | SQS queue | SNS topic |
| --- | --- | --- |
| Idea | A to-do list | An announcement |
| Each message goes to | **One** worker | **Every** subscriber |
| Stores messages | Up to 14 days | No. It delivers, retries, and forgets |
| Who starts the delivery | The consumer asks | SNS pushes |

They work best together. The pattern is called **fan-out**: one topic, and one queue for each consumer.

```mermaid
flowchart LR
  shop["Shop"] -->|publish| topic(["Topic: orders"])
  topic --> q1[("Queue: invoices")] --> w1["Billing"]
  topic -->|"only delivery = parcel"| q2[("Queue: shipping")] --> w2["Shipping"]
```

Each consumer has its own copy, its own speed, and its own failures. If shipping is down for an hour, its queue grows,
and billing does not notice.

## Example

The script is [`examples/fan-out.sh`](examples/fan-out.sh). It creates a topic and two queues, and subscribes each queue:

```bash
topic=$(aws sns create-topic --name lele-lab-orders --query TopicArn --output text)
aws sns subscribe --topic-arn "$topic" --protocol sqs --attributes RawMessageDelivery=true \
  --notification-endpoint arn:aws:sqs:us-east-1:000000000000:lele-lab-invoices
```

`RawMessageDelivery=true` puts your message into the queue as it is. Without it, the message is wrapped in a JSON
document with the topic, a signature, and other data.

A subscription says where to deliver. The queue must also **allow** it, with a queue policy. The helper
[`tools/allow_sender.py`](examples/tools/allow_sender.py) writes this one:

```json
{
  "Effect": "Allow",
  "Principal": { "Service": "sns.amazonaws.com" },
  "Action": "sqs:SendMessage",
  "Resource": "arn:aws:sqs:us-east-1:000000000000:lele-lab-invoices",
  "Condition": { "ArnEquals": { "aws:SourceArn": "arn:aws:sns:us-east-1:000000000000:lele-lab-orders" } }
}
```

The script does this for `invoices`, "forgets" `shipping`, and publishes order 1001:

```text
invoices: {"order_id": "1001"}
shipping: None
```

`publish` succeeded, the subscription exists, and the message is gone. **Nobody gets an error.** On real AWS, the metric
`NumberOfNotificationsFailed` of the topic shows it, and a dead-letter queue on the subscription would have kept the
message.

**Filter.** Shipping does not care about downloads. A filter policy on its subscription compares **message attributes**,
which travel next to the message:

```bash
aws sns set-subscription-attributes --subscription-arn "$shipping" --attribute-name FilterPolicy \
  --attribute-value '{"delivery": ["parcel"]}'
aws sns publish --topic-arn "$topic" --message '{"order_id": "1003"}' \
  --message-attributes '{"delivery": {"DataType": "String", "StringValue": "download"}}'
```

After the policy for the queue is repaired, the script publishes order 1002 as a parcel and 1003 as a download:

```text
invoices: {"order_id": "1002"} {"order_id": "1003"}
shipping: {"order_id": "1002"}
```

On AWS, a new filter policy can take up to 15 minutes to work everywhere. Do not conclude too early that it is wrong.

**Price.** USD 0.50 per million messages published, after the first million of each month. Deliveries to SQS and Lambda
cost nothing on the SNS side.

## Common mistakes

- **Subscribing a function directly and calling it reliable.** It works, with retries. A queue between them lets you
  stop the function for an hour and lose nothing.
- **One queue for two consumers.** They steal messages from each other: each message goes to only one of them.
- **Publishing commands instead of facts.** `OrderPlaced` lets each consumer decide what to do. `SendInvoice` means that
  the shop knows its consumers again.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--fan-out).

## Further reading

- [Fanout to Amazon SQS queues](https://docs.aws.amazon.com/sns/latest/dg/sns-sqs-as-subscriber.html)
- [Amazon SNS message filtering](https://docs.aws.amazon.com/sns/latest/dg/sns-message-filtering.html)
