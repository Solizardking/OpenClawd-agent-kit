//! LEAN Guardian stage 0: mandatory quarantine of consequential effects.
//! No trusted proof verifier is wired yet. A judgment, human approval or
//! proof-shaped input is never sufficient to release a consequential tool.
//! This is a lockdown, not a formal verification or attestation service.

use crate::tool::ToolError;

pub const PROOF_REQUIRED: &str =
    "LEAN Guardian: independently verified action proof unavailable; live consequential execution disabled";

/// Called at the registry dispatch boundary, including direct registry calls.
pub(crate) fn require_read_only(consequential: bool) -> Result<(), ToolError> {
    if consequential {
        Err(ToolError::Denied(PROOF_REQUIRED.into()))
    } else {
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn no_consequential_dispatch_without_checker() {
        assert!(require_read_only(true).is_err());
        assert!(require_read_only(false).is_ok());
    }
}
