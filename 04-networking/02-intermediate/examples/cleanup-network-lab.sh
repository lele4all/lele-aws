#!/usr/bin/env bash
# Delete the VPC lele-shop with everything that the lessons added to it.
set -euo pipefail
bash "$(dirname "$0")/../../01-beginner/examples/cleanup-shop-network.sh"
