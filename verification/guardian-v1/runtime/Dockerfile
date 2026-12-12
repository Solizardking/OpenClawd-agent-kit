FROM rust:1.93.1-slim-bookworm AS build
WORKDIR /work
COPY crates/kit-core/src/guardian_v1.rs crates/kit-core/src/guardian_v1.rs
COPY verification/guardian-v1/runtime/main.rs verification/guardian-v1/runtime/main.rs
RUN rustc --edition=2024 --test verification/guardian-v1/runtime/main.rs -o /tmp/test && /tmp/test
RUN rustc --edition=2024 -C opt-level=2 verification/guardian-v1/runtime/main.rs -o /guardian
RUN test "$(printf 'paperTrading\tsimulate\n' | /guardian)" = paperSimulation && test "$(printf 'paperTrading\tsign\n' | /guardian)" = denied && test "$(head -c 129 /dev/zero | /guardian)" = denied
FROM debian:bookworm-slim
COPY --from=build /guardian /usr/local/bin/guardian
USER 10001:10001
ENTRYPOINT ["/usr/local/bin/guardian"]
