#!/usr/bin/env bash
# Create what the 01-beginner lessons use: one bucket and one user, ana, who starts with no permissions.
# The CLI profile "ana" is written to the emulator's own files, never to ~/.aws/credentials. Safe to run again.
set -euo pipefail
: "${AWS_SHARED_CREDENTIALS_FILE:?source emulator/aws-emulator.sh first}"

aws s3api create-bucket --bucket lele-shop-assets > /dev/null
echo "product 01" | aws s3 cp - s3://lele-shop-assets/products/p01.txt
echo "invoice 01" | aws s3 cp - s3://lele-shop-assets/invoices/i01.txt

aws iam create-user --user-name ana > /dev/null 2>&1 || true
for old in $(aws iam list-access-keys --user-name ana --query "AccessKeyMetadata[].AccessKeyId" --output text); do
  aws iam delete-access-key --user-name ana --access-key-id "$old"
done
read -r key_id secret < <(aws iam create-access-key --user-name ana \
  --query "AccessKey.[AccessKeyId, SecretAccessKey]" --output text)
aws configure set aws_access_key_id "$key_id" --profile ana
aws configure set aws_secret_access_key "$secret" --profile ana
echo "ready: bucket lele-shop-assets, user ana (no permissions), CLI profile ana"
