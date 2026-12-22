#!/usr/bin/env bash
# Delete everything that deploy.sh created, also after a deployment that stopped halfway. Safe to run again.
set -uo pipefail
quiet() { "$@" > /dev/null 2>&1; }

for api in $(aws apigateway get-rest-apis --query "items[?name=='lele-shop-media'].id" --output text); do
  quiet aws apigateway delete-rest-api --rest-api-id "$api"
done
quiet aws s3 rb s3://lele-shop-media --force
for name in record-media list-media; do
  quiet aws lambda delete-function --function-name "lele-shop-$name"
  quiet aws logs delete-log-group --log-group-name "/aws/lambda/lele-shop-$name"
  quiet aws iam delete-role-policy --role-name "lele-shop-$name" --policy-name "$name"
  quiet aws iam delete-role --role-name "lele-shop-$name"
done
quiet aws dynamodb delete-table --table-name lele-shop-media
while quiet aws dynamodb describe-table --table-name lele-shop-media; do sleep 1; done
queue=$(aws sqs get-queue-url --queue-name lele-shop-media-failures --query QueueUrl --output text 2> /dev/null) &&
  aws sqs delete-queue --queue-url "$queue"

# Do not trust the list above: ask AWS what still has the tag.
left=$(aws resourcegroupstaggingapi get-resources --tag-filters Key=project,Values=lele-aws \
  --query "ResourceTagMappingList[].ResourceARN" --output text | tr '\t' '\n' | grep lele-shop-media)
echo "left with the tag project=lele-aws: ${left:-nothing}"
