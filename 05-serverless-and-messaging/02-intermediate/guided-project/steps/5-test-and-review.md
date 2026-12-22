# Step 5 — Test and review

Before you call it done: tests that a colleague can run, a price, and an honest look at the design.

## Unit tests

The [tests](../tests) call the handlers directly. [Moto](https://docs.getmoto.org/) imitates S3 and DynamoDB inside the
test process, so they need no emulator and no network:

```bash
python3 -m pytest -q
```

```text
...............                                                          [100%]
15 passed in 1.32s
```

They check the logic: which files are refused, that the same event twice changes nothing, and that an older event does
not win. Read the names of the tests. They are the specification of the functions.

**Break one on purpose.** Change the condition in `save()` to `attribute_not_exists(object_key)`, and run the tests
again. All of them pass, and a replaced photo is never updated: the unit tests miss it. Undo the change, and write the
missing test.

<details>
<summary>Solution</summary>

```python
def test_a_replaced_photo_updates_the_item(record_media, table):
    key = "products/p01/front.png"
    record_media.handler(upload(key, PNG, sequencer="1"), None)
    record_media.handler(upload(key, PNG + b"new", sequencer="2"), None)
    assert table.scan()["Items"][0]["size_bytes"] == len(PNG + b"new")
```

</details>

## End-to-end test

Unit tests cannot see a missing permission or a wrong notification. [`end_to_end.py`](../end_to_end.py) uses only what
users have: it uploads, asks the API, and follows a link. Start from a clean deployment:

```bash
bash cleanup.sh
RETRIES=0 bash deploy.sh
python3 end_to_end.py
```

```text
ok    two uploaded photos appear in the API
ok    the link downloads the original photo
ok    a replaced photo is updated, not added
ok    another product has no photos
ok    a file that is not an image ends in the failures queue
ok    the failure says why
ok    and it is not in the API
the pipeline works
```

The pipeline is asynchronous, so the test **asks again until** the answer is there, with a limit. A fixed `sleep` would
be too short on a slow day and a waste on all others. The CI of this repository runs both kinds of tests on every
change.

## What would it cost?

A shop with 100,000 uploads of 2 MB and 5 million page views a month, in us-east-1, before free tiers:

| Part | Calculation | USD per month |
| --- | --- | --- |
| Function `record-media` | 100,000 × 0.25 s × 0.25 GB × 0.0000166667, plus requests | 0.12 |
| Function `list-media` | 5,000,000 × 0.05 s × 0.25 GB × 0.0000166667, plus requests | 2.04 |
| API Gateway, REST | 5 × 3.50 | 17.50 |
| DynamoDB, on demand | 100,000 writes and 5,000,000 small queries | 0.38 |
| S3 storage, first month | 200 GB × 0.023 | 4.60 |
| S3 requests | 100,000 uploads, and one download for each page view | 2.54 |

The API costs more than both functions together. And one thing is missing: 5 million photos of 2 MB are 10 TB that leave
AWS, at about USD 0.09 per GB. That is around **USD 900**, more than everything else together. It is why real shops put
a CDN such as CloudFront in front, and why the challenge builds thumbnails.

## Review

Answer these before you read the [engineering decisions](../engineering-decisions.md):

1. Which part would fail first with 100 times more uploads?
2. A photo is deleted from the bucket. What does the API show?
3. Who can call the API?

## Clean up

```bash
bash cleanup.sh
```

```text
left with the tag project=lele-aws: nothing
```

The last line is not a guess. The script asks AWS for everything of this project that still has the tag.

Next: the challenge [Thumbnails](../../challenges/01-thumbnails.md).
