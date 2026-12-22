# Local AWS emulator

Every lesson in levels `00` to `02` runs against an AWS emulator on your own computer. You use the real AWS CLI and the
real Python SDK; only the endpoint changes. No AWS account, card, or token is needed
([ADR-0003](../docs/adr/0003-learner-environment-and-local-emulators.md)).

| Emulator | Role | Profile |
| --- | --- | --- |
| [AWS Emulator](https://aws.amazon.com/blogs/aws/test-your-applications-against-aws-locally-with-aws-emulator/) | Default, tested weekly in CI | [`aws-emulator.sh`](aws-emulator.sh) |
| [Moto server](https://docs.getmoto.org/en/latest/docs/server_mode.html) | Fallback, tested weekly in CI | [`moto.sh`](moto.sh) |
| [LocalStack](https://docs.localstack.cloud/aws/licensing/) | Optional, not tested; needs your own account and token, non-commercial use only | [`localstack.sh`](localstack.sh) |

A profile is a small shell file that you `source`. It removes any real AWS credentials from your shell and sets
`AWS_ENDPOINT_URL` and related variables. To work against real AWS later, open a new terminal without a profile.

## Install the tools

You need the AWS CLI v2, Python 3, and Docker (Moto runs Lambda functions in containers). The Docker setup from
[`lele-docker`](https://github.com/lele4all/lele-docker#learning-environment) is enough.

1. Install the AWS CLI v2 with the [official installer](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html).
2. Create a Python virtual environment for the lessons, from the repository root:

    ```bash
    python3 -m venv .venv
    source .venv/bin/activate
    pip install -r emulator/requirements.txt
    ```

## Start AWS Emulator (default)

On Linux and on Windows inside WSL2 (Ubuntu), install the signed package from AWS. The
[AWS Emulator user guide](https://docs.aws.amazon.com/emulator/latest/userguide/getting-started-linux.html) shows how to
verify its signature first. On macOS, build and run the Docker image as the user guide describes (best effort).

```bash
curl -fsSLo aws-emulator.deb https://downloads.aws.com/aws-emulator/packages/aws-emulator/LTS/latest/aws-emulator_amd64.deb
sudo apt-get install -y ./aws-emulator.deb
aws-emulator --telemetry off
```

Leave it running. In a second terminal, from the repository root:

```bash
source emulator/aws-emulator.sh
aws sts get-caller-identity
```

The account is `000000000000`. The emulator keeps everything in memory: stopping it deletes every resource, which is a
quick way to start a lesson again.

## Start Moto (fallback)

Use Moto only when a lesson says so. With the virtual environment active:

```bash
moto_server -p 5000
```

In a second terminal:

```bash
source emulator/moto.sh
aws sts get-caller-identity
```

## What an emulator does not check

- **Permissions are checked, but not always as strictly as on AWS.** AWS Emulator evaluates identity-based and
  resource-based policies on each call. One known difference: a role whose trust policy names the account root can be
  assumed by any user of the account, while real AWS also requires an identity-based policy that allows it. Moto checks no
  permissions by default. Lessons write every policy as real AWS needs it and say what you would see on AWS.
- **Suspended S3 versioning.** On AWS, a write to a bucket with suspended versioning replaces the existing `null` version.
  AWS Emulator 1.0.1358 keeps both.
- **Networks move no packets.** VPCs, routes, and security groups are stored and validated, and no traffic flows through them.
  Topic 04 uses a small script to evaluate the rules instead. AWS Emulator 1.0.1358 also allows a request that a bucket
  policy denies with the `aws:SourceVpce` condition.
- **Lambda functions cannot load compiled libraries.** On AWS Emulator 1.0.1358, importing Pillow fails, although the package
  for Amazon Linux is correct. Lessons use the Python standard library and boto3 in functions. The emulator also accepts an
  execution role that does not exist, which AWS refuses.
- **One account and one region.** Cross-account and cross-region lessons are taught at level `03` on real AWS.
- **No web console.** Lessons use the CLI and the SDK. Console steps appear only in optional real-AWS sections.

## Compatibility check

[`check-compatibility.py`](check-compatibility.py) runs one small scenario for each area the lessons use, from STS to an
S3 event that triggers a Lambda function writing to DynamoDB. The `aws` workflow runs it every week on AWS Emulator and
Moto. Expected failures are listed in [`known-gaps.json`](known-gaps.json); a new failure fails the build, and a known gap
that starts passing is reported.

```bash
source emulator/aws-emulator.sh
python3 emulator/check-compatibility.py --profile aws-emulator
```

With Moto, Lambda functions run in Docker containers and reach Moto on your computer, so add
`--lambda-endpoint http://host.docker.internal:5000`.
