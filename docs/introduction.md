# Introduction

**OpenClawd Agent Kit** is a Solana agent kit whose safety core is
written in [Crust](https://github.com/Solizardking/Crust): the policies
that decide what an agent may do — the judgment gate, the spend policy,
the signer policy, the guardian — are Crust programs, proved with the
Crust toolchain for every possible input. It is the world's first
Crust agent kit.

What carried over from the kit's earlier incarnations: the Clawd
constitution (byte-for-byte), the signer-context design, and the scope
— Solana tools, the MCP fleet, bundled skills. What is new:

- **The safety core is proved policy.** The four policies live in
  [`programs/`](../programs/) as native Crust programs. The prover
  checks every rule for every input, and the negative controls in
  [`programs/controls/`](../programs/controls/) show that weakened
  variants are refused, with the broken rules named.
- **Jev in the reasoning loop.** TypeSafe's System One model gates
  every consequential tool call with typed judgments and
  probabilities; the decision rule stays in the gate program; the gate
  fails closed.
- **MCP access.** The Clawd Compute gateway (272 tools), PumpAI (213
  tools) and the Solana Developer MCP, behind the proved spend
  policy — the wiring cannot pay x402 charges or trade autonomously.
- **Skills and wiring are the runtime surface.** Crust does not host
  the agent's runtime glue. Hosts run the loop; the programs are the
  proved policy the loop enforces.

## The pieces

| Piece | Role |
|---|---|
| `programs/jev_gate.crust` | The Jev gate decision rule |
| `programs/spend_policy.crust` | MCP classification + x402 charge policy |
| `programs/signer_policy.crust` | Signer seats and who may sign what |
| `programs/guardian.crust` | Skill × effect permission matrix + dispatch |
| `programs/controls/` | Negative controls (must be refused) |
| `skills/` | Bundled agent skills (solana-dev, certora-solana-fv, harmonic-aristotle) |
| `verification/crust-fixtures/` | Crust arithmetic research fixtures |
| `docs/` | This book |

## Safety posture

Dry-run by default. Fail-closed gate. No key custody by default. No
autonomous payments. The constitution in every preamble. These are
fleet standing rules, and the kit's defaults encode them rather than
merely recommending them — the encoding is the proved part.

## Scope

The proofs are model-level: they cover the decision rules as written
in the programs, for every input the programs admit. They are not
bytecode-level or on-chain verification, and they do not by themselves
make a host consult the gate. See the
[scope note](../programs/README.md#scope--read-this-before-citing-the-proofs).
