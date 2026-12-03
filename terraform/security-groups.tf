
# ==========================================
# Jenkins Security Group
# ==========================================

resource "aws_security_group" "jenkins" {
  name        = "${var.project_name}-Jenkins-SG"
  description = "Security group for Jenkins server"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "SSH access from admin IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["156.198.251.3/32"]
  }

  ingress {
    description = "Jenkins Web UI"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["156.198.251.3/32"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.project_name}-Jenkins-SG"
    Project     = var.project_name
    Environment = var.environment
    Owner       = "Team"
  }
}


# ==========================================
# K3s Security Group
# ==========================================

resource "aws_security_group" "k3s" {
  name        = "${var.project_name}-K3s-SG"
  description = "Security group for K3s server"
  vpc_id      = aws_vpc.main.id

  # SSH from Admin
  ingress {
    description = "SSH access from admin IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["156.198.251.3/32"]
  }

  # SSH from Jenkins
  ingress {
    description     = "SSH access from Jenkins Server"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.jenkins.id]
  }

  # K3s API from Jenkins
  ingress {
    description     = "K3s API access from Jenkins"
    from_port       = 6443
    to_port         = 6443
    protocol        = "tcp"
    security_groups = [aws_security_group.jenkins.id]
  }

  # K3s API from Admin
  ingress {
    description = "K3s API access from Admin"
    from_port   = 6443
    to_port     = 6443
    protocol    = "tcp"
    cidr_blocks = ["156.198.251.3/32"]
  }

  # Netflix Application
  ingress {
    description = "Netflix Application"
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["156.198.251.3/32"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.project_name}-K3s-SG"
    Project     = var.project_name
    Environment = var.environment
    Owner       = "Team"
  }
}


# ==========================================
# Monitoring Security Group
# ==========================================

resource "aws_security_group" "monitoring" {
  name        = "${var.project_name}-Monitoring-SG"
  description = "Security group for Prometheus and Grafana"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "SSH access from admin IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["156.198.251.3/32"]
  }

  ingress {
    description     = "SSH access from Jenkins Server"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.jenkins.id]
  }

  ingress {
    description = "Grafana Dashboard"
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["156.198.251.3/32"]
  }

  ingress {
    description = "Prometheus access from Admin"
    from_port   = 9090
    to_port     = 9090
    protocol    = "tcp"
    cidr_blocks = ["156.198.251.3/32"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.project_name}-Monitoring-SG"
    Project     = var.project_name
    Environment = var.environment
    Owner       = "Team"
  }
}
