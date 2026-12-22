"""Check your solution of the product reviews challenge. Do not change this file.

Run it in the folder that contains your reviews.py: python3 check_reviews.py
"""

import sys
import time

import boto3

# Count the DynamoDB calls that your module makes. This must happen before your module creates its client.
calls: list[tuple[str, dict]] = []
boto3.setup_default_session()
boto3.DEFAULT_SESSION.events.register(
    "provide-client-params.dynamodb.*", lambda params, model, **_: calls.append((model.name, dict(params)))
)

import reviews  # noqa: E402 - your solution

USERS = [f"u{number:02}" for number in range(1, 31)]
PRODUCTS = [f"p{number:02}" for number in range(1, 9)]
failures = 0


def check(name: str, ok: bool, detail: object = "") -> None:
    global failures
    failures += not ok
    print(("ok    " if ok else "FAIL  ") + name + ("" if ok else f": {detail}"))


def created_at(user: int, product: int) -> str:
    minute = (user * 7 + product * 11) % 240  # not in insertion order, and unique for each user and each product
    return f"2026-12-01T{10 + minute // 60:02}:{minute % 60:02}:00Z"


def eventually(read, expected: list[str]) -> list[str]:
    """Indexes are updated a moment after the table, so give them up to 5 seconds."""
    for _ in range(10):
        answer = [review["text"] for review in read()]
        if answer == expected:
            break
        time.sleep(0.5)
    return answer


def check_one_query(name: str, limit: int) -> None:
    """Look at the calls of the last read: one Query, no filter, and no more items read than asked for."""
    names = [call for call, _ in calls]
    check(f"{name} is one Query", names == ["Query"], names)
    params = calls[-1][1] if calls else {}
    check(f"{name} has no filter", "FilterExpression" not in params, params.get("FilterExpression"))
    check(f"{name} reads only {limit} items", params.get("Limit") == limit, params.get("Limit"))


reviews.create_table()
try:
    texts = {}
    for u, user in enumerate(USERS):
        for p, product in enumerate(PRODUCTS):
            text = f"{user} about {product}"
            texts[user, product] = (created_at(u, p), text)
            if not reviews.add_review(product, user, created_at(u, p), rating=u % 5 + 1, text=text):
                sys.exit(f"add_review returned a false value for a new review: {text}")

    newest = [t for _, t in sorted((v for k, v in texts.items() if k[1] == "p03"), reverse=True)][:10]
    answer = eventually(lambda: reviews.latest_reviews("p03", limit=10), newest)
    check("latest_reviews returns the 10 newest reviews of a product", answer == newest, answer)
    calls.clear()
    reviews.latest_reviews("p03", limit=10)
    check_one_query("latest_reviews", 10)

    mine = [t for _, t in sorted((v for k, v in texts.items() if k[0] == "u05"), reverse=True)][:5]
    answer = eventually(lambda: reviews.reviews_by_user("u05", limit=5), mine)
    check("reviews_by_user returns the 5 newest reviews of a user", answer == mine, answer)
    calls.clear()
    reviews.reviews_by_user("u05", limit=5)
    check_one_query("reviews_by_user", 5)

    second = reviews.add_review("p03", "u05", "2026-12-02T10:00:00Z", rating=1, text="again")
    check("a second review of the same product by the same user is refused", second is False, second)
    answer = eventually(lambda: reviews.reviews_by_user("u05", limit=5), mine)
    check("the first review is still there", answer == mine, answer)
finally:
    reviews.delete_table()
sys.exit(1 if failures else 0)
