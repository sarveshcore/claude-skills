# Engineering Guardrails

Production-grade rules. Violations break apps in real users' hands.

---

## Dependency Verification (MANDATORY)

Before importing ANY third-party library, check `package.json`. Common offenders:
- `framer-motion`, `motion`
- `gsap`, `@gsap/react`
- `lucide-react`, `@phosphor-icons/react`, `react-icons`
- `zustand`, `jotai`, `valtio`
- `@radix-ui/*`
- `clsx`, `tailwind-merge`, `cva`

If missing, output the install command **before** the code:
```bash
pnpm add framer-motion
```

Never assume. Never invent. Never import phantom packages.

---

## Framework

- React 18+ or Next.js 14+ (App Router).
- Default to **Server Components (RSC)**.
- Move to `'use client'` **only** for: state (`useState`, `useReducer`), effects (`useEffect`), event handlers, browser APIs, third-party libs that need client.

### RSC Safety
- Global state (Zustand, Jotai, Context) works **only** in Client Components.
- In Next.js, wrap providers in a dedicated `"use client"` boundary component.
- Server Components can render Client Components; the reverse only via props/children.

### Interactivity Isolation
- If a section needs motion or interaction, **extract it** as a leaf `'use client'` component.
- The parent layout stays a Server Component.
- This keeps the JS bundle small and the page fast.

---

## State Management

- **Local UI state:** `useState` / `useReducer`. Default choice.
- **Cross-component shared state:** lift state up, or use React Context for low-frequency updates.
- **Global state:** Zustand for non-trivial apps. Avoid Redux unless legacy.
- **Server state:** TanStack Query, SWR, or RSC + server actions.
- **URL state:** put filters, pagination, modal-open in the URL via `searchParams`. Survives reload, sharable, no extra lib needed.

---

## Styling Policy

### Tailwind Version Lock (CRITICAL)
- **Check `package.json` first.** Look at the `tailwindcss` version.
- v3 syntax: `bg-blue-500`, classic config in `tailwind.config.js`.
- v4 syntax: `@theme` in CSS, `@import "tailwindcss"`, `oklch()` natively.
- **Never mix versions.** v4 syntax in a v3 project breaks builds silently.

### v4 PostCSS Setup
```js
// postcss.config.js (v4)
export default {
  plugins: {
    '@tailwindcss/postcss': {},
  },
}
```
**Do NOT** use `tailwindcss: {}` in v4. That's v3 syntax.

### When to leave Tailwind
- Complex keyframes -> `@keyframes` in a CSS file or `tailwindcss-animate`.
- Container queries with named containers -> raw CSS.
- View transitions API -> raw CSS.
- Anything with `:has()` or modern selectors not in your Tailwind version.

---

## Color (modern)

Use modern CSS color functions:
- `oklch()` for perceptually uniform palettes (lightness stays consistent across hues).
- `color-mix()` for token-derived variants without bloating tokens.
- `light-dark()` for automatic light/dark mode values without media queries.

```css
:root {
  --brand: oklch(0.65 0.18 250);
  --brand-soft: color-mix(in oklch, var(--brand), white 80%);
  --bg: light-dark(oklch(0.99 0.005 80), oklch(0.12 0.015 280));
}
```

**Tint your neutrals.** Pure gray on a brand site is dead. Mix your neutrals toward the brand hue at 2-5% saturation.

**Never use pure black or pure white.** They don't appear in nature. Always tint.

---

## Viewport Stability (CRITICAL)

- **Never** use `h-screen` for full-height hero sections. iOS Safari's URL bar eats your layout.
- **Always** use `min-h-[100dvh]` (or `100svh` / `100lvh` for precision).
- For modals and overlays, use `dvh` for height that respects keyboards on mobile.

---

## Anti-Emoji Policy (CRITICAL)

**Never use emojis.** Not in code, markup, alt text, button labels, headings, or content. They look unprofessional and break across fonts.

Replacements:
- Status icons -> Phosphor / Remix Line SVG.
- Decorative icons -> custom SVG primitives (a 1-line stroke is often enough).
- Reactions or emoji UIs (intentional) -> Twemoji or Apple emoji set rendered as IMG, not Unicode.

---

## Responsive

- **Mobile-first.** Design 375px first, scale up.
- Use **container queries** (`@container`) for component-level responsiveness.
- Standard breakpoints: `sm` (640px), `md` (768px), `lg` (1024px), `xl` (1280px).
- Contain page layouts: `max-w-[1400px] mx-auto` or `max-w-7xl`.
- **Never** hide critical functionality on mobile. Adapt, don't amputate.

---

## Forms

- Always associate `<label>` with `<input>` (via `htmlFor` and `id`).
- Inline validation only **after** the user has interacted with the field (not on first focus).
- Show inline errors below the field, never via alert/toast for field-level issues.
- Use native HTML5 validation as the floor, JS validation as the ceiling.
- Submit buttons: disabled when invalid OR show all errors on submit attempt (pick one pattern per app).

---

## Loading States

- **Skeletons** for known-shape content (cards, tables, lists). Match the layout, not generic gray boxes.
- **Spinners** for unknown-duration single actions (button submitting, file uploading).
- **Optimistic UI** for predictable mutations (likes, toggles, sorts). Roll back on error.
- **Suspense boundaries** at meaningful chunks, not the page root.

---

## Empty / Error / Edge States

Every list, table, fetch, and form must have:
1. **Loading** state.
2. **Empty** state (first-use, teach what to do next).
3. **Error** state (specific, actionable, never "Something went wrong").
4. **Full** state (the happy path).

Skip any of these and the app feels half-built.

---

## Accessibility (non-negotiable)

- Color contrast: 4.5:1 for body text, 3:1 for large text and UI elements.
- Focus rings: always visible. If you remove the default, replace it with something **better**, not nothing.
- Keyboard: every interactive surface must be reachable and operable via keyboard.
- ARIA: only when semantic HTML can't express the intent. Prefer `<button>`, `<nav>`, `<dialog>`.
- `prefers-reduced-motion`: respect it. Disable parallax, autoplay, decorative motion.
- `prefers-color-scheme`: respect it unless the brand demands one mode.

---

## Performance Floor

- **Largest Contentful Paint** under 2.5s on 4G.
- **Cumulative Layout Shift** under 0.1.
- **First Input Delay** under 100ms.
- Use `next/image` (or equivalent) for all images. Never raw `<img>` without `width`/`height`.
- Lazy-load below-the-fold images.
- Defer or async third-party scripts. Analytics last, not first.
- Self-host fonts when possible. `font-display: swap` always.

---

## Don't Animate Layout

- **Never** animate `width`, `height`, `padding`, `margin`, `top`, `left`. They trigger layout reflows.
- **Always** animate `transform` and `opacity`. They're GPU-accelerated.
- For height transitions, use `grid-template-rows` from `0fr` to `1fr` on the parent and `min-height: 0` on the child.

---

## TypeScript

- Strict mode on. `noUncheckedIndexedAccess: true` if you can stomach it.
- Avoid `any`. Use `unknown` and narrow.
- Use discriminated unions for state machines (`{ status: 'loading' } | { status: 'success', data: T }`).
- Component props: `interface Props` is fine, `type Props =` is also fine. Pick one per codebase.
