#!/usr/bin/env bash
# Create the VPC lele-shop for level 02: the same network as in 01-beginner. Safe to run again.
set -euo pipefail
bash "$(dirname "$0")/../../01-beginner/examples/setup-shop-network.sh"
