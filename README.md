<p align="center">
  <img src="assets/banner.svg" alt="Astro Agent Skills — current to Astro 7" width="100%" />
</p>

# Astro Agent Skills

> Agent Skills for building with [Astro](https://astro.build) — current to **Astro 7.5+ & React 19**. Compatible with Claude Code, Cursor, Cline, OpenAI Codex, and any agent supporting the [Agent Skills specification](https://agentskills.io).

[![Agent Skills](https://img.shields.io/badge/Agent%20Skills-Compatible-blue)](https://agentskills.io)
[![skills.sh](https://skills.sh/b/PyModel/Astro)](https://skills.sh/PyModel/Astro)
[![Astro](https://img.shields.io/badge/Astro-7.5%2B-orange)](https://astro.build)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

Two skills that give coding agents accurate, up-to-date Astro expertise: a comprehensive reference for building, and an interactive tutorial for learning.

## Available Skills

| Skill | Description | Install |
|-------|-------------|---------|
| [astro-framework](skills/astro-framework/) | Astro 7.5+ & React 19 production skill covering islands architecture, Oxc React Compiler, Nano Stores, `astro:actions` + `useActionState`, Server Islands (`server:defer`), `@tailwindcss/vite` v4, Content Layer API, Sätteri Markdown, `src/fetch.ts`, CLI locks, and local docs symlink grounding. | `npx skills add PyModel/Astro --skill astro-framework` |
| [learning-astro](skills/learning-astro/) | Interactive tutorial that teaches Astro by building a personal blog — 3 guided lessons with concepts, reflections, and hands-on code. | `npx skills add PyModel/Astro --skill learning-astro` |

## Quick Start

### Install via `skills.sh` (Recommended)

Install all skills and auto-detect the AI agents on your machine:

```bash
# Project-level
npx skills add PyModel/Astro --all

# User-level (global across all projects)
npx skills add PyModel/Astro --all -g
```

Install a single skill or target a specific agent:

```bash
npx skills add PyModel/Astro --skill astro-framework -g
npx skills add PyModel/Astro --skill learning-astro -g
npx skills add PyModel/Astro -a claude-code -s '*' -y
npx skills add PyModel/Astro -a antigravity -s '*' -y
npx skills add PyModel/Astro -a codex -s '*' -y
npx skills add PyModel/Astro -a cursor -s '*' -y
```

### Or use the bundled `npx` Installer CLI

Zero-dependency installer that copies into `~/.agents/skills/` and creates safe relative symlinks across detected agent directories (Claude Code, Antigravity, Codex, Cursor, OpenCode, Cline, Windsurf, Copilot, Pi, OMP):

```bash
# Install all skills globally across detected agents
npx -y @pythoughts/astro-agent-skills install --all -g

# Bootstrap local Astro 7+ docs cache & type symlinks in your project
npx -y @pythoughts/astro-agent-skills setup-docs --project-root .

# List bundled skills or verify agent symlinks
npx -y @pythoughts/astro-agent-skills list
npx -y @pythoughts/astro-agent-skills check
```

### Manual installation

Clone the repository and copy the desired skill folder into your agent's skills directory:

```bash
git clone https://github.com/PyModel/Astro.git
cp -r Astro/skills/astro-framework ~/.claude/skills/
cp -r Astro/skills/learning-astro ~/.claude/skills/
```

## Repository Structure

```
Astro/
├── README.md
├── LICENSE
├── package.json                # npm package + bin/astro-agent-skills.mjs installer
├── skills.sh.json              # skills.sh repository grouping manifest
├── bin/
│   └── astro-agent-skills.mjs  # Zero-dependency npx installer & docs bootstrap CLI
├── scripts/
│   └── check-skills.sh         # Line-length, frontmatter, link, JSON, and CLI checks
├── test/
│   └── cli.test.mjs            # Automated installer & safety-guardrail tests
└── skills/
    ├── astro-framework/        # Astro 7 + React 19 production skill
    │   ├── SKILL.md            # Main skill instructions (<500 lines)
    │   ├── AGENTS.md           # Compiled production guidelines & cheatsheet
    │   ├── scripts/
    │   │   └── setup-astro-docs.sh  # Local docs cache + skill/type symlink bootstrap
    │   ├── references/         # Detailed reference docs (react-islands, astro-v7, docs-grounding, ...)
    │   └── rules/              # Context-specific rules (glob-scoped)
    └── learning-astro/         # Interactive Astro tutorial skill
        ├── SKILL.md            # Tutoring protocol and lesson structure
        ├── guides/             # Step-by-step lesson guides (3 lessons)
        ├── reflect/            # Reflection moments between parts
        ├── concepts/           # Deep dives on Astro fundamentals
        └── help/               # Common errors and verification procedures
```

## Skills Overview

### astro-framework

A production reference skill for developers building with Astro 7.5+ and React 19. Covers islands architecture, `@astrojs/react` v7 (Oxc JSX & `compiler: true`), Nano Stores cross-island state, `astro:actions` + React 19 `useActionState` (`withState`/`getActionState`), Server Islands (`server:defer`, `serverIslands.routePrefix`), `@tailwindcss/vite` v4, the Content Layer API (glob/file/live loaders), Sätteri Markdown, `src/fetch.ts` advanced routing, agent dev/preview lock safety, and local docs symlink grounding (`scripts/setup-astro-docs.sh`). It provides decision frameworks, copy-paste patterns, and glob-scoped rules current to Astro 7.5.

### learning-astro

An interactive tutorial that teaches Astro from scratch by building a personal blog. Designed for beginners and developers coming from other frameworks.

**3 lessons (~45 min each):**
1. **Your First Astro Site** — Pages, components, layouts, styling
2. **Content & Dynamic Routes** — Content collections, blog posts, RSS
3. **Interactivity & Launch** — Islands, view transitions, deployment

**How it works:**
- Adapts to the user's experience level (beginner / knows other frameworks / knows Astro)
- Follows a Discover → Build → Reflect rhythm
- Uses the `astro-framework` skill for technical accuracy

## Creating a New Skill

1. Create a new directory under `skills/`:

   ```bash
   mkdir -p skills/my-new-skill
   ```

2. Create the required `SKILL.md` with frontmatter:

   ```yaml
   ---
   name: my-new-skill
   description: What this skill does and when to use it.
   license: MIT
   metadata:
     author: elkaix
     version: "1.0.0"
   ---

   # My New Skill

   Instructions for the agent...
   ```

3. (Optional) Add supporting files:
   - `references/` — detailed reference documentation
   - `rules/` — context-specific rules with glob patterns

4. Add your skill to the table in this README.

## Skill Format

Each skill follows the [Agent Skills Specification](https://agentskills.io/specification).

**Required:** a `SKILL.md` file with YAML frontmatter (`name` matching the directory, `description`) and instructions.

**Optional frontmatter:**

```yaml
---
license: MIT
metadata:
  author: elkaix
  version: "2.0.0"
  category: framework
  tags: astro, islands, ssr
compatibility: Requires Node.js 22.23.4+
allowed-tools: Bash(npm:*) Read
---
```

## Compatibility

| Agent | Status |
|-------|--------|
| Claude Code | Fully supported |
| Cursor | Fully supported |
| Cline | Fully supported |
| OpenAI Codex | Compatible |
| GitHub Copilot | Compatible |
| Windsurf | Compatible |

## Contributing

Contributions are welcome:

1. Fork the repository
2. Add or update a skill under `skills/`
3. Follow the [Agent Skills Specification](https://agentskills.io/specification)
4. Update the table in this README
5. Open a pull request

**Guidelines:**
- Keep `SKILL.md` under 500 lines (use `references/` for detail)
- Use progressive disclosure (metadata → instructions → references)
- Include clear examples
- Add `rules/` files with glob patterns for context-specific guidance

## License

MIT — see [LICENSE](LICENSE).

## Resources

- [Astro Documentation](https://docs.astro.build)
- [Agent Skills Specification](https://agentskills.io/specification)
- [Anthropic Skills Repository](https://github.com/anthropics/skills)

---

Maintained by [elkaix](https://github.com/elkaix) under [PyModel](https://github.com/PyModel).
