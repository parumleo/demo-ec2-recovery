#!/usr/bin/env bash
# Optional only: makes Terraform see the original EC2 as externally deleted.
set -euo pipefail
: "${AWS_REGION:?}"
: "${ORIGINAL_INSTANCE_ID:?}"
: "${RECOVERED_INSTANCE_ID:?}"
: "${DATA_VOLUME_ID:?}"
[[ "$ORIGINAL_INSTANCE_ID" != "$RECOVERED_INSTANCE_ID" ]] || exit 1
CURRENT=$(aws ec2 describe-volumes --region "$AWS_REGION" --volume-ids "$DATA_VOLUME_ID" --query 'Volumes[0].Attachments[0].InstanceId' --output text)
[[ "$CURRENT" == "$RECOVERED_INSTANCE_ID" ]] || { echo 'Volume not attached to recovered instance; refusing'; exit 1; }
OLD_STATE=$(aws ec2 describe-instances --region "$AWS_REGION" --instance-ids "$ORIGINAL_INSTANCE_ID" --query 'Reservations[0].Instances[0].State.Name' --output text)
[[ "$OLD_STATE" == stopped ]] || { echo 'Old instance must be stopped'; exit 1; }
echo 'TERMINATES the OLD disposable instance and its root EBS disk. Type TERMINATE-OLD:'
read -r CONFIRM
[[ "$CONFIRM" == TERMINATE-OLD ]] || exit 1
aws ec2 terminate-instances --region "$AWS_REGION" --instance-ids "$ORIGINAL_INSTANCE_ID"
aws ec2 wait instance-terminated --region "$AWS_REGION" --instance-ids "$ORIGINAL_INSTANCE_ID"
echo 'Old instance terminated. Now run a HCP Terraform plan to see the drift.'
