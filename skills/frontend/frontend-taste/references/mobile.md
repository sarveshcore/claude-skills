# Mobile Specifics

Mobile is not a smaller desktop. It's a different medium with different ergonomics, constraints, and conventions.

---

## Native vs Web

This skill covers both:

- **Mobile web** (responsive sites at 375px-414px viewports): see the engineering and polish docs, plus the mobile-specific rules below.
- **Native mobile screens** (iOS / Android app concepts, React Native, Expo): see the screen design section below.

---

## Phone Mockup Framing (for image-gen of app screens)

When generating mobile app screen images, place screens inside a subtle premium phone mockup by default:

- **iPhone frame** for iOS-focused or premium consumer apps.
- **Pixel frame** for Android-focused or material-design apps.
- **Frameless / floating screen** for app store hero shots or marketing comps.

Rules:
- The phone frame should be visible but never dominate the composition.
- App content stays the focus. Frame is a subtle anchor, not a billboard.
- One screen per image. Never compress 3 screens side-by-side into one frame.
- For multi-screen flows, generate one image per screen and announce them as "Screen 1 of 5: Onboarding".

---

## Tap Targets

- Minimum 44x44 logical points (Apple Human Interface Guidelines).
- Minimum 48x48dp (Material Design).
- Padding counts toward the target. A 24px icon inside 48px padding is a valid target.
- Spacing between adjacent targets: minimum 8px to prevent mis-taps.

---

## Thumb Zones

Reachable areas on a one-handed grip:

- **Easy zone:** lower third of the screen, around the natural thumb arc.
- **Stretch zone:** middle third, requires slight thumb extension.
- **Hard zone:** top third, especially top corners — requires grip shift or two hands.

Implications:
- **Primary actions** (CTA, submit, send): lower third or bottom bar.
- **Navigation:** persistent bottom tab bar beats hamburger for frequent use.
- **Top bar:** read-only or low-frequency actions (back, settings, profile).
- **Top corners** (especially top-right on right-handed users): the hardest spot. Don't put critical actions there.

---

## Safe Areas

iOS notches, dynamic islands, home indicators eat into the screen. Android nav bars and rounded corners do too.

- Use `env(safe-area-inset-*)` in CSS:
  ```css
  padding-top: max(1rem, env(safe-area-inset-top));
  padding-bottom: max(1rem, env(safe-area-inset-bottom));
  ```
- For React Native, use `SafeAreaView` from `react-native-safe-area-context`.
- Test in Simulator with notched and non-notched devices.

---

## iOS Conventions

- **Navigation:** large titles that shrink on scroll. Use `<title>` + `<navigationTitle>` pattern.
- **Tabs:** bottom tab bar, max 5 items. Center primary action if it's a CTA.
- **Modals:** sheets (slide up from bottom) for most flows, full-screen for immersive tasks.
- **Back gesture:** swipe from left edge. Don't put critical actions in that 20px zone.
- **Haptics:** light feedback on tap, medium on success, error on failure. Use `UIImpactFeedbackGenerator`.

---

## Android Conventions

- **Navigation:** Material You bottom nav or rail (for tablets). Floating Action Button (FAB) for the primary action.
- **App bar:** top, can collapse on scroll.
- **Back gesture:** swipe from right edge (the system handles it, don't intercept).
- **Snackbars:** Material's preferred toast pattern. Bottom of screen, dismissible.
- **Color:** Material You dynamic colors derived from wallpaper. Respect or override deliberately.

---

## Typography on Mobile

- Body text minimum 16px (iOS) or 14sp (Android). Smaller looks unprofessional and fails accessibility.
- Line-height 1.4-1.6 (slightly tighter than web because screen is closer to face).
- Display sizes shouldn't go larger than ~48px on phone. Larger is web-only.
- Use Dynamic Type on iOS (`UIFont.preferredFont(forTextStyle:)`) for accessibility scaling.
- Use scaled SP (scale-independent pixels) on Android for the same reason.

---

## Color on Mobile

- OLED displays render true black. **Use it for dark mode** (`#000` is acceptable as a hex source here, then tint slightly to `oklch(0.05 0.005 280)` for warmth).
- Battery savings on OLED for dark mode are real. Default to dark mode if the brand supports it.
- Test outdoor visibility — high contrast wins in sunlight.

---

## Motion on Mobile

- Page transitions: 250-350ms. Faster than web because users expect responsiveness.
- Avoid parallax on mobile — it can trigger motion sickness and tanks battery.
- Hero animations should respect `prefers-reduced-motion` aggressively.
- Use the OS-native animation system when possible (`UIViewPropertyAnimator`, `Animated` in React Native).
- Spring physics feel more native than easing curves on mobile.

---

## Forms on Mobile

- **`inputmode`** attribute: `numeric`, `tel`, `email`, `decimal` — triggers the right keyboard.
- **`autocomplete`** attribute: `name`, `email`, `tel`, `street-address`, `cc-number` — enables autofill.
- **`enterkeyhint`**: `done`, `next`, `search`, `send` — labels the return key correctly.
- **Avoid placeholder-only labels.** They disappear on type and break accessibility. Use floating labels or labels above the field.
- **Avoid select dropdowns** on mobile when there are <10 options. Use a sheet picker or chips instead.
- **One field per screen** for complex forms (signup, onboarding). Better completion rates.

---

## Image-Generation Rules for Mobile Screens

When using `imagegen-frontend-mobile` (or generating mobile references directly):

- Phone frame visible but subtle (do not crop content into the bezel).
- Screen aspect ratio matches device (~19.5:9 for modern iPhones).
- Use realistic content, not Lorem Ipsum or "Card Title" placeholders.
- Show real navigation patterns (bottom tab bar visible, status bar with time / battery).
- Pick consistent device chrome across all screens in a flow.
- Light or dark mode should be consistent per flow (don't mix mid-flow unless that's the point).
- One screen per image. Multi-screen flows = multiple images.

---

## Mobile Web vs Native: Quick Decision

| Need | Choose |
|---|---|
| One codebase, broad reach, content-heavy | Mobile web (PWA optional) |
| App store distribution, push notifications, deep OS integration | Native (Swift / Kotlin) or React Native / Expo |
| Tight deadline, web team only | Mobile web with native-feeling interactions |
| Offline-first, hardware access (camera, GPS, accelerometer) | Native or capable PWA |

For most consumer-facing products, start mobile web and only build native when there's a clear reason.
