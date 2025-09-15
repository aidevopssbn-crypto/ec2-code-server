variable "ami_id" {
  description = "The ID of the AMI to use (Ubuntu 22.04 LTS recommended)"
  type        = string
  # Ubuntu 22.04 LTS in us-east-1
  default     = "ami-0c7217cdde317cfec"
}

variable "instance_type" {
  description = "The type of instance to launch"
  type        = string
  default     = "t3.micro"
}

variable "key_pair_name" {
  description = "The name of the key pair to use for SSH access"
  type        = string
}
