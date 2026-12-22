# ARNs and account IDs

Every AWS resource has an **Amazon Resource Name (ARN)**: one string that says which partition, service, region, and
account it belongs to. You will write ARNs in every policy, so learning to read them early saves hours later.

## Learning objectives

- Read the parts of an ARN.
- Explain why some ARNs have no region or no account.
- Get the ARN of a resource from the CLI.
- Explain what an account ID reveals and what it does not.

## Explanation

```text
arn:aws:sqs:us-east-1:000000000000:lele-shop-orders
│   │   │   │         │            └── resource: the queue name
│   │   │   │         └── account ID: 12 digits
│   │   │   └── region (empty for global services)
│   │   └── service
│   └── partition: aws (also aws-cn, aws-us-gov)
└── always "arn"
```

| Resource | ARN | Why it looks like that |
| --- | --- | --- |
| IAM role | `arn:aws:iam::000000000000:role/lele-shop-reader` | IAM is global: no region. The resource has a type (`role/`) |
| S3 bucket | `arn:aws:s3:::lele-first-bucket-example` | Bucket names are unique across all accounts: no region, no account |
| S3 object | `arn:aws:s3:::lele-first-bucket-example/docs/welcome.txt` | The bucket ARN plus the key |
| SQS queue | `arn:aws:sqs:us-east-1:000000000000:lele-shop-orders` | Regional and owned by an account |

The **account ID** is a 12-digit number. It is not a secret on its own: it appears in every ARN you share. Still, do
not publish it without a reason, because it helps an attacker target the account. LeLe examples always use the
emulator's `000000000000`.

## Example

The script is [`examples/arns.sh`](examples/arns.sh). Most `create` commands return the new ARN, and `--query` picks it out:

```bash
aws sts get-caller-identity --query Arn --output text
aws sns create-topic --name lele-shop-orders --query TopicArn --output text
queue_url=$(aws sqs create-queue --queue-name lele-shop-orders --query QueueUrl --output text)
aws sqs get-queue-attributes --queue-url "$queue_url" --attribute-names QueueArn \
  --query Attributes.QueueArn --output text
aws iam create-role --role-name lele-shop-reader \
  --assume-role-policy-document '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"lambda.amazonaws.com"},"Action":"sts:AssumeRole"}]}' \
  --query Role.Arn --output text
```

```text
arn:aws:iam::000000000000:user/emulator
arn:aws:sns:us-east-1:000000000000:lele-shop-orders
arn:aws:sqs:us-east-1:000000000000:lele-shop-orders
arn:aws:iam::000000000000:role/lele-shop-reader
```

Two things to notice:

- An SQS queue is addressed by its **URL** in most commands, but policies need its **ARN**. You will convert between
  the two often.
- The role's trust policy, the JSON document, is explained in [02-identity-and-access](../../02-identity-and-access/README.md).
  For now, read it as "Lambda may use this role".

The script then deletes all three resources. Always clean up, on the emulator too: it is the habit that keeps real
bills at zero.

## Exercise

Do [exercise 3](exercises/README.md#exercise-3--arns).

## Further reading

- [Identify AWS resources with ARNs](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference-arns.html).
