#!/usr/bin/env bash
# Step 3: the function that lists a product's photos, and the REST API in front of it.
set -euo pipefail
cd "$(dirname "$0")/.."

bash deploy/create_function.sh list-media TABLE_NAME=lele-shop-media,BUCKET_NAME=lele-shop-media

api=$(aws apigateway create-rest-api --name lele-shop-media --endpoint-configuration types=REGIONAL \
  --tags project=lele-aws --query id --output text)
parent=$(aws apigateway get-resources --rest-api-id "$api" --query "items[?path=='/'].id" --output text)
for part in products "{product_id}" media; do
  parent=$(aws apigateway create-resource --rest-api-id "$api" --parent-id "$parent" --path-part "$part" \
    --query id --output text)
done
aws apigateway put-method --rest-api-id "$api" --resource-id "$parent" --http-method GET --authorization-type NONE > /dev/null
aws apigateway put-integration --rest-api-id "$api" --resource-id "$parent" --http-method GET \
  --type AWS_PROXY --integration-http-method POST > /dev/null --uri \
  "arn:aws:apigateway:us-east-1:lambda:path/2015-03-31/functions/arn:aws:lambda:us-east-1:000000000000:function:lele-shop-list-media/invocations"
aws lambda add-permission --function-name lele-shop-list-media --statement-id media-api \
  --action lambda:InvokeFunction --principal apigateway.amazonaws.com \
  --source-arn "arn:aws:execute-api:us-east-1:000000000000:$api/*/GET/products/*/media" > /dev/null
aws apigateway create-deployment --rest-api-id "$api" --stage-name dev > /dev/null
echo "the API answers at $(bash api_url.sh)"
