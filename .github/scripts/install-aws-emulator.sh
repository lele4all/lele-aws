#!/usr/bin/env bash
# Install the latest LTS AWS Emulator package, verified with the AWS publishing key, and start it with telemetry off.
# Used by the aws workflow (ADR-0003, ADR-0005).
set -euo pipefail
fingerprint=98BCF336A3BE53B734E967C52E5BF49BD940F624
base=https://downloads.aws.com/aws-emulator/packages/aws-emulator/LTS/latest
cd "${RUNNER_TEMP:-/tmp}"
curl -fsSLO "$base/aws-emulator_amd64.deb"
curl -fsSLO "$base/aws-emulator_amd64.deb.sig"
curl -fsSLo aws-publishing.asc https://downloads.aws.com/keys/gpg/current.asc
gpg --batch --import aws-publishing.asc
grep -q "fpr:::::::::${fingerprint}:" < <(gpg --batch --with-colons --fingerprint ssm-publishing@amazon.com)
gpg --batch --verify aws-emulator_amd64.deb.sig aws-emulator_amd64.deb
sudo apt-get install -y ./aws-emulator_amd64.deb > /dev/null
aws-emulator -v
EMULATOR_TELEMETRY=off nohup aws-emulator > "${RUNNER_TEMP:-/tmp}/emulator.log" 2>&1 &
for _ in $(seq 1 30); do
  test -f ~/.aws/emulator/9297/emulator_credentials && exit 0
  sleep 1
done
cat "${RUNNER_TEMP:-/tmp}/emulator.log"
exit 1
