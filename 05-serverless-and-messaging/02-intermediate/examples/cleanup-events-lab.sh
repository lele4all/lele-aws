#!/usr/bin/env bash
# Delete what is left of the lab: the logs of its functions, and the role. Each lesson's script deletes the rest.
set -euo pipefail

for group in $(aws logs describe-log-groups --log-group-name-prefix /aws/lambda/lele-lab- \
  --query "logGroups[].logGroupName" --output text); do
  aws logs delete-log-group --log-group-name "$group"
done
aws iam delete-role-policy --role-name lele-lab-function --policy-name lab
aws iam delete-role --role-name lele-lab-function
echo "clean"
