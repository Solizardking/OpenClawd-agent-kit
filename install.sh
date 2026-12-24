#!/bin/sh
# OpenClawd Agent Kit — installer
#
#   curl -fsSL https://clawdcompute.us/install.sh | sh
#
# The kit is a Crust agent kit: its safety core is four proved Crust
# programs, and its runtime surface is skills + MCP wiring. This
# installer therefore installs no compiled kit binary — there isn't
# one. It:
#
#   1. Installs the bundled skills (solana-dev, certora-solana-fv,
#      harmonic-aristotle) into ~/.agents/skills and ~/.claude/skills.
#   2. Lays the kit itself (programs/, docs/, the constitution) down
#      under ~/.openclawd/agent-kit when run from a checkout.
#   3. Clones and builds the Clawd Connectors MCP server under
#      ~/.openclawd (the only build step; it is an npm package).
#   4. Merges the MCP fleet into ~/.claude.json (Claude Code config):
#      Clawd Compute gateway + PumpAI + Solana Developer MCP over
#      HTTP, plus the local Clawd Connectors server over stdio.
#      Existing entries are preserved; rerunning changes nothing.
#   5. Verifies the live gateway handshake and lists its tools.
#
# Everything is written inside your HOME. No sudo, no root, and no
# secret is ever prompted for or stored: the hosted MCP servers need
# no key, and the gateway's paid (x402) tools stay unpaid — the kit's
# spend policy never pays implicitly. Re-running the installer is
# safe and idempotent.
#
# Env knobs:
#   KIT_SKIP_CONNECTORS=1   skip the Clawd Connectors clone/build
#   KIT_SKIP_VERIFY=1       skip the live gateway verification step

set -eu

KIT_REPO_URL="${KIT_REPO_URL:-https://github.com/Solizardking/OpenClawd-agent-kit}"
CONNECTORS_REPO_URL="${CONNECTORS_REPO_URL:-https://github.com/Solizardking/clawd-connectors-2.git}"
CONNECTORS_DIR="$HOME/.openclawd/clawd-connectors-2"
KIT_DIR="$HOME/.openclawd/agent-kit"
GATEWAY_MCP_URL="https://mcp.clawdcompute.us/mcp"
PUMPAI_MCP_URL="https://mcp.pumpai.ai/mcp"
SOLANA_MCP_URL="https://mcp.solana.com/mcp"
CLAUDE_JSON="$HOME/.claude.json"
SKILL_NAMES="solana-dev certora-solana-fv harmonic-aristotle"

log() { printf '%s\n' "==> $*"; }
warn() { printf '%s\n' "warning: $*" >&2; }

# ---------------------------------------------------------------- skills

# The skills ship in this repo under skills/. When piped through curl
# there is no checkout, so clone the kit shallowly to a temp dir to
# get at them. Either way, a skill is only copied when its SKILL.md
# exists, and the copy is a full directory replace (skills are
# versioned with the kit).
install_skills() {
    src_root=""
    cleanup=""
    if [ -n "${KIT_SRC:-}" ] && [ -d "$KIT_SRC/skills" ]; then
        src_root="$KIT_SRC"
    elif [ -f "skills/solana-dev/SKILL.md" ]; then
        src_root="."
    else
        tmp="$(mktemp -d)"
        cleanup="$tmp"
        log "Fetching the kit for its skills"
        git clone --depth 1 "$KIT_REPO_URL" "$tmp/kit" >/dev/null 2>&1 \
            || { warn "could not clone $KIT_REPO_URL — skipping skills"; return 0; }
        src_root="$tmp/kit"
    fi

    for dest in "$HOME/.agents/skills" "$HOME/.claude/skills"; do
        mkdir -p "$dest"
        for name in $SKILL_NAMES; do
            if [ -f "$src_root/skills/$name/SKILL.md" ]; then
                rm -rf "${dest:?}/$name"
                cp -R "$src_root/skills/$name" "$dest/$name"
                log "Skill installed: $name -> $dest/$name"
            else
                warn "skill $name not found in $src_root/skills — skipped"
            fi
        done
    done
    [ -n "$cleanup" ] && rm -rf "$cleanup"
    return 0
}

# ---------------------------------------------------------------- the kit

# When run from a checkout, lay the kit's content (the proved Crust
# programs, the book, the constitution) down under ~/.openclawd so
# hosts have a stable path to it. The proof receipts travel with the
# programs.
install_kit() {
    if [ -n "${KIT_SRC:-}" ] && [ -d "$KIT_SRC/programs" ]; then
        src_root="$KIT_SRC"
    elif [ -d "programs" ] && [ -f "programs/jev_gate.crust" ]; then
        src_root="."
    else
        log "Not run from a kit checkout — skipping the local kit copy (the skills and MCP wiring are the runtime surface; clone $KIT_REPO_URL for the programs)"
        return 0
    fi
    mkdir -p "$KIT_DIR"
    rm -rf "$KIT_DIR/programs" "$KIT_DIR/docs"
    cp -R "$src_root/programs" "$KIT_DIR/programs"
    cp -R "$src_root/docs" "$KIT_DIR/docs"
    cp "$src_root/README.md" "$KIT_DIR/README.md"
    log "Kit installed: $KIT_DIR (programs: jev_gate, spend_policy, signer_policy, guardian — receipts in programs/receipts/)"
}

# ---------------------------------------------------------------- connectors

install_connectors() {
    if [ "${KIT_SKIP_CONNECTORS:-}" = "1" ]; then
        log "Skipping Clawd Connectors (KIT_SKIP_CONNECTORS=1)"
        return 0
    fi
    if ! command -v git >/dev/null 2>&1; then
        warn "git not found — cannot install Clawd Connectors"
        return 0
    fi
    if ! command -v npm >/dev/null 2>&1; then
        warn "npm not found — Clawd Connectors needs Node.js; skipping (hosted MCP servers are unaffected)"
        return 0
    fi
    if [ -d "$CONNECTORS_DIR/.git" ]; then
        log "Updating Clawd Connectors in $CONNECTORS_DIR"
        git -C "$CONNECTORS_DIR" pull --ff-only >/dev/null 2>&1 \
            || warn "connectors pull failed — keeping the existing checkout"
    elif [ -e "$CONNECTORS_DIR" ]; then
        warn "$CONNECTORS_DIR exists but is not a git checkout — leaving it alone"
    else
        log "Cloning Clawd Connectors into $CONNECTORS_DIR"
        mkdir -p "$HOME/.openclawd"
        git clone "$CONNECTORS_REPO_URL" "$CONNECTORS_DIR" >/dev/null 2>&1 \
            || { warn "connectors clone failed — continuing without it"; return 0; }
    fi
    if [ -f "$CONNECTORS_DIR/package.json" ]; then
        log "Building Clawd Connectors (npm install && npm run build)"
        (cd "$CONNECTORS_DIR" && npm install --no-fund --no-audit >/dev/null 2>&1 && npm run build >/dev/null 2>&1) \
            || warn "connectors build failed — the MCP entry is still merged; rebuild later with: cd $CONNECTORS_DIR && npm install && npm run build"
    fi
    return 0
}

# ---------------------------------------------------------------- MCP merge

# Merge the four servers into ~/.claude.json -> mcpServers with a
# small node script (node is already required for the connectors
# build; python3 is the fallback). Pure merge: create what's missing,
# replace our four keys, keep everything else byte-identical in
# meaning. No-op when the entries already match.
merge_mcp_config() {
    if command -v node >/dev/null 2>&1; then
        CONNECTORS_DIR="$CONNECTORS_DIR" GATEWAY_MCP_URL="$GATEWAY_MCP_URL" \
        PUMPAI_MCP_URL="$PUMPAI_MCP_URL" SOLANA_MCP_URL="$SOLANA_MCP_URL" \
        CLAUDE_JSON="$CLAUDE_JSON" node - <<'EOF'
const fs = require("fs");
const file = process.env.CLAUDE_JSON;
let cfg = {};
try { cfg = JSON.parse(fs.readFileSync(file, "utf8")); } catch (e) { cfg = {}; }
if (typeof cfg !== "object" || cfg === null || Array.isArray(cfg)) cfg = {};
if (typeof cfg.mcpServers !== "object" || cfg.mcpServers === null) cfg.mcpServers = {};
const want = {
  clawdcompute: { type: "http", url: process.env.GATEWAY_MCP_URL },
  pumpai: { type: "http", url: process.env.PUMPAI_MCP_URL },
  solana: { type: "http", url: process.env.SOLANA_MCP_URL },
  "clawd-connectors": {
    type: "stdio",
    command: "node",
    args: [process.env.CONNECTORS_DIR + "/packages/mcp/dist/index.js"],
  },
};
let changed = false;
for (const [k, v] of Object.entries(want)) {
  if (JSON.stringify(cfg.mcpServers[k]) !== JSON.stringify(v)) { cfg.mcpServers[k] = v; changed = true; }
}
if (changed) {
  fs.writeFileSync(file, JSON.stringify(cfg, null, 2) + "\n");
  console.log("==> MCP servers merged into " + file + ": clawdcompute, pumpai, solana, clawd-connectors");
} else {
  console.log("==> MCP config already up to date in " + file);
}
EOF
    elif command -v python3 >/dev/null 2>&1; then
        CONNECTORS_DIR="$CONNECTORS_DIR" GATEWAY_MCP_URL="$GATEWAY_MCP_URL" \
        PUMPAI_MCP_URL="$PUMPAI_MCP_URL" SOLANA_MCP_URL="$SOLANA_MCP_URL" \
        CLAUDE_JSON="$CLAUDE_JSON" python3 - <<'EOF'
import json, os
file = os.environ["CLAUDE_JSON"]
try:
    with open(file) as f: cfg = json.load(f)
    if not isinstance(cfg, dict): cfg = {}
except Exception:
    cfg = {}
servers = cfg.get("mcpServers")
if not isinstance(servers, dict): servers = cfg["mcpServers"] = {}
want = {
  "clawdcompute": {"type": "http", "url": os.environ["GATEWAY_MCP_URL"]},
  "pumpai": {"type": "http", "url": os.environ["PUMPAI_MCP_URL"]},
  "solana": {"type": "http", "url": os.environ["SOLANA_MCP_URL"]},
  "clawd-connectors": {"type": "stdio", "command": "node",
    "args": [os.environ["CONNECTORS_DIR"] + "/packages/mcp/dist/index.js"]},
}
changed = False
for k, v in want.items():
    if servers.get(k) != v: servers[k] = v; changed = True
if changed:
    with open(file, "w") as f: json.dump(cfg, f, indent=2); f.write("\n")
    print("==> MCP servers merged into " + file + ": clawdcompute, pumpai, solana, clawd-connectors")
else:
    print("==> MCP config already up to date in " + file)
EOF
    else
        warn "neither node nor python3 found — add these MCP servers to your client config manually:"
        warn "  clawdcompute (http): $GATEWAY_MCP_URL"
        warn "  pumpai (http): $PUMPAI_MCP_URL"
        warn "  solana (http): $SOLANA_MCP_URL"
        warn "  clawd-connectors (stdio): node $CONNECTORS_DIR/packages/mcp/dist/index.js"
    fi
}

# ---------------------------------------------------------------- verify

# Live handshake against the gateway: initialize + tools/list, the
# same check docs/install.md documents. Fails the install loudly if
# the gateway does not answer — an installed-but-unverified kit is a
# false claim.
verify_gateway() {
    if [ "${KIT_SKIP_VERIFY:-}" = "1" ]; then
        log "Skipping gateway verification (KIT_SKIP_VERIFY=1)"
        return 0
    fi
    if ! command -v curl >/dev/null 2>&1; then
        warn "curl not found — cannot verify the gateway handshake; check $GATEWAY_MCP_URL manually"
        return 0
    fi
    log "Verifying the Clawd Compute gateway handshake"
    init_resp="$(curl -fsS -X POST "$GATEWAY_MCP_URL" \
        -H 'Content-Type: application/json' \
        -H 'Accept: application/json, text/event-stream' \
        -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"openclawd-installer","version":"1.0.0"}}}' 2>/dev/null)" \
        || { warn "gateway initialize failed — the kit is installed but the gateway did not answer; retry later"; return 1; }
    case "$init_resp" in
        *'"protocolVersion"'*) : ;;
        *) warn "gateway initialize returned an unexpected response — the kit is installed but unverified"; return 1 ;;
    esac
    tools_resp="$(curl -fsS -X POST "$GATEWAY_MCP_URL" \
        -H 'Content-Type: application/json' \
        -H 'Accept: application/json, text/event-stream' \
        -d '{"jsonrpc":"2.0","id":2,"method":"tools/list"}' 2>/dev/null)" || tools_resp=""
    tool_count="$(printf '%s' "$tools_resp" | grep -o '"name"' | wc -l | tr -d ' ')"
    if [ -n "$tool_count" ] && [ "$tool_count" -gt 0 ] 2>/dev/null; then
        log "Gateway verified: initialize OK, tools/list answered ($tool_count tool entries in the raw response)"
    else
        log "Gateway verified: initialize OK (tools/list count unavailable from the raw response)"
    fi
}

# ---------------------------------------------------------------- main

log "OpenClawd Agent Kit — installer"
install_skills
install_kit
install_connectors
merge_mcp_config
verify_gateway

cat <<EOF

Done. What you have now:

  Skills      solana-dev, certora-solana-fv, harmonic-aristotle
              in ~/.agents/skills and ~/.claude/skills
  Kit         $KIT_DIR — the proved Crust programs (programs/),
              the book (docs/), the constitution
  MCP         clawdcompute (gateway) + pumpai + solana (hosted HTTP)
              and clawd-connectors (local stdio), merged into
              $CLAUDE_JSON

Next steps:

  1. Restart your MCP client (e.g. Claude Code) to pick up the
     merged servers, then list tools: 485 hosted + 76 local
     read tools, namespaced clawdcompute__*, pumpai__*, solana__*.
  2. Read the book: $KIT_DIR/docs/ — start with programs.md (the
     proved safety core) and mcp.md (classification + x402 policy).
  3. Re-prove the safety core any time: clone
     https://github.com/Solizardking/Crust and run
     'make prove && make controls' in a kit checkout.

The shell molts. The laws do not.
EOF
