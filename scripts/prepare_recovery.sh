#!/usr/bin/env bash
# CONTROLLED DESTRUCTIVE LAB PREPARATION — run only AFTER baseline was applied
# in a disposable AWS account through HCP Terraform. Requires AWS CLI auth.
set -euo pipefail
cd "$(dirname "$0")/.."
command -v aws >/dev/null
: "${AWS_REGION:?Export AWS_REGION (same as HCP workspace)}"
: "${ORIGINAL_INSTANCE_ID:?Export ORIGINAL_INSTANCE_ID from baseline Outputs}"
: "${DATA_VOLUME_ID:?Export DATA_VOLUME_ID from baseline Outputs}"

info=$(aws ec2 describe-instances --region "$AWS_REGION" --instance-ids "$ORIGINAL_INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].[ImageId,InstanceType,SubnetId,SecurityGroups[0].GroupId,IamInstanceProfile.Arn,Placement.AvailabilityZone]' --output text)
read -r AMI TYPE SUBNET SG PROFILE_ARN ZONE <<<"$info"
PROFILE=${PROFILE_ARN##*/}
# Match the baseline's encrypted 8-GiB root volume, reducing unwanted
# root-storage drift when the recovered EC2 is later imported.
ROOT_DEVICE=$(aws ec2 describe-images --region "$AWS_REGION" --image-ids "$AMI" \
  --query 'Images[0].RootDeviceName' --output text)
VOLUME_ZONE=$(aws ec2 describe-volumes --region "$AWS_REGION" --volume-ids "$DATA_VOLUME_ID" --query 'Volumes[0].AvailabilityZone' --output text)
[[ "$ZONE" == "$VOLUME_ZONE" ]] || { echo 'EBS and old instance are not in the same AZ'; exit 1; }
CURRENT=$(aws ec2 describe-volumes --region "$AWS_REGION" --volume-ids "$DATA_VOLUME_ID" --query 'Volumes[0].Attachments[0].InstanceId' --output text)
[[ "$CURRENT" == "$ORIGINAL_INSTANCE_ID" ]] || { echo "Unexpected volume attachment: $CURRENT"; exit 1; }

echo "Original: $ORIGINAL_INSTANCE_ID | data volume: $DATA_VOLUME_ID | AZ: $ZONE"
echo "This LAB DR simulation creates a BILLABLE EC2, stops the old EC2,"
echo "detaches its data volume and attaches the volume to the replacement."
echo 'It is NOT a zero-downtime recovery. Type SIMULATE to proceed:'
read -r CONFIRM
[[ "$CONFIRM" == SIMULATE ]] || exit 1

# Launch replacement first; it uses the same image, instance type, AZ/subnet, SG and profile.
NEW=$(aws ec2 run-instances --region "$AWS_REGION" \
  --image-id "$AMI" --instance-type "$TYPE" --subnet-id "$SUBNET" \
  --security-group-ids "$SG" --iam-instance-profile "Name=$PROFILE" \
  --associate-public-ip-address --user-data file://scripts/app-bootstrap.sh \
  --block-device-mappings "DeviceName=$ROOT_DEVICE,Ebs={VolumeSize=8,Encrypted=true}" \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=recovery-app-restored},{Key=RecoveryExercise,Value=true}]' \
  --query 'Instances[0].InstanceId' --output text)
echo "RECOVERED_INSTANCE_ID=$NEW"
echo "IMPORTANT: record this instance ID now. If the script fails later, resume manually after inspecting AWS."
aws ec2 wait instance-running --region "$AWS_REGION" --instance-ids "$NEW"
aws ec2 stop-instances --region "$AWS_REGION" --instance-ids "$ORIGINAL_INSTANCE_ID" >/dev/null
aws ec2 wait instance-stopped --region "$AWS_REGION" --instance-ids "$ORIGINAL_INSTANCE_ID"
aws ec2 detach-volume --region "$AWS_REGION" --volume-id "$DATA_VOLUME_ID" --instance-id "$ORIGINAL_INSTANCE_ID" >/dev/null
aws ec2 wait volume-available --region "$AWS_REGION" --volume-ids "$DATA_VOLUME_ID"
aws ec2 attach-volume --region "$AWS_REGION" --volume-id "$DATA_VOLUME_ID" --instance-id "$NEW" --device /dev/sdf >/dev/null
aws ec2 wait volume-in-use --region "$AWS_REGION" --volume-ids "$DATA_VOLUME_ID"

echo '== Recovery cutover prepared; old instance remains STOPPED (not terminated) =='
echo "RECOVERED_INSTANCE_ID=$NEW"
echo "ORIGINAL_INSTANCE_ID=$ORIGINAL_INSTANCE_ID"
echo "DATA_VOLUME_ID=$DATA_VOLUME_ID"
echo 'STOP HERE: inspect EC2 and volume identity before any further step.'
echo 'Optional for an explicitly destructive training fixture: terminate old EC2 only'
echo 'AFTER proving the new instance and attachment meet the exercise requirements.'
