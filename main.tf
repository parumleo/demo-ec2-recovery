# BASELINE (deploy from HCP Terraform before the recovery exercise).
# Uses a disposable account default VPC. No inbound public ports are opened.
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

data "aws_subnet" "selected" {
  id = sort(data.aws_subnets.default.ids)[0]
}

data "aws_ssm_parameter" "ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_security_group" "app" {
  name_prefix = "recovery-app-"
  description = "Sandbox app; outbound SSM only needed for verification"
  vpc_id      = data.aws_vpc.default.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = { Name = "recovery-app-sg" }
}

resource "aws_iam_role" "ssm" {
  name_prefix = "recovery-ssm-"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.ssm.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "ssm" {
  name_prefix = "recovery-profile-"
  role        = aws_iam_role.ssm.name
}

resource "aws_instance" "recovered" {
  ami                         = data.aws_ssm_parameter.ami.value
  instance_type               = var.instance_type
  subnet_id                   = sort(data.aws_subnets.default.ids)[0]
  vpc_security_group_ids      = [aws_security_group.app.id]
  iam_instance_profile        = aws_iam_instance_profile.ssm.name
  associate_public_ip_address = true
  user_data                   = file("${path.module}/scripts/app-bootstrap.sh")

  root_block_device {
    volume_size = 8
    encrypted   = true
  }

  lifecycle { prevent_destroy = false }
  tags = { Name = "recovery-app-restored" }
}

resource "aws_ebs_volume" "data" {
  availability_zone = data.aws_subnet.selected.availability_zone
  size              = 8
  type              = "gp3"
  encrypted         = true

  lifecycle { prevent_destroy = false }
  tags = { Name = "recovery-business-data" }
}

resource "aws_volume_attachment" "recovered" {
  device_name = "/dev/sdf"
  volume_id   = aws_ebs_volume.data.id
  instance_id = aws_instance.recovered.id
}
