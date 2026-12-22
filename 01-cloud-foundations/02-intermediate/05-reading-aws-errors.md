# Reading AWS errors

Every failed AWS call returns an **error code**, an **HTTP status**, and a **message**. The code is what your scripts
should check; the message is for humans and can change. Learning to read errors quickly is the fastest way to fix your own
mistakes.

## Learning objectives

- Read an error from the CLI and from boto3.
- Use the CLI's exit code in scripts.
- Tell client errors from server errors, and know which ones to retry.
- Configure retries in boto3.

## Explanation

| HTTP status | Kind | Examples | Retry? |
| --- | --- | --- | --- |
| 400 | Your request is wrong | `InvalidBucketName`, `InvalidArgument`, `ValidationException` | No: fix the request |
| 403 | You may not do it | `AccessDenied`, `UnauthorizedOperation` | No: fix the permissions |
| 404 | It does not exist | `NoSuchBucket`, `NoSuchKey`, `ResourceNotFoundException` | No (or yes, right after creating it) |
| 409 | Conflict | `BucketAlreadyExists`, `BucketNotEmpty` | No |
| 429 or 400 | Too many requests | `ThrottlingException`, `SlowDown`, `TooManyRequestsException` | **Yes**, with backoff |
| 500, 503 | AWS side | `InternalError`, `ServiceUnavailable` | **Yes**, with backoff |

The CLI exits with code `0` on success, `254` when the service returned an error, `252` when the command line itself is
wrong, and `255` for other failures. The SDKs and the CLI already retry throttling and server errors a few times with
**exponential backoff** (waits that grow after each attempt).

`HEAD` requests, such as `head-bucket` and `head-object`, have no response body, so you get only the status: `404`
instead of `NoSuchBucket`.

## Example

The script is [`examples/errors.sh`](examples/errors.sh):

```bash
aws s3api head-bucket --bucket lele-shop-missing; echo "exit code: $?"
aws s3api get-object --bucket lele-shop-missing --key a.txt /dev/null; echo "exit code: $?"
aws s3api create-bucket --bucket Lele_Shop; echo "exit code: $?"
aws s3api list-objects-v2 --bucket lele-shop-assets --max-keys -1; echo "exit code: $?"
```

```text
aws: [ERROR]: An error occurred (404) when calling the HeadBucket operation: Not Found
exit code: 254
aws: [ERROR]: An error occurred (NoSuchBucket) when calling the GetObject operation: The specified bucket does not exist
exit code: 254
aws: [ERROR]: An error occurred (InvalidBucketName) when calling the CreateBucket operation: The specified bucket is not valid.
exit code: 254
aws: [ERROR]: An error occurred (InvalidArgument) when calling the ListObjectsV2 operation: Argument maxKeys must be an integer between 0 and 2147483647
exit code: 254
```

Read each line as *code*, *operation*, *message*. One surprise is not an error at all:

```bash
aws s3api create-bucket --bucket lele-shop-assets; echo "exit code: $?"
```

```text
{
    "Location": "/lele-shop-assets",
    "BucketArn": "arn:aws:s3:::lele-shop-assets"
}
exit code: 0
```

In `us-east-1`, creating a bucket **you already own** succeeds for historical reasons; in other regions it fails with
`BucketAlreadyOwnedByYou`. Do not rely on `create-bucket` to tell you whether a bucket exists: use `head-bucket`.

In Python, every service error is a `botocore.exceptions.ClientError`. [`examples/errors.py`](examples/errors.py) reads
its code and decides:

```python
s3 = boto3.client("s3", config=Config(retries={"mode": "standard", "max_attempts": 3}))


def read_object(bucket: str, key: str) -> str | None:
    try:
        return s3.get_object(Bucket=bucket, Key=key)["Body"].read().decode()
    except ClientError as error:
        code = error.response["Error"]["Code"]
        status = error.response["ResponseMetadata"]["HTTPStatusCode"]
        print(f"{bucket}/{key}: {code} (HTTP {status})")
        if code in ("NoSuchKey", "NoSuchBucket"):
            return None  # expected: the caller decides what "missing" means
        raise  # anything else is a real problem: do not hide it
```

```text
product 01

lele-shop-assets/products/missing.txt: NoSuchKey (HTTP 404)
None
lele-shop-missing/a.txt: NoSuchBucket (HTTP 404)
None
```

Catch only the codes you expect and re-raise the rest. A bare `except Exception: pass` turns an `AccessDenied` into a
silent bug.

## Debugging a call

Add `--debug` to any CLI command to see the request and the raw response, and remember the request ID
(`x-amz-request-id` for S3) if you ever open an AWS support case. `--debug` prints signed headers: never paste its output
from a real account into a public place.

When you clean up this level, run [`examples/cleanup.sh`](examples/cleanup.sh), or simply restart the emulator.

## Exercise

Do [exercise 5](exercises/README.md#exercise-5--reading-aws-errors).

## Further reading

- [Error handling in boto3](https://boto3.amazonaws.com/v1/documentation/api/latest/guide/error-handling.html)
- [Retries in boto3](https://boto3.amazonaws.com/v1/documentation/api/latest/guide/retries.html)
- [AWS CLI return codes](https://docs.aws.amazon.com/cli/latest/userguide/cli-usage-returncodes.html)
