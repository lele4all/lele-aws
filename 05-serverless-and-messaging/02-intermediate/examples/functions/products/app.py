"""GET /products/{product_id}: a function behind API Gateway."""

import json

PRODUCTS = {"p01": {"name": "Mug", "price_cents": 1200}, "p02": {"name": "Notebook", "price_cents": 850}}


def respond(status: int, body: dict) -> dict:
    return {"statusCode": status, "headers": {"Content-Type": "application/json"}, "body": json.dumps(body)}


def handler(event: dict, context) -> dict:
    product_id = event["pathParameters"]["product_id"]
    currency = (event["queryStringParameters"] or {}).get("currency", "USD")
    if product_id not in PRODUCTS:
        return respond(404, {"error": f"no product {product_id}"})
    return respond(200, {"product_id": product_id, "currency": currency, **PRODUCTS[product_id]})
