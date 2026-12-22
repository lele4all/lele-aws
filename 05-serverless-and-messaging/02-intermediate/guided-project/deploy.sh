#!/usr/bin/env bash
# Create the whole media pipeline. It does not update an existing one: run cleanup.sh first.
set -euo pipefail
cd "$(dirname "$0")"
if aws s3api head-bucket --bucket lele-shop-media > /dev/null 2>&1; then
  echo "the bucket lele-shop-media exists already: run cleanup.sh first" >&2
  exit 1
fi
for step in deploy/[0-9]-*.sh; do
  bash "$step"
done
