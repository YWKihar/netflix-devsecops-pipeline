# Exporters & Metrics Endpoints

## 1. Node Exporter (Port 9100)
Collects system-level CPU, Memory, Disk, and Network metrics across all cluster nodes:
- **Monitoring Server:** `10.0.1.183:9100`
- **Jenkins CI/CD Server:** `10.0.1.124:9100`
- **K3s Kubernetes Server:** `10.0.1.22:9100`

## 2. Kubernetes State Metrics (NodePort 30081)
Deployed in `kube-system` namespace on the K3s cluster to expose cluster-level object states (Pods, Nodes, Deployments):
- **Endpoint:** `http://10.0.1.22:30081/metrics`
- **Grafana Dashboard ID:** `13332` (`kube-state-metrics-v2`)

## 3. Jenkins Prometheus Plugin (Port 8080)
Exposes CI/CD pipeline build duration, job status, and queue metrics:
- **Endpoint:** `http://10.0.1.124:8080/prometheus`
