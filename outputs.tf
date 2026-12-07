output "original_instance_id" {
  value = aws_instance.recovered.id
}
output "data_volume_id" {
  value = aws_ebs_volume.data.id
}
output "original_attachment_id" {
  value = aws_volume_attachment.recovered.id
}
output "security_group_id" {
  value = aws_security_group.app.id
}
output "instance_profile" {
  value = aws_iam_instance_profile.ssm.name
}
output "aws_region" {
  value = var.aws_region
}
