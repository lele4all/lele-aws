#!/usr/bin/env bash
# Delete the VPC that setup-shop-network.sh created, with everything in it.
set -euo pipefail
python3 "$(dirname "$0")/tools/delete_vpc.py" lele-shop
echo "clean"
