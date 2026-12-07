ARG K3S_VERSION
FROM rancher/k3s:${K3S_VERSION} AS k3s

FROM ubuntu:24.04
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates conntrack iproute2 iptables kmod mount procps python3 \
    && rm -rf /var/lib/apt/lists/*

COPY --from=k3s /bin/k3s /bin/cni /bin/runc /bin/containerd-shim-runc-v2 /usr/local/bin/
# The image distributes CNI plugins and containerd as multi-call binaries.
RUN ln -s k3s /usr/local/bin/containerd \
    && ln -s k3s /usr/local/bin/ctr \
    && for plugin in bandwidth bridge firewall flannel host-local loopback portmap; do \
        ln -s cni "/usr/local/bin/$plugin"; \
    done
COPY start.sh /usr/local/bin/start-k3s
RUN chmod 0755 /usr/local/bin/start-k3s
# Containerd needs a filesystem that can host its own overlay mounts.
VOLUME ["/var/lib/rancher/k3s"]
ENTRYPOINT ["/usr/local/bin/start-k3s"]
