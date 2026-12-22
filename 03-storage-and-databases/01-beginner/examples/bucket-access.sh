#!/usr/bin/env bash
# Block Public Access and bucket policies: make a prefix public by mistake, and see what stops you.
set -euo pipefail
cd "$(dirname "$0")/policies"
bucket=lele-shop-media

aws s3api create-bucket --bucket $bucket > /dev/null
echo "winter sale" | aws s3 cp - s3://$bucket/banners/sale.txt

# New buckets block every kind of public access.
aws s3api get-public-access-block --bucket $bucket --query PublicAccessBlockConfiguration
aws s3api get-object --bucket $bucket --key banners/sale.txt --no-sign-request /dev/null || echo "exit code: $?"
aws s3api put-bucket-policy --bucket $bucket --policy file://public-read.json || echo "exit code: $?"

# A policy that only denies is not public, so it is accepted.
aws s3api put-bucket-policy --bucket $bucket --policy file://tls-only.json
aws s3api get-bucket-policy-status --bucket $bucket --query PolicyStatus.IsPublic

# What the block was protecting you from. Never do this in a bucket with real data.
aws s3api put-public-access-block --bucket $bucket --public-access-block-configuration \
  BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=false,RestrictPublicBuckets=false
aws s3api put-bucket-policy --bucket $bucket --policy file://public-read.json
aws s3api get-bucket-policy-status --bucket $bucket --query PolicyStatus.IsPublic
aws s3api get-object --bucket $bucket --key banners/sale.txt --no-sign-request /dev/stdout --query ContentType

# Turn the block on again: the public policy is still there, and no longer works.
aws s3api put-public-access-block --bucket $bucket --public-access-block-configuration \
  BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
aws s3api get-object --bucket $bucket --key banners/sale.txt --no-sign-request /dev/null || echo "exit code: $?"

aws s3 rb s3://$bucket --force > /dev/null
