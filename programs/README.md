# The Crust safety core

The kit's safety core as native [Crust](https://github.com/Solizardking/Crust)
programs. Each program is a policy the kit used to enforce in host code,
restated as accounts, instructions and rules, and proved with the Crust
toolchain: the prover checks every rule for every possible input, and
either proves it or produces a concrete input that breaks it.

| Program | Ported from | Rules proved |
|---|---|---:|
| [`jev_gate.crust`](jev_gate.crust) | The Jev gate decision (the kit's former gate module) | 14 / 14 |
| [`spend_policy.crust`](spend_policy.crust) | The MCP spend policy (the kit's former toolset policy) | 33 / 33 |
| [`signer_policy.crust`](signer_policy.crust) | The signer contexts (the kit's former signer module) | 33 / 33 |
| [`guardian.crust`](guardian.crust) | The guardian v1 skill policy (the former guardian-v1 models) | 19 / 19 |

Proof receipts (`.proof.json`, `.idl.json`, and the compiled `.so` for
each program) are in [`receipts/`](receipts/), one directory per
program, in the toolchain's own format.

## Negative controls

A proof is only worth something if a broken program fails it. Two
deliberately weakened variants live in [`controls/`](controls/), each
with its rules unchanged and exactly one flaw introduced:

| Control | The flaw | Result |
|---|---|---|
| [`jev_gate_bypass.crust`](controls/jev_gate_bypass.crust) | A "proceed" verdict is honoured at probability/confidence ≥ 4000 instead of ≥ 6000 — a weak judgment proceeds instead of escalating | **REFUSED** — the proceed-reachability rule is broken (witness: verdict proceed, probability 6000, confidence 4000, consequential 5000). Captured output: [`jev_gate_bypass.refused.txt`](controls/jev_gate_bypass.refused.txt) |
| [`spend_cap_overflow.crust`](controls/spend_cap_overflow.crust) | The over-cap refusal is removed, so a handled call is charged whatever price it carries | **REFUSED** — `always last_charged <= per_call_cap` and the charge rule are broken (witness: price 1 against a cap of 0). Captured output: [`spend_cap_overflow.refused.txt`](controls/spend_cap_overflow.refused.txt) |

## Re-proving

With a Crust checkout and Z3 available (see the
[Crust guide to writing a program](https://github.com/Solizardking/Crust/blob/main/docs/write-a-program.md)):

```bash
make prove     # proves all four programs into programs/receipts/
make controls  # re-runs both controls; succeeds only if both are refused
make check     # both
```

Or by hand, from the Crust checkout:

```bash
python3 -m crustcli program programs/jev_gate.crust --out-dir programs/receipts/jev_gate
python3 -m crustcli program programs/jev_gate.crust --receipt programs/receipts/jev_gate/jev_gate.proof.json
```

## Scope — read this before citing the proofs

These are **model-level proofs about the kit's safety logic**: the
prover verifies that the decision rules, as written in these programs,
hold for every input the programs admit. They are not proofs about
compiled bytecode behaviour on a live cluster, not an on-chain
verification of any deployed program, and not a proof that a host
actually consults the gate before acting. The programs record
decisions; hosts execute (or don't). What the proofs buy is that the
policy itself — the thresholds, the fail-closed defaults, the cap, the
permission matrix — cannot be talked past its own rules.
