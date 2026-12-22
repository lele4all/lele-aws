"""Send one email for each message of a batch, and report the messages that failed."""

import json


def send_email(order: dict) -> None:
    if not order.get("email"):
        raise ValueError(f"order {order['order_id']} has no email address")
    print(f"sent the receipt of order {order['order_id']}")


def handler(event: dict, context) -> dict:
    print(f"batch of {len(event['Records'])}")
    failed = []
    for record in event["Records"]:
        try:
            send_email(json.loads(record["body"]))
        except Exception as error:  # one bad message must not stop the others
            print(f"failed on receive {record['attributes']['ApproximateReceiveCount']}: {error}")
            failed.append({"itemIdentifier": record["messageId"]})
    return {"batchItemFailures": failed}
