# Step 3 — The API

The shop's page asks for a product's photos. It must not know the bucket, the table, or any AWS key.

## Read the function

Open [`functions/list_media/app.py`](../functions/list_media/app.py). Three decisions are visible in the code:

- **One query, never a scan.** The key design of step 1 pays off here.
- **`view()` chooses what is public.** The item also has an ETag and a sequencer. They stay inside, and we can change
  them without asking anybody.
- **Links, not files.** The function returns presigned URLs, and the browser downloads from S3 directly. The function
  stays small and fast, and API Gateway's limit of 10 MB does not matter.

> **Question.** The function never downloads a photo. Why does [its policy](../policies/list-media.json) allow `s3:GetObject`?
>
> <details>
> <summary>Answer</summary>
>
> A presigned URL can do only what its signer may do. Creating the link always works. Opening it would give a 403 if the role had no `s3:GetObject`.
>
> </details>

An answer has at most 50 photos, and `truncated` says if there are more. That is honest, and it is a limit that somebody
will have to remove one day. The [engineering decisions](../engineering-decisions.md) mention it.

## Deploy and call it

[`deploy/3-media-api.sh`](../deploy/3-media-api.sh) builds the path `/products/{product_id}/media`, connects the
function, and publishes the stage `dev`:

```bash
bash deploy/3-media-api.sh
curl --silent --cacert "$AWS_CA_BUNDLE" "$(bash api_url.sh)/products/p01/media" | python3 -m json.tool | cut -c 1-100
```

```text
created the function lele-shop-list-media
the API answers at https://127.0.0.1:9297/_aws/execute-api/34qpya4sxk/dev
{
    "product_id": "p01",
    "media": [
        {
            "content_type": "image/png",
            "size_bytes": 68,
            "uploaded_at": "2026-12-22T20:36:11.159Z",
            "url": "https://127.0.0.1:9297/lele-shop-media/products/p01/front%20view.png?X-Amz-Security-Toke
        }
    ],
    "truncated": false
}
```

Your API has another ID. Follow the link, and compare the file with the original:

```bash
curl --silent --cacert "$AWS_CA_BUNDLE" "$(bash api_url.sh)/products/p01/media" |
  python3 -c "import json, sys; print(json.load(sys.stdin)['media'][0]['url'])" > /tmp/link
curl --silent --cacert "$AWS_CA_BUNDLE" "$(cat /tmp/link)" | cmp - /tmp/pixel.png && echo "same file"
```

```text
same file
```

Try two more: a product without photos, and an ID that is not valid.

```bash
for id in p99 P01; do curl --silent --cacert "$AWS_CA_BUNDLE" "$(bash api_url.sh)/products/$id/media"; echo; done
```

```text
{"product_id": "p99", "media": [], "truncated": false}
{"error": "a product ID has 1 to 64 lowercase letters, digits, and hyphens"}
```

> **Question.** Why is a product without photos a 200 with an empty list, and not a 404?
>
> <details>
> <summary>Answer</summary>
>
> This service knows photos, not products. It cannot tell a product that does not exist from a new one without photos. Pretending to know would mislead the shop's page.
>
> </details>

Next: [Step 4 — Failures](4-failures.md)
