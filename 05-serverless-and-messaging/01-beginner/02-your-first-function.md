# Your first Lambda function

A Lambda function is a ZIP file, a handler, and a role. This lesson creates all three with the AWS CLI, so that nothing
is hidden behind a tool.

## Learning objectives

- Write a handler, and say what `event` and `context` contain.
- Create an execution role, package the code, and create the function.
- Invoke it twice, and see the execution environment being reused.
- Change configuration and code, and wait for each change.

## Explanation

The setting `--handler app.handler` means: in the file `app.py`, call the function `handler`. Lambda calls it with two
arguments.

| Argument | What it is |
| --- | --- |
| `event` | The input, already converted from JSON to a dictionary. Its shape depends on **who** calls: S3, SQS, and API Gateway each send their own |
| `context` | Facts about this invocation: the request ID, and `get_remaining_time_in_millis()` |

The return value goes back to the caller as JSON.

A function has two kinds of permissions, and beginners mix them up:

| Question | Answered by |
| --- | --- |
| What may the **function do**? | Its **execution role**, an IAM role that trusts `lambda.amazonaws.com` |
| Who may **call the function**? | The caller's own policy, or a **resource policy** on the function. You need the second one in level 02 |

The settings that matter from the first day:

| Setting | Default | Advice |
| --- | --- | --- |
| Runtime | None | `python3.13` here. AWS retires old runtimes, so plan an update every year or two |
| Timeout | 3 seconds | A little more than your slowest normal case. The maximum is 30 minutes |
| Memory | 128 MB | It also decides the CPU. Measure with 256 and 512 |
| Environment variables | None | Names of tables and buckets. Not passwords: those belong in Secrets Manager |

## Example

The function is in [`examples/functions/order_total/app.py`](examples/functions/order_total/app.py). It adds up an order:

```python
# Code outside the handler runs once for each execution environment: the cold start.
print("cold start: loading the module")
CURRENCY = os.environ.get("CURRENCY", "USD")
calls = 0

def handler(event: dict, context) -> dict:
    global calls
    calls += 1
    print(json.dumps({"message": "order received", "items": len(event["items"])}))
    return {"total_cents": order_total(event["items"]), "currency": CURRENCY, "calls": calls}
```

The counter is there for one reason: to show when an environment is reused.

**The role.** The setup script created `lele-function`. Its [trust policy](examples/policies/trust-lambda.json) names
the Lambda service, and its only [permission](examples/policies/write-logs.json) is to write logs. A function that only
calculates needs nothing else.

**The package.** `app.py` must be at the root of the ZIP file, not in a folder. The commands are in
[`examples/first-function.sh`](examples/first-function.sh):

```bash
python3 -m zipfile -c function.zip 05-serverless-and-messaging/01-beginner/examples/functions/order_total/app.py
aws lambda create-function --function-name lele-order-total --runtime python3.13 --handler app.handler \
  --zip-file fileb://function.zip --role arn:aws:iam::000000000000:role/lele-function \
  --query "[State, MemorySize, Timeout]" --output text
aws lambda wait function-active-v2 --function-name lele-order-total
```

```text
Pending 128     3
```

`Pending` means that AWS is still preparing it. The `wait` command returns when it is `Active`.

**Invoke it, twice:**

```bash
echo '{"items": [{"price_cents": 1999, "quantity": 2}, {"price_cents": 500, "quantity": 1}]}' > order.json
aws lambda invoke --function-name lele-order-total --payload fileb://order.json answer.json
cat answer.json
aws lambda invoke --function-name lele-order-total --payload fileb://order.json answer.json
cat answer.json
```

```text
{
    "StatusCode": 200,
    "ExecutedVersion": "$LATEST"
}
{"total_cents": 4498, "currency": "USD", "calls": 1}
{
    "StatusCode": 200,
    "ExecutedVersion": "$LATEST"
}
{"total_cents": 4498, "currency": "USD", "calls": 2}
```

The second call found the variable `calls` as the first one left it: same environment. That is good for a database
client, and dangerous for the data of a customer.

**Change the configuration.** The code stays the same:

```bash
aws lambda update-function-configuration --function-name lele-order-total --environment "Variables={CURRENCY=EUR}" \
  --memory-size 256 --query "[MemorySize, LastUpdateStatus]" --output text
aws lambda wait function-updated-v2 --function-name lele-order-total
aws lambda invoke --function-name lele-order-total --payload fileb://order.json answer.json
cat answer.json
```

```text
256     InProgress
{
    "StatusCode": 200,
    "ExecutedVersion": "$LATEST"
}
{"total_cents": 4498, "currency": "EUR", "calls": 1}
```

`calls` is 1 again. A change needs new environments, and the old ones disappear with everything in their memory. New
**code** works the same way, with `update-function-code --zip-file`.

> **On real AWS**, a new role takes some seconds to be known everywhere. `create-function` can fail with "The role defined for the function cannot be assumed by Lambda". Wait
> and try again. AWS Emulator 1.0.1358 accepts even a role that does not exist, and the function then fails later.

## Common mistakes

- **`Unable to import module 'app'`.** The file is in a folder inside the ZIP file, or a library is missing. Check with
  `python3 -m zipfile -l function.zip`.
- **One role for all functions.** Every function then has the permissions of all the others. Create one per function;
  the guided project does.
- **Updating twice in a row without `wait`.** The second call fails with `ResourceConflictException` while the first is
  in progress.
- **Raising the timeout to the maximum "to be safe".** A function that hangs then costs 30 minutes each time, instead of
  10 seconds.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--your-own-function).

## Further reading

- [Building Lambda functions with Python](https://docs.aws.amazon.com/lambda/latest/dg/lambda-python.html)
- [Lambda runtimes](https://docs.aws.amazon.com/lambda/latest/dg/lambda-runtimes.html)
- [Defining permissions with an execution role](https://docs.aws.amazon.com/lambda/latest/dg/lambda-intro-execution-role.html)
