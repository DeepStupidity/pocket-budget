# Pocket Budget

**Private • Offline • Simple** — A calm, tactile, 100% offline personal expense and monthly budget tracker built with Flutter and Material 3. Designed around a **Quiet Luxury Emerald & Porcelain** visual system (`DESIGN.md`), Pocket Budget stores every transaction and preference locally on-device with exact whole-number integer accounting for **Iraqi Dinar (IQD)** and **US Dollar (USD)**.

---

## Overview & Features

- **100% Offline Local Storage**: Powered by SQLite (`sqflite`) for expenses and `SharedPreferences` for settings. No accounts, no login walls, no ads, and no network permissions required.
- **Exact IQD & USD Whole-Number Accounting**: Chosen once during onboarding with no automatic conversion:
  - **IQD (`Iraqi Dinar`)**: Stored as whole Iraqi dinars (`0` decimal digits, e.g., `25,000 IQD`).
  - **USD (`US Dollar`)**: Stored as whole US cents (`2` decimal digits, e.g., `$12.50` = `1250`).
- **Privacy Eye Toggle**: One tap on the header Privacy Eye button masks all monetary amounts across the Hero balance card, expense list, budget banner, category chart, and edit sheets with `••••`, persisted across restarts.
- **Monthly Budgets & Threshold Alerts**: Optional monthly spending limit evaluated with exact `BigInt` math. A morphing `BudgetBanner` transitions from calm emerald (`On Track`) to warm amber (`≥ 80%` warning) to crimson (`≥ 100%` exceeded), paired with threshold-crossing snackbars when logging or editing expenses.
- **Interactive Category Donut Chart**: Powered by `fl_chart`, featuring 6 curated categories (`Food`, `Transport`, `Bills`, `Shopping`, `Health`, `Other`), tap-to-inspect slices and breakdown cards, an animated center readout, and exact `BigInt`-rounded category percentages.
- **Month Switcher & Compact Calendar Picker**: Navigate historical months with `< Month Year >` directional transitions or tap the pill to open `CompactCalendarPicker` with **Day / Month / Year** views, a **Today / This Month** quick-jump chip, and future-date clamping.
- **Adaptive Phone, Split-Screen & Tablet Layouts**:
  - **Phone & Narrow Split-Screen (`width < 600dp`)**: Swipeable `PageView` synced to a floating stretching-pill `FloatingNavBar`, floating `+ Add` action button, and modal `BottomSheet` editors.
  - **Wide Split-Screen & Tablet (`width >= 600dp`)**: Material 3 `NavigationRail` (`extended: true` at `width >= 960dp`) with integrated `BrandEmblem` and `+ Add` CTA, `LayoutBuilder`-driven two-column layouts on Home, Chart, and Settings, and centered `Dialog` editors.
- **Nano Banana Brand & Empty-State Artwork**: Custom emerald-glass emblem (`app_emblem.jpg`), ambient hero glow texture (`ambient_glow.jpg`), bespoke empty-state illustrations (`empty_expenses.jpg`, `empty_chart.jpg`), and adaptive Android launcher icons (`ic_launcher.png` across `mdpi`–`xxxhdpi`).
- **Porcelain Light & Obsidian Dark Themes**: Full Material 3 `System` / `Light` / `Dark` appearance switcher driven by custom `PocketThemeTokens` (`ThemeExtension`), tabular numerals (`FontFeature.tabularFigures()`), and subtle haptic feedback.
- **Reduced Motion Support**: Honors `MediaQuery.maybeDisableAnimationsOf(context)` across the splash launch, Hero transitions, `AnimatedMoneyText`, `FloatingNavBar`, `BudgetBanner`, `MonthSwitcher`, `CompactCalendarPicker`, `StaggeredEntrance`, and screen transitions.

---

## Architecture & Folder Structure

Pocket Budget uses a clean layered architecture separating immutable domain models, repository interfaces, `ChangeNotifier` state controllers, theme tokens, and adaptive UI screens:

```text
├── android/app/src/main/res/
│   └── mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/
│       └── ic_launcher.png                 # Bespoke Pocket Budget Android launcher icons
├── assets/images/
│   ├── ambient_glow.jpg                    # Ambient radial texture for Splash & Hero GlowCard
│   ├── app_emblem.jpg                      # Nano Banana emerald-glass brand mark
│   ├── empty_chart.jpg                     # Empty-state illustration for ChartScreen
│   └── empty_expenses.jpg                  # Empty-state illustration for HomeScreen
├── lib/
│   ├── main.dart                           # App bootstrap: SharedPreferences + SQLite init
│   ├── app.dart                            # PocketBudgetApp root, splash routing & Hero host
│   ├── data/
│   │   ├── expense_repository.dart         # ExpenseRepository interface & SqliteExpenseRepository
│   │   └── settings_repository.dart        # SettingsRepository & SharedPreferencesSettingsRepository
│   ├── models/
│   │   ├── app_settings.dart               # AppCurrency (IQD/USD) & immutable AppSettings
│   │   ├── budget_status.dart              # BudgetLevel & exact BigInt BudgetSummary
│   │   ├── category_breakdown.dart         # Immutable CategoryBreakdownItem
│   │   ├── expense.dart                    # Immutable Expense model & SQLite row mapping
│   │   └── expense_category.dart           # 6 spending categories with Light/Dark palette tokens
│   ├── screens/
│   │   ├── splash_screen.dart              # Branded launch reveal & Hero source
│   │   ├── onboarding_screen.dart          # First-launch IQD/USD selection (maxWidth 480 on tablet)
│   │   ├── home_shell.dart                 # Adaptive Phone PageView/FloatingNavBar <-> Tablet NavigationRail
│   │   ├── home_screen.dart                # Hero balance card, BudgetBanner, expense list & empty state
│   │   ├── chart_screen.dart               # Interactive fl_chart donut + sorted category breakdown
│   │   ├── settings_screen.dart            # Monthly budget, locked currency, theme mode & privacy card
│   │   └── expense_form_sheet.dart         # Adaptive Dialog/BottomSheet for add, edit & delete
│   ├── state/
│   │   ├── expense_controller.dart         # Monthly filtering, BigInt breakdowns & optimistic delete/undo
│   │   └── settings_controller.dart        # Currency lock, budget, theme mode & Privacy Eye state
│   ├── theme/
│   │   └── app_theme.dart                  # Quiet Luxury Emerald & Porcelain themes + PocketThemeTokens
│   ├── utils/
│   │   └── formatters.dart                 # Integer MoneyFormatter (parse/validate/mask) & DateFormatter
│   └── widgets/
│       ├── animated_money_text.dart        # Whole-number IntTween transitions + tabular figures
│       ├── brand_emblem.dart               # Shared Hero-enabled emerald emblem with bounded decode cache
│       ├── budget_banner.dart              # Morphing budget status card (On Track / 80% / 100%)
│       ├── budget_editor_sheet.dart        # Adaptive Dialog/BottomSheet monthly budget editor
│       ├── compact_calendar_picker.dart    # Year / Month / Day jump picker with future clamping
│       ├── expense_tile.dart               # Flat hairline expense row with Dismissible swipe-to-delete
│       ├── floating_nav_bar.dart           # ValueListenable-driven stretching-pill bottom navigation
│       ├── glow_card.dart                  # Hero card with static radial glow & tactile press scale
│       ├── month_switcher.dart             # < Month Year > pill with directional slide/fade + calendar trigger
│       └── staggered_entrance.dart         # Reduced-motion-aware staggered card entrance
├── test/
│   ├── fakes/
│   │   ├── fake_expense_repository.dart    # In-memory ExpenseRepository for deterministic unit/widget tests
│   │   └── fake_settings_repository.dart   # In-memory SettingsRepository for deterministic unit/widget tests
│   ├── adaptive_layout_test.dart           # Phone/tablet/split-screen, Nano Banana empty states, resize & reduced-motion tests
│   ├── budget_status_test.dart             # Exact BigInt 80%/100% threshold & crossing unit tests
│   ├── category_breakdown_test.dart        # Exact BigInt category summation & percentage rounding tests
│   ├── expense_controller_test.dart        # Month switching, sorting, delete/undo & controller unit tests
│   ├── formatters_test.dart                # IQD/USD parsing, validation caps, 64-bit overflow & masking tests
│   ├── settings_controller_test.dart       # Currency lock, budget, theme & hideMoney persistence tests
│   ├── sqlite_expense_repository_test.dart # Real SQLite schema, index, CRUD & integer persistence tests
│   └── widget_test.dart                    # End-to-end UI, chart, calendar, Privacy Eye & theme widget tests
├── DESIGN.md                               # Quiet Luxury Emerald & Porcelain design specification
└── pubspec.yaml                            # Dependencies, SDK constraints & asset declarations
```

---

## Key Engineering Highlights

### 1. Strict `int` & `BigInt` Monetary Arithmetic
- **Zero floating-point storage or math**: Every expense (`Expense.amountMinor`) and budget (`AppSettings.monthlyBudgetMinor`) is stored in SQLite (`INTEGER`) and `SharedPreferences` (`int`) as whole minor units (dinars for IQD, cents for USD).
- **Safe input parsing & caps**: `MoneyFormatter` parses raw text via regex and integer splitting (`~/`, `%`) with explicit 64-bit signed integer overflow checks and per-currency caps (`maxExpenseMinor`, `maxBudgetMinor`).
- **Exact `BigInt` thresholds & percentages**: `BudgetSummary.evaluate` computes `80%` (`bigSpent * 100 >= bigBudget * 80`) and `100%` (`bigSpent >= bigBudget`) thresholds with `BigInt`, and `ExpenseController.categoryBreakdownForMonth` uses half-up `BigInt` division for integer category shares.
- **Zero horizontal digit jitter**: `AnimatedMoneyText` pairs `IntTween` with `FontFeature.tabularFigures()` so animated totals never shift horizontally mid-morph.

### 2. `ValueListenableBuilder` Zero-Rebuild Nav-Bar Isolation
- On phone and narrow split-screen viewports, `HomeShell` binds `PageController.page` to a `ValueNotifier<double>` (`_pagePosition`) passed directly into `FloatingNavBar`.
- `FloatingNavBar` wraps its track in a `RepaintBoundary` and listens via `ValueListenableBuilder<double>`, updating the asymmetric elastic pill stretch (`leadT = frac^0.58`, `trailT = frac^1.75`) and color interpolation per frame without triggering `HomeShell` or tab-page rebuilds during horizontal swipes.

### 3. Seamless `Hero` Brand Emblem Flight
- `BrandEmblem` shares a single `Hero` tag (`'pocket_budget_brand_emblem'`) with a `MaterialRectCenterArcTween` and pre-decoded shuttle image (`cacheWidth`/`cacheHeight` clamped to `96..384px`).
- `PocketBudgetApp` uses real `Navigator` route replacement so the emblem flies smoothly from `SplashScreen` (`108dp`) to `OnboardingScreen` (`82dp`) or directly into `HomeShell` (`40dp` header emblem on phone; `42dp` `NavigationRail.leading` emblem on tablet).

### 4. Testable Offline Repository Abstraction (`sqflite` + `sqflite_common_ffi`)
- `ExpenseRepository` and `SettingsRepository` decouple business state (`ExpenseController`, `SettingsController`) from storage engines.
- `SqliteExpenseRepository` creates `pocket_budget.db` with an indexed `date_ms` column (`idx_expenses_date_ms`), supports `DatabaseFactory` injection so the full SQLite schema and integer round-trips are verified against real SQLite via `sqflite_common_ffi`, and performs synchronous in-memory `Dismissible` removal with automatic rollback if persistence fails.

### 5. Responsive `NavigationRail` + `LayoutBuilder` Breakpoints
- **Shell breakpoint (`MediaQuery.sizeOf(context).width >= 600`)**: Switches seamlessly between `PageView` + `FloatingNavBar` (`< 600dp`) and a Material 3 `NavigationRail` (`>= 600dp`, compact `80dp` rail below `960dp` and `extended: true` at `>= 960dp`), syncing `PageController` creation/disposal across live window resizes without losing `_currentIndex`.
- **Two-column content breakpoints**: `HomeScreen`, `ChartScreen`, and `SettingsScreen` use `LayoutBuilder` on available content width (`constraints.maxWidth >= 510` inside the rail pane, with adaptive outer padding and column gaps) so wide split-screen (`600×700`), tablet portrait (`840×1024`), and tablet landscape (`1024×768`) render balanced two-column layouts while narrow split-screen (`500×700`) and phones (`390×844`, `320×480`) remain single-column.
- **Adaptive editors**: `showExpenseForm` and `showBudgetEditor` present modal `BottomSheet`s on phones and centered constrained `Dialog`s on tablets.

### 6. WCAG Contrast & 60/120fps Rendering Discipline
- **Verified Light & Dark contrast**: Porcelain Light and Obsidian Dark tokens enforce high-contrast foregrounds across `BudgetBanner` warning/exceeded surfaces, category badges, `ChartScreen` center readouts, `NavigationRail` pills, and `Dialog`/`BottomSheet` surfaces.
- **60/120fps frame hygiene**: Zero continuous animation tickers, zero `Opacity` saveLayers in animated subtrees, `RepaintBoundary` isolation around `GlowCard`, `FloatingNavBar`, and `PieChart`, explicit `cacheWidth` + `FilterQuality.low` on all raster assets, and flat `1px`-bordered `ExpenseTile` rows inside lazy `SliverList.builder` lists.

---

## Tech Stack

| Layer | Package / Tool | Version / Notes |
| --- | --- | --- |
| Framework | Flutter & Dart SDK | Dart `^3.14.4`, Material 3 (`material_ui: ^1.1.0`) |
| Local Database | `sqflite` & `path` | `sqflite: ^2.4.8`, `path: ^1.9.1` |
| Preferences | `shared_preferences` | `shared_preferences: ^2.5.6` |
| Charts | `fl_chart` | `fl_chart: ^1.3.2` |
| Formatting | `intl` | `intl: ^0.20.3` |
| Testing & Linting | `sqflite_common_ffi`, `flutter_lints` | `sqflite_common_ffi: ^2.4.8`, `flutter_lints: ^6.0.0` |
| Android Target | Gradle / Kotlin | `com.raman.pocket_budget`, Java 17 / Kotlin JVM 17 |

---

## Running, Testing & Building Locally

Ensure the [Flutter SDK](https://docs.flutter.dev/get-started/install) is installed and available on your `PATH`.

1. **Install dependencies**

   ```bash
   flutter pub get
   ```

2. **Run static analysis**

   ```bash
   flutter analyze
   ```

3. **Run the full unit, SQLite FFI, and widget test suite**

   ```bash
   flutter test
   ```

4. **Launch on a connected Android device or emulator**

   ```bash
   flutter run
   ```

5. **Build a release Android APK**

   ```bash
   flutter build apk --release
   ```
