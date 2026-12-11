# Lean Solana client integration

Pinned research revision: [dc82b60a710b526149e30c15700395b691126ae9](https://github.com/Solizardking/lean-solana-client/tree/dc82b60a710b526149e30c15700395b691126ae9).

The `LeanClientResearchBackend` implements the existing `LightVerify` interface but returns an error for matching account requests until authenticated account inclusion and consensus finality are supported. Mismatched account requests return false. No RPC fallback is permitted when selecting this backend.

Evidence categories: RPC account digest, RPC program attestation, shred leader signature, replay transcript comparison. These are diagnostic evidence only. The source client does not currently prove finalized account inclusion. Its shred verifier uses a supplied leader schedule, its replay comparison compares supplied transcripts rather than replaying the ledger, and its program attestation trusts RPC.

Existing `RpcStateProof` remains a trusted-RPC drift check, not a light-client proof. Its account data and slot are fetched separately, so the slot is not a cryptographic binding or a guaranteed snapshot context. Neither backend authorizes live trading.

Next: independently authenticated finalized state roots, account inclusion witnesses, chain identity and slot freshness checks, exact account data binding, pinned verifier provenance, then isolated integration tests. Only after independent validation may a production proof gate consume those results. No external service, signer, transaction or telemetry is configured by this change.

Regression tests cover account identity mismatch and the research backend's refusal to accept account state. Run `cargo test -p kit-solana` before merging; execution not performed in the authoring session.
