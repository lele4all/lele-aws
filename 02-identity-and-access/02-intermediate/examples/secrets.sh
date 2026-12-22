#!/usr/bin/env bash
# Secrets Manager and Parameter Store, side by side. Every value here is fake.
set -euo pipefail

# Secrets Manager: a versioned secret, usually a small JSON document.
aws secretsmanager create-secret --name lele-shop/dev/database \
  --secret-string '{"username":"shop","password":"fake-password-1"}' --query ARN --output text
aws secretsmanager put-secret-value --secret-id lele-shop/dev/database \
  --secret-string '{"username":"shop","password":"fake-password-2"}' --query "VersionStages" --output text
aws secretsmanager get-secret-value --secret-id lele-shop/dev/database --query SecretString --output text
aws secretsmanager get-secret-value --secret-id lele-shop/dev/database \
  --version-stage AWSPREVIOUS --query SecretString --output text

# Parameter Store: a tree of settings. String for plain values, SecureString for encrypted ones.
aws ssm put-parameter --name /lele-shop/dev/log-level --type String --value info --query Version
aws ssm put-parameter --name /lele-shop/dev/api-key --type SecureString --value fake-api-key --query Version
aws ssm get-parameters-by-path --path /lele-shop/dev \
  --query "Parameters[].[Name, Type]" --output text
aws ssm get-parameter --name /lele-shop/dev/api-key --query "Parameter.Value" --output text | cut -c 1-24
aws ssm get-parameter --name /lele-shop/dev/api-key --with-decryption --query "Parameter.Value" --output text

# Deleting a secret starts a recovery window, so a mistake can be undone.
aws secretsmanager delete-secret --secret-id lele-shop/dev/database --recovery-window-in-days 7 \
  --query Name --output text
aws secretsmanager get-secret-value --secret-id lele-shop/dev/database || echo "exit code: $?"
aws secretsmanager restore-secret --secret-id lele-shop/dev/database --query Name --output text

aws secretsmanager delete-secret --secret-id lele-shop/dev/database --force-delete-without-recovery \
  --query Name --output text
aws ssm delete-parameters --names /lele-shop/dev/log-level /lele-shop/dev/api-key --query "length(DeletedParameters)"
