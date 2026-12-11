//! Restricted Guardian v1 profile. No generic Tool, callbacks, credentials,
//! filesystem, network or signer enters this dispatcher.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Skill { ProofVerification, SandboxCoding, PaperTrading, OnchainAttestation }
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Effect { Inspect, LocalProof, SandboxEdit, Simulate, UnsignedCommitment, Sign, Submit, Pay, Deploy, Disclose }
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ResultKind { Inspection, PaperSimulation, Denied }

fn parse_skill(s: &str) -> Option<Skill> {
    Some(match s {
        "proofVerification" => Skill::ProofVerification,
        "sandboxCoding" => Skill::SandboxCoding,
        "paperTrading" => Skill::PaperTrading,
        "onchainAttestation" => Skill::OnchainAttestation,
        _ => return None,
    })
}
fn parse_effect(e: &str) -> Option<Effect> {
    Some(match e {
        "inspect" => Effect::Inspect,
        "localProof" => Effect::LocalProof,
        "sandboxEdit" => Effect::SandboxEdit,
        "simulate" => Effect::Simulate,
        "unsignedCommitment" => Effect::UnsignedCommitment,
        "sign" => Effect::Sign,
        "submit" => Effect::Submit,
        "pay" => Effect::Pay,
        "deploy" => Effect::Deploy,
        "disclose" => Effect::Disclose,
        _ => return None,
    })
}

/// Mandatory closed dispatch: only fixed in-memory responses, no arbitrary
/// data retrieval or executable tool implementations. Unknown strings deny.
/// This is narrower than SkillPolicy.permits; unimplemented effects deny.
pub fn dispatch(skill: &str, effect: &str) -> ResultKind {
    match (parse_skill(skill), parse_effect(effect)) {
        (Some(_), Some(Effect::Inspect)) => ResultKind::Inspection,
        (Some(Skill::PaperTrading), Some(Effect::Simulate)) => ResultKind::PaperSimulation,
        _ => ResultKind::Denied,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    const SKILLS: [&str;5] = ["proofVerification","sandboxCoding","paperTrading","onchainAttestation","unknown"];
    const EFFECTS: [&str;11] = ["inspect","localProof","sandboxEdit","simulate","unsignedCommitment","sign","submit","pay","deploy","disclose","unknown"];
    fn matrix() -> String {
        let mut rows=String::new();
        for skill in SKILLS {
            for effect in EFFECTS {
                let outcome=match dispatch(skill,effect) {
                    ResultKind::Inspection => "inspection",
                    ResultKind::PaperSimulation => "paperSimulation",
                    ResultKind::Denied => "denied",
                };
                rows.push_str(&format!("{skill},{effect},{outcome}\n"));
            }
        }
        rows
    }
    #[test]
    fn exhaustive_closed_profile() {
        let mut allowed=0;
        for skill in SKILLS {
            for effect in EFFECTS {
                let expected=if skill!="unknown" && effect=="inspect" {ResultKind::Inspection}
                else if skill=="paperTrading" && effect=="simulate" {ResultKind::PaperSimulation}
                else {ResultKind::Denied};
                assert_eq!(dispatch(skill,effect),expected);
                if expected!=ResultKind::Denied {allowed+=1;}
            }
        }
        assert_eq!(allowed,5);
        assert_eq!(dispatch("paperTrading","SIMULATE"),ResultKind::Denied);
        assert_eq!(dispatch("","inspect"),ResultKind::Denied);
    }
    #[test]
    fn guardian_lean_oracle_when_provided() {
        if let Some(path)=std::env::var_os("GUARDIAN_ORACLE_PATH") {
            assert_eq!(matrix(),std::fs::read_to_string(path).expect("Lean oracle must exist"));
        } else {
            assert!(std::env::var_os("GUARDIAN_REQUIRE_ORACLE").is_none(),"Lean oracle required");
        }
    }
}
