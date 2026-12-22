# Event sources: S3 and SQS

So far you called your function yourself. In a real system something else does: a file arrives, or a message waits in a
queue. Who calls, and who needs the permission, is different for the two.

## Learning objectives

- Tell the push model (S3) from the poll model (SQS), and place the permission on the right side.
- Read an S3 event safely.
- Process a batch in which one message is bad, without repeating the good ones.

## Explanation

```mermaid
flowchart LR
  subgraph push["Push: S3 calls the function"]
    s3[("Bucket")] -->|"needs permission<br/>on the function"| f1["Function"]
  end
  subgraph poll["Poll: Lambda reads the queue"]
    f2["Lambda service, with the<br/>function's execution role"] -->|"needs permission<br/>on the queue"| q[("Queue")]
    f2 --> f3["Function"]
  end
```

| | S3 notification | SQS trigger |
| --- | --- | --- |
| Who starts it | S3 calls your function | The Lambda service polls the queue and calls your function |
| Permission | A **resource policy on the function**: `lambda add-permission` | The function's **execution role**: receive, delete, and read attributes of the queue |
| Set up with | `s3api put-bucket-notification-configuration` | `lambda create-event-source-mapping` |
| The caller waits for the result | No: it is **asynchronous** | Yes, to know whether to delete the messages |
| After a failure | Lambda tries twice more, after 1 and 2 minutes | The messages become visible again |

Both deliver **at least once**. S3 events can also arrive in a different order than the uploads. Your function must cope
with both.

## Example 1 — S3

The script is [`examples/s3-trigger.sh`](examples/s3-trigger.sh). The configuration in
[`photo-notification.json`](examples/policies/photo-notification.json) asks for new objects under `products/` that end
in `.png`. Save it before S3 may call the function:

```bash
aws s3api put-bucket-notification-configuration --bucket lele-lab-uploads \
  --notification-configuration file://policies/photo-notification.json
```

```text
aws: [ERROR]: An error occurred (InvalidArgument) when calling the PutBucketNotificationConfiguration operation: Unable to validate the following destination configurations
```

The message does not say "permission", and it nearly always means permission. S3 tests the destination when you save.
Give the permission first:

```bash
aws lambda add-permission --function-name lele-lab-photo --statement-id uploads-bucket --action lambda:InvokeFunction \
  --principal s3.amazonaws.com --source-arn arn:aws:s3:::lele-lab-uploads --source-account 000000000000
```

`--source-arn` limits it to this bucket. `--source-account` matters too: bucket names are global, and if you delete the
bucket, somebody else can create one with the same name.

Now the same `put-bucket-notification-configuration` works. Upload two files. The function prints what it receives:

```bash
echo "photo" | aws s3 cp - "s3://lele-lab-uploads/products/p01/front view.png"
echo "notes" | aws s3 cp - s3://lele-lab-uploads/products/p01/notes.txt
```

```text
ObjectCreated:Put raw=products/p01/front+view.png key='products/p01/front view.png' bytes=6
```

One line, because the filter ignored `notes.txt`. And the key arrives **URL-encoded**: the space became a plus sign.
Decode it with `unquote_plus` before you use it, or you get "not found" for every name with a space.

> **The expensive loop.** A function that writes into the same bucket and prefix that triggers it calls itself, without an end. Write to another bucket or another prefix.

## Example 2 — SQS

The script is [`examples/queue-trigger.sh`](examples/queue-trigger.sh). The queue has a visibility timeout of 2 seconds,
the function a timeout of 5. Lambda refuses the connection:

```text
aws: [ERROR]: An error occurred (InvalidParameterValueException) when calling the CreateEventSourceMapping operation: Queue visibility timeout: 2 seconds is less than Function timeout: 5 seconds
```

Otherwise a message would come back while the function still works on it. AWS recommends **six times** the function's
timeout. The lab uses 10 seconds, so that you do not wait long:

```bash
aws lambda create-event-source-mapping --function-name lele-lab-emails --batch-size 10 \
  --event-source-arn arn:aws:sqs:us-east-1:000000000000:lele-lab-emails \
  --function-response-types ReportBatchItemFailures --query UUID --output text
```

The function gets up to 10 messages at once. What if one of them is bad? By default the whole batch fails, and the nine
good ones are processed again. With `ReportBatchItemFailures`, the function returns the IDs of the messages that failed,
and Lambda deletes the others:

```python
for record in event["Records"]:
    try:
        send_email(json.loads(record["body"]))
    except Exception as error:  # one bad message must not stop the others
        failed.append({"itemIdentifier": record["messageId"]})
return {"batchItemFailures": failed}
```

The script sends three orders, and the second has no email address:

```text
batch of 3
sent the receipt of order 1001
failed on receive 1: order 1002 has no email address
sent the receipt of order 1003
batch of 1
failed on receive 2: order 1002 has no email address
```

The second batch has only the bad message. Orders 1001 and 1003 got one email each.

### S3 directly to Lambda, or with a queue between them?

| | S3 → Lambda | S3 → SQS → Lambda |
| --- | --- | --- |
| Parts to operate | Fewer | One more, with its policy |
| A thousand uploads at once | Up to a thousand functions at once | You choose how many run at once, with `MaximumConcurrency` |
| Failures | A few retries, then a failure destination | Retries as you configure them, then a dead-letter queue |

Start with the first. Take the second when something behind the function, such as a database, needs protection.

## Common mistakes

- **Returning normally after an error in a batch.** Lambda deletes all messages, and the failed one is lost.
- **`ReportBatchItemFailures` in the code but not in the mapping.** Lambda then ignores your list, and treats the batch
  as a success.
- **Replacing a notification by accident.** `put-bucket-notification-configuration` writes the **whole** configuration.
  Read the existing one first.
- **Two functions on the same prefix and event.** S3 refuses overlapping rules. Use SNS or EventBridge to reach both.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--event-sources).

## Further reading

- [Processing Amazon S3 event notifications with Lambda](https://docs.aws.amazon.com/lambda/latest/dg/with-s3.html)
- [Using Lambda with Amazon SQS](https://docs.aws.amazon.com/lambda/latest/dg/with-sqs.html)
- [Handling errors for an SQS event source](https://docs.aws.amazon.com/lambda/latest/dg/services-sqs-errorhandling.html)
