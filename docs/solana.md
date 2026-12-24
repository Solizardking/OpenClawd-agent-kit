# Solana

Solana access in the kit follows the [signer
policy](./signer_context.md): reads and unsigned builds are the
default; anything that signs goes through a seat, and the seat rules
are proved in
[`programs/signer_policy.crust`](../programs/signer_policy.crust).

## Reads and builds

- **Balance** of an address, **token accounts** (parsed, with mints
  and amounts), and **transaction status** — all read-only, callable
  under every policy.
- **Unsigned transaction builds** (for example a Jupiter swap): the
  kit composes the transaction and leaves it unsigned. Signing belongs
  to the operator's wallet or a remote signer.
- **Transfers**: the transfer flow builds the transaction and routes
  it through the current signer seat. With the default unsigned seat,
  the transaction simply cannot be signed — by design.

## RPC

`SOLANA_RPC_URL` selects the endpoint. A private endpoint (Helius,
QuikNode) is strongly recommended over the public mainnet URL, which
is the fallback when the variable is unset.

## What the kit does not do

- **No server-side signing for user-facing launches.** Token launches
  are signed in the user's own wallet, in their browser — never by a
  kit process holding a key.
- **No implicit local custody.** A local keypair seat exists only when
  a host constructs it explicitly; the program's
  `always kind < 2 || constructed_explicitly == 1` rule is the
  enforcement, checked by the prover.
- **No trading endpoints beyond what hosts wire.** The kit's Solana
  surface is balance/token/status reads, unsigned builds, and
  seat-signed transfers. Trading venues plug in as MCP servers or
  host tools, behind the same gate and spend policy as everything
  else.
