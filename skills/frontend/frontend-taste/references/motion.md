# Motion Vocabulary

Motion is not decoration. It's a communication channel that signals state, hierarchy, and quality.

---

## Core Principles

1. **One choreographed moment beats fifty micro-interactions.** A well-designed page-load reveal is more delightful than scattered hover effects.
2. **Motion confirms state changes.** Entrances, exits, success, error. If nothing changed, don't animate.
3. **Exponential easing wins.** Real objects decelerate smoothly. Linear and ease-in-out feel mechanical.
4. **GPU only.** Animate `transform` and `opacity`. Nothing else.
5. **Respect `prefers-reduced-motion`.** Disable parallax, autoplay, decorative motion. Keep essential state-change feedback.

---

## Easing Cheatsheet

Use these. Avoid the others.

| Name | cubic-bezier | When |
|---|---|---|
| `ease-out-quart` | `cubic-bezier(0.25, 1, 0.5, 1)` | Default for entrances and hover. |
| `ease-out-quint` | `cubic-bezier(0.22, 1, 0.36, 1)` | Slower deceleration, premium feel. |
| `ease-out-expo` | `cubic-bezier(0.16, 1, 0.3, 1)` | Most dramatic. Use sparingly. |
| `ease-in-out-circ` | `cubic-bezier(0.85, 0, 0.15, 1)` | Two-stage transitions (modal in then settle). |

### Banned

- `linear` (unless it's a continuous loop like a spinner or marquee).
- `ease-in-out` (the default, feels mechanical).
- `bounce` and `elastic` springs (dated, tacky). Use spring physics with damping >= 0.7 if you need spring feel.

---

## Durations

- **Hover / focus feedback:** 120-200ms.
- **Small UI transitions** (button state, tab change): 200-300ms.
- **Section entrances:** 600-900ms (let the easing do the work).
- **Page transitions:** 400-600ms.
- **Hero reveals:** up to 1200ms if cinematic.

Rule of thumb: if it feels slow on first try, it's probably right. If it feels fast, it's too fast.

---

## The Page-Load Reveal

This is the single most impactful motion you can add. One well-orchestrated reveal sets the tone for the entire site.

### Pattern

```
1. Background substrate fades in (200ms).
2. Hero typography reveals (split by line or word, staggered 40-60ms each, 800ms each).
3. Hero supporting element (image, video, illustration) fades + slides up (600ms, delayed 200ms after type).
4. Navigation fades in (300ms, delayed 400ms).
5. Below-fold elements use IntersectionObserver to reveal as user scrolls.
```

Stagger settings:
- 40ms between items for tight groups (nav links, button rows).
- 80-120ms for major elements (headline, subheading, CTA).
- Never more than 150ms — it starts feeling slow.

---

## GSAP Paradigms (use only when motion is the point)

Reach for GSAP when you need:
- ScrollTrigger pinning (a section that stays put while content moves)
- Horizontal scroll inside a vertical page
- Scrubbed timeline (motion tied to scroll position, not time)
- Complex sequencing across many elements
- SplitText character-by-character reveals

If it's a fade-in or a hover, plain CSS is better. Don't load GSAP for that.

### ScrollTrigger Pin
```js
gsap.timeline({
  scrollTrigger: {
    trigger: '.section',
    start: 'top top',
    end: '+=2000',
    pin: true,
    scrub: 1,
  }
})
.from('.headline', { yPercent: 50, opacity: 0 })
.from('.subhead', { yPercent: 30, opacity: 0 }, '<0.2')
```

### Horizontal Scroll
A vertical page where one section scrolls horizontally. Used sparingly, max once per page.

### SplitText Reveal
Letter or word-by-letter reveal. Most powerful on serif display headings in Editorial Luxury.

---

## Hover States

- Buttons: subtle scale (`1.0` to `1.02`), color shift, or shadow lift. Pick one, not all three.
- Cards: slight elevation (`translateY(-2px)`) and shadow intensify. 200ms ease-out-quart.
- Images: subtle zoom (`scale(1.04)`) inside a `overflow-hidden` container. Slow (800ms).
- Links: animated underline (left-to-right wipe via `transform: scaleX()` on a `::after` pseudo).

---

## Cursor Effects (use sparingly)

If the brand calls for it (luxury, agency, editorial):
- Custom cursor that grows on interactive elements
- Magnetic buttons (cursor pulls toward interactive elements within 60-80px)
- Subtle radial gradient that follows cursor (Ethereal Glass archetype only)

Never combine all three. Pick one signature cursor moment per site, max.

---

## Height Animations Without Layout Thrash

```css
.collapsible {
  display: grid;
  grid-template-rows: 0fr;
  transition: grid-template-rows 300ms cubic-bezier(0.22, 1, 0.36, 1);
}
.collapsible.open {
  grid-template-rows: 1fr;
}
.collapsible > * {
  min-height: 0; /* critical */
  overflow: hidden;
}
```

This animates height correctly without breaking content flow or causing jank.

---

## View Transitions API

Modern, simple, and getting better browser support.

```css
::view-transition-old(root),
::view-transition-new(root) {
  animation-duration: 400ms;
  animation-timing-function: cubic-bezier(0.22, 1, 0.36, 1);
}
```

For Next.js, see the `next-view-transitions` package or use the native API directly when supported.

---

## Reduced Motion

```css
@media (prefers-reduced-motion: reduce) {
  *,
  *::before,
  *::after {
    animation-duration: 0.01ms !important;
    animation-iteration-count: 1 !important;
    transition-duration: 0.01ms !important;
    scroll-behavior: auto !important;
  }
}
```

For GSAP:
```js
const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches
if (reducedMotion) {
  gsap.globalTimeline.timeScale(10) // effectively instant
}
```

Always test with the OS setting enabled.
