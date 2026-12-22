# Presigned URLs

A customer wants to download an invoice, and the bucket is private. You could send the file through your server. Or your
server can sign a permission slip for one object, valid for five minutes, and let the browser talk to S3 directly.

## Learning objectives

- Explain what a presigned URL contains, and whose permissions it uses.
- Create one for a download and one for an upload.
- Limit the damage if a URL leaks.

## Explanation

```mermaid
sequenceDiagram
  participant B as Browser
  participant S as LeLe Shop server
  participant A as S3
  B->>S: May I have invoice 01?
  S->>S: Check that it belongs to this customer
  S-->>B: Presigned URL, valid for 5 minutes
  B->>A: GET the URL (no AWS credentials)
  A->>A: Check the signature, the time, and the signer's permissions
  A-->>B: invoice 01
```

The server creates the URL **locally**: it signs the request with its own credentials and calls nobody. That has
consequences:

| Fact | Consequence |
| --- | --- |
| The URL acts with the **signer's** permissions | A role that cannot read the object can still create a URL. It fails when used |
| Whoever has the URL can use it, as often as they like, until it expires | Treat it like a password. Keep it out of logs and chats |
| It lasts at most 7 days, and never longer than the credentials that signed it | A URL signed by a role session dies with the session, often after an hour |
| It cannot be cancelled on its own | Use short times. In an emergency, remove the signer's permission |

The method, the key, and the signed headers are all part of the signature. A URL for `GET` cannot delete, and a URL for
one key cannot read another.

**The check that matters is yours.** S3 checks the signature. Only your server knows whether invoice 01 belongs to this
customer.

## Example: download

The script is [`examples/presigned-urls.sh`](examples/presigned-urls.sh). It shows the parts of a URL, one per line:

```bash
url=$(aws s3 presign s3://lele-shop-invoices/i01.txt --expires-in 60)
echo "$url" | sed 's/[?&]/\n/g'
```

```text
https://127.0.0.1:9297/lele-shop-invoices/i01.txt
X-Amz-Algorithm=AWS4-HMAC-SHA256
X-Amz-Credential=EMULATOR075333760F5B%2F20261222%2Fus-east-1%2Fs3%2Faws4_request
X-Amz-Date=20261222T181101Z
X-Amz-Expires=60
X-Amz-SignedHeaders=host
X-Amz-Signature=df9b374e25febe353a31494cc16683f71dd391d3e38e048e5f8e71e62d649557
```

The access key ID is in the URL, and that is fine: it is a name, not a secret. The secret key only produced the signature.

`curl` knows nothing about AWS. It gets the file, and then three things that must fail do fail:

```bash
curl -sS --cacert "$AWS_CA_BUNDLE" -w '\nHTTP %{http_code}\n' "$url"
```

```text
invoice 01

HTTP 200
```

| Attempt | Answer |
| --- | --- |
| The same URL with `i02.txt` instead of `i01.txt` | `SignatureDoesNotMatch`, HTTP 403 |
| A URL with `--expires-in 1`, used after 3 seconds | `AccessDenied`: `Request has expired`, HTTP 403 |
| The same URL with `DELETE` instead of `GET` (exercise 2) | `SignatureDoesNotMatch`, HTTP 403 |

`--cacert` is only there because the emulator uses its own certificate. Real AWS does not need it.

## Example: upload

For uploads, sign as much as you can. [`examples/presigned_upload.py`](examples/presigned_upload.py) fixes the key, the
content type, and the exact size:

```python
url = s3.generate_presigned_url(
    "put_object",
    Params={"Bucket": BUCKET, "Key": KEY, "ContentType": "image/jpeg", "ContentLength": len(photo)},
    ExpiresIn=300,
)
```

```bash
python3 03-storage-and-databases/02-intermediate/examples/presigned_upload.py
```

```text
as agreed:    HTTP 200
another type: HTTP 403
too big:      HTTP 403
stored:       image/jpeg 13 bytes
```

The browser tells your server the size before it asks for the URL. If you only want a maximum size, use a **presigned
POST** (`generate_presigned_post` in boto3), whose policy accepts a `content-length-range`.

A real page also needs a **CORS** configuration on the bucket, or the browser refuses to send the request from your
site's domain. `curl` and Python do not check CORS, so this example works without it.

## Common mistakes

- **Letting the browser choose the key.** It could overwrite other people's files. The server builds the key.
- **Trusting the content type.** The signature proves what the browser *said*. Check the file itself after the upload;
  topic 05 does that with a Lambda function.
- **URLs that last a week "to be safe".** Create them when the user clicks, for minutes.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--presigned-urls).

## Further reading

- [Download and upload objects with presigned URLs](https://docs.aws.amazon.com/AmazonS3/latest/userguide/using-presigned-url.html)
- [Presigned URLs in boto3](https://boto3.amazonaws.com/v1/documentation/api/latest/guide/s3-presigned-urls.html)
