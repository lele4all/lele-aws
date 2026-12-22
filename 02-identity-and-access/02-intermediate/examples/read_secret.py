"""Read a secret the way an application should: at run time, with a cache, and never in a log."""

import json
import time

import boto3

NAME = "lele-shop/dev/python-example"
TTL_SECONDS = 300

secrets = boto3.client("secretsmanager")
_cache: dict[str, tuple[float, dict]] = {}
calls = 0


def get_secret(name: str) -> dict:
    """Return the secret, asking AWS at most once every TTL_SECONDS. Calls cost money and can be throttled."""
    global calls
    cached = _cache.get(name)
    if cached and time.monotonic() - cached[0] < TTL_SECONDS:
        return cached[1]
    calls += 1
    value = json.loads(secrets.get_secret_value(SecretId=name)["SecretString"])
    _cache[name] = (time.monotonic(), value)
    return value


secrets.create_secret(Name=NAME, SecretString=json.dumps({"username": "shop", "password": "fake-password"}))
try:
    for _ in range(100):
        database = get_secret(NAME)
    print("connecting as", database["username"], "with a password of", len(database["password"]), "characters")
    print("reads: 100, calls to AWS:", calls)
finally:
    secrets.delete_secret(SecretId=NAME, ForceDeleteWithoutRecovery=True)
