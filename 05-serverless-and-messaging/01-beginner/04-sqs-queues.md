# SQS queues

The customer clicks "Buy". Should they wait until the email server answers? Put the work into a queue, answer at once,
and let a worker send the email when it can.

## Learning objectives

- Explain what a queue decouples, and what it costs you in return.
- Send, receive, and delete messages, and predict what the visibility timeout does.
- Write a worker that survives failures and duplicates.
- Choose between a standard and a FIFO queue.

## Explanation

Amazon SQS keeps messages until somebody processes them, up to 14 days (4 by default). The sender does not know the
worker, and the worker can be slow, busy, or switched off without the sender noticing.

A message is **not** removed when it is received. This is the most important sentence of the lesson:

```mermaid
sequenceDiagram
  participant S as Shop
  participant Q as Queue
  participant W as Worker
  S->>Q: send
  W->>Q: receive
  Note over Q: hidden for the<br/>visibility timeout
  alt the worker finishes
    W->>Q: delete
  else the worker crashes
    Note over Q: timeout passes,<br/>visible again
    W->>Q: receive again
  end
```

If a worker crashes, its message comes back, and no work is lost. The price is that a message can be processed **more
than once**: the worker may crash after sending the email and before deleting the message. This is called
**at-least-once delivery**, and it means that processing twice must do no harm. The word for that is **idempotent**.

| | Standard queue | FIFO queue (the name ends in `.fifo`) |
| --- | --- | --- |
| Order | Usually kept, not guaranteed | Guaranteed inside a **message group** |
| Duplicates | Possible | Removed when they are sent within 5 minutes |
| Price per million requests | USD 0.40 | USD 0.50 |
| Use it for | Emails, thumbnails, most work | Changes to one account, where order matters |

The first million requests of each month are free. A message costs at least three requests: send, receive, delete. A
message can have up to 1 MiB; put larger data into S3 and send the key.

## Example

The commands are in [`examples/queues.sh`](examples/queues.sh). Create a queue that hides a received message for 5
seconds, and send one:

```bash
queue=$(aws sqs create-queue --queue-name lele-emails --attributes VisibilityTimeout=5 --query QueueUrl --output text)
aws sqs send-message --queue-url "$queue" --message-body '{"order_id": "1001", "template": "receipt"}'
```

Receive twice in a row:

```bash
aws sqs receive-message --queue-url "$queue" --query "Messages[].Body" --output text
aws sqs receive-message --queue-url "$queue" --query "Messages[].Body" --output text
```

```text
{"order_id": "1001", "template": "receipt"}
None
```

The queue is not empty. The message is only hidden:

```bash
aws sqs get-queue-attributes --queue-url "$queue" --query Attributes \
  --attribute-names ApproximateNumberOfMessages ApproximateNumberOfMessagesNotVisible
```

```text
{
    "ApproximateNumberOfMessages": "0",
    "ApproximateNumberOfMessagesNotVisible": "1"
}
```

Six seconds later it is back, and it knows that it was received before:

```bash
aws sqs receive-message --queue-url "$queue" --message-system-attribute-names ApproximateReceiveCount \
  --query "Messages[0].{body: Body, receives: Attributes.ApproximateReceiveCount}"
```

```text
{
    "body": "{\"order_id\": \"1001\", \"template\": \"receipt\"}",
    "receives": "2"
}
```

Only a delete ends its life. It takes the **receipt handle** of the latest receive, not the message ID:

```bash
handle=$(aws sqs receive-message --queue-url "$queue" --query "Messages[0].ReceiptHandle" --output text)
aws sqs delete-message --queue-url "$queue" --receipt-handle "$handle"
```

**Long polling.** Asking an empty queue in a loop costs a request each time. With `--wait-time-seconds 20`, one request
waits up to 20 seconds for a message. Always use it.

**FIFO.** The script sends `charge-1001`, `charge-1001` again, and `refund-1001` to the group `order-1001`, and receives:

```text
charge-1001     refund-1001
```

### A worker

[`examples/queue_worker.py`](examples/queue_worker.py) has the three habits of a good worker: it waits with long
polling, it deletes only **after** the work succeeded, and it recognises an order that it already handled:

```python
for message in answer.get("Messages", []):
    try:
        send_receipt(json.loads(message["Body"]))
    except ValueError as error:
        # Do not delete it. The queue delivers it again after the visibility timeout.
        print(f"failed on receive {message['Attributes']['ApproximateReceiveCount']}: {error}")
        continue
    sqs.delete_message(QueueUrl=queue, ReceiptHandle=message["ReceiptHandle"])
```

It gets order 1001 twice, and order 1002 without an email address:

```text
1001: receipt sent to ana@example.com
failed on receive 1: no email address
1001: already sent, nothing to do
failed on receive 2: no email address
failed on receive 3: no email address
```

Order 1002 will fail forever. It is a **poison message**, and it needs a dead-letter queue. That is the last lesson of
level 02.

## Common mistakes

- **A visibility timeout shorter than the work.** The message appears again while the first worker is still busy, and
  two workers do the same job.
- **Deleting before the work.** If the worker crashes then, the message is lost.
- **Counting on order in a standard queue.** It looks ordered in every small test.
- **One message group for the whole FIFO queue.** Groups are processed one message after another, so a single group
  means a single worker. Use the order or customer ID.

## Exercise

Do [exercise 4](exercises/README.md#exercise-4--queues).

## Further reading

- [Amazon SQS visibility timeout](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/sqs-visibility-timeout.html)
- [Amazon SQS message quotas](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/quotas-messages.html)
