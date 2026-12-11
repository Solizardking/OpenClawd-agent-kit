FROM rust:1.93.1-slim-bookworm
SHELL ["/bin/bash","-o","pipefail","-c"]
ENV DEBIAN_FRONTEND=noninteractive ELAN_HOME=/opt/elan PATH=/opt/elan/bin:$PATH
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl git zstd xz-utils pkg-config libssl-dev build-essential python3 && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh -o /tmp/elan-init.sh && sh /tmp/elan-init.sh -y --default-toolchain none && rm /tmp/elan-init.sh && elan toolchain install leanprover/lean4:v4.34.0
WORKDIR /work
COPY . .
RUN bash scripts/check-guardian-v1.sh
RUN python3 verification/guardian-v1/check-axioms.py
RUN mkdir /report && printf '%s\n' '{"ok":true,"scope":"restricted-guardian-v1","authorizesExecution":false}' > /report/health
USER 10001
EXPOSE 8080
CMD ["python3","-m","http.server","8080","--bind","0.0.0.0","--directory","/report"]
