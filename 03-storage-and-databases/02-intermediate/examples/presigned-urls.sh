#!/usr/bin/env bash
# Presigned URLs: give somebody without AWS credentials one object, for a short time.
set -euo pipefail
bucket=lele-shop-invoices

aws s3api create-bucket --bucket $bucket > /dev/null
echo "invoice 01" | aws s3 cp - s3://$bucket/i01.txt
echo "invoice 02" | aws s3 cp - s3://$bucket/i02.txt

# curl has no AWS credentials. --cacert is only needed for the emulator's own certificate.
get() { curl -sS --cacert "$AWS_CA_BUNDLE" -w '\nHTTP %{http_code}\n' "$1"; }

url=$(aws s3 presign s3://$bucket/i01.txt --expires-in 60)
echo "$url" | sed 's/[?&]/\n/g' | cut -c1-80
get "$url"

# The signature covers the whole request: another key needs another URL.
get "${url/i01.txt/i02.txt}" | grep -oE "<Code>[A-Za-z]+</Code>|HTTP [0-9]+"

# After the expiration time the same URL stops working.
short=$(aws s3 presign s3://$bucket/i01.txt --expires-in 1)
sleep 3
get "$short" | grep -oE "<Code>[A-Za-z]+</Code>|<Message>[^<]+</Message>|HTTP [0-9]+"

aws s3 rb s3://$bucket --force > /dev/null
