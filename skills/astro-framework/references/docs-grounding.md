# Docs Grounding & Local Symlink Architecture

Ground agent code generation against live official Astro 7+ docs and installed TypeScript definitions instead of model training memory.

## 1. Official Astro Docs MCP Server (Primary Live Channel)

Astro hosts an official, free, Streamable HTTP MCP server indexed against the latest docs (`https://docs.astro.build/en/guides/build-with-ai/`):

- **URL:** `https://mcp.docs.astro.build/mcp`
- **Transport:** Streamable HTTP (or `npx -y mcp-remote https://mcp.docs.astro.build/mcp` for stdio-only clients)

Quick client setup:

```bash
# Claude Code CLI
claude mcp add --transport http astro-docs https://mcp.docs.astro.build/mcp
```

```json
// Cursor / generic Streamable HTTP MCP config
{
  "mcpServers": {
    "astro-docs": {
      "type": "http",
      "url": "https://mcp.docs.astro.build/mcp"
    }
  }
}
```

```json
// Google Antigravity (~/.gemini/antigravity/mcp_config.json)
{
  "mcpServers": {
    "astro-docs": {
      "serverUrl": "https://mcp.docs.astro.build/mcp"
    }
  }
}
```

```toml
# Codex CLI (~/.codex/config.toml)
[mcp_servers.astro-docs]
command = "npx"
args = ["-y", "mcp-remote", "https://mcp.docs.astro.build/mcp"]
```

## 2. Local Symlink & Docs Cache Bootstrap

Run the bundled bootstrap script from any Astro project root:

```bash
bash path/to/skills/astro-framework/scripts/setup-astro-docs.sh --project-root .
```

### What `setup-astro-docs.sh` Creates

| Local Path | Target / Content | Purpose |
|---|---|---|
| `docs/astro-latest/llms.txt` | Local docs index + canonical URLs | Fast agent table of contents |
| `docs/astro-latest/llms-full.txt` | Concatenated official Astro 7 MDX bundle | Offline/zero-hallucination search via grep/read |
| `docs/astro-latest/pages/*.mdx` | Raw official MDX files from `withastro/docs` | Granular per-topic lookup |
| `docs/astro-latest/types/astro` | Symlink → `node_modules/astro` | Exact installed `types.d.ts`, `env.d.ts`, `client.d.ts`, `astro-jsx.d.ts` |
| `docs/astro-latest/types/astrojs-react` | Symlink → `node_modules/@astrojs/react` | Exact installed `dist/actions.d.ts`, `dist/index.d.ts` |
| `docs/astro-latest/types/project-astro-types.d.ts` | Symlink → `.astro/types.d.ts` | Project-generated collection/action/env types |
| `.claude/skills/astro` | Symlink → centralized `astro-framework` skill dir | Single source of truth for Claude Code |
| `.cursor/rules/*.md` | Symlinks → `AGENTS.md` + `rules/*.rule.md` | Glob-scoped Cursor rules |

> **Verified status of `llms.txt` (2026-12-10):** `https://docs.astro.build/llms.txt` and `https://docs.astro.build/llms-full.txt` currently return HTTP 404. `setup-astro-docs.sh` probes them first (future-proof if restored) and automatically falls back to fetching the 13 canonical raw MDX pages from `https://raw.githubusercontent.com/withastro/docs/main/src/content/docs/en/` (all verified HTTP 200).

### Manual `ln -sfn` Commands

If you prefer wiring symlinks by hand:

```bash
SKILL_DIR="$HOME/.claude/skills/astro-framework"
mkdir -p .claude/skills .cursor/rules docs/astro-latest/types

# Central skill & rules
ln -sfn "$SKILL_DIR" .claude/skills/astro
ln -sfn "$SKILL_DIR/AGENTS.md" .cursor/rules/astro-agents.md
for f in "$SKILL_DIR"/rules/*.rule.md; do
  ln -sfn "$f" ".cursor/rules/$(basename "$f" .rule.md).md"
done

# Installed package types (exact API signatures for your project's installed version)
ln -sfn "$PWD/node_modules/astro" docs/astro-latest/types/astro
ln -sfn "$PWD/node_modules/@astrojs/react" docs/astro-latest/types/astrojs-react
[ -f "$PWD/.astro/types.d.ts" ] && ln -sfn "$PWD/.astro/types.d.ts" docs/astro-latest/types/project-astro-types.d.ts
```

Add `docs/astro-latest/` to your project `.gitignore` so cached docs and `node_modules` symlinks are not committed.

### Useful Flags

- `--refresh`: Re-fetch latest docs from upstream.
- `--skip-fetch`: Refresh symlinks only (offline / after `npm install` or `astro sync`).
- `--target <all|claude|cursor|docs>`: Limit which symlinks are created.

## 3. Canonical Astro Dev Docs Map

Fetch or query these exact URLs by task:

| Task | Canonical URL |
|---|---|
| AI Tools & MCP Server | `https://docs.astro.build/en/guides/build-with-ai/` |
| LLM Context Index *(probe; 404 as of 2026-12-10 → use MCP or raw `withastro/docs`)* | `https://docs.astro.build/llms.txt` & `https://docs.astro.build/llms-full.txt` |
| Islands Architecture (Client & Server) | `https://docs.astro.build/en/concepts/islands/` |
| Server Islands (`server:defer`, `slot="fallback"`) | `https://docs.astro.build/en/guides/server-islands/` |
| React Integration (`@astrojs/react` v7, Oxc Compiler, Actions) | `https://docs.astro.build/en/guides/integrations-guide/react/` |
| Framework Components & Hydration Directives | `https://docs.astro.build/en/guides/framework-components/` |
| Astro Actions (`astro:actions` + `useActionState`) | `https://docs.astro.build/en/guides/actions/` |
| Cross-Island State Sharing (Nano Stores) | `https://docs.astro.build/en/recipes/sharing-state-islands/` |
| On-Demand Rendering (SSR & Adapters) | `https://docs.astro.build/en/guides/on-demand-rendering/` |
| Astro v7 Upgrade & Breaking Changes | `https://docs.astro.build/en/guides/upgrade-to/v7/` |
| Routing & Advanced Routing (`src/fetch.ts`) | `https://docs.astro.build/en/guides/routing/#advanced-routing` |
| Link Prefetching | `https://docs.astro.build/en/guides/prefetch/` |
| Route Caching (`cache`, `routeRules`) | `https://docs.astro.build/en/guides/caching/` |
| Configuration Reference | `https://docs.astro.build/en/reference/configuration-reference/` |
| CLI Reference (`--timings`, `--background`, `--ignore-lock`) | `https://docs.astro.build/en/reference/cli-reference/` |
