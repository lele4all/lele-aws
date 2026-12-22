# Exercises — 02 Intermediate

One exercise per lesson. Run [`setup-role-lab.sh`](../examples/setup-role-lab.sh) again before each of the first two
exercises, and try each one before you open the solution. Run the commands from the repository root.

## Exercise 1 — Least privilege

Lesson: [Least privilege in practice](../01-least-privilege.md)

1. Give `lele-invoice-job` the policy [`invoices-2-list-and-read.json`](../examples/policies/invoices-2-list-and-read.json).
   Then list `s3://lele-shop-assets/` and `s3://lele-shop-assets/invoices/` as the job. Why does only one work?
2. The job must now copy each invoice to `archive/`. Which single permission do you add, and on which resource?
3. Prove that the job still cannot copy a product to `archive/`. Which permission is missing?

<details>
<summary>Solution</summary>

```bash
aws iam put-role-policy --role-name lele-invoice-job --policy-name invoices \
  --policy-document file://02-identity-and-access/02-intermediate/examples/policies/invoices-2-list-and-read.json
aws s3 ls s3://lele-shop-assets/ --profile invoice-job
aws s3 ls s3://lele-shop-assets/invoices/ --profile invoice-job
```

- **1.** The first one is denied: it lists with an empty prefix, and the policy has a condition on `s3:prefix`.
- **2.** `s3:PutObject` on `archive/*`. Save this as `archive.json`:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "WriteArchive",
      "Effect": "Allow",
      "Action": "s3:PutObject",
      "Resource": "arn:aws:s3:::lele-shop-assets/archive/*"
    }
  ]
}
```

```bash
aws iam put-role-policy --role-name lele-invoice-job --policy-name archive --policy-document file://archive.json
aws s3api copy-object --bucket lele-shop-assets --copy-source lele-shop-assets/invoices/i01.txt \
  --key archive/i01.txt --profile invoice-job --query CopyObjectResult.ETag
aws s3api copy-object --bucket lele-shop-assets --copy-source lele-shop-assets/products/p01.txt \
  --key archive/p01.txt --profile invoice-job
```

- **3.** `s3:GetObject` on the source. The message says `not authorized to perform: s3:GetObject on resource:
  "arn:aws:s3:::lele-shop-assets/products/p01.txt"`: a copy reads the source with the caller's permissions.

</details>

## Exercise 2 — Policy evaluation

Lesson: [How AWS decides: policy evaluation](../02-policy-evaluation.md)

1. A role has three policies. One allows `s3:*`. One allows `s3:GetObject` on `products/*`. One denies `s3:*` on
   `invoices/*`. Decide without running anything: can it read a product? Read an invoice? Create a queue?
2. Write a policy that allows all of S3, but denies any call that does not use TLS. The condition key is
   `aws:SecureTransport`.
3. Check it with `simulate-custom-policy`, once for each value of the key. Hint: `--context-entries`.

<details>
<summary>Solution</summary>

- **1.** Read a product: yes. Read an invoice: no, by the explicit deny. Create a queue: no, by the implicit deny.
- **2.** Save as `tls-only.json`:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    { "Effect": "Allow", "Action": "s3:*", "Resource": "*" },
    {
      "Effect": "Deny",
      "Action": "s3:*",
      "Resource": "*",
      "Condition": { "Bool": { "aws:SecureTransport": "false" } }
    }
  ]
}
```

```bash
for secure in true false; do
  aws iam simulate-custom-policy --policy-input-list "$(cat tls-only.json)" --action-names s3:GetObject \
    --resource-arns arn:aws:s3:::lele-shop-assets/invoices/i01.txt \
    --context-entries "ContextKeyName=aws:SecureTransport,ContextKeyValues=$secure,ContextKeyType=boolean" \
    --query "EvaluationResults[].EvalDecision" --output text
done
```

```text
allowed
explicitDeny
```

In practice this deny goes in the **bucket policy**, so that it applies to every caller.

</details>

## Exercise 3 — KMS

Lesson: [KMS and envelope encryption](../03-kms-and-envelope-encryption.md)

1. Create a key, encrypt a short file with it, and disable the key. Can you still decrypt?
2. Enable the key again and schedule its deletion. Can you decrypt during the waiting period? Then cancel the deletion.
   In which state is the key?
3. Why does a team that stores 10 TB in S3 with a KMS key not send 10 TB to KMS?

<details>
<summary>Solution</summary>

```bash
key_id=$(aws kms create-key --query KeyMetadata.KeyId --output text)
echo "secret note" > note.txt
aws kms encrypt --key-id "$key_id" --plaintext fileb://note.txt \
  --query CiphertextBlob --output text | base64 --decode > note.bin
aws kms disable-key --key-id "$key_id"
aws kms decrypt --ciphertext-blob fileb://note.bin
aws kms enable-key --key-id "$key_id"
aws kms schedule-key-deletion --key-id "$key_id" --pending-window-in-days 7 --query KeyState
aws kms decrypt --ciphertext-blob fileb://note.bin
aws kms cancel-key-deletion --key-id "$key_id"
aws kms describe-key --key-id "$key_id" --query KeyMetadata.KeyState
```

- **1.** No: `DisabledException`. Disabling is the safe way to find out whether anything still uses a key.
- **2.** No: `KMSInvalidStateException`. After you cancel, the key is `Disabled`, and you must enable it before use.
- **3.** Envelope encryption: S3 asks KMS for small data keys and encrypts the objects itself.

</details>

## Exercise 4 — Secrets and parameters

Lesson: [Secrets Manager and Parameter Store](../04-secrets-and-parameters.md)

1. Choose a service for each: a database password that must change every 30 days; the URL of the payment provider; a feature
   flag; an API token that a partner account must read.
2. Create a secret `lele-shop/dev/mail`, and let `lele-invoice-job` read **only** that secret. Prove that the job can read
   it and cannot list the other secrets.
3. A teammate stores the password in the environment variable of a container image. Name two ways it can leak.

<details>
<summary>Solution</summary>

- **1.** Secrets Manager (rotation); Parameter Store `String`; Parameter Store `String`; Secrets Manager (a resource policy
  can let the partner account in, with a customer managed KMS key).

```bash
aws secretsmanager create-secret --name lele-shop/dev/mail --secret-string '{"token":"fake-token"}' --query Name
arn=$(aws secretsmanager describe-secret --secret-id lele-shop/dev/mail --query ARN --output text)
aws iam put-role-policy --role-name lele-invoice-job --policy-name mail --policy-document \
  "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"secretsmanager:GetSecretValue\",\"Resource\":\"$arn\"}]}"
aws secretsmanager get-secret-value --secret-id lele-shop/dev/mail --profile invoice-job --query SecretString --output text
aws secretsmanager list-secrets --profile invoice-job
aws secretsmanager delete-secret --secret-id lele-shop/dev/mail --force-delete-without-recovery --query Name
```

```text
"lele-shop/dev/mail"
{"token":"fake-token"}
aws: [ERROR]: An error occurred (AccessDeniedException) when calling the ListSecrets operation: User: arn:aws:sts::000000000000:assumed-role/lele-invoice-job/invoice-job-1797961436 is not authorized to perform: secretsmanager:ListSecrets because no identity-based policy allows the secretsmanager:ListSecrets action
"lele-shop/dev/mail"
```

- **3.** Anyone who can pull the image can read it with `docker inspect`. It also shows up in crash reports and debug
  output that print the environment, and in the Dockerfile's Git history.

Finish the level with `bash 02-identity-and-access/02-intermediate/examples/cleanup-role-lab.sh`.

</details>
