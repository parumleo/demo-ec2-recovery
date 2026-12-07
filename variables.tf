variable "aws_region" {
  type        = string
  description = "AWS region with a default VPC and SSM public parameters"
  default     = "ap-south-1"
}

variable "instance_type" {
  type        = string
  description = "Both initial and recovered EC2 must use this instance type"
  default     = "t3.micro"
}
