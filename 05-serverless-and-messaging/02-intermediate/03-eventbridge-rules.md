# EventBridge rules

SNS sends every message to its subscribers, unless a filter stops it. EventBridge turns that around: events go to a
**bus**, and **rules** pick what they want by looking inside the event.

## Learning objectives

- Write an event pattern, and test it before you create anything.
- Route events from a bus to a target.
- Choose between SQS, SNS, and EventBridge, and defend the choice.

## Explanation

| Part | What it is |
| --- | --- |
| Event | JSON with a fixed envelope: `source`, `detail-type`, `time`, and your data in `detail` |
| Event bus | Receives events. Each account has a `default` bus, where AWS services send theirs. Create your own for your application |
| Rule | A pattern, or a schedule. One event can match many rules |
| Target | What a matching event is sent to: Lambda, SQS, Step Functions, and many more. Up to 5 for each rule |

A **pattern** has the same structure as the event. Each value is a **list** of what is accepted. Fields that you do not
mention can be anything:

```json
{
  "source": ["lele.shop.orders"],
  "detail-type": ["OrderPlaced"],
  "detail": { "total_cents": [{ "numeric": [">=", 10000] }] }
}
```

In words: orders that were placed, of 100 euros or more. Besides `numeric` there are `prefix`, `suffix`, `anything-but`,
`exists`, and others.

## Example

The script is [`examples/event-rules.sh`](examples/event-rules.sh). The pattern above is in
[`large-orders.json`](examples/policies/large-orders.json).

**Test the pattern.** This needs no bus and no rule. The script asks for an order of 25,000 cents and one of 900:

```bash
aws events test-event-pattern --event-pattern file://policies/large-orders.json --query Result --event '{
  "id": "1", "account": "000000000000", "region": "us-east-1", "time": "2026-12-22T10:00:00Z", "resources": [],
  "source": "lele.shop.orders", "detail-type": "OrderPlaced", "detail": {"order_id": "1001", "total_cents": 25000}}'
```

```text
true
false
```

**Create the bus, the rule, and the target.** The queue needs a policy, as with SNS. This time the principal is
`events.amazonaws.com`, and the source is the ARN of the rule:

```bash
aws events create-event-bus --name lele-lab
rule=$(aws events put-rule --name large-orders --event-bus-name lele-lab --query RuleArn --output text \
  --event-pattern file://policies/large-orders.json)
python3 tools/allow_sender.py lele-lab-review events.amazonaws.com "$rule"
aws events put-targets --rule large-orders --event-bus-name lele-lab \
  --targets Id=review-queue,Arn=arn:aws:sqs:us-east-1:000000000000:lele-lab-review
```

**Send both orders.** Only the large one reaches the queue, in the full envelope:

```text
{
    "version": "0",
    "id": "18f3adcd-d6f4-8e1f-0000-000000000001",
    "detail-type": "OrderPlaced",
    "source": "lele.shop.orders",
    "account": "000000000000",
    "time": "2026-12-22T20:36:15Z",
    "region": "us-east-1",
    "resources": [],
    "detail": {
        "order_id": "1001",
        "total_cents": 25000
    }
}
```

**A trap.** `put-events` accepts up to 10 events, and some can fail while the command succeeds:

```bash
aws events put-events --entries '[{"EventBusName": "lele-lab", "Source": "lele.shop.orders"}]'
echo "exit code: $?"
```

```text
{
    "FailedEntryCount": 1,
    "Entries": [
        {
            "ErrorCode": "InvalidArgument",
            "ErrorMessage": "Parameter Detail is not valid. Reason: Detail is a required argument."
        }
    ]
}
exit code: 0
```

The same happens in boto3: there is no exception. Check `FailedEntryCount`. An event that matches no rule is no error
either. It disappears.

### SQS, SNS, or EventBridge?

| | SQS | SNS | EventBridge |
| --- | --- | --- | --- |
| Question it answers | Who does this work? | Who wants to know? | Who wants to know about **this kind**? |
| Consumers for each message | 1 | Many | Many |
| Filters | None | By attributes or body | By any field, with the richest patterns |
| Events of AWS services | No | A few | Yes, from most services |
| Schedules, archive, and replay | No | No | Yes |
| USD per million | 0.40 (each request) | 0.50 | 1.00 for custom events |

A simple rule: a queue to hand over work, a topic for simple and very large fan-out, and a bus when several teams share
events. They combine well: the target of most rules should be a queue.

## Common mistakes

- **A value without a list.** `"source": "lele.shop.orders"` is not valid. It must be `["lele.shop.orders"]`.
- **A rule that matches its own result.** A function that reacts to `OrderChanged` and sends `OrderChanged` never stops.
- **Different names for one event.** `OrderPlaced`, `order-placed`, and `NewOrder` are three events to a pattern. Agree
  on names, and write them down with an example of each event.

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--patterns).

## Further reading

- [Amazon EventBridge event patterns](https://docs.aws.amazon.com/eventbridge/latest/userguide/eb-event-patterns.html)
- [Choosing between SQS, SNS, and EventBridge](https://docs.aws.amazon.com/decision-guides/latest/sns-or-sqs-or-eventbridge/sns-or-sqs-or-eventbridge.html)
