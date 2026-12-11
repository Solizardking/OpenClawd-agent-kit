/-
  OpenClawdKit.Invariants — the kit's core safety invariants, stated in Lean.

  Each definition mirrors the executable Rust model in
  `crates/kit-lean/src/invariants.rs` (same names, same transition rules),
  and each theorem is the property the Rust property tests exercise.

  STATUS: candidate proofs for the standalone model; independent Lean kernel
  checking and runtime refinement are required before claiming verification.

  When these models grow toward real Solana state, they will be restated
  over solanalib's runtime model (`Solanalib.Runtime`) — that is the path
  from kit invariants to Lean-client-verified state (see `docs/lean.md`).
-/

namespace OpenClawdKit

/-! ## Spend cap (mirrors Rust `SpendLedger`) -/

/-- A spend ledger: a hard cap and the cumulative authorized spend,
    in the smallest unit (micro-USDC, lamports, …). -/
structure SpendState where
  cap : Nat
  spent : Nat
  deriving DecidableEq, Repr

/-- Authorize a spend. Succeeds (returning the new state) iff the
    cumulative spend stays within the cap; otherwise the state is
    returned unchanged — authorization is atomic. -/
def SpendState.authorize (s : SpendState) (amount : Nat) : SpendState × Bool :=
  if s.spent + amount ≤ s.cap then
    ({ s with spent := s.spent + amount }, true)
  else
    (s, false)

/-- Spend is monotone: a successful authorization never decreases the
    cumulative spend, and a failed one changes nothing. -/
theorem SpendState.spend_monotone (s : SpendState) (amount : Nat) :
    s.spent ≤ (s.authorize amount).1.spent := by
  unfold SpendState.authorize
  split
  · exact Nat.le_add_right _ _
  · exact Nat.le_refl _

/-- The cap is respected: starting from a state within its cap, every
    authorization sequence stays within the cap. -/
theorem SpendState.cap_respected (s : SpendState) (amount : Nat)
    (h : s.spent ≤ s.cap) :
    (s.authorize amount).1.spent ≤ s.cap := by
  unfold SpendState.authorize
  split
  · rename_i hle
    exact hle
  · exact h

/-! ## The Jev gate (mirrors Rust `GateLog`) -/

/-- The gate's decision on a consequential call. -/
inductive Decision where
  | proceed
  | deny
  | askHuman
  deriving DecidableEq, Repr

/-- A consequential call's lifecycle. `executed` is reachable only from
    `judged .proceed` — that reachability fact IS the kit's central
    safety invariant: no consequential call executes without a prior
    Jev judgment. -/
inductive CallState where
  | proposed
  | judged (d : Decision)
  | executed
  | refused
  deriving DecidableEq, Repr

/-- One gate transition. -/
inductive GateStep : CallState → CallState → Prop where
  | judge (d : Decision) : GateStep .proposed (.judged d)
  | exec : GateStep (.judged .proceed) .executed
  | refuse : GateStep .proposed .refused
  | refuseAfter (d : Decision) : GateStep (.judged d) .refused

/-- A valid trace, stored newest-first, consists only of allowed transitions. -/
inductive GateTrace : List CallState → CallState → Prop where
  | start : GateTrace [.proposed] .proposed
  | step {trace : List CallState} {src dst : CallState} :
      GateTrace trace src → GateStep src dst → GateTrace (dst :: trace) dst

theorem GateTrace.current_mem {trace : List CallState} {current : CallState}
    (h : GateTrace trace current) : current ∈ trace := by
  cases h <;> simp

/-- Execution in a valid transition trace implies a prior proceed judgment.
    Arbitrary lists of states do not establish reachability. -/
theorem GateLog.no_execution_without_judgment {trace : List CallState}
    (h : GateTrace trace .executed) : (.judged .proceed) ∈ trace := by
  cases h with
  | step prior transition =>
    cases transition
    exact List.mem_cons_of_mem _ (GateTrace.current_mem prior)

/-! ## Signer policy (mirrors Rust `SignerPolicy`) -/

/-- Which programs a signer may interact with, and the most value one
    transaction may move. An empty allowlist permits nothing. -/
structure SignerPolicy where
  allowedPrograms : List String
  maxLamportsPerTx : Nat
  deriving DecidableEq, Repr

def SignerPolicy.permits (p : SignerPolicy) (program : String) (lamports : Nat) : Bool :=
  lamports ≤ p.maxLamportsPerTx && p.allowedPrograms.contains program

/-- **Fail-closed.** A policy with an empty allowlist permits
    no program at any amount. -/
theorem SignerPolicy.empty_permits_nothing (maxLamports : Nat)
    (program : String) (lamports : Nat) :
    (SignerPolicy.mk [] maxLamports).permits program lamports = false := by
  simp [SignerPolicy.permits]

end OpenClawdKit
