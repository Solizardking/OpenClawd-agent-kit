import SkillPolicy

namespace GuardianV1
open ClawdSkills

inductive Outcome where
  | inspection | paperSimulation | denied
  deriving DecidableEq, Repr

def dispatch : Option Skill → Option Effect → Outcome
  | some _, some .inspect => .inspection
  | some .paperTrading, some .simulate => .paperSimulation
  | _, _ => .denied

theorem dispatch_refines_policy (s : Skill) (e : Effect)
    (h : dispatch (some s) (some e) ≠ .denied) :
    permits s e = true := by
  cases s <;> cases e <;> simp_all [dispatch, permits]

theorem unknown_skill_denied (e : Option Effect) :
    dispatch none e = .denied := by
  cases e <;> rfl

theorem unknown_effect_denied (s : Option Skill) :
    dispatch s none = .denied := by
  cases s <;> rfl

theorem no_sign_dispatch (s : Option Skill) : dispatch s (some .sign) = .denied := by
  cases s with
  | none => rfl
  | some s => cases s <;> rfl

theorem no_submit_dispatch (s : Option Skill) : dispatch s (some .submit) = .denied := by
  cases s with
  | none => rfl
  | some s => cases s <;> rfl

theorem no_pay_dispatch (s : Option Skill) : dispatch s (some .pay) = .denied := by
  cases s with
  | none => rfl
  | some s => cases s <;> rfl

theorem no_deploy_dispatch (s : Option Skill) : dispatch s (some .deploy) = .denied := by
  cases s with
  | none => rfl
  | some s => cases s <;> rfl

theorem no_disclose_dispatch (s : Option Skill) : dispatch s (some .disclose) = .denied := by
  cases s with
  | none => rfl
  | some s => cases s <;> rfl

def skills : List (String × Option Skill) :=
  [("proofVerification",some .proofVerification),("sandboxCoding",some .sandboxCoding),
   ("paperTrading",some .paperTrading),("onchainAttestation",some .onchainAttestation),("unknown",none)]
def effects : List (String × Option Effect) :=
  [("inspect",some .inspect),("localProof",some .localProof),("sandboxEdit",some .sandboxEdit),
   ("simulate",some .simulate),("unsignedCommitment",some .unsignedCommitment),("sign",some .sign),
   ("submit",some .submit),("pay",some .pay),("deploy",some .deploy),("disclose",some .disclose),("unknown",none)]
def outcomeName : Outcome → String
  | .inspection => "inspection"
  | .paperSimulation => "paperSimulation"
  | .denied => "denied"

end GuardianV1

def main : IO Unit := do
  for (sn,s) in GuardianV1.skills do
    for (en,e) in GuardianV1.effects do
      IO.println (sn ++ "," ++ en ++ "," ++ GuardianV1.outcomeName (GuardianV1.dispatch s e))
