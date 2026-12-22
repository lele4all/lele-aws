#!/usr/bin/env bash
# Versioning: overwrite and delete an object, then get both old versions back.
set -euo pipefail
bucket=lele-shop-media
key=prices/current.csv

aws s3api create-bucket --bucket $bucket > /dev/null
aws s3api put-bucket-versioning --bucket $bucket --versioning-configuration Status=Enabled
echo "p01,10.00" | aws s3 cp - s3://$bucket/$key
echo "p01,0.10" | aws s3 cp - s3://$bucket/$key # a mistake

aws s3api list-object-versions --bucket $bucket --prefix $key \
  --query "Versions[].[IsLatest, Size, VersionId]" --output text

# Restore: copy the old version on top. Nothing is lost, and the bad version stays in the history.
good=$(aws s3api list-object-versions --bucket $bucket --prefix $key --query "Versions[?!IsLatest] | [0].VersionId" --output text)
aws s3api copy-object --bucket $bucket --key $key --copy-source "$bucket/$key?versionId=$good" > /dev/null
aws s3 cp s3://$bucket/$key -

# Delete without a version ID: S3 adds a delete marker and keeps every version.
aws s3api delete-object --bucket $bucket --key $key --query DeleteMarker
aws s3 cp s3://$bucket/$key - || echo "exit code: $?"
aws s3api list-object-versions --bucket $bucket --prefix $key \
  --query "{Versions: length(Versions), DeleteMarkers: length(DeleteMarkers)}"

# Undelete: remove the marker itself.
marker=$(aws s3api list-object-versions --bucket $bucket --prefix $key --query "DeleteMarkers[0].VersionId" --output text)
aws s3api delete-object --bucket $bucket --key $key --version-id "$marker" > /dev/null
aws s3 cp s3://$bucket/$key -

# "rb --force" removes current objects only, so a versioned bucket is not empty yet.
aws s3 rb s3://$bucket --force || echo "exit code: $?"
python3 "$(dirname "$0")/tools/empty_bucket.py" $bucket
