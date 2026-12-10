---
name: astro-framework
description: Production Astro 7.5+ and React 19 specialist for islands architecture, zero-JS static shells, granular hydration (client:visible/idle/media/only/load), Server Islands (server:defer + slot="fallback"), @astrojs/react v7 Oxc compiler, Nano Stores cross-island state, astro:actions with React useActionState (withState/getActionState), @tailwindcss/vite v4, Content Layer API (glob/file/live loaders), Sätteri Markdown, reserved src/fetch.ts advanced routing, astro build --timings, agent dev/preview lock safety, and local docs symlink grounding. Not for full-SPA frameworks (Next.js, Remix, SvelteKit).
license: MIT
metadata:
  author: elkaix
  version: "4.0.0"
  astro_baseline: ">=7.4.14 (verified latest 7.5.0)"
  node_baseline: ">=22.23.4"
  category: framework
  tags: astro, astro-7, react-19, islands, server-islands, hydration, nanostores, actions, tailwindcss-v4, content-layer, oxc, satteri, ssr, ssg
---

# Astro 7 + React 19 Production Skill

Build fast, content-driven sites and hybrid apps using Astro 7's Rust/Vite 8 pipeline with React 19 dynamic islands, zero-JS static defaults, and verified local docs grounding.

## 1. Grounded Version Baseline (Verified 2026-12-10)

Enforce these minimum versions; never emit legacy Astro v4/v5/v6 patterns (`output: 'hybrid'`, `@astrojs/tailwind`, `@astrojs/db`, `src/content/config.ts`, `ViewTransitions`, removed `astro:transitions` internals, removed `react({ babel })`, or `astro:schema`).

| Layer | Minimum | Verified Latest | Key Requirement / Notes |
|---|---|---|---|
| **Astro Core** | `astro@^7.4.14` | `astro@^7.5.0` | Vite 8 + Rolldown, Rust compiler, `compressHTML: 'jsx'`, Sätteri Markdown, `src/fetch.ts`, `serverIslands.routePrefix`, portable `dist/` |
| **Node.js** | `>=22.23.4` | `22.23.4+` LTS | Enforced by Astro 7.4.2+ & `@astrojs/react@7.1.1+`; commit `.nvmrc` (`22.23.4`) |
| **React Integration** | `@astrojs/react@^7.1.9` | `@astrojs/react@^7.1.10` | `@vitejs/plugin-react` v6 + Oxc JSX/Fast Refresh; opt-in `compiler: true` (`oxc-transform-react` peer `>=0.145.0 <0.157.0`) |
| **React Runtime** | `react@^19.2.7` | `react@^19.3.1` | Pair with `react-dom@^19.3.1`, `@types/react@^19.3.3`, `@types/react-dom@^19.3.0` |
| **Styling** | `@tailwindcss/vite@^4` | `@tailwindcss/vite@^4.3.5` | Native Vite 8 plugin + `tailwindcss@^4.3.5`; `@import "tailwindcss";` (no PostCSS wrapper) |
| **Cross-Island State** | `nanostores@^1` | `nanostores@^1.5.5` | Pair with `@nanostores/react@^2.0.1` (`useStore`, `useLoadingStore`, `ssr` option) |

**Astro 7 breaking defaults to account for immediately:**
- **Rust compiler (`@astrojs/compiler-rs`)** is the only compiler: unclosed non-void tags fail the build, and invalid nesting (e.g. `<div>` inside `<p>`) is not auto-repaired.
- **`compressHTML: 'jsx'`** is default: inline elements across newlines drop whitespace—insert `{" "}` or set `compressHTML: true`.
- **Sätteri** is the default Markdown/MDX processor (`@astrojs/markdown-remark` is not installed by default; opt back in via `markdown: { processor: unified() }` only if remark/rehype/recma plugins are required).
- **`src/fetch.ts`** is reserved for Advanced Routing (`fetchFile: 'router'` or `fetchFile: null` to override/disable).
- **`getContainerRenderer()`** moved to `@astrojs/react/container-renderer`. Full v7 delta: [references/astro-v7.md](references/astro-v7.md).

## 2. Docs Grounding & Local Symlinks

Ground every unfamiliar API against live docs or installed types before writing code:

1. **Primary live channel — Astro Docs MCP Server:** `https://mcp.docs.astro.build/mcp` (Streamable HTTP). Add to Claude Code via `claude mcp add --transport http astro-docs https://mcp.docs.astro.build/mcp` (other clients in [references/docs-grounding.md](references/docs-grounding.md)).
2. **Local symlink & docs cache bootstrap:** Run [scripts/setup-astro-docs.sh](scripts/setup-astro-docs.sh) in the project root:

```bash
bash scripts/setup-astro-docs.sh --project-root .
```

Manual `ln -sfn` pattern (centralized skill/rules + installed `node_modules` types + cached docs):

```bash
mkdir -p .claude/skills .cursor/rules docs/astro-latest/types
ln -sfn "$HOME/.claude/skills/astro-framework" .claude/skills/astro
ln -sfn "$HOME/.claude/skills/astro-framework/AGENTS.md" .cursor/rules/astro-agents.md
ln -sfn "$PWD/node_modules/astro" docs/astro-latest/types/astro
ln -sfn "$PWD/node_modules/@astrojs/react" docs/astro-latest/types/astrojs-react
[ -f "$PWD/.astro/types.d.ts" ] && ln -sfn "$PWD/.astro/types.d.ts" docs/astro-latest/types/project-astro-types.d.ts
```

> **Live `llms.txt` status (verified 2026-12-10):** `https://docs.astro.build/llms.txt` and `https://docs.astro.build/llms-full.txt` currently return HTTP 404. `setup-astro-docs.sh` probes them first and automatically falls back to fetching the 13 official raw MDX files from `https://raw.githubusercontent.com/withastro/docs/main/src/content/docs/en/` to assemble local `docs/astro-latest/llms.txt` and `docs/astro-latest/llms-full.txt`.

### Canonical Astro Dev Docs Map

| Task | Authoritative URL |
|---|---|
| AI Tools & MCP Server | `https://docs.astro.build/en/guides/build-with-ai/` |
| LLM Context Index *(probe; fallback to MCP / `withastro/docs`)* | `https://docs.astro.build/llms.txt` & `https://docs.astro.build/llms-full.txt` |
| Islands Architecture (Client & Server) | `https://docs.astro.build/en/concepts/islands/` |
| Server Islands (`server:defer` & `slot="fallback"`) | `https://docs.astro.build/en/guides/server-islands/` |
| React Integration (`@astrojs/react` v7, Oxc Compiler, Actions) | `https://docs.astro.build/en/guides/integrations-guide/react/` |
| Framework Components & Hydration Directives | `https://docs.astro.build/en/guides/framework-components/` |
| Astro Actions (`astro:actions` + `useActionState`) | `https://docs.astro.build/en/guides/actions/` |
| Cross-Island State Sharing (Nano Stores) | `https://docs.astro.build/en/recipes/sharing-state-islands/` |
| On-Demand Rendering (SSR & Adapters) | `https://docs.astro.build/en/guides/on-demand-rendering/` |
| Astro v7 Upgrade & Breaking Changes | `https://docs.astro.build/en/guides/upgrade-to/v7/` |
| Advanced Routing (`src/fetch.ts`) & Prefetch | `https://docs.astro.build/en/guides/routing/#advanced-routing` & `https://docs.astro.build/en/guides/prefetch/` |
| Configuration & CLI Reference | `https://docs.astro.build/en/reference/configuration-reference/` & `https://docs.astro.build/en/reference/cli-reference/` |

## 3. Architectural Decision Trees

### Output Mode
- **`output: 'static'` (default):** Prerenders every route. Add an adapter + `export const prerender = false` on individual dynamic routes, or keep pages static with `server:defer` islands.
- **`output: 'server'`:** Only when most pages require per-request data; opt static routes out with `export const prerender = true`.

### Rendering Layer & Granular Hydration

```
Needs per-request server data (auth, cookies, live stock, DB) on a static shell?
├─ Yes ──> .astro Server Island: <Comp server:defer> + <div slot="fallback" />
└─ No ──> Needs stateful client interactivity?
          ├─ No  ──> Static .astro component (0 KB JS; use inline <script> for simple toggles)
          └─ Yes ──> React .tsx island with narrowest directive:
                     ├─ Above-the-fold primary control  ──> client:load
                     ├─ Below-the-fold widget           ──> client:visible
                     ├─ Non-critical secondary UI       ──> client:idle
                     ├─ Viewport/device-specific tree   ──> client:media="(query)"
                     └─ Browser-only API (skip SSR)     ──> client:only="react"
```

### React Island Boundary Rules
- **Single-island context:** React `createContext` and Radix/shadcn `asChild` (`@radix-ui/react-slot`) do **not** cross `<astro-island>` boundaries. Keep coupled Provider/Consumer and Radix trees (Dialog, Popover, Tabs, Dropdown) inside **one** `.tsx` island.
- **Cross-island state:** Share reactive state across independent islands with `nanostores` + `useStore` from `@nanostores/react` (never write stores in `.astro` server frontmatter or pass stores as props).
- **Astro → React composition:** Pass server-rendered `.astro` markup or `<Image />` into React via default `<slot />` (`props.children`) and named `<slot name="kebab-case" />` (`props.kebabCase`). Never pass React render props from `.astro`.
- **Server Island hygiene:** Keep serialized props small (IDs, not full objects; >2048B URL switches GET → uncacheable POST); read the parent page URL from `Astro.request.headers.get('Referer')`, never `Astro.url`; set `ASTRO_KEY` (`npx astro create-key`) for rolling deploys; set `serverIslands.routePrefix` (Astro 7.5+) for multi-app domains.

### Content Layer Loaders
- Local `.md`/`.mdx` → `glob()` (`retainBody: false` for >1000 entries); single JSON/YAML → `file()`; remote build-time API → custom async loader; per-request fresh remote data → `defineLiveCollection()` in `src/live.config.ts`. Always define build-time collections in `src/content.config.ts` with `import { z } from 'astro/zod'`.

## 4. High-Velocity Dev & Build Workflows

- **Single-command upgrades & setup:** Run `npx @astrojs/upgrade` to sync `astro` + all official integrations together; use `npx astro add react` and `npx astro add tailwind` for zero-config wiring.
- **Type & performance diagnostics:** Run `npx astro check` for template + TypeScript validation and `npx astro build --timings` (Astro 7.4+) to pinpoint slow Vite plugins, Markdown/Shiki transforms, page renders, or image optimizations.
- **Agent dev/preview server safety (Astro 7.0/7.2/7.3+):** On macOS/Linux, Astro detects AI coding agents and auto-starts `astro dev` and `astro preview` in background mode with lock files (`.astro/dev.json`, `.astro/preview.json`). Always check status before spawning duplicates:

```bash
npx astro dev status                          # Check active PID/port lock
npx astro dev logs --follow                   # Inspect logs without spawning a second server
curl -sf http://localhost:4321/_astro/status  # Dev readiness probe -> {"ok": true}
npx astro dev stop                            # Clean shutdown
npx astro preview --ignore-lock --port 4322   # Concurrent preview (e.g., Playwright E2E)
```

- **Perceived speed multipliers:** Enable `prefetch: true` (or `{ prefetchAll: true }`), add `<ClientRouter />` from `astro:transitions` for smooth navigations, use Content Layer API loaders, and enable `react({ compiler: true })` to auto-memoize client components/hooks (install `oxc-transform-react@0.156` to satisfy `@astrojs/react@7.1.10`'s `>=0.145.0 <0.157.0` peer range).

## 5. Architectural Do's & Don'ts

| Do (Astro 7 + React 19 Target) | Don't (Banned Legacy / Anti-Pattern) |
|---|---|
| Default layouts, cards, and nav shells to `.astro` (0 KB JS) | Wrap static pages or simple toggles in `client:load` React islands |
| Pick `client:visible`, `client:idle`, `client:media`, or `client:only="react"` | Apply blanket `client:load` across components |
| Use `server:defer` + `slot="fallback"` for personalized fragments | Flip the whole site to `output: 'server'` for one auth avatar |
| Keep `output: 'static'` + adapter + `export const prerender = false` | Use removed `output: 'hybrid'` |
| Use `@tailwindcss/vite` in `vite.plugins` + `@import "tailwindcss";` | Install deprecated `@astrojs/tailwind` or PostCSS Tailwind wrappers |
| Group React Context & Radix `asChild` trees in one `.tsx` island | Split `createContext` or Radix `asChild` across separate islands |
| Pass `.astro` markup / `<Image />` into React via named `<slot />` | Pass React render props or functions from `.astro` to hydrated islands |
| Share cross-island state with `nanostores` + `@nanostores/react` | Mutate Nano Stores in `.astro` frontmatter or pass stores as props |
| Wire `useActionState` via `withState` / `getActionState` (`@astrojs/react/actions`) + `accept: 'form'` | Omit `accept: 'form'` (throws `AstroError`) or import from `@astrojs/react` root |
| Use `src/content.config.ts` + `astro/loaders` + `import { z } from 'astro/zod'` | Use legacy `src/content/config.ts`, `astro:schema`, or `z` from `astro:content` |
| Use `node:sqlite`, Drizzle, Turso, or Neon for DB access | Install removed `@astrojs/db` |
| Use `astro dev status` / `astro preview status` before launching | Spawn blind duplicate dev/preview servers ignoring `.astro/*.json` locks |

## 6. Copy-Paste Production Snippets

### 6.1 Config (`astro.config.mjs`) + `.nvmrc`

```text
# .nvmrc
22.23.4
```

```js
// astro.config.mjs
import { defineConfig } from 'astro/config';
import react from '@astrojs/react';
import tailwindcss from '@tailwindcss/vite';

export default defineConfig({
  site: 'https://example.com',
  prefetch: true,
  integrations: [react({ compiler: true })],
  vite: { plugins: [tailwindcss()] },
  serverIslands: { routePrefix: '/_server-islands/' }, // customize per app on shared domains (7.5+)
});
```

### 6.2 React 19 Client Island with Named `.astro` Slot & `<Image />`

```astro
---
import { Image } from 'astro:assets';
import cover from '../assets/cover.png';
import { ExpandablePanel } from '../components/ExpandablePanel';
---
<ExpandablePanel client:visible label="Inspect architecture">
  <Image slot="preview-image" src={cover} alt="Architecture diagram" widths={[480, 960]} />
  <p>Static server-rendered prose stays zero-JS HTML.</p>
</ExpandablePanel>
```

```tsx
// src/components/ExpandablePanel.tsx
import { useState, type ReactNode } from 'react';

interface Props { label: string; previewImage?: ReactNode; children?: ReactNode; }

export function ExpandablePanel({ label, previewImage, children }: Props) {
  const [open, setOpen] = useState(false);
  return (
    <section className="rounded-lg border p-4">
      {previewImage}
      <button type="button" onClick={() => setOpen((v) => !v)} aria-expanded={open}>{label}</button>
      {open && <div>{children}</div>}
    </section>
  );
}
```

### 6.3 Server Island (`server:defer` + `slot="fallback"`)

```astro
---
// src/pages/products/[id].astro (static page with dynamic price fragment)
import LivePrice from '../../components/LivePrice.astro';
const { id } = Astro.params;
---
<LivePrice server:defer productId={id}>
  <div slot="fallback" class="h-6 w-24 animate-pulse rounded bg-zinc-200" aria-busy="true" />
</LivePrice>
```

```astro
---
// src/components/LivePrice.astro
interface Props { productId: string; }
const { productId } = Astro.props;
const referer = Astro.request.headers.get('Referer'); // use Referer, not Astro.url
Astro.response.headers.set('Cache-Control', 'public, max-age=60, stale-while-revalidate=30');
const price = await getLivePrice(productId, referer);
---
<p class="font-semibold">{price}</p>
```

### 6.4 Cross-Island State with Nano Stores

```ts
// src/stores/cart.ts
import { atom } from 'nanostores';
export const cartCount = atom(0);
export const incrementCart = () => cartCount.set(cartCount.get() + 1);
```

```tsx
// src/components/CartCounter.tsx (any independent island imports the same store)
import { useStore } from '@nanostores/react';
import { cartCount, incrementCart } from '../stores/cart';

export function CartCounter() {
  const count = useStore(cartCount);
  return <button type="button" onClick={incrementCart}>Cart ({count})</button>;
}
```

### 6.5 Type-Safe Mutations: `astro:actions` + React 19 `useActionState`

```ts
// src/actions/index.ts
import { defineAction, type SafeResult } from 'astro:actions';
import { getActionState } from '@astrojs/react/actions';
import { z } from 'astro/zod';

export const server = {
  upvote: defineAction({
    accept: 'form', // REQUIRED for withState() / getActionState()
    input: z.object({ postId: z.string().min(1) }),
    handler: async ({ postId }, context) => {
      const prev = await getActionState<SafeResult<Record<string, unknown>, number>>(context);
      if (prev.error) throw prev.error;
      return (prev.data ?? 0) + 1; // persist for postId
    },
  }),
};
```

```tsx
// src/components/UpvoteButton.tsx
import { actions } from 'astro:actions';
import { withState } from '@astrojs/react/actions';
import { useActionState } from 'react';

export function UpvoteButton({ postId, initial }: { postId: string; initial: number }) {
  const [state, formAction, pending] = useActionState(withState(actions.upvote), {
    data: initial,
    error: undefined,
  });
  return (
    <form action={formAction}>
      <input type="hidden" name="postId" value={postId} />
      <button type="submit" disabled={pending}>{pending ? '…' : `${state.data ?? initial} ▲`}</button>
      {state.error && <p role="alert">{state.error.message}</p>}
    </form>
  );
}
```

## 7. Progressive Disclosure Index

Load detailed reference docs and glob-scoped rules only when the task enters that branch:

| Topic | Reference |
|---|---|
| React 19 Islands, Oxc Compiler, Boundaries, Nano Stores, `useActionState` | [references/react-islands.md](references/react-islands.md) |
| Astro 7.0–7.5 Breaking Changes, Rust Compiler, Sätteri, `src/fetch.ts`, CLI Locks | [references/astro-v7.md](references/astro-v7.md) |
| Docs Grounding, Astro MCP Server & Symlink Bootstrap | [references/docs-grounding.md](references/docs-grounding.md) & [scripts/setup-astro-docs.sh](scripts/setup-astro-docs.sh) |
| Components, Directives, Server Islands | [references/components.md](references/components.md), [references/client-directives.md](references/client-directives.md), [references/server-islands.md](references/server-islands.md) |
| Content Layer API, Actions, Sessions, Middleware | [references/content-collections.md](references/content-collections.md), [references/actions.md](references/actions.md), [references/sessions.md](references/sessions.md), [references/middleware.md](references/middleware.md) |
| Routing, SSR Adapters, View Transitions, i18n | [references/routing.md](references/routing.md), [references/ssr-adapters.md](references/ssr-adapters.md), [references/view-transitions.md](references/view-transitions.md), [references/i18n-routing.md](references/i18n-routing.md) |
| Configuration, Styling (`@tailwindcss/vite`), Images, Env | [references/configuration.md](references/configuration.md), [references/styling.md](references/styling.md), [references/images.md](references/images.md), [references/environment-variables.md](references/environment-variables.md) |

Glob-scoped rules under `rules/`: [react-islands.rule.md](rules/react-islands.rule.md), [client-hydration.rule.md](rules/client-hydration.rule.md), [server-islands.rule.md](rules/server-islands.rule.md), [astro-components.rule.md](rules/astro-components.rule.md), [content-collections.rule.md](rules/content-collections.rule.md), [astro-routing.rule.md](rules/astro-routing.rule.md), [astro-ssr.rule.md](rules/astro-ssr.rule.md), [astro-images.rule.md](rules/astro-images.rule.md), [astro-typescript.rule.md](rules/astro-typescript.rule.md), [sessions.rule.md](rules/sessions.rule.md).
