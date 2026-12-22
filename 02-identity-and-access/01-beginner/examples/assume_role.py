"""Assume a role in Python: ask STS for temporary credentials and build a client from them.

Run from the repository root after setup-identity-lab.sh. The role is created and deleted here,
so that the script runs on its own; in real projects, infrastructure code creates roles.
"""

import json
from pathlib import Path

import boto3
from botocore.exceptions import ClientError

POLICIES = Path(__file__).parent / "policies"
ROLE = "lele-catalog-reader-py"

admin_iam = boto3.client("iam")
role_arn = admin_iam.create_role(
    RoleName=ROLE, AssumeRolePolicyDocument=(POLICIES / "trust-ana.json").read_text()
)["Role"]["Arn"]
admin_iam.put_role_policy(
    RoleName=ROLE, PolicyName="read-products", PolicyDocument=(POLICIES / "read-products.json").read_text()
)

try:
    ana = boto3.Session(profile_name="ana")
    answer = ana.client("sts").assume_role(RoleArn=role_arn, RoleSessionName="ana-script", DurationSeconds=900)
    credentials = answer["Credentials"]
    print("Session:", answer["AssumedRoleUser"]["Arn"])
    print("Fields:", json.dumps(sorted(credentials)))

    s3 = boto3.client(
        "s3",
        aws_access_key_id=credentials["AccessKeyId"],
        aws_secret_access_key=credentials["SecretAccessKey"],
        aws_session_token=credentials["SessionToken"],
    )
    print("Read:", s3.get_object(Bucket="lele-shop-assets", Key="products/p01.txt")["Body"].read().decode().strip())
    try:
        s3.put_object(Bucket="lele-shop-assets", Key="products/p02.txt", Body=b"product 02\n")
    except ClientError as error:
        print("Write:", error.response["Error"]["Code"])
finally:
    admin_iam.delete_role_policy(RoleName=ROLE, PolicyName="read-products")
    admin_iam.delete_role(RoleName=ROLE)
