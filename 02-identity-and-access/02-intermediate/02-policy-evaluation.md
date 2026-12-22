# How AWS decides: policy evaluation

Several policies can apply to one call: two on the role, one on its group, one on the bucket. AWS combines them all into a
single yes or no. The rules are short, and interviewers love them.

## Learning objectives

- Explain implicit deny, allow, and explicit deny.
- Predict the decision when several policies apply.
- Simulate a policy before you deploy it.

## Explanation

```mermaid
flowchart TD
  start["A call arrives"] --> deny{"Does any policy<br/>say Deny?"}
  deny -->|yes| no1["DENIED<br/>explicit deny"]
  deny -->|no| allow{"Does any policy<br/>say Allow?"}
  allow -->|yes| yes["ALLOWED"]
  allow -->|no| no2["DENIED<br/>implicit deny"]
```

1. Everything starts **denied**. This is the *implicit* deny.
2. An **allow** in any applicable policy lifts it.
3. An **explicit deny** in any policy wins over every allow. No permission can override it.

The order of the policies does not matter, and there is no "more specific rule wins". That surprises people who know
firewalls.

In larger accounts, more policies join the decision. Service control policies, permissions boundaries, and session policies
never grant anything: they set a **maximum**. A call must be allowed inside every one that applies. Level 04 is planned to
cover them. Between two accounts, the caller's account **and** the resource's account must both allow the call.

When is an explicit deny the right tool? When a rule must hold **whatever anybody else allows**: never delete invoices,
never accept unencrypted connections. For everything else, simply do not allow it.

## Example

The script is [`examples/policy-evaluation.sh`](examples/policy-evaluation.sh). `simulate-custom-policy` evaluates policy
documents that are not attached to anything. First, one policy that allows all of S3
([`allow-all-s3.json`](examples/policies/allow-all-s3.json)):

```bash
aws iam simulate-custom-policy --policy-input-list "$(cat allow-all-s3.json)" \
  --action-names s3:DeleteObject dynamodb:PutItem \
  --resource-arns arn:aws:s3:::lele-shop-assets/invoices/i01.txt \
  --query "EvaluationResults[].[EvalActionName, EvalDecision]" --output text
```

```text
s3:DeleteObject allowed
dynamodb:PutItem    implicitDeny
```

Nobody denied DynamoDB. Nobody allowed it either, and that is enough. Now add
[`deny-delete-invoices.json`](examples/policies/deny-delete-invoices.json):

```bash
aws iam simulate-custom-policy \
  --policy-input-list "$(cat allow-all-s3.json)" "$(cat deny-delete-invoices.json)" \
  --action-names s3:DeleteObject s3:GetObject \
  --resource-arns arn:aws:s3:::lele-shop-assets/invoices/i01.txt \
  --query "EvaluationResults[].[EvalActionName, EvalDecision]" --output text
```

```text
s3:DeleteObject explicitDeny
s3:GetObject    allowed
```

The first policy still says `s3:*`. The deny wins. Now for real, with the same deny in a **bucket policy**, and with the
administrator as the caller:

```bash
aws s3api put-bucket-policy --bucket lele-shop-assets --policy file://bucket-keep-invoices.json
aws s3api delete-object --bucket lele-shop-assets --key invoices/i02.txt || echo "exit code: $?"
aws s3api delete-object --bucket lele-shop-assets --key products/p01.txt && echo "product deleted"
```

```text
aws: [ERROR]: An error occurred (AccessDenied) when calling the DeleteObject operation: User: arn:aws:iam::000000000000:user/emulator is not authorized to perform: s3:DeleteObject on resource: "arn:aws:s3:::lele-shop-assets/invoices/i02.txt" with an explicit deny in a resource-based policy
exit code: 254
product deleted
```

Compare the ends of the error messages, because they tell you where to look:

| The message ends with | Meaning | What to do |
| --- | --- | --- |
| `because no identity-based policy allows ...` | Implicit deny | Add an allow |
| `with an explicit deny in a resource-based policy` | Somebody forbade it | Find that policy. Adding allows will not help |

Is the invoice safe from the administrator? No. They can remove the bucket policy first, and the script then does exactly
that. A deny protects against mistakes. Against administrators you need a limit they cannot edit, such as a service
control policy or S3 Object Lock.

## Common mistakes

- **Adding more allows to fix an explicit deny.** Read the end of the message first.
- **Denying with `"Principal": "*"` and no exception.** A deny on `s3:*` for everyone locks you out of your own bucket.
- **Trusting only the simulator.** `simulate-custom-policy` sees only the documents you give it, not bucket policies or
  organization limits.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--policy-evaluation).

## Further reading

- [Policy evaluation logic](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_evaluation-logic.html)
- [Test IAM policies with the policy simulator](https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies_testing-policies.html)
