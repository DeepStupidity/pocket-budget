<p align="center">
  <a href="https://deepstupidity.github.io/pocket-budget/#launch-film">
    <img src="docs/media/video_poster.jpg" alt="Play Pocket Budget 40s Launch Film" width="100%" />
  </a>
</p>

<h1 align="center">Pocket Budget</h1>

<p align="center">
  <strong>Private • Offline • Simple</strong><br/>
  A calm, tactile offline personal expense and monthly budget tracker for Android, built with Flutter and Material 3 — with no internet permission, no logins, and no ads.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Version-v1.1.0-0F766E?style=flat-square" alt="Version v1.1.0" />
  <img src="https://img.shields.io/badge/Flutter-3.50-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-3.14-0175C2?style=flat-square&logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Storage-Offline%20SQLite-134E4A?style=flat-square&logo=sqlite&logoColor=white" alt="Offline SQLite" />
  <img src="https://img.shields.io/badge/Tests-166%20Passing-16A34A?style=flat-square" alt="166 Tests Passing" />
</p>

<p align="center">
  <a href="https://deepstupidity.github.io/pocket-budget/"><strong>Watch Launch Film &amp; Portfolio Page</strong></a> •
  <a href="https://github.com/DeepStupidity/pocket-budget/releases/download/v1.1.0/PocketBudget-v1.1.0.apk"><strong>Download Android APK (v1.1.0)</strong></a> •
  <a href="https://github.com/DeepStupidity/pocket-budget/releases/tag/v1.1.0"><strong>Release Notes (v1.1.0)</strong></a> •
  <a href="#architecture--folder-structure"><strong>Architecture</strong></a>
</p>

<p align="center">
  <sub><strong>Updating?</strong> Install over the old app. Don't uninstall first.</sub>
</p>

---

## Visual Tour

<table>
  <tr>
    <td align="center" width="32%">
      <img src="docs/screenshots/pocket_budget_tour.gif" alt="Pocket Budget Animated Feature Tour" width="230" /><br/>
      <sub><strong>Interactive App Tour</strong><br/>Splash • Home • Privacy Eye • Calendar • Chart • Light Mode</sub>
    </td>
    <td valign="top">
      <h3>Why Pocket Budget?</h3>
      <p>
        Built as a clean, interview-ready Flutter portfolio project with no internet permission, no storage permission, zero login walls, and zero ads.
      </p>
      <ul>
        <li><strong>Export &amp; Import JSON Backup (v1.1.0):</strong> Save all expenses, your currency, and your monthly budget into a versioned JSON file using Android's system file saver, and restore on an existing or fresh install after full validation in one atomic SQLite transaction. <em>Note: backup files are not encrypted — anyone with the file can read your amounts.</em></li>
        <li><strong>Exact Whole-Number Accounting:</strong> Choose <strong>IQD</strong> (whole dinars) or <strong>USD</strong> (whole cents) once per install — zero floating-point rounding bugs.</li>
        <li><strong>Privacy Eye Mode:</strong> One tap masks totals, expenses, budgets, charts, import previews, and snackbars as <code>••••</code> while keeping percentages visible — loaded <em>before frame 1</em> so amounts never flash on startup.</li>
        <li><strong>Smart Monthly Budgets:</strong> Exact <code>BigInt</code> threshold checks warn you smoothly at <strong>80%</strong> (amber) and <strong>100%</strong> (crimson).</li>
        <li><strong>Interactive Category Donut Chart:</strong> Tap any slice or breakdown card to inspect category spending and exact rounded percentages.</li>
        <li><strong>Compact Year / Month / Day Calendar Picker:</strong> Switch months with directional arrows or jump straight to any past month/date (future dates clamped).</li>
        <li><strong>Adaptive Phone &amp; Tablet UI:</strong> Portrait-locked phone experience with swipeable tabs and a floating elastic-pill nav bar; full portrait, landscape, and split-screen two-column layouts with Material 3 <code>NavigationRail</code> on tablets (<code>&ge; 600dp</code>).</li>
      </ul>
    </td>
  </tr>
</table>

---

## Screenshots

### Mobile — Dark (Obsidian) & Light (Porcelain)

| Home (Dark • IQD) | Home (Light • 85% Warning) | Privacy Eye Mode | Category Donut Chart |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/01_home_dark.png" width="200" alt="Home Dark IQD" /> | <img src="docs/screenshots/02_home_light_warning.png" width="200" alt="Home Light USD Warning" /> | <img src="docs/screenshots/03_privacy_eye.png" width="200" alt="Privacy Eye Mode" /> | <img src="docs/screenshots/06_chart_dark.png" width="200" alt="Category Donut Chart" /> |

| Branded Splash | Compact Calendar Picker | Add Expense Sheet | Settings (Light) |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/00_splash.png" width="200" alt="Branded Splash Screen" /> | <img src="docs/screenshots/04_calendar_picker.png" width="200" alt="Compact Calendar Picker" /> | <img src="docs/screenshots/05_add_expense.png" width="200" alt="Add Expense Sheet" /> | <img src="docs/screenshots/07_settings_light.png" width="200" alt="Settings Light Mode" /> |

### Adaptive Tablet Two-Column Layouts (`≥ 600dp`)

| Tablet Home (`NavigationRail` + Two Columns) | Tablet Category Chart (`NavigationRail` + Two Columns) |
| :---: | :---: |
| <img src="docs/screenshots/08_tablet_home.png" width="440" alt="Tablet Home Two Column" /> | <img src="docs/screenshots/09_tablet_chart.png" width="440" alt="Tablet Chart Two Column" /> |

---

## Architecture & Folder Structure

Pocket Budget uses a clean, beginner-friendly layered architecture (Repository Pattern + `ChangeNotifier` + Material 3 `ThemeExtension`) that is straightforward to test and explain in technical interviews:

```text
├── android/app/src/main/
│   ├── kotlin/com/raman/pocket_budget/MainActivity.kt   # Portrait lock on phones (<600dp) & background-threaded SAF backup channel
│   └── res/mipmap-anydpi-v26/ic_launcher.xml            # Adaptive Android launcher icon + legacy mipmaps
├── assets/images/                                       # Optimized offline artwork (54 KB total)
│   ├── ambient_glow.jpg                                 # Ambient radial texture for Splash & Hero GlowCard
│   ├── app_emblem.jpg                                   # Emerald-glass brand mark
│   ├── empty_chart.jpg                                  # Empty-state illustration for ChartScreen
│   └── empty_expenses.jpg                               # Empty-state illustration for HomeScreen
├── docs/                                                # GitHub Pages portfolio site, media & screenshots
│   ├── index.html                                       # Static portfolio showcase page
│   ├── media/                                           # Web-streaming 40s launch film & poster frame
│   └── screenshots/                                     # High-DPI showcase captures & tour GIF
├── lib/
│   ├── main.dart                                        # Bootstrap: orientation policy, SharedPreferences & SQLite init
│   ├── app.dart                                         # Root PocketBudgetApp, splash timing & Hero route transitions
│   ├── data/
│   │   ├── backup_codec.dart                            # Versioned JSON backup serializer & strict pre-import validator
│   │   ├── backup_file_gateway.dart                     # Platform MethodChannel abstraction for Android SAF I/O
│   │   ├── backup_service.dart                          # Export verification, atomic SQLite replace & settings rollback
│   │   ├── expense_repository.dart                      # ExpenseRepository interface & SqliteExpenseRepository (with replaceAll)
│   │   └── settings_repository.dart                     # SettingsRepository & SharedPreferencesSettingsRepository
│   ├── models/
│   │   ├── app_settings.dart                            # AppCurrency (IQD/USD caps) & immutable AppSettings
│   │   ├── backup_data.dart                             # Immutable BackupData snapshot & typed backup exceptions
│   │   ├── budget_status.dart                           # BudgetLevel & exact BigInt BudgetSummary
│   │   ├── category_breakdown.dart                      # Immutable CategoryBreakdownItem
│   │   ├── expense.dart                                 # Immutable Expense model & SQLite row mapping
│   │   └── expense_category.dart                        # 6 spending categories with Light/Dark palette tokens
│   ├── screens/
│   │   ├── splash_screen.dart                           # Branded launch reveal (~2.5s first launch / ~1.2s returning)
│   │   ├── onboarding_screen.dart                       # First-launch IQD/USD selection & Restore from backup
│   │   ├── home_shell.dart                              # Adaptive Phone PageView/FloatingNavBar <-> Tablet NavigationRail
│   │   ├── home_screen.dart                             # Hero balance card, BudgetBanner, expense list & empty state
│   │   ├── chart_screen.dart                            # Interactive fl_chart donut + sorted category breakdown
│   │   ├── settings_screen.dart                         # Monthly budget, locked currency, theme, Backup & Restore
│   │   └── expense_form_sheet.dart                      # Adaptive Dialog/BottomSheet for add, edit & delete
│   ├── state/
│   │   ├── expense_controller.dart                      # Monthly filtering, BigInt breakdowns, atomic replace & undo
│   │   └── settings_controller.dart                     # Currency lock, budget, theme, Privacy Eye & rollback helpers
│   ├── theme/
│   │   └── app_theme.dart                               # Quiet Luxury Emerald & Porcelain themes + PocketThemeTokens
│   ├── utils/
│   │   └── formatters.dart                              # Integer MoneyFormatter (parse/validate/mask) & DateFormatter
│   └── widgets/
│       ├── animated_money_text.dart                     # Whole-number IntTween transitions + tabular figures
│       ├── backup_dialogs.dart                          # Unencrypted export warning, import preview & confirmation dialogs
│       ├── brand_emblem.dart                            # Shared Hero-enabled emerald emblem with bounded decode cache
│       ├── budget_banner.dart                           # Morphing budget status card (On Track / 80% / 100%)
│       ├── budget_editor_sheet.dart                     # Adaptive Dialog/BottomSheet monthly budget editor
│       ├── compact_calendar_picker.dart                 # Year / Month / Day jump picker with future clamping
│       ├── expense_tile.dart                            # Flat hairline expense row with Dismissible swipe-to-delete
│       ├── floating_nav_bar.dart                        # ValueListenable-driven stretching-pill bottom navigation
│       ├── glow_card.dart                               # Hero card with static radial glow & tactile press scale
│       ├── month_switcher.dart                          # < Month Year > pill with directional slide/fade + calendar trigger
│       └── staggered_entrance.dart                      # Reduced-motion-aware staggered card entrance
├── test/
│   ├── fakes/                                           # In-memory ExpenseRepository & SettingsRepository fakes
│   ├── adaptive_layout_test.dart                        # Phone, tablet, split-screen, cutout & reduced-motion tests
│   ├── backup_test.dart                                 # Export/import round-trip, validation, SQLite & rollback tests
│   ├── backup_ui_test.dart                              # Export warning, import preview, Privacy Eye & onboarding restore tests
│   ├── budget_status_test.dart                          # Exact BigInt 80%/100% threshold & crossing unit tests
│   ├── category_breakdown_test.dart                     # Exact BigInt category summation & percentage rounding tests
│   ├── expense_controller_test.dart                     # Month switching, sorting, delete/undo & controller unit tests
│   ├── formatters_test.dart                             # IQD/USD parsing, caps, 64-bit overflow & masking tests
│   ├── settings_controller_test.dart                    # Currency lock, budget, theme & hideMoney persistence tests
│   ├── sqlite_expense_repository_test.dart              # Real SQLite schema, index, CRUD & integer persistence tests
│   └── widget_test.dart                                 # End-to-end UI, chart, calendar, Privacy Eye & theme tests
├── DESIGN.md                                            # Quiet Luxury Emerald & Porcelain design specification
└── pubspec.yaml                                         # Dependencies, SDK constraints & asset declarations
```

---

## Key Engineering Highlights

### 1. Strict `int` & `BigInt` Monetary Arithmetic
- **Zero floating-point storage or math:** Every expense (`Expense.amountMinor`) and budget (`AppSettings.monthlyBudgetMinor`) is stored in SQLite (`INTEGER`) and `SharedPreferences` (`int`) as whole minor units (dinars for IQD, cents for USD).
- **Safe input parsing & caps:** `MoneyFormatter` parses raw text via regex and integer splitting (`~/`, `%`) with explicit 64-bit signed integer overflow checks and per-expense limits (`1,000,000,000 IQD` / `$1,000,000.00`).
- **Exact `BigInt` thresholds & percentages:** `BudgetSummary.evaluate` computes `80%` (`bigSpent * 100 >= bigBudget * 80`) and `100%` (`bigSpent >= bigBudget`) thresholds with `BigInt`, and `ExpenseController.categoryBreakdownForMonth` uses half-up `BigInt` division so multi-billion IQD totals never overflow.
- **Zero horizontal digit jitter:** `AnimatedMoneyText` pairs `IntTween` with `FontFeature.tabularFigures()` so animated totals never shift horizontally mid-morph.

### 2. Pre-First-Frame Privacy Eye Loading
- `main()` loads `SharedPreferences` (`hide_money`) and SQLite expenses **before calling `runApp()`**, guaranteeing that when Privacy Eye is enabled, no monetary balance ever flashes on screen during cold start.
- Opening an existing expense or monthly budget to edit while Privacy Eye is ON keeps the existing figure hidden as `••••` until the user explicitly taps the amount field.

### 3. `ValueListenableBuilder` Zero-Rebuild Nav-Bar & 60/120fps Discipline
- On phones, `HomeShell` binds `PageController.page` to a `ValueNotifier<double>` passed into `FloatingNavBar`, which isolates repaints inside a `RepaintBoundary` + `ValueListenableBuilder<double>` so swiping tabs stretches the emerald pill smoothly with zero rebuilds of `HomeShell` or tab bodies.
- Zero continuous background tickers, zero `Opacity` `saveLayer`s over images, bounded `cacheWidth`/`cacheHeight` image decoding, and lazy `SliverList.builder` rendering keep scrolling locked at 60/120fps.

### 4. Real SQLite Testing Without Platform Channels
- `SqliteExpenseRepository` accepts an optional `DatabaseFactory` and `databasePath`, enabling [sqlite_expense_repository_test.dart](test/sqlite_expense_repository_test.dart) to test the real SQLite table creation, `idx_expenses_date_ms` index, newest-first ordering, CRUD operations, and integer persistence in headless `flutter test` via `sqflite_common_ffi`.

### 5. Adaptive Phone, Tablet & Reduced-Motion Support
- Phones (`smallestWidth < 600dp`) stay locked cleanly to portrait in both `MainActivity.kt` and `main.dart`, while tablets (`>= 600dp`) rotate freely across portrait, landscape, and split-screen with a `SafeArea`-protected Material 3 `NavigationRail` and two-column layouts.
- Every motion primitive honors Android's **Remove animations** accessibility setting (`MediaQuery.maybeDisableAnimationsOf(context)`).

### 6. Permissionless JSON Backup & Atomic Rollback
- Export and import use Android's Storage Access Framework (`ACTION_CREATE_DOCUMENT` / `ACTION_OPEN_DOCUMENT`) over a background-threaded `MethodChannel` in `MainActivity.kt` — requiring **no `INTERNET` permission and no storage permissions**.
- Export validates saved data against the exact import rules (and round-trip decodes before writing) so export can never create a file that import would reject; users are warned that exported JSON files are **not encrypted**.
- Import validates the entire file before modifying anything, replaces expenses inside a single SQLite `transaction`, and rolls back both SQLite and settings if saving preferences fails so the app is never left half-restored.

---

## Tech Stack

| Layer | Package / Tool | Notes |
| --- | --- | --- |
| Framework | Flutter `3.50` / Dart `3.14` | Material 3 (`material_ui: ^1.1.0`) |
| Local Database | `sqflite`, `path` | Offline SQLite (`pocket_budget.db`) |
| Preferences | `shared_preferences` | Currency lock, monthly budget, theme, Privacy Eye |
| Charts | `fl_chart` | Interactive category donut chart |
| Formatting | `intl` | Whole-number grouping & date formatting |
| Testing & Linting | `sqflite_common_ffi`, `flutter_lints` | 166 unit, real SQLite, backup rollback & adaptive widget tests |
| Android Target | Gradle 9.5 / AGP 9.3 / Kotlin | `com.raman.pocket_budget`, no internet/storage permissions |

---

## Running, Testing & Building Locally

Ensure the [Flutter SDK](https://docs.flutter.dev/get-started/install) is installed and available on your `PATH`:

```bash
# 1. Install dependencies
flutter pub get

# 2. Static analysis (0 issues)
flutter analyze

# 3. Full test suite (166 unit, real SQLite FFI, backup & widget tests)
flutter test

# 4. Run on a connected Android device
flutter run

# 5. Build a standalone Android release APK
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```
