# Step 4 — Failures

Everything works. So break it, before somebody else does.

## A file that is not an image

```bash
echo "this is text" > /tmp/fake.png
aws s3 cp /tmp/fake.png s3://lele-shop-media/products/p02/fake.png --only-show-errors
sleep 3
python3 replay_failures.py --list
```

```text
products/p02/fake.png: InvalidUpload: the content is not a PNG, JPEG, or WebP image
1 failed events found
```

The upload succeeded: S3 stores what it gets. The function refused the event, and Lambda put a record with the error
into the queue `lele-shop-media-failures`. The seller sees nothing. In a real shop, somebody must tell them, and that is
a product decision, not a technical one.

## A mistake of ours

Now a failure that is not the seller's fault. Take away the permission to write to the table, as a careless change would:

```bash
aws sqs purge-queue --queue-url "$(aws sqs get-queue-url --queue-name lele-shop-media-failures --query QueueUrl --output text)"
python3 -c "
import json
policy = json.load(open('policies/record-media.json'))
policy['Statement'] = [s for s in policy['Statement'] if s['Sid'] != 'WriteMetadata']
json.dump(policy, open('/tmp/broken.json', 'w'))"
aws iam put-role-policy --role-name lele-shop-record-media --policy-name record-media --policy-document file:///tmp/broken.json
aws s3 cp /tmp/pixel.png s3://lele-shop-media/products/p03/front.png --only-show-errors
sleep 3
python3 replay_failures.py --list | cut -c 1-150
```

```text
products/p03/front.png: ClientError: An error occurred (AccessDeniedException) when calling the PutItem operation: User: arn:aws:sts::000000000000:ass
1 failed events found
```

The photo is in the bucket, and the API does not show it. Without the queue, you would hear about it from a seller,
weeks later.

**Fix the cause, then replay:**

```bash
aws iam put-role-policy --role-name lele-shop-record-media --policy-name record-media \
  --policy-document file://policies/record-media.json
python3 replay_failures.py | tail -n 1
sleep 3
curl --silent --cacert "$AWS_CA_BUNDLE" "$(bash api_url.sh)/products/p03/media" | grep -o '"size_bytes": [0-9]*'
```

```text
1 failed events sent again
"size_bytes": 68
```

On real AWS, wait some seconds after a change to a policy before you replay.

Read [`replay_failures.py`](../replay_failures.py). It deletes a message only **after** Lambda accepted the event. If
the script dies in between, the event is sent twice, and step 2 made sure that this is harmless. Each part can be simple
because the function is idempotent.

> **Question.** What happens if you replay before the fix?
>
> <details>
> <summary>Answer</summary>
>
> The event fails again, and a new record arrives in the queue. Nothing is lost, and nothing is gained.
>
> </details>

## What still gets lost?

Look for the holes that remain. There is always one:

- If the function may not send to the queue, the failure itself is lost. The policy statement `KeepFailedEvents` is as
  important as the code.
- The queue keeps messages for 14 days. After that, they are gone.
- **Nobody is told.** On real AWS, this project would need an alarm on the number of messages in the failures queue.

Next: [Step 5 — Test and review](5-test-and-review.md)
