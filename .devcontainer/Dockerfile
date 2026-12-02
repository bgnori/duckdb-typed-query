FROM mcr.microsoft.com/devcontainers/base:ubuntu-24.04

RUN apt-get update \
    && apt-get install -y --no-install-recommends build-essential ca-certificates curl git unzip \
    && rm -rf /var/lib/apt/lists/*

RUN test "$(dpkg --print-architecture)" = amd64 \
    && curl -fsSL https://github.com/duckdb/duckdb/releases/download/v1.4.4/libduckdb-linux-amd64.zip -o /tmp/libduckdb.zip \
    && echo "09cc288295964d897b47665d1898e16e8ef176cae9ea615797fc136eae15bd5d  /tmp/libduckdb.zip" | sha256sum -c - \
    && unzip -j /tmp/libduckdb.zip libduckdb.so duckdb.h -d /tmp/libduckdb \
    && install -m 0755 /tmp/libduckdb/libduckdb.so /usr/local/lib/libduckdb.so \
    && install -m 0644 /tmp/libduckdb/duckdb.h /usr/local/include/duckdb.h \
    && ldconfig \
    && rm -rf /tmp/libduckdb /tmp/libduckdb.zip

RUN curl -fsSL https://github.com/leanprover/elan/releases/download/v4.4.0/elan-x86_64-unknown-linux-gnu.tar.gz -o /tmp/elan.tar.gz \
    && echo "0e8250aa2be86c7af929ade68db617af9edc8b9ccf6eaf5ece228250d0d032e2  /tmp/elan.tar.gz" | sha256sum -c - \
    && tar -xzf /tmp/elan.tar.gz -C /tmp \
    && sudo -u vscode /tmp/elan-init -y --no-modify-path --default-toolchain none \
    && rm /tmp/elan.tar.gz /tmp/elan-init

ENV PATH="/home/vscode/.elan/bin:${PATH}"
COPY lean-toolchain /tmp/lean-toolchain
RUN sudo -u vscode /home/vscode/.elan/bin/elan toolchain install "$(cat /tmp/lean-toolchain)" \
    && rm /tmp/lean-toolchain
