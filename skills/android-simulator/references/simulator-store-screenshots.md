# Play Store screenshots: Fastlane and Gradle Play Publisher (AGPP)

`android-simulator store` captures deterministic, localized Google Play Store screenshots across
phones, tablets, Wear OS watches, Android TV, Android Automotive OS, and Android XR — with no
emulator, device, or KVM. It writes directly into **Fastlane `supply`**
(`fastlane/metadata/android/...`) or **Gradle Play Publisher / AGPP**
(`<module>/src/<variant>/play/listings/...`) directory trees, prunes stale files in updated
directories, and validates every PNG against Google Play Console's form-factor rules. Upstream
reference:
[`docs/STORE_SCREENSHOTS.md`](https://github.com/yschimke/android-simulator/blob/main/docs/STORE_SCREENSHOTS.md).

**Availability.** `storeShot`, `demoState` and scenario store framing ship in v0.31.0; the
`android-simulator store` CLI (`init`, `update`, `validate`), Fastlane `import_from_git`, AGPP
tasks, and Google Play form-factor validation ship after v0.31.0 (v0.32.0). Check
`android-simulator store --help` before relying on a flag.

## Quick start

Scaffold a starter manifest and Fastlane or AGPP wiring in the project root:

```sh
# Fastlane supply (creates store/screenshots.yaml + fastlane/actions/android_simulator_screenshots.rb)
android-simulator store init --layout fastlane --form-factors phone,tablet,wear .

# Gradle Play Publisher / AGPP (creates store/screenshots.yaml + store/play-screenshots.gradle.kts)
android-simulator store init --layout agpp --module app --variant main --form-factors phone,tablet,wear .
```

Capture, prune stale screenshots in updated directories, and validate in one command:

```sh
android-simulator store update store/screenshots.yaml
```

Validate any existing Fastlane or AGPP tree in CI (layout auto-detected, or pass `--layout fastlane|gpp|agpp`):

```sh
android-simulator store validate fastlane/metadata/android
android-simulator store validate app/src/main/play/listings --json
```

Useful `store update` options: `--layout fastlane|gpp|agpp`, `--out <dir>`, `--project <dir>`,
`--module <name>` (default `app`), `--variant <name>` (default `main`), `--clean` / `--no-clean`
(default `--clean`), `--validate` / `--no-validate` (default `--validate`), `--report-dir <dir>`.
Simulator flags (`--apk`, `--form-factor`, `--device`, `--qualifiers`, `--state`, `--sdk`, …) are
forwarded. Subcommand aliases: `run` / `capture` for `update`, `check` for `validate`, `scaffold`
for `init`.

## Google Play form-factor rules

Every generated PNG is flattened to **24-bit RGB PNG (no alpha channel)** and kept ≤ 8 MB.
`android-simulator store validate` enforces these rules:

| Form factor | Fastlane (`<locale>/images/…`) | AGPP (`<locale>/graphics/…`) | Canvas / aspect | Framing & rules | Count |
| --- | --- | --- | --- | --- | --- |
| **Phone** (`phone`) | `phoneScreenshots` | `phone-screenshots` | `1080×1920` (9:16, max 2:1) | 24-bit PNG (no alpha), ≤ 8 MB; `frame: true` default | 2–8 (4+ ≥1080px for featuring) |
| **7" Tablet** (`tablet7` / `sevenInch`) | `sevenInchScreenshots` | `tablet-screenshots` | `1200×1920` (max 2:1) | 24-bit PNG (no alpha), ≤ 8 MB; `frame: true` default | 0–8 |
| **10" Tablet / Chromebook** (`tablet` / `desktop`) | `tenInchScreenshots` | `large-tablet-screenshots` | `1600×2560` (max 2:1) | 24-bit PNG (no alpha), ≤ 8 MB; `frame: true` default | 0–8 |
| **Wear OS** (`wear`) | `wearScreenshots` | `wear-screenshots` | `454×454` (1:1 square, ≥ 384×384) | **WO-G5:** 24-bit PNG (no alpha), circular crop on solid `#000000` black; **no bezel/frame, no captions, no transparency** (`frame: false` default) | 1–8 |
| **Android TV** (`tv`) | `tvScreenshots` | `tv-screenshots` | `1920×1080` (16:9) | 24-bit PNG (no alpha), UI-only (`frame: false` default) | 1–8 |
| **Android Automotive OS** (`auto` / `car`) | `autoScreenshots` | `auto-screenshots` | `1280×720` (16:9 / 4:3) | 24-bit PNG (no alpha), UI-only (`frame: false` default) | 1–8 |
| **Android XR** (`xr`) | `xrScreenshots` | `xr-screenshots` | `2048×1280` (8:5) | 24-bit PNG (no alpha), UI-only (`frame: false` default) | 4–8 |

**Wear OS (WO-G5) gotcha:** Google Play rejects watch screenshots that have an alpha channel, a
watch bezel/drop shadow, marketing captions, non-square dimensions, size below 384×384, or
non-black corners outside the circular display. For `wear` targets, `android-simulator`
automatically disables framing and captions, crops to an inscribed circle on solid `#000000`
black, writes a 24-bit RGB PNG, and checks all four corners in `store validate`.

## Defining scenarios and manifests

### Single scenario (`matrix:` + `store:` + `storeShot:`)

```yaml
name: store-phone-screenshots
matrix:
  device: [phone, tablet]
  locale: [en-US, de-DE, ja-JP]
store:
  layout: fastlane                  # fastlane | gpp | agpp
  out: ../fastlane/metadata/android # optional; overridden by --out / --project
  clean: true                       # prune stale files in updated dirs on pass
  frame: true                       # optional; defaults per form factor
  background: "#1A1C1E"
  captionColor: "#FFFFFF"
  demoState: true                   # 100% battery, Wi-Fi, frozen 12:00 clock
  captions:                         # inline map or path to captions.yaml / .json
    en-US:
      01_home: "Your tasks at a glance"
      02_detail: "Plan every step"
    de-DE:
      01_home: "Alle Aufgaben im Blick"
      02_detail: "Jeden Schritt planen"
steps:
  - wait: { until: still, ms: 3000 }
  - storeShot: 01_home
  - tap: "Today"
  - wait: { until: still, ms: 2000 }
  - storeShot: 02_detail
```

- Name shots with zero-padded prefixes (`01_`, `02_`, …): both Fastlane `supply` and AGPP upload
  in lexicographical filename order.
- Per-step overrides use object syntax:
  `- storeShot: { name: 03_tablet_raw, caption: "Adaptive layout", frame: false, device: sevenInch }`.
- When running a scenario directly (`android-simulator app.apk --scenario store/phone.yaml`),
  `--store-layout`, `--store-out`, `--store-clean` / `--no-store-clean`, `--store-locale`, and
  `--store-device` override the YAML values.

### Multi-form-factor manifest (`store/screenshots.yaml`)

When phone/tablet and Wear/TV/Auto/XR live in separate APKs (e.g. `:app` and `:wear`), declare one
manifest with `targets:`:

```yaml
layout: fastlane                     # or agpp
out: ../fastlane/metadata/android    # or ../app/src/main/play/listings
clean: true
targets:
  - name: phone-and-tablet
    apk: ../app/build/outputs/apk/debug/app-debug.apk
    scenario: phone.yaml
  - name: wear
    apk: ../wear/build/outputs/apk/debug/wear-debug.apk
    formFactor: wear
    scenario: wear.yaml
```

A target can specify `apk` or `project` + `module` + `variant`, plus optional `formFactor`,
`device`, `qualifiers`, `state`, `locale`, `layout`, `out`, and `extraArgs`. `store update` runs
every target into the same store tree, prunes stale files only for targets that pass, and runs
`store validate` over the whole tree at the end.

## Fastlane integration

### One-line setup (`import_from_git`)

No Ruby gem or local action copy is needed. Add to `fastlane/Fastfile`:

```ruby
import_from_git(
  url: "https://github.com/yschimke/android-simulator",
  path: "fastlane/Fastfile"
)
```

This imports the `android_simulator_screenshots` action (parameters: `config`, `apk`, `out`,
`clean`, `validate`, `auto_install`, `cli` — with `auto_install: true` by default so it installs
`android-simulator` to `~/.local/bin` if missing) and two lanes:

```sh
fastlane android simulator_screenshots
fastlane android update_play_screenshots    # captures, validates, then upload_to_play_store
```

### Local action (`store init`)

To vendor the action with no git import, run `android-simulator store init --layout fastlane`,
which writes `fastlane/actions/android_simulator_screenshots.rb`, then call
`android_simulator_screenshots(config: "store/screenshots.yaml", out: "fastlane/metadata/android", clean: true, validate: true)`
from your lane before `upload_to_play_store(skip_upload_apk: true, skip_upload_aab: true, skip_upload_metadata: true, skip_upload_changelogs: true)`.

## Gradle Play Publisher (AGPP) integration

`android-simulator store init --layout agpp --module app --variant main` generates
`store/play-screenshots.gradle.kts`. Apply it from your root build script:

```kotlin
apply(from = rootProject.file("store/play-screenshots.gradle.kts"))
```

That registers:

- `./gradlew updatePlayScreenshots` — runs `android-simulator store update --layout agpp --project . --module app --variant main store/screenshots.yaml`
- `./gradlew validatePlayScreenshots` — runs `android-simulator store validate --layout agpp app/src/main/play/listings`

Hook `publishReleaseListing` to `updatePlayScreenshots` if you want screenshots refreshed before
publishing listings with `com.github.triplet.play`.

## CI (GitHub Actions)

Runs on standard `ubuntu-latest` runners with Java 21 (no emulator, no KVM):

1. Install `android-simulator` via `curl -fsSL https://raw.githubusercontent.com/yschimke/android-simulator/main/scripts/install.sh | bash`.
2. Build debug APKs (`./gradlew :app:assembleDebug :wear:assembleDebug`).
3. Run `~/.local/bin/android-simulator store update store/screenshots.yaml`.
4. Either upload (`bundle exec fastlane android update_play_screenshots` or `./gradlew :app:publishReleaseListing`)
   or open a PR with the updated PNGs so reviewers can inspect the visual diff before publishing.

After generating screenshots locally, inspect the resulting PNGs before reporting success.
