
locals {
  ubuntu_ami_id = "ami-0a951420c495183dc"
}

# Jenkins Server
module "jenkins" {
  source = "./modules/ec2"

  ami_id             = local.ubuntu_ami_id
  instance_type      = "t3.small"
  subnet_id          = aws_subnet.public.id
  security_group_ids = [aws_security_group.jenkins.id]
  key_name           = "netflix-devops-team-key"
  root_volume_size   = 30

  instance_name = "Netflix-Jenkins-Server"
  project_name  = var.project_name
  environment   = var.environment
  role          = "CI-CD"
}

# K3s Server
module "k3s" {
  source = "./modules/ec2"

  ami_id             = local.ubuntu_ami_id
  instance_type      = "t3.small"
  subnet_id          = aws_subnet.public.id
  security_group_ids = [aws_security_group.k3s.id]
  key_name           = "netflix-devops-team-key"
  root_volume_size   = 30

  instance_name = "Netflix-K3s-Server"
  project_name  = var.project_name
  environment   = var.environment
  role          = "Container-Orchestration"
}

# Monitoring Server
module "monitoring" {
  source = "./modules/ec2"

  ami_id             = local.ubuntu_ami_id
  instance_type      = "t3.small"
  subnet_id          = aws_subnet.public.id
  security_group_ids = [aws_security_group.monitoring.id]
  key_name           = "netflix-devops-team-key"
  root_volume_size   = 20

  instance_name = "Netflix-Monitoring-Server"
  project_name  = var.project_name
  environment   = var.environment
  role          = "Monitoring"
}
