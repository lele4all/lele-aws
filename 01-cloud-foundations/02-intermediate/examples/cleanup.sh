#!/usr/bin/env bash
# Delete everything that setup-shop-buckets.sh created.
set -euo pipefail

for name in lele-shop-assets lele-shop-invoices lele-shop-logs; do
  aws s3 rb "s3://$name" --force > /dev/null 2>&1 || true
done
aws s3 ls
echo "clean"
