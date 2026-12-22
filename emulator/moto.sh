# Point the AWS CLI and SDKs at Moto server, the fallback local emulator (ADR-0003).
# Usage: start Moto with `moto_server -p 5000` (see emulator/README.md), then in another terminal run
#   source emulator/moto.sh

# Never mix real credentials with the emulator.
unset AWS_SESSION_TOKEN AWS_PROFILE AWS_SHARED_CREDENTIALS_FILE AWS_CONFIG_FILE AWS_CA_BUNDLE

export AWS_ENDPOINT_URL=http://localhost:5000
# Moto accepts any credentials. These fake values only make the SDKs sign requests.
export AWS_ACCESS_KEY_ID=testing
export AWS_SECRET_ACCESS_KEY=testing
export AWS_EC2_METADATA_DISABLED=true
export AWS_REGION=us-east-1
export AWS_DEFAULT_REGION=us-east-1
