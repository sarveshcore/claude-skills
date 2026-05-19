# Archetype Library

Six archetypes. Pick one per project. Do not blend. Each archetype is a contract: font, color, spacing, shadow, motion all defined.

---

## 1. Editorial Luxury

**Best for:** real estate, lifestyle, agency portfolios, hospitality, art / photography, premium DTC.

**Substrate:** warm cream `oklch(0.98 0.012 80)` or `#FDFBF7`. Optional muted sage, deep espresso, or warm taupe variants.

**Typography:**
- Display: PP Editorial New, Instrument Serif, Newsreader, Lyon Display. Variable weight. Tight tracking (`-0.03em` to `-0.05em`). Line-height `1.0` to `1.05` on display sizes.
- Body: Geist, Switzer, or a soft humanist sans (NOT Inter). Line-height `1.55` to `1.7`.
- Numbers: tabular-nums for any data display.

**Color accents:** muted sage, espresso, dusty rose, warm gold. Never neon. Never gradient.

**Texture:** subtle CSS noise / film grain overlay at `opacity: 0.03`. Apply as a fixed-position layer.

**Shadow:** practically none. If present: `0 1px 2px rgba(60, 40, 20, 0.04)`.

**Spacing rhythm:** generous, magazine-like. Section padding `py-32 md:py-48`. Wide gutters. Asymmetric grid (e.g., 7-col text, 5-col image).

**Motion:** restrained. Slow fade-ups with long durations (`800ms`+) and ease-out-expo. Letter-by-letter reveals for hero serif.

**Layout signature:** asymmetric editorial grid. Wide max-width (`max-w-[1600px]`). Generous left margin on text. Sometimes single-column long-form.

---

## 2. Ethereal Glass

**Best for:** SaaS, AI products, developer tools, fintech, infrastructure dashboards.

**Substrate:** OLED black `#050505` or `oklch(0.08 0.01 280)`. Optional very dark indigo or charcoal variants.

**Typography:**
- Display: Geist, Satoshi, Aeonik, Söhne. Wide tracking on caps (`+0.04em`). Tight on display (`-0.02em`).
- Body: Geist or Inter Tight. (Note: this is the only archetype where a tight modern grotesk close to Inter is acceptable, but prefer Geist.)
- Mono: Geist Mono, JetBrains Mono.

**Color accents:** ONE accent only (emerald, violet, or amber). Never multiple. Background radial mesh gradients (subtle purple/emerald orbs at low opacity, blurred).

**Glass surfaces:** Vantablack cards `bg-white/[0.03]` with `backdrop-blur-2xl` and `border-white/10` hairlines. Use sparingly, not on every container.

**Shadow:** ambient glow from the accent color, low opacity, large blur. e.g. `0 0 80px -20px rgba(16, 185, 129, 0.3)`.

**Spacing rhythm:** tight in cards, expansive between sections. Dense data grids ok.

**Motion:** smooth, technical. ScrollTrigger pinning, scrubbed timelines. Glow pulses on hover. Cursor-followed light.

**Layout signature:** asymmetric bento grids with cards of varying span (`col-span-8 row-span-2` next to stacked `col-span-4`). Floating navbar pill, not edge-to-edge.

---

## 3. Soft Structuralism

**Best for:** consumer apps, health, fitness, productivity, portfolio sites, design tools.

**Substrate:** silver-grey `#F5F5F4` or off-white `#FAFAF9`. Sometimes pure light mode.

**Typography:**
- Display: Cabinet Grotesk, Söhne, Aeonik, Outfit. Heavy weights (700-900). Massive scale.
- Body: Outfit, Satoshi, Geist. Medium weight (500) for visual confidence.

**Color accents:** soft pastels (sage, peach, butter, sky) used as backgrounds for cards or callouts. Never neon. Black or near-black for primary text.

**Shadow:** ultra-diffuse, large blur, low opacity. e.g. `0 24px 48px -16px rgba(0, 0, 0, 0.06)`. Cards float.

**Spacing rhythm:** airy. Lots of whitespace. Round corners (12-20px), never `rounded-full` on cards.

**Motion:** gentle springs, soft fades, scale on hover (1.0 to 1.02). Avoid bounces.

**Layout signature:** floating cards on light background. Asymmetric bento with rounded corners. Massive headings paired with small confident captions.

---

## 4. Industrial Telemetry

**Best for:** data-heavy dashboards, observability tools, dev infra, defense, trading interfaces, anything that needs to feel like declassified blueprints.

**Substrate:** deep terminal black `#0A0A0A` or warm CRT `#0C0E0C`. Dark mode only.

**Typography:**
- Display + body: monospace. Geist Mono, JetBrains Mono, IBM Plex Mono, Berkeley Mono.
- Occasional heavy sans for section breaks: Monument Extended, Archivo Black.

**Color accents:** phosphor green `#7BE07B`, alert amber `#FFB020`, alert red `#FF3B30`. Used like terminal output, not decoration.

**Texture:** scanline overlay (`repeating-linear-gradient` at 2px), CRT phosphor glow on text, optional bitmap dithering.

**Shadow:** none. Use borders and dividing lines.

**Spacing rhythm:** dense, tabular. Visible grid lines. ASCII brackets `[ ]` `< >` as framing devices around key data.

**Motion:** type-in cursor blink, scanline drift, no decorative motion. Data updates flash briefly.

**Layout signature:** tabular data dominance, rigid grid with visible dividers, oversized monospace numerals bleeding to viewport edges, crosshair targeting elements.

---

## 5. Swiss Brutalist

**Best for:** editorial sites, news, agencies, fashion, art galleries, manifesto-style brands.

**Substrate:** newsprint off-white `#F4F2EE` or pure paper white. Sometimes inverted (black substrate, white type).

**Typography:**
- Display: Neue Haas Grotesk Black, Inter Black, Archivo Black, Monument Extended. Massive scale with `clamp(4rem, 10vw, 15rem)`. Negative tracking on display.
- Body: Helvetica Neue (acceptable here for authenticity), Neue Haas, Söhne.

**Color accents:** primary red `#E63946` or `#D62828` as the ONLY accent. Used for alerts, key numerals, and structural emphasis.

**Shadow:** none. Use solid offsets if any depth is needed (Memphis-style hard shadows, no blur).

**Spacing rhythm:** rigid 12-col grid with visible dividers. Asymmetric oversized text bleeding to edges. Dense type blocks contrasted with massive negative space.

**Motion:** minimal. Text reveals, structural slide-ins. Never decorative.

**Layout signature:** viewport-bleeding numerals, visible grid lines, dense print-style content blocks, oversized single-character or numeral hero.

---

## 6. Minimalist Editorial

**Best for:** document-style apps (Notion, Linear adjacent), knowledge tools, writing apps, premium SaaS marketing.

**Substrate:** warm monochrome. `#FAFAF7` or `#F7F6F3`. Body text `#2F3437` (never pure black).

**Typography:**
- Display: Instrument Serif, PP Editorial New (for personality) OR Geist / SF Pro Display (for sterile precision). Pick one and stay consistent.
- Body: SF Pro Display, Geist, Switzer.
- Mono: SF Mono, Geist Mono for code, keystrokes, meta-data.

**Color accents:** muted pastels (sage, blush, butter) ONLY as background washes for callout cards. Text accents in muted gray `#787774`.

**Shadow:** essentially none. `0 1px 2px rgba(0,0,0,0.03)` max.

**Spacing rhythm:** generous macro-whitespace. Bento grids with thin hairline dividers. Flat, never raised cards.

**Motion:** subtle. Fade-ups, hover state-changes. Nothing decorative.

**Layout signature:** flat bento grids, hairline dividers, document-style typography, mixed serif headings + sans body for editorial feel.

---

## How to choose

Quick decision tree:

- **Sells a physical or lifestyle product?** Editorial Luxury.
- **AI / SaaS / dev tool?** Ethereal Glass (or Soft Structuralism if the product is consumer-friendly).
- **Health, fitness, portfolio, design tool?** Soft Structuralism.
- **Dashboard with heavy data?** Industrial Telemetry.
- **Editorial / agency / manifesto / fashion?** Swiss Brutalist.
- **Document-style app / writing tool / knowledge product?** Minimalist Editorial.

If two fit, pick the one closer to the brand's emotional truth, not the trendier one.
