#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MAX_FILE_LINES=1000
MAX_SKILL_LINES=500

errors=0

fail() {
  printf 'ERROR: %s\n' "$1" >&2
  errors=$((errors + 1))
}

# 1. Single-file line cap (<=1000 lines) across skills/, scripts/, bin/, and test/
for scan_dir in "$ROOT_DIR/skills" "$ROOT_DIR/scripts" "$ROOT_DIR/bin" "$ROOT_DIR/test"; do
  [[ -d "$scan_dir" ]] || continue
  while IFS= read -r -d '' file; do
    lines=$(wc -l < "$file" | tr -d ' ')
    if (( lines > MAX_FILE_LINES )); then
      fail "${file#"$ROOT_DIR"/} has ${lines} lines (max ${MAX_FILE_LINES})"
    fi
  done < <(find "$scan_dir" -type f -print0)
done

# 2. SKILL.md cap (<=500 lines) and required YAML frontmatter (name + description)
while IFS= read -r -d '' skill_file; do
  rel="${skill_file#"$ROOT_DIR"/}"
  lines=$(wc -l < "$skill_file" | tr -d ' ')
  if (( lines > MAX_SKILL_LINES )); then
    fail "${rel} has ${lines} lines (max ${MAX_SKILL_LINES})"
  fi

  first_line=$(head -n 1 "$skill_file")
  if [[ "$first_line" != "---" ]]; then
    fail "${rel} missing opening YAML frontmatter delimiter"
    continue
  fi

  frontmatter=$(awk 'NR==1{next} /^---$/{exit} {print}' "$skill_file")
  if ! printf '%s\n' "$frontmatter" | grep -qE '^name:[[:space:]]+.+'; then
    fail "${rel} missing required frontmatter key: name"
  fi
  if ! printf '%s\n' "$frontmatter" | grep -qE '^description:[[:space:]]+.+'; then
    fail "${rel} missing required frontmatter key: description"
  fi
done < <(find "$ROOT_DIR/skills" -name 'SKILL.md' -type f -print0)

# 3. Relative markdown link resolution inside skills/astro-framework/SKILL.md
ASTRO_SKILL_DIR="$ROOT_DIR/skills/astro-framework"
ASTRO_SKILL_FILE="$ASTRO_SKILL_DIR/SKILL.md"
if [[ -f "$ASTRO_SKILL_FILE" ]]; then
  while IFS= read -r target; do
    [[ -z "$target" ]] && continue
    # Strip any anchor fragment (#...)
    path_only="${target%%#*}"
    if [[ ! -e "$ASTRO_SKILL_DIR/$path_only" ]]; then
      fail "skills/astro-framework/SKILL.md broken relative link: ${target}"
    fi
  done < <(
    grep -oE '\]\(((references|rules|scripts)/[^)]+)\)' "$ASTRO_SKILL_FILE" \
      | sed -E 's/^\]\(([^)]+)\)$/\1/' \
      | sort -u
  )
fi

# 4. Shell script syntax and executable bit checks
for sh_file in \
  "$ROOT_DIR/scripts/check-skills.sh" \
  "$ROOT_DIR/skills/astro-framework/scripts/setup-astro-docs.sh"; do
  rel="${sh_file#"$ROOT_DIR"/}"
  if [[ ! -f "$sh_file" ]]; then
    fail "Missing required script: ${rel}"
    continue
  fi
  if [[ ! -x "$sh_file" ]]; then
    fail "Script is not executable (chmod +x): ${rel}"
  fi
  if ! bash -n "$sh_file"; then
    fail "Shell syntax check failed: ${rel}"
  fi
done

# 5. CLI script executable bit & Node syntax check
CLI_FILE="$ROOT_DIR/bin/astro-agent-skills.mjs"
if [[ ! -f "$CLI_FILE" ]]; then
  fail "Missing required CLI: bin/astro-agent-skills.mjs"
else
  if [[ ! -x "$CLI_FILE" ]]; then
    fail "CLI is not executable (chmod +x): bin/astro-agent-skills.mjs"
  fi
  if ! node --check "$CLI_FILE"; then
    fail "Node syntax check failed: bin/astro-agent-skills.mjs"
  fi
fi

# 6. skills.sh.json validation
SKILLS_SH_JSON="$ROOT_DIR/skills.sh.json"
if [[ ! -f "$SKILLS_SH_JSON" ]]; then
  fail "Missing skills.sh.json at repo root"
else
  if ! node -e '
    const fs = require("node:fs");
    const path = require("node:path");
    const root = process.argv[1];
    const cfg = JSON.parse(fs.readFileSync(path.join(root, "skills.sh.json"), "utf8"));
    if (!Array.isArray(cfg.groupings) || cfg.groupings.length === 0) process.exit(1);
    for (const g of cfg.groupings) {
      for (const s of g.skills || []) {
        if (!fs.existsSync(path.join(root, "skills", s, "SKILL.md"))) {
          console.error("Missing skill referenced in skills.sh.json:", s);
          process.exit(1);
        }
      }
    }
  ' "$ROOT_DIR"; then
    fail "skills.sh.json validation failed"
  fi
fi

if (( errors > 0 )); then
  printf 'Skill checks failed with %d error(s).\n' "$errors" >&2
  exit 1
fi

printf 'OK: all skill checks passed (file <=%d lines, SKILL.md <=%d lines, frontmatter, links, shell scripts).\n' \
  "$MAX_FILE_LINES" "$MAX_SKILL_LINES"
