#!/usr/bin/env bash
# Step 2: the function that records each upload, the queue for events that fail, and the S3 trigger.
# RETRIES=0 makes a failure visible at once. The default is what AWS does: 2 retries, after 1 and 2 minutes.
set -euo pipefail
cd "$(dirname "$0")/.."

aws sqs create-queue --queue-name lele-shop-media-failures --attributes MessageRetentionPeriod=1209600 \
  --tags project=lele-aws > /dev/null

bash deploy/create_function.sh record-media TABLE_NAME=lele-shop-media
aws lambda put-function-event-invoke-config --function-name lele-shop-record-media \
  --maximum-retry-attempts "${RETRIES:-2}" --destination-config file://policies/invoke-config.json > /dev/null

# First the permission, then the notification: S3 checks that it may call the function.
aws lambda add-permission --function-name lele-shop-record-media --statement-id media-bucket \
  --action lambda:InvokeFunction --principal s3.amazonaws.com \
  --source-arn arn:aws:s3:::lele-shop-media --source-account 000000000000 > /dev/null
aws s3api put-bucket-notification-configuration --bucket lele-shop-media \
  --notification-configuration file://policies/notification.json
echo "uploads to products/ now run lele-shop-record-media"
