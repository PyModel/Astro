# React 19 Islands in Astro 7

Authoritative patterns for `@astrojs/react@^7.1.10` (min `^7.1.9`) paired with `react@^19.3.1` / `react-dom@^19.3.1` (min `^19.2.7`), `nanostores@^1.5.5`, and `@nanostores/react@^2.0.1`.

## Setup & Version Baseline

```bash
npx astro add react
npm install react@^19.3.1 react-dom@^19.3.1 @types/react@^19.3.3 @types/react-dom@^19.3.0
```

`tsconfig.json`:
```json
{
  "extends": "astro/tsconfigs/strict",
  "include": [".astro/types.d.ts", "**/*"],
  "exclude": ["dist"],
  "compilerOptions": {
    "jsx": "react-jsx",
    "jsxImportSource": "react"
  }
}
```

## Oxc JSX, Fast Refresh & React Compiler (`compiler: true`)

`@astrojs/react` v7 uses `@vitejs/plugin-react` v6 and **Oxc** for JSX transforms and Fast Refresh.

- **Auto-memoization (`compiler: true`):** Compiles client components and hooks with the Oxc React Compiler, eliminating manual `useMemo`, `useCallback`, and `React.memo`. Skips SSR, `node_modules`, and `.astro` files.
- **Peer dependency pitfall:** `@astrojs/react@7.1.10` declares optional peer dependency `oxc-transform-react: ">=0.145.0 <0.157.0"` while npm `latest` is `0.158.0`. Install a version matching the peer range (`npm view @astrojs/react peerDependencies` to verify):

```bash
npm install -D oxc-transform-react@0.156
```

```js
// astro.config.mjs
import { defineConfig } from 'astro/config';
import react from '@astrojs/react';

export default defineConfig({
  integrations: [
    react({ compiler: true }),
    // Or opt-in per file with "use memo":
    // react({ compiler: { compilationMode: 'annotation' } }),
  ],
});
```

- **Removed `babel` option:** `@astrojs/react` v7 removed `react({ babel: ... })`. If you need custom Babel plugins, install `@rolldown/plugin-babel` and `@babel/core` and pass `babel({ plugins: [...] })` inside `vite.plugins`. Never enable `babel-plugin-react-compiler` alongside `compiler: true`.

## Island Boundary Constraints

Each hydrated `<Component client:* />` mounts an independent React root inside an `<astro-island>` custom element.

### 1. React Context & Radix / shadcn `asChild`

- **React `createContext` / Providers do NOT cross separate Astro islands.** Two sibling islands cannot read each other's Context.
- **Radix UI / shadcn `asChild` (`@radix-ui/react-slot`) does NOT cross Astro island boundaries.** Passing an `.astro` component or raw markup into a Radix `asChild` slot across an island boundary breaks prop/ref merging and context.
- **Solution:** Group tightly coupled context or Radix trees (Dialog, Popover, Tabs, DropdownMenu, Form provider + inputs) into a **single `.tsx` island**. Keep surrounding layout and static copy in `.astro`.
- **Tailwind v4 + Radix portals:** Ensure your global stylesheet (`@import "tailwindcss";`) is imported in the root `.astro` layout so portaled Radix overlays inherit Tailwind v4 CSS variables.

### 2. Passing `.astro` Markup & `<Image />` via Named Slots

Astro components render to static HTML on the server. **Never pass React render props** from `.astro` into `.tsx`. Pass static markup or optimized `<Image />` output through default `<slot />` (`props.children`) and named `<slot name="kebab-case" />` (`props.kebabCase`).

```astro
---
// src/components/FeatureCard.astro
import { Image } from 'astro:assets';
import heroImg from '../assets/hero.png';
import { ExpandableCard } from './ExpandableCard';
---

<ExpandableCard client:visible title="Zero-JS Shell">
  <Image slot="hero-media" src={heroImg} alt="Architecture overview" widths={[480, 960]} />
  <p>Server-rendered prose stays static HTML inside the island.</p>
</ExpandableCard>
```

```tsx
// src/components/ExpandableCard.tsx
import { useState, type ReactNode } from 'react';

interface Props {
  title: string;
  heroMedia?: ReactNode; // slot="hero-media" -> camelCase prop
  children?: ReactNode;
}

export function ExpandableCard({ title, heroMedia, children }: Props) {
  const [open, setOpen] = useState(false);
  return (
    <article className="rounded-lg border p-4">
      {heroMedia}
      <button type="button" onClick={() => setOpen((v) => !v)} aria-expanded={open}>
        {title}
      </button>
      {open && <div>{children}</div>}
    </article>
  );
}
```

### 3. Advanced Renderer Options

- **`experimentalReactChildren: true`**: By default Astro passes slotted children to React as a static string wrapper (`<astro-slot>`). Enable only if a third-party React library inspects multiple child VDOM nodes directly (carries runtime overhead).
- **`experimentalDisableStreaming: true`**: Disables React SSR streaming if a CSS-in-JS library requires buffered rendering.

## Cross-Island State with Nano Stores

Use `nanostores@^1.5.5` + `@nanostores/react@^2.0.1` to share reactive client state across independent islands (React, Vue, Svelte, or vanilla `<script>`).

```ts
// src/stores/cart.ts
import { atom, map } from 'nanostores';

export interface CartItem {
  id: string;
  name: string;
  qty: number;
}

export const isCartOpen = atom(false);
export const cartItems = map<Record<string, CartItem>>({});

export function addCartItem(item: Omit<CartItem, 'qty'>): void {
  const existing = cartItems.get()[item.id];
  cartItems.setKey(item.id, {
    ...item,
    qty: existing ? existing.qty + 1 : 1,
  });
}
```

```tsx
// src/components/CartBadge.tsx
import { useStore } from '@nanostores/react';
import { cartItems, isCartOpen } from '../stores/cart';

export function CartBadge() {
  const items = useStore(cartItems);
  const count = Object.values(items).reduce((sum, item) => sum + item.qty, 0);
  return (
    <button type="button" onClick={() => isCartOpen.set(!isCartOpen.get())}>
      Cart ({count})
    </button>
  );
}
```

- `@nanostores/react@2.0+` drops Node 20, supports `useLoadingStore` for async stores, and supports the `ssr` option (`1.1+`).
- Never write to Nano Stores inside `.astro` server frontmatter or pass a store as an island prop—import the store module directly inside each client island.

## Type-Safe Mutations: `astro:actions` + React 19 `useActionState()`

Import `withState` and `getActionState` from **`@astrojs/react/actions`** (not the package root). Every action consumed by `withState()` / `getActionState()` **must** declare `accept: 'form'`—`getActionState()` throws an `AstroError` on JSON requests.

```ts
// src/actions/index.ts
import { defineAction, type SafeResult } from 'astro:actions';
import { getActionState } from '@astrojs/react/actions';
import { z } from 'astro/zod';

export const server = {
  likePost: defineAction({
    accept: 'form',
    input: z.object({ postId: z.string().min(1) }),
    handler: async ({ postId }, context) => {
      const prev = await getActionState<SafeResult<Record<string, unknown>, number>>(context);
      if (prev.error) throw prev.error;
      const nextCount = (prev.data ?? 0) + 1;
      // Persist nextCount for postId in your database
      return nextCount;
    },
  }),
};
```

```tsx
// src/components/LikeButton.tsx
import { actions, isInputError } from 'astro:actions';
import { withState } from '@astrojs/react/actions';
import { useActionState } from 'react';

export function LikeButton({ postId, initialLikes }: { postId: string; initialLikes: number }) {
  const [state, formAction, isPending] = useActionState(
    withState(actions.likePost),
    { data: initialLikes, error: undefined },
  );

  const fieldErrors = isInputError(state.error) ? state.error.fields : undefined;

  return (
    <form action={formAction}>
      <input type="hidden" name="postId" value={postId} />
      <button type="submit" disabled={isPending}>
        {isPending ? 'Saving…' : `${state.data ?? initialLikes} Likes`}
      </button>
      {fieldErrors?.postId && <p role="alert">{fieldErrors.postId[0]}</p>}
      {state.error && !fieldErrors && <p role="alert">{state.error.message}</p>}
    </form>
  );
}
```

## Container API Import (Astro 7)

Importing `getContainerRenderer` from `@astrojs/react` root is deprecated in Astro 7.0. Use the dedicated subpath:

```ts
import { getContainerRenderer } from '@astrojs/react/container-renderer';
```
