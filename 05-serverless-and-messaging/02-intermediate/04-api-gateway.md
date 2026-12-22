# API Gateway

A browser cannot call `aws lambda invoke`. API Gateway gives your function an address on the internet, and takes care of
TLS, throttling, and access control.

## Learning objectives

- Build a REST route in front of a function, and name each part.
- Return an answer in the format that API Gateway expects.
- Read a 403, a 500, and a 502, and know where to look.

## Explanation

A REST API is a tree:

| Part | Here |
| --- | --- |
| Resource | `/products/{product_id}`. The part in braces is a **path parameter** |
| Method | `GET`, with or without authorization |
| Integration | What answers: the Lambda function |
| Deployment and stage | A published copy with a name, such as `dev` |

With **Lambda proxy integration** (`AWS_PROXY`), API Gateway passes the whole request as the event, and the function
returns the whole answer:

```python
return {"statusCode": 200, "headers": {"Content-Type": "application/json"}, "body": json.dumps(body)}
```

`body` must be **text**, not a dictionary. This is the most common bug of a first API.

There are two kinds of API:

| | HTTP API | REST API |
| --- | --- | --- |
| USD per million requests | 1.00 | 3.50 |
| Strong at | A simple and cheap proxy, JWT authorization | API keys and usage plans, request validation, AWS WAF, private APIs, a test command |

For a simple new API on AWS, start with an HTTP API. This lesson uses a REST API because it shows each part, and because
`test-invoke-method` explains what goes wrong.

## Example

The script is [`examples/rest-api.sh`](examples/rest-api.sh), and the function is
[`products/app.py`](examples/functions/products/app.py). First the tree:

```bash
api=$(aws apigateway create-rest-api --name lele-lab-products --endpoint-configuration types=REGIONAL --query id --output text)
root=$(aws apigateway get-resources --rest-api-id "$api" --query "items[?path=='/'].id" --output text)
products=$(aws apigateway create-resource --rest-api-id "$api" --parent-id "$root" --path-part products --query id --output text)
product=$(aws apigateway create-resource --rest-api-id "$api" --parent-id "$products" --path-part "{product_id}" \
  --query id --output text)
```

Then the method and the integration. `--integration-http-method` is **POST** although the API offers GET, because that
is how Lambda is called:

```bash
aws apigateway put-method --rest-api-id "$api" --resource-id "$product" --http-method GET --authorization-type NONE
aws apigateway put-integration --rest-api-id "$api" --resource-id "$product" --http-method GET --type AWS_PROXY \
  --integration-http-method POST \
  --uri "arn:aws:apigateway:us-east-1:lambda:path/2015-03-31/functions/$function/invocations"
```

**Test it without publishing it:**

```bash
aws apigateway test-invoke-method --rest-api-id "$api" --resource-id "$product" --http-method GET \
  --path-with-query-string /products/p01 --query "[status, body]" --output text
```

```text
500     {"message": "Internal server error"}
```

The client learns nothing, and that is right. The field `log` of the same command tells **you**:

```text
Execution failed due to configuration error: Invalid permissions on Lambda function
```

It is the push model again: the function must allow the caller. The source is this API, any stage, this method and path:

```bash
aws lambda add-permission --function-name lele-lab-products --statement-id products-api --action lambda:InvokeFunction \
  --principal apigateway.amazonaws.com --source-arn "arn:aws:execute-api:us-east-1:000000000000:$api/*/GET/products/*"
```

**Publish it** as the stage `dev`, and call it like a browser:

```bash
aws apigateway create-deployment --rest-api-id "$api" --stage-name dev
url="$AWS_ENDPOINT_URL/_aws/execute-api/$api/dev"
curl --cacert "$AWS_CA_BUNDLE" "$url/products/p01?currency=EUR"
```

The address is special to the emulator. On AWS it is `https://<api id>.execute-api.us-east-1.amazonaws.com/dev`. The
script calls three paths and prints the status code:

```text
{"product_id": "p01", "currency": "EUR", "name": "Mug", "price_cents": 1200} -> 200
{"error": "no product p99"} -> 404
{"message":"Missing Authentication Token"} -> 403
```

The 404 is ours. The 403 comes from API Gateway for `/customers`, a path that does not exist. The text is misleading: it
says "authentication", and it usually means a typing mistake in the path, or a missing deployment.

### Where to look

| Status | Message | Look at |
| --- | --- | --- |
| 403 | `Missing Authentication Token` | Path, method, and stage. Was the API deployed after the last change? |
| 429 | `Too Many Requests` | Throttling of the API |
| 500 | `Internal server error` | Permission of the API to call the function |
| 502 | `Internal server error` | The function: an exception, or an answer in the wrong format. Read its logs |
| 504 | `Endpoint request timed out` | The function took longer than the integration timeout, 29 seconds by default |

## Common mistakes

- **Changing the API and not deploying.** Methods that you add are not visible until the next `create-deployment`.
- **`--authorization-type NONE` on data that is not public.** Everybody on the internet can call it. Use an IAM, JWT, or
  Lambda authorizer.
- **Work that takes minutes behind a request.** Put it in a queue, answer `202 Accepted`, and let the client ask for the
  result later.

## Exercise

Do [exercise 4](exercises/README.md#exercise-4--an-api).

## Further reading

- [Lambda proxy integrations in API Gateway](https://docs.aws.amazon.com/apigateway/latest/developerguide/set-up-lambda-proxy-integrations.html)
- [Choose between REST APIs and HTTP APIs](https://docs.aws.amazon.com/apigateway/latest/developerguide/http-api-vs-rest.html)
