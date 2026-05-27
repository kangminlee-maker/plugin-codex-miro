#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
UPSTREAM_REPO="${UPSTREAM_REPO:-https://github.com/miroapp/miro-ai.git}"
UPSTREAM_REF="${UPSTREAM_REF:-main}"
LOCK_FILE="$ROOT/upstream/miro-ai.lock.json"
PLUGIN_DIR="$ROOT/plugins/miro"

FORCE=0
DRY_RUN=0

for arg in "$@"; do
  case "$arg" in
    --force)
      FORCE=1
      ;;
    --dry-run)
      DRY_RUN=1
      ;;
    -h|--help)
      cat <<'EOF'
Usage: scripts/update_from_miro_ai.sh [--force] [--dry-run]

Checks miroapp/miro-ai main commit hash. If the upstream commit changed,
updates the upstream-owned Codex Miro plugin files while preserving this repo's
marketplace wrapper and Codex-specific custom skills.

Environment overrides:
  UPSTREAM_REPO=https://github.com/miroapp/miro-ai.git
  UPSTREAM_REF=main
EOF
      exit 0
      ;;
    *)
      echo "Unknown argument: $arg" >&2
      exit 2
      ;;
  esac
done

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Missing required command: $1" >&2
    exit 2
  fi
}

require_cmd git
require_cmd python3
require_cmd rsync

latest_hash="$(
  git ls-remote "$UPSTREAM_REPO" "refs/heads/$UPSTREAM_REF" |
    awk 'NR == 1 {print $1}'
)"

if [[ -z "$latest_hash" ]]; then
  echo "Could not resolve upstream hash for $UPSTREAM_REPO $UPSTREAM_REF" >&2
  exit 1
fi

locked_hash="$(
  python3 - "$LOCK_FILE" <<'PY'
import json
import sys
from pathlib import Path

path = Path(sys.argv[1])
if not path.exists():
    print("")
else:
    print(json.loads(path.read_text()).get("commit", ""))
PY
)"

echo "Upstream: $UPSTREAM_REPO $UPSTREAM_REF"
echo "Latest:   $latest_hash"
echo "Locked:   ${locked_hash:-<none>}"

if [[ "$latest_hash" == "$locked_hash" && "$FORCE" != "1" ]]; then
  echo "Already up to date. Use --force to refresh from the same commit."
  exit 0
fi

if [[ "$DRY_RUN" == "1" ]]; then
  echo "Would update from ${locked_hash:-<none>} to $latest_hash"
  exit 0
fi

tmp_dir="$(mktemp -d)"
cleanup() {
  rm -rf "$tmp_dir"
}
trap cleanup EXIT

git clone --depth 1 --branch "$UPSTREAM_REF" "$UPSTREAM_REPO" "$tmp_dir/miro-ai" >/dev/null
UPSTREAM_PLUGIN="$tmp_dir/miro-ai/codex-plugins/miro"

if [[ ! -d "$UPSTREAM_PLUGIN" ]]; then
  echo "Upstream plugin path not found: codex-plugins/miro" >&2
  exit 1
fi

mkdir -p "$PLUGIN_DIR/.codex-plugin" "$PLUGIN_DIR/skills" "$ROOT/upstream"

rsync -a "$UPSTREAM_PLUGIN/.codex-plugin/" "$PLUGIN_DIR/.codex-plugin/"
rsync -a "$UPSTREAM_PLUGIN/.mcp.json" "$PLUGIN_DIR/.mcp.json"

base_skills=(
  "miro-browse"
  "miro-code-review"
  "miro-code-spec"
  "miro-diagram"
  "miro-doc"
  "miro-table"
)

for skill in "${base_skills[@]}"; do
  rm -rf "$PLUGIN_DIR/skills/$skill"
  mkdir -p "$PLUGIN_DIR/skills/$skill"
  rsync -a "$UPSTREAM_PLUGIN/skills/$skill/" "$PLUGIN_DIR/skills/$skill/"
done

python3 - "$ROOT" "$PLUGIN_DIR" "$LOCK_FILE" "$UPSTREAM_REPO" "$UPSTREAM_REF" "$latest_hash" <<'PY'
import json
import re
import sys
from datetime import datetime, timezone
from pathlib import Path

root = Path(sys.argv[1])
plugin_dir = Path(sys.argv[2])
lock_file = Path(sys.argv[3])
upstream_repo = sys.argv[4]
upstream_ref = sys.argv[5]
latest_hash = sys.argv[6]
short_hash = latest_hash[:7]

manifest_path = plugin_dir / ".codex-plugin" / "plugin.json"
manifest = json.loads(manifest_path.read_text())

keywords = list(manifest.get("keywords", []))
for keyword in [
    "layout",
    "architecture-board",
    "workflow-visualization",
    "verification",
]:
    if keyword not in keywords:
        keywords.append(keyword)
manifest["keywords"] = keywords

base_version = manifest.get("version", "0.0.0").split("+", 1)[0]
manifest["version"] = f"{base_version}+codex.{short_hash}"
manifest["repository"] = "https://github.com/kangminlee-maker/plugin-codex-miro"
manifest.setdefault("interface", {})["defaultPrompt"] = [
    "Explore a Miro board and summarize it",
    "Create a readable architecture board",
    "Verify a Miro board update",
]

manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n")

code_spec = plugin_dir / "skills" / "miro-code-spec" / "SKILL.md"
if code_spec.exists():
    text = code_spec.read_text()
    replacements = {
        "### 5. Create Tasks for Extraction (MANDATORY)": "### 5. Create a Work Plan for Extraction (MANDATORY)",
        "Create an internal checklist item for EVERY item discovered so nothing is missed.": (
            "Create a work-plan item for EVERY item discovered so nothing is missed. "
            "In Codex, use the available planning/progress mechanism when present; "
            "otherwise keep a concise internal checklist and report progress in chat."
        ),
        "Task Count by Type": "Work Item Count by Type",
        "Create tasks according to this exact breakdown:": "Create work items according to this exact breakdown:",
        "Prototype screens are NOT 1 task": "Prototype screens are NOT 1 work item",
        "subagent_type": "worker_type",
        "subagent workflow": "isolated extraction workflow",
        "SUBAGENT": "ISOLATED WORKER",
        "subagent": "isolated worker",
        "Subagent": "Worker",
        "Launch a isolated worker": "Use an isolated worker",
        "launch a isolated worker": "use an isolated worker",
        "A isolated worker": "An isolated worker",
        "a isolated worker": "an isolated worker",
        "EACH PROTOTYPE SCREEN REQUIRES A ISOLATED WORKER WITH 3 SEPARATE TASKS": "EACH PROTOTYPE SCREEN REQUIRES 3 SEPARATE WORK ITEMS",
        "ALWAYS use an isolated worker for each prototype screen": "Prefer an isolated worker if multi-agent tools are available",
    }
    for old, new in replacements.items():
        text = text.replace(old, new)
    text = text.replace(
        "DO NOT call the Miro MCP context tool for screens from the main agent",
        "DO NOT paste raw screen HTML into the chat response",
    )
    code_spec.write_text(text)

for md in plugin_dir.rglob("*.md"):
    text = md.read_text()
    if "markdownlint-disable" in text:
        continue
    if text.startswith("---\n"):
        match = re.match(r"\A---\n.*?\n---\n", text, flags=re.S)
        if match:
            text = text[: match.end()] + "\n<!-- markdownlint-disable -->\n" + text[match.end():]
        else:
            text = "<!-- markdownlint-disable -->\n\n" + text
    else:
        text = "<!-- markdownlint-disable -->\n\n" + text
    md.write_text(text)

lock = {
    "repo": upstream_repo,
    "ref": upstream_ref,
    "commit": latest_hash,
    "source_path": "codex-plugins/miro",
    "updated_at": datetime.now(timezone.utc).replace(microsecond=0).isoformat().replace("+00:00", "Z"),
}
lock_file.write_text(json.dumps(lock, ensure_ascii=False, indent=2) + "\n")
PY

echo "Updated plugin from upstream commit $latest_hash"

if command -v jq >/dev/null 2>&1; then
  jq empty "$ROOT/.agents/plugins/marketplace.json" \
    "$PLUGIN_DIR/.codex-plugin/plugin.json" \
    "$PLUGIN_DIR/.mcp.json"
fi

if command -v npx >/dev/null 2>&1; then
  npx --yes markdownlint-cli2 "$ROOT/README.md" "$PLUGIN_DIR/**/*.md"
fi

validator="$HOME/.codex/skills/.system/plugin-creator/scripts/validate_plugin.py"
if [[ -f "$validator" ]]; then
  python3 "$validator" "$PLUGIN_DIR"
fi

echo "Done. Review git diff before committing."
