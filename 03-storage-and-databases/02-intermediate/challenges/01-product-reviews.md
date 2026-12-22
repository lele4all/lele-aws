# Challenge — Product reviews

Customers of the LeLe Shop want to read and write reviews. Design the DynamoDB table and write the Python module that
uses it. A checker counts your requests, so a hidden scan will not pass.

## Access patterns

| # | The application asks | Must be |
| --- | --- | --- |
| 1 | The newest reviews of a product, 10 per page | one query |
| 2 | The newest reviews that a user wrote, 5 per page | one query |
| 3 | Add a review. One user may review each product only **once** | refused the second time, even with two requests at once |

Design on paper first. Write down the key of the table and of each index, and check every pattern against them. Pattern
3 decides more than it seems to.

## Requirements

Create `reviews.py` in [`product-reviews/`](product-reviews/), next to `check_reviews.py`, with these functions:

```python
def create_table() -> None: ...   # also waits until the table can be used
def delete_table() -> None: ...

def add_review(product_id: str, user_id: str, created_at: str, rating: int, text: str) -> bool:
    """Return True if the review was stored, and False if this user already reviewed this product."""

def latest_reviews(product_id: str, limit: int) -> list[dict]:
    """Return the newest reviews first. Each dict has at least the key "text", as a plain string."""

def reviews_by_user(user_id: str, limit: int) -> list[dict]:
    """The same, for one user."""
```

1. Use `boto3.client("dynamodb")`.
2. The two read functions use no scan and no filter, and read only as many items as they return.
3. `add_review` does not read before it writes.

With AWS Emulator running and the profile sourced:

```bash
cd 03-storage-and-databases/02-intermediate/challenges/product-reviews
python3 check_reviews.py
```

## Acceptance criteria

The checker stores 240 reviews, in an order that is not the order of their dates, and prints ten lines that start with
`ok`:

```text
ok    latest_reviews returns the 10 newest reviews of a product
ok    latest_reviews is one Query
ok    latest_reviews has no filter
ok    latest_reviews reads only 10 items
ok    reviews_by_user returns the 5 newest reviews of a user
ok    reviews_by_user is one Query
ok    reviews_by_user has no filter
ok    reviews_by_user reads only 5 items
ok    a second review of the same product by the same user is refused
ok    the first review is still there
```

You can also answer, in a comment at the top of your module:

- Why did you choose that table key, and not `product_id` + `created_at`?
- What does one new review cost in write units, with your indexes?
- One product goes viral and gets 5,000 reviews per second. What breaks first?

## Going further

- Show the average rating of a product without reading all its reviews. Which item do you update, and how do you keep it
  correct when the request is repeated?
- Return the second page. What do you give the browser so that it can ask for it?
- Let a user edit a review without losing a change made in another tab.

## Cleanup

The checker deletes the table, also when it fails.

No solution is provided. Share your design in
[Discussions](https://github.com/lele4all/lele-playground/discussions) if you want feedback.
