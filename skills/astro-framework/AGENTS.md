# Astro 7 + React 19 Agent Guidelines (`AGENTS.md`)

**Version:** 4.0.0 | **Astro 7.5.x** (min `7.4.14`) + **React 19.3.x** (min `19.2.7`) | **Node >=22.23.4** | **Updated:** 2026-12-10 | **Author:** elkaix

---

## Grounded Version Baseline (Verified 2026-12-10)

| Package / Runtime | Minimum | Verified Latest | Notes |
|---|---|---|---|
| `astro` | `^7.4.14` | `^7.5.0` | Vite 8 + Rolldown, Rust compiler, `compressHTML: 'jsx'`, Sätteri Markdown, `src/fetch.ts`, `serverIslands.routePrefix`, portable `dist/` |
| `Node.js` | `>=22.23.4` | `22.23.4+` LTS | Enforced by Astro 7.4.2+ startup check; commit `.nvmrc` (`22.23.4`) |
| `@astrojs/react` | `^7.1.9` | `^7.1.10` | `@vitejs/plugin-react` v6 + Oxc; opt-in `compiler: true` (`oxc-transform-react` peer `>=0.145.0 <0.157.0`; pin `0.156`) |
| `react` / `react-dom` | `^19.2.7` | `^19.3.1` | `@types/react@^19.3.3`, `@types/react-dom@^19.3.0` |
| `@tailwindcss/vite` | `^4` | `^4.3.5` | Native Vite 8 plugin (`vite.plugins`); `@import "tailwindcss";` (no `@astrojs/tailwind`, no PostCSS wrapper) |
| `nanostores` / `@nanostores/react` | `^1` / `^2` | `^1.5.5` / `^2.0.1` | `useStore`, `useLoadingStore` (v2.0+), `ssr` option (v1.1+) |

---

## Quick Reference Card

| Topic | Rule of Thumb |
|---|---|
| **Zero-JS Default** | Default layouts, cards, and shells to `.astro`; reserve `.tsx` strictly for stateful interactivity |
| **Hydration** | No directive by default. `client:visible` below fold, `client:idle` secondary, `client:media` viewport, `client:only="react"` browser-only, `client:load` strictly above-the-fold primary controls |
| **React Boundaries** | `createContext` and Radix/shadcn `asChild` stay inside **one** island; share state across islands via `nanostores`; pass `.astro` / `<Image />` via named `<slot />` (`kebab-case` → `camelCase`), never render props |
| **Server Islands** | `<Comp server:defer>` + `slot="fallback"` skeleton; pass small IDs (<2048B URL); read parent URL from `Referer`, not `Astro.url`; customize multi-app path via `serverIslands.routePrefix` (7.5+) |
| **Actions + React 19** | Wire `useActionState()` via `withState()` and `getActionState()` from `@astrojs/react/actions`; **always** set `accept: 'form'` on `defineAction` |
| **Output Modes** | `static` (default; opt routes into SSR with `export const prerender = false` + adapter) or `server` (opt out with `prerender = true`). **No `hybrid` mode** |
| **Content Layer** | `src/content.config.ts` with `glob`/`file` loaders (`astro/loaders`), `z` from `astro/zod`, `render(entry)` from `astro:content`; `defineLiveCollection` in `src/live.config.ts` |
| **Styling** | `@tailwindcss/vite` in `vite.plugins`; global `@import "tailwindcss";` loaded in root `.astro` layout (required for Radix portals); scoped `<style>` and `class:list` in `.astro` |
| **Sessions & Env** | `Astro.session?.get/set` (SSR only); `astro:env` schema via `envField` imported from `astro:env/client` or `astro:env/server` |
| **Fast CLI & Locks** | `npx @astrojs/upgrade`, `npx astro add react`, `npx astro check`, `npx astro build --timings`; check `npx astro dev status` / `astro preview status` before spawning servers |

---

## Decision Trees

### Output Mode
```
All static? ──> output: 'static' (default, no adapter)
Mostly static + some dynamic routes or server islands? ──> output: 'static' + adapter + export const prerender = false
Mostly per-request dynamic? ──> output: 'server' + adapter + export const prerender = true on static routes
```

### Rendering Layer & Hydration
```
Needs per-request server data (auth, cookies, live DB) on a static shell?
├─ Yes ──> .astro Server Island: server:defer + slot="fallback"
└─ No  ──> Needs browser interactivity?
           ├─ No  ──> Static .astro (0 KB JS; vanilla <script> for simple toggles)
           └─ Yes ──> React .tsx island:
                      ├─ Above-the-fold primary control ──> client:load
                      ├─ Below-the-fold widget          ──> client:visible
                      ├─ Non-critical secondary UI      ──> client:idle
                      ├─ Viewport-specific tree         ──> client:media="(query)"
                      └─ Browser-only API (skip SSR)    ──> client:only="react"
```

### React State & Composition
```
Shared state inside one interactive widget / Radix Dialog / Context? ──> Single .tsx island
Shared reactive state across independent islands?                    ──> nanostores + @nanostores/react
Server-rendered HTML or <Image /> inside a React island?             ──> Named <slot name="..." /> (NOT render props)
Form mutation from React 19?                                         ──> astro:actions (accept: 'form') + useActionState(withState(...))
```

---

## Astro 7 Breaking Changes & Post-Training Notes

- **Vite 8 + Rolldown** bundler and **queued rendering** are default.
- **Rust compiler (`@astrojs/compiler-rs`)** is the only compiler (Go compiler & `experimental.rustCompiler` removed): unclosed non-void HTML tags fail the build; invalid HTML nesting (`<div>` inside `<p>`) is not auto-repaired.
- **`compressHTML: 'jsx'`** is default: inline elements across newlines drop whitespace → insert `{" "}` or set `compressHTML: true`.
- **Sätteri** (`@astrojs/markdown-satteri`) is the default Markdown/MDX processor (`@astrojs/markdown-remark` not installed by default; opt back in via `markdown: { processor: unified() }` only if remark/rehype/recma plugins are needed).
- **Reserved `src/fetch.ts`** enables Advanced Routing by default (`astro()`, `astro/fetch`, `astro/hono`, `notFound()` in 7.4+); configure `fetchFile: 'router'` or `fetchFile: null` if `src/fetch.ts` is already used for something else.
- **Stable top-level configs** (moved out of `experimental`): `logger` (relative `logger.entrypoint` in 7.2+), `cache` (`memoryCache()`), `routeRules`.
- **7.4–7.5 additions:** `astro build --timings`, separate `image.service: { build, runtime }`, `serverIslands.routePrefix` (7.5.0), portable server `dist/` (7.5.0), `experimental.collectionMetadata` & `experimental.collectionStorageDrivers` (7.5.0).
- **Agent dev/preview background mode (7.0/7.2/7.3+):** AI agents trigger automatic detached background mode with `.astro/dev.json` & `.astro/preview.json` locks; inspect via `astro dev|preview status|logs|stop`, health probe `GET /_astro/status` (`{"ok": true}`), concurrent servers via `--ignore-lock`, opt out via `ASTRO_DEV_BACKGROUND=0` / `ASTRO_PREVIEW_BACKGROUND=0`.
- **Removed / deprecated in v7.0:** `@astrojs/db` removed (use `node:sqlite`, Drizzle, Turso, Neon); `astro:transitions` constant/helper internals (`TRANSITION_*`, `isTransitionBefore*`, `createAnimationScope`) removed (use literal event strings `'astro:before-preparation'`, `'astro:after-swap'`, `'astro:page-load'`); `@astrojs/react` `babel` option removed (use `@rolldown/plugin-babel` in `vite.plugins`); root `getContainerRenderer` deprecated → import from `@astrojs/react/container-renderer`.

---

## Critical Guardrails (NEVER Do)

- **NEVER** blanket components with `client:load` — use `client:visible`, `client:idle`, `client:media`, or static `.astro`.
- **NEVER** split React `createContext` or Radix/shadcn `asChild` across separate `<astro-island>` boundaries.
- **NEVER** pass React render props or functions from `.astro` into hydrated islands or `server:defer` components.
- **NEVER** omit `accept: 'form'` on actions used with `withState()` / `getActionState()` from `@astrojs/react/actions`.
- **NEVER** import `withState` / `getActionState` from `@astrojs/react` root — use `@astrojs/react/actions`.
- **NEVER** combine `babel-plugin-react-compiler` with `react({ compiler: true })`, and pin `oxc-transform-react` within `@astrojs/react`'s peer range (`>=0.145.0 <0.157.0` on `7.1.10`).
- **NEVER** use removed `output: 'hybrid'`, `@astrojs/tailwind`, `@astrojs/db`, `src/content/config.ts`, `ViewTransitions`, or `astro:schema`.
- **NEVER** rely on `Astro.url` inside a `server:defer` island (use `Referer` header) or omit `slot="fallback"`.
- **NEVER** pass large objects to `server:defer` (>2048B URL forces uncacheable POST — pass IDs).
- **NEVER** access `window`/`document` in `.astro` frontmatter or `Astro.request`/`Astro.session` in prerendered pages.
- **NEVER** import Zod from `zod` or `astro:content` — import `{ z }` from `astro/zod`, and use `z.coerce.date()` for frontmatter dates.
- **NEVER** spawn duplicate `astro dev` / `astro preview` servers without checking `status` / `.astro/*.json` locks first.

---

## Docs Grounding & Symlink Bootstrap

- **Live Astro Docs MCP:** `https://mcp.docs.astro.build/mcp` (`claude mcp add --transport http astro-docs https://mcp.docs.astro.build/mcp`).
- **Local cache + symlinks:** `bash scripts/setup-astro-docs.sh --project-root .` (probes `docs.astro.build/llms*.txt`, falls back to raw `withastro/docs` MDX when 404, symlinks `node_modules/astro`, `node_modules/@astrojs/react`, `.astro/types.d.ts`, `.claude/skills/astro`, and `.cursor/rules/`).

---

## References & Rules

- **References (`references/`):** `react-islands.md` · `astro-v7.md` · `docs-grounding.md` · `actions.md` · `client-directives.md` · `components.md` · `configuration.md` · `content-collections.md` · `environment-variables.md` · `i18n-routing.md` · `images.md` · `middleware.md` · `routing.md` · `server-islands.md` · `sessions.md` · `ssr-adapters.md` · `styling.md` · `view-transitions.md`
- **Rules (`rules/`):** `react-islands.rule.md` · `client-hydration.rule.md` · `server-islands.rule.md` · `astro-components.rule.md` · `content-collections.rule.md` · `astro-routing.rule.md` · `astro-ssr.rule.md` · `astro-images.rule.md` · `astro-typescript.rule.md` · `sessions.rule.md`
