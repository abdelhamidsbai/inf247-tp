FROM mcr.microsoft.com/devcontainers/base:noble

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl jq python3-venv unzip \
    && rm -rf /var/lib/apt/lists/*

COPY install-tools.sh requirements.yml /tmp/inf247/
RUN bash /tmp/inf247/install-tools.sh /tmp/inf247/requirements.yml && rm -rf /tmp/inf247
ENV PATH="/opt/inf247-ansible/bin:${PATH}" ANSIBLE_COLLECTIONS_PATH="/opt/inf247-collections"
