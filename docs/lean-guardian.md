# LEAN Guardian — stage 0 lockdown

Status: implementation candidate, not formal verification. No proof checker is connected yet.

The reasoning loop still supports dry-run simulation and advisory Jev decisions. Its live consequential execution path always returns a denial while the Guardian is unavailable. ToolRegistry::call also rejects every consequential tool, so callers using the registry directly cannot bypass this rule. Tools are consequential by default; only explicitly classified read-only tools can dispatch. Unknown tools cannot dispatch. This intentionally changes live-mode compatibility.

This protects the registry boundary, not arbitrary direct Rust calls, underlying network clients, signers or tools incorrectly labeled read-only. Audit those boundaries and classifications before making a system-wide claim. No live trades, deployments, signing, payments or external prover requests are enabled by this patch.

## Next proof-backed gate

Before enabling any action, design and independently review a trusted verifier and exact action binding: canonical typed action, policy and statement identities, dependency closure and permitted axioms, authenticated fresh state where relevant, replay protection, atomic budget reservation, isolated execution credentials and durable evidence. The pinned Lean Solana research backend cannot currently authenticate finalized account inclusion. Human or model approval cannot substitute for a proof.

The regression tests exercise stage-zero denial and direct registry dispatch. Run cargo test -p kit-core and workspace checks. No Rust or Lean toolchain was available in the authoring environment; tests have not been run here. Audit read-only classifications and downstream consumers affected by the new default.
