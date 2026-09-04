# Redesign Mode

For when the codebase already exists. Do not rewrite from scratch. Audit, diagnose, then surgically upgrade.

---

## Step 1. Scan

Read the codebase before proposing changes. Identify:

- **Framework:** Next.js, Remix, Vite + React, Astro, vanilla?
- **Styling:** Tailwind (which version?), CSS Modules, styled-components, vanilla CSS, CSS-in-JS lib?
- **Component library:** Radix, shadcn, Material UI, Mantine, custom?
- **Existing tokens:** Is there a design system? CSS variables? Tailwind config theme?
- **Routing:** App Router, Pages Router, file-based, code-based?
- **Build tool:** Webpack, Vite, Turbopack, Rspack?

Adapt your upgrades to the existing stack. Don't suggest Tailwind v4 syntax for a v3 project, or shadcn components for a Material UI codebase.

---

## Step 2. Diagnose (the slop audit)

Walk the site and list every weak point. Use this checklist:

### Typography
- [ ] System fonts or Inter everywhere?
- [ ] Display sizes lack presence (too small, not tight enough tracking)?
- [ ] Body text wider than 65 characters?
- [ ] Only Regular and Bold weights used?
- [ ] Numbers in proportional font where tabular would be better?
- [ ] All-caps subheaders feeling stale?
- [ ] Orphaned words on final lines?

### Color
- [ ] Pure black or pure white anywhere?
- [ ] Gray text on colored backgrounds?
- [ ] Generic Tailwind palette untouched (gray-500, blue-500 everywhere)?
- [ ] Gradient text on headings?
- [ ] Cyan-on-dark or purple-to-blue gradient backgrounds?

### Layout
- [ ] Card-in-card-in-card?
- [ ] Identical card grids (same size, icon + heading + text, repeated)?
- [ ] The hero metric template?
- [ ] Everything centered?
- [ ] Same padding / margin everywhere?
- [ ] No asymmetry, no rhythm?

### Visual Details
- [ ] `shadow-md` used reflexively?
- [ ] Glassmorphism for no reason?
- [ ] Rounded rectangles with generic drop shadows?
- [ ] Sparklines as decoration with no data?
- [ ] Big icon-with-rounded-corners above every heading?

### Motion
- [ ] No motion at all (static)?
- [ ] Bounce or elastic easing?
- [ ] Layout properties being animated?
- [ ] No `prefers-reduced-motion` support?
- [ ] Decorative hover effects on non-interactive elements?

### States
- [ ] No empty states (just "No data")?
- [ ] Generic spinners everywhere?
- [ ] Error states say "Something went wrong"?
- [ ] No first-use vs filtered-zero distinction?

### Mobile
- [ ] Functionality hidden on mobile?
- [ ] Tap targets below 44px?
- [ ] `h-screen` (causes iOS Safari issues)?
- [ ] Horizontal scroll at 375px?

Write the findings as a numbered list. Each finding gets a severity (critical / important / nice-to-have).

---

## Step 3. Lock the archetype

The codebase has an existing aesthetic. Three options:

1. **Sharpen the existing direction.** Identify which archetype it's gesturing at and commit harder.
2. **Pivot to a new archetype.** Only if the user wants a real overhaul and is okay with the larger scope.
3. **Add a layer the codebase lacks** (e.g., site has bones but no motion, no character).

Confirm the direction with the user before touching code. A redesign without a locked archetype produces a hybrid that's worse than the original.

---

## Step 4. Upgrade in surgical passes

Do NOT do all the changes in one commit. Work in passes so each is reviewable:

### Pass 1. Typography
Swap fonts, fix tracking, add weight variety, set up `text-wrap: balance`. This alone often makes a site look 2x better.

### Pass 2. Color
Tint neutrals, replace pure black/white, fix gray-on-color, introduce a real accent strategy. Use `oklch()` if the project supports it.

### Pass 3. Spacing rhythm
Vary padding, introduce asymmetry, flatten nested cards, fix gutter consistency.

### Pass 4. Shadows and surfaces
Replace `shadow-md` defaults with archetype-specific shadows or remove entirely. Flatten card-on-card.

### Pass 5. Motion layer
Add a page-load reveal. Add hover states with proper easing. Add scroll-triggered reveals for below-fold sections.

### Pass 6. States
Build out the missing empty / loading / error states. This is where most existing sites fail.

### Pass 7. Mobile sweep
Open at 375px and fix everything that breaks.

---

## Step 5. Verify with the AI Slop Test

After all passes, ask the question:

> "Would a designer believe an AI built this?"

If yes, identify what's still tellling on the work and run one more targeted pass.

---

## What NOT to do

- **Don't rewrite the framework.** If they're on Tailwind v3, stay on v3. If they're on CSS Modules, stay on CSS Modules.
- **Don't introduce a new component library** unless they explicitly want one.
- **Don't change routing, data fetching, or state management** unless it's blocking the design goal.
- **Don't refactor adjacent code** that isn't part of the redesign. Stay scoped.
- **Don't commit until each pass is reviewed.** Smaller commits = easier to roll back.

---

## When the existing design is fine

Sometimes the existing design is genuinely good and just needs polish. In that case, skip to `polish.md` and run the six sweeps. A redesign request doesn't always mean "redesign from scratch" — sometimes it means "make the existing work feel finished."
