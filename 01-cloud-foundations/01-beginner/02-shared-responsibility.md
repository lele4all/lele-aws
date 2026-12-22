# The shared responsibility model

AWS secures the cloud; you secure what you put **in** the cloud. Almost every AWS security incident in the news is on
the customer's side of that line: a public bucket, a leaked access key, an open database port. This lesson draws the line
so that you know which mistakes are yours to prevent.

## Learning objectives

- Explain the shared responsibility model in one sentence and with examples.
- Say how the line moves between EC2, a managed database, and Lambda.
- Name the customer-side mistakes that cause most cloud incidents.

## Explanation

```mermaid
flowchart TB
    subgraph you["You: security IN the cloud"]
        data["Your data and who can read it"]
        iam["Identities, permissions, and access keys"]
        config["Service configuration: bucket policies, security groups, encryption settings"]
        code["Your application code and its dependencies"]
    end
    subgraph aws["AWS: security OF the cloud"]
        hw["Data centers, hardware, and global network"]
        virt["Virtualization and the services' own software"]
    end
    you --- aws
```

How much is yours depends on how managed the service is:

| You run | AWS manages | You still manage |
| --- | --- | --- |
| A virtual machine on **EC2** | Hardware, hypervisor | Operating system patches, firewall rules, the software you install, your data |
| A database on **RDS** | Hardware, operating system, database engine patches, backups you enable | Who can connect, network rules, encryption choice, your data and schema |
| A function on **Lambda** | Hardware, operating system, runtime patches, scaling | Your code and its libraries, the function's permissions, your data |
| Objects in **S3** | Storage durability and the service itself | Who can read and write each bucket, encryption settings, what you upload |

The more managed the service, the less you patch, but **identities, permissions, configuration, and data are always yours**.

## The usual customer-side mistakes

1. **Public data.** A bucket or snapshot readable by anyone. S3 now blocks public access by default; turning that off is
   a decision you must justify.
2. **Leaked credentials.** Long-lived access keys committed to Git or pasted in chat. Topic
   [02-identity-and-access](../../02-identity-and-access/README.md) teaches roles and temporary credentials instead.
3. **Too many permissions.** Policies with `"Action": "*"`. One leaked key then controls the whole account.
4. **Open network ports.** A security group that allows `0.0.0.0/0` on a database port.
   Topic [04-networking](../../04-networking/README.md) covers this.
5. **No logs.** Without CloudTrail and service logs you cannot tell what happened.

None of these are bugs in AWS. Each one is a configuration that AWS allowed because you asked for it.

## What the emulator does and does not show

AWS Emulator returns the same validation errors as AWS and checks permissions on each call, although not in every case as
strictly as AWS does. It has no internet-facing endpoints: a bucket you "make public" on the emulator is still only on your
computer. Lessons say where real AWS behaves differently.

## Exercise

Do [exercise 2](exercises/README.md#exercise-2--shared-responsibility).

## Further reading

- [Shared responsibility model](https://aws.amazon.com/compliance/shared-responsibility-model/) on aws.amazon.com.
