#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
infra="$root/labs/01-terraform"
work=$(mktemp -d)
image=docker.io/library/hopla-catalogue
export KUBECONFIG="$infra/kubeconfig.yaml"
export ANSIBLE_NOCOLOR=1

cleanup() {
  local result=$?
  if (( result != 0 )); then
    docker logs --tail 35 hopla-server 2>&1 || true
    docker logs --tail 35 hopla-agent 2>&1 || true
    kubectl get nodes,pods -A -o wide --request-timeout=8s || true
    kubectl get applications -n argocd -o wide --request-timeout=8s || true
  fi
  for pid in "${argo_forward_pid:-}" "${git_server_pid:-}"; do
    if [[ -n "$pid" ]]; then
      kill "$pid" 2>/dev/null || true
      wait "$pid" 2>/dev/null || true
    fi
  done
  if ! terraform -chdir="$infra" destroy -input=false -auto-approve -no-color; then
    result=1
  fi
  rm -rf -- "$work"
  exit "$result"
}
trap 'cleanup' EXIT

cd "$root"
bash labs/00-verifier.sh
terraform fmt -check -recursive labs
terraform -chdir="$infra" init -input=false -no-color
terraform -chdir="$infra" validate -no-color
terraform -chdir="$infra" apply -input=false -auto-approve -no-color
terraform -chdir="$infra" plan -input=false -detailed-exitcode -no-color

ansible-playbook -i "$infra/inventory.ini" "$infra/playbook.yml"
ansible-playbook -i "$infra/inventory.ini" "$infra/playbook.yml" | tee "$work/ansible-second.log"
for host in hopla-server hopla-agent localhost; do
  recap="^$host +: ok=[0-9]+ +changed=0 +unreachable=0 +failed=0"
  grep -Eq "$recap" "$work/ansible-second.log"
done
kubectl get nodes -o json | jq -e '
  [.items[].metadata.name] | sort == ["hopla-agent", "hopla-server"]
'

# TP 2. Vérifier la différence entre un pod nu et un Deployment.
bash labs/02-kubernetes/preparer-image.sh
kubectl run sonde --image="$image:1"
kubectl wait pod/sonde --for=condition=Ready --timeout=120s
kubectl delete pod sonde
[[ -z "$(kubectl get pod sonde --ignore-not-found -o name)" ]]

kubectl create deployment catalogue --image="$image:1" --port=80
kubectl expose deployment catalogue --port=80 --target-port=80
kubectl rollout status deployment/catalogue --timeout=150s
kubectl scale deployment catalogue --replicas=3
kubectl rollout status deployment/catalogue --timeout=150s
old=$(kubectl get pods -l app=catalogue -o jsonpath='{.items[0].metadata.name}')
kubectl delete pod "$old"
kubectl rollout status deployment/catalogue --timeout=150s
kubectl get pods -l app=catalogue -o json | jq -e --arg old "$old" '
  (.items | length) == 3 and all(.items[];
    .metadata.name != $old and any(.status.conditions[]; .type == "Ready" and .status == "True"))
'

kubectl delete deployment,service catalogue
kubectl apply --dry-run=server -k labs/02-kubernetes
kubectl apply -k labs/02-kubernetes
kubectl rollout status deployment/catalogue --timeout=150s

check_page() {
  local expected=$1
  (
    kubectl port-forward service/catalogue 8080:80 > "$work/forward.log" 2>&1 &
    pid=$!
    trap 'kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true' EXIT
    [[ "$(curl -fsS --retry 25 --retry-all-errors --retry-delay 1 http://127.0.0.1:8080/)" == *"$expected"* ]]
  )
}
check_page 'Édition 1'
bash labs/02-kubernetes/preparer-image.sh 2
kubectl set image deployment/catalogue "catalogue=$image:2"
kubectl rollout status deployment/catalogue --timeout=150s
check_page 'Édition 2'
kubectl delete -k labs/02-kubernetes

# Servir les manifestes de cette révision sur le réseau de test, avant tout push.
git init -q -b main "$work/source"
mkdir -p "$work/source/labs" "$work/source/gitops/demo"
cp -R labs/02-kubernetes "$work/source/labs/"
cp -R gitops/demo/workload "$work/source/gitops/demo/"
git -C "$work/source" add .
git -C "$work/source" -c user.name=CI -c user.email=ci@example.invalid commit -qm 'Manifestes à tester'
git clone -q --bare "$work/source" "$work/inf247.git"
git_gateway=$(docker network inspect -f '{{(index .IPAM.Config 0).Gateway}}' hopla)
git daemon --reuseaddr --export-all --base-path="$work" --listen="$git_gateway" --port=9418 "$work" &
git_server_pid=$!
git_url="git://$git_gateway:9418/inf247.git"

# TP 3. Installer Argo CD, constater la dérive, puis lancer une synchro manuelle.
kubectl apply -f gitops/argocd/namespace.yaml
kubectl apply --server-side --force-conflicts -k gitops/argocd
kubectl rollout status -n argocd deployment/argocd-server --timeout=240s
kubectl rollout status -n argocd deployment/argocd-repo-server --timeout=240s
kubectl rollout status -n argocd statefulset/argocd-application-controller --timeout=240s

# Appeler la même API que le bouton Sync de l'interface.
kubectl port-forward -n argocd svc/argocd-server 8443:443 > "$work/argocd-forward.log" 2>&1 &
argo_forward_pid=$!
argo_api=https://127.0.0.1:8443
password=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d)
token=$(jq -nc --arg password "$password" '{username:"admin", password:$password}' |
  curl -kfsS --retry 10 --retry-all-errors --retry-delay 1 -H 'Content-Type: application/json' \
    --data-binary @- "$argo_api/api/v1/session" | jq -er .token)
unset password

kubectl create --dry-run=client -f labs/03-gitops/application.yaml -o json |
  jq --arg url "$git_url" '.spec.source.repoURL = $url' |
  kubectl apply -f -

for i in 1 2; do
  if (( i == 2 )); then
    kubectl scale -n hopla-gitops deployment catalogue --replicas=1
  fi
  kubectl wait -n argocd application/hopla-etudiant --for=jsonpath='{.status.sync.status}'=OutOfSync --timeout=150s
  curl -kfsS -H "Authorization: Bearer $token" -H 'Content-Type: application/json' \
    -d '{}' "$argo_api/api/v1/applications/hopla-etudiant/sync" >/dev/null
  kubectl wait -n argocd application/hopla-etudiant --for=jsonpath='{.status.operationState.phase}'=Succeeded --timeout=150s
  kubectl wait -n argocd application/hopla-etudiant --for=jsonpath='{.status.sync.status}'=Synced --timeout=150s
  kubectl rollout status -n hopla-gitops deployment/catalogue --timeout=150s
  kubectl get -n hopla-gitops deployment catalogue -o json |
    jq -e '.spec.replicas == 3 and .status.readyReplicas == 3'
done
kubectl delete -n argocd application hopla-etudiant
kubectl delete namespace hopla-gitops

# Démo formateur. Vérifier que le manifeste a trois réplicas et que selfHeal agit.
kubectl create --dry-run=client -f gitops/demo/application.yaml -o json |
  jq --arg url "$git_url" '.spec.source.repoURL = $url' |
  kubectl apply -f -
kubectl wait -n argocd application/hopla-demo --for=jsonpath='{.status.sync.status}'=Synced --timeout=150s
kubectl rollout status -n hopla-demo deployment/catalogue --timeout=150s
kubectl scale -n hopla-demo deployment catalogue --replicas=1
kubectl wait -n hopla-demo deployment/catalogue --for=jsonpath='{.spec.replicas}'=3 --timeout=150s
kubectl rollout status -n hopla-demo deployment/catalogue --timeout=150s
