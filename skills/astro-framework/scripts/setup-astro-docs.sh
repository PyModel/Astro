#!/usr/bin/env bash
set -euo pipefail

# Bootstrap local Astro 7+ docs cache and agent skill/type symlinks.
# Portable across macOS and Linux (no GNU-only flags).

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_SKILL_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

PROJECT_ROOT="."
SKILL_DIR="$DEFAULT_SKILL_DIR"
TARGET="all"
REFRESH=0
SKIP_FETCH=0

DOCS_BASE_RAW="https://raw.githubusercontent.com/withastro/docs/main/src/content/docs/en"
DOCS_BASE_WEB="https://docs.astro.build/en"
MCP_URL="https://mcp.docs.astro.build/mcp"

CANONICAL_PAGES=(
  "concepts/islands.mdx"
  "guides/server-islands.mdx"
  "guides/integrations-guide/react.mdx"
  "guides/framework-components.mdx"
  "guides/actions.mdx"
  "recipes/sharing-state-islands.mdx"
  "guides/on-demand-rendering.mdx"
  "guides/upgrade-to/v7.mdx"
  "guides/build-with-ai.mdx"
  "guides/prefetch.mdx"
  "guides/routing.mdx"
  "reference/configuration-reference.mdx"
  "reference/cli-reference.mdx"
)

usage() {
  cat <<'EOF'
Usage: setup-astro-docs.sh [options]

Symlinks centralized Astro skill/rules and installed Astro type definitions,
and caches authoritative Astro 7+ docs locally under docs/astro-latest/.

Options:
  --project-root <dir>              Target project directory (default: .)
  --skill-dir <dir>                 Path to astro-framework skill dir (default: auto-detected)
  --target <all|claude|cursor|docs> Which symlinks/targets to create (default: all)
  --refresh                         Re-download cached docs even if already present
  --skip-fetch                      Create symlinks only (offline mode)
  -h, --help                        Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --project-root)
      [[ $# -ge 2 ]] || { printf 'Missing value for --project-root\n' >&2; exit 1; }
      PROJECT_ROOT="$2"
      shift 2
      ;;
    --skill-dir)
      [[ $# -ge 2 ]] || { printf 'Missing value for --skill-dir\n' >&2; exit 1; }
      SKILL_DIR="$2"
      shift 2
      ;;
    --target)
      [[ $# -ge 2 ]] || { printf 'Missing value for --target\n' >&2; exit 1; }
      TARGET="$2"
      shift 2
      ;;
    --refresh)
      REFRESH=1
      shift
      ;;
    --skip-fetch)
      SKIP_FETCH=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'Unknown option: %s\n' "$1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

case "$TARGET" in
  all|claude|cursor|docs) ;;
  *)
    printf 'Invalid --target "%s" (expected: all, claude, cursor, or docs)\n' "$TARGET" >&2
    exit 1
    ;;
esac

mkdir -p "$PROJECT_ROOT"
PROJECT_ROOT="$(cd "$PROJECT_ROOT" && pwd)"
SKILL_DIR="$(cd "$SKILL_DIR" && pwd)"

DOCS_DIR="${PROJECT_ROOT}/docs/astro-latest"
TYPES_DIR="${DOCS_DIR}/types"
PAGES_DIR="${DOCS_DIR}/pages"

probe_llms_file() {
  local url="$1"
  local dest="$2"
  local tmp="${dest}.tmp"
  local code

  code=$(curl -sS -L -o "$tmp" -w '%{http_code}' "$url" || printf '000')
  if [[ "$code" == "200" && -s "$tmp" ]]; then
    if ! head -c 256 "$tmp" | grep -qiE '<!doctype[[:space:]]+html|<html'; then
      mv "$tmp" "$dest"
      return 0
    fi
  fi
  rm -f "$tmp"
  return 1
}

fetch_docs() {
  mkdir -p "$DOCS_DIR" "$PAGES_DIR"

  if (( REFRESH == 0 )) && [[ -s "${DOCS_DIR}/llms.txt" && -s "${DOCS_DIR}/llms-full.txt" ]]; then
    printf 'Docs cache already exists at %s (pass --refresh to re-fetch).\n' "$DOCS_DIR"
    return 0
  fi

  local got_llms=0
  local got_full=0

  if probe_llms_file "https://docs.astro.build/llms.txt" "${DOCS_DIR}/llms.txt"; then
    got_llms=1
  fi
  if probe_llms_file "https://docs.astro.build/llms-full.txt" "${DOCS_DIR}/llms-full.txt"; then
    got_full=1
  fi

  if (( got_llms == 1 && got_full == 1 )); then
    printf 'Fetched upstream llms.txt and llms-full.txt from docs.astro.build.\n'
    return 0
  fi

  printf 'Note: docs.astro.build/llms*.txt unavailable (HTTP 404); falling back to official raw MDX from withastro/docs.\n'

  local now_utc
  now_utc="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
  local fetched=0
  local tmp_index="${DOCS_DIR}/llms.txt.tmp"
  local tmp_full="${DOCS_DIR}/llms-full.txt.tmp"

  {
    printf '# Astro Official Docs Index (Local Grounding Bundle)\n\n'
    printf -- '- Generated: %s\n' "$now_utc"
    printf -- '- Official MCP Server: %s\n' "$MCP_URL"
    printf -- '- Source: https://github.com/withastro/docs (main)\n\n'
    printf '## Pages\n\n'
  } > "$tmp_index"

  {
    printf '# Astro Official Docs — Full Local Reference Bundle\n\n'
    printf 'Generated: %s | Source: withastro/docs (main) | MCP: %s\n\n' "$now_utc" "$MCP_URL"
  } > "$tmp_full"

  for rel_mdx in "${CANONICAL_PAGES[@]}"; do
    local slug="${rel_mdx%.mdx}"
    local raw_url="${DOCS_BASE_RAW}/${rel_mdx}"
    local web_url="${DOCS_BASE_WEB}/${slug}/"
    local local_file="${PAGES_DIR}/${rel_mdx}"
    local local_tmp="${local_file}.tmp"
    mkdir -p "$(dirname "$local_file")"

    local code
    code=$(curl -sS -L -o "$local_tmp" -w '%{http_code}' "$raw_url" || printf '000')
    if [[ "$code" == "200" && -s "$local_tmp" ]]; then
      mv "$local_tmp" "$local_file"
      fetched=$((fetched + 1))
      printf -- '- [%s](%s) — local: `pages/%s`\n' "$slug" "$web_url" "$rel_mdx" >> "$tmp_index"
      {
        printf '================================================================================\n'
        printf 'SOURCE: %s\n' "$web_url"
        printf 'LOCAL:  docs/astro-latest/pages/%s\n' "$rel_mdx"
        printf '================================================================================\n\n'
        cat "$local_file"
        printf '\n\n'
      } >> "$tmp_full"
    else
      rm -f "$local_tmp"
      printf 'WARN: failed to fetch %s (HTTP %s)\n' "$raw_url" "$code" >&2
    fi
  done

  if (( fetched == 0 )); then
    rm -f "$tmp_index" "$tmp_full"
    printf 'ERROR: Failed to fetch any Astro documentation pages. Check network connectivity.\n' >&2
    exit 1
  fi

  mv "$tmp_index" "${DOCS_DIR}/llms.txt"
  mv "$tmp_full" "${DOCS_DIR}/llms-full.txt"
  printf 'Fetched %d/%d official Astro MDX pages into %s\n' "$fetched" "${#CANONICAL_PAGES[@]}" "$DOCS_DIR"
}

link_types() {
  mkdir -p "$TYPES_DIR"
  local linked=0

  if [[ -d "${PROJECT_ROOT}/node_modules/astro" ]]; then
    ln -sfn "${PROJECT_ROOT}/node_modules/astro" "${TYPES_DIR}/astro"
    linked=$((linked + 1))
  else
    printf 'WARN: %s/node_modules/astro not found. Run npm/pnpm install, then re-run with --skip-fetch.\n' "$PROJECT_ROOT" >&2
  fi

  if [[ -d "${PROJECT_ROOT}/node_modules/@astrojs/react" ]]; then
    ln -sfn "${PROJECT_ROOT}/node_modules/@astrojs/react" "${TYPES_DIR}/astrojs-react"
    linked=$((linked + 1))
  fi

  if [[ -f "${PROJECT_ROOT}/.astro/types.d.ts" ]]; then
    ln -sfn "${PROJECT_ROOT}/.astro/types.d.ts" "${TYPES_DIR}/project-astro-types.d.ts"
    linked=$((linked + 1))
  fi

  printf 'Linked %d local type path(s) under %s\n' "$linked" "$TYPES_DIR"
}

link_claude() {
  local target_parent="${PROJECT_ROOT}/.claude/skills"
  local target_link="${target_parent}/astro"
  mkdir -p "$target_parent"
  if [[ "$SKILL_DIR" == "$target_link" ]]; then
    printf 'Skipping .claude/skills/astro symlink (skill dir is already at target).\n'
    return 0
  fi
  ln -sfn "$SKILL_DIR" "$target_link"
  printf 'Symlinked %s -> %s\n' "$target_link" "$SKILL_DIR"
}

link_cursor() {
  local rules_target="${PROJECT_ROOT}/.cursor/rules"
  mkdir -p "$rules_target"
  if [[ -f "${SKILL_DIR}/AGENTS.md" ]]; then
    ln -sfn "${SKILL_DIR}/AGENTS.md" "${rules_target}/astro-agents.md"
  fi
  if [[ -d "${SKILL_DIR}/rules" ]]; then
    local rule_file
    for rule_file in "${SKILL_DIR}/rules/"*.rule.md; do
      [[ -e "$rule_file" ]] || continue
      local base
      base="$(basename "$rule_file" .rule.md)"
      ln -sfn "$rule_file" "${rules_target}/${base}.md"
    done
  fi
  printf 'Symlinked Cursor rules into %s\n' "$rules_target"
}

if (( SKIP_FETCH == 0 )); then
  fetch_docs
else
  mkdir -p "$DOCS_DIR"
  printf 'Skipping remote doc fetch (--skip-fetch).\n'
fi

link_types

if [[ "$TARGET" == "all" || "$TARGET" == "claude" ]]; then
  link_claude
fi

if [[ "$TARGET" == "all" || "$TARGET" == "cursor" ]]; then
  link_cursor
fi

printf '\nDone.\n'
if [[ -f "${DOCS_DIR}/llms-full.txt" ]]; then
  bytes=$(wc -c < "${DOCS_DIR}/llms-full.txt" | tr -d ' ')
  printf '  Local docs bundle: %s/llms-full.txt (%s bytes)\n' "$DOCS_DIR" "$bytes"
fi
printf '  Astro Docs MCP:    %s\n' "$MCP_URL"
printf '  Tip: add "docs/astro-latest/" to your project .gitignore.\n'
