#!/usr/bin/env bash
set -euo pipefail

infra=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../01-terraform" && pwd)
cd "$infra"

terraform init -input=false
terraform apply -input=true
ANSIBLE_NOCOLOR=1 ansible-playbook -i inventory.ini playbook.yml
kubectl --kubeconfig "$infra/kubeconfig.yaml" get nodes
printf '\nDans le terminal qui servira pour kubectl, lancez :\nexport KUBECONFIG=%q\n' "$infra/kubeconfig.yaml"
