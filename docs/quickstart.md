# Quickstart

## 1. Environment

```bash
cp .env.example .env
```

Set at minimum:

- `TYPESAFE_API_KEY` — without it the Jev gate escalates every
  consequential call to a human (and the default approver denies). That
  is a safe way to explore, but a live agent is more interesting with
  the gate fed.
- `SOLANA_RPC_URL` — a private endpoint (Helius, QuikNode) if you have
  one; the public mainnet endpoint is the fallback.

## 2. Prove the safety core (no funds, no keys)

You need a [Crust](https://github.com/Solizardking/Crust) checkout and
Z3 (the Crust guide covers both:
[write-a-program](https://github.com/Solizardking/Crust/blob/main/docs/write-a-program.md)).
Point `CRUST_DIR` at the checkout if it isn't at
`~/.openclawd/crust`:

```bash
make prove      # all four programs, receipts refreshed in programs/receipts/
make controls   # both negative controls must come back REFUSED
```

`make prove` re-proves `jev_gate`, `spend_policy`, `signer_policy` and
`guardian` from source and compares nothing to faith: if a rule can be
broken, you get the input that breaks it.

## 3. Install the runtime surface

```bash
./install.sh
```

Installs the bundled skills into `~/.agents/skills` and
`~/.claude/skills`, lays the kit down under `~/.openclawd/agent-kit`,
and merges the MCP fleet — Clawd Compute gateway, PumpAI, Solana
Developer MCP — into your MCP client config. See
[Install](./install.md).

## 4. Wire the loop

A host runs propose → gate → execute:

1. The agent proposes a tool call. Read-only tools run immediately.
2. A consequential call goes to the gate: the host asks Jev its two
   questions, feeds the judgments to
   [`jev_gate.crust`](../programs/jev_gate.crust)'s decision rule, and
   honours the recorded decision — proceed, deny, or escalate (the
   default human approver denies).
3. MCP calls are classified by the
   [spend policy](../programs/spend_policy.crust) first: read-only
   runs, state-changing needs the operator opt-in, and a `402` is an
   error unless a payment handler was deliberately installed.
4. Anything that would sign goes through the
   [signer policy](../programs/signer_policy.crust): unsigned by
   default, remote if the operator runs an endpoint, local only if a
   host constructed that seat explicitly.
5. In dry-run (the default), a gate-cleared consequential call is
   simulated, not executed.

The full decision tables are in [Tools and the reasoning
loop](./tools.md) and [The Crust safety core](./programs.md).

## 5. Browse the fleet's MCP tools

With the installer done, your MCP client lists the fleet directly:
**272 + 213 + 5 tools** across the three hosted servers
(live-verified 2026-11-27). See [MCP](./mcp.md) for the servers, the
namespacing, and why two of the Solana docs server's five tools are
treated as consequential.
