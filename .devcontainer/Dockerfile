FROM mcr.microsoft.com/devcontainers/base:noble

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl jq unzip \
    && rm -rf /var/lib/apt/lists/*

COPY install-tools.sh /tmp/inf247-install-tools.sh
RUN bash /tmp/inf247-install-tools.sh && rm /tmp/inf247-install-tools.sh
