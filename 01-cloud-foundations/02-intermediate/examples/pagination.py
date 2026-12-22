"""Pagination in boto3: one call returns one page; a paginator follows the tokens for you."""

import boto3

s3 = boto3.client("s3")

page = s3.list_objects_v2(Bucket="lele-shop-assets", Prefix="products/", MaxKeys=10)
print("One call:", page["KeyCount"], "keys, truncated:", page["IsTruncated"])

paginator = s3.get_paginator("list_objects_v2")
pages = paginator.paginate(Bucket="lele-shop-assets", Prefix="products/", PaginationConfig={"PageSize": 10})
sizes = [page["KeyCount"] for page in pages]
print("Paginator:", len(sizes), "pages of", sizes, "keys")

# Or let the paginator filter for you, with the same JMESPath as the CLI's --query.
keys = list(paginator.paginate(Bucket="lele-shop-assets", Prefix="products/").search("Contents[].Key"))
print("All keys:", len(keys), "first:", keys[0], "last:", keys[-1])
