---
name: android-simulator
description: "Run an Android, Wear OS, car, XR or AI-glasses app (APK or Gradle module) in Robolectric's simulator, locally or on sim.coo.ee, with no emulator or device. Use to drive, inspect or test a running app: flows, permissions, sign-in, folds, network/HAR replay, Wear tiles/sync, live reload, androidTest, Play Store / Fastlane screenshots, runtime findings, accessibility, localization or privacy audits."
---

# Android simulator

Runs an APK on the JVM in Robolectric's simulator: a window showing the app, or a JSON-lines
control channel an agent drives. No emulator, no device, no `adb`. It ships from
[yschimke/android-simulator](https://github.com/yschimke/android-simulator).

For how one composable looks, a `@Preview` render (the `compose-preview` skill) is cheaper and
deterministic. Use the simulator when the question is about the **running app**.

## Which way in

| You have | Use |
| --- | --- |
| The `simulator_*` MCP tools | `simulator_launch`, then `simulator_command`, `simulator_screenshot`, `simulator_logs`, `simulator_stop`. See [simulator.md § Driving it over MCP](./references/simulator.md#driving-it-over-mcp). |
| A shell | `android-simulator start <app.apk>` then `android-simulator cmd tap --text "Settings"`, `events`, `logs`, `stop` (built-in background session daemon), or raw `android-simulator <app.apk> --control stdio`. See [simulator.md § Driving it over stdio](./references/simulator.md#driving-it-over-stdio). |
| A session the person already has open ("the app I'm looking at", a `https://sim.coo.ee/agent#…` link, their IDE or desktop window) | `simulator_attach`, or `android-simulator attach` / `remote attach`, joins it, and you both drive it. Don't launch your own. See [simulator.md § Joining a session the person has open](./references/simulator.md#joining-a-session-the-person-has-open). |
| No local Java 21 or Android SDK, or an app already on sim.coo.ee | `android-simulator remote run <app>` (or `start --server sim.coo.ee <app>`) drives a session on a deployed simulator service. See [simulator-remote.md](./references/simulator-remote.md). |
| Play Store screenshots (Fastlane `supply` or AGPP) | `android-simulator store init`, `store update`, `store validate` (with Play form-factor & Wear OS WO-G5 rules). See [simulator-store-screenshots.md](./references/simulator-store-screenshots.md). |
| Automated checks, runtime findings, privacy audit or recorded scenarios | `android-simulator check`, `privacy`, `--findings`, `--record`, `scenario export`. See [simulator-qa.md](./references/simulator-qa.md). |
| An app module and its androidTest suite | `./gradlew :app:simulatorDebugAndroidTest`, then read `results.json` ([simulator-tests.md](./references/simulator-tests.md)). |

The MCP tools are served by `android-simulator mcp serve` from v0.7.0+, and by
`compose-render mcp serve` before that; the tool names and arguments are the same. Check
`android-simulator --help` before relying on a flag. From v0.26.0, `simulator_command`'s schema
names every built-in command (including v0.30.0–v0.32.0 additions: `findings`, `localization`,
`screenReader`, `focus`, `privacy`, `prefs`, `navigation`, `clock`, `idle`, `standby`, `roles`,
`sms`, `camera`, `microphone`, `toasts`, and `http` HAR replay / routes) and also accepts commands
that plugins add (`{"cmd":"plugins"}` lists them). From v0.31.0, `simulator_launch` also accepts
`findings`, `findingsIgnore`, `screenReader`, `networkReplay`, and `networkReplayMiss`. On older
releases where a host refuses an unlisted command, send it with `android-simulator cmd` against a
session daemon instead.

## The loop

1. **Launch** the APK (or `project` + `module`, plus `pairModule` for a paired watch), with `headless` unless the person
   wants to watch. Add `findings: "all"` when auditing UI/runtime quality.
2. **Act** with one command per call: `tap` by text or semantic ref, `text`, `back`,
   `startActivity`, `permissions`, `posture`, `network`, `clock`, `camera`, `microphone`.
3. **Look** with `hierarchy`, `find`, `navigation`, `prefs`, or `toasts` first; take a screenshot only when you need pixels.
4. **Read logs & findings** (`simulator_logs`, `findings`) whenever a command fails, the app misbehaves, or you enabled findings.
5. **Iterate** after an edit with `simulator_reload` (or `restart` / `update`), not a new launch.
6. **Stop** the simulator when you are done. One you joined stays the person's: stopping only leaves it.

Never claim the app behaves a certain way without a command result or screenshot that shows it.

## Install / update (only if missing)

```sh
curl -fsSL https://raw.githubusercontent.com/yschimke/android-simulator/main/scripts/install.sh | bash
```

installs only the `android-simulator` command to `~/.local/bin/android-simulator` (Java 21 needed;
in non-interactive shells where `~/.local/bin` is not on `PATH`, invoke
`~/.local/bin/android-simulator` directly or prepend `PATH="$HOME/.local/bin:$PATH"`).
`android-simulator self-update` updates it. The `.deb`, `.msi`, `.dmg` and pacman packages bring
their own Java. It needs an Android SDK platform for `android.jar`; see the
[README](https://github.com/yschimke/android-simulator#downloads).

## Reference index

Read only what the task needs.

| Topic | Read |
| --- | --- |
| Drive an app, commands, adb equivalents, form factors, folds, multiple displays, home screen & widgets, permissions, Play services, sign-in & backup, Firebase, clock/Doze/Standby, `prefs`/DataStore, `navigation`, `toasts`, `camera`/`microphone`/`sms`/`roles` | [simulator.md](./references/simulator.md) |
| Play Store screenshots for Fastlane `supply` and Gradle Play Publisher (AGPP): `store init`/`update`/`validate`, multi-form-factor manifests, Wear OS WO-G5 circular black crop, CI | [simulator-store-screenshots.md](./references/simulator-store-screenshots.md) |
| QA & audits: runtime `--findings` (linked to Android skills), `check`, pseudolocales (`en-XA`/`ar-XB`) & `localization`, `screenReader`/`focus`/`--input-mode`, `privacy` / Play Data Safety, `--record`, `expect.crash`, `scenario export` | [simulator-qa.md](./references/simulator-qa.md) |
| Network modes, real-traffic gating, HAR replay & per-route fault injection (`--network-replay`, `http` routes), Wi-Fi requests, Bluetooth / BLE / GATT | [simulator-network.md](./references/simulator-network.md) |
| Wear: watch faces (androidx and Watch Face Format), complications, tiles and widgets (added by default), notifications, ambient and screen power, `--pair`, `--data-layer agent`, `ChannelClient`, companion devices | [simulator-wear.md](./references/simulator-wear.md) |
| Plugins and their control panels (`controls`, `plugins`), audio playback (`audio`), the splash screen (`splash`), AI glasses (`glasses`, `touchpad`) | [simulator.md](./references/simulator.md#plugins-and-control-panels) |
| Running on a simulator service (sim.coo.ee): `remote login`, `remote run`, `remote local`, `start --server`, PR builds, viewer Logcat/glasses/recording | [simulator-remote.md](./references/simulator-remote.md) |
| Edit-run loop: `restart`, `update`, live reload (`--project`, `reload`, `--live`), `--adb` | [simulator-iterate.md](./references/simulator-iterate.md) |
| The app's existing androidTest suite: `simulatorDebugAndroidTest`, `--instrument`, `--tests`, JSON results, `--pool`, `--shards`, AndroidX screenshot tests (`--model`, `--screen-size`) | [simulator-tests.md](./references/simulator-tests.md) |

The full upstream reference is android-simulator's
[`docs/SIMULATOR.md`](https://github.com/yschimke/android-simulator/blob/main/docs/SIMULATOR.md)
(and [`docs/STORE_SCREENSHOTS.md`](https://github.com/yschimke/android-simulator/blob/main/docs/STORE_SCREENSHOTS.md) for Play Store screenshots).
