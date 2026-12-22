#!/usr/bin/env bash
# A role and temporary credentials: ana has no permissions, but may assume a role that has them.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/policies"

aws iam create-role --role-name lele-catalog-reader \
  --assume-role-policy-document file://trust-ana.json --query Role.Arn --output text
aws iam put-role-policy --role-name lele-catalog-reader --policy-name read-products \
  --policy-document file://read-products.json

# Ask STS for temporary credentials. The secret parts are left out of the output.
aws sts assume-role --role-arn arn:aws:iam::000000000000:role/lele-catalog-reader \
  --role-session-name ana-laptop --duration-seconds 900 --profile ana \
  --query "{Role: AssumedRoleUser.Arn, KeyId: Credentials.AccessKeyId, Expires: Credentials.Expiration}"

# In daily work a profile does it for you: the CLI calls AssumeRole and renews the credentials.
aws configure set role_arn arn:aws:iam::000000000000:role/lele-catalog-reader --profile catalog-reader
aws configure set source_profile ana --profile catalog-reader
# A new session name each run: the CLI caches the credentials, and a recreated role needs new ones.
aws configure set role_session_name "ana-$(date +%s)" --profile catalog-reader
aws sts get-caller-identity --profile catalog-reader --query Arn --output text
aws s3 cp s3://lele-shop-assets/products/p01.txt - --profile catalog-reader

# The same person without the role still has nothing.
aws s3api get-object --bucket lele-shop-assets --key products/p01.txt /dev/null --profile ana || echo "exit code: $?"

# The trust policy names ana only. Even the administrator is refused.
aws sts assume-role --role-arn arn:aws:iam::000000000000:role/lele-catalog-reader \
  --role-session-name admin || echo "exit code: $?"

aws iam delete-role-policy --role-name lele-catalog-reader --policy-name read-products
aws iam delete-role --role-name lele-catalog-reader
