# Challenge — Thumbnails

The product page loads slowly, because it shows photos of 4 MB in a space of 128 pixels. Add thumbnails to the media
pipeline, without changing how photos are uploaded.

## The situation

The [guided project](../guided-project/README.md) is deployed. A second function should create the thumbnail. Your first
idea is a second S3 notification for `products/`. Try it. S3 answers:

```text
aws: [ERROR]: An error occurred (InvalidArgument) when calling the PutBucketNotificationConfiguration operation: Configuration is ambiguously defined. Cannot have overlapping suffixes in two rules if the prefixes are overlapping for the same event type.
```

So the first function must tell others what happened. It publishes an event, and it does not know who listens.

```mermaid
flowchart LR
  s3[("Bucket<br/>products/")] --> record["lele-shop-record-media"]
  record --> table[("Table")]
  record -->|ProductMediaAdded| topic(["Topic<br/>lele-shop-media-events"])
  topic --> thumb["lele-shop-thumbnail"]
  thumb -->|"thumbnails/"| s3b[("Same bucket")]
```

## Requirements

1. An SNS topic named `lele-shop-media-events`.
2. `lele-shop-record-media` publishes one message after it recorded a photo. The message is JSON with at least
   `"type": "ProductMediaAdded"`, `product_id`, and `object_key` (decoded).
3. A duplicate S3 event publishes nothing.
4. A function named `lele-shop-thumbnail` reacts to the topic, and writes `thumbnails/<product_id>/<file name>` to the
   same bucket. The longer side has 128 pixels.
5. Each function keeps its own role, without `*` as a resource and without wildcards in actions.
6. Events that `lele-shop-thumbnail` cannot process are kept.

You do not write image code. [`thumbnail.py`](thumbnails/thumbnail.py) has `make_thumbnail(png: bytes) -> bytes`. Put it
into the ZIP file next to your `app.py`. It only reads PNG images, so decide what to do with the others.

> A real service would use the library Pillow. It contains compiled code, and AWS Emulator 1.0.1358 cannot import it: the function fails with `cannot import name '_imaging' from 'PIL'`.

## Check your solution

Deploy the project with `RETRIES=0`, add your changes, and run from the repository root:

```bash
python3 05-serverless-and-messaging/02-intermediate/challenges/thumbnails/check_thumbnails.py
```

It uploads photos of a test product, listens to your topic, and deletes everything that it created.

## Acceptance criteria

- The checker prints `all checks passed`, twice in a row.
- [`end_to_end.py`](../guided-project/end_to_end.py) still passes.
- You added a unit test that proves requirement 3.
- You can answer:
  - Recording the photo works, and publishing fails. What is in the table, and what happens at the retry? Does the
    thumbnail ever appear?
  - Why does the new function not trigger itself, although it writes to the same bucket?
  - When would you put an SQS queue between the topic and the function?

## Cleanup

The project's `cleanup.sh` does not know your new resources. Delete the function, its role, its logs, and the topic
yourself, or restart the emulator.

## Going further

- Repair the first question above. Two ideas: publish also when the item exists already, or publish from a DynamoDB
  stream. Write down what each one costs.
- Return `thumbnail_url` in the API, only if the thumbnail exists.
- Delete the item and the thumbnail when a photo is deleted. Which event does S3 send, and what does the sequencer
  protect you from?

No solution is provided. Share your design in [Discussions](https://github.com/lele4all/lele-playground/discussions) if
you want feedback.
