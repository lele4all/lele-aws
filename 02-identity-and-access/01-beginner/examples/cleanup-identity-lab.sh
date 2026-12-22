#!/usr/bin/env bash
# Delete everything that setup-identity-lab.sh created.
set -euo pipefail

aws s3 rb s3://lele-shop-assets --force > /dev/null
for key in $(aws iam list-access-keys --user-name ana --query "AccessKeyMetadata[].AccessKeyId" --output text); do
  aws iam delete-access-key --user-name ana --access-key-id "$key"
done
for name in $(aws iam list-user-policies --user-name ana --query "PolicyNames[]" --output text); do
  aws iam delete-user-policy --user-name ana --policy-name "$name"
done
aws iam delete-user --user-name ana
echo "clean"
