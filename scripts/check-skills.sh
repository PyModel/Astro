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

# 1. Single-file line cap (<=1000 lines) across skills/ and scripts/
while IFS= read -r -d '' file; do
  lines=$(wc -l < "$file" | tr -d ' ')
  if (( lines > MAX_FILE_LINES )); then
    fail "${file#"$ROOT_DIR"/} has ${lines} lines (max ${MAX_FILE_LINES})"
  fi
done < <(find "$ROOT_DIR/skills" "$ROOT_DIR/scripts" -type f -print0)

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

if (( errors > 0 )); then
  printf 'Skill checks failed with %d error(s).\n' "$errors" >&2
  exit 1
fi

printf 'OK: all skill checks passed (file <=%d lines, SKILL.md <=%d lines, frontmatter, links, shell scripts).\n' \
  "$MAX_FILE_LINES" "$MAX_SKILL_LINES"
