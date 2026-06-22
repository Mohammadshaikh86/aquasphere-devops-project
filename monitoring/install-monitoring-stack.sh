#!/bin/bash
# install-monitoring-stack.sh
#
# Installs Prometheus, Grafana, ELK Stack, and Vault into the local
# Kubernetes cluster using Helm — the standard, repeatable way DevOps
# teams install these tools (instead of hand-writing hundreds of lines
# of raw YAML for each one).
#
# Prerequisite: Helm installed (https://helm.sh/docs/intro/install/)
# Run this AFTER your Kubernetes cluster (Docker Desktop) is running.

set -e

echo ">>> Adding Helm repositories..."
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo add grafana https://grafana.github.io/helm-charts
helm repo add elastic https://helm.elastic.co
helm repo add hashicorp https://helm.releases.hashicorp.com
helm repo update

echo ">>> Creating monitoring namespace..."
kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -

echo ">>> Installing Prometheus + Grafana (kube-prometheus-stack bundles both)..."
helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  --set grafana.adminPassword=AquaSphere123! \
  --set prometheus.prometheusSpec.serviceMonitorSelectorNilUsesHelmValues=false

echo ">>> Installing Elasticsearch..."
helm upgrade --install elasticsearch elastic/elasticsearch \
  --namespace monitoring \
  --set replicas=1 \
  --set minimumMasterNodes=1 \
  --set resources.requests.cpu=200m \
  --set resources.requests.memory=1Gi

echo ">>> Installing Kibana..."
helm upgrade --install kibana elastic/kibana \
  --namespace monitoring

echo ">>> Installing Filebeat (ships container logs into Elasticsearch)..."
helm upgrade --install filebeat elastic/filebeat \
  --namespace monitoring

echo ">>> Installing Vault (dev mode, for demo purposes only)..."
helm upgrade --install vault hashicorp/vault \
  --namespace monitoring \
  --set "server.dev.enabled=true"

echo ""
echo ">>> Done. Useful commands:"
echo "kubectl get pods -n monitoring"
echo "kubectl port-forward -n monitoring svc/monitoring-grafana 3000:80      # Grafana UI"
echo "kubectl port-forward -n monitoring svc/kibana-kibana 5601:5601         # Kibana UI"
echo "kubectl port-forward -n monitoring svc/vault 8200:8200                 # Vault UI"
