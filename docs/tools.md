# Tools and the reasoning loop

## Consequential is the load-bearing flag

Every capability an agent can call is either **read-only** or
**consequential**: a call that moves funds, signs, trades, sends,
deletes, or otherwise changes external state in a way that is hard to
reverse. When in doubt, a call is consequential — and for MCP tools the
classification is not a vibe: it comes from the server's annotations,
and *no* annotation means consequential (see
[MCP](./mcp.md) and the [spend policy](./programs.md#the-spend-policy--spend_policycrust)).

## The reasoning loop

A host drives its reasoner (an LLM backend, a scripted planner, a test
double) through propose → gate → execute cycles:

1. **Read-only tools** run immediately.
2. **Consequential tools** go to the Jev gate first (below).
3. In **dry-run** (the default), a gate-cleared consequential call is
   *simulated*: the loop records what would have run and feeds a
   synthetic result back. The tool is never invoked.
4. The loop emits an event transcript (executed, simulated, denied,
   escalated, final) for audit.

## The Jev gate

For each consequential call, the host asks TypeSafe Jev two questions
in one System One request, over a state object containing the
constitution, the tool name, its arguments, and the agent's rationale:

- `consequential` — a probability: that executing this call changes
  external state irreversibly.
- `verdict` — a choice over `proceed` / `deny` / `ask_human`, with a
  probability and a confidence.

The decision rule is code, and in this kit the code is a proved Crust
program: [`programs/jev_gate.crust`](../programs/jev_gate.crust).
Probabilities are basis points there (0.5 → 5000, 0.6 → 6000):

| Situation | Decision |
|---|---|
| Jev unconfigured or unreachable | Ask human |
| `consequential` probability < 0.5 | Proceed (not actually consequential) |
| `proceed` with probability ≥ 0.6 **and** confidence ≥ 0.6 | Proceed |
| `proceed` but weaker | Ask human |
| `deny` with confidence ≥ 0.5 | Deny |
| `deny` but weaker | Ask human |
| `ask_human`, or no usable verdict | Ask human |

Escalations go to a human approver; the default approver denies, so an
unattended kit never executes an escalated call. Every evaluation is
recorded — in the program, the `Gate` account's decision and the rule
that fired are the audit log. The weakened variant in
[`programs/controls/jev_gate_bypass.crust`](../programs/controls/jev_gate_bypass.crust)
(honouring proceed at ≥ 0.4) is refused by the prover on exactly the
rule that keeps weak judgments from proceeding.

## Where tools come from

- **Solana tools** a host exposes (balance, token accounts, tx status
  as read-only; transfers as consequential, only when a signer seat is
  installed) — see [Solana](./solana.md) and the
  [signer policy](./signer_context.md).
- **MCP catalogs**: the Clawd Compute + PumpAI + Solana Developer MCP
  servers, namespaced (`clawdcompute__…`, `pumpai__…`, `solana__…`),
  classified from MCP annotations — see [MCP](./mcp.md).
- **Skills**: the bundled skills in [`skills/`](../skills/) extend
  what the agent knows; what they may *do* is fenced by the
  [guardian](./programs.md#the-guardian--guardiancrust).

The gate and the loop treat built-in and custom tools identically.
