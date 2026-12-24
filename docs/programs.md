# The Crust safety core

The kit's four safety policies are native [Crust](https://github.com/Solizardking/Crust)
programs in [`programs/`](../programs/). Each one states a policy as
rules and is proved with the Crust toolchain: every rule is checked for
every possible input. This page is the tour; the programs themselves
are the specification, and [`programs/README.md`](../programs/README.md)
carries the proof receipts and the negative controls.

## The Jev gate — `jev_gate.crust`

Before a consequential tool call runs, a judgment provider (TypeSafe
Jev, a System One model) answers two narrow questions about it: *is
this call actually consequential?* (a probability) and *should it
proceed, be denied, or go to a human?* (a verdict with a probability
and a confidence). Jev supplies judgments; the gate owns the decision:

| Situation | Decision |
|---|---|
| Provider unconfigured or unreachable | Ask human |
| Consequential probability < 0.5 | Proceed (not actually consequential) |
| `proceed` with probability ≥ 0.6 **and** confidence ≥ 0.6 | Proceed |
| `proceed` but weaker | Ask human |
| `deny` with confidence ≥ 0.5 | Deny |
| `deny` but weaker | Ask human |
| `ask_human`, or no usable verdict | Ask human |

Probabilities are basis points in the program (0.5 → 5000, 0.6 → 6000).
Escalation is always the safe direction: the human approver a host
wires in is expected to deny by default, so an unattended agent never
executes an escalated call. Every evaluation is recorded in the
program's `Gate` account — decision, and which rule fired — as the
audit log.

The negative control ([`jev_gate_bypass.crust`](../programs/controls/jev_gate_bypass.crust))
honours a weak proceed (≥ 0.4 instead of ≥ 0.6); the prover refuses it
and names the proceed-reachability rule.

## The spend policy — `spend_policy.crust`

MCP tools are classified from their server annotations, and the policy
is fail-closed:

- `readOnlyHint == true` → read-only: callable under every policy.
- Anything else — including **no annotation** — is state-changing:
  refused outright unless the operator explicitly opted in.

Payments are the sharp edge. The Clawd Compute gateway charges x402
($0.01 per call) for its payable tools. The kit **never pays
implicitly**: a charge can only happen when a host has deliberately
installed a payment handler, and a single call can never be charged
more than the per-call cap (10000 micro-USDC — the gateway's price).
The control ([`spend_cap_overflow.crust`](../programs/controls/spend_cap_overflow.crust))
drops the over-cap refusal; the prover refuses it on the cap rule.

## The signer policy — `signer_policy.crust`

Custody rules, stated as who can sign what:

- **Unsigned** (the default seat): holds only a public key. Passes
  transactions through unsigned — they fail signature verification at
  the cluster — and *cannot* sign a message: the instruction that
  would do it cannot succeed for this seat.
- **Remote**: delegates signing to an operator-run endpoint.
- **Local keypair**: exists only for parity with the original kit, and
  only when a host constructs it explicitly. The program's
  `always kind < 2 || constructed_explicitly == 1` makes "constructed
  implicitly" unrepresentable.

## The guardian — `guardian.crust`

Four skills (proof verification, sandbox coding, paper trading, onchain
attestation) and ten effects, behind one fail-closed dispatch. Every
skill may inspect; a few may run local proofs, edit a sandbox, simulate,
or produce unsigned commitments. **Sign, submit, pay, deploy and
disclose are denied for every skill** — in the program those are rules
the prover checks, not conventions. An unknown skill or an unknown
effect is denied: dispatch refines the permission matrix, and the two
named routes (inspection, paper simulation) are the only ways through.

## Scope

These proofs are about the policy models: the prover verifies the
rules as written, for every input the programs admit. They are not
bytecode-level or on-chain verification, and they do not prove that a
given host consults the programs before acting — hosts remain
responsible for wiring the recorded decisions into their execution
path, and for the truth of the judgments they feed the gate. See the
[scope note in `programs/README.md`](../programs/README.md#scope--read-this-before-citing-the-proofs).
