# Install

## The one-liner

```bash
curl -fsSL https://clawdcompute.us/install.sh | sh
```

One line installs the kit's runtime surface:

1. **Skills** — `solana-dev`, `certora-solana-fv` and
   `harmonic-aristotle` are copied into `~/.agents/skills/` and
   `~/.claude/skills/`. Run through `curl` the installer fetches them
   from this repository; run from a checkout it uses the local copies.
2. **The kit** — when run from a checkout, the kit's content (the
   proved Crust `programs/` with their receipts, the book, the
   constitution) is laid down under `~/.openclawd/agent-kit`, so hosts
   have a stable path to it. There is no compiled kit binary to
   install: the safety core is Crust programs, and programs are
   proved, not linked.
3. **Clawd Connectors** — the local MCP server package is cloned into
   `~/.openclawd/clawd-connectors-2` and built with npm
   (`npm install && npm run build`). It fronts Backpack, Imperial,
   Phoenix, Raydium, Metaplex, Sunrise, Helius, Jupiter, Birdeye,
   DFlow and the Clawd Compute gateway — 76 read tools by default, with
   every trading/broadcast/payment path fail-closed.
4. **MCP config** — four servers are merged into `~/.claude.json`
   (Claude Code's config; the merge is a pure JSON merge — existing
   servers and settings are preserved):

   | name | transport | endpoint |
   |---|---|---|
   | `clawdcompute` | HTTP | `https://mcp.clawdcompute.us/mcp` |
   | `pumpai` | HTTP | `https://mcp.pumpai.ai/mcp` |
   | `solana` | HTTP | `https://mcp.solana.com/mcp` |
   | `clawd-connectors` | stdio | `node ~/.openclawd/clawd-connectors-2/packages/mcp/dist/index.js` |

5. **Verification** — the installer performs a live MCP handshake
   against the gateway (`initialize`, then `tools/list`) and fails
   loudly if the gateway does not answer. An installed-but-unverified
   kit is a false claim.

Knobs: `KIT_SKIP_CONNECTORS=1` skips step 3, `KIT_SKIP_VERIFY=1`
skips step 5. Re-running is safe: every step is idempotent, and the
MCP merge reports "already up to date" when nothing changed.

## Proving the safety core

The installer does not need the Crust toolchain — the receipts in
`programs/receipts/` are the evidence. To re-prove from source, clone
[Crust](https://github.com/Solizardking/Crust) (its
[write-a-program guide](https://github.com/Solizardking/Crust/blob/main/docs/write-a-program.md)
covers the toolchain and its Z3 dependency), then in a kit checkout:

```bash
make prove     # re-proves all four programs, refreshes programs/receipts/
make controls  # re-runs both negative controls; both must be REFUSED
```

`CRUST_DIR` points the Makefile at your Crust checkout (default
`~/.openclawd/crust`).

## From a checkout, step by step

```bash
git clone https://github.com/Solizardking/OpenClawd-agent-kit
cd OpenClawd-agent-kit
./install.sh            # same installer, local sources
cp .env.example .env    # TYPESAFE_API_KEY + SOLANA_RPC_URL for hosts
make prove && make controls
```

## Requirements

- POSIX sh, `git`, and `curl`.
- Node.js + npm for the Clawd Connectors build and the JSON merge
  (python3 is the merge fallback). Without npm, the connectors step
  is skipped with a warning and the hosted servers still install.
- A Crust checkout + Z3 only if you want to re-prove the programs.

## Safety properties of the installer itself

- Writes **only inside your HOME** (`~/.agents`, `~/.claude`,
  `~/.openclawd`, `~/.claude.json`). No sudo, no root, no system
  paths.
- **No secrets**: it never prompts for, reads, or stores an API key or
  wallet key. The hosted MCP servers need no key at all; the
  connectors server reads keys from its own environment only when you
  run it.
- **No payments**: the gateway's x402-paid tools exist in the
  catalog, but nothing in the installer — or the kit's wiring — can
  pay them. See the [spend policy](./programs.md#the-spend-policy--spend_policycrust).
- **Fail-loud verification**: if the gateway handshake fails, the
  installer says so and exits non-zero rather than declaring success.
