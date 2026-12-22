# Your first bucket with the CLI

Amazon S3 (Simple Storage Service) stores files, called **objects**, in containers called **buckets**. It is the
service you will use most, and the simplest one to start with: create a bucket, put a file in it, read it back, and
clean up.

## Learning objectives

- Create and delete an S3 bucket.
- Upload, list, and download objects.
- Explain the difference between `aws s3` and `aws s3api`.
- Explain what a key is and why S3 has no real folders.

## Explanation

```mermaid
flowchart LR
  you["You: aws s3 cp"] --> bucket["Bucket: lele-first-bucket-example"]
  bucket --> obj["Object<br/>key: docs/welcome.txt<br/>data: 25 bytes<br/>metadata: Content-Type, ETag"]
```

- A **bucket name** is unique across every AWS account in the partition, like a domain name. Use lowercase letters,
  numbers, and hyphens, between 3 and 63 characters. `lele-first-bucket-example` works; `Lele_Shop` does not.
- An **object** is data plus metadata, stored under a **key**. `docs/welcome.txt` is one key. The `/` is just a
  character: S3 has no folders, but tools show keys with a common **prefix** as if they were folders.
- The CLI has two command groups for S3:

| Command group | What it is | When to use it |
| --- | --- | --- |
| `aws s3` | High-level commands that feel like a file system: `cp`, `ls`, `mv`, `rm`, `sync` | Moving files around |
| `aws s3api` | One command per S3 API operation: `create-bucket`, `head-object`, `put-bucket-tagging` | Everything else, and whenever you want JSON output |

## Example

Run [`examples/first-bucket.sh`](examples/first-bucket.sh) from the repository root, with the emulator profile sourced.
The commands below are the same steps; the output is what AWS Emulator returns.

Create the bucket and list your buckets:

```bash
aws s3api create-bucket --bucket lele-first-bucket-example
aws s3 ls
```

```text
{
    "Location": "/lele-first-bucket-example",
    "BucketArn": "arn:aws:s3:::lele-first-bucket-example"
}
2026-12-22 16:03:22 lele-first-bucket-example
```

In `us-east-1` you need nothing else. In any other region, S3 asks you to repeat the region in
`--create-bucket-configuration LocationConstraint=<region>`; you will see why in
[lesson 00-5](../00-prerequisites/05-credentials-region-and-endpoint.md).

Upload a file, list the bucket, and read the object's metadata without downloading it:

```bash
echo "Welcome to the LeLe Shop" > welcome.txt
aws s3 cp welcome.txt s3://lele-first-bucket-example/docs/welcome.txt
aws s3 ls s3://lele-first-bucket-example/ --recursive
aws s3api head-object --bucket lele-first-bucket-example --key docs/welcome.txt \
  --query "{Size: ContentLength, Type: ContentType, ETag: ETag}"
```

```text
upload: ./welcome.txt to s3://lele-first-bucket-example/docs/welcome.txt
2026-12-22 16:03:23         25 docs/welcome.txt
{
    "Size": 25,
    "Type": "text/plain",
    "ETag": "\"5f5f91cd809f21292221ac489257835d\""
}
```

`aws s3 cp` guessed the content type from the `.txt` extension. The ETag of a small object is the MD5 hash of its
content; you can check it with `md5sum welcome.txt`.

Download it again, then clean up:

```bash
aws s3 cp s3://lele-first-bucket-example/docs/welcome.txt downloaded.txt
cat downloaded.txt
aws s3 rm s3://lele-first-bucket-example/docs/welcome.txt
aws s3api delete-bucket --bucket lele-first-bucket-example
```

```text
download: s3://lele-first-bucket-example/docs/welcome.txt to ./downloaded.txt
Welcome to the LeLe Shop
delete: s3://lele-first-bucket-example/docs/welcome.txt
```

A bucket must be empty before you can delete it. `aws s3 rb s3://<bucket> --force` empties and deletes it in one step;
use it carefully, because there is no undo.

## Common mistakes

- **Using an underscore or capital letters in a bucket name.** S3 answers `InvalidBucketName`.
- **Picking a name someone else already owns.** On real AWS, `lele-first-bucket-example` may be taken, and you get
  `BucketAlreadyExists`. The emulator has one account, so it never happens there. On real AWS, add something unique,
  such as your account ID, to bucket names.
- **Forgetting the trailing `/` or `--recursive`.** `aws s3 ls s3://bucket` lists the top "folders" only.

## Exercise

Do [exercise 4](exercises/README.md#exercise-4--your-first-bucket).

## Further reading

- [What is Amazon S3?](https://docs.aws.amazon.com/AmazonS3/latest/userguide/Welcome.html)
- [Bucket naming rules](https://docs.aws.amazon.com/AmazonS3/latest/userguide/bucketnamingrules.html)
- [`aws s3` command reference](https://docs.aws.amazon.com/cli/latest/reference/s3/)
