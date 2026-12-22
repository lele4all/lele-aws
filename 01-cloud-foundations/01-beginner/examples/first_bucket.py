"""Your first bucket in Python: the same steps as first-bucket.sh, with boto3.

Run from the repository root after: source emulator/aws-emulator.sh
"""

import os

import boto3

BUCKET = os.environ.get("BUCKET", "lele-first-bucket-python")

# boto3 reads the region, the credentials, and AWS_ENDPOINT_URL from the environment,
# exactly like the CLI. Nothing about the emulator is written in the code.
s3 = boto3.client("s3")

s3.create_bucket(Bucket=BUCKET)
print("Buckets:", [bucket["Name"] for bucket in s3.list_buckets()["Buckets"]])

s3.put_object(Bucket=BUCKET, Key="docs/welcome.txt", Body=b"Welcome to the LeLe Shop\n")
for item in s3.list_objects_v2(Bucket=BUCKET)["Contents"]:
    print(f"{item['Key']}: {item['Size']} bytes")

body = s3.get_object(Bucket=BUCKET, Key="docs/welcome.txt")["Body"].read()
print("Downloaded:", body.decode().strip())

s3.delete_object(Bucket=BUCKET, Key="docs/welcome.txt")
s3.delete_bucket(Bucket=BUCKET)
print("Deleted", BUCKET)
