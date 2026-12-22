# Exercises — 00 Prerequisites

One exercise per lesson. Try each one before you open the solution.

## Exercise 1 — What you need

Lesson: [What you need from lele-docker](../01-what-you-need.md)

1. Print the versions of Bash, Git, and Docker.
2. Clone this repository, create a branch named `my-exercises`, and check that `git status` is clean.
3. Which file in the repository stops `.venv/` from being committed? Find the line.

<details>
<summary>Solution</summary>

```bash
bash --version | head -n 1
git --version
docker version --format '{{.Server.Version}}'
git clone https://github.com/lele4all/lele-aws.git && cd lele-aws
git switch -c my-exercises
git status                              # nothing to commit, working tree clean
grep -n venv .gitignore
```

`.gitignore` lists `.venv/`. Keep your exercise work on your own branch, so that `git pull` on `main` never conflicts
with it.

</details>

## Exercise 2 — Cloud and emulators

Lesson: [The cloud, AWS, and why we start on an emulator](../02-cloud-and-emulators.md)

1. In one sentence: what changes between a call to AWS Emulator and a call to real AWS?
2. Name two things you can learn on the emulator and two you cannot.
3. A friend leaves a NAT gateway running on a real account for a month. Roughly what does it cost, before any traffic?

<details>
<summary>Solution</summary>

- **1.** Only the endpoint: the same CLI or SDK sends the same API request to `https://127.0.0.1:9297` instead of
   `amazonaws.com`.
- **2.** Can: the commands and APIs of S3, IAM, Lambda, DynamoDB, and others; error codes and validation. Cannot (fully): real
   permission evaluation in every case, real networking and latency, quotas, billing, and the console.
- **3.** About USD 33: 730 hours × USD 0.045 per hour, plus USD 0.045 for every GB it processes.

</details>

## Exercise 3 — Install the tools

Lesson: [Install the AWS CLI, Python, and boto3](../03-install-the-tools.md)

1. Check that the AWS CLI is version 2.
2. Activate the virtual environment and print the boto3 version. Does it match `emulator/requirements.txt`?
3. Deactivate the environment (`deactivate`) and try to import boto3 again. What happens, and why?

<details>
<summary>Solution</summary>

```bash
aws --version                                        # aws-cli/2.x ...
source .venv/bin/activate
python -c "import boto3; print(boto3.__version__)"   # 1.45.6
grep boto3 emulator/requirements.txt                 # boto3==1.45.6
deactivate
python3 -c "import boto3"                            # ModuleNotFoundError (unless boto3 is installed system-wide)
```

The packages live only inside `.venv/`. That keeps the lesson versions separate from anything else on your machine.

</details>

## Exercise 4 — Start the emulator

Lesson: [Install and start AWS Emulator](../04-start-the-emulator.md)

1. Start AWS Emulator, source the profile, and run `aws sts get-caller-identity`.
2. Open a **new** terminal without sourcing the profile and run the same command. What happens?
3. Create an SNS topic, stop the emulator with `Ctrl+C`, start it again, and list the topics. Where did it go?

<details>
<summary>Solution</summary>

```bash
source emulator/aws-emulator.sh
aws sts get-caller-identity --query Account --output text    # 000000000000
aws sns create-topic --name lele-test
# Ctrl+C in the emulator terminal, then: aws-emulator --telemetry off
aws sns list-topics                                           # "Topics": []
```

- **2.** Without the profile, the CLI looks for real credentials. With none configured it fails with `Unable to locate
   credentials`; with real ones, it talks to **real AWS**. This is why every lesson starts with `source`.
- **3.** The emulator keeps everything in memory, so a restart deletes every resource.

</details>

## Exercise 5 — Credentials, region, and endpoint

Lesson: [How the CLI finds credentials, region, and endpoint](../05-credentials-region-and-endpoint.md)

1. With the profile sourced, run `aws configure list`. Where does each value come from?
2. Set `AWS_REGION=ap-southeast-2` for one command and also pass `--region eu-west-1` to
   `aws ec2 describe-availability-zones`. Which region answers?
3. Create a bucket `lele-exercise-region` in `sa-east-1` and check its location. Then try the same command without
   `--create-bucket-configuration`. What does S3 answer?

<details>
<summary>Solution</summary>

```bash
aws configure list
AWS_REGION=ap-southeast-2 aws ec2 describe-availability-zones --region eu-west-1 \
  --query "AvailabilityZones[0].ZoneName" --output text      # eu-west-1a
aws s3api create-bucket --bucket lele-exercise-region --region sa-east-1 \
  --create-bucket-configuration LocationConstraint=sa-east-1
aws s3api get-bucket-location --bucket lele-exercise-region --output text   # sa-east-1
aws s3api delete-bucket --bucket lele-exercise-region
aws s3api create-bucket --bucket lele-exercise-region --region sa-east-1
```

- **1.** Keys from the emulator's credentials file (`shared-credentials-file`), region from the environment (`env`).
- **2.** `eu-west-1`: command-line options beat environment variables, which beat files. (`aws configure list` shows
  the environment and files only; it ignores `--region`.)
- **3.** `IllegalLocationConstraintException`: outside `us-east-1`, S3 wants the region in the request too.

</details>
