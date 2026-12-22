# 00 — Prerequisites

This topic puts the previous ones together. There is nothing new to learn at this level: check that you are ready.

## Learning objectives

- Find the gaps that would slow you down in level 01.
- Confirm that Lambda answers on your emulator.

## Expected outcome

You can answer the self-check without looking back, or you know which lesson to repeat.

## Prerequisites

| Topic | What you need from it |
| --- | --- |
| [`01-cloud-foundations`](../../01-cloud-foundations/README.md) | The AWS CLI, `--query`, ARNs, and reading an AWS error |
| [`02-identity-and-access`](../../02-identity-and-access/README.md) | Roles, trust policies, and least privilege. Its challenge already ran a Lambda function |
| [`03-storage-and-databases`](../../03-storage-and-databases/README.md) | S3 keys, presigned URLs, DynamoDB queries, and conditional writes |
| [`04-networking`](../../04-networking/README.md) | Only for one design decision in the guided project |

You also read and write simple Python: functions, dictionaries, and exceptions.

## Estimated time

Under 1 hour.

## Self-check

Answer out loud, then open the solution.

1. What is the difference between the trust policy of a role and its permissions policy?
2. A function gets `AccessDenied` for `dynamodb:PutItem`. Which three things do you check?
3. Which DynamoDB operation returns all items with the same partition key, and how do you refuse to overwrite an item?
4. Who decides whether a presigned URL works: the person who opens it, or the identity that signed it?

<details>
<summary>Solution</summary>

1. The trust policy says who may assume the role. The permissions policy says what the role may do. → [Roles and temporary
   credentials](../../02-identity-and-access/01-beginner/03-roles-and-temporary-credentials.md)
2. The action, the resource ARN (region, account, and name), and whether an explicit deny applies. →
   [How AWS decides: policy evaluation](../../02-identity-and-access/02-intermediate/02-policy-evaluation.md)
3. `query`, and `put-item` with `--condition-expression "attribute_not_exists(...)"`. → [Conditional
   writes](../../03-storage-and-databases/02-intermediate/04-conditional-writes.md)
4. The identity that signed it. The URL can do what that identity may do, until it expires. → [Presigned
   URLs](../../03-storage-and-databases/02-intermediate/02-presigned-urls.md)

</details>

## Check the emulator

With AWS Emulator running, from the repository root:

```bash
source emulator/aws-emulator.sh
aws lambda list-functions --query "length(Functions)"
```

The answer is a number, `0` on a fresh emulator. Then go on with [01 — Beginner](../01-beginner/README.md).
