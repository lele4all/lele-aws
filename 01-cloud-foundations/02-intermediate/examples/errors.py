"""Handle AWS errors in Python: catch ClientError and decide by its error code."""

import boto3
from botocore.config import Config
from botocore.exceptions import ClientError

# Retries with backoff for throttling and transient errors. "standard" mode retries up to 3 attempts in total.
s3 = boto3.client("s3", config=Config(retries={"mode": "standard", "max_attempts": 3}))


def read_object(bucket: str, key: str) -> str | None:
    try:
        return s3.get_object(Bucket=bucket, Key=key)["Body"].read().decode()
    except ClientError as error:
        code = error.response["Error"]["Code"]
        status = error.response["ResponseMetadata"]["HTTPStatusCode"]
        print(f"{bucket}/{key}: {code} (HTTP {status})")
        if code in ("NoSuchKey", "NoSuchBucket"):
            return None  # expected: the caller decides what "missing" means
        raise  # anything else is a real problem: do not hide it


print(read_object("lele-shop-assets", "products/p01.txt"))
print(read_object("lele-shop-assets", "products/missing.txt"))
print(read_object("lele-shop-missing", "a.txt"))
