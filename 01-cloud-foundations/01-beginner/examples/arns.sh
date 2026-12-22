#!/usr/bin/env bash
# Create three different resources and read their ARNs.
set -euo pipefail

aws sts get-caller-identity --query Arn --output text

aws sns create-topic --name lele-shop-orders --query TopicArn --output text

queue_url=$(aws sqs create-queue --queue-name lele-shop-orders --query QueueUrl --output text)
aws sqs get-queue-attributes --queue-url "$queue_url" --attribute-names QueueArn \
  --query Attributes.QueueArn --output text

aws iam create-role --role-name lele-shop-reader \
  --assume-role-policy-document '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"lambda.amazonaws.com"},"Action":"sts:AssumeRole"}]}' \
  --query Role.Arn --output text

# Clean up.
aws iam delete-role --role-name lele-shop-reader
aws sqs delete-queue --queue-url "$queue_url"
aws sns delete-topic --topic-arn "arn:aws:sns:${AWS_REGION}:000000000000:lele-shop-orders"
