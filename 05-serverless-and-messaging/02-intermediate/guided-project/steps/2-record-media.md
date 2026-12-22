# Step 2 — Record each photo

The heart of the pipeline: S3 reports a new object, and a function writes an item to the table.

## Read the function

Open [`functions/record_media/app.py`](../functions/record_media/app.py). It is short, and four of its lines are there
because events are not as simple as they look.

| What can go wrong | What the code does |
| --- | --- |
| The key arrives URL-encoded: `front+view.png` | `unquote_plus` before anything else |
| Somebody uploads a text file and calls it `photo.png` | Reads the first 12 bytes, and looks for the signature of an image. The file name and the `Content-Type` are only claims |
| S3 delivers the same event twice | A conditional write: an event that the table already has changes nothing |
| Two uploads of the same key arrive in the wrong order | S3 gives each event a `sequencer`. The condition accepts only a higher one |

The last two are one condition:

```python
ConditionExpression="attribute_not_exists(object_key) OR sequencer < :new"
```

Sequencers are hexadecimal numbers that can differ in length. `zfill(32)` puts zeros in front, so that comparing them as
text gives the right answer.

Notice what the function does **not** do: it does not catch `InvalidUpload`. An exception is how a function tells Lambda
"this failed". Step 4 depends on it.

## Read its permissions

[`policies/record-media.json`](../policies/record-media.json) has four statements: write its own logs, **read** objects
under `products/`, **put** items into one table, and send to one queue. It cannot list the bucket, delete a photo, or
read the table. If somebody finds a hole in the function, this list is what they get.

> **Question.** The code does a conditional write. Why is `dynamodb:PutItem` enough, without `GetItem`?
>
> <details>
> <summary>Answer</summary>
>
> DynamoDB checks the condition itself, as part of the write. The function never sees the old item. That is also why it is safe with two functions at the same time: there is no moment between reading and writing.
>
> </details>

## Deploy

[`deploy/2-record-media.sh`](../deploy/2-record-media.sh) creates the failures queue, the function with its own role,
the failure destination, the permission for S3, and the notification, in this order. `RETRIES=0` is for the lab: a
failure is then visible at once and not after 3 minutes.

```bash
RETRIES=0 bash deploy/2-record-media.sh
```

```text
created the function lele-shop-record-media
uploads to products/ now run lele-shop-record-media
```

## Try it

You need a PNG image. This writes the smallest one, a single pixel:

```bash
python3 -c "
import base64, pathlib
pathlib.Path('/tmp/pixel.png').write_bytes(base64.b64decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII='))"
aws s3 cp /tmp/pixel.png "s3://lele-shop-media/products/p01/front view.png" --only-show-errors
sleep 3
aws logs filter-log-events --log-group-name /aws/lambda/lele-shop-record-media --filter-pattern message \
  --query "events[].message" --output text
aws dynamodb query --table-name lele-shop-media --key-condition-expression "product_id = :p" \
  --expression-attribute-values '{":p": {"S": "p01"}}' \
  --query "Items[].[object_key.S, content_type.S, size_bytes.N]" --output text
```

```text
{"message": "recorded", "key": "products/p01/front view.png"}
products/p01/front view.png     image/png       68
```

Now play S3, and send an event that is old. The table has a newer sequencer for this key:

```bash
aws lambda invoke --function-name lele-shop-record-media --cli-binary-format raw-in-base64-out --log-type Tail \
  --query LogResult --output text /dev/null --payload '{"Records": [{"eventTime": "2026-01-01T00:00:00Z",
    "s3": {"bucket": {"name": "lele-shop-media"},
           "object": {"key": "products/p01/front+view.png", "size": 1, "eTag": "old", "sequencer": "01"}}}]}' |
  base64 --decode | grep message
```

```text
{"message": "ignored: duplicate or older event", "key": "products/p01/front view.png"}
```

Next: [Step 3 — The API](3-media-api.md)
