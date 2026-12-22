#!/usr/bin/env bash
# Pagination: the CLI pages automatically; --max-items and --starting-token page by hand.
set -euo pipefail

aws s3api list-objects-v2 --bucket lele-shop-assets --prefix products/ --query "length(Contents)"

aws s3api list-objects-v2 --bucket lele-shop-assets --prefix products/ \
  --max-items 10 --query "{Keys: Contents[].Key | [0:2], Next: NextToken}"

# A token keeps your place. Read it as JSON: with --output text, a paginated --query prints
# one line per page ("None" for the first one), which breaks the token.
token=$(aws s3api list-objects-v2 --bucket lele-shop-assets --prefix products/ \
  --max-items 10 --query NextToken --output json | tr -d '"')
aws s3api list-objects-v2 --bucket lele-shop-assets --prefix products/ \
  --max-items 10 --starting-token "$token" \
  --query "{First: Contents[0].Key, Count: length(Contents), Next: NextToken}"

# --page-size changes how many items each API call returns, not how many you get in the end.
aws s3api list-objects-v2 --bucket lele-shop-assets --prefix products/ \
  --page-size 5 --query "length(Contents)"

# --no-paginate makes exactly one call: S3 returns at most 1,000 keys per call.
aws s3api list-objects-v2 --bucket lele-shop-assets --prefix products/ \
  --max-keys 5 --no-paginate --query "{Count: KeyCount, Truncated: IsTruncated}"
