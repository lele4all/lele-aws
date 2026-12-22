#!/usr/bin/env bash
# Check a policy document: is it valid JSON, and is it a valid IAM policy?
# Run from the repository root after: source emulator/aws-emulator.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/policies"

# Valid JSON? This checks commas and brackets only.
python3 -m json.tool read-products.json > /dev/null && echo "valid JSON"

# Read it like data: one line per statement.
python3 -c 'import json; [print(s["Sid"], s["Effect"], s["Action"], s["Resource"], sep=" | ") for s in json.load(open("read-products.json"))["Statement"]]'

# Valid policy? IAM checks the document when you create a policy from it.
aws iam create-policy --policy-name lele-read-products \
  --policy-document file://read-products.json --query Policy.Arn --output text

# Valid JSON, but not a valid policy: "Acton" is misspelled.
sed '0,/"Action"/s//"Acton"/' read-products.json > /tmp/lele-broken-policy.json
python3 -m json.tool /tmp/lele-broken-policy.json > /dev/null && echo "valid JSON"
aws iam create-policy --policy-name lele-broken \
  --policy-document file:///tmp/lele-broken-policy.json || echo "exit code: $?"

aws iam delete-policy --policy-arn arn:aws:iam::000000000000:policy/lele-read-products
