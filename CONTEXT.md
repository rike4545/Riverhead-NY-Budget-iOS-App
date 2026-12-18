# CONTEXT

Short working state for the next session (person or AI). Read this first, then `README.md`.
Keep it under ~40 lines. Update it at the end of every working session. This repo is public: keep this file technical — no credentials, business plans or private notes.

## Current focus
- Live on the App Store; keep native SwiftUI parity with Riverhead Budget Live (issue #7).

## Decisions locked
- Pinned banner ads, fixed 320x50 (PRs #66, #73).
- Never described as free (PR #71).
- Canonical data comes from the web repo; don't hand-edit synced data.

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
- Open PRs #57 (scope workflow tokens, https web view) and #65 (actions bump).
- GUI: 3 more bespoke cards could adopt `riverheadCard` once their tint borders are settled (`BudgetPolicyInsightsView`, `Budget2026Explore+Shift`); ~45 interpolated accessibility strings still parse as markdown (only the fetched-prose ones were moved to `Text(verbatim:)`).

## Pick up here
Clear the parity drift in issue #35.

_Last updated: 2026-12-18_
