#!/usr/bin/env bash
set -euo pipefail

terraform version
k3d version
kubectl version --client
docker info --format '{{.ServerVersion}}'
terraform fmt -check -recursive labs

# TP 1. Le plan est vérifié sous forme JSON pour éviter de dépendre de sa langue.
(
  cd labs/01-terraform
  terraform init -input=false
  terraform validate
  terraform apply -input=false -auto-approve
  [[ "$(curl -fsS --retry 12 --retry-all-errors --retry-delay 1 http://127.0.0.1:8080/)" == *"Édition 1"* ]]
  terraform plan -input=false -detailed-exitcode

  terraform plan -input=false -var=port=8081 -out=port.tfplan
  terraform show -json port.tfplan | jq -e '
    any(.resource_changes[]; .address == "docker_container.catalogue" and
      (.change.actions | sort) == ["create", "delete"])
  '

  docker rm -f hopla-catalogue
  terraform plan -input=false -out=derive.tfplan
  terraform show -json derive.tfplan | jq -e '
    any(.resource_changes[]; .address == "docker_container.catalogue" and .change.actions == ["create"])
  '
  terraform destroy -input=false -auto-approve
  [[ -z "$(docker ps -a --filter name=hopla-catalogue --format '{{.Names}}')" ]]
)

# Bonus S3. Aucun identifiant AWS réel et aucun appel au service AWS.
(
  cd labs/01-terraform/bonus-s3
  docker run --detach --rm --name hopla-s3 -p 127.0.0.1:5000:5000 motoserver/moto:5.1.5
  trap 'docker stop hopla-s3 >/dev/null' EXIT
  curl -fsS --retry 15 --retry-all-errors --retry-delay 1 http://127.0.0.1:5000/ >/dev/null
  terraform init -input=false
  terraform validate
  terraform apply -input=false -auto-approve
  [[ "$(curl -fsS http://127.0.0.1:5000/)" == *"hopla-catalogue-tp"* ]]
  terraform destroy -input=false -auto-approve
)

# TP 2. Vérifie le remplacement d'un pod et les deux éditions de la page.
(
  cd labs/02-kubernetes
  forward_pid=
  cleanup() {
    if [[ -n "$forward_pid" ]]; then
      kill "$forward_pid" 2>/dev/null || true
    fi
    k3d cluster delete hopla
  }
  k3d cluster create hopla
  trap cleanup EXIT
  [[ "$(kubectl config current-context)" == "k3d-hopla" ]]

  docker build -t hopla-catalogue:1 ../../app
  docker build --build-arg CATALOGUE_VERSION=2 -t hopla-catalogue:2 ../../app
  k3d image import hopla-catalogue:1 hopla-catalogue:2 -c hopla
  kubectl apply --dry-run=server -f catalogue.yaml
  kubectl apply -f catalogue.yaml
  kubectl rollout status deployment/catalogue --timeout=120s

  check_edition() {
    kubectl port-forward service/catalogue 8080:80 &
    forward_pid=$!
    [[ "$(curl -fsS --retry 15 --retry-all-errors --retry-delay 1 http://127.0.0.1:8080/)" == *"$1"* ]]
    kill "$forward_pid"
    wait "$forward_pid" || true
    forward_pid=
  }
  check_edition "Édition 1"

  kubectl scale deployment catalogue --replicas=3
  kubectl rollout status deployment/catalogue --timeout=120s
  old_pod=$(kubectl get pods -l app=catalogue -o jsonpath='{.items[0].metadata.name}')
  kubectl delete pod "$old_pod"
  kubectl rollout status deployment/catalogue --timeout=120s
  kubectl wait --for=condition=Ready pods -l app=catalogue --timeout=120s
  kubectl get pods -l app=catalogue -o json | jq -e --arg old "$old_pod" '
    (.items | length) == 3 and all(.items[];
      .metadata.name != $old and any(.status.conditions[]; .type == "Ready" and .status == "True"))
  '

  kubectl set image deployment/catalogue catalogue=hopla-catalogue:2
  kubectl rollout status deployment/catalogue --timeout=120s
  check_edition "Édition 2"
)
