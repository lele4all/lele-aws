#!/usr/bin/env bash
# Create the buckets and objects that the 02-intermediate lessons use. Safe to run again.
set -euo pipefail

for name in lele-shop-assets lele-shop-invoices lele-shop-logs; do
  aws s3api create-bucket --bucket "$name" > /dev/null 2>&1 || true
done
aws s3api put-bucket-tagging --bucket lele-shop-assets \
  --tagging 'TagSet=[{Key=project,Value=lele-shop},{Key=team,Value=catalog}]'
aws s3api put-bucket-tagging --bucket lele-shop-invoices \
  --tagging 'TagSet=[{Key=project,Value=lele-shop},{Key=team,Value=billing}]'

work=$(mktemp -d)
for i in $(seq -w 1 25); do
  echo "product $i" > "$work/p$i.txt"
done
aws s3 cp "$work" s3://lele-shop-assets/products/ --recursive --quiet
rm -r "$work"
echo "ready: 3 buckets, 25 objects in lele-shop-assets/products/"
