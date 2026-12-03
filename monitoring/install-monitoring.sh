#!/usr/bin/env bash
# Installs Prometheus + Grafana (kube-prometheus-stack) on the AKS cluster.
# Install this BEFORE the first app deployment: the app's Helm chart creates a
# ServiceMonitor, which needs the CRDs this stack installs.
set -euo pipefail

helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

# Release name "monitoring" must match serviceMonitor.releaseLabel in helm/devops-app/values.yaml
helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
  --namespace monitoring --create-namespace \
  --set alertmanager.enabled=false \
  --wait --timeout 10m

echo
echo "Grafana admin password:"
kubectl get secret monitoring-grafana -n monitoring -o jsonpath="{.data.admin-password}" | base64 -d; echo
echo
echo "Open Grafana:    kubectl port-forward svc/monitoring-grafana 3000:80 -n monitoring   -> http://localhost:3000 (user: admin)"
echo "Open Prometheus: kubectl port-forward svc/monitoring-kube-prometheus-prometheus 9090:9090 -n monitoring"
