#!/usr/bin/env bash
set -euo pipefail

terraform_version=1.13.5
k3d_version=v5.8.3
kubectl_version=v1.31.5

case "$(uname -m)" in
  x86_64) arch=amd64 ;;
  aarch64|arm64) arch=arm64 ;;
  *) printf 'Architecture non prise en charge : %s\n' "$(uname -m)" >&2; exit 1 ;;
esac

downloads=$(mktemp -d)
trap 'rm -rf "$downloads"' EXIT
cd "$downloads"

download() {
  curl --fail --silent --show-error --location --retry 4 --output "$2" "$1"
}

terraform_archive="terraform_${terraform_version}_linux_${arch}.zip"
terraform_checksums="terraform_${terraform_version}_SHA256SUMS"
terraform_url="https://releases.hashicorp.com/terraform/$terraform_version"
download "$terraform_url/$terraform_archive" "$terraform_archive"
download "$terraform_url/$terraform_checksums" "$terraform_checksums"
awk -v file="$terraform_archive" '$2 == file { print; found=1 } END { if (!found) exit 1 }' "$terraform_checksums" > terraform.sha256
sha256sum --check terraform.sha256
unzip -q "$terraform_archive" terraform

kubectl_url="https://dl.k8s.io/release/$kubectl_version/bin/linux/$arch/kubectl"
download "$kubectl_url" kubectl
download "$kubectl_url.sha256" kubectl.sha256
printf '%s  kubectl\n' "$(cat kubectl.sha256)" | sha256sum --check

k3d_binary="k3d-linux-$arch"
k3d_url="https://github.com/k3d-io/k3d/releases/download/$k3d_version"
download "$k3d_url/$k3d_binary" "$k3d_binary"
download "$k3d_url/checksums.txt" k3d_checksums.txt
awk -v file="$k3d_binary" '
  { path = $2; sub(/^\*/, "", path); sub(/^.*\//, "", path) }
  path == file { print $1 "  " file; found=1 }
  END { if (!found) exit 1 }
' k3d_checksums.txt > k3d.sha256
sha256sum --check k3d.sha256

install -m 0755 terraform kubectl /usr/local/bin/
install -m 0755 "$k3d_binary" /usr/local/bin/k3d
