#!/usr/bin/env bash
# The life of an access key: find it, see when it was used, switch it off, delete it.
set -euo pipefail

aws sts get-caller-identity --profile ana --query Arn --output text
aws iam list-access-keys --user-name ana --query "AccessKeyMetadata[].[Status, CreateDate]" --output text
key_id=$(aws iam list-access-keys --user-name ana --query "AccessKeyMetadata[0].AccessKeyId" --output text)
aws iam get-access-key-last-used --access-key-id "$key_id" --query "AccessKeyLastUsed.[ServiceName, Region]" --output text

# First response to a leaked key: make it inactive. It stops working at once and can be undone.
aws iam update-access-key --user-name ana --access-key-id "$key_id" --status Inactive
aws sts get-caller-identity --profile ana || echo "exit code: $?"

# Not leaked after all? Switch it back on. Leaked? Delete it instead: that cannot be undone.
aws iam update-access-key --user-name ana --access-key-id "$key_id" --status Active
aws sts get-caller-identity --profile ana --query Arn --output text
