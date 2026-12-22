#!/usr/bin/env bash
# Reading AWS errors: the error code, the message, and the CLI exit code.
set -uo pipefail

aws s3api head-bucket --bucket lele-shop-missing; echo "exit code: $?"
aws s3api get-object --bucket lele-shop-missing --key a.txt /dev/null; echo "exit code: $?"
aws s3api create-bucket --bucket Lele_Shop; echo "exit code: $?"
aws s3api create-bucket --bucket lele-shop-assets; echo "exit code: $?"
aws s3api list-objects-v2 --bucket lele-shop-assets --max-keys -1; echo "exit code: $?"
