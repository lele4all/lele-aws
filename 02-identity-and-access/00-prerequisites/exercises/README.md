# Exercises — 00 Prerequisites

Try the exercise before you open the solution.

## Exercise 1 — JSON for policies

Lesson: [JSON for policies](../01-json-for-policies.md)

Read this policy:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": ["s3:GetObject", "s3:PutObject"],
      "Resource": "arn:aws:s3:::lele-shop-assets"
    },
    {
      "Effect": "Allow",
      "Action": "sqs:SendMessage",
      "Resource": "arn:aws:sqs:us-east-1:000000000000:lele-shop-*"
    }
  ]
}
```

1. Say in plain words what the author wanted to allow.
2. One statement grants nothing. Which one, and how do you fix it?
3. Does the policy allow sending to a queue named `lele-shop-orders` in `sa-east-1`?
4. Does it allow reading messages from `lele-shop-orders` in `us-east-1`?

<details>
<summary>Solution</summary>

- **1.** Read and write the objects of `lele-shop-assets`, and send messages to every queue in `us-east-1` whose name
  starts with `lele-shop-`.
- **2.** The first one. `s3:GetObject` and `s3:PutObject` act on objects, but the ARN names the bucket. Use
  `arn:aws:s3:::lele-shop-assets/*`, or a narrower prefix such as `/products/*`.
- **3.** No. The region in the ARN is `us-east-1`, and nothing else mentions `sa-east-1`.
- **4.** No. Only `sqs:SendMessage` is allowed. Reading needs `sqs:ReceiveMessage`, and what is not allowed is denied.

</details>
