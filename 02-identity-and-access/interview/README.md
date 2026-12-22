# Interview preparation — Identity and access

Ten questions interviewers ask about IAM, encryption, and secrets, from junior to senior roles. For each one: the reasoning
a good answer shows, a common wrong answer, and the follow-up you are likely to get.

Try to answer out loud before you read. IAM questions reward precision: say **who**, **what**, and **on which resource**.

| # | Question | Level |
| --- | --- | --- |
| 1 | [User versus role](#1-what-is-the-difference-between-an-iam-user-and-an-iam-role) | 01 |
| 2 | [Trust policy versus permissions policy](#2-what-is-the-difference-between-a-trust-policy-and-a-permissions-policy) | 01 |
| 3 | [Identity-based versus resource-based](#3-when-would-you-use-a-resource-based-policy) | 01 |
| 4 | [A leaked access key](#4-an-access-key-was-pushed-to-a-public-repository-what-do-you-do) | 01 |
| 5 | [Credentials for CI](#5-how-should-a-github-actions-pipeline-get-access-to-aws) | 01 |
| 6 | [Policy evaluation](#6-how-does-aws-decide-when-several-policies-apply) | 02 |
| 7 | [Debugging AccessDenied](#7-an-application-gets-accessdenied-but-its-policy-looks-right-how-do-you-debug-it) | 02 |
| 8 | [Least privilege](#8-how-do-you-reach-least-privilege-for-an-application-that-already-runs-as-administrator) | 02 |
| 9 | [Envelope encryption](#9-what-is-envelope-encryption-and-why-does-aws-use-it) | 02 |
| 10 | [Secrets Manager or Parameter Store](#10-secrets-manager-or-parameter-store) | 02 |

## 1. What is the difference between an IAM user and an IAM role?

**A good answer:** a user is one identity with long-lived credentials: a password or access keys. A role has permissions but
no credentials of its own. Whoever is trusted assumes it and gets **temporary** credentials from STS. Roles are the default
for applications, AWS services, other accounts, and people who sign in through IAM Identity Center. Users are a last resort.

**Common wrong answer:** "Users are for people and roles are for services." People should use roles too.

**Follow-ups:** What does STS return? (A key ID, a secret key, a session token, and an expiration.) How does an EC2 instance
get its credentials? (From its role, through the instance metadata service, and the SDK renews them.)

## 2. What is the difference between a trust policy and a permissions policy?

**A good answer:** both belong to a role. The trust policy says **who may assume** it and has a `Principal`. The permissions
policies say **what the session may do**. Assuming fails if the first is wrong; every later call fails if the second is.
Naming the account root in a trust policy delegates the decision to that account, whose users then need an identity-based
policy that allows `sts:AssumeRole`.

**Common wrong answer:** "`arn:aws:iam::123456789012:root` means only the root user can assume it." It means the account.

**Follow-ups:** How do you let a partner assume a role safely? (Trust their account and require an external ID, which
prevents the confused deputy problem.) How long does a session last? (One hour by default, up to the role's maximum of at
most 12 hours.)

## 3. When would you use a resource-based policy?

**A good answer:** when access is easier to describe from the resource's side: letting another account in, letting an AWS
service call you (S3 invoking a Lambda function), or a rule that must hold for every caller, such as "TLS only". In one
account, an allow on either side is enough; between accounts, both sides must allow. KMS keys are special: the key policy
must allow access, directly or by delegating to IAM.

**Common wrong answer:** "It is the same thing, written in another place." It has a `Principal`, and it is what makes
cross-account access possible without assuming a role.

**Follow-ups:** Which services support them? (S3, SQS, SNS, Lambda, KMS, Secrets Manager, and others.) What is the advantage
over a cross-account role? (The caller keeps its own permissions while using the resource.)

## 4. An access key was pushed to a public repository. What do you do?

**A good answer:** deactivate the key at once, before investigating. Then use CloudTrail to see what it did in every region,
remove anything the attacker created (users, keys, roles, instances), revoke active role sessions, delete the key, and check
the bill. Afterwards remove the cause: replace the key with a role, and add secret scanning before commits.

**Common wrong answer:** "Delete the commit" or "make the repository private." The key was copied within minutes.

**Follow-ups:** Why deactivate before deleting? (It stops the key as fast, and can be undone if it was the wrong one.) Is
the attacker out once the key is inactive? (Not necessarily: role sessions started with it stay valid until they expire or
are revoked.)

## 5. How should a GitHub Actions pipeline get access to AWS?

**A good answer:** with OIDC federation, not stored keys. The account trusts GitHub's OIDC provider, the job presents its
signed token, and STS returns credentials for a role. The trust policy must restrict the repository and the branch or
environment through the token's `sub` claim. The role has only the permissions of that deployment.

**Common wrong answer:** "Store the access keys as repository secrets and rotate them." It works, and leaves a long-lived key
in another system.

**Follow-ups:** What goes wrong if the `sub` condition is missing? (Any repository on GitHub could assume the role.) Would
you use one role for pull requests and deployments? (No: read-only for pull requests, write only from the protected branch.)

## 6. How does AWS decide when several policies apply?

**A good answer:** everything starts implicitly denied; any allow lifts that; any explicit deny wins over all allows. Order
and specificity do not matter. Service control policies, permissions boundaries, and session policies grant nothing: they
cap what the others can allow, so the call must be allowed within each of them.

**Common wrong answer:** "The most specific policy wins," as with firewall or routing rules.

**Follow-ups:** An SCP allows S3 and the user has no policies: can they read? (No, an SCP grants nothing.) When do you write
an explicit deny? (For rules that must survive someone else's broad allow.)

## 7. An application gets AccessDenied, but its policy looks right. How do you debug it?

**A good answer:** first find out who is calling, with `aws sts get-caller-identity`: it is often another role. Then read the
message: action, resource, and reason. "No identity-based policy allows" means a missing allow; "explicit deny" means finding
the policy that denies. Then check the usual suspects: a bucket ARN where an object ARN is needed, a condition that does not
match, the KMS key of an encrypted object, a resource policy, an SCP or boundary. Confirm with the policy simulator and
CloudTrail.

**Common wrong answer:** "Attach `AdministratorAccess` to see if it is a permission problem." You already know that it is.

**Follow-ups:** S3 allows the read, but the object is encrypted with a customer managed key: what is missing? (`kms:Decrypt`
on the key.) The simulator says allowed, and the call fails: why? (The simulator may not see resource policies or the real
values of the conditions.)

## 8. How do you reach least privilege for an application that already runs as administrator?

**A good answer:** measure, then replace. Use CloudTrail or IAM Access Analyzer to see which actions it used over a full
business cycle, including month-end jobs. Write a policy with those actions and concrete ARNs, test it in staging with the
whole test suite, then switch production with an easy way back and an alarm on `AccessDenied`. Review unused permissions
regularly.

**Common wrong answer:** "Remove permissions until something breaks," in production.

**Follow-ups:** What do you miss if you look at one week only? (Rare jobs, failover, and disaster recovery.) How do you stop
developers from creating over-powered roles? (Permissions boundaries, and policy checks in CI.)

## 9. What is envelope encryption, and why does AWS use it?

**A good answer:** data is encrypted with a data key, and the data key is encrypted with a KMS key. Only the small encrypted
data key travels to KMS. That gives speed, because bulk encryption is local; removes the 4 KB limit; and keeps control,
because nobody can read the data without permission to decrypt the data key. S3, EBS, and RDS work this way with KMS.

**Common wrong answer:** "It means encrypting twice for more security." The second layer protects the key, not the data.

**Follow-ups:** What happens to old data after a key rotation? (Nothing: KMS keeps the old key material and still decrypts
it.) What does the encryption context add? (It ties the ciphertext to a purpose, and shows up in the audit log.)

## 10. Secrets Manager or Parameter Store?

**A good answer:** Secrets Manager for credentials that need scheduled rotation, access from other accounts, or a recovery
window. Parameter Store for configuration, and for simple secrets as `SecureString`, at no charge for standard parameters.
Either way, the application reads the value at run time through its role, caches it, and never logs it.

**Common wrong answer:** "Parameter Store is not secure." A `SecureString` is encrypted with KMS and protected by IAM. The
differences are rotation, sharing, and price.

**Follow-ups:** What does it cost to keep 200 secrets? (About USD 80 a month in Secrets Manager, at USD 0.40 each.) What does
your application do right after a rotation? (On an authentication failure, refresh the cached secret and try once more.)
