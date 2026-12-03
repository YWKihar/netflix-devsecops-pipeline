# Netflix DevSecOps Project

## Project Overview

This project demonstrates deploying a Netflix-inspired web application on AWS EC2 using Kubernetes (K3s), with container orchestration and monitoring components.

## Infrastructure

| Component | Configuration |
|---|---|
| Cloud Provider | AWS |
| Compute Service | EC2 |
| Operating System | Ubuntu 24.04 LTS |
| Kubernetes | K3s v1.37.2 |
| Container Runtime | Containerd |
| Application Namespace | netflix |
| Application Deployment | netflix-app |
| Application Replicas | 2 |

> Note: Docker CLI is not installed on the EC2 instance. K3s uses Containerd as its container runtime.

## Application Deployment

- **Deployment:** netflix-app
- **Replicas:** 2
- **Container Port:** 80
- **Service:** netflix-service
- **Service Type:** NodePort
- **NodePort:** 30080
- **Docker Hub Image:** ywkihar/netflix-devsecops:20

### Application Access

```text
http://<EC2-PUBLIC-IP>:30080