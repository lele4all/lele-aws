"""Check your solution of the thumbnails challenge. Do not change this file.

The media pipeline must be deployed, with your changes. The script creates a queue to listen to your topic and some
photos, and deletes them at the end.
"""

import json
import struct
import sys
import time
import uuid
import zlib

import boto3

BUCKET = TABLE = "lele-shop-media"
TOPIC = "arn:aws:sns:us-east-1:000000000000:lele-shop-media-events"
RECORD, THUMBNAIL = "lele-shop-record-media", "lele-shop-thumbnail"
PRODUCT = f"check-{uuid.uuid4().hex[:8]}"
KEY = f"products/{PRODUCT}/front view.png"
SMALL = f"thumbnails/{PRODUCT}/front view.png"

s3, sqs, sns, iam = (boto3.client(name) for name in ("s3", "sqs", "sns", "iam"))
functions = boto3.client("lambda")
failures = 0


def check(name: str, ok: bool, detail: object = "") -> None:
    global failures
    failures += not ok
    print(("ok    " if ok else "FAIL  ") + name + ("" if ok else f": {detail}"))


def png(width: int, height: int) -> bytes:
    def chunk(kind: bytes, body: bytes) -> bytes:
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))

    row = b"\x00" + bytes(x % 256 for x in range(width * 3))
    header = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    pixels = zlib.compress(row * height)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", pixels) + chunk(b"IEND", b"")


def eventually(question, seconds: int = 30):
    deadline = time.monotonic() + seconds
    while not (answer := question()) and time.monotonic() < deadline:
        time.sleep(1)
    return answer


def read_object(key: str) -> bytes | None:
    try:
        return s3.get_object(Bucket=BUCKET, Key=key)["Body"].read()
    except s3.exceptions.NoSuchKey:
        return None


def events(seconds: int) -> list[dict]:
    """The events for this script's product that arrive in the given time."""
    found, deadline = [], time.monotonic() + seconds
    while time.monotonic() < deadline:
        answer = sqs.receive_message(QueueUrl=queue, MaxNumberOfMessages=10, WaitTimeSeconds=2)
        for message in answer.get("Messages", []):
            sqs.delete_message(QueueUrl=queue, ReceiptHandle=message["ReceiptHandle"])
            event = json.loads(message["Body"])
            if event.get("product_id") == PRODUCT:
                found.append(event)
    return found


def statements(function: str) -> list[dict]:
    """The inline policies of the role that the function uses."""
    role = functions.get_function_configuration(FunctionName=function)["Role"].split("/")[-1]
    found = []
    for name in iam.list_role_policies(RoleName=role)["PolicyNames"]:
        statement = iam.get_role_policy(RoleName=role, PolicyName=name)["PolicyDocument"]["Statement"]
        found += statement if isinstance(statement, list) else [statement]
    return found


def too_wide(statement: dict) -> bool:
    def values(name: str) -> list[str]:
        value = statement.get(name, [])
        return value if isinstance(value, list) else [value]

    return any(action.endswith("*") for action in values("Action")) or "*" in values("Resource")


if TOPIC not in [topic["TopicArn"] for topic in sns.list_topics()["Topics"]]:
    sys.exit(f"FAIL  the topic {TOPIC} does not exist")

queue = sqs.create_queue(QueueName=PRODUCT)["QueueUrl"]
queue_arn = f"arn:aws:sqs:us-east-1:000000000000:{PRODUCT}"
allow = {
    "Effect": "Allow",
    "Principal": {"Service": "sns.amazonaws.com"},
    "Action": "sqs:SendMessage",
    "Resource": queue_arn,
    "Condition": {"ArnEquals": {"aws:SourceArn": TOPIC}},
}
sqs.set_queue_attributes(
    QueueUrl=queue, Attributes={"Policy": json.dumps({"Version": "2012-10-17", "Statement": [allow]})}
)
subscription = sns.subscribe(
    TopicArn=TOPIC, Protocol="sqs", Endpoint=queue_arn, Attributes={"RawMessageDelivery": "true"}, ReturnSubscriptionArn=True
)["SubscriptionArn"]
try:
    photo = png(400, 200)
    s3.put_object(Bucket=BUCKET, Key=KEY, Body=photo, ContentType="image/png")
    received = events(12)
    check("one upload publishes one event", len(received) == 1, received)
    event = received[0] if received else {}
    check("the event has the type ProductMediaAdded", event.get("type") == "ProductMediaAdded", event)
    check("the event has the decoded object_key", event.get("object_key") == KEY, event)

    small = eventually(lambda: read_object(SMALL))
    check(f"the thumbnail is at {SMALL}", bool(small))
    size = struct.unpack(">II", small[16:24]) if small else None
    check("it is 128 x 64 pixels", size == (128, 64), size)
    check("the original is unchanged", read_object(KEY) == photo)
    items = boto3.resource("dynamodb").Table(TABLE).scan()["Items"]
    keys = [item["object_key"] for item in items if PRODUCT in item["object_key"]]
    check("the thumbnail is not recorded as a photo", keys == [KEY], keys)

    # S3 may deliver the same event twice. Imitate that.
    item = next((item for item in items if item["object_key"] == KEY), {})
    again = {
        "eventTime": item.get("uploaded_at"),
        "s3": {
            "bucket": {"name": BUCKET},
            "object": {"key": KEY.replace(" ", "+"), "size": len(photo), "eTag": "x", "sequencer": item.get("sequencer", "0")},
        },
    }
    functions.invoke(FunctionName=RECORD, Payload=json.dumps({"Records": [again]}))
    repeated = events(6)
    check("the same S3 event twice publishes nothing new", not repeated, repeated)

    for function in (RECORD, THUMBNAIL):
        wide = [statement for statement in statements(function) if too_wide(statement)]
        check(f"the policy of {function} has no wildcard action or resource", not wide, wide)
    config = functions.list_function_event_invoke_configs(FunctionName=THUMBNAIL)["FunctionEventInvokeConfigs"]
    kept = any(entry.get("DestinationConfig", {}).get("OnFailure", {}).get("Destination") for entry in config)
    dlq = functions.get_function_configuration(FunctionName=THUMBNAIL).get("DeadLetterConfig", {}).get("TargetArn")
    check(f"events that {THUMBNAIL} cannot process are kept", kept or bool(dlq))
finally:
    sns.unsubscribe(SubscriptionArn=subscription)
    sqs.delete_queue(QueueUrl=queue)
    for key in (KEY, SMALL):
        s3.delete_object(Bucket=BUCKET, Key=key)
    boto3.resource("dynamodb").Table(TABLE).delete_item(Key={"product_id": PRODUCT, "object_key": KEY})

print("all checks passed" if not failures else f"{failures} checks failed")
sys.exit(1 if failures else 0)
