# What serverless means

There are servers in serverless. You do not see them, you do not patch them, and you do not pay for them while nobody
uses your application.

## Learning objectives

- Say what AWS does and what stays your job.
- Describe the life of an execution environment, and what a cold start is.
- Calculate a monthly price, and recognise when serverless is the wrong choice.

## Explanation

With **AWS Lambda** you upload a function. AWS runs it when an event arrives: a request, a new file, a message, or a
time of day. No event, no cost.

| | A server or container | A Lambda function |
| --- | --- | --- |
| You take care of | Operating system, runtime, scaling, and code | Code, permissions, and configuration |
| Scales by | Adding copies, which you plan | One environment for each event at the same time, up to a limit |
| You pay for | The time it is switched on | Requests, and milliseconds multiplied by memory |
| Keeps state in memory | Yes, until it restarts | Never count on it |
| Longest task | No limit | 30 minutes for one invocation |

You still own a lot: least-privilege roles, input checks, updates of your libraries, and what happens when something
fails.

### The life of a function

```mermaid
flowchart LR
  event(["Event"]) --> free{"Free environment?"}
  free -->|no| cold["Cold start:<br/>new environment,<br/>load your module"]
  free -->|yes| run
  cold --> run["Run the handler"]
  run --> idle["Wait, frozen"]
  idle -->|"next event"| run
  idle -->|"some time without events"| gone["Removed"]
```

An **execution environment** is a small isolated machine with your code. It handles **one event at a time**. Ten events
at the same moment need ten environments. The first event in a new environment waits for the **cold start**. The next
ones reuse it, and everything that you created outside the handler, such as an SDK client, is still there.

Three rules follow from this:

1. Create clients and load configuration outside the handler. You pay for that once.
2. Never keep data in memory or in `/tmp` that must not be lost. The environment can disappear at any time.
3. By default, one account runs at most 1,000 environments at a time in each region, shared by **all** its functions. A
   database with 100 connections gives up long before that.

### What it costs

The price has two parts: USD 0.20 per million requests, and USD 0.0000166667 per GB-second. More memory also means more
CPU: a full vCPU at 1,769 MB. The first million requests and 400,000 GB-seconds of each month are free.

| | A quiet function | A busy function |
| --- | --- | --- |
| Requests | 3 million a month | 100 per second, all day: 263 million a month |
| Memory and time | 128 MB, 100 ms | 512 MB, 200 ms |
| Requests cost | 3 × 0.20 = 0.60 | 263 × 0.20 = 52.60 |
| Compute cost | 3,000,000 × 0.1 s × 0.125 GB × 0.0000166667 = 0.63 | 263,000,000 × 0.2 s × 0.5 GB × 0.0000166667 = 438.33 |
| **USD per month** | **1.23** (and 0.40 with the free tier) | **490.93** |

The quiet one is almost free. The busy one would run on two small servers for less. Serverless is cheap for traffic that
comes and goes, and expensive for traffic that never stops.

### When it is the wrong choice

- **Steady, high load.** See the table.
- **Long or very large jobs.** One invocation ends after 30 minutes.
- **Many connections to a relational database.** Every environment opens its own.
- **A response in a few milliseconds, always.** Cold starts are rare, and they happen.
- **An application that already runs well in a container.** "It would be modern" is not a reason.

Serverless is wider than Lambda. S3, DynamoDB, SQS, and EventBridge follow the same idea: no server to choose, and a
price for use.

## Example

The free tier hides a common mistake: memory that nobody checked. Change the numbers and see what matters:

```bash
python3 -c "
def month(requests, seconds, mb):
    return round(requests / 1e6 * 0.20 + requests * seconds * mb / 1024 * 0.0000166667, 2)

print(month(20e6, 0.4, 1024), month(20e6, 0.4, 512), month(20e6, 0.1, 1024))"
```

```text
137.33 70.67 37.33
```

Half the memory is half the compute price, if the time stays the same. A quarter of the time is even better, and more
memory can buy that time because it brings more CPU. Measure both.

## Common mistakes

- **"Serverless scales forever."** It scales until the account's limit, or until it has flattened the database behind it.
- **Splitting an application into forty functions on the first day.** Start with one function for each job that has its
  own reason to scale or fail.
- **Keeping a counter in a global variable.** It works on your computer with one environment. Exercise 1 shows what
  happens with two.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--serverless).

## Further reading

- [The Lambda execution environment](https://docs.aws.amazon.com/lambda/latest/dg/lambda-runtime-environment.html)
- [Lambda quotas](https://docs.aws.amazon.com/lambda/latest/dg/gettingstarted-limits.html)
- [Lambda pricing](https://aws.amazon.com/lambda/pricing/)
