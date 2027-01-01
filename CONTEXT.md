# CONTEXT

Short working state for the next session (person or AI). Read this first, then `README.md`.
Keep it under ~40 lines. Update it at the end of every working session. This repo is public: keep this file technical — no credentials, business plans or private notes.

## Current focus
- Live on the App Store; keep native SwiftUI parity with Riverhead Budget Live (issue #7).
- Merged December 23, 2026 (PR #94): the website's look, its nine-topic menu and terms of office. GitHub built it in Xcode and all 160 unit tests passed. It is not in an App Store release yet.

## Decisions locked
- Native ads are back alongside the 320x50 banner (owner decision, December 30, 2026). They load right after consent, a card shows only once its ad is ready, and an unused ad is replaced after 55 minutes (`NativeAds.swift`).
- Pinned banners, fixed 320x50 (PRs #66, #73).
- Never described as free (PR #71).
- No made-up entries: calculators start from published figures, and a list with nothing on record starts empty. An example $1.2 million project once showed as "Official" on the projects map, and every tax estimate started at an assessed value of $450,000, nearly ten times a typical home's (`OnRecordTests`).
- Canonical data comes from the web repo; don't hand-edit synced data.
- Xcode bundles everything in `Riverhead NY Budget App/`, so any file put there ships inside the app. The State's lists of campaign filers, with street addresses, were removed for that reason; no code read them.
- The menu follows the website's nine topics; terms of office come only from the synced `office-terms.json`.
- The Council Scorecard's committees, totals and limits follow the website's `campaign-finance.json`, `campaign-finance-totals.json` and `lib/campaign-finance.ts`. A donor is family only when the filing says so. Raise `snapshotFormat` when the figures are worked out differently, so phones drop the ones they saved.
- Cards are flat and use the website's colours: no shadows, gradients or side stripes (`RiverheadTheme.swift`, `RiverheadCard.swift`).
- WCAG 2.1 AA is the target. Apple's `.secondary`, `.green`, `.orange` and the rest measure 2.2 to 3.6 to 1 as words on a white card, so the screens use `.muted` and the `.ink…` colours, which `ReadableColorsTests` measures.

## Verify (run before calling anything done)
```bash
# Build (no signing)
xcodebuild -project "Riverhead NY Budget App.xcodeproj" -scheme "Riverhead NY Budget App" \
  -sdk iphonesimulator -destination "generic/platform=iOS Simulator" \
  CODE_SIGNING_ALLOWED=NO build
# Unit tests — pick a simulator id from: xcrun simctl list devices available | grep iPhone
xcodebuild -project "Riverhead NY Budget App.xcodeproj" -scheme "Riverhead NY Budget App" \
  -destination "platform=iOS Simulator,id=<UDID>" \
  CODE_SIGNING_ALLOWED=NO -only-testing:"Riverhead NY Budget AppTests" test
```
Expected: `** BUILD SUCCEEDED **` and `** TEST SUCCEEDED **`. UI tests are not part of this check — say so rather than implying they passed. Simulator ads are Google test ads; production serving needs a release-like device build checked with Ad Inspector. CI (`ios.yml`) picks its simulator with `.github/scripts/pick-destination.sh`. Data syncs daily from the web repo (`sync-web-data.yml`); see `CLAUDE.md` for more commands.

## Open questions / deferred
- Issue #35: web parity drift (2 drift). Issue #7: full parity.
- Open PRs #86 (`AGENTS.md`) and #88 (shared card, VoiceOver text).
- GitHub lists this repo as public, but `CLAUDE.md`, the Makefile, two workflow comments and two agents still call it private and warn about billed macOS minutes.

## Pick up here
No one has gone through the app with VoiceOver, or looked at the new colours in dark mode, on a device: do that first (the sliders on the tax calculator, the simulator and the budget hub). No one has seen PR #94's screens on a device yet: look at Home, All topics, Town History and the Council Scorecard (and its campaign figures, which changed since) in light and dark mode. Then release it, and clear the parity drift in issue #35.

_Last updated: 2026-12-30_
