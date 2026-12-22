# Logs and errors

You cannot open a terminal inside a Lambda function. What it printed is all you have, so it is worth knowing where that
goes and how to find one line in a million.

## Learning objectives

- Tell a failed **call** from a failed **function**.
- Read `START`, `END`, and `REPORT` lines, and find an error by request ID.
- Limit how long logs are kept.

## Explanation

Everything that a function prints goes to **CloudWatch Logs**:

| | What it is | Example |
| --- | --- | --- |
| Log group | One per function | `/aws/lambda/lele-order-total` |
| Log stream | One per execution environment | `2026/12/22/[$LATEST]2c7d2e64...` |
| Log event | A line, or an error with its traceback | `[ERROR] ValueError: ...` |

The execution role must allow it. A function without permission to write logs still works, and it leaves no trace. That
is the first thing to check when a log group is missing.

A function can go wrong at two levels:

| | Example | What `aws lambda invoke` shows |
| --- | --- | --- |
| The **call** failed | No permission, wrong name, too many requests | An error, and an exit code that is not 0 |
| The **function** failed | An exception, a timeout, out of memory | Exit code 0, `"StatusCode": 200`, and **`"FunctionError"`** |

The second one surprises everybody once. From Lambda's point of view the call succeeded: it ran your code, and your code
raised an exception.

## Example

The script is [`examples/logs-and-errors.sh`](examples/logs-and-errors.sh). Send an order with a quantity of 0:

```bash
echo '{"items": [{"price_cents": 1999, "quantity": 0}]}' > bad.json
aws lambda invoke --function-name lele-order-total --payload fileb://bad.json answer.json
echo "exit code: $?"
python3 -m json.tool answer.json
```

```text
{
    "StatusCode": 200,
    "FunctionError": "Unhandled",
    "ExecutedVersion": "$LATEST"
}
exit code: 0
{
    "errorMessage": "quantity must be at least 1, got 0",
    "errorType": "ValueError",
    "requestId": "d41f0182-a572-4081-8610-35aae96edeab",
    "stackTrace": [
        "  File \"/var/task/app.py\", line 25, in handler\n    return {\"total_cents\": order_total(event[\"items\"]), \"currency\": CURRENCY, \"calls\": calls}\n",
        "  File \"/var/task/app.py\", line 16, in order_total\n    raise ValueError(f\"quantity must be at least 1, got {item['quantity']}\")\n"
    ]
}
```

A script that checks only `$?` would report success. Look for `FunctionError`.

**The last lines of the log can come with the answer**, encoded in Base64:

```bash
echo '{"items": [{"price_cents": 1999, "quantity": 2}]}' > good.json
aws lambda invoke --function-name lele-order-total --payload fileb://good.json --log-type Tail \
  --query LogResult --output text answer.json | base64 --decode
```

```text
START RequestId: 81ccbc83-df2f-4d73-917e-ce9a2f6df823 Version: $LATEST
{"message": "order received", "items": 1}
END RequestId: 81ccbc83-df2f-4d73-917e-ce9a2f6df823
REPORT RequestId: 81ccbc83-df2f-4d73-917e-ce9a2f6df823  Duration: 2.31 ms       Billed Duration: 3 ms   Memory Size: 256 MB     Max Memory Used: 1 MB
```

The `REPORT` line answers most cost questions: how long it took, what you pay for, and how much memory it needed. After
a cold start it also shows `Init Duration`. The memory number is not realistic on the emulator. On AWS, a small Python
function needs about 40 MB.

**All logs of the function.** `--follow` keeps the command open and shows new lines as they arrive:

```bash
aws logs tail /aws/lambda/lele-order-total --format short
```

**Only the errors.** Quote the pattern, because brackets have a meaning of their own:

```bash
aws logs filter-log-events --log-group-name /aws/lambda/lele-order-total --filter-pattern '"[ERROR]"' \
  --query "events[].message" --output text
```

```text
[ERROR] ValueError: quantity must be at least 1, got 0
Traceback (most recent call last):
  File "/var/task/app.py", line 25, in handler
    return {"total_cents": order_total(event["items"]), "currency": CURRENCY, "calls": calls}
  File "/var/task/app.py", line 16, in order_total
    raise ValueError(f"quantity must be at least 1, got {item['quantity']}")
```

To see everything about one failure, filter by its request ID in the same way.

**Delete old logs.** By default they are kept forever, and you pay for storing them:

```bash
aws logs put-retention-policy --log-group-name /aws/lambda/lele-order-total --retention-in-days 14
aws logs describe-log-groups --log-group-name-prefix /aws/lambda/lele-order-total --query "logGroups[].retentionInDays"
```

```text
[
    14
]
```

### What to print

Print JSON, one object per line. A sentence is easy to read once. A field can be searched, counted, and turned into a
graph:

```python
print(json.dumps({"message": "order received", "order_id": order_id, "items": len(items)}))
```

Print IDs and counts. Never print passwords, tokens, or a whole customer record: logs are read by more people than the
database, and they are copied to more places.

## Common mistakes

- **`except Exception: print(error)`.** The function then returns normally, nobody retries, and no alarm rings. Let
  unexpected errors rise.
- **Printing the whole event "for now".** It contains personal data, and writing logs is often the largest cost of a
  small function.
- **A timeout that you read as a crash.** `Status: timeout` in the `REPORT` line means that the function was still
  working. Look for a slow call, not for an exception.

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--logs-and-errors).

## Further reading

- [Working with Lambda function logs](https://docs.aws.amazon.com/lambda/latest/dg/monitoring-logs.html)
- [Filter pattern syntax](https://docs.aws.amazon.com/AmazonCloudWatch/latest/logs/FilterAndPatternSyntax.html)
