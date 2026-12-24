# Crust arithmetic research fixtures

A small, offline companion to the kit's Crust programs. It reuses the
exact source and expected-value fixtures from [Clawdbot PR #7](https://github.com/Solizardking/clawdbot/pull/7), pinned to [its merged commit](https://github.com/Solizardking/clawdbot/commit/6eb93f2577cf378febc153e27e1c30b0ec11da3c).

The directory contains two Crust models:

- `counter.crust`: a bounded counter whose `inc` operation saturates at its cap instead of wrapping.
- `fee.crust`: a basis-point fee calculation with checked widening multiplication and an explicit overflow failure.

`counter-cases.json` and `fee-cases.json` pin success values and named failure reasons. These are source/model fixtures for arithmetic research: they do **not** claim that a Crust program was compiled, deployed, or executed on Solana, and no compiler execution is performed by this fixture directory. The kit's proved safety programs — with toolchain receipts — live in [`programs/`](../../programs/).
