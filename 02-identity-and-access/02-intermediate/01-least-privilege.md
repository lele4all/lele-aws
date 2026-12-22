# Least privilege in practice

**Least privilege** means giving an identity the permissions its job needs, and no others. If its credentials leak or its
code has a bug, the damage stops at the edge of the policy. This lesson gives you a method that works for any job.

## Learning objectives

- Build a policy from nothing, one denied call at a time.
- Restrict actions, resources, and conditions.
- Prove what a role can **not** do.

## Explanation

There are two ways to reach a small policy:

| Approach | What happens |
| --- | --- |
| Start with `s3:*` and reduce it later | Everything works, so nobody ever reduces it |
| Start with nothing and add what fails | Every permission in the policy has a reason |

The method is a loop:

```mermaid
flowchart LR
  run["Run the job"] --> denied{"Denied?"}
  denied -->|yes| read["Read the action and<br/>the resource in the error"]
  read --> add["Allow exactly that"]
  add --> run
  denied -->|no| prove["Prove what it<br/>can not do"]
```

Tighten three dimensions: the **actions** (`s3:GetObject`, not `s3:*`), the **resources** (one prefix, not `*`), and the
**conditions** (only for this prefix, only over TLS).

Some operations need a permission with a different name. Knowing the usual ones saves time:

| CLI or API call | Permission |
| --- | --- |
| `list-objects-v2`, `aws s3 ls` | `s3:ListBucket`, on the bucket |
| `head-object`, `get-object` | `s3:GetObject`, on the object |
| `copy-object` | `s3:GetObject` on the source and `s3:PutObject` on the destination |

## Example

The script is [`examples/least-privilege.sh`](examples/least-privilege.sh). A nightly job lists the invoices and reads each
one. Its role, `lele-invoice-job`, starts with **no** permissions.

**Round 1.** Run the job and read the error:

```bash
aws s3api list-objects-v2 --bucket lele-shop-assets --prefix invoices/ \
  --query "Contents[].Key" --output text --profile invoice-job || echo "exit code: $?"
```

```text
aws: [ERROR]: An error occurred (AccessDenied) when calling the ListObjectsV2 operation: User: arn:aws:sts::000000000000:assumed-role/lele-invoice-job/invoice-job-1797961436 is not authorized to perform: s3:ListBucket on resource: "arn:aws:s3:::lele-shop-assets" because no identity-based policy allows the s3:ListBucket action
exit code: 254
```

**Round 2.** Allow `s3:ListBucket` on that bucket, only for the prefix the job uses
([`invoices-1-list.json`](examples/policies/invoices-1-list.json)). The listing works, and the next step fails:

```bash
aws iam put-role-policy --role-name lele-invoice-job --policy-name invoices \
  --policy-document file://invoices-1-list.json
aws s3api list-objects-v2 --bucket lele-shop-assets --prefix invoices/ \
  --query "Contents[].Key" --output text --profile invoice-job
aws s3 cp s3://lele-shop-assets/invoices/i01.txt - --profile invoice-job || echo "exit code: $?"
```

```text
invoices/i01.txt    invoices/i02.txt
download failed: s3://lele-shop-assets/invoices/i01.txt to - An error occurred (403) when calling the HeadObject operation: Forbidden
exit code: 1
```

**Round 3.** This error is less helpful: `HeadObject` answers have no body, so there is no message. The table above has the
answer: `s3:GetObject`. Add it ([`invoices-2-list-and-read.json`](examples/policies/invoices-2-list-and-read.json)):

```bash
aws iam put-role-policy --role-name lele-invoice-job --policy-name invoices \
  --policy-document file://invoices-2-list-and-read.json
aws s3 cp s3://lele-shop-assets/invoices/i01.txt - --profile invoice-job
```

```text
invoice 01
```

The job works. Most people stop here. **Do not.** Check what the role can *not* do:

```bash
aws s3 rm s3://lele-shop-assets/invoices/i01.txt --profile invoice-job || echo "exit code: $?"
aws iam simulate-principal-policy --policy-source-arn arn:aws:iam::000000000000:role/lele-invoice-job \
  --action-names s3:GetObject s3:PutObject s3:DeleteObject \
  --resource-arns arn:aws:s3:::lele-shop-assets/invoices/i01.txt \
  --query "EvaluationResults[].[EvalActionName, EvalDecision]" --output text
```

```text
delete failed: s3://lele-shop-assets/invoices/i01.txt An error occurred (AccessDenied) when calling the DeleteObject operation: User: arn:aws:sts::000000000000:assumed-role/lele-invoice-job/invoice-job-1797961436 is not authorized to perform: s3:DeleteObject on resource: "arn:aws:s3:::lele-shop-assets/invoices/i01.txt" because no identity-based policy allows the s3:DeleteObject action
exit code: 1
s3:GetObject    allowed
s3:PutObject    implicitDeny
s3:DeleteObject implicitDeny
```

`simulate-principal-policy` asks IAM for the decision without making the call. It is safer than trying a delete to see
whether it is denied.

On real AWS, wait a few seconds after each policy change before you run the job again. **IAM Access Analyzer** can also
generate a policy from the calls recorded in CloudTrail; that is planned for level 03.

## Common mistakes

- **Wildcard actions such as `s3:Get*`.** They also match operations you did not think of, and ones AWS adds later.
- **`"Resource": "*"` because the ARN is hard to find.** The error message contains the ARN.
- **Doing this loop in production.** Do it in a test environment, with a test that runs the whole job.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--least-privilege).

## Further reading

- [Prepare for least-privilege permissions](https://docs.aws.amazon.com/IAM/latest/UserGuide/best-practices.html#grant-least-privilege)
- [Actions, resources, and condition keys for AWS services](https://docs.aws.amazon.com/service-authorization/latest/reference/reference_policies_actions-resources-contextkeys.html)
