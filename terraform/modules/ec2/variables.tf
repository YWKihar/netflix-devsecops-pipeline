
variable "ami_id" {
  type        = string
  description = "Ubuntu AMI ID"
}

variable "instance_type" {
  type        = string
  description = "EC2 instance type"
}

variable "subnet_id" {
  type        = string
  description = "Public subnet ID"
}

variable "security_group_ids" {
  type        = list(string)
  description = "Security groups attached to instance"
}

variable "key_name" {
  type        = string
  description = "EC2 SSH key pair name"
}

variable "root_volume_size" {
  type        = number
  description = "Root EBS volume size in GB"
}

variable "instance_name" {
  type        = string
  description = "EC2 instance name"
}

variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "role" {
  description = "Role of the EC2 instance"
  type        = string
}