# MCP servers

The kit's default agent reach runs over MCP (Model Context Protocol).
Four servers are wired, all working out of the box: `install.sh`
merges them into your MCP client config (Claude Code's
`~/.claude.json`, or any client that speaks MCP) without disturbing
existing entries.

| Server | URL | Transport | Tools | What it is |
|---|---|---|---|---|
| `clawdcompute` | `https://mcp.clawdcompute.us/mcp` | streamable HTTP | 272 | The OpenClawd gateway: market data, perps, wallet reads, x402 registry, prediction markets, PumpFun analytics |
| `pumpai` | `https://mcp.pumpai.ai/mcp` | streamable HTTP | 213 | PumpAI: perps, trading, research |
| `solana` | `https://mcp.solana.com/mcp` | streamable HTTP | 5 | The Solana Foundation's official developer MCP: docs search, expert Q&A, Anchor/Solana Kit upgrade helpers |
| `clawd-connectors` | local (built by the installer) | stdio | 76 (read) | The Clawd Connectors server: Backpack, Imperial, Phoenix, Raydium, Metaplex, Sunrise, Helius, Jupiter, Birdeye, DFlow and the whole Clawd Compute gateway behind one local MCP |

Tool counts were live-verified with real `tools/list` calls on
2026-11-27 (485 hosted tools across the first three).

## How a host uses them

A host connects to the servers, reads each server's tool list, and
exposes the tools to the reasoning loop under namespaced names —
`clawdcompute__gateway_get_bots`, `pumpai__…`, `solana__…` — so the
agent sees one flat, collision-free catalog of 485+ tools.

## Tool classification (the part that keeps you safe)

MCP tool annotations decide what may run, under the
[spend policy](./programs.md#the-spend-policy--spend_policycrust):

- `readOnlyHint: true` → **read-only**, callable under every policy.
- Anything else — including **no annotation** — is **state-changing**:
  refused outright unless the operator explicitly opted in, and then
  only through the Jev gate.

The kit never pays implicitly: a state-changing call that draws an
x402 `402` from the gateway is an error, unless a host has
deliberately installed a payment handler — and even then never more
than the per-call cap (10000 micro-USDC, the gateway's $0.01 price).
These rules are not conventions in this kit; they are the proved rules
of `spend_policy.crust`.

Two of the Solana docs server's five tools deserve a note:
`Solana_Expert_Ask_For_Help` and `Ask_Solana_Docs_Question` are
unannotated upstream, so the policy classifies them as state-changing
despite their read-only nature — they stay refused until opted in.
That is the fail-closed default working as designed; the docs-search
tool is annotated read-only and works everywhere.

## Scope notes

- The gateway and PumpAI servers are the kit's own fleet. The Solana
  Developer MCP is the Solana Foundation's, listed on
  [solana.ai](https://solana.ai) (see [Solana.ai
  resources](./solana-ai.md)).
- The gateway also serves a public catalog page at
  <https://clawdcompute.us/tools>; the MCP endpoint is the
  machine-readable one.
