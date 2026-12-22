# Exercises — 01 Beginner

One exercise per lesson. Try each one before you open the solution. Run the commands from the repository root, with AWS
Emulator running and the profile sourced. Exercises 2 and 3 need the role from
[`setup-function-lab.sh`](../examples/setup-function-lab.sh).

## Exercise 1 — Serverless

Lesson: [What serverless means](../01-what-serverless-means.md)

1. Lambda or a container that is always on? Give the reason that decides:
   - a. A report that runs every night for 8 minutes.
   - b. An API with 300 requests per second, day and night.
   - c. A function that resizes a photo when a seller uploads one.
   - d. A video conversion that takes two hours.
2. A function counts today's orders in a global variable. The number on the dashboard jumps between 12, 7, and 31. Why?
3. A function runs 5 million times a month, for 300 ms, with 512 MB. What does it cost, before the free tier?

<details>
<summary>Solution</summary>

- **1a.** Lambda. It works 8 minutes and costs nothing in the other 23 hours and 52 minutes.
- **1b.** A container. The load never stops, so there is no idle time to save.
- **1c.** Lambda. The event is there, and nobody knows when it comes.
- **1d.** A container. It is over the limit of 30 minutes, unless you can split the video into parts.
- **2.** Each execution environment has its own variable, and each request can reach a different environment. Count in
  DynamoDB with an atomic counter.
- **3.** Requests: 5 × 0.20 = 1.00. Compute: 5,000,000 × 0.3 × 0.5 × 0.0000166667 = 12.50. Together USD 13.50 a month.

</details>

## Exercise 2 — Your own function

Lesson: [Your first Lambda function](../02-your-first-function.md)

1. Write a function `lele-shipping` that receives `{"country": "PT", "total_cents": 3000}` and returns
   `{"shipping_cents": ...}`. Shipping is free from the amount in the environment variable `FREE_FROM_CENTS`, and
   otherwise costs 490 for `PT` and 990 for every other country.
2. Test it with 3000 and with 6000, for `FREE_FROM_CENTS=5000`.
3. Marketing makes shipping free from 25 euros this week. Change it without a new package.

<details>
<summary>Solution</summary>

```bash
mkdir -p /tmp/shipping
cat > /tmp/shipping/app.py <<'PY'
import os

FREE_FROM = int(os.environ["FREE_FROM_CENTS"])
PRICES = {"PT": 490}


def handler(event, context):
    if event["total_cents"] >= FREE_FROM:
        return {"shipping_cents": 0}
    return {"shipping_cents": PRICES.get(event["country"], 990)}
PY
python3 -m zipfile -c /tmp/shipping/function.zip /tmp/shipping/app.py
aws lambda create-function --function-name lele-shipping --runtime python3.13 --handler app.handler \
  --zip-file fileb:///tmp/shipping/function.zip --role arn:aws:iam::000000000000:role/lele-function \
  --environment "Variables={FREE_FROM_CENTS=5000}" --query State --output text
aws lambda wait function-active-v2 --function-name lele-shipping

ship() {
  aws lambda invoke --function-name lele-shipping --cli-binary-format raw-in-base64-out \
    --payload "{\"country\": \"PT\", \"total_cents\": $1}" /tmp/shipping/answer.json > /dev/null
  cat /tmp/shipping/answer.json; echo
}
ship 3000
ship 6000
```

```text
Pending
{"shipping_cents": 490}
{"shipping_cents": 0}
```

The option `--cli-binary-format raw-in-base64-out` lets you write JSON in the command. Without it, the CLI expects
Base64 there.

**3.** Change the variable, wait, and test:

```bash
aws lambda update-function-configuration --function-name lele-shipping \
  --environment "Variables={FREE_FROM_CENTS=2500}" --query LastUpdateStatus --output text
aws lambda wait function-updated-v2 --function-name lele-shipping
ship 3000
```

```text
InProgress
{"shipping_cents": 0}
```

`FREE_FROM` is read outside the handler. That works, because a new configuration always starts new environments.

</details>

## Exercise 3 — Logs and errors

Lesson: [Logs and errors](../03-logs-and-errors.md)

Use the function of exercise 2.

1. Send it `{"country": "PT"}`. What do the exit code, the status code, and the answer say?
2. Find the error in the logs, without reading the other lines.
3. A teammate writes a deployment test: `aws lambda invoke ... && echo "it works"`. Fix it.

<details>
<summary>Solution</summary>

**1.** and **2.**

```bash
aws lambda invoke --function-name lele-shipping --cli-binary-format raw-in-base64-out \
  --payload '{"country": "PT"}' /tmp/shipping/answer.json
echo "exit code: $?"
python3 -c "import json; print(json.load(open('/tmp/shipping/answer.json'))['errorType'])"
sleep 2
aws logs filter-log-events --log-group-name /aws/lambda/lele-shipping --filter-pattern '"[ERROR]"' \
  --query "events[].message" --output text | head -n 1
```

```text
{
    "StatusCode": 200,
    "FunctionError": "Unhandled",
    "ExecutedVersion": "$LATEST"
}
exit code: 0
KeyError
[ERROR] KeyError: 'total_cents'
```

**3.** Ask for `FunctionError`. It is `None` only when the function succeeded:

```bash
result=$(aws lambda invoke --function-name lele-shipping --cli-binary-format raw-in-base64-out \
  --payload '{"country": "PT", "total_cents": 100}' --query FunctionError --output text /tmp/shipping/answer.json)
[ "$result" = None ] && echo "it works"
aws lambda delete-function --function-name lele-shipping > /dev/null
```

```text
it works
```

</details>

## Exercise 4 — Queues

Lesson: [SQS queues](../04-sqs-queues.md)

1. A worker needs 40 seconds for each message, and the queue has the default visibility timeout of 30 seconds. What
   happens? What is the fix?
2. Send three messages with one command, and receive them with one command.
3. Which of these jobs is idempotent, and how do you repair the others?
   - a. Set the status of order 1001 to `SHIPPED`.
   - b. Add 10 points to the account of customer c08.
   - c. Send a receipt by email.

<details>
<summary>Solution</summary>

**1.** After 30 seconds the message is visible again, and a second worker starts the same job. When the first one
deletes the message, its receipt handle can already be old. Set the visibility timeout well above the longest normal
run, for example 120 seconds.

**2.**

```bash
queue=$(aws sqs create-queue --queue-name lele-exercise --query QueueUrl --output text)
aws sqs send-message-batch --queue-url "$queue" --query "length(Successful)" \
  --entries Id=a,MessageBody=one Id=b,MessageBody=two Id=c,MessageBody=three
aws sqs receive-message --queue-url "$queue" --max-number-of-messages 10 --wait-time-seconds 5 \
  --query "sort(Messages[].Body)" --output text
aws sqs delete-queue --queue-url "$queue"
```

```text
3
one     three   two
```

On real AWS, one receive can return fewer messages than the queue has, even with `--max-number-of-messages 10`. Loop
until you get none.

**3.**

- **a.** Idempotent. Twice `SHIPPED` is still `SHIPPED`.
- **b.** Not idempotent. Record the ID of the event together with the points in one DynamoDB transaction, with
  `attribute_not_exists` on the event ID.
- **c.** Not idempotent, and an email cannot be taken back. Write "receipt 1001 sent" with a conditional write before
  sending. If the worker crashes in between, a customer gets no receipt instead of two. Choose which error is less bad,
  and write the choice down.

</details>
