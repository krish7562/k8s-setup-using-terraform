variable "aws_region" {
  description = "The AWS region to deploy resources in"
  type        = string
  default     = "us-east-1"
}

variable "key_name" {
  description = "The name of the AWS key pair to use for EC2 instances"
  type        = string
  default     = "interview-server"
}

variable "ami_id" {
  description = "The ID of the AMI to use for EC2 instances"
  type        = string
  default     = "ami-0f8a61b66d1accaee"
}

variable "my_ip" {
  description = "Your public IP address in CIDR notation"
  type        = string
  default     = "0.0.0.0/0"
}