# Restricted Guardian process

This process is a new opt-in, closed execution surface, not a replacement of the general SDK. It compiles the exact tested guardian_v1.rs directly and accepts a single bounded UTF-8 request over stdin: skill TAB effect LF, followed by EOF. Output is one fixed decision label; inspection and paperSimulation are markers, not arbitrary data access or actual trades.

Build with `docker build -f verification/guardian-v1/runtime/Dockerfile -t guardian-restricted .`. For isolated local execution run `printf 'paperTrading\tsimulate\n' | docker run --rm -i --network none --read-only --cap-drop ALL --security-opt no-new-privileges --memory 64m --pids-limit 16 guardian-restricted`. No volumes, secrets, wallet, provider or generic tool registry are needed. The host must enforce these isolation controls and request deadlines; the binary alone does not enforce OS isolation. Do not attach any wallet credentials or publish a generic command or signing endpoint.

Tests are included in the build. The existing certificate v2 covers the underlying dispatcher, not this new protocol wrapper or executable; replay and independent implementation review must precede a new certificate. The legacy CLI/HTTP/MCP and agent loop remain outside this profile. No certified admission or on-chain action is enabled.
