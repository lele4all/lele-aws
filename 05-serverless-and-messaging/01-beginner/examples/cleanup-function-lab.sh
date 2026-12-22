#!/usr/bin/env bash
# Delete the function, its logs, and the role of this level.
set -euo pipefail

aws lambda delete-function --function-name lele-order-total > /dev/null
aws logs delete-log-group --log-group-name /aws/lambda/lele-order-total
aws iam delete-role-policy --role-name lele-function --policy-name write-logs
aws iam delete-role --role-name lele-function
echo "clean"
