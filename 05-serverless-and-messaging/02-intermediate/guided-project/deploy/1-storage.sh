#!/usr/bin/env bash
# Step 1: the bucket for the photos and the table for their metadata.
set -euo pipefail

aws s3api create-bucket --bucket lele-shop-media > /dev/null
aws s3api put-public-access-block --bucket lele-shop-media --public-access-block-configuration \
  BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
aws s3api put-bucket-tagging --bucket lele-shop-media --tagging "TagSet=[{Key=project,Value=lele-aws}]"

aws dynamodb create-table --table-name lele-shop-media --billing-mode PAY_PER_REQUEST \
  --attribute-definitions AttributeName=product_id,AttributeType=S AttributeName=object_key,AttributeType=S \
  --key-schema AttributeName=product_id,KeyType=HASH AttributeName=object_key,KeyType=RANGE \
  --tags Key=project,Value=lele-aws > /dev/null
until [ "$(aws dynamodb describe-table --table-name lele-shop-media --query Table.TableStatus --output text)" = ACTIVE ]; do
  sleep 1
done
echo "created the bucket and the table lele-shop-media"
