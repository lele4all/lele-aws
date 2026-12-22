# Point the AWS CLI and SDKs at AWS Emulator, the default local emulator (ADR-0003).
# Usage: start the emulator with `aws-emulator`, then in another terminal run
#   source emulator/aws-emulator.sh
# The emulator writes its own credentials, config, and certificate under ~/.aws/emulator/9297/ when it starts.

# Never mix real credentials with the emulator.
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_PROFILE

export AWS_ENDPOINT_URL=https://127.0.0.1:9297
export AWS_SHARED_CREDENTIALS_FILE=~/.aws/emulator/9297/emulator_credentials
export AWS_CONFIG_FILE=~/.aws/emulator/9297/config
export AWS_CA_BUNDLE=~/.aws/emulator/9297/ca.pem
export AWS_EC2_METADATA_DISABLED=true
export AWS_DISABLE_HOST_PREFIX_INJECTION=true
export AWS_REGION=us-east-1
export AWS_DEFAULT_REGION=us-east-1
