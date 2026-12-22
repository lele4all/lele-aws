# Pagination in the CLI and in boto3

Most `list` and `describe` operations return results in **pages**: S3 returns at most 1,000 keys per call, and many
services far fewer. A script that reads only the first page works in testing and silently loses data in production.

## Learning objectives

- Explain what a page and a continuation token are.
- Tell `--page-size`, `--max-items`, and `--no-paginate` apart.
- Resume a listing with `--starting-token`.
- Use a boto3 paginator instead of a single call.

## Explanation

```mermaid
sequenceDiagram
  participant C as Client
  participant S3
  C->>S3: ListObjectsV2 MaxKeys=10
  S3-->>C: 10 keys, IsTruncated=true, NextContinuationToken=A
  C->>S3: ListObjectsV2 ContinuationToken=A
  S3-->>C: 10 keys, IsTruncated=true, NextContinuationToken=B
  C->>S3: ListObjectsV2 ContinuationToken=B
  S3-->>C: 5 keys, IsTruncated=false
```

| CLI option | What it changes |
| --- | --- |
| *(none)* | The CLI calls the API again and again until the last page, and merges the pages for you |
| `--page-size N` | How many items each API call asks for. More calls, same final result. Useful against timeouts |
| `--max-items N` | How many items you get in total. If more exist, the answer has a `NextToken` |
| `--starting-token T` | Continue from a `NextToken` |
| `--no-paginate` | Exactly one API call: you see the raw page, with the service's own token fields |

In boto3, a client method makes **one** call. A **paginator** (`s3.get_paginator("list_objects_v2")`) follows the tokens.

## Example

The CLI script is [`examples/pagination.sh`](examples/pagination.sh). Without options, the CLI reads every page:

```bash
aws s3api list-objects-v2 --bucket lele-shop-assets --prefix products/ --query "length(Contents)"
aws s3api list-objects-v2 --bucket lele-shop-assets --prefix products/ \
  --max-items 10 --query "{Keys: Contents[].Key | [0:2], Next: NextToken}"
```

```text
25
{
    "Keys": [
        "products/p01.txt",
        "products/p02.txt"
    ],
    "Next": "eyJDb250aW51YXRpb25Ub2tlbiI6IG51bGwsICJib3RvX3RydW5jYXRlX2Ftb3VudCI6IDEwfQ=="
}
```

The token is the CLI's own bookmark (base64-encoded JSON), not an S3 token. Pass it back to continue:

```bash
token=$(aws s3api list-objects-v2 --bucket lele-shop-assets --prefix products/ \
  --max-items 10 --query NextToken --output json | tr -d '"')
aws s3api list-objects-v2 --bucket lele-shop-assets --prefix products/ \
  --max-items 10 --starting-token "$token" \
  --query "{First: Contents[0].Key, Count: length(Contents), Next: NextToken}"
```

```text
{
    "First": "products/p11.txt",
    "Count": 10,
    "Next": "eyJDb250aW51YXRpb25Ub2tlbiI6IG51bGwsICJib3RvX3RydW5jYXRlX2Ftb3VudCI6IDIwfQ=="
}
```

The token is read with `--output json`, not `text`. With pagination, `--output text` applies `--query` to each page and
prints one line per page, so the variable would hold `None` followed by the token, and S3 rejects it with
`The continuation token provided is incorrect`.

`--page-size` changes the calls, not the result; `--no-paginate` shows one raw page:

```bash
aws s3api list-objects-v2 --bucket lele-shop-assets --prefix products/ \
  --page-size 5 --query "length(Contents)"
aws s3api list-objects-v2 --bucket lele-shop-assets --prefix products/ \
  --max-keys 5 --no-paginate --query "{Count: KeyCount, Truncated: IsTruncated}"
```

```text
25
{
    "Count": 5,
    "Truncated": true
}
```

In Python, [`examples/pagination.py`](examples/pagination.py) compares one call with a paginator:

```python
page = s3.list_objects_v2(Bucket="lele-shop-assets", Prefix="products/", MaxKeys=10)
print("One call:", page["KeyCount"], "keys, truncated:", page["IsTruncated"])

paginator = s3.get_paginator("list_objects_v2")
pages = paginator.paginate(Bucket="lele-shop-assets", Prefix="products/", PaginationConfig={"PageSize": 10})
sizes = [page["KeyCount"] for page in pages]
print("Paginator:", len(sizes), "pages of", sizes, "keys")

keys = list(paginator.paginate(Bucket="lele-shop-assets", Prefix="products/").search("Contents[].Key"))
print("All keys:", len(keys), "first:", keys[0], "last:", keys[-1])
```

```text
One call: 10 keys, truncated: True
Paginator: 3 pages of [10, 10, 5] keys
All keys: 25 first: products/p01.txt last: products/p25.txt
```

## Common mistakes

- **Reading only `["Contents"]` of one call** in Python. It works until the bucket has 1,001 objects.
- **Treating `--page-size` as a limit.** Use `--max-items` to limit the total.
- **Paginating by hand when a paginator exists.** Check `s3.can_paginate("list_objects_v2")`.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--pagination).

## Further reading

- [Pagination in the AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/cli-usage-pagination.html)
- [boto3 paginators](https://boto3.amazonaws.com/v1/documentation/api/latest/guide/paginators.html)
