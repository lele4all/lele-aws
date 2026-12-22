# Exercises — 00 Prerequisites

Try the exercise before you open the solution.

## Exercise 1 — Three ways to store data

Lesson: [Three ways to store data](../01-three-ways-to-store-data.md)

1. Choose S3, DynamoDB, or a relational database for each case, and name the access pattern that decides it:
   - a. PDF invoices that customers download.
   - b. The session of each signed-in customer, read on every page.
   - c. A monthly report of revenue by category, supplier, and country, with new questions every month.
   - d. A 30 MB video for each product.
   - e. A counter of how many times each product page was seen today.
2. A colleague stores product photos as Base64 text in a DynamoDB attribute. It works in the demo. Name two problems.
3. A quick look back: in topic 01, which command listed the objects under a prefix, and how many keys does one call
   return at most?

<details>
<summary>Solution</summary>

- **1a.** S3: a file, read by its exact key.
- **1b.** DynamoDB: a small item, read by the session ID, very often.
- **1c.** Relational: questions that change, with joins and totals.
- **1d.** S3: 30 MB is far above DynamoDB's 400 KB limit for an item.
- **1e.** DynamoDB: one small item per product and day, changed with an atomic counter. You will build it in level 01.
- **2.** An item cannot be larger than 400 KB, and Base64 makes the photo a third larger. Every read of the product also
  pays for the bytes of the photo, even when the page only needs the price. Browsers cannot load it directly either.
- **3.** `aws s3api list-objects-v2 --bucket NAME --prefix PREFIX`. One API call returns at most 1,000 keys; the CLI
  follows the pages for you.

</details>
