# Install and start AWS Emulator

[AWS Emulator](https://aws.amazon.com/blogs/aws/test-your-applications-against-aws-locally-with-aws-emulator/) is the
official local emulator from AWS: free, no account, and released under CC0. It is the default for every LeLe lesson in
levels 00 to 02 ([ADR-0003](../../docs/adr/0003-learner-environment-and-local-emulators.md)).

## Learning objectives

- Install AWS Emulator and verify the package before installing it.
- Start the emulator with telemetry off.
- Source the emulator profile and make your first call.

## Explanation

```mermaid
sequenceDiagram
  participant T1 as Terminal 1
  participant E as AWS Emulator :9297
  participant T2 as Terminal 2
  T1->>E: aws-emulator --telemetry off
  E-->>E: writes credentials, config, ca.pem under ~/.aws/emulator/9297/
  T2->>T2: source emulator/aws-emulator.sh
  T2->>E: aws sts get-caller-identity (HTTPS, signed with emulator keys)
  E-->>T2: Account 000000000000
```

- The emulator listens on `https://127.0.0.1:9297` with a self-signed certificate. When it starts, it writes its own
  access keys, a config file, and the certificate (`ca.pem`) under `~/.aws/emulator/9297/`.
- The profile [`emulator/aws-emulator.sh`](../../emulator/aws-emulator.sh) is a shell file you `source`. It first
  **unsets any real AWS credentials** in your shell, then points the CLI and SDKs at the emulator's endpoint, files, and
  certificate. Nothing in your normal `~/.aws/` is changed.
- **Telemetry** is on by default. LeLe always starts the emulator with `--telemetry off` (or `EMULATOR_TELEMETRY=off`).
- Everything lives **in memory**. Stopping the emulator (`Ctrl+C`) deletes every resource.

## Example

On Linux or WSL2 (Ubuntu, x86_64), download the package and its signature, check the signature, and install. The
[user guide](https://docs.aws.amazon.com/emulator/latest/userguide/getting-started-linux.html) lists the current AWS
public key; the fingerprint below is the one CI checks.

```bash
base=https://downloads.aws.com/aws-emulator/packages/aws-emulator/LTS/latest
curl -fsSLO "$base/aws-emulator_amd64.deb"
curl -fsSLO "$base/aws-emulator_amd64.deb.sig"
# Import the AWS Emulator public key from the user guide into GnuPG first, then:
gpg --verify aws-emulator_amd64.deb.sig aws-emulator_amd64.deb
sudo apt-get install -y ./aws-emulator_amd64.deb
```

`gpg --verify` must print `Good signature` and the fingerprint `98BC F336 A3BE 53B7 34E9 67C5 2E5B F49B D940 F624`. If
it does not, delete the file and stop. On macOS, build and run the Docker image as the user guide describes (best effort).

Start it in a first terminal and leave it running:

```bash
aws-emulator --telemetry off
```

In a second terminal, from the repository root:

```bash
source .venv/bin/activate
source emulator/aws-emulator.sh
bash 01-cloud-foundations/00-prerequisites/examples/check-setup.sh
```

The script is [`examples/check-setup.sh`](examples/check-setup.sh). Its last command asks "who am I?":

```text
{
    "UserId": "AIDAH5I7GEMO7ADXNFAZU",
    "Account": "000000000000",
    "Arn": "arn:aws:iam::000000000000:user/emulator"
}
```

Account `000000000000` means you are on the emulator. If you ever see a real 12-digit account here while doing a level
00–02 lesson, stop: your shell is talking to real AWS.

## If AWS Emulator does not work for you

Use the Moto fallback described in [emulator/README.md](../../emulator/README.md#start-moto-fallback): `moto_server -p 5000`
and `source emulator/moto.sh`. Every example in levels 00–02 is tested on AWS Emulator; Moto's known differences are in
[`known-gaps.json`](../../emulator/known-gaps.json).

## Exercise

Do [exercise 4](exercises/README.md#exercise-4--start-the-emulator).

## Further reading

- [AWS Emulator user guide](https://docs.aws.amazon.com/emulator/latest/userguide/what-is.html)
- [emulator/README.md](../../emulator/README.md)
