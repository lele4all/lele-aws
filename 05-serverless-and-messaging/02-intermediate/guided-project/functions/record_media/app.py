"""Record the metadata of each new product photo: S3 event in, DynamoDB item out."""

import json
import os
import re
from urllib.parse import unquote_plus

import boto3
from botocore.exceptions import ClientError

s3 = boto3.client("s3")
table = boto3.resource("dynamodb").Table(os.environ["TABLE_NAME"])

KEY_PATTERN = re.compile(r"products/(?P<product_id>[a-z0-9-]{1,64})/[^/]+")


class InvalidUpload(Exception):
    """The object is not a product photo. Trying again does not help."""


def product_id_of(key: str) -> str:
    match = KEY_PATTERN.fullmatch(key)
    if not match:
        raise InvalidUpload(f"the key is not products/<product_id>/<file name>: {key}")
    return match["product_id"]


def image_type(first_bytes: bytes) -> str:
    """Look at the content. The file name and the Content-Type are whatever the uploader wrote."""
    if first_bytes.startswith(b"\x89PNG\r\n\x1a\n"):
        return "image/png"
    if first_bytes.startswith(b"\xff\xd8\xff"):
        return "image/jpeg"
    if first_bytes[:4] == b"RIFF" and first_bytes[8:12] == b"WEBP":
        return "image/webp"
    raise InvalidUpload("the content is not a PNG, JPEG, or WebP image")


def save(item: dict) -> bool:
    """Write the item unless the table already has this event, or a newer one, for the same key."""
    try:
        table.put_item(
            Item=item,
            ConditionExpression="attribute_not_exists(object_key) OR sequencer < :new",
            ExpressionAttributeValues={":new": item["sequencer"]},
        )
    except ClientError as error:
        if error.response["Error"]["Code"] != "ConditionalCheckFailedException":
            raise
        return False
    return True


def record(event: dict) -> None:
    bucket = event["s3"]["bucket"]["name"]
    photo = event["s3"]["object"]
    key = unquote_plus(photo["key"])
    product_id = product_id_of(key)
    if photo["size"] == 0:
        raise InvalidUpload(f"the object is empty: {key}")
    first_bytes = s3.get_object(Bucket=bucket, Key=key, Range="bytes=0-11")["Body"].read()
    saved = save(
        {
            "product_id": product_id,
            "object_key": key,
            "content_type": image_type(first_bytes),
            "size_bytes": photo["size"],
            "etag": photo["eTag"],
            "uploaded_at": event["eventTime"],
            # Sequencers can differ in length. Padding makes them comparable as text.
            "sequencer": photo["sequencer"].zfill(32),
        }
    )
    print(json.dumps({"message": "recorded" if saved else "ignored: duplicate or older event", "key": key}))


def handler(event: dict, context) -> None:
    for item in event["Records"]:
        record(item)
