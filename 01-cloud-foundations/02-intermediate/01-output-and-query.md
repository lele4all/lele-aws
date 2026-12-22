# CLI output formats and `--query`

Every AWS answer is JSON, and most of it is noise for the question you are asking. `--output` chooses how the CLI prints
the answer, and `--query` cuts it down to what you need, before it reaches your terminal or your script.

## Learning objectives

- Choose between `json`, `text`, `table`, and `yaml` output.
- Select, filter, project, and count with JMESPath in `--query`.
- Use `--output text` safely in shell scripts.

## Explanation

| `--output` | Best for |
| --- | --- |
| `json` (default) | Reading structure, passing to `jq` or another program |
| `text` | Shell scripts: tab-separated values, one record per line |
| `table` | Humans reading a few rows |
| `yaml` | Humans reading nested data |

`--query` takes a **JMESPath** expression, the same language boto3 paginators use:

| Expression | Meaning |
| --- | --- |
| `Buckets[].Name` | The `Name` of every element of `Buckets` |
| `Buckets[0]` | The first element |
| `Contents[0:3]` | A slice: elements 0, 1, and 2 |
| ``Contents[?Size > `10`]`` | A filter. Literal numbers go in backticks |
| `Buckets[].{Name: Name, Created: CreationDate}` | A projection into new field names |
| `length(@)`, `sort_by(Contents, &Key)` | Functions. `@` is the current value; `&` passes a field |
| `a \| b` | A pipe: apply `b` to the result of `a` |

`--query` runs **on your machine**, after the answer arrives. It saves you reading, not bandwidth. Server-side filters,
such as `--prefix` for S3 or `--filters` for EC2, make the answer itself smaller.

## Example

Create the practice buckets first; the other examples in this level use them too:

```bash
bash 01-cloud-foundations/02-intermediate/examples/setup-shop-buckets.sh
```

```text
ready: 3 buckets, 25 objects in lele-shop-assets/products/
```

The script is [`examples/output-and-query.sh`](examples/output-and-query.sh):

```bash
aws s3api list-buckets --query "Buckets[].Name"
aws s3api list-buckets --query "Buckets[].Name" --output text
aws s3api list-buckets --query "Buckets[].{Name: Name, Created: CreationDate}" --output table
```

```text
[
    "lele-shop-assets",
    "lele-shop-invoices",
    "lele-shop-logs"
]
lele-shop-assets    lele-shop-invoices    lele-shop-logs
-----------------------------------------------------
|                    ListBuckets                    |
+----------------------------+----------------------+
|           Created          |        Name          |
+----------------------------+----------------------+
|  2026-12-22T16:06:57+00:00 |  lele-shop-assets    |
|  2026-12-22T16:06:57+00:00 |  lele-shop-invoices  |
|  2026-12-22T16:06:58+00:00 |  lele-shop-logs      |
+----------------------------+----------------------+
```

`text` put all three names on one line, separated by tabs: a list of values is one record. To loop over them in Bash,
use `for name in $(aws ... --output text)` or pipe through `tr '\t' '\n'`.

Filter, project, and count:

```bash
aws s3api list-objects-v2 --bucket lele-shop-assets --prefix products/ \
  --query "Contents[?Size > \`10\`].Key | length(@)"
aws s3api list-objects-v2 --bucket lele-shop-assets --prefix products/ \
  --query "Contents[0:3].[Key, Size]" --output text
aws s3api list-objects-v2 --bucket lele-shop-assets --prefix products/ \
  --query "sort_by(Contents, &Key)[-1].Key" --output text
```

```text
25
products/p01.txt    11
products/p02.txt    11
products/p03.txt    11
products/p25.txt
```

Inside double quotes, Bash would read the backticks as a command, so they are escaped as ``\` ``. Single quotes around the
whole expression avoid that, when it contains no variables.

## Common mistakes

- **Quoting.** In JMESPath, `'text'` is a string literal and `` `10` `` is a JSON literal. Wrap the whole expression in
  double quotes and use single quotes inside: `"Regions[?RegionName=='sa-east-1']"`.
- **Case.** Field names are case-sensitive and follow the API: `Contents`, not `contents`.
- **`None` in text output.** A field that does not exist prints `None`. Check the JSON first.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--output-and-query).

## Further reading

- [Filter CLI output](https://docs.aws.amazon.com/cli/latest/userguide/cli-usage-filter.html)
- [JMESPath tutorial](https://jmespath.org/tutorial.html)
