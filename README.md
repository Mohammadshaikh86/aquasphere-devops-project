# Project AquaSphere — Setup & Demo Runbook

This is the exact sequence to run on your laptop, in order, with what to
say at each step during your demo.

---
## 0. Prerequisites (install once, before demo day)

1. **Docker Desktop** — already installed ✅
2. **Enable Kubernetes** in Docker Desktop:
   Settings → Kubernetes → check "Enable Kubernetes" → Apply & Restart.
   Wait until the whale icon shows the green "Kubernetes running" status.
3. **Terraform**: https://developer.hashicorp.com/terraform/install
4. **Helm**: https://helm.sh/docs/intro/install/
5. **kubectl** (comes bundled with Docker Desktop's Kubernetes, or
   install separately: https://kubernetes.io/docs/tasks/tools/)
6. (Optional, for full Jenkins demo) **Jenkins**, easiest via Docker:
   ```
   docker run -d --name jenkins -p 8080:8080 -p 50000:50000 \
     -v jenkins_home:/var/jenkins_home \
     -v /var/run/docker.sock:/var/run/docker.sock \
     jenkins/jenkins:lts
   ```
   Then open http://localhost:8080 and follow the unlock-key setup wizard
   (the key is in the container logs: `docker logs jenkins`).

Verify everything:
```
docker --version
kubectl version --client
terraform -version
helm version
```

---
## 1. Build the Docker image

```
cd aquasphere/app
docker build -t aquasphere-telemetry:1.0 .
docker images | grep aquasphere
```
**Say:** "This packages our Python telemetry service and all its
dependencies into a portable container image."

Quick local sanity check (no Kubernetes yet):
```
docker run -d -p 5000:5000 --name quicktest aquasphere-telemetry:1.0
curl http://localhost:5000/telemetry
curl http://localhost:5000/metrics
docker rm -f quicktest
```

---
## 2. Provision infrastructure with Terraform

```
cd ../terraform
terraform init
terraform plan
terraform apply
```
Type `yes` when prompted.

**Say:** "Terraform reads our .tf files describing the desired state —
a namespace, a 3-replica deployment, a load-balanced service — and
creates exactly that in Kubernetes. This is Infrastructure as Code:
the same files can be re-run to recreate this environment identically
in another cluster or region."

Verify:
```
kubectl get all -n aquasphere
```
You should see 3 pods, 1 deployment, 1 service — all `Running`.

---
## 3. Install the monitoring stack (Prometheus, Grafana, ELK, Vault)

```
cd ../monitoring
chmod +x install-monitoring-stack.sh
./install-monitoring-stack.sh
```
This takes a few minutes (pulling several images). Check progress:
```
kubectl get pods -n monitoring -w
```
Wait until everything shows `Running`/`1/1` or `2/2` (Ctrl+C to stop watching).

---
## 4. Connect Prometheus to the app

```
kubectl apply -f ../k8s/04-servicemonitor.yaml
```
**Say:** "This ServiceMonitor tells Prometheus to automatically discover
and scrape our telemetry pods' /metrics endpoint every 10 seconds —
no manual configuration needed even as pods scale up or down."

---
## 5. Open the dashboards

**Grafana** (user: `admin`, password: `AquaSphere123!`):
```
kubectl port-forward -n monitoring svc/monitoring-grafana 3000:80
```
Open http://localhost:3000 → Dashboards → Import →
upload `grafana/aquasphere-dashboard.json`.

**Kibana** (logs):
```
kubectl port-forward -n monitoring svc/kibana-kibana 5601:5601
```
Open http://localhost:5601 → Discover → select the filebeat-* index
to see live container logs from your telemetry pods.

**Vault** (secrets):
```
kubectl port-forward -n monitoring svc/vault 8200:8200
```
Open http://localhost:8200, or run `monitoring/vault/vault-setup.sh`
to store/retrieve a sample secret from the terminal.

**Say while showing Grafana:** "This is our live operational visibility
— water quality, flow rate, and reservoir levels from every simulated
sensor node, refreshed every 10 seconds."

---
## 6. THE DISASTER RECOVERY DEMO (the highlight — rehearse this!)

### Scenario A: Pod failure / infrastructure failure simulation
```
kubectl get pods -n aquasphere
kubectl delete pod <one-of-the-telemetry-pod-names> -n aquasphere
kubectl get pods -n aquasphere -w
```
**Say:** "I just killed one of our three telemetry nodes — simulating a
sensor station going offline during, say, a cyberattack or hardware
failure. Watch: Kubernetes detects the pod is gone and automatically
schedules a replacement within seconds — zero manual intervention,
zero downtime for the overall service, because the other two replicas
kept serving traffic the whole time."

### Scenario B: Demand spike / drought emergency simulation
```
kubectl run -it --rm load-generator --image=busybox -n aquasphere -- \
  /bin/sh -c "while true; do wget -q -O- http://telemetry-service.aquasphere.svc.cluster.local/telemetry; done"
```
Then in another terminal:
```
kubectl get hpa -n aquasphere -w
```
**Say:** "This simulates a surge in demand — like during a drought
emergency when every region's monitoring dashboards are refreshing
constantly. The HorizontalPodAutoscaler detects rising CPU usage and
automatically scales our pods from 3 up to 8 to absorb the load."

(Ctrl+C the load generator, then `kubectl delete pod load-generator -n aquasphere` if it didn't clean up.)

### Scenario C: Region / cluster disruption (conceptual + Terraform proof)
```
cd terraform
terraform destroy -target=kubernetes_deployment.telemetry
terraform apply
```
**Say:** "This simulates losing an entire region's infrastructure and
rebuilding it from code. Because our infrastructure is fully defined
in Terraform, recovery isn't manual reconstruction — it's re-running
`terraform apply` against a healthy region or cluster. This is the
core of our disaster recovery strategy: infrastructure as code makes
the environment reproducible on demand."

---
## 7. Jenkins pipeline (if your professor wants to see CI/CD specifically)

In Jenkins UI: New Item → Pipeline → Pipeline script from SCM (or paste
the contents of `jenkins/Jenkinsfile` directly into "Pipeline script").
Click "Build Now" and show the stage view going green top to bottom.

**Say:** "Every commit triggers this pipeline automatically: build the
image, run smoke tests, preview infrastructure changes with Terraform
plan, apply them, then verify the rollout succeeded — fully automated
software delivery from code to running cluster."

---
## 8. Cleanup (after the demo)

```
cd terraform && terraform destroy
helm uninstall monitoring elasticsearch kibana filebeat vault -n monitoring
kubectl delete namespace aquasphere monitoring
```

---
## Mapping back to the assignment's required deliverables

| Requirement                  | Where it lives                                  |
|------------------------------|--------------------------------------------------|
| Dockerized applications      | `app/Dockerfile`, `app/app.py`                  |
| Terraform infra automation   | `terraform/*.tf`                                |
| Kubernetes deployments       | `k8s/*.yaml` + Terraform-managed equivalents     |
| Jenkins pipelines            | `jenkins/Jenkinsfile`                            |
| Monitoring (Prometheus/Grafana)| `monitoring/prometheus/`, `monitoring/grafana/`|
| Centralized logging (ELK)    | Elasticsearch + Kibana + Filebeat via Helm       |
| Security controls (Vault)    | `monitoring/vault/vault-setup.sh`, non-root Docker user |
| Disaster recovery demo       | Section 6 above (pod kill, autoscale, terraform destroy/apply) |
| Architecture report          | See companion Word document                      |
