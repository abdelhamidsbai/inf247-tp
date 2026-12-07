#!/bin/sh
set -eu

until [ -f /etc/rancher/k3s/.configured ]; do
  sleep 1
done

exec k3s "$@"
