#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
cp verification/guardian-v1/{SkillPolicy,Guardian}.lean "$scratch/"
cd "$scratch"
export ELAN_TOOLCHAIN=leanprover/lean4:v4.34.0
lean --version
lean -DwarningAsError=true -o SkillPolicy.olean SkillPolicy.lean
LEAN_PATH="$scratch" lean -DwarningAsError=true -o Guardian.olean Guardian.lean
LEAN_PATH="$scratch" lean --run Guardian.lean > oracle.csv
test "$(wc -l < oracle.csv)" -eq 55
cd "$root"
GUARDIAN_ORACLE_PATH="$scratch/oracle.csv" GUARDIAN_REQUIRE_ORACLE=1 cargo test --locked -p kit-core guardian_v1
