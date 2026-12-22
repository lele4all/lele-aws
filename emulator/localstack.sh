# Point the AWS CLI and SDKs at LocalStack (optional, not tested in CI; ADR-0003).
# LocalStack needs your own free account and auth token, and its free Hobby plan is for non-commercial use only.
# Usage: start LocalStack as its documentation describes, then run
#   source emulator/localstack.sh

# Never mix real credentials with the emulator.
unset AWS_SESSION_TOKEN AWS_PROFILE AWS_SHARED_CREDENTIALS_FILE AWS_CONFIG_FILE AWS_CA_BUNDLE

export AWS_ENDPOINT_URL=http://localhost:4566
# LocalStack accepts any credentials. These fake values only make the SDKs sign requests.
export AWS_ACCESS_KEY_ID=test
export AWS_SECRET_ACCESS_KEY=test
export AWS_EC2_METADATA_DISABLED=true
export AWS_REGION=us-east-1
export AWS_DEFAULT_REGION=us-east-1
