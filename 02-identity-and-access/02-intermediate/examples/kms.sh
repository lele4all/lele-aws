#!/usr/bin/env bash
# KMS: create a key, encrypt and decrypt, and see what an encryption context does.
set -euo pipefail
work=$(mktemp -d)

key_id=$(aws kms create-key --description "LeLe Shop data" --query KeyMetadata.KeyId --output text)
aws kms create-alias --alias-name alias/lele-shop --target-key-id "$key_id"
aws kms describe-key --key-id alias/lele-shop --query "KeyMetadata.[KeyState, KeySpec, KeyManager]" --output text

# Encrypt a small value. The answer is base64 text; decode it to get the binary ciphertext.
echo "card token 4242" > "$work/plain.txt"
aws kms encrypt --key-id alias/lele-shop --plaintext "fileb://$work/plain.txt" \
  --encryption-context order=1001 --query CiphertextBlob --output text | base64 --decode > "$work/cipher.bin"

# Decrypt: no key ID needed, the ciphertext names its key. The context must match.
aws kms decrypt --ciphertext-blob "fileb://$work/cipher.bin" \
  --encryption-context order=1001 --query Plaintext --output text | base64 --decode
aws kms decrypt --ciphertext-blob "fileb://$work/cipher.bin" \
  --encryption-context order=9999 || echo "exit code: $?"

# KMS encrypts at most 4,096 bytes directly. Larger data needs envelope encryption.
head -c 5000 /dev/zero > "$work/big.bin"
aws kms encrypt --key-id alias/lele-shop --plaintext "fileb://$work/big.bin" || echo "exit code: $?"

aws kms enable-key-rotation --key-id "$key_id"
aws kms get-key-rotation-status --key-id "$key_id" --query "[KeyRotationEnabled, RotationPeriodInDays]" --output text

# A key is never deleted at once: the waiting period is 7 to 30 days.
aws kms delete-alias --alias-name alias/lele-shop
aws kms schedule-key-deletion --key-id "$key_id" --pending-window-in-days 7 \
  --query "[KeyState, PendingWindowInDays]" --output text
rm -r "$work"
