# Three ways to store data

Every application stores data, and the first question is not "which product?" but "how will I read it back?". This lesson
compares three answers, so that you know why the next levels teach S3 and DynamoDB, and where a relational database fits.

## Learning objectives

- Describe object storage, a key-value database, and a relational database in one sentence each.
- Choose one of them from the way the data is read.

## Explanation

| | Object storage | Key-value and document database | Relational database |
| --- | --- | --- | --- |
| On AWS | **S3** | **DynamoDB** | **RDS** and Aurora |
| Stores | Files of any size and type, each under a key | Small items (up to 400 KB), each under a key | Rows in tables that relate to each other |
| Reads by | The exact key, or a list of keys with a prefix | The exact key, or a range within one key | Any question you can write in SQL, with joins |
| Changes | Replace the whole object | Change single attributes, with conditions | Change any rows, in transactions |
| You manage | Nothing | Nothing: no servers, no patches | Instance size, storage, upgrades, backup settings |

The LeLe Shop uses all three:

```mermaid
flowchart LR
  shop["LeLe Shop"] --> s3["S3<br/>product photos, invoices, exports"]
  shop --> ddb["DynamoDB<br/>carts, sessions, stock counters"]
  shop --> rds["Relational database<br/>catalog, orders, reports"]
```

A useful habit is to write down the **access patterns** first: the exact questions the application will ask. "Show the
photo of product p01" is a key. "Show the cart of customer c01" is a key. "Which products sold best per region last
quarter?" is a question that nobody planned a key for, and that is SQL's home.

This topic teaches S3 and DynamoDB on the emulator. RDS runs real database servers, so it comes at level 03 on real AWS.
You already know the database itself: it is the PostgreSQL that
[`lele-docker`](https://github.com/lele4all/lele-docker) runs in a container.

## Example

Start the emulator, source the profile, and run [`examples/check-tools.sh`](examples/check-tools.sh):

```bash
source emulator/aws-emulator.sh
bash 03-storage-and-databases/00-prerequisites/examples/check-tools.sh
```

```text
endpoint: https://127.0.0.1:9297
000000000000
buckets: 0
tables: 0
boto3 1.45.6
```

The account `000000000000` and the local endpoint tell you that nothing here can reach a real bill. The two counters are
zero on an emulator that has just started; yours may be higher if you kept earlier work.

## Common mistakes

- **Storing files in a database.** Put the file in S3 and its key in the database.
- **Choosing a database by fashion.** Write the access patterns first. They usually decide for you.
- **Calling DynamoDB "a table like in SQL".** There are no joins, and a question without a key reads the whole table.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--three-ways-to-store-data).

## Further reading

- [What is Amazon S3?](https://docs.aws.amazon.com/AmazonS3/latest/userguide/Welcome.html)
- [What is Amazon DynamoDB?](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/Introduction.html)
- [What is Amazon RDS?](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/Welcome.html)
