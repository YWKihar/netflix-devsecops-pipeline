# Jenkins CI/CD Pipeline

**Author:** Yousef Kihar

This document describes the Jenkins CI/CD setup I built for this project: the Jenkins server configuration, the declarative pipeline, Slack notifications, Prometheus metrics, credential management, and how Jenkins reaches the Kubernetes (K3s) cluster.

---

## 1. Overview

Every push to `main` runs an automated flow from source to cluster, with a Slack message at the end.

```mermaid
flowchart LR
    A[GitHub push] -->|webhook| B[Jenkins]
    B --> C[Checkout]
    C --> D[Trivy scan]
    D --> E[Docker build]
    E --> F[Push to Docker Hub]
    F --> G[Deploy to K3s]
    G --> H[Slack notification]
    B -.->|/prometheus| I[Prometheus metrics]
```

| Area | What was set up |
|---|---|
| Jenkins | Server configuration, plugins, credentials store |
| Pipeline | Declarative `Jenkinsfile`: checkout, scan, build, push, deploy |
| Notifications | Slack Notification plugin, workspace `DevSecOps-DEPI`, channel `#devsecops-notifications` |
| Monitoring | Prometheus Metrics plugin installed on Jenkins |
| Credentials | Docker Hub, GitHub, Slack, K3s kubeconfig, and two build-time application values |
| Cluster access | K3s kubeconfig stored as a Jenkins credential and used by the deploy stage |

---

## 2. Jenkins setup

- Jenkins runs as the CI server and is reached on port `8080`.
- Plugins in use:
  - **Slack Notification** for build alerts
  - **Prometheus Metrics** to expose Jenkins metrics
  - Docker, Git and credentials-related plugins used by the pipeline
  - **Role-based Authorization Strategy** for access control
- The pipeline is a Pipeline job that reads `Jenkinsfile` from the repository and starts on a GitHub webhook.

### GitHub webhook

1. In the Jenkins job, under *Build Triggers*, enable **GitHub hook trigger for GITScm polling**.
2. In GitHub, go to *Settings > Webhooks > Add webhook*:
   - Payload URL: `http://<jenkins-host>:8080/github-webhook/`
   - Content type: `application/json`
   - Event: push
3. To test, push a small change to `main` and confirm a new build appears in Jenkins.

### Access control

Roles are managed under *Manage Jenkins > Manage and Assign Roles*.

| Role | Intended access |
|---|---|
| `viewer` | Read-only: Overall/Read, Job/Read |
| Runner role | View jobs, start and cancel builds. No configuration or credentials access |
| Admin | Full control (owner) |

---

## 3. Pipeline

Defined in the `Jenkinsfile`.

| # | Stage | Purpose |
|---|---|---|
| 1 | **Checkout** | Pulls the repository using the stored GitHub credential |
| 2 | **Trivy Filesystem Scan** | Scans the source for vulnerabilities, misconfigurations and secrets. Currently report-only |
| 3 | **Docker Build** | Builds the image from `app/`, with build arguments injected from credentials |
| 4 | **Docker Hub Push** | Logs in with the stored credential and pushes `ywkihar/netflix-devsecops:<BUILD_NUMBER>` |
| 5 | **Deploy to K3s** | Runs on `main` only. Applies manifests, updates the image, waits for the rollout |

Options: `timestamps()`, `disableConcurrentBuilds()`, a 30 minute timeout and a build discarder that keeps recent builds.

Fixes made while stabilizing the first runs:

- The `Dockerfile` is in `app/`, so the Docker build context was corrected to `app`.
- Build, push and deploy now use the same image name and build-number tag.
- Each stage records its name in `env.CURRENT_STAGE`, so a failure alert names the stage that failed.
- A truncated line in the Slack helper caused a Groovy compile error before stage one. It was restored.

---

## 4. Slack notifications

The pipeline posts build results to **`#devsecops-notifications`** in the **DevSecOps-DEPI** Slack workspace using the Slack Notification plugin and the `slack-token` credential.

- **Success:** `Pipeline SUCCESS | Job: <job> | Build: #<n> | Image: <image>:<n> | <build link>`
- **Failure:** a failure message that includes the failed stage.
- The helper wraps `slackSend` in `try/catch`, so a Slack problem never fails the build.

---

## 5. Prometheus metrics

The **Prometheus Metrics** plugin is installed on Jenkins. It exposes build and system metrics at the `/prometheus` endpoint so a Prometheus server can scrape them and feed dashboards such as Grafana.

---

## 6. Credentials

All secrets live in *Manage Jenkins > Credentials* (System store, Global scope). The `Jenkinsfile` references them by ID through `withCredentials`, so values are never committed and Jenkins masks them in console output.

| Credential ID | Type | Description | Used for |
|---|---|---|---|
| `github-git-creds` | Username with password (token) | GitHub Repository Access | Checkout from GitHub |
| `dockerhub-creds` | Username with password (token) | Docker Hub | Pushing the image |
| `slack-token` | Secret text | Slack Notifications Token | Slack Notification plugin |
| `K3s-Deployment-Access` | Secret file | K3s Deployment Access, file `jenkins-kubeconfig.yaml` | Cluster access for the deploy stage |
| `VITE_API_ENDPOINT` | Secret text | Front-end API endpoint | Docker build argument |
| `TMDB_API_KEY` | Secret text | Movie API key | Docker build argument |

---

## 7. Cluster access with a kubeconfig credential

Jenkins does not hold cluster credentials on disk or in the repository. The kubeconfig is uploaded once as a **Secret file** credential (`K3s-Deployment-Access`, file name `jenkins-kubeconfig.yaml`). The deploy stage binds it to a temporary file for the duration of the stage only:

```groovy
stage('Deploy to K3s') {
  when { branch 'main' }
  steps {
    withCredentials([file(credentialsId: 'K3s-Deployment-Access', variable: 'KUBECONFIG')]) {
      sh '''
        kubectl apply -f k8s/
        kubectl set image deployment/<deployment> <container>=ywkihar/netflix-devsecops:${BUILD_NUMBER}
        kubectl rollout status deployment/<deployment>
        kubectl get pods
      '''
    }
  }
}
```

Why this approach:

- The kubeconfig never appears in Git or in build logs.
- Access is scoped to the Jenkins job and can be rotated by replacing the credential, with no change to the `Jenkinsfile`.
- `kubectl` picks up the file through the `KUBECONFIG` environment variable.

---

## 8. Known gaps and next steps

- Make the Trivy stage a gate (`--exit-code 1`, severity `HIGH,CRITICAL`).
- Add a `trivy image` scan after the build and before the push.
- Run the container as a non-root user.
- Keep the image tag in the Kubernetes manifest in step with the tag Jenkins deploys.
- Add a post-deploy health check.
- Add Prometheus scrape config and a Grafana dashboard for the Jenkins metrics.
