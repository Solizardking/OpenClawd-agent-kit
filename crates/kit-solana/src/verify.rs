//! The state-proof seam: where a Solana **Lean client** plugs in.
//!
//! An agent that reads chain state through a plain RPC endpoint is
//! trusting that endpoint. A light / Lean client instead *verifies* state
//! against validator-voted roots — and the Solana Foundation's solanalib
//! now models the runtime those proofs are about, in Lean.
//!
//! This module defines the seam as traits, with an honest RPC-backed
//! implementation:
//!
//! - [`StateProof`] produces and checks an [`AccountProof`] — a digest of
//!   an account's state at a slot.
//! - [`LightVerify`] is the verification interface a Lean-client backend
//!   implements. [`RpcStateProof`]'s implementation re-reads the account
//!   through RPC and compares digests: that detects drift, but it is
//!   **not** cryptographic inclusion verification and must not be
//!   described as such. A real backend (see `docs/ohr.md`) replaces the
//!   internals without changing call sites.
//!
//! Keeping the trait surface stable is the point: when the dev supplies
//! the Lean client, it lands behind [`LightVerify`] and every consumer of
//! verified state in the kit upgrades at once.

use async_trait::async_trait;
use serde::{Deserialize, Serialize};
use solana_sdk::pubkey::Pubkey;

use crate::client::SolanaClient;
use crate::SolanaError;

/// A digest of one account's state at one slot.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct AccountProof {
    pub pubkey: String,
    pub slot: u64,
    pub lamports: u64,
    pub owner: String,
    pub executable: bool,
    /// Hash of the account's data bytes (SHA-256 via the SDK's `Hash`).
    pub data_hash: String,
}

#[async_trait]
pub trait StateProof: Send + Sync {
    async fn prove_account(&self, pubkey: &Pubkey) -> Result<AccountProof, SolanaError>;
    async fn verify(&self, proof: &AccountProof) -> Result<bool, SolanaError>;
}

/// The Lean-client seam. See the module docs.
#[async_trait]
pub trait LightVerify: Send + Sync {
    /// Verify that `expected` describes the account's actual state.
    /// A Lean-client backend checks this against a verified state root;
    /// the RPC stub re-reads and compares.
    async fn verify_account_state(
        &self,
        pubkey: &Pubkey,
        expected: &AccountProof,
    ) -> Result<bool, SolanaError>;
}

/// RPC-backed [`StateProof`]: reads through a normal RPC endpoint.
/// Honest label: this is an *attestation digest*, not a light-client proof.
pub struct RpcStateProof {
    client: SolanaClient,
}

impl RpcStateProof {
    pub fn new(client: SolanaClient) -> Self {
        Self { client }
    }
}

#[async_trait]
impl StateProof for RpcStateProof {
    async fn prove_account(&self, pubkey: &Pubkey) -> Result<AccountProof, SolanaError> {
        let account = self
            .client
            .get_account(pubkey)
            .await?;
        let slot = self.client.slot().await?;
        Ok(AccountProof {
            pubkey: pubkey.to_string(),
            slot,
            lamports: account.lamports,
            owner: account.owner.to_string(),
            executable: account.executable,
            data_hash: solana_sdk::hash::hash(&account.data).to_string(),
        })
    }

    async fn verify(&self, proof: &AccountProof) -> Result<bool, SolanaError> {
        let pubkey: Pubkey = proof
            .pubkey
            .parse()
            .map_err(|e| SolanaError::Rpc(format!("bad pubkey in proof: {e}")))?;
        let current = self.prove_account(&pubkey).await?;
        // Slot is excluded: state may legitimately be re-read at a later
        // slot. Everything that *is* the state must match.
        Ok(current.lamports == proof.lamports
            && current.owner == proof.owner
            && current.executable == proof.executable
            && current.data_hash == proof.data_hash)
    }
}

#[async_trait]
impl LightVerify for RpcStateProof {
    async fn verify_account_state(
        &self,
        pubkey: &Pubkey,
        expected: &AccountProof,
    ) -> Result<bool, SolanaError> {
        if !matches_requested_account(pubkey, expected) {
            return Ok(false);
        }
        self.verify(expected).await
    }
}


/// Pinned research source for the Lean client integration. This revision
/// does not implement authenticated account inclusion or finalized roots.
pub const LEAN_CLIENT_REVISION: &str = "dc82b60a710b526149e30c15700395b691126ae9";

/// Evidence categories are intentionally distinct. None of the currently
/// supported research receipts authorizes a consequential account-state action.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum ResearchEvidenceKind {
    RpcAccountDigest,
    RpcProgramAttestation,
    ShredLeaderSignature,
    ReplayTranscriptComparison,
}

/// Selectable, fail-closed seam for the experimental client. Do not fall
/// back to RPC when authenticated state verification was requested.
#[derive(Debug, Default)]
pub struct LeanClientResearchBackend;

#[async_trait]
impl LightVerify for LeanClientResearchBackend {
    async fn verify_account_state(
        &self,
        pubkey: &Pubkey,
        expected: &AccountProof,
    ) -> Result<bool, SolanaError> {
        if !matches_requested_account(pubkey, expected) {
            return Ok(false);
        }
        Err(SolanaError::Rpc(
            "Lean client authenticated account inclusion and finality are not implemented".into(),
        ))
    }
}

fn matches_requested_account(pubkey: &Pubkey, expected: &AccountProof) -> bool {
    expected.pubkey == pubkey.to_string()
}

#[cfg(test)]
mod evidence_tests {
    use super::*;

    fn fixture(key: &Pubkey) -> AccountProof {
        AccountProof {
            pubkey: key.to_string(),
            slot: 1,
            lamports: 0,
            owner: Pubkey::default().to_string(),
            executable: false,
            data_hash: String::new(),
        }
    }

    #[tokio::test]
    async fn research_backend_never_accepts_account_state() {
        let key = Pubkey::new_from_array([1; 32]);
        let proof = fixture(&key);
        let backend = LeanClientResearchBackend;
        assert!(backend.verify_account_state(&key, &proof).await.is_err());
    }

    #[tokio::test]
    async fn requested_account_must_match_evidence() {
        let key = Pubkey::new_from_array([1; 32]);
        let other = Pubkey::new_from_array([2; 32]);
        let proof = fixture(&other);
        assert!(!matches_requested_account(&key, &proof));
        assert!(matches_requested_account(&other, &proof));
        assert!(!LeanClientResearchBackend
            .verify_account_state(&key, &proof).await.unwrap());
    }
}
