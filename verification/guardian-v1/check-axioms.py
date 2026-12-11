"""Independent pinned-kernel axiom audit of the eight named refinement theorems."""
import hashlib
import os
from pathlib import Path
import re
import subprocess
import tempfile

root = Path(__file__).resolve().parent
names = [
    "dispatch_refines_policy", "unknown_skill_denied", "unknown_effect_denied",
    "no_sign_dispatch", "no_submit_dispatch", "no_pay_dispatch",
    "no_deploy_dispatch", "no_disclose_dispatch"
]
expected = "75965e85c17cd14d00eced8521e78d9ca721b19bfdea23fcbda0a199eb39b35e"
assert hashlib.sha256((root / "SkillPolicy.lean").read_bytes()).hexdigest() == expected
with tempfile.TemporaryDirectory() as td:
    p = Path(td)
    for n in ("SkillPolicy.lean", "Guardian.lean"):
        (p / n).write_bytes((root / n).read_bytes())
    env = dict(os.environ, ELAN_TOOLCHAIN="leanprover/lean4:v4.34.0", LEAN_PATH=td)
    version = subprocess.check_output(["lean", "--version"], cwd=td, env=env, text=True)
    assert re.search(r"version 4\.34\.0(?:,|\b)", version), version
    for n in ("SkillPolicy", "Guardian"):
        subprocess.run(["lean", "-DwarningAsError=true", "-o", n+".olean", n+".lean"], cwd=td, env=env, check=True)
    (p/"Audit.lean").write_text("import Guardian\n" + "".join("#print axioms GuardianV1."+n+"\n" for n in names))
    result = subprocess.check_output(["lean", "-DwarningAsError=true", "Audit.lean"], cwd=td, env=env, text=True)
    print(result, flush=True)
    for n in names:
        match = re.search(r"'GuardianV1\."+n+r"' (?:depends on axioms: \[([^\]]*)\]|does not depend on any axioms)", result)
        assert match, "missing audit: "+n
        axioms = set(a.strip() for a in (match.group(1) or "").split(",") if a.strip())
        assert axioms <= {"propext", "Classical.choice", "Quot.sound"}, (n, axioms)
    print("GUARDIAN_AXIOM_AUDIT_PASS required=8", flush=True)
