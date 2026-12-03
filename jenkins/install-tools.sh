#!/usr/bin/env bash
# Installs everything both Jenkins pipelines need on an Ubuntu Jenkins server:
#   Jenkinsfile.infra : Terraform, TFLint, Checkov, Ansible, ansible-lint, Azure CLI
#   Jenkinsfile.app   : Docker, Azure CLI, kubectl, Helm, Trivy, Node.js 20
# Assumes Jenkins is installed and runs as the "jenkins" user.
set -euo pipefail

sudo apt-get update
sudo apt-get install -y ca-certificates gnupg software-properties-common curl unzip pipx docker.io

# Docker without sudo for Jenkins
sudo usermod -aG docker jenkins

# Terraform (official HashiCorp apt repo)
curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" \
  | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt-get update && sudo apt-get install -y terraform

# Ansible (official PPA)
sudo add-apt-repository --yes --update ppa:ansible/ansible
sudo apt-get install -y ansible

# TFLint
curl -s https://raw.githubusercontent.com/terraform-linters/tflint/master/install_linux.sh | bash

# Checkov and ansible-lint for the jenkins user
sudo -u jenkins -H pipx install checkov
sudo -u jenkins -H pipx install ansible-lint
sudo -u jenkins -H pipx ensurepath

# Azure CLI, then kubectl + kubelogin through it
command -v az >/dev/null || curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash
sudo az aks install-cli

# Helm 3
curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# Trivy
curl -sfL https://raw.githubusercontent.com/aquasecurity/trivy/main/contrib/install.sh | sudo sh -s -- -b /usr/local/bin

# Node.js 20 for the unit test stage
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt-get install -y nodejs

sudo systemctl restart jenkins

terraform -version | head -1; ansible --version | head -1; tflint --version | head -1
docker --version; az version -o tsv | head -1; kubectl version --client; helm version --short; trivy --version | head -1; node -v
