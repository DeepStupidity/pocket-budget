# Pocket Budget — Design System (`DESIGN.md`)

## 1. Visual Identity & Aesthetic Direction
**Quiet Luxury Emerald & Porcelain** — A calm, trustworthy, tactile personal finance aesthetic built on Material 3 ergonomics. Surfaces breathe with warm porcelain light mode and deep obsidian-slate dark mode, anchored by a deep emerald-teal accent with subtle radial luminous glow behind hero focal cards.

## 2. Color Tokens

### Light Mode (Porcelain)
- **Background / Canvas:** `#F8FAF9`
- **Elevated Surface / Card:** `#FFFFFF`
- **Subtle Tinted Surface:** `#EFF5F3`
- **Hairline Border (`outlineVariant`):** `#E2EAE7`
- **Primary Accent:** `#0F766E` (Deep Emerald Teal)
- **Primary Hover / Container:** `#CCFBF1` / `#0F766E`
- **Ambient Glow Accent:** `#14B8A6` at `16%–22%` radial opacity
- **Primary Text (`onSurface`):** `#0F1A18`
- **Muted Text (`onSurfaceVariant`):** `#526460`
- **Warning (≥ 80% Budget):** `#D97706` on `#FEF3C7` soft surface
- **Alert / Exceeded (≥ 100% Budget):** `#DC2626` on `#FEE2E2` soft surface

### Dark Mode (Obsidian Slate)
- **Background / Canvas:** `#0B1110`
- **Elevated Surface / Card:** `#131C1A`
- **Subtle Tinted Surface:** `#192623`
- **Hairline Border (`outlineVariant`):** `#22302C`
- **Primary Accent:** `#2DD4BF` (Luminous Mint-Teal)
- **Primary Container:** `#0D3D38` with `#99F6E4` foreground
- **Ambient Glow Accent:** `#2DD4BF` at `18%–26%` radial opacity
- **Primary Text (`onSurface`):** `#F1F5F4`
- **Muted Text (`onSurfaceVariant`):** `#93A6A1`
- **Warning (≥ 80% Budget):** `#FBBF24` on `#33250B` soft surface
- **Alert / Exceeded (≥ 100% Budget):** `#F87171` on `#351416` soft surface

### Category Palette (Harmonious, High Contrast)
- **Food:** `#0F766E` / `#2DD4BF`
- **Transport:** `#2563EB` / `#60A5FA`
- **Bills:** `#D97706` / `#FBBF24`
- **Shopping:** `#7C3AED` / `#A78BFA`
- **Health:** `#E11D48` / `#FB7185`
- **Other:** `#475569` / `#94A3B8`

## 3. Typography
- **Display & Headings:** Clean geometric sans (Material 3 `headlineLarge` / `titleLarge`), tight tracking (`-0.02em`) on monetary totals.
- **UI Body & Labels:** Clean sans-serif (`bodyMedium` 14sp, `labelMedium` 12sp).
- **Monetary & Numeric Values:** Mandatory tabular numerals (`FontFeature.tabularFigures()`) so animated totals and aligned amounts never jitter horizontally.

## 4. Spacing, Radii & Elevation
- **Spacing Scale:** Strict 4px/8px rhythm (`8`, `12`, `16`, `20`, `24`, `32`).
- **Radius Tokens (max 2 primary families):**
  - Hero cards & sheets: `24px` (`20px–24px`)
  - Standard cards, buttons & chips: `14px–16px`
- **Elevation:** Flat 1px hairline borders (`outlineVariant`) for everyday cards; refined layered radial glow + soft diffused shadow exclusively on hero cards and primary actions.

## 5. Motion & Morphing Standards
- **Welcoming Launch (~1.1s):** Branded Nano Banana emblem scale + fade reveal with a gentle breathing emerald glow pulse while offline DB and settings load, cross-fading smoothly into Onboarding or Home.
- **Number Morphing:** Whole-number `TweenAnimationBuilder<int>` transitions for monthly totals and chart totals (strictly integer math, zero `double` rounding).
- **State Morphing:** `AnimatedContainer` + `AnimatedSwitcher` for currency selection cards, category pills, month switching, and budget banner transitions (calm emerald -> warm amber ≥ 80% -> crimson ≥ 100%).
- **Tactile Press Feedback:** Subtle `0.985` scale + glow lift on interactive cards.

## 6. Negative Constraints
- No harsh neon cyberpunk purple/blue gradients.
- No cluttered rainbow badges, ads, login walls, or decorative stock widgets.
- Every icon and control maps to a real offline budgeting action.
