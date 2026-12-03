
# VPC Outputs

output "vpc_id" {
  description = "ID of the project VPC"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "CIDR block of the project VPC"
  value       = aws_vpc.main.cidr_block
}

# Jenkins Outputs

output "jenkins_instance_id" {
  description = "Jenkins EC2 Instance ID"
  value       = module.jenkins.instance_id
}

output "jenkins_public_ip" {
  description = "Jenkins Public IP"
  value       = module.jenkins.public_ip
}

output "jenkins_private_ip" {
  description = "Jenkins Private IP"
  value       = module.jenkins.private_ip
}

# K3s Outputs

output "k3s_instance_id" {
  description = "K3s EC2 Instance ID"
  value       = module.k3s.instance_id
}

output "k3s_public_ip" {
  description = "K3s Public IP"
  value       = module.k3s.public_ip
}

output "k3s_private_ip" {
  description = "K3s Private IP"
  value       = module.k3s.private_ip
}

# Monitoring Outputs

output "monitoring_instance_id" {
  description = "Monitoring EC2 Instance ID"
  value       = module.monitoring.instance_id
}

output "monitoring_public_ip" {
  description = "Monitoring Public IP"
  value       = module.monitoring.public_ip
}

output "monitoring_private_ip" {
  description = "Monitoring Private IP"
  value       = module.monitoring.private_ip
}
