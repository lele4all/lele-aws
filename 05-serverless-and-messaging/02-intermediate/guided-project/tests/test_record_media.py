from urllib.parse import quote_plus

import boto3
import pytest

PNG = b"\x89PNG\r\n\x1a\n" + b"pixels"


def upload(key: str, body: bytes = PNG, sequencer: str = "18F3AD4C", size: int | None = None) -> dict:
    """Put the object and return the event that S3 sends for it."""
    boto3.client("s3").put_object(Bucket="lele-shop-media", Key=key, Body=body)
    photo = {"key": quote_plus(key, safe="/"), "size": len(body) if size is None else size, "eTag": "e1", "sequencer": sequencer}
    return {
        "Records": [
            {"eventTime": "2026-12-22T10:00:00Z", "s3": {"bucket": {"name": "lele-shop-media"}, "object": photo}}
        ]
    }


def test_records_a_photo_whose_name_has_spaces(record_media, table):
    record_media.handler(upload("products/p01/front view+1.png"), None)
    item = table.get_item(Key={"product_id": "p01", "object_key": "products/p01/front view+1.png"})["Item"]
    assert item["content_type"] == "image/png"
    assert item["size_bytes"] == len(PNG)


@pytest.mark.parametrize(
    ("first_bytes", "expected"),
    [(PNG, "image/png"), (b"\xff\xd8\xff\xe0", "image/jpeg"), (b"RIFF\x00\x00\x00\x00WEBPVP8 ", "image/webp")],
)
def test_the_content_decides_the_type(record_media, first_bytes, expected):
    assert record_media.image_type(first_bytes) == expected


@pytest.mark.parametrize(
    ("key", "body"),
    [
        ("products/p01/notes.png", b"this is text"),
        ("products/p01/empty.png", b""),
        ("products/front.png", PNG),
        ("products/P 01/front.png", PNG),
    ],
)
def test_refuses_what_is_not_a_product_photo(record_media, table, key, body):
    with pytest.raises(record_media.InvalidUpload):
        record_media.handler(upload(key, body), None)
    assert table.scan()["Count"] == 0


def test_the_same_event_twice_changes_nothing(record_media, table, capsys):
    event = upload("products/p01/front.png")
    record_media.handler(event, None)
    record_media.handler(event, None)
    assert table.scan()["Count"] == 1
    assert "ignored" in capsys.readouterr().out


def test_an_older_event_that_arrives_late_does_not_win(record_media, table):
    key = "products/p01/front.png"
    new = upload(key, PNG + b"new", sequencer="1000")  # a longer sequencer is a larger number
    old = upload(key, PNG, sequencer="FFF")
    record_media.handler(new, None)
    record_media.handler(old, None)
    assert table.scan()["Items"][0]["size_bytes"] == len(PNG + b"new")
