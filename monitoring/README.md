# Monitoring & Observability Stack

**Author:** Mohamed Selim

This document describes the Monitoring & Observability setup I built for this project: the Prometheus server configuration, multi-node and Kubernetes exporters, alerting rules, Grafana dashboards, access control, and stabilization fixes across the AWS infrastructure.

## 1. Overview

Every infrastructure node, CI/CD pipeline job, and Kubernetes cluster resource is continuously scraped and visualized in real time, with automated alerting rules evaluating system health every 15 seconds.

| Area | What was set up |
| :--- | :--- |
| **Monitoring Server** | Dedicated AWS EC2 instance (`10.0.1.183`) running Prometheus and Grafana as `systemd` services |
| **Prometheus** | Time-series scraping (`15s` interval), alert evaluation, and Basic Auth protection on port `9090` |
| **Node Exporters** | System metrics agents running on port `9100` across Monitoring, Jenkins, and K3s EC2 nodes |
| **Kubernetes Metrics** | `kube-state-metrics` deployed in `kube-system` and exposed via NodePort `30081` on K3s (`10.0.1.22`) |
| **Jenkins Metrics** | Scrapes `/prometheus` on port `8080` (`10.0.1.124`) exposed by the Jenkins Prometheus Metrics plugin |
| **Alerting Rules** | 7 threshold and availability rules defined in `prometheus/alerts.yml` |
| **Grafana** | Visualization server on port `3000` with exported JSON dashboards for EC2 nodes and K3s |

## 2. Monitoring Server & Prometheus Setup

- **Prometheus** runs on the Monitoring EC2 instance (`10.0.1.183`) and is reached on port **`9090`**.
- **Grafana** runs on the same instance and is reached on port **`3000`**.
- Both services are managed via **`systemd`** (`prometheus.service` and `grafana-server.service`) so they start automatically on instance boot.
- **Security & Access Control:**
  - Prometheus is secured using HTTP Basic Auth configured in `/etc/prometheus/web.config.yml` (`--web.config.file`).
  - AWS Security Groups restrict internal exporter ports (`9100`, `30081`, `8080`) exclusively to the Monitoring server's private IP (`10.0.1.183/32`).

### Verifying Scrape Targets

1. Open `http://<monitoring-host>:9090/targets` and authenticate with the Prometheus credentials.
2. Confirm all 4 scrape pools (`prometheus`, `node-exporter`, `jenkins`, and `kubernetes-state-metrics`) show state **`UP`** (6/6 healthy endpoints).

## 3. Exporters & Scrape Targets

Defined in `monitoring/prometheus/prometheus.yml` (`scrape_interval: 15s`).

| Job Name | Target Endpoint | Host / Node | Metrics Collected |
| :--- | :--- | :--- | :--- |
| `prometheus` | `localhost:9090/metrics` | Monitoring EC2 (`10.0.1.183`) | Prometheus internal engine, TSDB, and scrape health |
| `node-exporter` | `10.0.1.183:9100/metrics` | Monitoring EC2 (`10.0.1.183`) | CPU, Memory, Disk I/O, filesystem, and network stats |
| `node-exporter` | `10.0.1.124:9100/metrics` | Jenkins EC2 (`10.0.1.124`) | CPU, Memory, Disk I/O, filesystem, and network stats |
| `node-exporter` | `10.0.1.22:9100/metrics` | K3s Cluster EC2 (`10.0.1.22`) | CPU, Memory, Disk I/O, filesystem, and network stats |
| `jenkins` | `10.0.1.124:8080/prometheus` | Jenkins EC2 (`10.0.1.124`) | Pipeline build durations, job statuses, and executor queue |
| `kubernetes-state-metrics` | `10.0.1.22:30081/metrics` | K3s Cluster EC2 (`10.0.1.22`) | Cluster nodes, pods, deployments, replica sets, and restarts |

## 4. Alerting Rules

Defined in `monitoring/prometheus/alerts.yml` and evaluated every `15s`.

| Alert Name | Condition / Threshold | For | Severity | Purpose |
| :--- | :--- | :--- | :--- | :--- |
| `HighCPUUsage` | CPU usage `> 80%` | `2m` | `warning` | Detects sustained CPU saturation on any EC2 node |
| `HighMemoryUsage` | Available RAM `< 20%` (`> 80%` used) | `2m` | `warning` | Warns before out-of-memory (OOM) kills occur |
| `LowDiskSpace` | Root `/` usage `> 85%` | `2m` | `critical` | Prevents disk exhaustion from container images/logs |
| `InstanceDown` | `up{job="node-exporter"} == 0` | `1m` | `critical` | Alerts immediately when any EC2 server goes offline |
| `PrometheusTargetDown` | `up == 0` | `1m` | `critical` | Detects failure of any exporter or metrics endpoint |
| `KubernetesNodeNotReady` | `kube_node_status_condition{condition="Ready",status="true"} == 0` | `2m` | `critical` | Alerts if the K3s node enters a `NotReady` state |
| `PodRestartingFrequently` | Container restarts `> 3` in `15m` | `2m` | `warning` | Catches CrashLoopBackOff or unstable application pods |

**Alert Validation:**
- Tested `InstanceDown` end-to-end by temporarily stopping `node_exporter` on a target node, verifying the rule transitioned from `Inactive` -> `Pending` -> `Firing` in `http://<monitoring-host>:9090/alerts`, and confirming automatic recovery once restarted.

## 5. Grafana Dashboards & Access Control

- **Datasource Provisioning:** Connected to Prometheus (`http://localhost:9090`) with Basic Auth credentials configured under **Connections > Data sources**.
- **Dashboards** (exported as code in `monitoring/grafana/dashboards/`):
  1. **`infrastructure-dashboard.json` (Grafana ID: `1860` — Node Exporter Full):** Displays real-time CPU load, memory allocation, disk usage, and network throughput with an instance selector (`10.0.1.183`, `10.0.1.124`, `10.0.1.22`).
  2. **`kubernetes-dashboard.json` (Grafana ID: `13332` — kube-state-metrics-v2):** Visualizes K3s cluster pod/CPU/memory requests vs. capacity, node readiness, deployments, and pod health.
- **User Access Control:** Managed under **Administration > Users and access > Users** with dedicated team accounts scoped by role (`Admin` for full dashboard/datasource management, `Viewer` for read-only live monitoring).

## 6. Live Verification Screenshots

### Prometheus Targets (`6/6 UP`)
![Prometheus Targets](screenshots/prometheus-targets.png)

### Grafana Infrastructure Dashboard — Node Exporter Full (`ID: 1860`)
![Grafana Dashboard](screenshots/grafana-dashboard.png)

## 7. Fixes Made While Stabilizing the Stack

- **Replaced deprecated Kubernetes dashboard (`ID: 315` -> `ID: 13332`):** Dashboard `315` relied on legacy Kubelet metric names and rendered `N/A` panels. Imported `kube-state-metrics-v2` (`13332`), which maps directly to `kube-state-metrics` v2.13.0 metrics.
- **Exposed `kube-state-metrics` via NodePort `30081`:** Created service `kube-state-metrics-nodeport` in `kube-system` on K3s (`10.0.1.22:30081`) and opened inbound Security Group rules from `10.0.1.183/32` so Prometheus could scrape cluster state externally.
- **Resolved `HTTP 403 Forbidden` on Jenkins metrics:** Disabled endpoint authentication under **Manage Jenkins > System > Prometheus** (`Enable authentication for prometheus end-point`) so Prometheus can scrape `/prometheus` without a Jenkins API token.
- **Updated Grafana datasource after enabling Prometheus Basic Auth:** Configured `basicAuth` in Grafana's Prometheus datasource settings so dashboard queries remained uninterrupted after securing port `9090`.

## 8. Repository Structure

```text
monitoring/
├── README.md                                 # Monitoring architecture and setup documentation
├── prometheus/
│   ├── prometheus.yml                        # Scrape configurations for all cluster targets
│   └── alerts.yml                            # Alerting rules for system health and Kubernetes pods
├── grafana/
│   └── dashboards/
│       ├── infrastructure-dashboard.json     # Node Exporter Full (ID: 1860)
│       └── kubernetes-dashboard.json         # kube-state-metrics-v2 (ID: 13332)
├── exporters/
│   ├── node-exporter.yml                     # Node Exporter targets inventory
│   └── kubernetes-metrics.md                 # K3s kube-state-metrics integration notes
└── screenshots/
    ├── prometheus-targets.png                # Live Prometheus scrape targets (6/6 UP)
    └── grafana-dashboard.png                 # Live Grafana Kubernetes cluster dashboard
```

## 9. Known Gaps and Next Steps

- **Alertmanager & Slack Integration:** Deploy Prometheus Alertmanager and connect it to the `#devsecops-notifications` Slack channel so `Firing` alerts post alongside Jenkins build notifications.
- **Dedicated Jenkins CI/CD Dashboard:** Import a Jenkins-specific Grafana dashboard (such as ID `9964`) to visualize build durations, success/failure trends, and queue wait times from the existing `jenkins` scrape job.
- **HTTPS / Reverse Proxy:** Place Grafana (`3000`) and Prometheus (`9090`) behind an Nginx reverse proxy with TLS certificates instead of plain HTTP.
- **Dynamic Service Discovery:** Replace static private IPs in `prometheus.yml` with AWS EC2 Service Discovery (`ec2_sd_configs`) using instance tags to support auto-scaling nodes automatically.
