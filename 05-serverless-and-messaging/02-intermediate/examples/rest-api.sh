#!/usr/bin/env bash
# Put a REST API in front of a function: resource, method, integration, permission, deployment.
# Needs setup-events-lab.sh.
set -euo pipefail
cd "$(dirname "$0")"
function=arn:aws:lambda:us-east-1:000000000000:function:lele-lab-products

bash tools/deploy_function.sh lele-lab-products products

api=$(aws apigateway create-rest-api --name lele-lab-products --endpoint-configuration types=REGIONAL --query id --output text)
root=$(aws apigateway get-resources --rest-api-id "$api" --query "items[?path=='/'].id" --output text)
products=$(aws apigateway create-resource --rest-api-id "$api" --parent-id "$root" --path-part products --query id --output text)
product=$(aws apigateway create-resource --rest-api-id "$api" --parent-id "$products" --path-part "{product_id}" \
  --query id --output text)
aws apigateway put-method --rest-api-id "$api" --resource-id "$product" --http-method GET --authorization-type NONE > /dev/null
aws apigateway put-integration --rest-api-id "$api" --resource-id "$product" --http-method GET --type AWS_PROXY \
  --integration-http-method POST \
  --uri "arn:aws:apigateway:us-east-1:lambda:path/2015-03-31/functions/$function/invocations" > /dev/null
aws apigateway get-resources --rest-api-id "$api" --query "sort_by(items, &path)[].[path, resourceMethods && 'GET']" --output text

# Without permission on the function, the API answers 500, and the test log says why.
aws apigateway test-invoke-method --rest-api-id "$api" --resource-id "$product" --http-method GET \
  --path-with-query-string /products/p01 --query "[status, body]" --output text
aws apigateway test-invoke-method --rest-api-id "$api" --resource-id "$product" --http-method GET \
  --path-with-query-string /products/p01 --query log --output text | grep "failed"

aws lambda add-permission --function-name lele-lab-products --statement-id products-api --action lambda:InvokeFunction \
  --principal apigateway.amazonaws.com \
  --source-arn "arn:aws:execute-api:us-east-1:000000000000:$api/*/GET/products/*" > /dev/null

# A deployment publishes the API under a stage. Until then, only test-invoke-method reaches it.
aws apigateway create-deployment --rest-api-id "$api" --stage-name dev > /dev/null
url="$AWS_ENDPOINT_URL/_aws/execute-api/$api/dev" # on AWS: https://$api.execute-api.us-east-1.amazonaws.com/dev
get() { curl --silent --show-error --cacert "$AWS_CA_BUNDLE" --write-out " -> %{http_code}\n" "$url$1"; }
get "/products/p01?currency=EUR"
get /products/p99
get /customers

aws apigateway delete-rest-api --rest-api-id "$api"
aws lambda delete-function --function-name lele-lab-products > /dev/null
