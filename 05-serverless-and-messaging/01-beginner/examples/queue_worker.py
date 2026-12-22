"""A worker that processes a queue: long polling, delete after success, and duplicates that do no harm."""

import json

import boto3

sqs = boto3.client("sqs")
queue = sqs.create_queue(QueueName="lele-receipts", Attributes={"VisibilityTimeout": "2"})["QueueUrl"]
sent: set[str] = set()  # a real worker keeps this in a table, because it can restart


def send_receipt(order: dict) -> None:
    if order["order_id"] in sent:
        print(f"{order['order_id']}: already sent, nothing to do")
        return
    if order["email"] is None:
        raise ValueError("no email address")
    sent.add(order["order_id"])
    print(f"{order['order_id']}: receipt sent to {order['email']}")


orders = [("1001", "ana@example.com"), ("1002", None), ("1001", "ana@example.com")]
for order_id, email in orders:
    sqs.send_message(QueueUrl=queue, MessageBody=json.dumps({"order_id": order_id, "email": email}))

for _ in range(3):
    answer = sqs.receive_message(
        QueueUrl=queue, MaxNumberOfMessages=10, WaitTimeSeconds=3, MessageSystemAttributeNames=["ApproximateReceiveCount"]
    )
    for message in answer.get("Messages", []):
        try:
            send_receipt(json.loads(message["Body"]))
        except ValueError as error:
            # Do not delete it. The queue delivers it again after the visibility timeout.
            print(f"failed on receive {message['Attributes']['ApproximateReceiveCount']}: {error}")
            continue
        sqs.delete_message(QueueUrl=queue, ReceiptHandle=message["ReceiptHandle"])

sqs.delete_queue(QueueUrl=queue)
