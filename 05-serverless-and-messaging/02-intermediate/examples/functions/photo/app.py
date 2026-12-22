"""Print what S3 says about each new object."""

from urllib.parse import unquote_plus


def handler(event: dict, context) -> None:
    for record in event["Records"]:
        raw = record["s3"]["object"]["key"]
        size = record["s3"]["object"]["size"]
        # Keys arrive URL-encoded: a space is a plus sign. Decode before you use one in a request.
        print(f"{record['eventName']} raw={raw} key={unquote_plus(raw)!r} bytes={size}")
