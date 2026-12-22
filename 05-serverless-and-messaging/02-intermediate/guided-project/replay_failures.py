"""Send the events in the failures queue to the function again, after you fixed the cause.

Each message in the queue is a record that Lambda wrote: the error, and the original event as requestPayload.
With --list, only print what is in the queue.
"""

import json
import sys

import boto3

sqs = boto3.client("sqs")
queue = sqs.get_queue_url(QueueName="lele-shop-media-failures")["QueueUrl"]
only_list = "--list" in sys.argv

seen: dict[str, str] = {}
while True:
    answer = sqs.receive_message(QueueUrl=queue, MaxNumberOfMessages=10, WaitTimeSeconds=2, VisibilityTimeout=60)
    messages = [m for m in answer.get("Messages", []) if m["MessageId"] not in seen]
    if not messages:
        break
    for message in messages:
        seen[message["MessageId"]] = message["ReceiptHandle"]
        failure = json.loads(message["Body"])
        key = failure["requestPayload"]["Records"][0]["s3"]["object"]["key"]
        print(f"{key}: {failure['responsePayload']['errorType']}: {failure['responsePayload']['errorMessage']}")
        if only_list:
            continue
        boto3.client("lambda").invoke(
            FunctionName="lele-shop-record-media", InvocationType="Event", Payload=json.dumps(failure["requestPayload"])
        )
        # Delete after Lambda accepted the event. A crash in between replays it twice, which does no harm.
        sqs.delete_message(QueueUrl=queue, ReceiptHandle=message["ReceiptHandle"])
if only_list:
    for handle in seen.values():  # make them visible again at once
        sqs.change_message_visibility(QueueUrl=queue, ReceiptHandle=handle, VisibilityTimeout=0)
print(f"{len(seen)} failed events {'found' if only_list else 'sent again'}")
