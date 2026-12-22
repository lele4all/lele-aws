#!/usr/bin/env bash
# Delete everything that setup-role-lab.sh created.
set -euo pipefail

aws s3api delete-bucket-policy --bucket lele-shop-assets
aws s3 rb s3://lele-shop-assets --force > /dev/null
for name in $(aws iam list-role-policies --role-name lele-invoice-job --query "PolicyNames[]" --output text); do
  aws iam delete-role-policy --role-name lele-invoice-job --policy-name "$name"
done
aws iam delete-role --role-name lele-invoice-job
echo "clean"
