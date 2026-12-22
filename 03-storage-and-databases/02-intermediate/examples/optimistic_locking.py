"""Optimistic locking: a version number detects that somebody else changed the item since you read it."""

import boto3
from botocore.exceptions import ClientError

TABLE = "lele-shop-pages"
KEY = {"page_id": {"S": "about"}}
ddb = boto3.client("dynamodb")


def read() -> tuple[str, int]:
    item = ddb.get_item(TableName=TABLE, Key=KEY, ConsistentRead=True)["Item"]
    return item["text"]["S"], int(item["version"]["N"])


def save(text: str, expected_version: int) -> bool:
    """Write only if the version is still the one we read. Return False when somebody was faster."""
    try:
        ddb.update_item(
            TableName=TABLE,
            Key=KEY,
            UpdateExpression="SET #t = :text, version = :next",
            ConditionExpression="version = :expected",
            ExpressionAttributeNames={"#t": "text"},
            ExpressionAttributeValues={
                ":text": {"S": text},
                ":next": {"N": str(expected_version + 1)},
                ":expected": {"N": str(expected_version)},
            },
        )
        return True
    except ClientError as error:
        if error.response["Error"]["Code"] == "ConditionalCheckFailedException":
            return False
        raise


ddb.create_table(
    TableName=TABLE,
    BillingMode="PAY_PER_REQUEST",
    AttributeDefinitions=[{"AttributeName": "page_id", "AttributeType": "S"}],
    KeySchema=[{"AttributeName": "page_id", "KeyType": "HASH"}],
)
ddb.get_waiter("table_exists").wait(TableName=TABLE, WaiterConfig={"Delay": 1, "MaxAttempts": 30})
try:
    ddb.put_item(TableName=TABLE, Item={**KEY, "text": {"S": "We sell mugs"}, "version": {"N": "1"}})

    # Ana and Bruno open the same page at the same time.
    ana_text, ana_version = read()
    bruno_text, bruno_version = read()
    print("Ana saves:         ", save(ana_text + " and posters", ana_version))
    print("Bruno saves:       ", save(bruno_text + " since 2020", bruno_version))

    # Bruno reads again and applies his change to the new text, instead of erasing Ana's.
    for attempt in range(3):
        text, version = read()
        if save(text + " since 2020", version):
            break
    print("Bruno tries again: ", read())
finally:
    ddb.delete_table(TableName=TABLE)
    ddb.get_waiter("table_not_exists").wait(TableName=TABLE, WaiterConfig={"Delay": 1, "MaxAttempts": 30})
