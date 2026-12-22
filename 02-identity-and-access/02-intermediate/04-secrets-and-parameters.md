# Secrets Manager and Parameter Store

Database passwords and API tokens do not belong in code, in images, or in Git. AWS has two services to keep them. They look
alike, and choosing between them is a common interview question.

## Learning objectives

- Store, read, and version a secret and a parameter.
- Choose between Secrets Manager and Parameter Store.
- Read a secret from an application without leaking it.

## Explanation

| | Secrets Manager | Parameter Store (standard) |
| --- | --- | --- |
| Made for | Credentials | Configuration, and simple secrets |
| Encrypted | Always | Only the `SecureString` type |
| Rotation | Built in, on a schedule | You build it |
| Read from another account | Yes, with a resource policy | Only advanced parameters, through sharing |
| Size | 64 KB | 4 KB |
| Deleting | Recovery window of 7 to 30 days | Immediate |
| Cost on real AWS (USD) | 0.40 per secret per month, 0.05 per 10,000 calls | Free |

A good rule: **does it need rotation, or is it shared between accounts?** Use Secrets Manager. **Is it a setting** such as a
log level or a URL? Use Parameter Store. A static API token can live in either: a `SecureString` is free.

Both organize names as a path, such as `/lele-shop/dev/log-level`. Use the path to separate environments, and write policies
for `parameter/lele-shop/dev/*`.

Reading a secret in an application:

1. Give the application's **role** permission to read that one secret. No key, no password in the configuration.
2. Read it **at run time**, not at build time. A secret built into a container image stays in its layers.
3. **Cache** it for a few minutes. Every call costs money and time.
4. **Never log it**, not even while debugging.

## Example

The script is [`examples/secrets.sh`](examples/secrets.sh). Every value is fake. First Secrets Manager:

```bash
aws secretsmanager create-secret --name lele-shop/dev/database \
  --secret-string '{"username":"shop","password":"fake-password-1"}' --query ARN --output text
aws secretsmanager put-secret-value --secret-id lele-shop/dev/database \
  --secret-string '{"username":"shop","password":"fake-password-2"}' --query "VersionStages" --output text
aws secretsmanager get-secret-value --secret-id lele-shop/dev/database --query SecretString --output text
aws secretsmanager get-secret-value --secret-id lele-shop/dev/database \
  --version-stage AWSPREVIOUS --query SecretString --output text
```

```text
arn:aws:secretsmanager:us-east-1:000000000000:secret:lele-shop/dev/database-Dh6OGw
AWSCURRENT
{"username":"shop","password":"fake-password-2"}
{"username":"shop","password":"fake-password-1"}
```

The old value is still there as `AWSPREVIOUS`, which is what lets applications survive a rotation. Look at the end of the
ARN too: AWS adds six random characters. In a policy, write `secret:lele-shop/dev/database-??????` to match them.

A real value typed on the command line stays in your shell history. For real secrets, use
`--secret-string file://secret.json` and delete the file, or let rotation create a password nobody ever sees.

Now Parameter Store:

```bash
aws ssm put-parameter --name /lele-shop/dev/log-level --type String --value info --query Version
aws ssm put-parameter --name /lele-shop/dev/api-key --type SecureString --value fake-api-key --query Version
aws ssm get-parameters-by-path --path /lele-shop/dev \
  --query "Parameters[].[Name, Type]" --output text
aws ssm get-parameter --name /lele-shop/dev/api-key --query "Parameter.Value" --output text | cut -c 1-24
aws ssm get-parameter --name /lele-shop/dev/api-key --with-decryption --query "Parameter.Value" --output text
```

```text
1
1
/lele-shop/dev/api-key  SecureString
/lele-shop/dev/log-level    String
AQICAHicqieCOOvkNsSlFh4E
fake-api-key
```

Without `--with-decryption` you get the ciphertext, not an error. An application that forgets the option sends encrypted
text as its password, and the login fails for no visible reason.

A deleted secret can be restored during its recovery window:

```bash
aws secretsmanager delete-secret --secret-id lele-shop/dev/database --recovery-window-in-days 7 \
  --query Name --output text
aws secretsmanager get-secret-value --secret-id lele-shop/dev/database || echo "exit code: $?"
aws secretsmanager restore-secret --secret-id lele-shop/dev/database --query Name --output text
```

```text
lele-shop/dev/database
aws: [ERROR]: An error occurred (InvalidRequestException) when calling the GetSecretValue operation: You can't perform this operation on the secret because it was marked for deletion.
exit code: 254
lele-shop/dev/database
```

[`examples/read_secret.py`](examples/read_secret.py) reads a secret with a small cache:

```python
def get_secret(name: str) -> dict:
    global calls
    cached = _cache.get(name)
    if cached and time.monotonic() - cached[0] < TTL_SECONDS:
        return cached[1]
    calls += 1
    value = json.loads(secrets.get_secret_value(SecretId=name)["SecretString"])
    _cache[name] = (time.monotonic(), value)
    return value
```

```text
connecting as shop with a password of 13 characters
reads: 100, calls to AWS: 1
```

The cache has a price: after a rotation, the application may use the old password for up to five minutes. If a login fails,
clear the cache and read the secret again before you give up.

## Common mistakes

- **Secrets in plain environment variables of a Lambda function.** Everyone who can view its configuration can read them.
  Store the secret's **name** there instead.
- **One secret for every environment.** A leak in development then opens production.
- **Granting `secretsmanager:*`.** Applications need `secretsmanager:GetSecretValue` on one ARN.

## Exercise

Do [exercise 4](exercises/README.md#exercise-4--secrets-and-parameters).

## Further reading

- [AWS Secrets Manager best practices](https://docs.aws.amazon.com/secretsmanager/latest/userguide/best-practices.html)
- [AWS Systems Manager Parameter Store](https://docs.aws.amazon.com/systems-manager/latest/userguide/systems-manager-parameter-store.html)
- [Secrets Manager pricing](https://aws.amazon.com/secrets-manager/pricing/)
