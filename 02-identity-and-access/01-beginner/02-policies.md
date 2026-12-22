# Policies: who can do what

A new identity can do nothing. Permissions come from policies, and a policy can sit in two places: on the **identity** that
calls, or on the **resource** that is called. This lesson uses both.

## Learning objectives

- Tell identity-based and resource-based policies apart.
- Choose between AWS managed, customer managed, and inline policies.
- Give a group access to one prefix of a bucket, and test it as a member.

## Explanation

```mermaid
flowchart LR
  ana["User ana"] -->|"s3:GetObject"| object["Object in lele-shop-assets"]
  idp["Identity-based policy<br/>on ana's group:<br/>what may I do?"] -.-> ana
  rbp["Resource-based policy<br/>on the bucket:<br/>who may use me?"] -.-> object
```

| | Identity-based | Resource-based |
| --- | --- | --- |
| Attached to | A user, group, or role | A bucket, queue, key, secret, function, and others |
| Has a `Principal` | No: it is the identity itself | Yes: it must say who |
| Typical use | What a team or an application may do | Letting another account or an AWS service in |

Within **one account**, an allow in either place is enough. **Between accounts**, both sides must allow it.

Identity-based policies come in three forms:

| Form | What it is | Use it when |
| --- | --- | --- |
| **AWS managed** | Written and updated by AWS, such as `ReadOnlyAccess` | You are exploring. They are usually broader than you need |
| **Customer managed** | Yours, with its own ARN and versions, attached to many identities | The normal choice |
| **Inline** | Written inside one identity and deleted with it | The policy makes sense for that identity only |

## Example

The script is [`examples/policies.sh`](examples/policies.sh). Ana starts with nothing:

```bash
aws s3 cp s3://lele-shop-assets/products/p01.txt - --profile ana || echo "exit code: $?"
```

```text
download failed: s3://lele-shop-assets/products/p01.txt to - An error occurred (403) when calling the HeadObject operation: Forbidden
exit code: 1
```

Create a managed policy from [`read-products.json`](examples/policies/read-products.json), attach it to a group, and add Ana:

```bash
aws iam create-policy --policy-name lele-read-products \
  --policy-document file://read-products.json --query Policy.Arn --output text
aws iam create-group --group-name lele-catalog-team --query Group.Arn --output text
aws iam attach-group-policy --group-name lele-catalog-team \
  --policy-arn arn:aws:iam::000000000000:policy/lele-read-products
aws iam add-user-to-group --group-name lele-catalog-team --user-name ana
aws s3 cp s3://lele-shop-assets/products/p01.txt - --profile ana
```

```text
arn:aws:iam::000000000000:policy/lele-read-products
arn:aws:iam::000000000000:group/lele-catalog-team
product 01
```

The policy covers `products/` only, so an invoice is still refused:

```bash
aws s3api get-object --bucket lele-shop-assets --key invoices/i01.txt /dev/null --profile ana || echo "exit code: $?"
```

```text
aws: [ERROR]: An error occurred (AccessDenied) when calling the GetObject operation: User: arn:aws:iam::000000000000:user/ana is not authorized to perform: s3:GetObject on resource: "arn:aws:s3:::lele-shop-assets/invoices/i01.txt" because no identity-based policy allows the s3:GetObject action
exit code: 254
```

Read that message slowly: it names **who**, **which action**, **which resource**, and **why**. It is a complete recipe for
the missing permission.

Now allow it from the other side. [`bucket-policy.json`](examples/policies/bucket-policy.json) is attached to the bucket and
names Ana as the `Principal`:

```bash
aws s3api put-bucket-policy --bucket lele-shop-assets --policy file://bucket-policy.json
aws s3 cp s3://lele-shop-assets/invoices/i01.txt - --profile ana
aws iam list-attached-user-policies --user-name ana --query "AttachedPolicies" --output json
```

```text
invoice 01
[]
```

Ana can read the invoice although nothing is attached to her directly. When you ask "why can this person do that?", look at
the user, at the groups, **and** at the resource.

## Common mistakes

- **Attaching policies to users one by one.** Attach them to groups or roles, or nobody will know who has what in a year.
- **Starting from `"Action": "*"`** and planning to reduce it later. Later never comes.
- **Making a bucket public to fix an `AccessDenied`.** Name the principal that needs it.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--policies).

## Further reading

- [Policies and permissions in IAM](https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies.html)
- [Identity-based and resource-based policies](https://docs.aws.amazon.com/IAM/latest/UserGuide/access_policies_identity-vs-resource.html)
