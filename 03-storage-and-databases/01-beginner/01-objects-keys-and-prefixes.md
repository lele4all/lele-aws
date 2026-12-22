# Objects, keys, and prefixes

You created a bucket in topic 01. This lesson looks at what is inside: S3 looks like a file system, and is not one. The
difference explains most surprises with listing, renaming, and changing files.

## Learning objectives

- Explain what an object is made of.
- List objects by prefix, and explain where "folders" come from.
- Set metadata, and design keys that are easy to list and to protect.

## Explanation

A bucket is a flat map from a **key** to an **object**. The key `products/p01/front.jpg` is one string. The slashes mean
nothing to S3 until you ask for a list with a delimiter.

| Part of an object | Notes |
| --- | --- |
| **Key** | Up to 1,024 bytes, unique in the bucket, case-sensitive |
| **Data** | 0 bytes to 50 TB. One `PUT` takes up to 5 GB; larger objects need a multipart upload, which `aws s3 cp` does for you |
| **System metadata** | Size, ETag, last-modified date, content type, cache rules, encryption |
| **User metadata** | Your own small `name=value` pairs, sent as `x-amz-meta-*` headers |
| **Version ID** | Only with versioning, in the next lesson |

Three properties to remember:

- **Objects are replaced, not edited.** You cannot change one line of a file in S3. You upload the whole object again.
- **Reads are strongly consistent.** After a successful `PUT` or `DELETE`, the next read or list shows it.
- **Data is encrypted at rest by default**, with keys that S3 manages (SSE-S3). SSE-KMS adds the KMS controls from topic
  02.

Keys are your only index, so design them from the way you list and protect the data: `invoices/2026/12/i0001.pdf` lists
one month and lets a policy allow `invoices/*`. `i0001-2026-12.pdf` does neither.

## Example

The script is [`examples/objects-and-prefixes.sh`](examples/objects-and-prefixes.sh). It uploads four small files, then
lists them in two ways:

```bash
aws s3 sync . s3://lele-shop-media --no-progress
aws s3api list-objects-v2 --bucket lele-shop-media --prefix products/ --query "Contents[].Key"
aws s3api list-objects-v2 --bucket lele-shop-media --prefix products/ --delimiter / \
  --query "{Keys: Contents[].Key, Folders: CommonPrefixes[].Prefix}"
```

```text
[
    "products/index.txt",
    "products/p01/back.txt",
    "products/p01/front.txt",
    "products/p02/front.txt"
]
{
    "Keys": [
        "products/index.txt"
    ],
    "Folders": [
        "products/p01/",
        "products/p02/"
    ]
}
```

The first list has every key with the prefix. In the second, S3 cuts each key at the next `/` and groups the rest as
**common prefixes**. The console and `aws s3 ls` show those as folders.

Now upload one object with metadata, and read it back without downloading the data:

```bash
aws s3api put-object --bucket lele-shop-media --key products/p01/front.txt --body products/p01/front.txt \
  --content-type text/plain --cache-control "max-age=3600" --metadata photographer=ana
aws s3api head-object --bucket lele-shop-media --key products/p01/front.txt \
  --query "{Type: ContentType, Cache: CacheControl, Mine: Metadata, Bytes: ContentLength, Encryption: ServerSideEncryption}"
```

```text
{
    "Type": "text/plain",
    "Cache": "max-age=3600",
    "Mine": {
        "photographer": "ana"
    },
    "Bytes": 6,
    "Encryption": "AES256"
}
```

`AES256` is SSE-S3, although nobody asked for it. Finally, "rename" an object:

```bash
aws s3 mv s3://lele-shop-media/products/index.txt s3://lele-shop-media/products/all.txt --no-progress
```

```text
move: s3://lele-shop-media/products/index.txt to s3://lele-shop-media/products/all.txt
```

S3 has no rename. `mv` copied the object and deleted the old one. For one file that is fine. "Renaming a folder" with a
million objects is a million copies and a million deletes, and the copies are billed.

## Common mistakes

- **Wrong content type.** Without one, S3 stores `binary/octet-stream`, and browsers download the file instead of showing
  it. `aws s3 cp` guesses from the file extension; `put-object` and boto3 do not.
- **Prefixes without the last `/`.** `--prefix logs` also matches `logs-old/`.
- **Secrets or personal data in keys and metadata.** Keys appear in logs and lists. Use an ID instead of an email address.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--objects-keys-and-prefixes).

## Further reading

- [Organizing objects using prefixes](https://docs.aws.amazon.com/AmazonS3/latest/userguide/using-prefixes.html)
- [Working with object metadata](https://docs.aws.amazon.com/AmazonS3/latest/userguide/UsingMetadata.html)
