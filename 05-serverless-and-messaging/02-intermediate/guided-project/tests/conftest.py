"""Load each handler against Moto, which imitates AWS inside the test process. No emulator, no network."""

import importlib.util
import pathlib

import boto3
import pytest
from moto import mock_aws

BUCKET = TABLE = "lele-shop-media"
FUNCTIONS = pathlib.Path(__file__).parent.parent / "functions"


@pytest.fixture(autouse=True)
def aws(monkeypatch):
    # The profile of the emulator may be active in this shell. The tests must not reach it.
    for name in ("AWS_ENDPOINT_URL", "AWS_CA_BUNDLE", "AWS_CONFIG_FILE", "AWS_SHARED_CREDENTIALS_FILE", "AWS_PROFILE"):
        monkeypatch.delenv(name, raising=False)
    monkeypatch.setenv("AWS_ACCESS_KEY_ID", "testing")
    monkeypatch.setenv("AWS_SECRET_ACCESS_KEY", "testing")
    monkeypatch.setenv("AWS_DEFAULT_REGION", "us-east-1")
    monkeypatch.setenv("TABLE_NAME", TABLE)
    monkeypatch.setenv("BUCKET_NAME", BUCKET)
    with mock_aws():
        boto3.client("s3").create_bucket(Bucket=BUCKET)
        boto3.client("dynamodb").create_table(
            TableName=TABLE,
            BillingMode="PAY_PER_REQUEST",
            AttributeDefinitions=[
                {"AttributeName": "product_id", "AttributeType": "S"},
                {"AttributeName": "object_key", "AttributeType": "S"},
            ],
            KeySchema=[
                {"AttributeName": "product_id", "KeyType": "HASH"},
                {"AttributeName": "object_key", "KeyType": "RANGE"},
            ],
        )
        yield


def load(folder: str):
    """Import functions/<folder>/app.py. Both files are named app.py, so a plain import cannot tell them apart."""
    spec = importlib.util.spec_from_file_location(folder, FUNCTIONS / folder / "app.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


@pytest.fixture
def record_media(aws):
    return load("record_media")


@pytest.fixture
def list_media(aws):
    return load("list_media")


@pytest.fixture
def table(aws):
    return boto3.resource("dynamodb").Table(TABLE)
