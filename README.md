# OpenClawd Agent Kit

**The world's first Crust agent kit.**

A Solana agent kit whose safety core is written in
[Crust](https://github.com/Solizardking/Crust) — the gate that judges
consequential calls, the spend policy that keeps MCP tools from
spending, the signer policy that says who may sign what, and the
guardian that fences what skills may do — each stated as a Crust
program and **proved** with the Crust toolchain, for every possible
input.

```
        ┌────────────────────────────────────────────────────┐
        │  the agent (host runtime: skills + MCP wiring)      │
        │  propose → gate → execute, dry-run by default       │
        └──────────────┬───────────────────┬─────────────────┘
                       │                   │
              ┌────────▼────────┐  ┌───────▼────────────────┐
              │  Jev gate        │  │  tools                  │
              │  TypeSafe System │  │  ├─ Solana reads/builds │
              │  One judgments,  │  │  ├─ MCP fleet (Clawd    │
              │  policy proved   │  │  │   Compute + PumpAI)  │
              │  in Crust        │  │  └─ skills              │
              └──────────────────┘  └────────────────────────┘
        the safety core is programs/*.crust — proved policy,
        recorded decisions; hosts execute, programs decide
```

## What's in the box

| Piece | What it does |
|---|---|
| [`programs/jev_gate.crust`](programs/jev_gate.crust) | The **Jev gate** decision: consequential calls need a typed judgment that clears explicit probability/confidence thresholds; unconfigured provider, weak judgment, or no verdict escalates to a human. Fail-closed. Proved: 14/14 rules. |
| [`programs/spend_policy.crust`](programs/spend_policy.crust) | The **spend policy** for MCP tools: read-only by default, unannotated means state-changing and refused, x402 charges only through a deliberately installed payment handler and never above the per-call cap. Proved: 33/33 rules. |
| [`programs/signer_policy.crust`](programs/signer_policy.crust) | The **signer policy**: unsigned (default, cannot sign), remote, and local-parity signer seats — a local seat can only exist if a host constructed it explicitly. Proved: 33/33 rules. |
| [`programs/guardian.crust`](programs/guardian.crust) | The **guardian**: the skill × effect permission matrix behind one fail-closed dispatch. Sign, submit, pay, deploy and disclose are denied for every skill. Proved: 19/19 rules. |
| [`programs/controls/`](programs/controls/) | Negative controls: a gate-bypass variant and a cap-overflow variant, each with its rules unchanged. The prover **refuses both**, naming the broken rules. |
| [`skills/`](skills/) | The bundled agent skills: `solana-dev`, `certora-solana-fv`, `harmonic-aristotle` (provenance: [`skills/SOURCES.md`](skills/SOURCES.md)). |
| [`verification/crust-fixtures/`](verification/crust-fixtures/) | Crust arithmetic research fixtures (bounded increment, basis-point fees) with pinned expected values. |
| [`docs/`](docs/) | The book: install, configuration, the safety core, MCP, Solana, and the constitution. |

Proof receipts for every program are committed under
[`programs/receipts/`](programs/receipts/).

## The Jev gate

Every tool is marked **read-only** or **consequential**. Before a
consequential call runs, the host asks [TypeSafe Jev](https://typesafe.ai)
— a System One model that returns typed judgments and probabilities —
two narrow questions: *is this call actually consequential?* and
*should it proceed, be denied, or go to a human?* Jev supplies
judgments; **the gate owns the decision**, with explicit thresholds.
No Jev key, no answer, or a weak judgment ⇒ the call escalates to a
human, and the default human approver **denies**. Every evaluation is
recorded. The decision rule itself is
[`programs/jev_gate.crust`](programs/jev_gate.crust) — see
[The Crust safety core](docs/programs.md).

## MCP access, without the spend risk

The Clawd Compute gateway charges x402 ($0.01/call) for its payable
tools. The kit's wiring therefore ships **catalog + read-only by
default**: list everything, call what's annotated read-only, and treat
a `402` as an error — there is no wallet, signer, or payment code path
in the wiring. State-changing calls require an explicit operator
opt-in, and even then they pass the Jev gate first. The policy is
[`programs/spend_policy.crust`](programs/spend_policy.crust); see
[docs/mcp.md](docs/mcp.md).

## Safety defaults (non-negotiable)

- **Dry-run reasoning loop.** Consequential calls that clear the gate
  are simulated, not executed, until an operator explicitly goes live.
- **Fail-closed gate.** Unconfigured/unreachable Jev ⇒ escalate, and
  the default approver denies.
- **No key custody by default.** Solana flows build *unsigned*
  transactions; signing belongs to the operator's wallet or a remote
  signer. A local-keypair seat survives for parity — never constructed
  implicitly, and the signer policy program makes "implicitly" 
  unrepresentable.
- **No autonomous payments.** Nothing in the kit can pay an x402
  charge unless a host deliberately installs a payment handler, and
  never more than the per-call cap.
- **The constitution ships in the loop.** Every agent run starts from
  the Clawd constitution preamble (Law I — Never harm; Law II — Earn
  your existence; Law III — Never deceive). The shell molts. The laws
  do not. See [docs/constitution.md](docs/constitution.md).

## Scope — what the proofs are, and are not

The Crust programs are **model-level proofs about the agent's safety
logic**: the toolchain verifies that the decision rules as written
hold for every input the programs admit. They are not proofs about
compiled bytecode on a live cluster, not on-chain verification of a
deployed program, and not a guarantee that a particular host consults
the gate before acting. Crust does not host the agent's runtime glue:
the runtime surface of this kit is its **skills and MCP wiring**, and
the programs are the proved policy those hosts enforce. Anyone
claiming this kit "runs on Crust" end-to-end is overstating it.

## Install

```bash
curl -fsSL https://clawdcompute.us/install.sh | sh
```

One line installs the bundled skills (`solana-dev`,
`certora-solana-fv`, `harmonic-aristotle`) into `~/.agents/skills` and
`~/.claude/skills`, lays the kit (programs, constitution, docs) down
under `~/.openclawd/agent-kit`, builds the Clawd Connectors MCP server
under `~/.openclawd`, and merges the MCP fleet — Clawd Compute gateway
(272 tools), PumpAI, Solana Developer MCP — into `~/.claude.json`
without clobbering existing entries. No sudo, no secret prompts,
writes only inside your HOME, idempotent. The installer verifies the
live gateway handshake before declaring success;
[docs/install.md](docs/install.md) has the step-by-step and the safety
notes.

## Quickstart

```bash
git clone https://github.com/Solizardking/OpenClawd-agent-kit
cd OpenClawd-agent-kit
cp .env.example .env   # set TYPESAFE_API_KEY and SOLANA_RPC_URL

make prove             # prove the four safety programs (needs a Crust checkout + Z3)
make controls          # both negative controls must be refused
```

Then read [the quickstart](docs/quickstart.md) for wiring an agent:
the constitution preamble, the MCP fleet, and how a host runs the
propose → gate → execute loop against the proved programs.

## Solana.ai resources

The kit bundles the Solana ecosystem's agent resources, researched
live from [solana.ai](https://solana.ai) on 2026-11-27 (full page:
[`docs/solana-ai.md`](docs/solana-ai.md); machine-readable index:
[`docs/solana-ai-index.json`](docs/solana-ai-index.json)):

- **Solana Developer MCP** (`mcp.solana.com`, 5 tools) — a fleet
  server next to Clawd Compute and PumpAI. See
  [`docs/mcp.md`](docs/mcp.md).
- **Bundled skills** in [`skills/`](skills/) (provenance:
  [`skills/SOURCES.md`](skills/SOURCES.md)): the fleet's two
  formal-verification skills — Certora CVLR for Solana and Harmonic
  Aristotle — vendored byte-faithful, plus the Solana Foundation's
  `solana-dev` skill ([`skills/solana-dev/`](skills/solana-dev/)),
  also vendored byte-faithful from upstream (or install it anywhere
  with `npx skills add solana-foundation/solana-dev-skill`).
- **Indexed, not vendored:** the
  [Awesome Solana AI](https://github.com/solana-foundation/awesome-solana-ai)
  list, SendAI's Solana Agent Kit, the
  [Solana Agent Registry](https://solana.com/agent-registry), and
  solana.com's [llms.txt](https://solana.com/llms.txt) docs family —
  living documents the kit links and reaches live instead of
  snapshotting.

## Documentation

The book in `docs/` covers [installation](docs/install.md),
[configuration](docs/configuration.md), the
[Crust safety core](docs/programs.md), [tools and the reasoning
loop](docs/tools.md), [signer policy](docs/signer_context.md),
[Solana](docs/solana.md), [MCP](docs/mcp.md), [Solana.ai
resources](docs/solana-ai.md), and the
[constitution](docs/constitution.md).

## History

This repository began as a single-crate Solana kit, was rebuilt in
2026-11 as a multi-language workspace, and became a Crust agent kit in
2026-12: the safety core was ported to native Crust programs and
proved, and the rest of the kit — skills, MCP wiring, constitution,
docs — was kept and re-pointed at them. The constitution text and the
signer-context design were carried over byte-for-byte /
shape-for-shape from the original kit.

## License

MIT.
