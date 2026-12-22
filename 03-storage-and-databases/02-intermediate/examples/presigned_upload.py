"""Presigned upload: a browser sends a file straight to S3, and your server never touches the bytes."""

import os
import ssl
import urllib.error
import urllib.request

import boto3
from botocore.config import Config

BUCKET = "lele-shop-uploads"
KEY = "reviews/r01/photo.jpg"
s3 = boto3.client("s3", config=Config(signature_version="s3v4"))
tls = ssl.create_default_context(cafile=os.path.expanduser(os.environ["AWS_CA_BUNDLE"]))  # the emulator's certificate


def upload(url: str, body: bytes, content_type: str) -> int:
    """What the browser does. There are no AWS credentials here, only the URL."""
    request = urllib.request.Request(url, data=body, method="PUT", headers={"Content-Type": content_type})
    try:
        with urllib.request.urlopen(request, context=tls, timeout=10) as response:
            return response.status
    except urllib.error.HTTPError as error:
        return error.code


s3.create_bucket(Bucket=BUCKET)
try:
    # The server decides the key, the type, and the exact size. All three become part of the signature.
    photo = b"\xff\xd8 fake photo"
    url = s3.generate_presigned_url(
        "put_object",
        Params={"Bucket": BUCKET, "Key": KEY, "ContentType": "image/jpeg", "ContentLength": len(photo)},
        ExpiresIn=300,
    )
    print("as agreed:    HTTP", upload(url, photo, "image/jpeg"))
    print("another type: HTTP", upload(url, photo, "text/html"))
    print("too big:      HTTP", upload(url, photo * 1000, "image/jpeg"))
    stored = s3.head_object(Bucket=BUCKET, Key=KEY)
    print("stored:      ", stored["ContentType"], stored["ContentLength"], "bytes")
finally:
    s3.delete_object(Bucket=BUCKET, Key=KEY)
    s3.delete_bucket(Bucket=BUCKET)
