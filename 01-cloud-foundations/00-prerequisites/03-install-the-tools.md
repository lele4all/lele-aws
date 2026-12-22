# Install the AWS CLI, Python, and boto3

You need two tools: the **AWS CLI v2** to run commands, and **Python 3** with **boto3**, the AWS SDK for Python, to
write scripts. This lesson installs both and puts the Python packages in a virtual environment.

## Learning objectives

- Install the AWS CLI v2 and check its version.
- Create a Python virtual environment and install the pinned packages.
- Explain why the packages are pinned.

## Explanation

- The **AWS CLI v2** ships with its own Python inside, so its version does not depend on your system Python. Install it
  with the official installer, not with `pip install awscli` (that is the old v1).
- **boto3** is installed with `pip` into a **virtual environment** (`.venv/`), a folder that keeps this repository's
  packages away from your system. `.venv/` is in [`.gitignore`](../../.gitignore).
- [`emulator/requirements.txt`](../../emulator/requirements.txt) pins exact versions (`boto3==1.45.6`), so your output
  matches the lessons. Dependabot proposes updates every month.

## Example

Install the AWS CLI v2 on Linux or WSL2 (x86_64). On macOS and ARM, follow the
[installation guide](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html).

```bash
curl -fsSLo awscliv2.zip https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip
unzip -q awscliv2.zip
sudo ./aws/install
aws --version
```

```text
aws-cli/2.44.0 Python/3.14.10 Linux/7.0.0-1024-azure exe/x86_64.ubuntu.26
```

Any `aws-cli/2.x` works. Then, from the repository root, create the virtual environment:

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r emulator/requirements.txt
python -c "import boto3; print('boto3', boto3.__version__)"
```

```text
boto3 1.45.6
```

Activate the environment (`source .venv/bin/activate`) in every new terminal before you run a Python example.

## Common mistakes

- **`aws: command not found` after installing.** Open a new terminal, or check that `/usr/local/bin` is in `PATH`.
- **`ModuleNotFoundError: No module named 'boto3'`.** The virtual environment is not active.
- **`python3 -m venv` fails on Ubuntu.** Install the package first: `sudo apt-get install python3-venv`.

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--install-the-tools).

## Further reading

- [Install the AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
- [Python virtual environments](https://docs.python.org/3/library/venv.html)
