#!/usr/bin/env bash
# Least privilege: start a role from nothing and add only what fails.
# The job lists the invoices and reads each one.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/policies"

# Round 1: no permissions. Read the action and the resource in the error.
aws s3api list-objects-v2 --bucket lele-shop-assets --prefix invoices/ \
  --query "Contents[].Key" --output text --profile invoice-job || echo "exit code: $?"

# Round 2: allow exactly that action, on that bucket, for that prefix.
aws iam put-role-policy --role-name lele-invoice-job --policy-name invoices \
  --policy-document file://invoices-1-list.json
aws s3api list-objects-v2 --bucket lele-shop-assets --prefix invoices/ \
  --query "Contents[].Key" --output text --profile invoice-job
aws s3 cp s3://lele-shop-assets/invoices/i01.txt - --profile invoice-job || echo "exit code: $?"

# Round 3: the "HeadObject" and "GetObject" operations both need s3:GetObject.
aws iam put-role-policy --role-name lele-invoice-job --policy-name invoices \
  --policy-document file://invoices-2-list-and-read.json
aws s3 cp s3://lele-shop-assets/invoices/i01.txt - --profile invoice-job

# The job works. Now prove what it can NOT do.
aws s3api get-object --bucket lele-shop-assets --key products/p01.txt /dev/null --profile invoice-job || echo "exit code: $?"
aws s3 rm s3://lele-shop-assets/invoices/i01.txt --profile invoice-job || echo "exit code: $?"
aws iam simulate-principal-policy --policy-source-arn arn:aws:iam::000000000000:role/lele-invoice-job \
  --action-names s3:GetObject s3:PutObject s3:DeleteObject \
  --resource-arns arn:aws:s3:::lele-shop-assets/invoices/i01.txt \
  --query "EvaluationResults[].[EvalActionName, EvalDecision]" --output text
