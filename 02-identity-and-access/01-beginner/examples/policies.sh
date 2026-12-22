#!/usr/bin/env bash
# Identity-based and resource-based policies, tested as the user ana.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/policies"

# A new user can do nothing.
aws s3 cp s3://lele-shop-assets/products/p01.txt - --profile ana || echo "exit code: $?"

# A managed policy, attached to a group that ana belongs to.
aws iam create-policy --policy-name lele-read-products \
  --policy-document file://read-products.json --query Policy.Arn --output text
aws iam create-group --group-name lele-catalog-team --query Group.Arn --output text
aws iam attach-group-policy --group-name lele-catalog-team \
  --policy-arn arn:aws:iam::000000000000:policy/lele-read-products
aws iam add-user-to-group --group-name lele-catalog-team --user-name ana
aws s3 cp s3://lele-shop-assets/products/p01.txt - --profile ana
aws s3 ls s3://lele-shop-assets/products/ --profile ana

# The policy covers products/ only.
aws s3api get-object --bucket lele-shop-assets --key invoices/i01.txt /dev/null --profile ana || echo "exit code: $?"

# A resource-based policy on the bucket names ana as the principal.
aws s3api put-bucket-policy --bucket lele-shop-assets --policy file://bucket-policy.json
aws s3 cp s3://lele-shop-assets/invoices/i01.txt - --profile ana

# What does ana have? Nothing directly: the permissions come from the group and from the bucket.
aws iam list-attached-user-policies --user-name ana --query "AttachedPolicies" --output json
aws iam list-attached-group-policies --group-name lele-catalog-team --query "AttachedPolicies[].PolicyName" --output text

aws s3api delete-bucket-policy --bucket lele-shop-assets
aws iam remove-user-from-group --group-name lele-catalog-team --user-name ana
aws iam detach-group-policy --group-name lele-catalog-team \
  --policy-arn arn:aws:iam::000000000000:policy/lele-read-products
aws iam delete-group --group-name lele-catalog-team
aws iam delete-policy --policy-arn arn:aws:iam::000000000000:policy/lele-read-products
