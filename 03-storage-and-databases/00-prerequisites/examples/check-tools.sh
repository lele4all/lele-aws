#!/usr/bin/env bash
# Check that this topic's two services answer, and that your profile points at an emulator and not at real AWS.
set -euo pipefail

echo "endpoint: ${AWS_ENDPOINT_URL:?source emulator/aws-emulator.sh first}"
aws sts get-caller-identity --query Account --output text
echo "buckets: $(aws s3api list-buckets --query "length(Buckets)")"
echo "tables: $(aws dynamodb list-tables --query "length(TableNames)")"
python3 -c "import boto3; print('boto3', boto3.__version__)"
