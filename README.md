<div align="center">

# Netflix DevSecOps Pipeline

**An end-to-end DevSecOps project: a TypeScript Netflix Clone, provisioned on AWS with Terraform, built and scanned by Jenkins, deployed to K3s and monitored with Prometheus and Grafana.**

<img src="docs/logos/aws.svg" height="40" alt="AWS"/>&nbsp;
<img src="docs/logos/terraform.svg" height="40" alt="Terraform"/>&nbsp;
<img src="docs/logos/jenkins.svg" height="40" alt="Jenkins"/>&nbsp;
<img src="docs/logos/trivy.svg" height="40" alt="Trivy"/>&nbsp;
<img src="docs/logos/docker.svg" height="40" alt="Docker"/>&nbsp;
<img src="docs/logos/k3s.svg" height="40" alt="K3s"/>&nbsp;
<img src="docs/logos/typescript.svg" height="40" alt="TypeScript"/>&nbsp;
<img src="docs/logos/nginx.svg" height="40" alt="Nginx"/>&nbsp;
<img src="docs/logos/slack.svg" height="40" alt="Slack"/>&nbsp;
<img src="docs/logos/prometheus.svg" height="40" alt="Prometheus"/>&nbsp;
<img src="docs/logos/grafana.svg" height="40" alt="Grafana"/>&nbsp;
<img src="docs/logos/github.svg" height="40" alt="GitHub"/>

<br/><br/>

<img src="docs/diagrams/workflow.svg" alt="DevSecOps workflow" width="100%"/>

</div>

---

## Table of Contents

- [Team](#team)
- [Overview](#overview)
- [Languages and tech stack](#languages-and-tech-stack)
- [AWS architecture](#aws-architecture)
- [Infrastructure as Code](#infrastructure-as-code)
- [CI/CD pipeline](#cicd-pipeline)
- [Kubernetes deployment](#kubernetes-deployment)
- [Monitoring](#monitoring)
- [Live evidence](#live-evidence)
- [Repository structure](#repository-structure)
- [Documentation map](#documentation-map)

---

## Team

<table align="center">
  <tr>
    <td align="center" width="25%">
      <a href="https://github.com/YWKihar"><img src="https://github.com/YWKihar.png?size=120" width="96" alt="Yousef Kihar"/></a><br/>
      <b>Yousef Kihar</b><br/>
      <a href="https://github.com/YWKihar">@YWKihar</a>
    </td>
    <td align="center" width="25%">
      <a href="https://github.com/MGaballh"><img src="https://github.com/MGaballh.png?size=120" width="96" alt="Mohamed Gaballah"/></a><br/>
      <b>Mohamed Gaballah</b><br/>
      <a href="https://github.com/MGaballh">@MGaballh</a>
    </td>
    <td align="center" width="25%">
      <a href="https://github.com/mohamed-selim74"><img src="https://github.com/mohamed-selim74.png?size=120" width="96" alt="Mohamed Selim"/></a><br/>
      <b>Mohamed Selim</b><br/>
      <a href="https://github.com/mohamed-selim74">@mohamed-selim74</a>
    </td>
    <td align="center" width="25%">
      <a href="https://github.com/Ahmed874Akmal"><img src="https://github.com/Ahmed874Akmal.png?size=120" width="96" alt="Ahmed Akmal"/></a><br/>
      <b>Ahmed Akmal</b><br/>
      <a href="https://github.com/Ahmed874Akmal">@Ahmed874Akmal</a>
    </td>
  </tr>
</table>

## Overview

The project covers the full DevSecOps lifecycle of a Netflix Clone web application:

| Stage | What is delivered | Where |
|---|---|---|
| **Infrastructure** | VPC networking, security groups and EC2 instances on AWS, defined with Terraform | [`infra/terraform`](infra/terraform) |
| **Application** | A Netflix Clone written in TypeScript, built with Vite and served by Nginx in a Docker container | [`app`](app) |
| **CI/CD** | A Jenkins pipeline: checkout, Trivy scan, Docker build, Docker Hub push, deploy to K3s, Slack notification | [`jenkins`](jenkins) |
| **Orchestration** | Namespace, Deployment and Service manifests for the K3s cluster | [`k8s`](k8s) |
| **Monitoring** | Prometheus scrape config and alert rules, node-exporter, kube-state-metrics, Grafana dashboards | [`monitoring`](monitoring) |

## Languages and tech stack

<div align="center">
<img src="docs/diagrams/languages.svg" alt="Languages and layers" width="100%"/>
</div>

The repository is mostly **TypeScript** (the Netflix Clone UI, about 66 `.ts` / `.tsx` files), with everything around it written as code: **HCL** for the AWS infrastructure, **Groovy** for the Jenkins pipeline, **YAML** for Kubernetes and monitoring, and **JSON** for the Grafana dashboards.

| | Tool | Role |
|---|---|---|
| <img src="docs/logos/typescript.svg" height="24"/> | **TypeScript + Vite** | Language and build tool of the Netflix Clone |
| <img src="docs/logos/nginx.svg" height="24"/> | **Nginx** | Serves the built application inside the container (`app/nginx.conf`) |
| <img src="docs/logos/docker.svg" height="24"/> | **Docker + Docker Hub** | Packages the app (`app/Dockerfile`) and stores `ykwihar/netflix-devsecops:<build>` |
| <img src="docs/logos/terraform.svg" height="24"/> | **Terraform** | Provisions the AWS infrastructure |
| <img src="docs/logos/aws.svg" height="24"/> | **AWS (VPC, Security Groups, EC2)** | Hosts Jenkins, the K3s nodes and the monitoring stack |
| <img src="docs/logos/jenkins.svg" height="24"/> | **Jenkins 2.580.3** | Runs the `Netflix-DevSecOps-Pipeline` job (`jenkins/Jenkinsfile`) |
| <img src="docs/logos/trivy.svg" height="24"/> | **Trivy** | Filesystem vulnerability scan |
| <img src="docs/logos/k3s.svg" height="24"/> | **K3s** | Lightweight Kubernetes cluster running the app |
| <img src="docs/logos/slack.svg" height="24"/> | **Slack** | Build notifications in `#devsecops-notifications` |
| <img src="docs/logos/prometheus.svg" height="24"/> | **Prometheus + node-exporter** | Metrics collection and alert rules |
| <img src="docs/logos/kubernetes.svg" height="24"/> | **kube-state-metrics** | State of the Kubernetes objects |
| <img src="docs/logos/grafana.svg" height="24"/> | **Grafana** | Infrastructure and Kubernetes dashboards |
| <img src="docs/logos/github.svg" height="24"/> | **GitHub** | Source control |

## AWS architecture

<div align="center">
<img src="docs/diagrams/aws-architecture.svg" alt="AWS architecture" width="100%"/>
</div>

Terraform creates the network (VPC and subnet), the security groups and the EC2 instances. Three instances appear in the monitoring data:

| EC2 instance | Private IP | What runs on it |
|---|---|---|
| Jenkins server | `10.0.1.124` | Jenkins `:8080` (with the `/prometheus` endpoint), Docker, Trivy, node-exporter `:9100` |
| K3s node | `10.0.1.22` | kube-state-metrics on NodePort `30081`, node-exporter `:9100` |
| K3s node | `10.0.1.183` | node-exporter `:9100` |

Outside AWS: **GitHub** (source), **Docker Hub** (registry) and **Slack** (notifications).

> Prometheus and Grafana are drawn as their own *Monitoring stack* group because the targets page does not say which instance hosts them.

## Infrastructure as Code

The AWS environment lives in [`infra/terraform`](infra/terraform):

| File | Purpose |
|---|---|
| `providers.tf`, `versions.tf` | AWS provider and Terraform version constraints |
| `vpc.tf` | VPC and networking |
| `security-groups.tf` | Security groups |
| `ec2.tf` + `modules/ec2/` | EC2 instances through a reusable module |
| `variables.tf`, `outputs.tf`, `terraform.tfvars.example` | Inputs and outputs |

Step-by-step guides (AWS setup, networking, security groups, EC2, deployment, connectivity tests, hand-over) are in [`infra/terraform/docs`](infra/terraform/docs).

## CI/CD pipeline

<div align="center">
<img src="docs/diagrams/pipeline-stages.svg" alt="Jenkins pipeline stages" width="100%"/>
</div>

| # | Stage | What happens | Time (build #69) |
|---|---|---|---|
| 1 | **Checkout SCM** | Jenkins loads the pipeline definition from the repository | 0.28s |
| 2 | **Checkout** | Source code is checked out | 0.25s |
| 3 | **Trivy Filesystem Scan** | Trivy scans the project files for vulnerabilities | 6s |
| 4 | **Docker Build** | Builds `ykwihar/netflix-devsecops:<build number>` | 1s |
| 5 | **Docker Hub Push** | Pushes the image to Docker Hub | 3s |
| 6 | **Deploy to K3s** | Rolls the new image out to the cluster | 3s |
| 7 | **Post Actions** | `docker rmi ${DOCKER_IMAGE}:${IMAGE_TAG} \|\| true`, then **Send Slack Message** | 0.43s |

Slack message sent after every build:

```
Pipeline SUCCESS | Job: Netflix-DevSecOps-Pipeline | Build: #<n> | Image: ykwihar/netflix-devsecops:<n> | <build URL>
```

More details: [`jenkins/README.md`](jenkins/README.md).

## Kubernetes deployment

The application runs on K3s from three manifests in [`k8s`](k8s): `namespace.yaml`, `deployment.yaml` and `service.yaml`. Details: [`k8s/README.md`](k8s/README.md).

## Monitoring

<div align="center">
<img src="docs/diagrams/monitoring-flow.svg" alt="Monitoring flow" width="100%"/>
</div>

Prometheus **pulls** metrics: on every scrape it sends an HTTP `GET` to each target's `/metrics` endpoint, and Grafana queries Prometheus with PromQL. Nothing is pushed to Kubernetes.

| Job | Endpoint | Provides |
|---|---|---|
| `jenkins` | `10.0.1.124:8080/prometheus` | Jenkins metrics |
| `kubernetes-state-metrics` | `10.0.1.22:30081/metrics` | State of the K3s objects |
| `node-exporter` (x3) | `10.0.1.124:9100`, `10.0.1.22:9100`, `10.0.1.183:9100` | CPU, memory, disk and network of each node |
| `prometheus` | `localhost:9090/metrics` | Prometheus self-monitoring |

Configuration lives in [`monitoring`](monitoring): `prometheus/prometheus.yml`, `prometheus/alerts.yml`, `exporters/` and two Grafana dashboards (`infrastructure-dashboard.json`, `kubernetes-dashboard.json`). Details: [`monitoring/README.md`](monitoring/README.md).

## Live evidence

**Jenkins: every stage green across builds #59 to #68**

![Jenkins stage view](docs/images/jenkins-stage-view.png)

**Jenkins: build #69 stage by stage**

![Jenkins build 69](docs/images/jenkins-build-69.png)

**Slack: build notifications**

![Slack notifications](docs/images/slack-notifications.png)

**Prometheus: all scrape targets UP**

![Prometheus targets](docs/images/prometheus-targets.png)

**Grafana: Node Exporter Full**

![Grafana dashboard](docs/images/grafana-node-exporter-full.png)

## Repository structure

```
.
├── app/                  Netflix Clone (TypeScript + Vite), Dockerfile, nginx.conf, docker-compose.yml
├── docs/                 diagrams, logos and screenshots used by this README
│   ├── diagrams/
│   ├── images/
│   └── logos/
├── infra/terraform/      AWS infrastructure (VPC, security groups, EC2) + guides
├── jenkins/              Jenkinsfile
├── k8s/                  namespace, deployment, service
├── monitoring/           Prometheus, alert rules, exporters, Grafana dashboards
└── README.md
```

## Documentation map

| Topic | Read |
|---|---|
| Terraform and AWS | [`infra/terraform/README.md`](infra/terraform/README.md) |
| Jenkins pipeline | [`jenkins/README.md`](jenkins/README.md) |
| Kubernetes manifests | [`k8s/README.md`](k8s/README.md) |
| Monitoring | [`monitoring/README.md`](monitoring/README.md) |
