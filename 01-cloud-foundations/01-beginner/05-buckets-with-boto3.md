# The same steps in Python with boto3

The CLI is perfect for exploring. Applications use an SDK. **boto3** is the AWS SDK for Python; the CLI itself is built
on the same library (botocore), so everything you learned in the last lesson carries over.

## Learning objectives

- Create a boto3 client and call S3 operations.
- Map a CLI command to the matching boto3 method.
- Explain why the code contains no endpoint, region, or credentials.

## Explanation

Every `aws s3api` command has a boto3 method with the same name in `snake_case`, and every `--option` becomes a
`PascalCase` argument:

| CLI | boto3 |
| --- | --- |
| `aws s3api create-bucket --bucket NAME` | `s3.create_bucket(Bucket="NAME")` |
| `aws s3api put-object --bucket NAME --key KEY --body FILE` | `s3.put_object(Bucket="NAME", Key="KEY", Body=data)` |
| `aws s3api list-objects-v2 --bucket NAME` | `s3.list_objects_v2(Bucket="NAME")` |
| `aws s3api delete-bucket --bucket NAME` | `s3.delete_bucket(Bucket="NAME")` |

The answer is a Python dictionary with the same fields as the CLI's JSON output.

boto3 looks for its settings in the same places as the CLI: environment variables, then the config and credentials
files. The emulator profile sets `AWS_ENDPOINT_URL`, so the same code runs on the emulator and, later, on real AWS
without a change. **Never write keys in code.** If a value must change between environments, read it from the
environment, as the example does with the bucket name.

## Example

The script is [`examples/first_bucket.py`](examples/first_bucket.py). Run it from the repository root, inside the
virtual environment from [lesson 00-3](../00-prerequisites/03-install-the-tools.md):

```python
import os

import boto3

BUCKET = os.environ.get("BUCKET", "lele-first-bucket-python")

s3 = boto3.client("s3")

s3.create_bucket(Bucket=BUCKET)
print("Buckets:", [bucket["Name"] for bucket in s3.list_buckets()["Buckets"]])

s3.put_object(Bucket=BUCKET, Key="docs/welcome.txt", Body=b"Welcome to the LeLe Shop\n")
for item in s3.list_objects_v2(Bucket=BUCKET)["Contents"]:
    print(f"{item['Key']}: {item['Size']} bytes")

body = s3.get_object(Bucket=BUCKET, Key="docs/welcome.txt")["Body"].read()
print("Downloaded:", body.decode().strip())

s3.delete_object(Bucket=BUCKET, Key="docs/welcome.txt")
s3.delete_bucket(Bucket=BUCKET)
print("Deleted", BUCKET)
```

```bash
python 01-cloud-foundations/01-beginner/examples/first_bucket.py
```

```text
Buckets: ['lele-first-bucket-python']
docs/welcome.txt: 25 bytes
Downloaded: Welcome to the LeLe Shop
Deleted lele-first-bucket-python
```

Two details:

- `get_object` returns the content as a **stream** in `["Body"]`. Call `.read()` once; a second call returns nothing.
- `boto3.client("s3")` is a **client**: one method per API operation, plain dictionaries back. boto3 also has
  **resources** (`boto3.resource("s3")`), an older object-style interface that AWS no longer adds features to. LeLe
  lessons use clients only.

If a call fails, boto3 raises `botocore.exceptions.ClientError`. Reading it properly is
[lesson 02-5](../02-intermediate/05-reading-aws-errors.md).

## Exercise

Do [exercise 5](exercises/README.md#exercise-5--buckets-with-boto3).

## Further reading

- [boto3 quickstart](https://boto3.amazonaws.com/v1/documentation/api/latest/guide/quickstart.html)
- [boto3 S3 client reference](https://boto3.amazonaws.com/v1/documentation/api/latest/reference/services/s3.html)
