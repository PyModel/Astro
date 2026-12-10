---
description: Rules for Astro 7 + React 19 islands, boundaries, Nano Stores, Oxc compiler, and type-safe actions
globs:
  - "**/*.astro"
  - "**/*.tsx"
  - "**/*.jsx"
  - "astro.config.*"
---

# React 19 Islands & Boundary Rules (Astro 7)

## Baseline Versions

- `astro@^7.5.0` (min `^7.4.14`), Node.js `>=22.23.4` (`.nvmrc`)
- `@astrojs/react@^7.1.10` (min `^7.1.9`) + `react@^19.3.1` + `react-dom@^19.3.1` (min `^19.2.7`)
- `@tailwindcss/vite@^4.3.5` (native Vite 8 plugin; no `@astrojs/tailwind` or PostCSS wrapper)
- `nanostores@^1.5.5` + `@nanostores/react@^2.0.1`

## MUST DO

- Default all layouts, cards, and static shells to `.astro`; use `.tsx` strictly for stateful interactivity.
- Group tightly coupled React `createContext` providers/consumers and Radix/shadcn `asChild` trees (Dialog, Popover, Tabs, DropdownMenu) inside a **single** React island.
- Share client state across independent Astro islands using `nanostores` + `useStore` from `@nanostores/react`.
- Pass server-rendered `.astro` markup or `<Image />` output into React islands via default `<slot />` (`props.children`) and named `<slot name="kebab-case" />` (`props.kebabCase`).
- Wire React 19 `useActionState()` to `astro:actions` via `withState()` and `getActionState()` imported from `@astrojs/react/actions`, and always declare `accept: 'form'` on the action.
- Pin `oxc-transform-react` to match `@astrojs/react`'s peer range (`>=0.145.0 <0.157.0` on `7.1.10`) when enabling `react({ compiler: true })`.
- Import `@import "tailwindcss";` in a root `.astro` global stylesheet so portaled Radix/shadcn overlays receive Tailwind v4 CSS variables.
- Import `getContainerRenderer` from `@astrojs/react/container-renderer` (not `@astrojs/react`).

## MUST NOT DO

- Blanket pages with `client:load` — reserve `client:load` for above-the-fold primary controls; prefer `client:visible`, `client:idle`, `client:media`, or vanilla `<script>`.
- Split React Context providers and consumers or Radix `asChild` slots across separate `<astro-island>` boundaries.
- Pass React render props or functions from `.astro` files into hydrated React islands.
- Mutate Nano Stores in `.astro` server frontmatter or pass a Nano Store instance as an island prop.
- Use the removed `babel` option in `react()` or combine `babel-plugin-react-compiler` with `react({ compiler: true })`.
- Omit `accept: 'form'` on actions used with `withState()` / `getActionState()` (throws `AstroError`).
