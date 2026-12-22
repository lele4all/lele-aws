# JSON for policies

An IAM policy is a JSON document that answers four questions: is it **allowed or denied**, to do **what**, on **which
resource**, and **under which conditions**. Reading one fluently is half of working with IAM.

## Learning objectives

- Name the elements of a policy statement and what each one means.
- Explain what a wildcard and a condition do.
- Check that a document is valid JSON and a valid policy.

## Explanation

This is [`read-products.json`](examples/policies/read-products.json). You will use it again in the next level:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "ReadProductImages",
      "Effect": "Allow",
      "Action": "s3:GetObject",
      "Resource": "arn:aws:s3:::lele-shop-assets/products/*"
    },
    {
      "Sid": "ListProductImages",
      "Effect": "Allow",
      "Action": "s3:ListBucket",
      "Resource": "arn:aws:s3:::lele-shop-assets",
      "Condition": {
        "StringLike": { "s3:prefix": "products/*" }
      }
    }
  ]
}
```

| Element | Meaning | Notes |
| --- | --- | --- |
| `Version` | The version of the policy **language** | Always `2012-10-17`. It is not the date of your policy |
| `Statement` | A list of rules | Each one is evaluated on its own |
| `Sid` | A name for the statement | Optional. Use it to say why the rule exists |
| `Effect` | `Allow` or `Deny` | Anything not mentioned is denied |
| `Action` | `service:Operation`, one or a list | `s3:Get*` matches every operation that starts with `Get` |
| `Resource` | One ARN or a list | `*` matches any characters, including `/` |
| `Condition` | When the statement applies | An operator (`StringLike`), a key (`s3:prefix`), and values |
| `Principal` | **Who** | Only in resource-based and trust policies, never in identity policies |

In plain words: "allow downloading objects under `products/`, and allow listing the bucket, but only when the listing asks
for `products/`".

Look at the two resources. `s3:GetObject` works on **objects**, so its ARN ends in `/products/*`. `s3:ListBucket` works on
the **bucket**, so its ARN has no `/`. Mixing them up is the most common S3 policy mistake: the policy is accepted, and the
call is still denied. The
[Service Authorization Reference](https://docs.aws.amazon.com/service-authorization/latest/reference/reference_policies_actions-resources-contextkeys.html)
lists the resource type of every action.

JSON itself has a few strict rules: double quotes only, no comma after the last element, and no comments.

## Example

The script is [`examples/check-policy.sh`](examples/check-policy.sh). Run it from the repository root:

```bash
bash 02-identity-and-access/00-prerequisites/examples/check-policy.sh
```

It first checks that the file is valid JSON, then prints one line per statement:

```text
valid JSON
ReadProductImages | Allow | s3:GetObject | arn:aws:s3:::lele-shop-assets/products/*
ListProductImages | Allow | s3:ListBucket | arn:aws:s3:::lele-shop-assets
```

Valid JSON is not enough. The script then misspells `Action` as `Acton` and tries both documents with IAM:

```bash
aws iam create-policy --policy-name lele-read-products \
  --policy-document file://read-products.json --query Policy.Arn --output text
python3 -m json.tool /tmp/lele-broken-policy.json > /dev/null && echo "valid JSON"
aws iam create-policy --policy-name lele-broken \
  --policy-document file:///tmp/lele-broken-policy.json || echo "exit code: $?"
```

```text
arn:aws:iam::000000000000:policy/lele-read-products
valid JSON
aws: [ERROR]: An error occurred (MalformedPolicyDocument) when calling the CreatePolicy operation: Policy statement must contain actions.
exit code: 254
```

`file://` tells the CLI to read the value from a file. Keep policies in files: they can be reviewed, versioned, and reused.

IAM checks the grammar only. It accepts an action that does not exist or a bucket name with a typo, and the policy then
grants nothing. Always test a policy by using it, as the next level does.

## Exercise

Do [exercise 1](exercises/README.md#exercise-1--json-for-policies).

## Further reading

- [IAM JSON policy elements reference](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_elements.html)
