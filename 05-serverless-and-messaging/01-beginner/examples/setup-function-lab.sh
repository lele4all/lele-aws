#!/usr/bin/env bash
# Create the execution role for the functions of this level: Lambda may assume it, and it may write logs. Safe to run again.
set -euo pipefail
cd "$(dirname "$0")/policies"

aws iam create-role --role-name lele-function \
  --assume-role-policy-document file://trust-lambda.json > /dev/null 2>&1 || true
aws iam put-role-policy --role-name lele-function --policy-name write-logs --policy-document file://write-logs.json
echo "ready: role lele-function"
