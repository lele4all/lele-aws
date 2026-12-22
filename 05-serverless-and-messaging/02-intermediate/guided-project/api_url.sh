#!/usr/bin/env bash
# Print the address of the media API on AWS Emulator.
# On AWS, the address would be https://<api id>.execute-api.us-east-1.amazonaws.com/dev
set -euo pipefail
api=$(aws apigateway get-rest-apis --query "items[?name=='lele-shop-media'].id" --output text)
echo "$AWS_ENDPOINT_URL/_aws/execute-api/$api/dev"
