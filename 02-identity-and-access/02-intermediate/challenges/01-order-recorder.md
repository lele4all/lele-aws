# Challenge — Order recorder

The LeLe Shop has a Lambda function that reads an API token and records orders in a table. Its developer gave it
`AdministratorAccess` "to get it working". Replace that with exactly what the function needs, and prove that the rest is
denied.

## The function

The code is in [`order-recorder/app.py`](order-recorder/app.py). **Do not change it.** It tries six calls and reports the
result of each one. Two are its job. The other four stand for a bug or an attacker inside the function.

| Call | Must be |
| --- | --- |
| Read its own secret, `lele-shop/orders-api` | allowed |
| Write an order to the table `lele-orders` | allowed |
| Read another secret, `lele-shop/payroll` | denied |
| Change its own secret | denied |
| Scan all orders | denied |
| Delete an order | denied |

## Setup

With AWS Emulator running and the profile sourced, from the repository root:

```bash
cd 02-identity-and-access/02-intermediate/challenges/order-recorder
aws dynamodb create-table --table-name lele-orders \
  --attribute-definitions AttributeName=order_id,AttributeType=S \
  --key-schema AttributeName=order_id,KeyType=HASH --billing-mode PAY_PER_REQUEST
aws dynamodb wait table-exists --table-name lele-orders
aws secretsmanager create-secret --name lele-shop/orders-api --secret-string '{"token":"fake-token"}'
aws secretsmanager create-secret --name lele-shop/payroll --secret-string '{"token":"fake-payroll"}'
python3 -c "import zipfile; zipfile.ZipFile('/tmp/function.zip', 'w').write('app.py')"
```

Create a role named `lele-order-recorder` that only the Lambda service can assume. Then create the function and invoke it:

```bash
aws lambda create-function --function-name lele-order-recorder --runtime python3.13 --handler app.handler \
  --timeout 30 --zip-file fileb:///tmp/function.zip \
  --role arn:aws:iam::000000000000:role/lele-order-recorder \
  --environment "Variables={TABLE=lele-orders,SECRET=lele-shop/orders-api,OTHER_SECRET=lele-shop/payroll}"
aws lambda wait function-active-v2 --function-name lele-order-recorder
aws lambda invoke --function-name lele-order-recorder --cli-binary-format raw-in-base64-out \
  --payload '{"order_id":"1001"}' /tmp/answer.json
python3 -m json.tool /tmp/answer.json
```

With no permissions, every line says `AccessDeniedException`. That is your starting point.

## Requirements

1. The role trusts `lambda.amazonaws.com` and nothing else.
2. The permissions policy has no `*` as an action and no `*` as a whole resource.
3. The policy names one secret and one table by ARN.
4. The function can write its own logs, to its own log group only.
5. The policy lives in a JSON file that you could put in a pull request.

## Acceptance criteria

- `read own secret` and `write order` answer `ok`. The other four answer `AccessDeniedException`.
- `aws dynamodb get-item --table-name lele-orders --key '{"order_id":{"S":"1001"}}'` returns the order when you run it as
  the administrator.
- `aws iam simulate-principal-policy` for the role answers `implicitDeny` for `dynamodb:Scan` on the table.
- You can say, for each statement, which call fails without it.

## Going further

- Delete the secret and create it again with the same name. Does your policy still work? Look at the end of the ARN.
- Add an explicit deny that protects the payroll secret, even if somebody attaches a broader policy later.
- Encrypt the secret with a customer managed KMS key. Which permission is missing now on real AWS?

## Cleanup

Delete the function, the role's policies, the role, both secrets, and the table, or restart the emulator.

No solution is provided. Share your policy in
[Discussions](https://github.com/lele4all/lele-playground/discussions) if you want feedback.
