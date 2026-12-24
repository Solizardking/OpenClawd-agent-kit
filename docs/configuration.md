# Configuration

Environment variables (see `.env.example`). Hosts read these; the
Crust programs take their inputs as instruction arguments, not from
the environment.

## Jev gate

| Variable | Effect |
|---|---|
| `TYPESAFE_API_KEY` | Enables Jev judgments. Unset ⇒ the gate escalates every consequential call (and the default approver denies). |
| `TYPESAFE_API_BASE_URL` | Optional override for the TypeSafe API base (default `https://api.typesafe.ai`). |

## MCP

| Variable | Effect |
|---|---|
| `CLAWD_COMPUTE_MCP_URL` | Optional override for the gateway MCP endpoint (default `https://mcp.clawdcompute.us/mcp`). |
| `PUMPAI_MCP_URL` | Optional override for the PumpAI MCP endpoint (default `https://mcp.pumpai.ai/mcp`). |

State-changing MCP calls are refused unless a host deliberately opts
in, and x402 charges are never paid unless a host deliberately
installs a payment handler — both decisions live in
[`programs/spend_policy.crust`](../programs/spend_policy.crust), not in
environment variables.

## Solana

| Variable | Effect |
|---|---|
| `SOLANA_RPC_URL` | RPC endpoint. Private (Helius/QuikNode) recommended; falls back to the public mainnet endpoint. |
| `KIT_REMOTE_SIGNER_URL` | If set, enables the remote signer seat (see [Signer policy](./signer_context.md)). |
| `KIT_REMOTE_SIGNER_TOKEN` | Optional bearer token for the remote signer endpoint. |

## Constitution

| Variable | Effect |
|---|---|
| `CLAWD_CONSTITUTION_PATH` | Overrides the constitution search (see [Constitution](./constitution.md)). |
