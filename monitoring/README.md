# Monitoring Setup (Prometheus & Grafana)

**Author:** Mohamed Selim

This document describes the monitoring setup I built for this project: the Prometheus server configuration, node and Kubernetes exporters, alert rules, Grafana dashboards, access control, and fixes made while connecting the cluster.

## 1. Overview

Prometheus scrapes metrics from all three EC2 servers, Jenkins, and the K3s cluster every 15 seconds, evaluates alert rules, and feeds live dashboards in Grafana.

| Area | What was set up |
| :--- | :--- |
| **Monitoring Server** | Dedicated AWS EC2 instance (`10.0.1.183`) running Prometheus and Grafana as `systemd` services |
| **Prometheus** | Scrapes metrics every `15s`, evaluates alert rules, and runs on port `9090` |
| **Node Exporters** | Installed on port `9100` on the Monitoring, Jenkins, and K3s EC2 instances |
| **Kubernetes Metrics** | `kube-state-metrics` deployed in `kube-system` and exposed via NodePort `30081` on K3s (`10.0.1.22`) |
| **Jenkins Metrics** | Scrapes `/prometheus` on port `8080` (`10.0.1.124`) from the Jenkins Prometheus Metrics plugin |
| **Alert Rules** | 7 alert rules defined in `monitoring/prometheus/alerts.yml` |
| **Grafana** | Runs on port `3000` with two imported dashboards saved as JSON files |

## 2. Prometheus and Grafana Setup

- Prometheus runs on the Monitoring EC2 (`10.0.1.183`) on port `9090`.
- Grafana runs on the same server on port `3000`.
- Both run as `systemd` services (`prometheus` and `grafana-server`) so they restart automatically if the server reboots.
- AWS Security Groups restrict internal metrics ports (`9100`, `30081`, `8080`) so only the Monitoring server (`10.0.1.183/32`) can reach them.
- Prometheus web UI is protected with Basic Auth configured on the server (`/etc/prometheus/web.config.yml`, omitted from Git so credentials are not committed).

### Checking Targets

1. Open `http://<monitoring-host>:9090/targets` and log in.
2. Confirm all 4 jobs (`prometheus`, `node-exporter`, `jenkins`, `kubernetes-state-metrics`) show state `UP` (6/6 endpoints).

## 3. Exporters and Scrape Targets

Defined in `monitoring/prometheus/prometheus.yml` (`scrape_interval: 15s`).

| Job Name | Target Endpoint | Host / Node | What it collects |
| :--- | :--- | :--- | :--- |
| `prometheus` | `localhost:9090/metrics` | Monitoring EC2 (`10.0.1.183`) | Prometheus server health and scrape metrics |
| `node-exporter` | `10.0.1.183:9100/metrics` | Monitoring EC2 (`10.0.1.183`) | Host CPU, RAM, disk, and network metrics |
| `node-exporter` | `10.0.1.124:9100/metrics` | Jenkins EC2 (`10.0.1.124`) | Host CPU, RAM, disk, and network metrics |
| `node-exporter` | `10.0.1.22:9100/metrics` | K3s Cluster EC2 (`10.0.1.22`) | Host CPU, RAM, disk, and network metrics |
| `jenkins` | `10.0.1.124:8080/prometheus` | Jenkins EC2 (`10.0.1.124`) | Build duration, job status, and queue metrics |
| `kubernetes-state-metrics` | `10.0.1.22:30081/metrics` | K3s Cluster EC2 (`10.0.1.22`) | Nodes, pods, deployments, and container restarts |

## 4. Alert Rules

Defined in `monitoring/prometheus/alerts.yml` and checked every `15s`.

| Alert Name | Condition | For | Severity | Purpose |
| :--- | :--- | :--- | :--- | :--- |
| `HighCPUUsage` | CPU usage `> 80%` | `2m` | `warning` | Alerts when an EC2 node has high CPU load |
| `HighMemoryUsage` | Used RAM `> 80%` | `2m` | `warning` | Alerts before a server runs out of memory |
| `LowDiskSpace` | Root `/` usage `> 85%` | `2m` | `critical` | Alerts before disk fills up from images or logs |
| `InstanceDown` | `up{job="node-exporter"} == 0` | `1m` | `critical` | Alerts if any EC2 instance goes down |
| `PrometheusTargetDown` | `up == 0` | `1m` | `critical` | Alerts if any scrape target stops responding |
| `KubernetesNodeNotReady` | `kube_node_status_condition{condition="Ready",status="true"} == 0` | `2m` | `critical` | Alerts if the K3s node is not in `Ready` state |
| `PodRestartingFrequently` | Container restarts `> 3` in `15m` | `2m` | `warning` | Alerts when a pod keeps crashing and restarting |

### Testing Alerts

- Stopped `node_exporter` temporarily on one server to test `InstanceDown`.
- Verified the alert moved from `Inactive` to `Pending` and then `Firing` in `http://<monitoring-host>:9090/alerts`, and returned to `Inactive` after starting the service back up.

## 5. Grafana Dashboards and Access Control

- **Data source:** Prometheus (`http://localhost:9090`) added under **Connections > Data sources** with Basic Auth enabled.
- **Dashboards** (exported in `monitoring/grafana/dashboards/`):
  1. `infrastructure-dashboard.json` (Grafana ID `1860` - Node Exporter Full): Shows CPU, memory, disk, and network usage for all three EC2 instances (`10.0.1.183`, `10.0.1.124`, `10.0.1.22`).
  2. `kubernetes-dashboard.json` (Grafana ID `13332` - kube-state-metrics-v2): Shows K3s cluster nodes, pods, deployments, and resource requests vs. capacity.
- **Access control:** Managed under **Administration > Users and access > Users** (`Admin` role for managing dashboards and data sources, `Viewer` role for read-only access).

## 6. Live Verification Screenshots

### Prometheus Targets (`6/6 UP`)
![Prometheus Targets](screenshots/prometheus-targets.png)

### Grafana Infrastructure Dashboard - Node Exporter Full (`ID: 1860`)
![Grafana Dashboard](screenshots/grafana-dashboard.png)

## 7. Fixes Made While Setting Up

- **Switched Kubernetes dashboard from ID `315` to `13332`:** Dashboard `315` used old Kubelet metric names and showed `N/A` on panels. Replaced it with `kube-state-metrics-v2` (`13332`) which matches the installed `kube-state-metrics` version.
- **Exposed `kube-state-metrics` via NodePort `30081`:** Created a NodePort service (`kube-state-metrics-nodeport`) in `kube-system` on K3s (`10.0.1.22:30081`) and allowed port `30081` from `10.0.1.183/32` in AWS Security Groups so Prometheus could scrape it.
- **Fixed `403 Forbidden` on Jenkins `/prometheus`:** Unchecked `Enable authentication for prometheus end-point` under **Manage Jenkins > System > Prometheus** so Prometheus can scrape Jenkins metrics without a token.
- **Updated Grafana data source credentials:** Added Basic Auth credentials to the Prometheus data source in Grafana after enabling `web.config.yml` on port `9090`.

## 8. Repository Structure

```text
monitoring/
├── README.md                                 # Monitoring setup documentation
├── prometheus/
│   ├── prometheus.yml                        # Prometheus scrape jobs
│   └── alerts.yml                            # Alerting rules
├── grafana/
│   └── dashboards/
│       ├── infrastructure-dashboard.json     # Node Exporter Full (ID: 1860)
│       └── kubernetes-dashboard.json         # kube-state-metrics-v2 (ID: 13332)
├── exporters/
│   ├── node-exporter.yml                     # Node Exporter targets list
│   └── kubernetes-metrics.md                 # K3s kube-state-metrics notes
└── screenshots/
    ├── prometheus-targets.png                # Prometheus targets (6/6 UP)
    └── grafana-dashboard.png                 # Grafana Node Exporter dashboard
```

## 9. Known Gaps and Next Steps

- Deploy Prometheus Alertmanager and send `Firing` alerts to the `#devsecops-notifications` Slack channel.
- Add a Grafana dashboard for the Jenkins metrics (such as ID `9964`) to track build duration and success/failure rates.
- Put Grafana (`3000`) and Prometheus (`9090`) behind an Nginx reverse proxy with HTTPS.
- Replace static private IPs in `prometheus.yml` with AWS EC2 service discovery (`ec2_sd_configs`).