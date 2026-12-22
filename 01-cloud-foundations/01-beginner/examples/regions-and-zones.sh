#!/usr/bin/env bash
# List regions and the Availability Zones of the current region.
set -euo pipefail

aws ec2 describe-regions --query "Regions[].RegionName" --output text | tr '\t' '\n' | sort | head -n 5
aws ec2 describe-regions --query "length(Regions)"
aws ec2 describe-availability-zones \
  --query "AvailabilityZones[].[ZoneName, ZoneId, State]" --output table
