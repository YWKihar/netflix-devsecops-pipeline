<div align="center">

# Netflix DevSecOps Pipeline

**A Jenkins CI/CD pipeline that scans, builds, publishes and deploys a React Netflix Clone to a K3s cluster on AWS EC2, with Slack notifications and Prometheus + Grafana monitoring.**

<img src="docs/logos/aws.svg" height="40" alt="AWS"/>&nbsp;&nbsp;
<img src="docs/logos/jenkins.svg" height="40" alt="Jenkins"/>&nbsp;&nbsp;
<img src="docs/logos/trivy.svg" height="40" alt="Trivy"/>&nbsp;&nbsp;
<img src="docs/logos/docker.svg" height="40" alt="Docker"/>&nbsp;&nbsp;
<img src="docs/logos/k3s.svg" height="40" alt="K3s"/>&nbsp;&nbsp;
<img src="docs/logos/slack.svg" height="40" alt="Slack"/>&nbsp;&nbsp;
<img src="docs/logos/prometheus.svg" height="40" alt="Prometheus"/>&nbsp;&nbsp;
<img src="docs/logos/grafana.svg" height="40" alt="Grafana"/>&nbsp;&nbsp;
<img src="docs/logos/github.svg" height="40" alt="GitHub"/>

<br/><br/>

<img src="docs/diagrams/workflow.svg" alt="DevSecOps workflow" width="100%"/>

</div>

---

## Table of Contents

1. [What this project does](#what-this-project-does)
2. [Tech stack](#tech-stack)
3. [AWS architecture](#aws-architecture)
4. [Pipeline stages](#pipeline-stages)
5. [Slack notifications](#slack-notifications)
6. [Monitoring](#monitoring)
7. [Live evidence](#live-evidence)
8. [Repository layout](#repository-layout)
9. [Author](#author)

---

## What this project does

Every run of the **Netflix-DevSecOps-Pipeline** Jenkins job takes the source from GitHub, scans it, builds a Docker image tagged with the build number, pushes it to Docker Hub, deploys it to a K3s cluster, cleans up the build host and reports the result to Slack. Prometheus and Grafana watch Jenkins and every cluster node the whole time.

## Tech stack

| | Tool | Role |
|---|---|---|
| <img src="docs/logos/aws.svg" height="22"/> | **AWS EC2 / VPC** | Hosts Jenkins and the K3s nodes inside one VPC subnet (`10.0.1.x`), reached through an Internet Gateway and an Elastic IP |
| <img src="docs/logos/jenkins.svg" height="22"/> | **Jenkins 2.580.3** | Runs the `Netflix-DevSecOps-Pipeline` job |
| <img src="docs/logos/trivy.svg" height="22"/> | **Trivy** | Filesystem vulnerability scan |
| <img src="docs/logos/docker.svg" height="22"/> | **Docker + Docker Hub** | Builds `ykwihar/netflix-devsecops:<build number>` and stores it |
| <img src="docs/logos/k3s.svg" height="22"/> | **K3s** | Lightweight Kubernetes cluster running the app |
| <img src="docs/logos/slack.svg" height="22"/> | **Slack** | `#devsecops-notifications`, posted by the `Jenkins-DevSecOps` app |
| <img src="docs/logos/prometheus.svg" height="22"/> | **Prometheus + node-exporter** | Scrapes Jenkins, the nodes and kube-state-metrics |
| <img src="docs/logos/grafana.svg" height="22"/> | **Grafana** | *Node Exporter Full* dashboard on the Prometheus data source |
| <img src="docs/logos/kubernetes.svg" height="22"/> | **kube-state-metrics** | State of the Kubernetes objects |
| <img src="docs/logos/react.svg" height="22"/> | **React** Netflix Clone | The workload being delivered |
| <img src="docs/logos/github.svg" height="22"/> | **GitHub** | Source repository |

## AWS architecture

<div align="center">
<img src="docs/diagrams/aws-architecture.svg" alt="AWS architecture" width="100%"/>
</div>

| EC2 instance | Private IP | What runs on it |
|---|---|---|
| Jenkins server | `10.0.1.124` | Jenkins `:8080` with the `/prometheus` endpoint, Docker, Trivy, node-exporter `:9100` |
| K3s node | `10.0.1.22` | kube-state-metrics on NodePort `30081`, node-exporter `:9100` |
| K3s node | `10.0.1.183` | node-exporter `:9100` |

Outside AWS: **GitHub** (source), **Docker Hub** (registry) and **Slack** (notifications).

> The Prometheus targets page does not say which instance runs Prometheus and Grafana, so the diagram shows them as their own *Monitoring stack* group inside the VPC. Move it onto the right instance if you want it exact.

## Pipeline stages

<div align="center">
<img src="docs/diagrams/pipeline-stages.svg" alt="Pipeline stages" width="100%"/>
</div>

| # | Stage | What happens | Time (build #69) |
|---|---|---|---|
| 1 | **Checkout SCM** | Jenkins loads the pipeline definition from the repository | 0.28s |
| 2 | **Checkout** | Source code is checked out | 0.25s |
| 3 | **Trivy Filesystem Scan** | Trivy scans the project files for vulnerabilities | 6s |
| 4 | **Docker Build** | Builds `ykwihar/netflix-devsecops:<build number>` | 1s |
| 5 | **Docker Hub Push** | Pushes the image to Docker Hub | 3s |
| 6 | **Deploy to K3s** | Rolls the new image out to the K3s cluster | 3s |
| 7 | **Post Actions** | `docker rmi ${DOCKER_IMAGE}:${IMAGE_TAG} \|\| true`, then **Send Slack Message** | 0.43s |

Builds #59 to #68 all finished with every stage green, each in about 16 to 25 seconds.

## Slack notifications

The last post action sends one message per build to `#devsecops-notifications`:

```
Pipeline SUCCESS | Job: Netflix-DevSecOps-Pipeline | Build: #<n> | Image: ykwihar/netflix-devsecops:<n> | <build URL>
```

The image tag in the message equals the Jenkins build number, so every notification ties a build to the exact image that was pushed.

## Monitoring

<div align="center">
<img src="docs/diagrams/monitoring-flow.svg" alt="Monitoring flow" width="100%"/>
</div>

**How the monitoring reaches Kubernetes:** it does not send anything. Prometheus **pulls**: on every scrape it sends an HTTP `GET` to each target's metrics endpoint and stores the answer. Grafana then queries Prometheus with PromQL.

| Job | Endpoint | Provides |
|---|---|---|
| `jenkins` | `10.0.1.124:8080/prometheus` | Jenkins metrics |
| `kubernetes-state-metrics` | `10.0.1.22:30081/metrics` | State of the K3s objects |
| `node-exporter` (x3) | `10.0.1.124:9100`, `10.0.1.22:9100`, `10.0.1.183:9100` | CPU, memory, disk and network of each node |
| `prometheus` | `localhost:9090/metrics` | Prometheus self-monitoring |

All targets report **UP**. kube-state-metrics is reachable on **NodePort 30081**, which is what lets Prometheus scrape it through the node's private IP.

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

## Repository layout

```
.
├── README.md
└── docs
    ├── diagrams          animated SVG diagrams (+ png/ static copies)
    ├── logos             tool logos used in the diagrams
    └── images            screenshots from the running environment
```

## Author

**YWKihar** - [GitHub](https://github.com/YWKihar)
