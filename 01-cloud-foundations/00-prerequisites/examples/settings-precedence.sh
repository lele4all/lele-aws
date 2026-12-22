#!/usr/bin/env bash
# Show where the CLI takes its region from, and which setting wins.
set -euo pipefail

# The profile sets AWS_REGION, so the CLI reports the region's source as "env".
aws configure list | grep region

# An environment variable for one command only.
AWS_REGION=sa-east-1 aws configure list | grep region

# A command-line option beats both. S3 records the region a bucket was created in.
aws s3api create-bucket --bucket lele-region-check --region eu-west-1 \
  --create-bucket-configuration LocationConstraint=eu-west-1 --query BucketArn --output text
aws s3api get-bucket-location --bucket lele-region-check --output text
aws s3api delete-bucket --bucket lele-region-check
