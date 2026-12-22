# When events fail

With a request, the user sees the error and tries again. With an event, nobody is watching. If you do not decide where
failed events go, the answer is: nowhere.

## Learning objectives

- Say how often each service tries again, and what happens after that.
- Keep failed events with a dead-letter queue or an on-failure destination.
- Bring events back after the fix.

## Explanation

| Path | Tries again | Then, without a plan | The plan |
| --- | --- | --- | --- |
| Asynchronous call of a function (S3, SNS, EventBridge) | 2 times, after 1 and 2 minutes | **Lost** | On-failure destination of the function |
| SQS → Lambda | Each time the visibility timeout passes, until the message is too old | Lost after 4 to 14 days, and it costs money until then | Dead-letter queue of the **queue** |
| SNS → SQS, EventBridge → target | For hours. Not when permission is missing | Lost | Dead-letter queue of the subscription or the target |
| API Gateway → Lambda | Never | The client gets a 502 | The client decides |

A **dead-letter queue** (DLQ) is a normal SQS queue with a special job: it holds what could not be processed. For
asynchronous functions, Lambda offers two mechanisms:

| | Dead-letter queue of the function | On-failure destination |
| --- | --- | --- |
| The message contains | The event, and a short error in the attributes | The event, the error, the stack trace, and the number of attempts |
| Can go to | SQS or SNS | SQS, SNS, S3, EventBridge, or another function |

Prefer the destination. The **execution role** needs permission to send to it, because Lambda does so with that role.

Not every error deserves a retry:

| Temporary: try again | Permanent: do not |
| --- | --- |
| A timeout, throttling, a service that is down | A file that is not an image, a missing field |

Lambda does not know the difference. It repeats everything. That wastes a little money on permanent errors, and it saves
you on temporary ones.

## Example 1 — An asynchronous function

The script is [`examples/failed-events.sh`](examples/failed-events.sh). The function reserves stock, and its warehouse
is "down". The script turns the retries off, so that you do not wait 3 minutes:

```bash
aws lambda put-function-event-invoke-config --function-name lele-lab-stock --maximum-retry-attempts 0 \
  --destination-config '{"OnFailure": {"Destination": "arn:aws:sqs:us-east-1:000000000000:lele-lab-failures"}}'
aws lambda invoke --function-name lele-lab-stock --invocation-type Event --cli-binary-format raw-in-base64-out \
  --payload '{"order_id": "1001"}' /dev/null
```

```text
{
    "StatusCode": 202
}
```

202 means "accepted": Lambda has the event, and you will never hear about the result here. It arrives in the queue:

```text
{
    "version": "1.0",
    "timestamp": "2026-12-22T20:36:35.784+0000",
    "requestContext": {
        "requestId": "eadc7ae9-f539-4daf-b490-85cdba9d214f",
        "functionArn": "arn:aws:lambda:us-east-1:000000000000:function:lele-lab-stock:$LATEST",
        "condition": "RetriesExhausted",
        "approximateInvokeCount": 1
    },
    "requestPayload": {
        "order_id": "1001"
    },
    "responseContext": {
        "statusCode": 200,
        "executedVersion": "$LATEST",
        "functionError": "Unhandled"
    },
    "responsePayload": {
        "errorMessage": "the warehouse does not answer",
        "errorType": "ConnectionError",
        "requestId": "eadc7ae9-f539-4daf-b490-85cdba9d214f",
        "stackTrace": [
            "  File \"/var/task/app.py\", line 8, in handler\n    raise ConnectionError(\"the warehouse does not answer\")\n"
        ]
    }
}
```

`requestPayload` is the original event, complete. After the fix, you can send it to the function again. The guided
project has a script for that.

## Example 2 — A queue

Here the DLQ belongs to the queue. `maxReceiveCount` says how many times a message may be received before it is moved:

```bash
aws sqs create-queue --queue-name lele-lab-stock --attributes '{
  "VisibilityTimeout": "1",
  "RedrivePolicy": "{\"deadLetterTargetArn\": \"arn:aws:sqs:us-east-1:000000000000:lele-lab-stock-dlq\", \"maxReceiveCount\": \"2\"}"}'
```

The script receives order 1002 again and again and never deletes it, like a worker that crashes:

```text
received: {"order_id": "1002"}
received: {"order_id": "1002"}
received: None
in the dead-letter queue: 1
```

After the fix, one command moves everything back to where it came from:

```bash
aws sqs start-message-move-task --source-arn arn:aws:sqs:us-east-1:000000000000:lele-lab-stock-dlq
```

```text
received again: {"order_id": "1002"}
```

For a queue that triggers Lambda, AWS recommends a `maxReceiveCount` of at least 5. Give the DLQ the longest retention,
14 days: for standard queues, the age of a message counts from the day it was first sent.

### A dead-letter queue is only half of the plan

1. **An alarm** when it is not empty. A DLQ that nobody watches is a slower way to lose data.
2. **A person** who knows what to do, and a short description of how to look at the messages and bring them back.
3. **An idempotent consumer**, because bringing messages back is one more way to get duplicates.

## Common mistakes

- **Configuring the DLQ of the function for an SQS trigger.** That path is not asynchronous. The redrive policy belongs
  to the queue.
- **`maxReceiveCount` of 1.** One short network problem, and a good message is in the DLQ.
- **Bringing messages back before the fix.** They fail again, and the team has lost an hour.

## Exercise

Do [exercise 5](exercises/README.md#exercise-5--failures).

## Further reading

- [Capturing records of asynchronous invocations](https://docs.aws.amazon.com/lambda/latest/dg/invocation-async-retain-records.html)
- [Amazon SQS dead-letter queues](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/sqs-dead-letter-queues.html)
- [Timeouts, retries, and backoff with jitter](https://aws.amazon.com/builders-library/timeouts-retries-and-backoff-with-jitter/)
