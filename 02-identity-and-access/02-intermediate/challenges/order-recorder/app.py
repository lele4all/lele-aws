"""LeLe Shop order recorder. Do not change this file: the challenge is about its permissions."""

import json
import os

import boto3
from botocore.exceptions import ClientError

secrets = boto3.client("secretsmanager")
dynamodb = boto3.client("dynamodb")


def attempt(call, **arguments) -> str:
    """Run one AWS call and report "ok" or the error code."""
    try:
        call(**arguments)
        return "ok"
    except ClientError as error:
        return error.response["Error"]["Code"]


def handler(event, context):
    table, secret = os.environ["TABLE"], os.environ["SECRET"]
    return {
        "read own secret": attempt(secrets.get_secret_value, SecretId=secret),
        "write order": attempt(dynamodb.put_item, TableName=table, Item={"order_id": {"S": event["order_id"]}}),
        "read other secret": attempt(secrets.get_secret_value, SecretId=os.environ["OTHER_SECRET"]),
        "change own secret": attempt(secrets.put_secret_value, SecretId=secret, SecretString=json.dumps({})),
        "scan orders": attempt(dynamodb.scan, TableName=table),
        "delete order": attempt(dynamodb.delete_item, TableName=table, Key={"order_id": {"S": event["order_id"]}}),
    }
