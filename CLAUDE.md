# Riverhead NY Budget App (iOS): notes for Claude

A SwiftUI app about the Town of Riverhead, NY's budgets, taxes, payroll, debt
and Town Board decisions, on the App Store. Its readers are residents, and every
figure in it has to trace to an official record. The website
(rike4545/Riverhead-NY-Budget-Web-App) is the source of truth: when a figure
here disagrees with the website, the website's data and `web/lib/` are right.

## Layout

- `Riverhead NY Budget App/`: all Swift sources and bundled JSON. The project
  uses a file-system synchronized group, so a new file in this folder is in the
  build with no `project.pbxproj` edit.
- `Riverhead NY Budget AppTests/`: unit tests in Swift Testing
  (`@testable import Riverhead_NY_Budget_App`).
- `Riverhead NY Budget AppUITests/`: UI tests. They tap the tab titles "Home",
  "Budget", "Civic", "Tools" and "More"; don't rename them.
- `BudgetLiveParityView.swift`: the catalog of every website page (115 entries
  as of December 31, 2026), in the website's nine topics. `BudgetLiveTopic.swift`
  holds each topic's colour and icon. `PARITY.md` records how it tracks the
  website.
- `OfficeTerms.swift`: who holds each elected office, and until when, read from
  the synced `office-terms.json`. Never type a term's dates into a screen.
- `.github/workflows/`: `ios.yml` (build, unit and UI tests on macOS),
  `parity-drift.yml` (live website data against the Swift decoders) and
  `sync-web-data.yml` (daily copy of shared datasets from the website).
- `.claude/agents/`: seven agents; `.claude/agents/README.md` says which to use.
- `web/` here is an old prototype, not the website.

## Commands

```bash
make compile   # app and both test bundles, no simulator: run before committing
make check     # compile, then the unit tests on a simulator
make ui        # UI tests (slow)
make drift     # live website data against the Swift decoders (node only)
```

The `make` targets need Xcode. A cloud session has none, so CI is the compiler
there: push to a draft PR and read the checks. `make drift` and
`make drift-test` need only node and run anywhere.

## Rules

- Work on the branch the session gives you and open draft pull requests. Never
  merge and never push to `main`: the owner merges.
- This repo is private, so CI bills Actions minutes, and macOS minutes count
  ten times. Compile locally when you can, and don't re-run CI without a
  reason. A job that ends in seconds with no runner means the account's minutes
  or spending limit ran out, not that the code failed.
- Swift 5 language mode, with no default actor isolation.
- Animate with `withMotionAnimation` and `.motionAnimation(_:value:)` (`MotionAware.swift`), never bare `withAnimation` or `.animation(_:value:)`: they skip the motion when Reduce Motion is on.
- Accessibility (WCAG 2.1 AA): words, symbols and charts use `RiverheadTheme`'s
  colours, `.muted` in place of `.secondary`, and `.inkGreen`, `.inkOrange`, `.inkRed`
  and the rest in place of `.green`, `.orange` and `.red`, which are too pale to read.
  Never fade words with `.opacity`: at 80% the green falls below 4.5 to 1.
  Words on such a fill are `RiverheadTheme.onFill`, and a prominent button's tint is
  `.buttonFill`. `ReadableColorsTests` measures them; add a new colour there. A `Slider`
  has an `accessibilityLabel` and an `accessibilityValue`, a section title has
  `.accessibilityAddTraits(.isHeader)`, a button that shows a choice has `.isSelected`,
  and a button with only a picture has a label.
- Don't hand-edit `supplement-lines.json`, `supplement-outliers.json`,
  `reductions.json`, `payroll-records.json`, `titles-by-year.json`,
  `office-terms.json`, `riverhead-outline.json` or
  `riverhead-farmland-shape.json`. The daily
  sync overwrites them from the website, whose `shared-data/manifest.json`
  lists them.
- Everything in `Riverhead NY Budget App/` ships inside the app, on a screen or not. Keep the Town's raw payroll
  reports out of it: they have personal details the website leaves out. A list of employees starts with a name and
  yearly totals, and the rest opens on request. `PayrollPrivacyTests` holds the app to both.
- Commit messages and pull requests say what changed and why, in prose.
- Before changing the wording of a string, check that no code reads data by it.
  The salary CSV's columns are found by their exact headings ("Δ vs Prev Year"),
  so a corrected spelling in the code alone empties the screen with no error.
  Search the bundled files for the old text first. (2026-12-30, from the review
  of #111.)

## Ads

- Banners: one fixed 320x50 banner (`AdSizeBanner`) pinned to the bottom of each
  tab's root screen with `.pinnedBanner(screen:)` (`Ads/AdBannerView.swift`).
  Never on the TabView, so pushed detail screens and web pages carry no ad.
  Keep the size fixed, not adaptive: an adaptive banner can draw wider and
  taller than the strip it's given, which overflowed the screen.
- One native card on Home (`Ads/NativeAds.swift`), marked "Ad", shown only once it
  has loaded. No interstitial, rewarded or app-open ads.
- `AdsManager` runs Google's UMP consent flow, then the ATT prompt, then
  starts the SDK; no ad is requested before UMP allows it. Debug builds use
  Google's test banner unit. App ID and unit IDs are pinned by
  `AdsConfigurationTests`.
- UI tests launch with `-DisableAds` so no consent form covers the tabs.
- Firebase Analytics starts at launch through `FirebaseBootstrap`, and only
  when `GoogleService-Info.plist` is in the bundle. That file is gitignored
  because this repo is public: never commit it. CI builds without it, so
  Firebase is off there.
- Settings' Data & Privacy copy, `PrivacyInfo.xcprivacy` and the README describe
  the ads and analytics. Keep them true when either changes.

## Accuracy

- Quote a figure from its record and cite it in the copy. Leave it blank rather
  than guess, and say why.
- Never ship an example project, person, vendor or figure that a reader could
  take for the Town's, even labelled "illustrative". A calculator starts from a
  published figure (`AssessmentRollSummary.typicalAssessed`, `BudgetStages`,
  `RiverheadTaxCap2027`), and a list with nothing on record starts empty and
  says so. `OnRecordTests` checks the ones that were wrong.
- Assessed value is not market value: Riverhead assesses at under 8% of it, so a
  typical home is assessed at about $46,000.
- Hard-coded figures go stale. When the Town publishes a newer record (an
  audit, a budget stage), search the Swift sources for the old figure and update
  every copy. Example: the 2025 audit (accepted September 1, 2026, Resolution
  2026-834) gives unassigned General Fund balance as $28,829,513. The unaudited
  Annual Financial Report's figure was $29,671,084.
- The Town's fund-balance policy is Resolution 918 of 2011: a 15% floor and no
  ceiling. A 20% line is the app's reference point, never Town policy.
- Frame findings as likely concerns for residents, not legal or audit
  determinations. Keep machine transcripts and unofficial results labelled.
- Never put personal email addresses, keys or tokens in code or data.

## Working state and handoff

Read `CONTEXT.md` before starting: current focus, locked decisions, verify commands, open questions.

Standing rules:
- Ads: fixed 320x50 banners and one native ad card on Home only. Do not add interstitial, app-open, rewarded or adaptive/large banner ads.
- Label paid content in plain sight: "Advertisement" above banners, the "Ad" badge on native ads, "Paid link" beside every link that can earn money, "From the developer" on own promotions.
- Never describe the app as free (app copy, README, store text, PR descriptions, code comments).
- Do not request or trigger Codex reviews (e.g. "@codex review") on pull requests.
- Prefer complete, compiling file replacements over fragments; no placeholder or "coming soon" screens.
- Nothing is done until the checks in `CONTEXT.md` pass. Report plainly when UI tests, device-only or network-dependent checks could not run.

## Session handoff
When asked to "wrap up" / "session handoff", or before clearing a long session:
- Update `CONTEXT.md` (focus, decisions, open questions, "Pick up here", date). Keep it short — this repo is public.
- Then reply in chat with a handoff summary: where it started; what shipped (PRs/commits); key files;
  running state (simulators, servers) with how to stop them; verification commands and results;
  deferred items; one-line "pick up here".
