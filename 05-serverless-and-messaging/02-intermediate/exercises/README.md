# Exercises — 02 Intermediate

One exercise per lesson. Try each one before you open the solution. Run
[`setup-events-lab.sh`](../examples/setup-events-lab.sh) first, and the commands from the repository root.

The solutions use this shortcut:

```bash
lab=05-serverless-and-messaging/02-intermediate/examples
```

## Exercise 1 — Event sources

Lesson: [Event sources: S3 and SQS](../01-event-sources.md)

1. Three functions do not start. Who needs which permission?
   - a. S3 should call `resize`.
   - b. `emails` should read the queue `orders`.
   - c. A function should write its result to a second bucket.
2. A function has a timeout of 20 seconds. Which visibility timeout do you give its queue?
3. The function `resize` reads `uploads/a.png` and writes `uploads/a-small.png`. The bill for one night is 900 dollars.
   Explain it, and name two fixes.

<details>
<summary>Solution</summary>

- **1a.** The function needs a resource policy that allows `s3.amazonaws.com`, limited to the bucket and the account.
- **1b.** The execution role of `emails` needs `sqs:ReceiveMessage`, `sqs:DeleteMessage`, and `sqs:GetQueueAttributes`
  on `orders`.
- **1c.** The execution role needs `s3:PutObject` on the second bucket. The bucket needs nothing, in the same account.
- **2.** 120 seconds: six times the timeout.
- **3.** Each small image is a new object under the same prefix, so it triggers the function again, without an end.
  Write to another bucket, or to another prefix that the notification does not match. A budget alarm and a limit on the
  function's concurrency make the next accident cheaper.

</details>

## Exercise 2 — Fan-out

Lesson: [SNS topics and fan-out](../02-sns-fan-out.md)

1. Create the topic `lele-lab-reviews` and the queue `lele-lab-moderation`. Deliver only reviews with 1 or 2 stars to
   the queue.
2. Publish a review with 1 star and one with 5, and check the queue.

A numeric filter looks like this: `{"stars": [{"numeric": ["<=", 2]}]}`, and the attribute has the type `Number`.

<details>
<summary>Solution</summary>

```bash
topic=$(aws sns create-topic --name lele-lab-reviews --query TopicArn --output text)
queue=$(aws sqs create-queue --queue-name lele-lab-moderation --query QueueUrl --output text)
python3 $lab/tools/allow_sender.py lele-lab-moderation sns.amazonaws.com "$topic"
aws sns subscribe --topic-arn "$topic" --protocol sqs \
  --notification-endpoint arn:aws:sqs:us-east-1:000000000000:lele-lab-moderation \
  --attributes '{"RawMessageDelivery": "true", "FilterPolicy": "{\"stars\": [{\"numeric\": [\"<=\", 2]}]}"}' > /dev/null

for stars in 1 5; do
  aws sns publish --topic-arn "$topic" --message "a review with $stars stars" \
    --message-attributes "{\"stars\": {\"DataType\": \"Number\", \"StringValue\": \"$stars\"}}" > /dev/null
done
aws sqs receive-message --queue-url "$queue" --max-number-of-messages 10 --wait-time-seconds 3 \
  --query "Messages[].Body" --output text
aws sns delete-topic --topic-arn "$topic"
aws sqs delete-queue --queue-url "$queue"
```

```text
sns.amazonaws.com may send to lele-lab-moderation
a review with 1 stars
```

</details>

## Exercise 3 — Patterns

Lesson: [EventBridge rules](../03-eventbridge-rules.md)

1. Write a pattern for payments that failed in any country except Portugal. An event looks like this:
   `"source": "lele.shop.payments"`, `"detail-type": "PaymentFailed"`,
   `"detail": {"country": "ES", "amount_cents": 4000}`.
2. Test it with `ES` and `PT`.
3. SQS, SNS, or EventBridge?
   - a. Each uploaded invoice must be read by one of several workers.
   - b. Four teams want different events of the shop, and new teams arrive every quarter.
   - c. A price change must reach 12 systems, all of them, always the same message.

<details>
<summary>Solution</summary>

```bash
for country in ES PT; do
  aws events test-event-pattern --query Result --event-pattern '{
    "source": ["lele.shop.payments"], "detail-type": ["PaymentFailed"],
    "detail": {"country": [{"anything-but": ["PT"]}]}}' --event "{
    \"id\": \"1\", \"account\": \"000000000000\", \"region\": \"us-east-1\", \"time\": \"2026-12-22T10:00:00Z\",
    \"resources\": [], \"source\": \"lele.shop.payments\", \"detail-type\": \"PaymentFailed\",
    \"detail\": {\"country\": \"$country\", \"amount_cents\": 4000}}"
done
```

```text
true
false
```

- **3a.** SQS: work that one worker does.
- **3b.** EventBridge: each team writes its own rules, and the shop does not change.
- **3c.** SNS: simple fan-out, with one queue for each system.

</details>

## Exercise 4 — An API

Lesson: [API Gateway](../04-api-gateway.md)

1. A function behind a proxy integration returns `{"statusCode": 200, "body": {"ok": True}}`. What does the client see,
   and why?
2. A client gets a 403 with `Missing Authentication Token`, although the API has no authentication. Name two causes.
3. Test the function of the lesson without an API: build the smallest event that it needs, for product `p02`. Then send
   one for `p99`.

<details>
<summary>Solution</summary>

- **1.** A 502. `body` must be text: `json.dumps({"ok": True})`.
- **2.** The path or the method does not exist, or it exists and was not deployed to this stage.
- **3.** The function reads two fields of the event:

```bash
bash $lab/tools/deploy_function.sh lele-lab-products products
for id in p02 p99; do
  aws lambda invoke --function-name lele-lab-products --cli-binary-format raw-in-base64-out \
    --payload "{\"pathParameters\": {\"product_id\": \"$id\"}, \"queryStringParameters\": null}" /tmp/answer.json > /dev/null
  python3 -c "import json; answer = json.load(open('/tmp/answer.json')); print(answer['statusCode'], answer['body'])"
done
aws lambda delete-function --function-name lele-lab-products > /dev/null
```

```text
deployed lele-lab-products
200 {"product_id": "p02", "currency": "USD", "name": "Notebook", "price_cents": 850}
404 {"error": "no product p99"}
```

`queryStringParameters` is `null` when the URL has none, and not an empty object. The function handles that with `or {}`.

</details>

## Exercise 5 — Failures

Lesson: [When events fail](../05-when-events-fail.md)

1. For each error, is it temporary or permanent?
   - a. DynamoDB answers `ProvisionedThroughputExceededException`.
   - b. The event has no `order_id`.
   - c. The payment provider answers 503.
   - d. `AccessDenied` for the table.
2. A queue has a visibility timeout of 60 seconds and a `maxReceiveCount` of 5. How long does a poison message stay in
   the queue, about?
3. On Monday the team finds 4,000 messages in the DLQ, from a bug that was fixed on Sunday. What do you check before you
   move them back?

<details>
<summary>Solution</summary>

- **1a.** and **1c.** Temporary. **1b.** Permanent. **1d.** Permanent until a person changes the policy. Retries do not
  help, and a DLQ does: after the fix, the events come back.
- **2.** About 5 minutes: 5 receives, with 60 seconds after each one.
- **3.** That all of them have the **same** error, and not a second problem hidden behind the first. That the consumer
  is idempotent. That a message from Friday still makes sense: "reserve stock for the order" may not, if the customer
  cancelled on Saturday. Then move ten, look at the result, and move the rest slowly. `start-message-move-task` has
  `--max-number-of-messages-per-second` for that.

</details>
