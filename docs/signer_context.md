# Signer policy

A **signer seat** binds one signing identity to the work an agent is
doing. Agent systems are concurrent — a service can process many users
at once, and each needs a separate signing identity — so a host
installs a seat for the duration of a task and tools use that seat
instead of reading a global key.

The policy itself — which seats exist and what each may do — is a
proved Crust program:
[`programs/signer_policy.crust`](../programs/signer_policy.crust).

## The three seats

| Seat | Can sign transactions | Can sign messages | How it comes to exist |
|---|---|---|---|
| **Unsigned** (default) | No — passes them through unsigned | No — the instruction cannot succeed | Freely; it holds only a public key |
| **Remote** | Yes, via an operator-run endpoint | Yes, via the endpoint | Host points it at the endpoint |
| **Local keypair** | Yes | Yes | **Only** by explicit host construction |

## The rules that matter

- **Unsigned is fail-closed.** It exists so read + build flows have a
  signer-shaped identity. A transaction it passes through will fail
  signature verification at the cluster, and message signing is not
  merely discouraged: in the program, the `sign_message` instruction
  requires a non-unsigned seat, so the signature cannot be produced.
- **Remote keeps custody off the agent.** The endpoint authenticates
  and authorizes on its side; the kit sends the transaction or message
  and receives the signed result. The endpoint convention is a base64
  JSON protocol (`{"transaction": …}` → signed transaction;
  `{"message": …}` → signature), with an optional bearer token from
  `KIT_REMOTE_SIGNER_TOKEN`.
- **Local is explicit or nonexistent.** The original kit's env-keypair
  custody survives for parity, behind one rule the prover checks:
  `always kind < 2 || constructed_explicitly == 1`. A local seat that
  was not explicitly constructed is unrepresentable — no default, no
  fallback, no silent custody decision.
- **A missing seat is a programming error, not a default.** A host
  that asks for the current seat outside an installed scope has a bug;
  any silent default would be a custody decision made by accident.

See [Configuration](./configuration.md) for the environment variables
(`KIT_REMOTE_SIGNER_URL`, `KIT_REMOTE_SIGNER_TOKEN`) and
[Solana](./solana.md) for how the seats are used.
