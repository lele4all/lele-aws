#!/usr/bin/env bash
# Tags on buckets, and finding resources by tag.
set -euo pipefail

aws s3api get-bucket-tagging --bucket lele-shop-assets --output table

# put-bucket-tagging replaces the whole tag set: add the new tag and keep the old ones.
aws s3api put-bucket-tagging --bucket lele-shop-assets \
  --tagging 'TagSet=[{Key=project,Value=lele-shop},{Key=team,Value=catalog},{Key=environment,Value=dev}]'
aws s3api get-bucket-tagging --bucket lele-shop-assets --query "TagSet[].Key"

# A bucket without tags answers with an error, not an empty list.
aws s3api get-bucket-tagging --bucket lele-shop-logs || echo "exit code: $?"

# Find every resource of a project, whatever its type.
aws resourcegroupstaggingapi get-resources --tag-filters Key=project,Values=lele-shop \
  --query "ResourceTagMappingList[].ResourceARN"
