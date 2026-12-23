# Crust arithmetic research fixtures

A small, offline companion to OpenClawd's existing Rust and Lean workspace. It reuses the exact source and expected-value fixtures from [Clawdbot PR #7](https://github.com/Solizardking/clawdbot/pull/7), pinned to [its merged commit](https://github.com/Solizardking/clawdbot/commit/6eb93f2577cf378febc153e27e1c30b0ec11da3c).

| File | Meaning | Cases |
|---|---|---:|
| counter.crust / cases.json | Bounded integer increment | 257 |
| fee.crust / fee-cases.json | Synthetic basis-point arithmetic | 48 |

All 305 expected values were independently recomputed using arbitrary-precision integer arithmetic during adaptation. This checks fixture values only; it is not execution of Crust source, a proof, or evidence about a compiled Rust or sBPF program. The original sources and fixtures are copied without alteration.

See the [pinned Crust language guide](https://github.com/Solizardking/Crust/blob/7cade47276e943fb672727f20284526325dda20c/docs/language.md) for checked arithmetic. Crust's language and its program prover are distinct from this kit's existing Lean verification; neither substitutes for evidence about the other.

## Developer adoption

The kit retains its existing Rust workspace and Lean artifacts. This isolated example shows developers how to express small, deterministic formulas in Crust. Before claiming compatibility, independently compile the examples in an isolated workspace, compare outputs to the pinned cases, record version and artifact hashes, and report failures separately from mathematical results.

This directory is not a runtime port. It is not imported by any crate, installer, tool registry, agent, HTTP service, or transaction workflow. It has no keys, network calls, wallet operations, live orders, tool execution or agent delegation. Human review remains separate from arithmetic evidence.
