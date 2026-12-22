"""Delete a bucket with every version and delete marker in it. This cannot be undone."""

import sys

import boto3

if len(sys.argv) != 2:
    sys.exit("usage: empty_bucket.py BUCKET")
bucket = sys.argv[1]
s3 = boto3.client("s3")

deleted = 0
for page in s3.get_paginator("list_object_versions").paginate(Bucket=bucket):
    found = page.get("Versions", []) + page.get("DeleteMarkers", [])
    if found:
        objects = [{"Key": item["Key"], "VersionId": item["VersionId"]} for item in found]
        errors = s3.delete_objects(Bucket=bucket, Delete={"Objects": objects, "Quiet": True}).get("Errors")
        if errors:
            sys.exit(f"could not delete: {errors}")
        deleted += len(objects)
s3.delete_bucket(Bucket=bucket)
print(f"deleted {deleted} versions and markers, and the bucket {bucket}")
