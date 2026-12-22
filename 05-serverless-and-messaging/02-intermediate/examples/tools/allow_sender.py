"""Give a queue a policy that lets one AWS service send to it, on behalf of one resource.

Usage: allow_sender.py <queue name> <service> <source ARN>
"""

import json
import sys

import boto3

queue_name, service, source_arn = sys.argv[1:]
sqs = boto3.client("sqs")
url = sqs.get_queue_url(QueueName=queue_name)["QueueUrl"]
arn = sqs.get_queue_attributes(QueueUrl=url, AttributeNames=["QueueArn"])["Attributes"]["QueueArn"]
policy = {
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Principal": {"Service": service},
            "Action": "sqs:SendMessage",
            "Resource": arn,
            "Condition": {"ArnEquals": {"aws:SourceArn": source_arn}},
        }
    ],
}
sqs.set_queue_attributes(QueueUrl=url, Attributes={"Policy": json.dumps(policy)})
print(f"{service} may send to {queue_name}")
