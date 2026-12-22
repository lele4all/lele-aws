# Engineering decisions — Media pipeline

What we decided, what we rejected, and what we know is missing. In an interview, this page is worth more than the code.

## Context

```mermaid
flowchart TB
  seller["Seller<br/>[Person]<br/>Uploads product photos"]
  customer["Customer<br/>[Person]<br/>Looks at products"]
  media["Media pipeline<br/>[Software system]<br/>Stores photos and knows which product they belong to"]
  shop["LeLe Shop<br/>[Software system]<br/>Catalog, orders, and pages"]
  seller -->|"Uploads photos"| media
  customer -->|"Opens product pages"| shop
  shop -->|"Asks for a product's photos<br/>[HTTPS, JSON]"| media
  customer -->|"Downloads photos with links<br/>[HTTPS]"| media
```

The media pipeline owns photos and their metadata, and nothing else. It does not know prices, names, or if a product
exists.

## Containers

```mermaid
flowchart TB
  shop["LeLe Shop<br/>[Software system]"]
  subgraph system["Media pipeline"]
    api["Media API<br/>[API Gateway, REST]"]
    list["list-media<br/>[Lambda, Python]"]
    record["record-media<br/>[Lambda, Python]"]
    bucket[("Photos<br/>[S3]")]
    table[("Metadata<br/>[DynamoDB]")]
    failures[("Failures<br/>[SQS]")]
  end
  shop -->|"GET /products/{id}/media"| api
  api -->|Invokes| list
  list -->|"Query"| table
  list -.->|"Signs links for"| bucket
  bucket -->|"Object created, asynchronous"| record
  record -->|"Reads 12 bytes"| bucket
  record -->|"Conditional put"| table
  record -.->|"Failed events"| failures
```

## Decisions

| Decision | Why | What we gave up |
| --- | --- | --- |
| **S3 calls the function directly**, without a queue between them | Fewer parts. The work is short, and DynamoDB on demand absorbs a peak | Control over how many run at once. With a database that has few connections, we would add a queue |
| **On-failure destination** instead of the function's dead-letter queue | The record has the error and the stack trace, so a person can act on it without searching logs | The message must be unwrapped to replay it. `replay_failures.py` does that |
| **Trust the content**, not the name or the `Content-Type` | Both come from the uploader | One small read from S3 for each upload. It checks the signature, and it is no virus scan |
| **Conditional write with the sequencer** | S3 delivers at least once, and not always in order. One condition solves both | The table has an attribute that only the pipeline understands |
| **Presigned links**, valid for 5 minutes | The bucket stays private, and files do not pass through the function | Browsers cannot cache well, because each link is different. With CloudFront, that changes |
| **REST API**, not the cheaper HTTP API | `test-invoke-method` shows learners what fails | USD 2.50 more per million requests. For production we would take the HTTP API, unless we need its missing features |
| **Functions outside a VPC** | Everything they use has an AWS API, protected by IAM. A VPC adds subnets, endpoints, or NAT gateways, and solves no problem here | Nothing today. If a function needs a private RDS database, it moves into private subnets, with gateway endpoints for S3 and DynamoDB |
| **Shell scripts with the AWS CLI** for the deployment | Learners see every API call | No updates, no preview, no detection of changes. Real projects use infrastructure as code: see [`lele-terraform`](https://github.com/lele4all/lele-terraform) |

## Known limits

- **The API is public.** `--authorization-type NONE` is acceptable for photos that everybody may see. Throttling and AWS
  WAF would come before real traffic.
- **Deleted photos stay in the API.** Nothing handles the event `ObjectRemoved`. The link then gives an error.
- **At most 50 photos** for each product, without a next page.
- **No alarm on the failures queue.**
- **Uploads need AWS credentials.** Sellers would get presigned upload URLs, as in
  [topic 03](../../../03-storage-and-databases/02-intermediate/02-presigned-urls.md).

## Interview talking points

**The story in one minute.** "I built an event-driven pipeline for product photos: S3, Lambda, DynamoDB, and API
Gateway. The interesting part was not the normal case. S3 can deliver an event twice, or two events in the wrong order,
so the write to the table is conditional on the sequencer. A failed event ends in a queue with its error, and one script
replays it. It costs almost nothing while nobody uploads."

**Questions that you should expect:**

| Question | Where your answer is |
| --- | --- |
| "How do you know that it is idempotent?" | Two unit tests, and the condition in `save()` |
| "What if DynamoDB is down for ten minutes?" | Three attempts within about 3 minutes, then the failures queue. After that, a replay |
| "Why not RDS?" | One access pattern, by key. No joins. And connections: each environment would open its own |
| "What would you change for 100 times the traffic?" | A CDN first, because data transfer is the largest cost. Then a queue in front of `record-media`, if something behind it needs protection |
| "What is wrong with it?" | The known limits above. Name them before you are asked |
