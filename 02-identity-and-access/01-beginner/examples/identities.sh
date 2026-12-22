#!/usr/bin/env bash
# Users, groups, and roles: create one of each and compare their ARNs.
set -euo pipefail

aws iam create-user --user-name bruno --query User.Arn --output text
aws iam create-group --group-name lele-developers --query Group.Arn --output text
aws iam add-user-to-group --user-name bruno --group-name lele-developers
aws iam list-groups-for-user --user-name bruno --query "Groups[].GroupName" --output text

# A role needs a trust policy: who may use it. Here, the Lambda service.
aws iam create-role --role-name lele-thumbnailer \
  --assume-role-policy-document '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"lambda.amazonaws.com"},"Action":"sts:AssumeRole"}]}' \
  --query Role.Arn --output text

# Which identity is making these calls?
aws sts get-caller-identity --query Arn --output text
aws sts get-caller-identity --profile ana --query Arn --output text

aws iam delete-role --role-name lele-thumbnailer
aws iam remove-user-from-group --user-name bruno --group-name lele-developers
aws iam delete-group --group-name lele-developers
aws iam delete-user --user-name bruno
