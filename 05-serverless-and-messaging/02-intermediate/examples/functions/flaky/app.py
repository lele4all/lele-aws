"""Reserve stock. It fails while the environment variable WAREHOUSE is 'down'."""

import os


def handler(event: dict, context) -> dict:
    if os.environ.get("WAREHOUSE") == "down":
        raise ConnectionError("the warehouse does not answer")
    print(f"reserved stock for order {event['order_id']}")
    return {"reserved": event["order_id"]}
