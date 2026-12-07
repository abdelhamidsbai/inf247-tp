#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
edition=${1:-1}
case "$edition" in
  1|2) ;;
  *) printf 'Choisissez l’édition 1 ou 2.\n' >&2; exit 2 ;;
esac

image="docker.io/library/hopla-catalogue:$edition"
docker build --build-arg "CATALOGUE_VERSION=$edition" -t "$image" "$root/app"

archive=$(mktemp)
trap 'rm -f -- "$archive"' EXIT
docker save "$image" > "$archive"
for node in hopla-server hopla-agent; do
  printf 'Import de %s sur %s\n' "$image" "$node"
  docker exec -i "$node" ctr --address /run/k3s/containerd/containerd.sock \
    --namespace k8s.io images import - < "$archive"
done
