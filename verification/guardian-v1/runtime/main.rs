//! Dedicated restricted profile process; deliberately does not link the generic agent kit.
#![forbid(unsafe_code)]
#[path = "../../../crates/kit-core/src/guardian_v1.rs"]
mod guardian_v1;
use std::io::{self, Read, Write};
const LIMIT: u64 = 128;
fn decision(input: &[u8]) -> &'static str {
    let Ok(s) = std::str::from_utf8(input) else { return "denied"; };
    let Some(line) = s.strip_suffix('\n') else { return "denied"; };
    let Some((skill,effect)) = line.split_once('\t') else { return "denied"; };
    match guardian_v1::dispatch(skill,effect) {
        guardian_v1::ResultKind::Inspection => "inspection",
        guardian_v1::ResultKind::PaperSimulation => "paperSimulation",
        guardian_v1::ResultKind::Denied => "denied",
    }
}
fn main() -> io::Result<()> {
    let mut input=Vec::new();
    let result=match io::stdin().lock().take(LIMIT+1).read_to_end(&mut input) {
        Ok(_) if input.len()<=LIMIT as usize => decision(&input),
        _ => "denied",
    };
    writeln!(io::stdout().lock(),"{result}")
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn fixed_protocol() {
        assert_eq!(decision(b"paperTrading\tsimulate\n"),"paperSimulation");
        assert_eq!(decision(b"proofVerification\tinspect\n"),"inspection");
        for request in [b"paperTrading\tsign\n".as_slice(),b"unknown\tinspect\n",b"paperTrading\tsimulate",b"paperTrading\tsimulate\nproofVerification\tinspect\n",b"paperTrading\tsimulate\textra\n",b"\xff\tinspect\n"] {
            assert_eq!(decision(request),"denied");
        }
    }
}
