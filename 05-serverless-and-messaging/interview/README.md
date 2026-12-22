# Interview preparation — Serverless and messaging

Ten questions interviewers ask about serverless and event-driven design, from junior to senior roles. For each one: the
reasoning a good answer shows, a common wrong answer, and the follow-up you are likely to get.

Try to answer out loud before you read. For the design questions, use the
[guided project](../02-intermediate/guided-project/engineering-decisions.md) as your example: "I built this" is stronger
than "one could".

| # | Question | Level |
| --- | --- | --- |
| 1 | [When not to use Lambda](#1-when-would-you-not-use-lambda) | 01 |
| 2 | [Cold starts](#2-what-is-a-cold-start-and-what-do-you-do-about-it) | 01 |
| 3 | [Visibility timeout](#3-what-does-the-visibility-timeout-of-a-queue-do) | 01 |
| 4 | [Standard or FIFO](#4-standard-or-fifo-queue) | 01 |
| 5 | [Permissions](#5-which-permissions-does-a-function-need-that-is-triggered-by-s3-and-writes-to-dynamodb) | 02 |
| 6 | [SQS, SNS, EventBridge](#6-how-do-you-choose-between-sqs-sns-and-eventbridge) | 02 |
| 7 | [Idempotency](#7-your-function-received-the-same-event-twice-what-now) | 02 |
| 8 | [Failures](#8-what-happens-when-an-event-fails) | 02 |
| 9 | [A 502](#9-your-api-returns-a-502-how-do-you-debug-it) | 02 |
| 10 | [Image pipeline](#10-how-would-you-process-images-that-users-upload) | 02 |

## 1. When would you not use Lambda?

**A good answer:** with steady high load, where an always-on container costs less; for jobs longer than 30 minutes; with
a relational database that cannot take one connection per environment; and when every response must be fast, without
cold starts. I calculate requests and GB-seconds before I decide.

**Common wrong answer:** "Never, serverless scales and is cheap." It is cheap for traffic that comes and goes.

**Follow-ups:** What does Lambda charge for? (Requests, and duration times memory.) How do you protect a database behind
it? (Reserved concurrency, a queue with a maximum concurrency, or RDS Proxy.)

## 2. What is a cold start, and what do you do about it?

**A good answer:** the first event in a new execution environment waits while AWS starts it and loads my module. Later
events reuse it. I keep packages small, create clients outside the handler, and measure `Init Duration`. If it still
hurts, there are provisioned concurrency and SnapStart, and both can cost money.

**Common wrong answer:** "I call the function every five minutes to keep it warm." That warms one environment, and the
second user at the same time gets a cold one.

**Follow-ups:** Does more memory help? (Often, because it brings more CPU.) When does it not matter? (With queues and
files, where nobody waits.)

## 3. What does the visibility timeout of a queue do?

**A good answer:** receiving a message hides it for this time and does not delete it. If the worker finishes, it deletes
the message. If it crashes, the message comes back. So the timeout must be longer than the work, and for Lambda AWS
recommends six times the function's timeout.

**Common wrong answer:** "After the timeout the message is deleted."

**Follow-ups:** It is too short: what do you see? (Work done twice.) Too long? (A long wait before the retry after a
crash.)

## 4. Standard or FIFO queue?

**A good answer:** standard, unless order or duplicates really matter, for example for changes to one account. FIFO
keeps the order inside a message group and removes duplicates that are sent within five minutes. I choose the group ID
carefully, because one group is processed one after another. I make the consumer idempotent in both cases.

**Common wrong answer:** "FIFO, to be safe." And "FIFO means exactly once, so I need no idempotency": a worker can still
crash between the work and the delete.

**Follow-ups:** Can S3 send events to a FIFO queue? (Not directly. EventBridge can.)

## 5. Which permissions does a function need that is triggered by S3 and writes to DynamoDB?

**A good answer:** two different sides. The function has a **resource policy** that lets `s3.amazonaws.com` invoke it,
limited to one bucket and my account. Its **execution role** trusts Lambda and allows `PutItem` on one table,
`GetObject` on the prefix, and writing its logs.

**Common wrong answer:** giving the role `lambda:InvokeFunction`. The role is what the function may do, not who may call
it.

**Follow-ups:** And if the trigger is SQS? (No resource policy. The role needs to receive and delete, because Lambda
polls for you.) Why the account condition? (Bucket names can be reused by others.)

## 6. How do you choose between SQS, SNS, and EventBridge?

**A good answer:** I ask who needs the message. One worker that does a job: SQS. Every subscriber gets the same message:
SNS. Several teams that want different events, or events of AWS services: EventBridge, with rules on the content. They
combine: a topic or a bus, and one queue for each consumer.

**Common wrong answer:** comparing only prices or limits.

**Follow-ups:** Why a queue behind the topic? (Each consumer gets its own buffer, speed, and dead-letter queue.) What is
the disadvantage of events? (The flow is harder to follow: no single place shows what happens after an order.)

## 7. Your function received the same event twice. What now?

**A good answer:** that is normal. S3, SQS, SNS, and EventBridge deliver at least once. So processing twice must do no
harm. I use a natural key and a conditional write, or I store the event ID in the same transaction as the change. In my
project, a condition on the S3 sequencer handles duplicates and events in the wrong order.

**Common wrong answer:** "I check first if it exists, then I write." Two copies at the same time both see nothing.

**Follow-ups:** What about an email or a payment? (Use the provider's idempotency key if it has one. If not, decide
which is worse: none or two.)

## 8. What happens when an event fails?

**A good answer:** it depends on the path. Asynchronous calls: two retries, after one and two minutes, then the event is
lost unless there is a failure destination. SQS: it comes back until `maxReceiveCount`, then it goes to the dead-letter
queue. On top I want an alarm, a description of what to do, and a tested way to replay.

**Common wrong answer:** "It goes to the dead-letter queue", without configuring one, or without anybody who watches it.

**Follow-ups:** One message in a batch of ten fails: what happens to the others? (All are repeated, unless the function
reports partial failures.) Why not retry forever? (Permanent errors never succeed, and they cost money and hide real
problems.)

## 9. Your API returns a 502. How do you debug it?

**A good answer:** API Gateway reached the function, and did not get a valid answer. Either it raised an exception, or
the format is wrong: a proxy integration needs `statusCode` and a `body` that is text. I look into the function's logs.
A 500 would be permission to call it, a 504 a timeout, and a 403 with "Missing Authentication Token" a path that does
not exist.

**Common wrong answer:** "The server is down, I restart it." There is no server to restart.

**Follow-ups:** The function works in the console, and the API fails. Why? (The test event does not look like the event
of API Gateway.)

## 10. How would you process images that users upload?

**A good answer:** I ask for size, number, and how fast the result must be there. Users upload directly to S3 with a
presigned URL, so the files do not pass through my API. The event starts a function that checks the content, writes
metadata with a conditional write, and publishes an event. Other functions, such as thumbnails, listen to it. Failures
go to a queue. Customers download through a CDN, because data transfer is the largest cost.

**Common wrong answer:** uploading through API Gateway and Lambda: their limits are 10 MB and 6 MB. Or writing the
thumbnail to the prefix that triggers the function.

**Follow-ups:** A million images arrive in one night. What breaks first? (The concurrency limit of the account, which
other functions share. Put a queue in between.) How do you delete a user's images? (S3, metadata, and thumbnails, and
the CDN's cache.)
