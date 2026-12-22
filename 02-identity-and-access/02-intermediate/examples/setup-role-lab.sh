#!/usr/bin/env bash
# Create what the 02-intermediate lessons use: a bucket with products and invoices, and a role with no permissions.
# The CLI profile "invoice-job" assumes the role. It is written to the emulator's own files. Safe to run again.
set -euo pipefail
: "${AWS_CONFIG_FILE:?source emulator/aws-emulator.sh first}"
cd "$(dirname "${BASH_SOURCE[0]}")/policies"

aws s3api create-bucket --bucket lele-shop-assets > /dev/null
echo "product 01" | aws s3 cp - s3://lele-shop-assets/products/p01.txt
echo "invoice 01" | aws s3 cp - s3://lele-shop-assets/invoices/i01.txt
echo "invoice 02" | aws s3 cp - s3://lele-shop-assets/invoices/i02.txt

aws iam create-role --role-name lele-invoice-job \
  --assume-role-policy-document file://trust-operator.json > /dev/null 2>&1 || true
aws configure set role_arn arn:aws:iam::000000000000:role/lele-invoice-job --profile invoice-job
aws configure set source_profile default --profile invoice-job
# A new session name each run: the CLI caches the credentials, and a recreated role needs new ones.
aws configure set role_session_name "invoice-job-$(date +%s)" --profile invoice-job
echo "ready: bucket lele-shop-assets, role lele-invoice-job (no permissions), CLI profile invoice-job"
