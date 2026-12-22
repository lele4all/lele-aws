#!/usr/bin/env bash
# Output formats and --query (JMESPath).
set -euo pipefail

aws s3api list-buckets --query "Buckets[].Name"
aws s3api list-buckets --query "Buckets[].Name" --output text
aws s3api list-buckets --query "Buckets[].{Name: Name, Created: CreationDate}" --output table

# Filter, project, and count.
aws s3api list-objects-v2 --bucket lele-shop-assets --prefix products/ \
  --query "Contents[?Size > \`10\`].Key | length(@)"
aws s3api list-objects-v2 --bucket lele-shop-assets --prefix products/ \
  --query "Contents[0:3].[Key, Size]" --output text
aws s3api list-objects-v2 --bucket lele-shop-assets --prefix products/ \
  --query "sort_by(Contents, &Key)[-1].Key" --output text
