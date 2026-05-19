# Polish Sweeps

Even great builds die in the last 10%. Run these six sweeps before declaring done. Each is a separate pass through the codebase — do not interleave.

---

## Sweep 1. Typography

Walk every text element. Check:

- [ ] No Inter, Roboto, Arial, Open Sans, Helvetica (unless Swiss Brutalist).
- [ ] Display sizes use `clamp()` for fluid scaling.
- [ ] Negative letter-spacing on display sizes (`-0.02em` to `-0.05em`).
- [ ] Positive letter-spacing on small caps, labels, meta (`+0.04em` to `+0.08em`).
- [ ] Line-height `1.0` to `1.1` on display, `1.5` to `1.7` on body.
- [ ] Paragraph width ~65 characters max (`max-w-[65ch]`).
- [ ] `text-wrap: balance` on headings, `text-wrap: pretty` on paragraphs.
- [ ] At least 3 font weights in use (Regular 400, Medium 500, SemiBold 600 minimum).
- [ ] Tabular numerics on data (`font-variant-numeric: tabular-nums`).
- [ ] Body text never `#000`. Charcoal `#111` or warmer.
- [ ] No orphan words on final lines (single-word last line of a paragraph).

---

## Sweep 2. Spacing

Visual rhythm comes from varied spacing, not uniform padding everywhere.

- [ ] Section padding generous: `py-24 md:py-32 lg:py-48`.
- [ ] Fluid spacing where it matters: `clamp(2rem, 5vw, 6rem)`.
- [ ] Tight groupings (related items 4-8px apart) vs generous separations (unrelated 64-128px apart).
- [ ] No card-in-card-in-card. Flatten nested containers.
- [ ] Asymmetric grids where possible. Not everything is centered.
- [ ] Left-aligned text feels more designed than centered text — confirm centering is intentional, not default.
- [ ] Container max-width set on long-form content. Hero sections can go full-bleed.
- [ ] Gutter consistency across breakpoints.

---

## Sweep 3. Color

- [ ] All colors expressed in `oklch()` or pulled from a token system.
- [ ] Neutrals tinted toward brand hue (not pure gray).
- [ ] No gray text on colored backgrounds. Use a shade of the background color.
- [ ] No pure `#000` or `#fff`. Always tinted.
- [ ] Contrast ratios verified: 4.5:1 for body, 3:1 for large text and UI.
- [ ] One brand accent dominates. Secondary accents used sparingly.
- [ ] No gradient text on headings or metrics.
- [ ] No cyan-on-dark, purple-to-blue gradient backgrounds, or neon glow without purpose.
- [ ] Dark mode (if supported) is intentional, not a CSS variable swap.

---

## Sweep 4. Motion

- [ ] No `linear` or `ease-in-out` transitions (except spinners and loops).
- [ ] No `bounce` or `elastic` springs.
- [ ] No animating `width`, `height`, `padding`, `margin` (use `transform` / `opacity`).
- [ ] Height transitions use `grid-template-rows: 0fr -> 1fr`.
- [ ] Entrance choreography exists on page load (staggered reveal).
- [ ] Hover feedback on every interactive surface (buttons, cards, links).
- [ ] Focus rings visible and consistent across the app.
- [ ] `prefers-reduced-motion` respected (test with OS setting on).
- [ ] No autoplay video without mute + controls.

---

## Sweep 5. Empty, Loading, Error States

For every list, table, form, fetch:

- [ ] **Empty state** exists and teaches the next action (not just "No data").
- [ ] **Loading state** matches the layout (skeleton, not generic spinner) where shape is known.
- [ ] **Error state** is specific and actionable (not "Something went wrong").
- [ ] **First-use empty** different from **filtered-to-zero empty** (different copy).
- [ ] Form validation inline, after first interaction.
- [ ] Success states for mutations (toast, inline confirmation).
- [ ] 404 page intentional and on-brand.
- [ ] Offline state handled (if PWA / mobile-first).

---

## Sweep 6. Mobile

Open the site at 375px wide in Chrome DevTools. Then 414px. Then 768px.

- [ ] No horizontal scroll at 375px.
- [ ] Tap targets minimum 44x44px (Apple) or 48x48px (Material).
- [ ] Thumb zones honored — primary actions in the lower third of the screen.
- [ ] Navigation accessible (hamburger that actually works, or persistent bottom nav).
- [ ] Form inputs use correct `inputmode` and `autocomplete` attrs.
- [ ] No `h-screen` (use `min-h-[100dvh]`).
- [ ] Text remains legible (no shrink below 14px body, 12px meta).
- [ ] Images load progressively, not as a single blocking burst.
- [ ] Hover states have a touch-friendly alternative (active state, tap feedback).
- [ ] No critical functionality hidden on mobile.

---

## Final Cross-Check: The AI Slop Test

After all six sweeps, look at the finished work and ask:

> "Would a designer believe an AI made this?"

If yes, you're not done. Identify the tell (the font, the layout, the gradient, the shadow, the centered hero) and fix it.

Signs you passed:
- The work has a clear point of view, not "premium SaaS template".
- Someone asks how it was made, not which AI made it.
- One archetype is executed with discipline (no blending).
- The motion feels intentional, not added at the end.
- The empty states are as designed as the happy path.
