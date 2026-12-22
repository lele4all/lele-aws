"""Read and write DynamoDB items from Python, with plain Python values instead of typed JSON."""

from decimal import Decimal

import boto3
from boto3.dynamodb.types import TypeDeserializer, TypeSerializer

TABLE = "lele-shop-products"
ddb = boto3.client("dynamodb")
serializer, deserializer = TypeSerializer(), TypeDeserializer()


def to_item(values: dict) -> dict:
    return {name: serializer.serialize(value) for name, value in values.items()}


def from_item(item: dict) -> dict:
    return {name: deserializer.deserialize(value) for name, value in item.items()}


def get_product(product_id: str) -> dict | None:
    """Return the product, or None. A missing item is an answer without "Item", not an exception."""
    answer = ddb.get_item(TableName=TABLE, Key=to_item({"product_id": product_id}))
    return from_item(answer["Item"]) if "Item" in answer else None


ddb.create_table(
    TableName=TABLE,
    BillingMode="PAY_PER_REQUEST",
    AttributeDefinitions=[{"AttributeName": "product_id", "AttributeType": "S"}],
    KeySchema=[{"AttributeName": "product_id", "KeyType": "HASH"}],
)
ddb.get_waiter("table_exists").wait(TableName=TABLE, WaiterConfig={"Delay": 1, "MaxAttempts": 30})
try:
    product = {"product_id": "p01", "name": "Mug", "price": Decimal("10.00"), "tags": {"gift"}, "in_stock": True}
    print("typed JSON:", to_item(product)["price"], to_item(product)["in_stock"])
    ddb.put_item(TableName=TABLE, Item=to_item(product))
    print("read back: ", get_product("p01"))
    print("missing:   ", get_product("p99"))

    # Money as float loses cents, so boto3 refuses it.
    try:
        to_item({"product_id": "p02", "price": 15.5})
    except TypeError as error:
        print("float:     ", error)
finally:
    ddb.delete_table(TableName=TABLE)
    ddb.get_waiter("table_not_exists").wait(TableName=TABLE, WaiterConfig={"Delay": 1, "MaxAttempts": 30})
