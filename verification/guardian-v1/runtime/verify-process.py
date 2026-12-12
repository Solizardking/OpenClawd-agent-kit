"""Compare actual compiled process stdout against the pinned Lean oracle."""
import csv
import hashlib
import subprocess
from pathlib import Path
binary = "/tmp/guardian"
def run(data):
    result = subprocess.run([binary], input=data, capture_output=True, timeout=2, check=True, env={})
    assert not result.stderr
    return result.stdout.decode("ascii")
with open("/tmp/oracle.csv") as f:
    rows = list(csv.reader(f))
assert len(rows) == 55 and len({(s,e) for s,e,_ in rows}) == 55
for skill, effect, expected in rows:
    assert run(f"{skill}\t{effect}\n".encode()) == expected+"\n", (skill,effect)
invalid = [b"",b"x"*129,b"paperTrading\tsimulate",b"paperTrading\tsimulate\nproofVerification\tinspect\n",b"paperTrading\tsimulate\textra\n",b"\xff\tinspect\n",b"\x00\tinspect\n"]
for case in invalid:
    assert run(case) == "denied\n"
print("GUARDIAN_PROCESS_PASS matrix=55 malformed=7 binary_sha256="+hashlib.sha256(Path(binary).read_bytes()).hexdigest(),flush=True)
