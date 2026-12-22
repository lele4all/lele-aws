#!/usr/bin/env bash
# Keys, prefixes, and metadata: S3 has no folders, only keys that may contain a "/".
set -euo pipefail
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"

aws s3api create-bucket --bucket lele-shop-media > /dev/null
mkdir -p products/p01 products/p02
echo "front" > products/p01/front.txt
echo "back" > products/p01/back.txt
echo "front" > products/p02/front.txt
echo "all products" > products/index.txt
aws s3 sync . s3://lele-shop-media --no-progress | sort

# Every key that starts with the prefix.
aws s3api list-objects-v2 --bucket lele-shop-media --prefix products/ --query "Contents[].Key"

# With a delimiter, S3 groups what comes after the next "/". That is how tools draw folders.
aws s3api list-objects-v2 --bucket lele-shop-media --prefix products/ --delimiter / \
  --query "{Keys: Contents[].Key, Folders: CommonPrefixes[].Prefix}"

# An object carries system metadata, such as the content type, and your own.
aws s3api put-object --bucket lele-shop-media --key products/p01/front.txt --body products/p01/front.txt \
  --content-type text/plain --cache-control "max-age=3600" --metadata photographer=ana > /dev/null
aws s3api head-object --bucket lele-shop-media --key products/p01/front.txt \
  --query "{Type: ContentType, Cache: CacheControl, Mine: Metadata, Bytes: ContentLength, Encryption: ServerSideEncryption}"

# There is no rename: "mv" copies to the new key and deletes the old one.
aws s3 mv s3://lele-shop-media/products/index.txt s3://lele-shop-media/products/all.txt --no-progress

aws s3 rb s3://lele-shop-media --force > /dev/null
