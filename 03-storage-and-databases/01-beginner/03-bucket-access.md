# Bucket policies and Block Public Access

Buckets that were public by mistake have leaked customer data from companies of every size. Today S3 makes that mistake
hard to make. This lesson makes it on purpose, on the emulator, so that you recognise each safety layer.

## Learning objectives

- Say what makes a bucket policy public.
- Explain the four Block Public Access settings.
- Write a bucket policy that protects data instead of opening it.

## Explanation

Access to an object goes through several checks:

```mermaid
flowchart LR
  request["Request"] --> bpa{"Block Public Access:<br/>public access?"}
  bpa -->|blocked| no["Denied"]
  bpa -->|ok| deny{"Explicit deny?"}
  deny -->|yes| no
  deny -->|no| allow{"Allowed by an identity-based<br/>or bucket policy?"}
  allow -->|no| no
  allow -->|yes| yes["Allowed"]
```

A bucket policy is a resource-based policy, as in topic 02. S3 calls it **public** when it allows access to everyone,
such as `"Principal": "*"` without a condition that narrows it to fixed values.

**Block Public Access** is a switch above the policies. It has four parts, all on for new buckets:

| Setting | Effect |
| --- | --- |
| `BlockPublicAcls` | Refuses new public ACLs |
| `IgnorePublicAcls` | Ignores public ACLs that already exist |
| `BlockPublicPolicy` | Refuses to save a public bucket policy |
| `RestrictPublicBuckets` | If the policy is public anyway, only AWS services and users of the bucket's own account get in |

**ACLs** are an older permission system, from before IAM. They are disabled on new buckets. Leave them off, and use
policies.

The same four settings exist for the whole **account**, and the strictest combination wins. Turn them on there too: then
nobody can open one bucket by mistake.

To publish images on a website, keep the bucket private and put **CloudFront** in front of it, with a bucket policy that
lets only your distribution read. To share one file, use a presigned URL (level 02).

## Example

The script is [`examples/bucket-access.sh`](examples/bucket-access.sh). `--no-sign-request` sends a request without
credentials, like a stranger's browser:

```bash
aws s3api get-public-access-block --bucket lele-shop-media --query PublicAccessBlockConfiguration
aws s3api get-object --bucket lele-shop-media --key banners/sale.txt --no-sign-request /dev/null || echo "exit code: $?"
```

```text
{
    "BlockPublicAcls": true,
    "IgnorePublicAcls": true,
    "BlockPublicPolicy": true,
    "RestrictPublicBuckets": true
}
aws: [ERROR]: An error occurred (AccessDenied) when calling the GetObject operation: Access Denied
exit code: 254
```

Try to publish the banners with [`public-read.json`](examples/policies/public-read.json):

```bash
aws s3api put-bucket-policy --bucket lele-shop-media --policy file://public-read.json || echo "exit code: $?"
```

```text
aws: [ERROR]: An error occurred (AccessDenied) when calling the PutBucketPolicy operation: User: arn:aws:iam::000000000000:user/emulator is not authorized to perform: s3:PutBucketPolicy on resource: "arn:aws:s3:::lele-shop-media" because public policies are prevented by the BlockPublicPolicy setting in S3 Block Public Access.
exit code: 254
```

Even the administrator is refused, and the message names the setting. A policy that only **denies** is welcome.
[`tls-only.json`](examples/policies/tls-only.json) refuses every request that does not use HTTPS:

```json
{
  "Effect": "Deny",
  "Principal": "*",
  "Action": "s3:*",
  "Resource": ["arn:aws:s3:::lele-shop-media", "arn:aws:s3:::lele-shop-media/*"],
  "Condition": { "Bool": { "aws:SecureTransport": "false" } }
}
```

```bash
aws s3api put-bucket-policy --bucket lele-shop-media --policy file://tls-only.json
aws s3api get-bucket-policy-status --bucket lele-shop-media --query PolicyStatus.IsPublic
```

```text
false
```

The script then turns the last two settings off, saves the public policy, and reads the object as a stranger:

```text
true
winter sale
"binary/octet-stream"
```

That is a leak. Turning the settings on again stops it at once, although the public policy is still saved:

```text
aws: [ERROR]: An error occurred (AccessDenied) when calling the GetObject operation: Access Denied
exit code: 254
```

## Common mistakes

- **Turning the block off to fix an `AccessDenied`.** The usual cause is a missing permission. Fix the policy of the
  caller.
- **A policy with only the bucket ARN, or only `/*`.** `s3:ListBucket` needs the bucket; `s3:GetObject` needs the objects.
  A deny for everything needs both.
- **Replacing a policy instead of extending it.** A bucket has one policy, and `put-bucket-policy` overwrites it. Read the
  current one first.

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--bucket-policies).

## Further reading

- [Blocking public access to your S3 storage](https://docs.aws.amazon.com/AmazonS3/latest/userguide/access-control-block-public-access.html)
- [Bucket policy examples](https://docs.aws.amazon.com/AmazonS3/latest/userguide/example-bucket-policies.html)
