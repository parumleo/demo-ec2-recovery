#!/usr/bin/env bash
set -euo pipefail
: "${AWS_REGION:?Export AWS_REGION}"
: "${RECOVERED_INSTANCE_ID:?Export RECOVERED_INSTANCE_ID}"
: "${DATA_VOLUME_ID:?Export DATA_VOLUME_ID}"

echo '== Recovered instance =='
aws ec2 describe-instances --region "$AWS_REGION" --instance-ids "$RECOVERED_INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].[InstanceId,State.Name,AvailabilityZone,SubnetId,SecurityGroups[0].GroupId,IamInstanceProfile.Arn]' --output table

echo '== Business EBS volume =='
aws ec2 describe-volumes --region "$AWS_REGION" --volume-ids "$DATA_VOLUME_ID" \
  --query 'Volumes[0].[VolumeId,AvailabilityZone,State,Attachments[0].InstanceId,Attachments[0].Device,Attachments[0].State]' --output table
