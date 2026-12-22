# Exercises — 01 Beginner

One exercise per lesson. Run [`setup-identity-lab.sh`](../examples/setup-identity-lab.sh) first, and try each exercise
before you open the solution. Run the commands from the repository root.

## Exercise 1 — Identities

Lesson: [Identities: root, users, groups, and roles](../01-identities.md)

1. Create a group `lele-billing-team`, add Ana to it, and try to delete the group. What happens?
2. Try to delete the user `ana`. What does AWS want you to do first, and why is that a good rule?
3. Choose an identity for each case: a new developer in a company; a Lambda function that resizes images; an auditor from
   another company who needs access for two weeks.

<details>
<summary>Solution</summary>

```bash
aws iam create-group --group-name lele-billing-team
aws iam add-user-to-group --group-name lele-billing-team --user-name ana
aws iam delete-group --group-name lele-billing-team
aws iam delete-user --user-name ana
aws iam remove-user-from-group --group-name lele-billing-team --user-name ana
aws iam delete-group --group-name lele-billing-team
```

```text
aws: [ERROR]: An error occurred (DeleteConflict) when calling the DeleteGroup operation: Cannot delete entity, must remove users from group first.
aws: [ERROR]: An error occurred (DeleteConflict) when calling the DeleteUser operation: Cannot delete entity, must delete access keys first.
```

- **1.** `DeleteConflict`: a group with members cannot be deleted.
- **2.** The access keys must go first. You are forced to see which credentials exist before the user disappears.
- **3.** The developer: a sign-in through IAM Identity Center that gives them a role. The function: a role that trusts
  `lambda.amazonaws.com`. The auditor: a role with read-only permissions that trusts the auditor's account. None of them
  needs an IAM user.

</details>

## Exercise 2 — Policies

Lesson: [Policies: who can do what](../02-policies.md)

1. Write an inline policy that lets Ana **upload** files under `uploads/ana/` in `lele-shop-assets`, and nothing else.
2. Prove that she can upload there and cannot upload under `uploads/bruno/`.
3. Can she download the file she just uploaded? Explain the answer before you try.

<details>
<summary>Solution</summary>

Save as `upload-own-folder.json`:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "s3:PutObject",
      "Resource": "arn:aws:s3:::lele-shop-assets/uploads/ana/*"
    }
  ]
}
```

```bash
aws iam put-user-policy --user-name ana --policy-name upload-own-folder --policy-document file://upload-own-folder.json
echo "photo" | aws s3 cp - s3://lele-shop-assets/uploads/ana/photo.txt --profile ana && echo "uploaded"
echo "photo" | aws s3 cp - s3://lele-shop-assets/uploads/bruno/photo.txt --profile ana
aws s3 cp s3://lele-shop-assets/uploads/ana/photo.txt - --profile ana
aws iam delete-user-policy --user-name ana --policy-name upload-own-folder
```

```text
uploaded
upload failed: - to s3://lele-shop-assets/uploads/bruno/photo.txt An error occurred (AccessDenied) when calling the PutObject operation: User: arn:aws:iam::000000000000:user/ana is not authorized to perform: s3:PutObject on resource: "arn:aws:s3:::lele-shop-assets/uploads/bruno/photo.txt" because no identity-based policy allows the s3:PutObject action
download failed: s3://lele-shop-assets/uploads/ana/photo.txt to - An error occurred (403) when calling the HeadObject operation: Forbidden
```

- **3.** No. Uploading is `s3:PutObject` and downloading is `s3:GetObject`. In IAM, having created something gives you no
  right to read it.

</details>

## Exercise 3 — Roles and temporary credentials

Lesson: [Roles and temporary credentials](../03-roles-and-temporary-credentials.md)

1. Create a role `lele-exercise-role` that trusts Ana and has the `read-products.json` policy.
2. Assume it as Ana and put the three credentials in environment variables. Check who you are.
3. Unset only `AWS_SESSION_TOKEN` and check again. What does AWS answer?
4. Put the token back and list the IAM users. Why is it denied, although your normal identity is an administrator?

<details>
<summary>Solution</summary>

```bash
cd 02-identity-and-access/01-beginner/examples/policies
aws iam create-role --role-name lele-exercise-role \
  --assume-role-policy-document file://trust-ana.json --query Role.Arn --output text
aws iam put-role-policy --role-name lele-exercise-role --policy-name read-products \
  --policy-document file://read-products.json

read -r AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN < <(aws sts assume-role \
  --role-arn arn:aws:iam::000000000000:role/lele-exercise-role --role-session-name exercise --profile ana \
  --query "Credentials.[AccessKeyId, SecretAccessKey, SessionToken]" --output text)
export AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN
aws sts get-caller-identity --query Arn --output text

saved=$AWS_SESSION_TOKEN; unset AWS_SESSION_TOKEN
aws sts get-caller-identity
export AWS_SESSION_TOKEN=$saved
aws iam list-users

unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN saved
aws iam delete-role-policy --role-name lele-exercise-role --policy-name read-products
aws iam delete-role --role-name lele-exercise-role
cd -
```

```text
arn:aws:sts::000000000000:assumed-role/lele-exercise-role/exercise
aws: [ERROR]: An error occurred (InvalidClientTokenId) when calling the GetCallerIdentity operation: The security token included in the request is invalid.
aws: [ERROR]: An error occurred (AccessDenied) when calling the ListUsers operation: User: arn:aws:sts::000000000000:assumed-role/lele-exercise-role/exercise is not authorized to perform: iam:ListUsers on resource: arn:aws:iam::000000000000:user/ because no identity-based policy allows the iam:ListUsers action.
```

- **3.** `InvalidClientTokenId`: temporary credentials work only with their session token.
- **4.** While the variables are set, you **are** the role, with the role's permissions only. Remember to unset them:
  environment variables beat the files, so every later command would run as the role.

</details>

## Exercise 4 — Access keys

Lesson: [Why long-lived access keys are a risk](../04-access-keys.md)

1. Create a second access key for Ana, then try to create a third. Why does AWS allow exactly two?
2. Write down the steps to replace a key without stopping the application that uses it.
3. A colleague committed a key to a public repository, noticed at once, and deleted the commit. Is it fixed?

<details>
<summary>Solution</summary>

```bash
aws iam create-access-key --user-name ana --query AccessKey.Status --output text
aws iam create-access-key --user-name ana
aws iam list-access-keys --user-name ana --query "AccessKeyMetadata[].Status" --output text
```

```text
Active
aws: [ERROR]: An error occurred (LimitExceeded) when calling the CreateAccessKey operation: Cannot exceed quota for AccessKeysPerUser: 2
Active  Active
```

- **1.** Two is what a rotation needs: the old key and the new one, side by side for a while.
- **2.** Create the second key; deploy it to the application; check with `get-access-key-last-used` that the old one is no
  longer used; deactivate the old key; wait; delete it. Then plan to replace the key with a role.
- **3.** No. Public commits are scanned within minutes, and the commit can often still be reached. Deactivate the key, check
  CloudTrail, and delete the key.

Finish the level with `bash 02-identity-and-access/01-beginner/examples/cleanup-identity-lab.sh`.

</details>
