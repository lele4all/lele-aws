#!/usr/bin/env bash
# Storage classes and lifecycle rules: write the rules, read them back, and ask which one applies to an object.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
bucket=lele-shop-archive

aws s3api create-bucket --bucket $bucket > /dev/null
aws s3api put-bucket-versioning --bucket $bucket --versioning-configuration Status=Enabled
aws s3api put-bucket-lifecycle-configuration --bucket $bucket \
  --lifecycle-configuration "file://$here/lifecycle.json" > /dev/null
aws s3api get-bucket-lifecycle-configuration --bucket $bucket \
  --query "Rules[].[ID, Filter.Prefix, Expiration.Days]" --output text

# S3 tells you when an object will expire, and which rule decided it.
echo "export" | aws s3 cp - s3://$bucket/exports/orders.csv
aws s3api head-object --bucket $bucket --key exports/orders.csv --query Expiration --output text

# You can also choose the class at upload time. STANDARD is the default and is not shown.
echo "invoice" | aws s3 cp - s3://$bucket/invoices/i01.txt --storage-class STANDARD_IA
aws s3api head-object --bucket $bucket --key invoices/i01.txt --query StorageClass --output text

# A class that does not exist is refused, so check the names in a test and not in production.
aws s3api put-object --bucket $bucket --key invoices/i02.txt --storage-class COLD || echo "exit code: $?"

python3 "$here/../../01-beginner/examples/tools/empty_bucket.py" $bucket
