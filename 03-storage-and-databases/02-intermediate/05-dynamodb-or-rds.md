# DynamoDB or RDS?

"Which database would you use?" is a favourite interview question because no product name is the answer. This lesson
gives you the questions to ask first. There is nothing to run: RDS manages real database servers and comes at level 03,
on real AWS.

## Learning objectives

- List the questions that decide between the two.
- Estimate and compare a monthly cost.
- Write the decision down with its trade-offs.

## Explanation

**RDS** (Relational Database Service) runs PostgreSQL, MySQL, MariaDB, SQL Server, Oracle, or Db2 on servers that AWS
patches and backs up. You still choose an instance size, and your application still opens connections. **Aurora** is
AWS's own engine, compatible with PostgreSQL and MySQL, with storage that grows by itself.

| Question | Points to DynamoDB | Points to RDS |
| --- | --- | --- |
| Do you know every access pattern? | Yes, and they are few | No, or they change every month |
| Do you need joins and reports? | No | Yes |
| How does the data relate? | Items that are read together | Many entities with rules between them |
| How does traffic behave? | Very large, or with sudden peaks, or often zero | Steady and moderate |
| Who connects? | Many short-lived clients, such as Lambda functions | A few servers with a connection pool |
| What does the team know? | Key design | SQL |

What people get wrong about each side:

- **DynamoDB has transactions**, and strongly consistent reads. What it does not have is freedom to ask new questions
  later.
- **PostgreSQL has a JSON type** (`jsonb`) and handles thousands of requests per second on modest hardware. "It does not
  scale" is rarely the real reason.
- **DynamoDB is not schemaless in practice.** The schema moves into your code and your keys, where no database checks it.

```mermaid
flowchart TD
  start["New data to store"] --> files{"Is it a file?"}
  files -->|yes| s3["S3, with the key in a database"]
  files -->|no| patterns{"Few access patterns,<br/>all known, all by key?"}
  patterns -->|no| rds["Relational: RDS or Aurora"]
  patterns -->|yes| load{"Peaks, huge scale,<br/>or serverless clients?"}
  load -->|yes| ddb["DynamoDB"]
  load -->|no| either["Both work: choose what<br/>the team already runs well"]
```

## Example: the LeLe Shop

| Data | Choice | Because |
| --- | --- | --- |
| Carts | DynamoDB | One access pattern, by customer, with peaks during sales. A lost cart is annoying, not a disaster |
| Catalog, orders, payments | RDS for PostgreSQL | Relations, reports, and constraints such as "every order line has a product" |
| Media metadata (topic 05) | DynamoDB | Written by a Lambda function and read by product |
| Photos and invoices | S3 | Files |

**What do carts cost?** Assume 3 million writes and 6 million reads a month, items under 1 KB, and 2 GB of data. Prices
are us-east-1 list prices in USD, checked in December 2026:

| DynamoDB, on-demand | Arithmetic | USD per month |
| --- | --- | --- |
| Writes | 3 million × 0.625 per million | 1.88 |
| Reads, eventually consistent | 6 million × 0.5 unit × 0.125 per million | 0.38 |
| Storage | 2 GB, within the free 25 GB | 0.00 |
| **Total** | | **about 2.25** |

| RDS for PostgreSQL, the smallest instance | Arithmetic | USD per month |
| --- | --- | --- |
| `db.t4g.micro`, one Availability Zone | 730 hours × 0.016 | 11.68 |
| Storage, gp3 | 20 GB × 0.115 | 2.30 |
| **Total** | | **about 14** |
| The same with a standby in a second zone | about double | about 28 |

DynamoDB is cheaper here, and an idle month costs almost nothing. With 100 times the traffic, its requests cost about
225 a month, and an RDS instance that handles the load may be cheaper. If the shop already runs an RDS instance for
orders, a `carts` table in it costs nothing extra, and one database less to operate is a real advantage. Say that in an
interview.

### Write it down

A decision that nobody wrote down is discussed again every six months. Use a short ADR, like the ones in
[`docs/adr/`](../../docs/adr/README.md): the context, the options, the choice, and what gets worse because of it.

## Common mistakes

- **Choosing for the scale of a company you do not work for.** Start from your own numbers.
- **One database for everything, or a new one for every service.** Both are dogma. Each extra database needs backups,
  monitoring, and somebody who knows it.
- **Moving a relational model to DynamoDB table by table.** You keep the joins, in slow application code.

## Exercise

Do [exercise 5](exercises/README.md#exercise-5--dynamodb-or-rds).

## Further reading

- [Choosing an AWS database service](https://docs.aws.amazon.com/databases-on-aws-how-to-choose/)
- [DynamoDB pricing for on-demand capacity](https://aws.amazon.com/dynamodb/pricing/on-demand/)
- [Amazon RDS for PostgreSQL pricing](https://aws.amazon.com/rds/postgresql/pricing/)
