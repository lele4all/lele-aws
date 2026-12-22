#!/usr/bin/env bash
# Policy evaluation: implicit deny, allow, and explicit deny. First simulated, then for real.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/policies"

# One policy that allows all of S3: S3 is allowed, everything else is implicitly denied.
aws iam simulate-custom-policy --policy-input-list "$(cat allow-all-s3.json)" \
  --action-names s3:DeleteObject dynamodb:PutItem \
  --resource-arns arn:aws:s3:::lele-shop-assets/invoices/i01.txt \
  --query "EvaluationResults[].[EvalActionName, EvalDecision]" --output text

# Add a second policy with an explicit deny: it wins, whatever else is allowed.
aws iam simulate-custom-policy \
  --policy-input-list "$(cat allow-all-s3.json)" "$(cat deny-delete-invoices.json)" \
  --action-names s3:DeleteObject s3:GetObject \
  --resource-arns arn:aws:s3:::lele-shop-assets/invoices/i01.txt \
  --query "EvaluationResults[].[EvalActionName, EvalDecision]" --output text

# For real: the same deny in the bucket policy stops even the administrator.
aws s3api put-bucket-policy --bucket lele-shop-assets --policy file://bucket-keep-invoices.json
aws s3api delete-object --bucket lele-shop-assets --key invoices/i02.txt || echo "exit code: $?"
aws s3api delete-object --bucket lele-shop-assets --key products/p01.txt && echo "product deleted"

# The administrator may still change the policy, and then delete.
aws s3api delete-bucket-policy --bucket lele-shop-assets
aws s3api delete-object --bucket lele-shop-assets --key invoices/i02.txt && echo "invoice deleted"
