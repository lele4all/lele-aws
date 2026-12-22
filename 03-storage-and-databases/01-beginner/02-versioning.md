# Versioning and deleting safely

S3 stores your data very reliably, and that does not protect it from you: by default, an overwrite or a delete is final.
**Versioning** keeps the old copies.

## Learning objectives

- Turn versioning on, and list the versions of an object.
- Restore an overwritten object and a deleted one.
- Explain what a delete marker is, and what versioning costs.

## Explanation

A bucket is in one of three states: **never versioned**, **enabled**, or **suspended**. Once enabled, it can be suspended
but never goes back to the first state.

With versioning enabled, each write adds a version, and a delete adds a **delete marker**: a version with no data that
hides the ones below.

```mermaid
flowchart TB
  subgraph after["After a delete"]
    direction TB
    m["Delete marker (latest)"] --- v3["Version 3: 10.00, restored"] --- v2["Version 2: 0.10, a mistake"] --- v1["Version 1: 10.00"]
  end
```

| Operation | Without a version ID | With a version ID |
| --- | --- | --- |
| Get | The latest version, or 404 if that is a delete marker | Exactly that version |
| Delete | Adds a delete marker. Nothing is lost | Removes that version **for good** |

Two different permissions guard this: `s3:DeleteObject` and `s3:DeleteObjectVersion`. Most applications need the first and
should never have the second.

Every version is billed as a full object. A 1 GB file uploaded daily is 30 GB after a month. Level 02 cleans up old
versions with lifecycle rules.

## Example

The script is [`examples/versioning.sh`](examples/versioning.sh). A price list is uploaded, then overwritten with a wrong
price:

```bash
aws s3api put-bucket-versioning --bucket lele-shop-media --versioning-configuration Status=Enabled
echo "p01,10.00" | aws s3 cp - s3://lele-shop-media/prices/current.csv
echo "p01,0.10" | aws s3 cp - s3://lele-shop-media/prices/current.csv
aws s3api list-object-versions --bucket lele-shop-media --prefix prices/current.csv \
  --query "Versions[].[IsLatest, Size, VersionId]" --output text
```

```text
True    9    Sc0J1Pk4wek47VTocQhASNuEhAUt6dVz
False   10   G2djHAlkbcfVEKcrfkBBIXDnVRgcYKAV
```

**Restore** by copying the old version on top. The history keeps growing, and the mistake stays visible:

```bash
aws s3api copy-object --bucket lele-shop-media --key prices/current.csv \
  --copy-source "lele-shop-media/prices/current.csv?versionId=G2djHAlkbcfVEKcrfkBBIXDnVRgcYKAV"
aws s3 cp s3://lele-shop-media/prices/current.csv -
```

```text
p01,10.00
```

**Delete** it, and look at what is left:

```bash
aws s3api delete-object --bucket lele-shop-media --key prices/current.csv --query DeleteMarker
aws s3 cp s3://lele-shop-media/prices/current.csv - || echo "exit code: $?"
aws s3api list-object-versions --bucket lele-shop-media --prefix prices/current.csv \
  --query "{Versions: length(Versions), DeleteMarkers: length(DeleteMarkers)}"
```

```text
true
download failed: s3://lele-shop-media/prices/current.csv to - An error occurred (404) when calling the HeadObject operation: Not Found
exit code: 1
{
    "Versions": 3,
    "DeleteMarkers": 1
}
```

The object looks gone, and all three versions are there. **Undelete** by deleting the marker itself:

```bash
marker=$(aws s3api list-object-versions --bucket lele-shop-media --prefix prices/current.csv \
  --query "DeleteMarkers[0].VersionId" --output text)
aws s3api delete-object --bucket lele-shop-media --key prices/current.csv --version-id "$marker"
aws s3 cp s3://lele-shop-media/prices/current.csv -
```

```text
p01,10.00
```

One consequence surprises people. `aws s3 rb --force` deletes current objects only, so it fails on a versioned bucket:

```text
remove_bucket failed: s3://lele-shop-media An error occurred (BucketNotEmpty) when calling the DeleteBucket operation: The bucket you tried to delete is not empty. You must delete all versions in the bucket.
```

The script ends with a small Python tool, [`examples/tools/empty_bucket.py`](examples/tools/empty_bucket.py), that
deletes every version and marker. Read it before you use it: it is the one command in this lesson that cannot be undone.

## Common mistakes

- **Thinking versioning is a backup.** Somebody with `s3:DeleteObjectVersion`, or a lost account, still loses everything.
  Important data also needs a copy in another account, or S3 Object Lock.
- **Turning it on after the accident.** Versions exist only from that moment on.
- **Forgetting the bill.** Turn on versioning and a lifecycle rule for old versions together.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--versioning).

## Further reading

- [How S3 Versioning works](https://docs.aws.amazon.com/AmazonS3/latest/userguide/versioning-workflows.html)
- [Working with delete markers](https://docs.aws.amazon.com/AmazonS3/latest/userguide/DeleteMarker.html)
