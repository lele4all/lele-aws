#!/usr/bin/env bash
# Check that the AWS CLI and Python can reach the local emulator.
# Run from the repository root after: source emulator/aws-emulator.sh
set -euo pipefail

aws --version
python3 -c "import boto3; print('boto3', boto3.__version__)"

# Where the CLI found its settings: profile, credentials, region, and endpoint.
aws configure list

# Who am I? On the emulator, always account 000000000000.
aws sts get-caller-identity
