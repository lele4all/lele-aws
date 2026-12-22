# Challenge — Bucket inventory

The LeLe Shop finance team found a line called "untagged" on the bill and wants to know which buckets cause it. Write an
inventory script that they can run every week.

## Requirements

Write `inventory.py` (boto3) or `inventory.sh` (AWS CLI). It must:

1. List **every** bucket in the account.
2. For each bucket, print its name, its tags as `key=value` pairs, its number of objects, and its total size in bytes.
3. Mark every bucket without a `project` tag with `MISSING project TAG`.
4. Count objects correctly for buckets with more than 1,000 objects.
5. Treat a bucket without tags as a normal case, not a failure.
6. Exit with code `1` if at least one bucket has no `project` tag, and `0` otherwise, so that CI can run it.
7. Contain no endpoint, region, or credentials.

## Test data

Start from the practice buckets, then add a large bucket:

```bash
bash 01-cloud-foundations/02-intermediate/examples/setup-shop-buckets.sh
aws s3api create-bucket --bucket lele-shop-archive
mkdir -p archive && for i in $(seq 1 1500); do echo "$i" > "archive/$i.txt"; done
aws s3 cp archive/ s3://lele-shop-archive/ --recursive --quiet
```

## Acceptance criteria

- `lele-shop-assets` shows 25 objects and its tags `project=lele-shop` and `team=catalog`.
- `lele-shop-archive` shows **1500** objects, not 1000.
- `lele-shop-logs` and `lele-shop-archive` are marked `MISSING project TAG`, and the script exits with code `1`.
- After you tag both of them with `project=lele-shop`, the script exits with code `0`.
- Any other error from AWS, such as `AccessDenied`, stops the script with a clear message and a non-zero exit code.
- `shellcheck` (for Bash) or `python -m py_compile` (for Python) reports nothing.

## Going further

- Add a `--format csv` option so finance can open the result in a spreadsheet.
- Add the `team` tag to the required keys, read from a command-line option.
- Run the same script against Moto (`source emulator/moto.sh`). Does anything change?

No solution is published for challenges. Compare your approach with others in
[Discussions](https://github.com/lele4all/lele-playground/discussions).
