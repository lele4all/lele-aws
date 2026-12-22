#!/usr/bin/env bash
# Run a function for each new photo in a bucket. Needs setup-events-lab.sh.
set -euo pipefail
cd "$(dirname "$0")"
bucket=lele-lab-uploads
function=arn:aws:lambda:us-east-1:000000000000:function:lele-lab-photo

bash tools/deploy_function.sh lele-lab-photo photo
aws s3api create-bucket --bucket $bucket > /dev/null

# S3 tests the destination when you save the configuration. Without permission on the function, it refuses.
aws s3api put-bucket-notification-configuration --bucket $bucket \
  --notification-configuration file://policies/photo-notification.json || echo "exit code: $?"

aws lambda add-permission --function-name lele-lab-photo --statement-id uploads-bucket --action lambda:InvokeFunction \
  --principal s3.amazonaws.com --source-arn arn:aws:s3:::$bucket --source-account 000000000000 > /dev/null
aws s3api put-bucket-notification-configuration --bucket $bucket \
  --notification-configuration file://policies/photo-notification.json
aws lambda get-policy --function-name $function --query Policy --output text | python3 -m json.tool

echo "photo" | aws s3 cp - "s3://$bucket/products/p01/front view.png"
echo "notes" | aws s3 cp - s3://$bucket/products/p01/notes.txt
sleep 4
aws logs filter-log-events --log-group-name /aws/lambda/lele-lab-photo --filter-pattern ObjectCreated \
  --query "events[].message" --output text

aws s3 rb s3://$bucket --force > /dev/null
aws lambda delete-function --function-name lele-lab-photo > /dev/null
