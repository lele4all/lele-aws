# KMS and envelope encryption

AWS KMS (Key Management Service) creates and guards encryption keys. The key itself never leaves KMS: you send data in, and
encrypted data comes out. That turns "who can read this data?" into a question of permissions, with a log of every use.

## Learning objectives

- Create a KMS key, and encrypt and decrypt a small value.
- Explain what an encryption context protects against.
- Explain envelope encryption and why it exists.
- Delete a key safely.

## Explanation

| Kind of key | Who manages it | Cost on real AWS |
| --- | --- | --- |
| **AWS owned** | AWS, invisible to you | Free |
| **AWS managed** (`aws/s3`, `aws/secretsmanager`) | AWS, in your account; you cannot change its policy | No monthly fee; you pay for requests |
| **Customer managed** | You: policy, rotation, deletion | USD 1.00 per month, plus requests |

You need a customer managed key when you must control who can decrypt, share encrypted data with another account, or
disable the key yourself. Otherwise the default encryption of each service is enough.

Every KMS key has a **key policy**, a resource-based policy, and it is the root of trust: without a statement there, IAM
policies alone give no access. The default key policy lets the account's IAM policies decide.

**Envelope encryption.** KMS encrypts at most 4,096 bytes per call, and sending gigabytes to it would be slow. So KMS
protects a small **data key**, and the data key encrypts the data on your side:

```mermaid
flowchart LR
  kms["KMS key<br/>never leaves KMS"] -->|"GenerateDataKey"| plain["Plain data key<br/>in memory, then forgotten"]
  kms -->|"GenerateDataKey"| enc["Encrypted data key"]
  plain -->|"AES-GCM, locally"| data["Encrypted file"]
  enc --> store["Store both together"]
  data --> store
```

To read the file, ask KMS to decrypt the data key, then decrypt the file locally. S3, EBS, RDS, and Secrets Manager all
work like this when you choose a KMS key.

The **encryption context** is a set of key-value pairs that you pass when you encrypt and must repeat exactly when you
decrypt. It is not secret, and it appears in the logs. It ties the ciphertext to its purpose, so an encrypted value copied
from order 1001 cannot be used for order 9999.

## Example

The script is [`examples/kms.sh`](examples/kms.sh). Create a key with a readable alias and encrypt a value:

```bash
key_id=$(aws kms create-key --description "LeLe Shop data" --query KeyMetadata.KeyId --output text)
aws kms create-alias --alias-name alias/lele-shop --target-key-id "$key_id"
echo "card token 4242" > plain.txt
aws kms encrypt --key-id alias/lele-shop --plaintext fileb://plain.txt \
  --encryption-context order=1001 --query CiphertextBlob --output text | base64 --decode > cipher.bin
```

`fileb://` reads the file as **binary**; use it for anything that is not text. Now decrypt it, with the right context and
with a wrong one:

```bash
aws kms decrypt --ciphertext-blob fileb://cipher.bin \
  --encryption-context order=1001 --query Plaintext --output text | base64 --decode
aws kms decrypt --ciphertext-blob fileb://cipher.bin \
  --encryption-context order=9999 || echo "exit code: $?"
```

```text
card token 4242
aws: [ERROR]: An error occurred (InvalidCiphertextException) when calling the Decrypt operation:
exit code: 254
```

The error says nothing about the context on purpose: it would help an attacker. Data above the limit is refused:

```bash
head -c 5000 /dev/zero > big.bin
aws kms encrypt --key-id alias/lele-shop --plaintext fileb://big.bin || echo "exit code: $?"
```

```text
aws: [ERROR]: An error occurred (ValidationException) when calling the Encrypt operation: 1 validation error detected: Value at 'plaintext' failed to satisfy constraint: Member must have length less than or equal to 4096
exit code: 254
```

[`examples/envelope_encryption.py`](examples/envelope_encryption.py) encrypts a 1 MB file with a data key. The core of it:

```python
data_key = kms.generate_data_key(KeyId=key_id, KeySpec="AES_256", EncryptionContext=context)
nonce = os.urandom(12)
ciphertext = AESGCM(data_key["Plaintext"]).encrypt(nonce, catalog, None)
stored = {"key": data_key["CiphertextBlob"], "nonce": nonce, "data": ciphertext}
```

```text
stored 1,000,026 bytes of data and 173 bytes of encrypted key
restored: True
tampered data rejected
```

KMS handled 173 bytes, and your computer handled the megabyte. In real projects, use the
[AWS Encryption SDK](https://docs.aws.amazon.com/encryption-sdk/latest/developer-guide/introduction.html), which does these
steps and defines a safe storage format.

Finally, rotation and deletion:

```bash
aws kms enable-key-rotation --key-id "$key_id"
aws kms get-key-rotation-status --key-id "$key_id" --query "[KeyRotationEnabled, RotationPeriodInDays]" --output text
aws kms schedule-key-deletion --key-id "$key_id" --pending-window-in-days 7 \
  --query "[KeyState, PendingWindowInDays]" --output text
```

```text
True    365
PendingDeletion 7
```

Rotation creates new key material each year and keeps the old one, so old data stays readable without any work. Deletion is
different: **when the key is gone, everything encrypted with it is lost for ever**. That is why KMS makes you wait 7 to 30
days. If you are not sure, disable the key instead.

## Common mistakes

- **Storing the plain data key next to the data.** Store only the encrypted one.
- **Reusing a nonce with the same key.** AES-GCM is then broken. Create a new random nonce for each message.
- **Believing encryption replaces permissions.** Anyone allowed to call `kms:Decrypt` on the key can read the data.

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--kms).

## Further reading

- [AWS KMS concepts](https://docs.aws.amazon.com/kms/latest/developerguide/concepts.html)
- [Encryption context](https://docs.aws.amazon.com/kms/latest/developerguide/encrypt_context.html)
- [AWS KMS pricing](https://aws.amazon.com/kms/pricing/)
