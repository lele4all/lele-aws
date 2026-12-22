"""Test the deployed pipeline from outside: upload photos, ask the API, download, and look at the failures queue.

Needs a deployment with RETRIES=0, or the last check waits for the retries, which take about 3 minutes.
"""

import json
import os
import ssl
import subprocess
import sys
import time
import urllib.request
import zlib
from pathlib import Path

import boto3

BUCKET = "lele-shop-media"
s3 = boto3.client("s3")
sqs = boto3.client("sqs")
tls = ssl.create_default_context(cafile=os.path.expanduser(os.environ["AWS_CA_BUNDLE"]))
api = subprocess.run(
    ["bash", Path(__file__).with_name("api_url.sh")], check=True, capture_output=True, text=True
).stdout.strip()


def png(size: int) -> bytes:
    """A valid grey PNG image of size x size pixels."""

    def chunk(kind: bytes, data: bytes) -> bytes:
        return len(data).to_bytes(4, "big") + kind + data + zlib.crc32(kind + data).to_bytes(4, "big")

    header = size.to_bytes(4, "big") * 2 + bytes([8, 0, 0, 0, 0])
    rows = (b"\x00" + b"\x80" * size) * size
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(rows)) + chunk(b"IEND", b"")


def get(url: str) -> bytes:
    with urllib.request.urlopen(url, context=tls, timeout=20) as answer:
        return answer.read()


def media(product_id: str) -> list[dict]:
    return json.loads(get(f"{api}/products/{product_id}/media"))["media"]


def eventually(question, seconds: int):
    """The pipeline is asynchronous, so ask until the answer is there."""
    deadline = time.monotonic() + seconds
    while not (answer := question()) and time.monotonic() < deadline:
        time.sleep(1)
    return answer


def check(name: str, ok: bool) -> None:
    print(("ok    " if ok else "FAIL  ") + name)
    if not ok:
        sys.exit(1)


photo = png(64)
s3.put_object(Bucket=BUCKET, Key="products/p01/front view.png", Body=photo, ContentType="image/png")
s3.put_object(Bucket=BUCKET, Key="products/p01/back.png", Body=png(32), ContentType="image/png")
found = eventually(lambda: (items := media("p01")) and len(items) == 2 and items, 30)
check("two uploaded photos appear in the API", bool(found))
front = next(item for item in found if item["size_bytes"] == len(photo))
check("the link downloads the original photo", get(front["url"]) == photo)

s3.put_object(Bucket=BUCKET, Key="products/p01/back.png", Body=png(48), ContentType="image/png")
sizes = {len(photo), len(png(48))}
check("a replaced photo is updated, not added", bool(eventually(lambda: {m["size_bytes"] for m in media("p01")} == sizes, 30)))
check("another product has no photos", media("p02") == [])

queue = sqs.get_queue_url(QueueName="lele-shop-media-failures")["QueueUrl"]
s3.put_object(Bucket=BUCKET, Key="products/p02/fake.png", Body=b"this is text", ContentType="image/png")
answer = eventually(lambda: sqs.receive_message(QueueUrl=queue, WaitTimeSeconds=10, VisibilityTimeout=1).get("Messages"), 240)
check("a file that is not an image ends in the failures queue", bool(answer))
failure = json.loads(answer[0]["Body"])
check("the failure says why", failure["responsePayload"]["errorType"] == "InvalidUpload")
check("and it is not in the API", media("p02") == [])
print("the pipeline works")
