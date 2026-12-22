"""GET /products/{product_id}/media: the photos of a product, with links that work for five minutes."""

import json
import os
import re

import boto3
from boto3.dynamodb.conditions import Key

s3 = boto3.client("s3")
table = boto3.resource("dynamodb").Table(os.environ["TABLE_NAME"])

BUCKET = os.environ["BUCKET_NAME"]
MAX_PHOTOS = 50
URL_SECONDS = 300


def respond(status: int, body: dict) -> dict:
    return {
        "statusCode": status,
        # The links expire, so nobody may keep the answer.
        "headers": {"Content-Type": "application/json", "Cache-Control": "no-store"},
        "body": json.dumps(body),
    }


def view(item: dict) -> dict:
    """What the public API shows. The table has more attributes, and they stay private."""
    return {
        "content_type": item["content_type"],
        "size_bytes": int(item["size_bytes"]),
        "uploaded_at": item["uploaded_at"],
        "url": s3.generate_presigned_url(
            "get_object", Params={"Bucket": BUCKET, "Key": item["object_key"]}, ExpiresIn=URL_SECONDS
        ),
    }


def handler(event: dict, context) -> dict:
    product_id = event["pathParameters"]["product_id"]
    if not re.fullmatch(r"[a-z0-9-]{1,64}", product_id):
        return respond(400, {"error": "a product ID has 1 to 64 lowercase letters, digits, and hyphens"})
    page = table.query(KeyConditionExpression=Key("product_id").eq(product_id), Limit=MAX_PHOTOS)
    return respond(
        200,
        {
            "product_id": product_id,
            "media": [view(item) for item in page["Items"]],
            "truncated": "LastEvaluatedKey" in page,
        },
    )
