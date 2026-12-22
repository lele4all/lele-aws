#!/usr/bin/env bash
# Create the execution role that the functions of this level share. Safe to run again.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)

aws iam create-role --role-name lele-lab-function \
  --assume-role-policy-document "file://$here/../../01-beginner/examples/policies/trust-lambda.json" > /dev/null 2>&1 || true
aws iam put-role-policy --role-name lele-lab-function --policy-name lab --policy-document "file://$here/policies/lab-function.json"
echo "ready: role lele-lab-function"
