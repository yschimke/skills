# QA, audits, assistive tech, privacy and recorded scenarios

Automated quality workflows in `android-simulator` that run headlessly in CI or in an agent loop,
with no emulator or device: runtime findings linked to Android skills, common checks and
pseudolocale / localization QA, screen-reader / keyboard / switch-access testing, privacy and
Play Data Safety audits, and scenario recording / `androidTest` export. Upstream reference:
[`docs/SIMULATOR.md`](https://github.com/yschimke/android-simulator/blob/main/docs/SIMULATOR.md).

**Availability.** Runtime findings (`--findings`) ship in v0.30.0; pseudolocales, `localization`,
`screenReader`, `focus`, `--input-mode`, `android-simulator privacy`, `--record`, `expect.crash`,
and `scenario export` ship in v0.31.0. Check `android-simulator --help` before relying on a flag.

## Runtime findings (`--findings`)

Opt-in runtime checks that report defects as structured `finding` events — each naming what broke,
where, and (when covered) the official [Android skill](https://developer.android.com/tools/agents/android-skills)
and section that fixes it (`android skills add <id>`).

- **Launch:** `--findings <rules>` (`all`, a group, or comma-separated rule ids, repeatable) and
  `--findings-ignore <rules>`. Over MCP: `simulator_launch {"findings":"all","findingsIgnore":"a11y.contrast"}`.
- **Control channel:** `findings` reads or changes active rules mid-session; `simulator_logs` also
  returns `finding` events.

```
→ {"cmd":"findings"}                                        # findings so far, active rules, next cursor
→ {"cmd":"findings","since":3}                              # findings after seq 3
→ {"cmd":"findings","scan":true}                            # judge the current screen immediately
→ {"cmd":"findings","enable":"a11y,wear","ignore":"a11y.contrast"}
→ {"cmd":"findings","rules":true}                           # every rule, its skill, and on/off state
→ {"cmd":"findings","clear":true}                           # clear recorded findings (re-report on next hit)
→ {"cmd":"findings","reset":true}                           # turn all rules off
```

**Rule groups and built-in rules:**

- **Passive (watch while running):** `crash` (`crash.uncaught`), `app` (`app.error`,
  `app.fgs-not-started` → `glance-appwidget-updates-and-memory`), `state` (`state.unparcelable` →
  `adaptive`), `perm` (`perm.ignored` → `android-permissions-security`), `anr` (`anr.main-stall`,
  `anr.main-thread-blocking` → `anr-audit-and-fix`), `compose` (`compose.recomposition-loop` →
  `jetpack-compose-performance`), `back` (`back.predictive-disabled` → `navigation-event`).
- **Screen snapshot (judged when still or on `scan: true`):** `a11y` (`a11y.touch-target`,
  `a11y.missing-label`, `a11y.contrast`), `text` (`text.overlap`), `wear` (`wear.round-clip` →
  `wear-compose-m3`), `e2e` (`e2e.under-system-bar`, `e2e.ime-covers-field` → `edge-to-edge`),
  `adaptive` (`adaptive.stretched` → `adaptive`).

**Agent fix loop:** launch with `findings`, drive the app's screens, read findings (`findings` or
`simulator_logs`), inspect any `skill` pointer (or doc URL), fix the code, `simulator_reload`, and
re-scan to confirm the finding id is gone. Treat `severity: info` or low `confidence` as a prompt
to look rather than an automatic bug (timing and software-rendered font contrast are the
simulator's, not a physical device's).

## Common checks and localization QA (`check`, pseudolocales)

`android-simulator check <app.apk>` runs a zero-config smoke and perturbation suite, writing
per-step screenshots and JUnit XML (`check-results.xml`) to `--out` (default `build/simulator-check`):

```sh
android-simulator check app-debug.apk \
  --findings all --findings-ignore a11y.contrast \
  --locales en-XA,ar-XB,de-DE --allow-untranslated "MyBrand"
```

- **Built-in checks (`--only <name,…>`):** `firstFrame`, `navigation` (`--max-labels`, default 8),
  `recreate`, `darkTheme`, `fontScale`, `rightToLeft`, `textOverflow`, `localization` (opt-in),
  `offline`, `notifications`, `unhandledIntents`, `deniedPermissions`, `ignoredPermissions`,
  `noTrackingBeforeConsent`.
- **With `--findings <rules>`:** every step's screen is judged by those rules, emitting a JUnit
  testcase `findings:<rule id>` per enabled rule (`--only findings` runs just those).
- **On-the-fly pseudolocales (`en-XA`, `ar-XB`):** switching to `en-XA` (accented + ~30% expanded)
  or `ar-XB` (bidi/RTL) via `--qualifiers` or `qualifiers` works on any APK without needing
  `pseudoLocalesEnabled` at build time.
- **Localization audit (`localization`):** `{"cmd":"localization","allowList":["MyBrand"]}` audits
  the current screen for **overflows** (ellipsized, clipped, or overlapping text), **missing
  translations** (non-default locale text matching a default string resource), and **hard-coded
  strings** (text not in any resource or un-pseudolocalized under `en-XA`/`ar-XB`). In `check`,
  `localization` is opt-in: pass `--locales <locale,…>` or `--only localization` (defaults to
  `en-XA,ar-XB`), plus `--allow-untranslated <str,…>`.

## Assistive tech: screen reader, keyboard focus and switch access

Test accessibility flows without touch coordinates — both interactively over the control channel
and by replaying existing label-based scenarios under assistive input modes:

```sh
# Replay one scenario as a TalkBack user, a keyboard/D-pad user, or a switch-access user
android-simulator app-debug.apk --scenario flows/checkout.yaml \
  --input-mode screen-reader --findings a11y --report-dir build/a11y-report
```

- **Launch flags / MCP:** `--screen-reader` (MCP `simulator_launch {"screenReader":true}`) starts
  with the simulated screen reader enabled; `--input-mode touch|screen-reader|keyboard|switch`
  selects how a `--scenario` drives the app (`report.json` includes `accessibility.transcript` and
  any `accessibility.unlabelled` controls).
- **`screenReader` command:** `op`: `enable`, `disable`, `status`, `next`, `previous`,
  `nextHeading`, `previousHeading`, `to` (`label`), `activate`, `longClick`, `customAction`,
  `scroll` (`direction`), `nodes`, `transcript`, `report`, `clearTranscript`, `scan`. Pass
  `switchAccess: true` to restrict traversal to actionable controls (switch-access scanning).
- **`focus` command:** `op`: `current`, `next`, `previous`, `direction` (`up|down|left|right`),
  `to` (`label`), `activate` (`forceKey?`), `audit`, `report`, `clear`, `maxSteps?`. Walks
  keyboard and D-pad focus order and flags focus traps and invisible focused nodes.

## Privacy and Play Data Safety audit (`privacy`, `--privacy-canaries`)

Seeds the device with unique fake canary values (account email/name, phone number, precise
location, contacts, Android ID, Advertising ID, IMEI, clipboard text, shared-storage file),
enables network inspection, records sensitive API reads with call stacks, and scans outgoing HTTP
requests (URL, headers, body, gzip), Firebase/Ads telemetry, written files, logcat, and inter-app
intents for raw, URL-encoded, Base64, Base64URL, SHA-256, SHA-1, and MD5 forms — attributing each
access and egress hit to its SDK via package prefixes and APK Maven metadata.

```sh
android-simulator privacy app-debug.apk \
  --out build/simulator-privacy \
  --consent-label "Accept" \
  --declared play-data-safety.csv \
  --tap "Profile" --junit build/simulator-privacy/privacy.xml
```

- `--consent-label <label>` runs `noTrackingBeforeConsent`: fails (exit 1) if any tracker-host
  request or canary egress leaves before `<label>` is tapped, then taps `<label>` and continues.
- `--declared <csv|json>` compares observed egress against a Play Console Data Safety CSV/JSON
  declaration and fails (exit 1) on undeclared data types.
- Writes `privacy-report.json` and `privacy-report.html` (grouped by Play Data Safety category and
  by SDK, plus a **What Was Not Observed** section noting native code, WebViews, custom
  encryption, and unexercised paths).
- **In scenarios and `check`:** `noTrackingBeforeConsent: "Accept"` (or
  `{ label: "Accept", allowHosts: […], extraTrackerHosts: […] }`) in a scenario YAML, or
  `android-simulator check app.apk --only noTrackingBeforeConsent`.
- **Control channel (`--privacy-canaries` or `privacy:` in `--state`):**
  `privacy {"canaries":true}`, `privacy {"scan":true}`,
  `privacy {"consentGranted":true,"consentLabel":"Accept"}`, `privacy {"clear":true}`.

## Scenarios: recording, crash matching and `androidTest` export

`--scenario <file.yaml>` replays declarative steps headlessly (with optional `matrix:` across
`device`, `locale`, `fontScale`, `theme` and starting `state:`) and writes `report.json` +
snapshots to `--report-dir` (exit 0 pass / 2 fail).

- **Record a session (`--record <scenario.yaml>`):** works with a desktop window, `--control stdio`,
  or the hosted viewer's **Record scenario** button. Resolves taps to selectors
  (`resourceId` → `text` → `desc`, with `index` if ambiguous, coordinates only as fallback),
  coalesces typing into `text`, converts `BACK` to `back: true`, collapses scrolls into `scrollTo`,
  inserts `waitFor: { screen: <fingerprint> }` on screen changes, and saves starting `--state` as
  `<name>.state.yaml`.
- **Crash matching (`expect.crash`):**
  `expect: { crash: { exception: IllegalStateException, frame: "com.example.CartViewModel.checkout" } }`
  passes when the run raises a matching exception class (including causes) and stack frame;
  `crash: false` asserts no app crash occurred.
- **Export to `androidTest`:**

```sh
android-simulator scenario export \
  --to compose-test \
  --package com.example.regression \
  --class CheckoutReproTest \
  --activity com.example.MainActivity \
  -o app/src/androidTest/java/com/example/regression/CheckoutReproTest.kt \
  repro.yaml
```

  `--to` accepts `compose-test` (default: `onNodeWithTag` / `onNodeWithText` / `waitUntil`) or
  `espresso` (`withId` / `withText`). The generated Kotlin JUnit4 test runs under `--instrument`
  ([simulator-tests.md](./simulator-tests.md)) and on a real device.

**Bug-report → repro → PR flow:** record with `--record repro.yaml` (or author YAML), replay
headlessly with `--scenario repro.yaml` and `expect.crash` to verify the failure, export with
`android-simulator scenario export --to compose-test`, confirm the exported test fails before the
fix under `--instrument` and passes after the fix.
