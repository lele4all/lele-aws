import json


def add(table, product_id: str, name: str) -> None:
    table.put_item(
        Item={
            "product_id": product_id,
            "object_key": f"products/{product_id}/{name}",
            "content_type": "image/png",
            "size_bytes": 14,
            "etag": "e1",
            "uploaded_at": "2026-12-22T10:00:00Z",
            "sequencer": "1",
        }
    )


def get(list_media, product_id: str) -> tuple[int, dict]:
    answer = list_media.handler({"pathParameters": {"product_id": product_id}}, None)
    return answer["statusCode"], json.loads(answer["body"])


def test_returns_only_the_photos_of_the_product(list_media, table):
    add(table, "p01", "front.png")
    add(table, "p02", "front.png")
    status, body = get(list_media, "p01")
    assert status == 200
    assert len(body["media"]) == 1
    assert "products/p01/front.png" in body["media"][0]["url"]


def test_does_not_show_internal_attributes(list_media, table):
    add(table, "p01", "front.png")
    _, body = get(list_media, "p01")
    assert set(body["media"][0]) == {"content_type", "size_bytes", "uploaded_at", "url"}


def test_a_product_without_photos_is_an_empty_list(list_media):
    assert get(list_media, "p99") == (200, {"product_id": "p99", "media": [], "truncated": False})


def test_refuses_an_invalid_product_id(list_media):
    assert get(list_media, "P01;DROP")[0] == 400


def test_says_when_there_are_more_photos(list_media, table):
    for number in range(51):
        add(table, "p01", f"{number:03}.png")
    _, body = get(list_media, "p01")
    assert len(body["media"]) == 50
    assert body["truncated"] is True
