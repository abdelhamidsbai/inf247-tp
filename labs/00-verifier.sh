#!/usr/bin/env bash
set -euo pipefail

terraform version
ansible-playbook --version
kubectl version --client
docker info --format 'Docker répond (serveur {{.ServerVersion}})'
