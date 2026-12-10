# Astro 7.0–7.5 Architecture & Migration Reference

Verified against `astro@7.5.0` (published 2026-12-10), `upgrade-to/v7.mdx`, and `packages/astro/CHANGELOG.md`.

## Runtime & Bundler Baseline

- **Astro Core:** minimum `^7.4.14`, latest `^7.5.0`.
- **Node.js:** `>=22.23.4` (enforced by `engines.node` starting in Astro 7.4.2 and `@astrojs/react@7.1.1` for the October 2026 Node.js security releases). Commit `.nvmrc` with `22.23.4`.
- **Vite 8 + Rolldown:** Astro 7 upgrades dev and build pipelines to Vite 8. Ensure custom Vite plugins and `@tailwindcss/vite` match Vite 8 peer ranges.
- **Queued rendering:** Now the default rendering engine (`experimental.queuedRendering` removed).

## Breaking Changes & Changed Defaults (v6 → v7)

### 1. Rust Compiler (`@astrojs/compiler-rs`) Is Default & Only Compiler

The Go compiler and `experimental.rustCompiler` are removed. The Rust compiler is stricter:
- **Unclosed non-void HTML/component tags fail the build** (void elements like `<br>`, `<img>`, `<input>`, `<hr>` still omit closing tags).
- **Semantically invalid HTML is not auto-repaired** (e.g., `<div>` inside `<p>` is passed through as-is, causing the browser to close `<p>` early).
- CSS serialization may normalize named colors to hex and `url()` quoting; this is cosmetic.

### 2. `compressHTML: 'jsx'` Is Default

Astro 7 changes `compressHTML` default from `true` (HTML-aware whitespace) to `'jsx'` (React/JSX whitespace rules). Inline elements separated only by a newline render without an intervening space:

```astro
<!-- Renders as "helloworld" in Astro 7 -->
<span>hello</span>
<em>world</em>

<!-- Fix: explicit JSX space expression -->
<span>hello</span>{" "}<em>world</em>
```

To restore Astro 6 HTML whitespace globally, set `compressHTML: true` in `astro.config.mjs`.

### 3. Sätteri Is the Default Markdown Processor

Astro 7 renders `.md` and `.mdx` with `@astrojs/markdown-satteri` (GFM + SmartyPants built in). `@astrojs/markdown-remark` is no longer installed by default.

If you rely on remark, rehype, or recma plugins and have not ported them to Sätteri MDAST/HAST plugins:

```bash
npm install @astrojs/markdown-remark
```

```js
// astro.config.mjs
import { defineConfig } from 'astro/config';
import { unified } from '@astrojs/markdown-remark';

export default defineConfig({
  markdown: {
    processor: unified(),
  },
});
```

### 4. Reserved `src/fetch.ts` (Advanced Routing)

Advanced routing is stable and enabled by default (`experimental.advancedRouting` removed). `src/fetch.ts` (`.js`/`.mjs`/`.mts`) is now a reserved entrypoint, like `src/middleware.ts`:

```ts
// src/fetch.ts
import type { Fetchable } from 'astro';
import { astro } from 'astro/fetch';

const handler = astro();

export default {
  async fetch(request) {
    const response = await handler(request);
    response.headers.set('X-Powered-By', 'Astro-7');
    return response;
  },
} satisfies Fetchable;
```

- **Custom Hono / Worker composition (Astro 7.4+):** Add `notFound()` from `astro/fetch` or `astro/hono` before `pages()` so unmatched routes render your custom `404.astro`.
- **Conflict avoidance:** If you already use `src/fetch.ts` as a utility module, either rename it or set `fetchFile: 'router'` (or `fetchFile: null` to disable) in `astro.config.mjs`.

### 5. Stable Top-Level Configs (Moved Out of `experimental`)

Remove the `experimental` wrapper for:
- `logger` (supports project-relative `logger.entrypoint: './src/logger.js'` since 7.2.0)
- `cache` (e.g. `cache: { provider: memoryCache() }` from `astro/config`)
- `routeRules` (e.g. `routeRules: { '/blog/[...path]': { maxAge: 300, swr: 60 } }`)

### 6. Removed & Deprecated in v7.0

- **Removed `@astrojs/db`** and CLI commands (`astro db`, `login`, `logout`, `link`, `init`). Replace with Node.js built-in `node:sqlite`, Drizzle ORM, Turso, PlanetScale, or Neon.
- **Removed `astro:transitions` internals:** `TRANSITION_BEFORE_PREPARATION`, `TRANSITION_AFTER_PREPARATION`, `TRANSITION_BEFORE_SWAP`, `TRANSITION_AFTER_SWAP`, `TRANSITION_PAGE_LOAD`, `isTransitionBeforePreparationEvent()`, `isTransitionBeforeSwapEvent()`, and `createAnimationScope()`. Use literal lifecycle event names (`'astro:before-preparation'`, `'astro:after-swap'`, `'astro:page-load'`).
- **Deprecated root `getContainerRenderer()`:** Import from `@astrojs/<integration>/container-renderer`.

## New Capabilities in Astro 7.2 – 7.5

### Agent Dev & Preview Background Mode (7.0 / 7.2 / 7.3+)

When an AI coding agent is detected on macOS/Linux, `astro dev` (7.0+) and `astro preview` (7.2+) automatically run in detached background mode and write lock files (`.astro/dev.json`, `.astro/preview.json`) storing URL, port, and PID:

```bash
npx astro dev status          # Check if a dev server is already running
npx astro dev logs --follow   # Inspect background logs
npx astro dev stop            # Stop background dev server
npx astro preview status      # Same lifecycle commands for preview
npx astro preview --ignore-lock --port 4322  # Parallel E2E (Playwright, 7.3+)
ASTRO_DEV_BACKGROUND=0 npx astro dev         # Opt out of auto-background
```

- **Dev health probe:** `GET /_astro/status` returns `{"ok": true}` (dev server only).

### Build Profiling & Image Services (7.4.0)

- **`npx astro build --timings`**: Prints phase timings across Vite plugins, Markdown/syntax highlighting, page rendering, image optimization, and integration hooks.
- **Separate `build` & `runtime` image services:** Configure `image.service: { build: sharpImageService(), runtime: myCdnService() }` to use Sharp for prerendered pages and an image CDN for on-demand routes.
- **Experimental in 7.4:** `experimental.redirectPage` (`src/pages/3xx.astro` for custom static redirect pages) and `experimental.parallelPrerendering`.

### Multi-App Server Islands & Portable Server Builds (7.5.0)

- **`serverIslands.routePrefix`**: Customize the default `/_server-islands/` prefix (must start and end with `/`) when hosting multiple Astro apps on one domain:

```js
// astro.config.mjs
export default defineConfig({
  serverIslands: {
    routePrefix: '/app1/_internal-islands/',
  },
});
```

- **Portable `dist/` server output:** `astro build` no longer bakes build-machine absolute paths into server output; build in CI and deploy `dist/` + `node_modules/` anywhere.
- **Experimental in 7.5:** `experimental.collectionMetadata` (`getCollectionsMetadata()`) and `experimental.collectionStorageDrivers` (external storage such as SQLite for large collections).
