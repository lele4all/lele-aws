"""Check which AWS operations the lessons need work on the current local emulator.

The script runs one small scenario per lesson area against whatever endpoint the
standard AWS environment variables point to (``AWS_ENDPOINT_URL`` and friends), so the
same file checks AWS Emulator, Moto, or LocalStack. It prints a Markdown table and exits
with status 1 if any check fails.

Usage:
    source emulator/<profile>.env      # or export the variables yourself
    python emulator/check-compatibility.py [--profile NAME] [--lambda-endpoint URL]

``--profile`` reads the expected failures for that emulator from ``known-gaps.json``. Only
unexpected failures make the script fail, and known gaps that start passing are reported.

``--lambda-endpoint`` is the emulator address as seen from inside a Lambda container.
It is passed to the function as ``AWS_ENDPOINT_URL`` so the function can call DynamoDB.
"""

from __future__ import annotations

import argparse
import io
import json
import os
import sys
import time
import traceback
import urllib.request
import uuid
import zipfile
from collections.abc import Callable

import boto3
from botocore.config import Config
from botocore.exceptions import ClientError

RUN = uuid.uuid4().hex[:8]
CONFIG = Config(retries={"max_attempts": 2, "mode": "standard"})
RESULTS: list[tuple[str, str, str, str]] = []

LAMBDA_TRUST = {
    "Version": "2012-10-17",
    "Statement": [
        {"Effect": "Allow", "Principal": {"Service": "lambda.amazonaws.com"}, "Action": "sts:AssumeRole"}
    ],
}

# What the function's execution role needs: logs, the table, and the trigger queue.
LAMBDA_PERMISSIONS = {
    "Version": "2012-10-17",
    "Statement": [
        {"Effect": "Allow", "Action": ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"], "Resource": "*"},
        {"Effect": "Allow", "Action": ["dynamodb:PutItem"], "Resource": "*"},
        {"Effect": "Allow", "Action": ["sqs:ReceiveMessage", "sqs:DeleteMessage", "sqs:GetQueueAttributes"], "Resource": "*"},
    ],
}

HANDLER = """
import json
import os
import urllib.parse

import boto3


def handler(event, context):
    records = event.get("Records", [])
    if not records:
        return {"statusCode": 200, "body": json.dumps({"echo": event.get("name", "lele")})}
    table = boto3.resource("dynamodb").Table(os.environ["TABLE"])
    for record in records:
        if "s3" not in record:
            continue  # an SQS message: nothing to store
        key = urllib.parse.unquote_plus(record["s3"]["object"]["key"])
        table.put_item(Item={"pk": key, "size": record["s3"]["object"].get("size", 0)})
    return {"processed": len(records)}
"""


def client(service: str):
    return boto3.client(service, config=CONFIG)


def check(topic: str, name: str) -> Callable[[Callable[[], None]], Callable[[], None]]:
    def decorator(func: Callable[[], None]) -> Callable[[], None]:
        def run() -> None:
            try:
                func()
                RESULTS.append((topic, name, "pass", ""))
            except KeyError as error:
                if error.args and error.args[0] in PREREQUISITES:
                    RESULTS.append((topic, name, "skip", f"needs the check that creates {error.args[0]}"))
                    return
                RESULTS.append((topic, name, "FAIL", f"KeyError: {error}"))
            except Exception as error:  # noqa: BLE001 - report every failure, keep going
                detail = f"{type(error).__name__}: {error}".replace("|", "/").replace("\n", " ")
                RESULTS.append((topic, name, "FAIL", detail[:160]))
                if os.environ.get("CHECK_VERBOSE"):
                    traceback.print_exc()

        CHECKS.append(run)
        return run

    return decorator


CHECKS: list[Callable[[], None]] = []
STATE: dict[str, str] = {}
PREREQUISITES = {"bucket", "policy_arn", "table", "vpc", "function", "lambda_role", "queue_url", "queue_arn"}


def expect_error(code: str, func: Callable[[], object]) -> None:
    try:
        func()
    except ClientError as error:
        got = error.response["Error"]["Code"]
        if got != code:
            raise AssertionError(f"expected {code}, got {got}") from error
        return
    raise AssertionError(f"expected {code}, call succeeded")


def wait_for(predicate: Callable[[], bool], seconds: int = 30) -> None:
    deadline = time.time() + seconds
    while time.time() < deadline:
        if predicate():
            return
        time.sleep(1)
    raise TimeoutError(f"condition not met in {seconds} s")


# --- 01-cloud-foundations -------------------------------------------------------------


@check("01", "STS get-caller-identity")
def sts_identity() -> None:
    identity = client("sts").get_caller_identity()
    assert identity["Account"].isdigit()


@check("01", "S3 create bucket, put, get, list")
def s3_basics() -> None:
    s3 = client("s3")
    bucket = f"lele-check-{RUN}"
    s3.create_bucket(Bucket=bucket)
    s3.put_object(Bucket=bucket, Key="hello.txt", Body=b"hello")
    assert s3.get_object(Bucket=bucket, Key="hello.txt")["Body"].read() == b"hello"
    assert s3.list_objects_v2(Bucket=bucket)["KeyCount"] == 1
    STATE["bucket"] = bucket


@check("01", "S3 pagination and tagging")
def s3_pagination_tagging() -> None:
    s3 = client("s3")
    bucket = STATE["bucket"]
    for i in range(5):
        s3.put_object(Bucket=bucket, Key=f"page/{i}.txt", Body=b"x")
    pages = list(s3.get_paginator("list_objects_v2").paginate(Bucket=bucket, Prefix="page/", PaginationConfig={"PageSize": 2}))
    assert len(pages) == 3, f"got {len(pages)} pages"
    s3.put_bucket_tagging(Bucket=bucket, Tagging={"TagSet": [{"Key": "project", "Value": "lele"}]})
    assert s3.get_bucket_tagging(Bucket=bucket)["TagSet"][0]["Value"] == "lele"


@check("01", "S3 reserved bucket name rejected")
def s3_invalid_name() -> None:
    expect_error("InvalidBucketName", lambda: client("s3").create_bucket(Bucket="Not_Valid"))


# --- 02-identity-and-access -----------------------------------------------------------


@check("02", "IAM users, groups, managed policies")
def iam_basics() -> None:
    iam = client("iam")
    policy = iam.create_policy(
        PolicyName=f"lele-read-{RUN}",
        PolicyDocument=json.dumps(
            {"Version": "2012-10-17", "Statement": [{"Effect": "Allow", "Action": "s3:GetObject", "Resource": "*"}]}
        ),
    )["Policy"]["Arn"]
    iam.create_group(GroupName=f"lele-readers-{RUN}")
    iam.attach_group_policy(GroupName=f"lele-readers-{RUN}", PolicyArn=policy)
    iam.create_user(UserName=f"lele-user-{RUN}")
    iam.add_user_to_group(GroupName=f"lele-readers-{RUN}", UserName=f"lele-user-{RUN}")
    groups = iam.list_groups_for_user(UserName=f"lele-user-{RUN}")["Groups"]
    assert groups[0]["GroupName"] == f"lele-readers-{RUN}"
    STATE["policy_arn"] = policy


@check("02", "IAM role and STS assume-role")
def iam_role() -> None:
    iam = client("iam")
    account = client("sts").get_caller_identity()["Account"]
    trust = {
        "Version": "2012-10-17",
        "Statement": [{"Effect": "Allow", "Principal": {"AWS": f"arn:aws:iam::{account}:root"}, "Action": "sts:AssumeRole"}],
    }
    role = iam.create_role(RoleName=f"lele-role-{RUN}", AssumeRolePolicyDocument=json.dumps(trust))["Role"]["Arn"]
    creds = client("sts").assume_role(RoleArn=role, RoleSessionName="lele")["Credentials"]
    assert creds["AccessKeyId"] and creds["SessionToken"]


@check("02", "IAM policy simulation (simulate-custom-policy)")
def iam_simulate() -> None:
    document = json.dumps(
        {"Version": "2012-10-17", "Statement": [{"Effect": "Allow", "Action": "s3:GetObject", "Resource": "*"}]}
    )
    results = client("iam").simulate_custom_policy(PolicyInputList=[document], ActionNames=["s3:GetObject", "s3:PutObject"])
    decisions = {r["EvalActionName"]: r["EvalDecision"] for r in results["EvaluationResults"]}
    assert decisions == {"s3:GetObject": "allowed", "s3:PutObject": "implicitDeny"}, decisions


@check("02", "KMS encrypt and decrypt")
def kms_roundtrip() -> None:
    kms = client("kms")
    key = kms.create_key(Description="lele check")["KeyMetadata"]["KeyId"]
    blob = kms.encrypt(KeyId=key, Plaintext=b"secret")["CiphertextBlob"]
    assert kms.decrypt(CiphertextBlob=blob)["Plaintext"] == b"secret"


@check("02", "Secrets Manager and SSM Parameter Store")
def secrets() -> None:
    sm = client("secretsmanager")
    sm.create_secret(Name=f"lele/db-{RUN}", SecretString="s3cr3t")
    assert sm.get_secret_value(SecretId=f"lele/db-{RUN}")["SecretString"] == "s3cr3t"
    ssm = client("ssm")
    ssm.put_parameter(Name=f"/lele/{RUN}/greeting", Value="hello", Type="SecureString")
    assert ssm.get_parameter(Name=f"/lele/{RUN}/greeting", WithDecryption=True)["Parameter"]["Value"] == "hello"


# --- 03-storage-and-databases ---------------------------------------------------------


@check("03", "S3 versioning and lifecycle")
def s3_versioning() -> None:
    s3 = client("s3")
    bucket = STATE["bucket"]
    s3.put_bucket_versioning(Bucket=bucket, VersioningConfiguration={"Status": "Enabled"})
    s3.put_object(Bucket=bucket, Key="v.txt", Body=b"1")
    s3.put_object(Bucket=bucket, Key="v.txt", Body=b"2")
    versions = s3.list_object_versions(Bucket=bucket, Prefix="v.txt")["Versions"]
    assert len(versions) == 2, versions
    s3.put_bucket_lifecycle_configuration(
        Bucket=bucket,
        LifecycleConfiguration={
            "Rules": [{"ID": "expire-old", "Status": "Enabled", "Filter": {"Prefix": ""}, "NoncurrentVersionExpiration": {"NoncurrentDays": 30}}]
        },
    )
    assert client("s3").get_bucket_lifecycle_configuration(Bucket=bucket)["Rules"][0]["ID"] == "expire-old"


@check("03", "S3 presigned URL download")
def s3_presigned() -> None:
    url = client("s3").generate_presigned_url("get_object", Params={"Bucket": STATE["bucket"], "Key": "hello.txt"}, ExpiresIn=60)
    context = None
    if os.environ.get("AWS_CA_BUNDLE"):
        import ssl

        context = ssl.create_default_context(cafile=os.path.expanduser(os.environ["AWS_CA_BUNDLE"]))
    with urllib.request.urlopen(url, context=context, timeout=10) as response:  # noqa: S310 - local emulator URL
        assert response.read() == b"hello"


@check("03", "DynamoDB table, items, GSI query")
def dynamodb_basics() -> None:
    ddb = client("dynamodb")
    table = f"lele-products-{RUN}"
    ddb.create_table(
        TableName=table,
        BillingMode="PAY_PER_REQUEST",
        AttributeDefinitions=[{"AttributeName": "pk", "AttributeType": "S"}, {"AttributeName": "category", "AttributeType": "S"}],
        KeySchema=[{"AttributeName": "pk", "KeyType": "HASH"}],
        GlobalSecondaryIndexes=[
            {"IndexName": "by-category", "KeySchema": [{"AttributeName": "category", "KeyType": "HASH"}], "Projection": {"ProjectionType": "ALL"}}
        ],
    )
    ddb.get_waiter("table_exists").wait(TableName=table, WaiterConfig={"Delay": 1, "MaxAttempts": 30})
    ddb.put_item(TableName=table, Item={"pk": {"S": "p1"}, "category": {"S": "books"}})
    items = ddb.query(TableName=table, IndexName="by-category", KeyConditionExpression="category = :c", ExpressionAttributeValues={":c": {"S": "books"}})["Items"]
    assert len(items) == 1
    STATE["table"] = table


@check("03", "DynamoDB conditional write rejected")
def dynamodb_conditional() -> None:
    ddb = client("dynamodb")
    expect_error(
        "ConditionalCheckFailedException",
        lambda: ddb.put_item(TableName=STATE["table"], Item={"pk": {"S": "p1"}}, ConditionExpression="attribute_not_exists(pk)"),
    )


# --- 04-networking --------------------------------------------------------------------


@check("04", "VPC, subnets, route table, internet gateway")
def vpc_basics() -> None:
    ec2 = client("ec2")
    vpc = ec2.create_vpc(CidrBlock="10.20.0.0/16")["Vpc"]["VpcId"]
    public = ec2.create_subnet(VpcId=vpc, CidrBlock="10.20.1.0/24")["Subnet"]["SubnetId"]
    ec2.create_subnet(VpcId=vpc, CidrBlock="10.20.2.0/24")
    igw = ec2.create_internet_gateway()["InternetGateway"]["InternetGatewayId"]
    ec2.attach_internet_gateway(InternetGatewayId=igw, VpcId=vpc)
    rtb = ec2.create_route_table(VpcId=vpc)["RouteTable"]["RouteTableId"]
    ec2.create_route(RouteTableId=rtb, DestinationCidrBlock="0.0.0.0/0", GatewayId=igw)
    ec2.associate_route_table(RouteTableId=rtb, SubnetId=public)
    routes = ec2.describe_route_tables(RouteTableIds=[rtb])["RouteTables"][0]["Routes"]
    assert any(r.get("GatewayId") == igw for r in routes), routes
    STATE["vpc"] = vpc


@check("04", "Overlapping subnet CIDR rejected")
def vpc_conflict() -> None:
    expect_error("InvalidSubnet.Conflict", lambda: client("ec2").create_subnet(VpcId=STATE["vpc"], CidrBlock="10.20.1.0/24"))


@check("04", "Security group rules and network ACL")
def vpc_security() -> None:
    ec2 = client("ec2")
    sg = ec2.create_security_group(GroupName=f"lele-web-{RUN}", Description="web", VpcId=STATE["vpc"])["GroupId"]
    ec2.authorize_security_group_ingress(GroupId=sg, IpPermissions=[{"IpProtocol": "tcp", "FromPort": 443, "ToPort": 443, "IpRanges": [{"CidrIp": "0.0.0.0/0"}]}])
    acl = ec2.create_network_acl(VpcId=STATE["vpc"])["NetworkAcl"]["NetworkAclId"]
    ec2.create_network_acl_entry(NetworkAclId=acl, RuleNumber=100, Protocol="6", RuleAction="allow", Egress=False, CidrBlock="0.0.0.0/0", PortRange={"From": 443, "To": 443})
    group = ec2.describe_security_groups(GroupIds=[sg])["SecurityGroups"][0]
    assert group["IpPermissions"][0]["FromPort"] == 443


@check("04", "VPC gateway endpoint for S3")
def vpc_endpoint() -> None:
    ec2 = client("ec2")
    region = boto3.session.Session().region_name
    endpoint = ec2.create_vpc_endpoint(VpcId=STATE["vpc"], ServiceName=f"com.amazonaws.{region}.s3", VpcEndpointType="Gateway")
    assert endpoint["VpcEndpoint"]["VpcEndpointId"].startswith("vpce-")


# --- 05-serverless-and-messaging ------------------------------------------------------


def lambda_zip() -> bytes:
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, "w") as archive:
        archive.writestr("app.py", HANDLER)
    return buffer.getvalue()


@check("05", "Lambda create and invoke (Python)")
def lambda_invoke() -> None:
    iam = client("iam")
    role = iam.create_role(RoleName=f"lele-lambda-{RUN}", AssumeRolePolicyDocument=json.dumps(LAMBDA_TRUST))["Role"]["Arn"]
    iam.put_role_policy(RoleName=f"lele-lambda-{RUN}", PolicyName="lele-function", PolicyDocument=json.dumps(LAMBDA_PERMISSIONS))
    STATE["lambda_role"] = role
    env = {"TABLE": STATE.get("table", "missing")}
    if ARGS.lambda_endpoint:
        env["AWS_ENDPOINT_URL"] = ARGS.lambda_endpoint
    lam = client("lambda")
    name = f"lele-process-{RUN}"
    lam.create_function(
        FunctionName=name,
        Runtime="python3.13",
        Role=role,
        Handler="app.handler",
        Code={"ZipFile": lambda_zip()},
        Timeout=30,
        Environment={"Variables": env},
    )
    lam.get_waiter("function_active_v2").wait(FunctionName=name, WaiterConfig={"Delay": 1, "MaxAttempts": 60})
    response = lam.invoke(FunctionName=name, Payload=json.dumps({"name": "shop"}))
    payload = json.loads(response["Payload"].read())
    assert "FunctionError" not in response, payload
    assert json.loads(payload["body"])["echo"] == "shop", payload
    STATE["function"] = name


@check("05", "CloudWatch Logs from Lambda")
def lambda_logs() -> None:
    logs = client("logs")
    group = f"/aws/lambda/{STATE['function']}"
    wait_for(lambda: bool(logs.describe_log_streams(logGroupName=group).get("logStreams")), 20)


@check("05", "SQS send, receive, dead-letter queue")
def sqs_basics() -> None:
    sqs = client("sqs")
    dlq = sqs.create_queue(QueueName=f"lele-dlq-{RUN}")["QueueUrl"]
    dlq_arn = sqs.get_queue_attributes(QueueUrl=dlq, AttributeNames=["QueueArn"])["Attributes"]["QueueArn"]
    queue = sqs.create_queue(
        QueueName=f"lele-orders-{RUN}",
        Attributes={"RedrivePolicy": json.dumps({"deadLetterTargetArn": dlq_arn, "maxReceiveCount": "1"}), "VisibilityTimeout": "1"},
    )["QueueUrl"]
    sqs.send_message(QueueUrl=queue, MessageBody="order-1")
    first = sqs.receive_message(QueueUrl=queue, WaitTimeSeconds=2)["Messages"]
    assert first[0]["Body"] == "order-1"
    time.sleep(2)
    sqs.receive_message(QueueUrl=queue, WaitTimeSeconds=2)
    wait_for(lambda: "Messages" in sqs.receive_message(QueueUrl=dlq, WaitTimeSeconds=1), 15)
    queue_arn = sqs.get_queue_attributes(QueueUrl=queue, AttributeNames=["QueueArn"])["Attributes"]["QueueArn"]
    STATE["queue_url"], STATE["queue_arn"] = queue, queue_arn


def new_queue(name: str, sender: str | None = None, source_arn: str | None = None) -> tuple[str, str]:
    """Create a queue. With ``sender``, add the queue policy AWS requires before that service can send to it."""
    sqs = client("sqs")
    url = sqs.create_queue(QueueName=f"{name}-{RUN}")["QueueUrl"]
    arn = sqs.get_queue_attributes(QueueUrl=url, AttributeNames=["QueueArn"])["Attributes"]["QueueArn"]
    if sender:
        statement = {"Effect": "Allow", "Principal": {"Service": sender}, "Action": "sqs:SendMessage", "Resource": arn}
        if source_arn:
            statement["Condition"] = {"ArnEquals": {"aws:SourceArn": source_arn}}
        sqs.set_queue_attributes(QueueUrl=url, Attributes={"Policy": json.dumps({"Version": "2012-10-17", "Statement": [statement]})})
    return url, arn


@check("05", "SNS fan-out to SQS")
def sns_fanout() -> None:
    sns = client("sns")
    topic = sns.create_topic(Name=f"lele-product-events-{RUN}")["TopicArn"]
    url, arn = new_queue("lele-fanout", "sns.amazonaws.com", topic)
    sns.subscribe(TopicArn=topic, Protocol="sqs", Endpoint=arn, Attributes={"RawMessageDelivery": "true"})
    sns.publish(TopicArn=topic, Message="ProductCreated")
    sqs = client("sqs")
    wait_for(lambda: "Messages" in sqs.receive_message(QueueUrl=url, WaitTimeSeconds=1), 15)


@check("05", "EventBridge rule to SQS")
def eventbridge_rule() -> None:
    events = client("events")
    rule = f"lele-product-created-{RUN}"
    rule_arn = events.put_rule(Name=rule, EventPattern=json.dumps({"source": ["lele.shop"], "detail-type": ["ProductCreated"]}))["RuleArn"]
    url, arn = new_queue("lele-events", "events.amazonaws.com", rule_arn)
    events.put_targets(Rule=rule, Targets=[{"Id": "queue", "Arn": arn}])
    events.put_events(Entries=[{"Source": "lele.shop", "DetailType": "ProductCreated", "Detail": json.dumps({"id": "p1"})}])
    sqs = client("sqs")
    wait_for(lambda: "Messages" in sqs.receive_message(QueueUrl=url, WaitTimeSeconds=1), 15)


@check("05", "S3 event notification to SQS")
def s3_to_sqs() -> None:
    s3 = client("s3")
    bucket = f"lele-uploads-{RUN}"
    url, arn = new_queue("lele-uploads", "s3.amazonaws.com", f"arn:aws:s3:::{bucket}")
    s3.create_bucket(Bucket=bucket)
    s3.put_bucket_notification_configuration(
        Bucket=bucket, NotificationConfiguration={"QueueConfigurations": [{"QueueArn": arn, "Events": ["s3:ObjectCreated:*"]}]}
    )
    s3.put_object(Bucket=bucket, Key="image.png", Body=b"png")
    sqs = client("sqs")

    def has_event() -> bool:
        for message in sqs.receive_message(QueueUrl=url, WaitTimeSeconds=1).get("Messages", []):
            if "image.png" in message["Body"]:
                return True
        return False

    wait_for(has_event, 15)


@check("05", "SQS event source mapping to Lambda")
def sqs_to_lambda() -> None:
    lam = client("lambda")
    url, arn = new_queue("lele-trigger")
    mapping = lam.create_event_source_mapping(EventSourceArn=arn, FunctionName=STATE["function"], BatchSize=1)
    assert mapping["UUID"]
    client("sqs").send_message(QueueUrl=url, MessageBody=json.dumps({"name": "queued"}))
    sqs = client("sqs")

    def consumed() -> bool:
        attributes = sqs.get_queue_attributes(QueueUrl=url, AttributeNames=["ApproximateNumberOfMessages", "ApproximateNumberOfMessagesNotVisible"])["Attributes"]
        return attributes["ApproximateNumberOfMessages"] == "0" and attributes["ApproximateNumberOfMessagesNotVisible"] == "0"

    wait_for(consumed, 30)


@check("05", "S3 event to Lambda that writes to DynamoDB (guided project)")
def guided_project_flow() -> None:
    s3 = client("s3")
    lam = client("lambda")
    bucket = f"lele-media-{RUN}"
    s3.create_bucket(Bucket=bucket)
    function_arn = lam.get_function(FunctionName=STATE["function"])["Configuration"]["FunctionArn"]
    lam.add_permission(FunctionName=STATE["function"], StatementId="s3", Action="lambda:InvokeFunction", Principal="s3.amazonaws.com", SourceArn=f"arn:aws:s3:::{bucket}")
    s3.put_bucket_notification_configuration(
        Bucket=bucket,
        NotificationConfiguration={"LambdaFunctionConfigurations": [{"LambdaFunctionArn": function_arn, "Events": ["s3:ObjectCreated:*"]}]},
    )
    s3.put_object(Bucket=bucket, Key="products/p1/front.png", Body=b"png-bytes")
    ddb = client("dynamodb")
    wait_for(lambda: "Item" in ddb.get_item(TableName=STATE["table"], Key={"pk": {"S": "products/p1/front.png"}}), 40)


@check("05", "API Gateway REST API with Lambda proxy (test-invoke)")
def api_gateway() -> None:
    api = client("apigateway")
    rest = api.create_rest_api(name=f"lele-media-api-{RUN}")["id"]
    root = next(r["id"] for r in api.get_resources(restApiId=rest)["items"] if r["path"] == "/")
    resource = api.create_resource(restApiId=rest, parentId=root, pathPart="media")["id"]
    api.put_method(restApiId=rest, resourceId=resource, httpMethod="GET", authorizationType="NONE")
    region = boto3.session.Session().region_name
    function_arn = client("lambda").get_function(FunctionName=STATE["function"])["Configuration"]["FunctionArn"]
    api.put_integration(
        restApiId=rest,
        resourceId=resource,
        httpMethod="GET",
        type="AWS_PROXY",
        integrationHttpMethod="POST",
        uri=f"arn:aws:apigateway:{region}:lambda:path/2015-03-31/functions/{function_arn}/invocations",
    )
    account = client("sts").get_caller_identity()["Account"]
    client("lambda").add_permission(
        FunctionName=STATE["function"],
        StatementId="apigateway",
        Action="lambda:InvokeFunction",
        Principal="apigateway.amazonaws.com",
        SourceArn=f"arn:aws:execute-api:{region}:{account}:{rest}/*/GET/media",
    )
    api.create_deployment(restApiId=rest, stageName="dev")
    result = api.test_invoke_method(restApiId=rest, resourceId=resource, httpMethod="GET")
    assert result["status"] == 200, f"status {result['status']}: {result.get('body', '')[:80]} {result.get('log', '')[-120:]}"


def main() -> int:
    for run in CHECKS:
        run()
    known: list[str] = []
    if ARGS.profile:
        gaps_file = os.path.join(os.path.dirname(os.path.abspath(__file__)), "known-gaps.json")
        with open(gaps_file, encoding="utf-8") as handle:
            known = json.load(handle).get(ARGS.profile, [])
    endpoint = os.environ.get("AWS_ENDPOINT_URL", "(real AWS)")
    print(f"Profile: {ARGS.profile or '(none)'} · endpoint: {endpoint}\n")
    print("| Topic | Check | Result | Detail |")
    print("| --- | --- | --- | --- |")
    unexpected, fixed = [], []
    for topic, name, result, detail in RESULTS:
        if result == "FAIL" and name in known:
            result = "known gap"
        elif result == "FAIL":
            unexpected.append(name)
        elif result == "pass" and name in known:
            fixed.append(name)
        print(f"| {topic} | {name} | {result} | {detail} |")
    passed = sum(1 for r in RESULTS if r[2] == "pass")
    print(f"\n{passed} of {len(RESULTS)} checks passed.")
    for name in fixed:
        print(f"Known gap now passes, remove it from known-gaps.json: {name}")
    for name in unexpected:
        print(f"Unexpected failure: {name}")
    return 1 if unexpected else 0


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--profile", help="profile name in known-gaps.json, e.g. aws-emulator or moto")
    parser.add_argument("--lambda-endpoint", help="emulator URL as seen from inside a Lambda container")
    ARGS = parser.parse_args()
    sys.exit(main())
