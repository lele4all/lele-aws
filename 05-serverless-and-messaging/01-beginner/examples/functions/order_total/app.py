"""Calculate the total of an order."""

import json
import os

# Code outside the handler runs once for each execution environment: the cold start.
print("cold start: loading the module")
CURRENCY = os.environ.get("CURRENCY", "USD")
calls = 0


def order_total(items: list[dict]) -> int:
    total = 0
    for item in items:
        if item["quantity"] < 1:
            raise ValueError(f"quantity must be at least 1, got {item['quantity']}")
        total += item["price_cents"] * item["quantity"]
    return total


def handler(event: dict, context) -> dict:
    global calls
    calls += 1
    print(json.dumps({"message": "order received", "items": len(event["items"])}))
    return {"total_cents": order_total(event["items"]), "currency": CURRENCY, "calls": calls}
