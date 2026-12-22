# Interview preparation — Storage and databases

Ten questions interviewers ask about S3 and DynamoDB, from junior to senior roles. For each one: the reasoning a good
answer shows, a common wrong answer, and the follow-up you are likely to get.

Try to answer out loud before you read. For design questions, ask for the access patterns and the numbers before you
name a service.

| # | Question | Level |
| --- | --- | --- |
| 1 | [Folders in S3](#1-does-s3-have-folders) | 01 |
| 2 | [A deleted object](#2-somebody-deleted-an-important-object-can-you-get-it-back) | 01 |
| 3 | [Public buckets](#3-how-do-you-make-sure-that-no-bucket-is-public) | 01 |
| 4 | [Partition key and sort key](#4-what-do-the-partition-key-and-the-sort-key-do-in-dynamodb) | 01 |
| 5 | [Reducing an S3 bill](#5-the-s3-bill-doubled-in-a-year-what-do-you-do) | 02 |
| 6 | [Uploads from a browser](#6-users-upload-large-files-from-the-browser-how-do-you-design-it) | 02 |
| 7 | [Query versus scan](#7-what-is-the-difference-between-a-query-and-a-scan) | 02 |
| 8 | [Secondary indexes](#8-when-do-you-add-a-global-secondary-index-and-what-does-it-cost) | 02 |
| 9 | [Overselling](#9-how-do-you-prevent-selling-the-last-item-twice) | 02 |
| 10 | [DynamoDB or a relational database](#10-dynamodb-or-a-relational-database-for-a-new-service) | 02 |

## 1. Does S3 have folders?

**A good answer:** no. A bucket maps keys to objects, and a key is one string that may contain slashes. Tools show
folders by listing with a prefix and the delimiter `/`. That explains why there is no rename: moving a "folder" copies
and deletes every object. Keys should therefore follow how the data is listed and protected.

**Common wrong answer:** "Yes, you can see them in the console." The console draws them from the keys.

**Follow-ups:** How do you change one line of a file in S3? (You upload the object again.) Is a read after a write
consistent? (Yes, reads and lists are strongly consistent.)

## 2. Somebody deleted an important object. Can you get it back?

**A good answer:** if versioning was on, a normal delete only added a delete marker. Remove the marker, or copy the last
version on top. If the version itself was deleted, or versioning was off, only a backup or a replica helps. Then prevent
it: versioning, no `s3:DeleteObjectVersion` for applications, and Object Lock or a copy in another account for critical
data.

**Common wrong answer:** "S3 has eleven nines of durability, so nothing is lost." Durability protects against broken
disks, not against a delete request.

**Follow-ups:** What does versioning cost? (Every version is billed, so add a lifecycle rule for old ones.) Is
replication a backup? (Not by itself: it copies mistakes such as a bad overwrite too, although versions remain.)

## 3. How do you make sure that no bucket is public?

**A good answer:** turn on Block Public Access for the whole account, or for the organization, so that one bucket cannot
opt out. Keep ACLs disabled. Check continuously with IAM Access Analyzer, and review policies in pull requests. For the
cases that look like they need a public bucket, use CloudFront in front of a private one, or presigned URLs.

**Common wrong answer:** "We check the buckets by hand." Or "new buckets are private, so we are safe": one policy change
can undo that, unless the account setting stops it.

**Follow-ups:** What is the difference between `BlockPublicPolicy` and `RestrictPublicBuckets`? (The first refuses a new
public policy. The second neutralises one that already exists.) Is a policy with `"Principal": "*"` always public? (No:
not if it denies, or if a condition narrows it to fixed values.)

## 4. What do the partition key and the sort key do in DynamoDB?

**A good answer:** DynamoDB hashes the partition key to choose where an item is stored. Items with the same partition
key are stored together, sorted by the sort key, so one query can read a range of them. The partition key must have many
values that are used evenly, because each partition has a limit of 3,000 read units and 1,000 write units per second.
The two keys together identify the item.

**Common wrong answer:** "The partition key is the primary key and the sort key is for ordering results." Ordering is
one use; ranges and uniqueness matter as much.

**Follow-ups:** What is a hot partition, and how do you fix it? (One key value gets most of the traffic. Choose a finer
key, spread writes over suffixes, or cache reads.) Can you change the key later? (No. You create a new table and
migrate.)

## 5. The S3 bill doubled in a year. What do you do?

**A good answer:** find out what grew before changing anything: storage, requests, or data transfer, by bucket. S3
Storage Lens and Cost Explorer show it. Typical causes are old versions, unfinished multipart uploads, and logs that
nobody deletes, and a lifecycle rule fixes those. Then look at storage classes for data that is rarely read, and
calculate the retrieval fees, minimum durations, and the cost of moving.

**Common wrong answer:** "Move everything to Glacier." With frequent reads or many small files, that costs more.

**Follow-ups:** Which class when you do not know the access pattern? (Intelligent-Tiering, except for very small
objects.) An expiration rule is active and the bill does not go down. Why? (The bucket is versioned, and the rule only
adds delete markers.)

## 6. Users upload large files from the browser. How do you design it?

**A good answer:** the browser asks the server for permission. The server checks the user, chooses the key, and returns
a presigned URL or a presigned POST that is valid for minutes and limits the type and the size. The browser uploads
directly to S3, in parts if the file is large, so the servers do not carry the bytes. An S3 event then starts a function
that checks the file before anybody can see it.

**Common wrong answer:** "Upload to our API, and the API writes to S3." It works for small files. For large ones you pay
for servers and time to copy bytes, and API Gateway and Lambda have limits on the request size.

**Follow-ups:** Whose permissions does a presigned URL use? (The signer's, checked when the URL is used.) Why did a
one-week URL stop after an hour? (It was signed with the temporary credentials of a role.)

## 7. What is the difference between a query and a scan?

**A good answer:** a query reads one partition key, optionally a range of the sort key, and costs what it reads. A scan
reads the whole table. A filter does not help, because it runs after the read. So a scan gets slower and more expensive
as the table grows. Scans are fine for exports and small tables.

**Common wrong answer:** "A scan with a filter is a query."

**Follow-ups:** How do you see it in production? (Compare `ScannedCount` with `Count`, and look at the consumed
capacity.) Your query returns 1 MB and stops. Why? (That is the page limit. Continue from `LastEvaluatedKey`.)

## 8. When do you add a global secondary index, and what does it cost?

**A good answer:** when an access pattern that matters cannot use the table's key. The index is a copy with another key,
so it costs storage and an extra write whenever a projected attribute changes, or two when the index key changes. It is
updated after the table, so its reads are eventually consistent. I project only what the query needs, and I use sparse
indexes for small subsets such as open orders.

**Common wrong answer:** "Indexes are free, as in SQL." They are not free there either.

**Follow-ups:** Can a GSI slow down the table? (Yes: if the index cannot take the writes, writes to the table are
throttled.) GSI or LSI? (An LSI allows consistent reads, must be created with the table, and limits an item collection
to 10 GB.)

## 9. How do you prevent selling the last item twice?

**A good answer:** let the database decide. In DynamoDB, one `update-item` subtracts from the stock with the condition
`stock >= :n`. The second buyer gets `ConditionalCheckFailedException`, which the application shows as "sold out". If an
order must be written at the same time, both writes go in a transaction. In PostgreSQL the same idea is
`UPDATE ... SET stock = stock - 1 WHERE id = ... AND stock >= 1`.

**Common wrong answer:** "Read the stock, check it, and write the new value." Between the read and the write, somebody
else buys.

**Follow-ups:** What if the client repeats the request after a timeout? (Make it idempotent: an order ID that may be
written only once, in the same transaction.) When is optimistic locking a bad fit? (When many clients change the same
item, and most attempts fail.)

## 10. DynamoDB or a relational database for a new service?

**A good answer:** I ask for the access patterns, the traffic, and what the team knows. Few known patterns by key, with
large or changing traffic or many Lambda clients: DynamoDB. Relations, reports, and questions that are still changing: a
relational database. If both fit, I take the one we already operate, and I write the decision down with its trade-offs.

**Common wrong answer:** "NoSQL, because it scales." Most services never reach the limits of one PostgreSQL instance,
and lose joins and constraints on the way.

**Follow-ups:** Does DynamoDB support transactions? (Yes, up to 100 items, at twice the cost.) How do you give analysts
access to data in DynamoDB? (Export it to S3 and query it there, instead of scanning the table.)
