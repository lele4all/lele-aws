# How the CLI finds credentials, region, and endpoint

Every AWS call needs three things: **credentials** to sign it, a **region** to send it to, and an **endpoint** (the URL).
The CLI and every SDK look for them in the same places, in the same order. Knowing that order is how you avoid the most
common accident in AWS: running a command against the wrong account or region.

## Learning objectives

- List the places the CLI looks for settings, and which one wins.
- Read the output of `aws configure list`.
- Override the region for one command.
- Explain what a named profile is.

## Explanation

For each setting, the first place that has a value wins:

```mermaid
flowchart LR
  a["1. Command-line option<br/>--region, --profile, --endpoint-url"] --> b["2. Environment variables<br/>AWS_REGION, AWS_ENDPOINT_URL, AWS_ACCESS_KEY_ID"]
  b --> c["3. Files<br/>~/.aws/credentials, ~/.aws/config"]
  c --> d["4. Instance or container role<br/>(only on AWS compute)"]
```

| Setting | Option | Environment variable | File |
| --- | --- | --- | --- |
| Credentials | — | `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN` | `credentials` (`AWS_SHARED_CREDENTIALS_FILE` moves it) |
| Region | `--region` | `AWS_REGION` (then `AWS_DEFAULT_REGION`) | `config`: `region = ...` |
| Endpoint | `--endpoint-url` | `AWS_ENDPOINT_URL` | `config`: `endpoint_url = ...` |
| Profile | `--profile` | `AWS_PROFILE` | `config`: `[profile NAME]` sections |

A **named profile** is a section of the config and credentials files, such as `[profile lele-sandbox]`. You will create
one for a real account at level 03. LeLe's emulator profiles use environment variables instead, so that leaving the
emulator is as simple as opening a new terminal.

## Example

The script is [`examples/settings-precedence.sh`](examples/settings-precedence.sh). First, where did each setting come
from?

```bash
aws configure list
```

```text
NAME       : VALUE                    : TYPE             : LOCATION
profile    : <not set>                : None             : None
access_key : ****************720E     : shared-credentials-file :
secret_key : ****************183A     : shared-credentials-file :
region     : us-east-1                : env              : ['AWS_REGION', 'AWS_DEFAULT_REGION']
```

The keys came from the emulator's credentials file and the region from the environment. The CLI never prints a whole key.

An environment variable set in front of a command applies to that command only:

```bash
AWS_REGION=sa-east-1 aws configure list | grep region
```

```text
region     : sa-east-1                : env              : ['AWS_REGION', 'AWS_DEFAULT_REGION']
```

A command-line option beats both. S3 remembers the region a bucket was created in:

```bash
aws s3api create-bucket --bucket lele-region-check --region eu-west-1 \
  --create-bucket-configuration LocationConstraint=eu-west-1 --query BucketArn --output text
aws s3api get-bucket-location --bucket lele-region-check --output text
aws s3api delete-bucket --bucket lele-region-check
```

```text
arn:aws:s3:::lele-region-check
eu-west-1
```

Outside `us-east-1`, S3 wants the region twice: once to pick the endpoint (`--region`) and once in the request
(`LocationConstraint`). Leave the second one out and S3 refuses with `IllegalLocationConstraintException`, on the emulator
exactly as on AWS.

## Common mistakes

- **An old `AWS_PROFILE` or `AWS_ACCESS_KEY_ID` in the shell.** It silently beats your files. The emulator profile unsets
  them; on real AWS, run `aws sts get-caller-identity` before anything destructive.
- **`AWS_DEFAULT_REGION` set to one region and `AWS_REGION` to another.** `AWS_REGION` wins. Set one only.
- **Keys in the code or in a committed file.** Settings belong in the environment or in `~/.aws/`, never in the repository.

## Exercise

Do [exercise 5](exercises/README.md#exercise-5--credentials-region-and-endpoint).

## Further reading

- [Configuration and credential file settings](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-files.html)
- [Environment variables for the AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-envvars.html)
