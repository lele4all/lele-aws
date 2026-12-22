#!/usr/bin/env bash
# Your first bucket: create, upload, list, download, delete.
set -euo pipefail
BUCKET="${BUCKET:-lele-first-bucket-example}"
work=$(mktemp -d)
echo "Welcome to the LeLe Shop" > "$work/welcome.txt"

aws s3api create-bucket --bucket "$BUCKET"
aws s3 ls

aws s3 cp "$work/welcome.txt" "s3://$BUCKET/docs/welcome.txt"
aws s3 ls "s3://$BUCKET/" --recursive
aws s3api head-object --bucket "$BUCKET" --key docs/welcome.txt \
  --query "{Size: ContentLength, Type: ContentType, ETag: ETag}"

aws s3 cp "s3://$BUCKET/docs/welcome.txt" "$work/downloaded.txt"
cat "$work/downloaded.txt"

# A bucket must be empty before it can be deleted.
aws s3 rm "s3://$BUCKET/docs/welcome.txt"
aws s3api delete-bucket --bucket "$BUCKET"
aws s3 ls
rm -r "$work"
