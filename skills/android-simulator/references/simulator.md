# Running a whole app: `android-simulator` (the APK simulator)

`android-simulator <app.apk>` runs an Android APK in Robolectric's simulator: a desktop
window showing the app, or, with `--control stdio`, a JSON-lines channel an agent drives. No
emulator, no device, no `adb`. The full reference (the protocol, every argument, how the dex
conversion works) is android-simulator's
[`docs/SIMULATOR.md`](https://github.com/yschimke/android-simulator/blob/main/docs/SIMULATOR.md);
this page is the agent's subset. Companion pages cover the larger areas:

- [simulator-store-screenshots.md](./simulator-store-screenshots.md): Play Store screenshots for
  Fastlane `supply` and Gradle Play Publisher (AGPP), with Google Play form-factor and Wear OS
  WO-G5 validation.
- [simulator-qa.md](./simulator-qa.md): opt-in runtime findings (`--findings`), `check` and
  pseudolocale / localization QA, screen-reader / keyboard / switch-access testing, privacy and
  Play Data Safety audits, and scenario recording / `androidTest` export.
- [simulator-wear.md](./simulator-wear.md): a Wear OS app with its watch face, tiles and
  notifications, ambient mode and screen power, a paired phone and watch, and the agent playing
  the Wearable Data Layer peer.
- [simulator-network.md](./simulator-network.md): offline, cellular, captive and VPN modes with
  the app's real traffic gated, HAR replay and per-route fault injection, Wi-Fi requests, and
  Bluetooth / BLE peripherals and GATT.
- [simulator-iterate.md](./simulator-iterate.md): the edit-run loop. `restart` and `update` in
  place, live reload from the app's Gradle project (`--project`, `reload`, `--live`), and
  `--adb`, the simulator as a device adb and Android Studio see.
- [simulator-remote.md](./simulator-remote.md): the same app on a simulator service
  (sim.coo.ee) with `android-simulator remote`, and pull requests' published builds.

**Availability.** The standalone `android-simulator` command takes the same arguments as the
older `compose-preview android-simulator` (CLI v2.75.0 onwards, still there as a deprecated alias) with the commands below, adb equivalents, form
factors, folds, multiple displays and `--pair`. The home screen (`--launcher`), the Wear system
UI, `--network` and the radios, `--data-layer agent`, Wear ambient mode, `--fingerprint`,
`--max-heap`, `--play-services`, `--firebase-emulator` / `--firebase-project`, the `ask`
permission policy, `companion`, `restart` / `update` / `--standby`, live reload (`--project`,
`reload`, `--live`), `--adb`, runtime findings (`--findings`), `store`, `privacy`, `scenario`,
`clock` fast-forward / Doze / Standby, HAR replay, `prefs`, `navigation`, `camera`, `microphone`,
`sms`, `roles`, `toasts`, `screenReader`, `focus` and `localization` live in
[yschimke/android-simulator](https://github.com/yschimke/android-simulator). The `simulator_*` MCP
tools ship in `android-simulator mcp serve` (v0.7.0+) and `compose-preview-mcp`.
Check `android-simulator --help` before relying on a flag.

## When to use it, and when not

Reach for `launch` when the question is about the **running app**, not one composable:
navigation between screens, a flow across activities, deep links, services and broadcasts,
runtime-permission branches as the app really asks for them, foldable postures, a Wear app on a
round display, or "does this APK start at all". For one composable's look, a `@Preview` render
([compose-preview skill](https://github.com/yschimke/skills/blob/main/skills/compose-preview/SKILL.md)) is cheaper, deterministic and needs no APK.

| You want to check | Launch with | Then |
| --- | --- | --- |
| a screen flow, deep link, permission branch | `--control stdio` | `tap`, `startActivity`, `permissions` (below) |
| a foldable, tablet or second display | `--device foldable`, `--display …` | `posture`, `rotate`, `displays` ([below](#devices-and-folds)) |
| app widgets, shortcuts, leaving and returning | `--launcher` (`--widget <provider>`) | `home`, `widget`, `shortcuts` ([below](#home-screen-and-widgets)) |
| the offline banner, a metered-only sync, a slow API, HAR replay or HTTP faults | `--network offline` / `cellular`, `--network-replay <file.har>` | `network`, `http` ([simulator-network.md](./simulator-network.md)) |
| a BLE scan, GATT exchange, Wi-Fi connect request | `--control stdio` | `bluetooth`, `wifi` ([simulator-network.md](./simulator-network.md)) |
| a Wear app's tiles, notifications, ambient UI | `--launcher`, `--tile <service>` | `tiles`, `notification`, `ambient` ([simulator-wear.md](./simulator-wear.md)) |
| phone ↔ watch sync, both apps | `phone.apk --pair wear.apk` | `"device":"watch"` ([simulator-wear.md](./simulator-wear.md#a-paired-phone-and-watch)) |
| one side of the sync, with scripted peer data | `--data-layer agent` | `dataLayer` actions ([simulator-wear.md](./simulator-wear.md#the-agent-as-the-peer)) |
| a permission's deny, rationale or "don't ask again" path | `--control stdio` | `permissions {policy:"ask"}`, then `answer` ([below](#runtime-permissions)) |
| the app's "Play services missing / outdated" path | `--play-services none` / `outdated` | `playServices` ([below](#google-play-services)) |
| sign-in: saved passwords, passkeys, Sign in with Google, a biometric prompt | `--control stdio` | `credentials`, `auth`, `biometric` ([below](#sign-in-credentials-and-backup)) |
| a move to a new phone: backup rules, zero-tap sign-in restore | `--screen-lock` | `backup`, `restore`, `restoreCredential` ([below](#sign-in-credentials-and-backup)) |
| Google sign-in with several accounts, legacy `GoogleSignIn`'s picker and consent | `--control stdio` | `auth` `accounts`, `picker: "ask"`, `answer` ([below](#sign-in-credentials-and-backup)) |
| time-dependent flows, alarms/WorkManager, Doze or App Standby | `--control stdio` | `clock`, `idle`, `standby` ([below](#clock-doze-and-app-standby)) |
| SharedPreferences / DataStore (Preferences + Proto), Jetpack Navigation, toasts | `--control stdio` | `prefs`, `navigation`, `toasts` ([below](#inspecting-state-prefs-navigation-and-toasts)) |
| phone camera / QR scanner, microphone recording, SMS or default roles | `--control stdio` | `camera`, `microphone`, `sms`, `roles` ([below](#camera-microphone-sms-and-roles)) |
| runtime defects, localization / pseudolocales, screen reader / keyboard focus, privacy | `--findings all`, `check`, `privacy`, `--screen-reader` | `findings`, `localization`, `screenReader`, `focus`, `privacy` ([simulator-qa.md](./simulator-qa.md)) |
| Play Store screenshots (Fastlane `supply` or AGPP) | `android-simulator store init` / `update` | `store validate` ([simulator-store-screenshots.md](./simulator-store-screenshots.md)) |
| bug repro recording and `androidTest` export | `--record repro.yaml`, `--scenario repro.yaml` | `android-simulator scenario export` ([simulator-qa.md](./simulator-qa.md#scenarios-recording-crash-matching-and-androidtest-export)) |
| a plugin's simulated state: location, Health Services, billing, Cast, … | `--control stdio` | `controls` ([below](#plugins-and-control-panels)) |
| media playback, its volume, what it played | `--control stdio` | `audio` ([below](#audio)) |
| Firebase Auth/Firestore/RTDB/Storage/Functions, FCM, Remote Config | `--firebase-emulator auto` or `firebase.json` | `firebase` ([below](#firebase)) |
| a code or resource edit, running | `--project <dir>` | `reload`, or `--live` ([simulator-iterate.md](./simulator-iterate.md#iterate-on-an-app-live-reload)) |
| a cold start with existing data, a rebuilt APK | `--control stdio` | `restart`, `update` ([simulator-iterate.md](./simulator-iterate.md#restart-and-update)) |
| an adb-only tool or Android Studio against it | `--adb` | `adb install`, `adb shell` ([simulator-iterate.md](./simulator-iterate.md#as-a-device---adb)) |
| no Java 21 or SDK here, or an app hosted on sim.coo.ee | `android-simulator remote run <app>` | the same commands ([simulator-remote.md](./simulator-remote.md)) |

What it cannot do (condensed from upstream's Constraints):

- **Little native code** (`.so`): a library with a host build in android-simulator's
  `host-natives` index (Compose's graphics-path, AndroidX sqlite-bundled and Ink, zstd-jni, JNA,
  libsignal, Rive, Filament, …) runs on it; any other `System.loadLibrary` throws, and the
  control channel sends an `error` event with `kind: native`. On a Linux x86_64 host, a React
  Native APK runs on its **own** x86_64 libraries by default (`ANDROID_SIMULATOR_BIONIC=off` turns
  that off). Flutter and Unity do not run: `--blockers` lists what an APK uses that the simulator
  cannot run, frameworks first, and exits. **No real Google Play services**: Play services is reported
  installed ([below](#google-play-services)), and its common clients are simulated in its place
  (sign-in, Block Store, Restore Credentials, location, Maps, Cast as MediaRouter routes, and more),
  not run. The Data Layer is simulated only under `--pair` or `--data-layer agent`. Firebase works
  against the real Local Emulator Suite (`--firebase-emulator`) plus local FCM, Remote Config,
  Analytics and Crashlytics support ([below](#firebase)). **No hardware GPU / video codecs**:
  phone cameras (`camera`), microphones (`microphone`), and software EGL10 / `GLSurfaceView` /
  GLES20 setup work, but there is no hardware GPU rendering or video decode/encode (`MediaMuxer`).
- **One process, one task.** `am force-stop` / `pm clear` are partial: the `Application` and its
  singletons live on. For a truly clean start, `restart` (with `"keepData":false` for a clean
  install; [simulator-iterate.md](./simulator-iterate.md#restart-and-update)).
- **Little system UI**: share sheets and other system-only intents arrive as an `error` event;
  the Wi-Fi and Bluetooth dialogs and settings panels are answered for you. A phone's home screen
  and widgets exist only with `--launcher`; a Wear app with widgets or complications gets the
  watch's system UI by default ([simulator-wear.md](./simulator-wear.md)).
- **No bindings to other packages' services** (Play services); an `--install`ed app beside the
  first is a separate simulator. Split sets (`.apks`, `.apkm`, `.xapk`, a directory of splits) are
  merged at launch.
- **Fidelity**: Robolectric's native graphics, close to a device but not pixel-identical. Stack
  traces show `Unknown Source` for app frames.
- **XR** runs in Home Space only (2D fallbacks; no `Subspace`, Full Space or 3D). **AI glasses**
  (Glimmer) show their display in CLI desktop, remote and service windows with touchpad and D-pad
  input, but have no glasses-specific sensors.

## Quick start

```sh
android-simulator app-debug.apk                               # a window, mouse and keyboard
android-simulator start app-debug.apk                         # background session daemon (for shell tools)
android-simulator cmd tap --text "Settings"                   # one-shot command against the session
android-simulator app-debug.apk --control stdio               # raw JSON-lines control channel (headless)
android-simulator app-debug.apk --control stdio --window      # raw control channel with a window
android-simulator app-debug.apk --prepare                     # convert and cache only
android-simulator app-debug.apk --launcher                    # over a home screen, with widgets
android-simulator app-debug.apk --network offline             # start with no network
android-simulator app-debug.apk --firebase-emulator auth      # auto-start Firebase Auth emulator
android-simulator phone.apk --pair wear.apk --control stdio   # a phone and its watch, paired
android-simulator --project ~/src/myapp --module :androidApp --pair-module :wearApp # build & pair both
android-simulator wear.apk --data-layer agent --control stdio # the agent plays the phone
android-simulator --project ~/src/myapp --live --control stdio # build, then reload on save
android-simulator --adb                                       # a device adb and Studio see
```

The first launch of an APK converts its dex to JVM classes (tens of seconds, about 40 s for a
large app), cached by the APK's content; a warm launch reaches its first frame in about 7 s.
A rebuild of the same APK path reconverts only the classes that changed. `--prepare` does the
conversion ahead of time and prints the cached classes jar.

`--control stdio` is headless by default; pass `--window` so a person can watch: each tap is drawn
as a ring, each swipe as a trail, and the command along the bottom. That overlay is never in the
agent's screenshots. `--hide-agent` turns it off; `--headless` forces no window even without
`--control stdio`.

Other flags: `--form-factor phone|wear|glimmer|xr`, `--device <preset>`, `--display <spec>`
(repeatable), `--qualifiers <q>`, `--font-scale <f>`, `--sdk <n>` (default 36), `--jar <path>`,
`--no-providers`, `--java <jdk>`, `--verbose`; `--model <m>` (`Build.MODEL`), `--screen-size <WxH>`
(exact pixels), `--audio host|mute|none` and `--audio-record <wav>` ([below](#audio)), `--plugin
<jar-or-dir>` and `--disable-plugin <id>` ([below](#plugins-and-control-panels)),
`--no-auto-surfaces` (Wear: don't add the app's widgets and complications); `--findings <rules>`,
`--findings-ignore <rules>`, `--screen-reader`, `--input-mode touch|screen-reader|keyboard|switch`,
`--network-replay <file.har>`, `--network-replay-miss fail|pass|error`, `--privacy-canaries`,
`--record <scenario.yaml>`, `--store-layout fastlane|gpp|agpp`, `--store-out <dir>`,
`--store-clean` / `--no-store-clean`, `--store-locale <tag>`, `--store-device <name>`; and
`--network <mode>[,airplane]`, `--launcher`, `--widget <provider>`, `--tile <service>`,
`--pair <wear.apk>`, `--pair-module <module>`, `--pair-qualifiers <q>`, `--data-layer agent`,
`--fingerprint <f>` (replaces `Build.FINGERPRINT`'s `robolectric`, which some apps check to skip
real work), `--max-heap <size>` (each simulator JVM's `-Xmx`, e.g. `1g`), `--play-services <state>`,
`--firebase-emulator <spec>`, `--firebase-project <id>`, `--standby`, `--adb`, and `--project <dir>`
with `--module`, `--pair-module`, `--variant`, `--live`, `--gradle-arg`
([simulator-iterate.md](./simulator-iterate.md)).

## Driving it over MCP

The local MCP server (`android-simulator mcp serve`, or `compose-render mcp serve`; see [compose-preview/references/mcp.md](https://github.com/yschimke/skills/blob/main/skills/compose-preview/references/mcp.md#apps-in-the-simulator-simulator_)) wraps
`launch --control stdio` in these tools:

| Tool | Does |
| --- | --- |
| `simulator_launch` `{apk?, headless?, showAgent?, findings?, findingsIgnore?, screenReader?, qualifiers?, fontScale?, sdk?, java?, network?, networkReplay?, networkReplayMiss?, dataLayer?, fingerprint?, playServices?, pair?, pairModule?, pairQualifiers?, install?, firebaseEmulator?, firebaseProject?, standby?, project?, module?, variant?, live?, gradleArgs?, adb?, formFactor?, launcher?, widgets?, tiles?, displays?, watchface?, dwfRuntime?, themeFromWatchface?}` | starts one and waits for `ready`: a simulator id, the package, display size, first activity; with `adb`, the `device` (serial, ports) too. `apk` is required unless `project` or `adb` is given |
| `simulator_attach` `{link?, session?, name?}` | joins a session the person already has open, instead of launching one ([below](#joining-a-session-the-person-has-open)) |
| `simulator_command` `{simulator?, device?, cmd, …}` | one control command, arguments beside `cmd`; returns `result` plus the `events` since the last call |
| `simulator_screenshot` `{simulator?, device?, path?}` | the display as an image; with `path`, written to disk instead of inlined |
| `simulator_logs` `{simulator?, device?, contains?, lines?}` | the latest lines it logged (the app's logcat, Robolectric, stack traces), plus the events since the last call |
| `simulator_restart` `{simulator?, device?, keepData?}`, `simulator_update` `{apk, device?, keepData?}` | the app in a fresh JVM, its data kept ([simulator-iterate.md](./simulator-iterate.md#restart-and-update)) |
| `simulator_reload` `{simulator?, device?, files?, full?, keepData?}` | with `project`: compile the edit (through the preview build when `files` names it) and hot-swap or restart on the changed classes; `device: "watch"` reloads `pairModule` ([simulator-iterate.md](./simulator-iterate.md#iterate-on-an-app-live-reload)) |
| `simulator_adb` `{simulator?, args \| command, output?, timeoutMs?}` | with `adb`: runs the SDK's `adb -s <serial>` against it; `exitCode`, `stdout` (or bytes written to `output`), `stderr`, events ([simulator-iterate.md](./simulator-iterate.md#over-mcp-simulator_adb)) |
| `simulator_stop` `{simulator?}` | ends it; every simulator also ends with the server |
| `simulator_open` `{simulator?, device?}` | opens the interactive view (an MCP App) in hosts that show one |
| `simulator_watchface_snapshot` `{simulator?, device?}` | the watch face's status (face, palette, slots and their values) and a PNG in one call |

`network` takes the same value as `--network` (`"offline"`, `"cellular,airplane"`),
`networkReplay` / `networkReplayMiss` replay a HAR 1.2 file over OkHttp 5, `findings` /
`findingsIgnore` turn on opt-in runtime findings ([simulator-qa.md](./simulator-qa.md#runtime-findings---findings)),
`screenReader: true` enables the simulated screen reader, `"dataLayer":"agent"` makes you the
app's Data Layer peer, and `pair` (a Wear APK) or `pairModule` (with `project`) runs a paired phone
and watch under one id: `device: "watch"` addresses the watch, and `simulator_logs` with `device`
keeps one side's lines. `firebaseEmulator` (`"auth"`, `"auth,firestore"`, `"auto"`, `"auth=9099,..."`,
or a `firebase.json` path) and `firebaseProject` wire Firebase SDKs to the Local Emulator Suite.
`simulator` is optional while only one runs. A worked flow:

```
simulator_launch     {"apk":"/abs/path/app-debug.apk"}
simulator_command    {"cmd":"find","textContains":"settings"}
simulator_command    {"cmd":"tap","text":"Settings"}
simulator_command    {"cmd":"hierarchy","flat":true}         # what is on screen now, as text
simulator_command    {"cmd":"network","mode":"offline"}      # does the app show its offline state?
simulator_screenshot {"path":"/tmp/settings.png"}            # then read the file
simulator_stop       {}
```

Prefer `find` / `hierarchy` (text) over screenshots to locate things; take a screenshot only to
judge how something looks. From v0.26.0, `simulator_command`'s `cmd` list names every
control-channel command: interaction, component, permission, `shell`, display and fold, radios,
`http` (including HAR replay and per-route faults), `dataLayer`, screen power, the phone and Wear
system UI (`statusBar`, `lockScreen`, `keyboard`, `tiles`, `watchface`, `whs`, …), `backup` /
`restore`, the v0.30.0–v0.32.0 additions (`findings`, `localization`, `screenReader`, `focus`,
`privacy`, `prefs`, `navigation`, `clock`, `idle`, `standby`, `roles`, `sms`, `camera`,
`microphone`, `toasts`), and the bundled plugins' commands (`auth`, `blockstore`,
`restoreCredential`, `splash`, `glasses`, `billing`, …). The tool description gives each one's
arguments. Plugins can add commands the schema does not name; `cmd` accepts any name,
`{"cmd":"plugins"}` lists each loaded plugin's commands with their usage, and an `unknown command`
error names the ones that are loaded. On older releases where a host refuses an unlisted command,
use `android-simulator start` / `cmd` instead. Launch options with no MCP argument (`--device`,
`--max-heap`, `--model`, `--screen-size`, `--plugin`, `--audio`, `--privacy-canaries`, `--record`)
need the CLI too.

## Joining a session the person has open

When the person is already looking at the app, join that session rather than launching another: you
both drive it, and each sees what the other does. Ships after v1.21.0; if `simulator_attach` or
`android-simulator attach` is missing, update the CLI.

| Where they have it open | Join with |
| --- | --- |
| a page on sim.coo.ee or another simulator service | ask for the link from **Share with an agent** on that page, then `simulator_attach {"link":"https://sim.coo.ee/agent#…"}`, or the link on the first line of stdin to `android-simulator remote attach -` |
| this machine: an IDE, a `--desktop` window, `android-simulator start`, another agent | `simulator_attach {}`, or `android-simulator attach`; with several, `session` (or the argument) names one, and `attach --list` lists them |

Then use `simulator_command`, `simulator_screenshot` and `simulator_logs` as usual. Pass `name` (your
own name), which is what they see beside your taps.

- **Look before you act.** They can change the screen at any time. What they did arrives in `events`
  as `{"event":"input","by":"person","cmd":"tap","x":…,"y":…}` (typed text only as its `length`):
  after one, run `hierarchy` or take a screenshot again rather than trusting the last one.
- **Don't fight them for it.** If they are in the middle of something, wait for a pause or ask.
- **It is theirs.** `simulator_stop` and `quit` only leave. Ask before `clearData`, `restart` or
  anything else that loses their state.
- **The link is a secret**: don't repeat it in messages, files or commits. It works until they stop
  sharing or the session ends, and allows what their session allows; a refused command says so. On
  sim.coo.ee, logs can be read in sessions that signed-in members start themselves.
- A plain windowed launch, with neither `--desktop` nor `--control stdio`, cannot be joined.

## Driving it over stdio

When driving the simulator from shell tools without MCP (v0.9.0+), use the built-in background
session daemon instead of writing a custom stdio wrapper. It keeps `--control stdio` open over a
Unix domain socket, demultiplexes unsolicited async events, and returns `id`-matched replies:

```sh
android-simulator start app-debug.apk                 # defaults to --headless; pass --window to show it
android-simulator cmd tap --text "Open Now Playing"
android-simulator cmd --device watch hierarchy --flat
android-simulator cmd '{"cmd":"screenshot","path":"/tmp/now-playing.png"}'
android-simulator events --event datalayer            # query buffered async events
android-simulator logs --device watch --tail 100
android-simulator sessions
android-simulator stop                                # or --all / --session <name>
```

(In non-interactive shells where `~/.local/bin` is not on `PATH`, invoke
`~/.local/bin/android-simulator` directly or prepend `PATH="$HOME/.local/bin:$PATH"`.)

For direct JSON-lines integration, `--control stdio` accepts one JSON command per stdin line and
prints one JSON object per stdout line; the app's own output goes to stderr. **Closing stdin ends
the simulator**, so keep it open (a pipe or FIFO you hold, a coprocess) and wait for the `ready`
event before sending anything.

```
← {"event":"ready","info":{...}}
→ {"id":1,"cmd":"find","textContains":"now playing"}
← {"id":1,"ok":true,"result":[{...}]}
→ {"id":2,"cmd":"tap","text":"Open Now Playing"}
← {"event":"activity","state":"resumed","activity":"com.example.NowPlayingActivity",...}
← {"id":2,"ok":true,"result":{"x":183.5,"y":348,"node":{...}}}
→ {"id":3,"cmd":"screenshot","path":"/tmp/now-playing.png"}
← {"id":3,"ok":true,"result":{"width":540,"height":960,"path":"/tmp/now-playing.png"}}
→ {"id":4,"cmd":"quit"}
```

Replies are `{"id","ok":true,"result"}` or `{"id","ok":false,"error"}`; an exception the app
throws while handling a command becomes an error reply and the simulator keeps running. Events
arrive unasked: `ready`, `activity` (`resumed` / `newIntent` / `destroyed` / `stopped` /
`empty`), `service`, `providers`, `permissions`, `notification`, `display`, `log` (while
`logcat` follows), `error` for an intent nothing handles, and the newer `screen`, `datalayer`,
`wifiRequest`, `bluetoothRequest`, `bleScan`, `gatt`, `systemUi`, `companion`, `conversion`,
`reload` (with `--live`), `finding`, `navigation`, `toast`, `camera`, `microphone`, and with `--launcher` `home`,
`widget`, `shortcut` (phone) or `surface`, `tile` (watch). Commands run in order; UI-changing
ones answer after `settleMs` of simulated time (default 250, any command takes it), so a `tap`
then a `screenshot` sees the result.

**Selectors** (for `find`, `tap`, `longPress`): `text` / `desc` (exact), `textContains` /
`descContains` (case-insensitive), `resourceId` (a Compose `testTag` once the app sets
`testTagsAsResourceId`), `cls` (class-name suffix), `clickable`; plus `index` to pick among
matches. **Intents**: `{action, data, type, package, component, categories, flags, extras}`;
`component` takes `.Cls` or `pkg/cls`, `flags` names like `"CLEAR_TOP"`.

## Commands

| Family | Commands |
| --- | --- |
| Look | `screenshot` {`path`?, `display`?, `square`?, `app`?}, `hierarchy` {`flat`?, `path`?}, `find` {selector}, `nodeAt` {`x`, `y`}, `info`, `ping` |
| Input | `tap` {x,y \| selector}, `longPress`, `swipe` {x1,y1,x2,y2, `durationMs`?, `holdMs`?}, `scroll` {`x`, `y`, `vscroll`?, `hscroll`?}, `key` {`BACK` / `ENTER` / `POWER` / code / array}, `back` (reply `via`: below), `text` {`text`, `replace`?}, `rotary` (Wear crown), `wait` {`ms`} |
| Activities | `launch`, `finish`, `activities` (the back stack), `startActivity` {intent, `forceStop`?}, `forceStop`, `clearData`, `kill`, `recreate`, `savedState` |
| Services, broadcasts | `startService` / `stopService`, `bindService` / `unbindService`, `services`, `broadcast` {intent} |
| Providers, data, inspect | `query` {uri, …}, `content` {op, uri, values?}, `prefs` {`op`?: `list`/`get`/`set`/`remove`/`clear`, `store`?, `name`?, `key`?, `value`?, `field`?, `protoClass`?} ([below](#inspecting-state-prefs-navigation-and-toasts)), `navigation` {`clear`?, `display`?}, `toasts` {`clear`?}, `settings` {op, namespace, key}, `files` {op, path}, `logcat` {op}, `getprop`, `package` / `packages`, `components` |
| Notifications | `notifications` (what the app posted), `notification` {key, op: tap / action / reply / dismiss / snooze} |
| Permissions & roles | `permissions` {`policy`?: `grant`/`deny`/`ask`, `grant`?, `deny`?, `answer`?, `requestId`?, `reset`?} ([below](#runtime-permissions)), `appSettings`, `roles` {`grant`?, `revoke`?, `policy`?: `grant`/`cancel`} |
| Camera, mic, SMS | `camera` {`image`?, `video`?, `loop`?, `frame`?, `live`?, `size`?}, `microphone` {`tone`?, `audio`?, `loop`?, `samples`?, `rate`?, `live`?}, `sms` {`from`?, `body`?, `clear`?} ([below](#camera-microphone-sms-and-roles)) |
| Clock, Doze, Standby | `clock` {`set`?, `advance`?, `advanceMs`?, `freeze`?, `rate`?, `timeZone`?, `autoTime`?, `is24Hour`?, `reset`?}, `idle` {`enabled`?, `whitelist`?, `maintenance`?}, `standby` {`bucket`?} ([below](#clock-doze-and-app-standby)) |
| QA, a11y, privacy | `findings` {`since`?, `scan`?, `enable`?, `ignore`?, `rules`?, `clear`?, `reset`?}, `localization` {`allowList`?}, `screenReader` {`op`, …}, `focus` {`op`, …}, `privacy` {`scan`?, `canaries`?, `consentGranted`?, `consentLabel`?, `clear`?} ([simulator-qa.md](./simulator-qa.md)) |
| Companion devices | `companion` {`policy`?: `accept`/`reject`/`ask`, `answer`?, `requestId`?, `address`?, `disassociate`?} ([simulator-wear.md](./simulator-wear.md#companion-devices)) |
| Play services | `playServices` {`state`?: `installed`/`none`/`outdated`/`disabled`/`invalid`} ([below](#google-play-services)); per API: `auth`, `blockstore`, `restoreCredential`, `gmsLocation`, `maps`, `billing`, `playCore`, `cast`, `nearby`, `pay`, `ads`, `scanner`, `referrer`, `healthConnect` |
| Sign-in, backup | `credentials` {`policy`?: `auto`/`ask`/`cancel`, `answer`?, `save`?}, `auth` {`action`?, account fields, `authorized`?}, `biometric` {`policy`?: `ask`/`succeed`/`cancel`, `answer`?, `secure`?}, `backup` {`to`, `transport`?}, `restore` {`from`?, `transport`?} ([below](#sign-in-credentials-and-backup)) |
| Restart, reload | `restart` {`keepData`?}, `update` {`apk`, `keepData`?}, `reload` {`full`?, `keepData`?, `hotswap`?, `compile`?}, `snapshotData` {`to`} ([simulator-iterate.md](./simulator-iterate.md)) |
| adb | `shell` {`command`: an adb shell line} |
| Plugins | `plugins` (the loaded plugins and their commands), `controls` {`op`?: `list` / `set`, `panel`, `key` + `value` / `values`} ([below](#plugins-and-control-panels)) |
| Media, launch | `audio` {`mute`?, `volume`?, `record`?} ([below](#audio)), `splash` {`op`?: `state` / `show` / `hide`} ([below](#splash-screen)) |
| AI glasses | `glasses` {`active`?, `batteryLevel`?, `charging`?, `action`?: `camera`}, `touchpad` {`gesture`: `swipe_forward` / `swipe_backward` / `swipe_up` / `swipe_down` / `tap`} |
| Display, device | `qualifiers` {`+night`, `+fr-rFR`, `+en-rXA`, `+ar-rXB`}, `resize`, `device`, `rotate`, `posture`, `fontScale`, `display`, `battery`, `location`, `timezone` |
| Displays | `displays` {`action`: list / add / remove / change} |
| Network, radios | `network` {mode, wifi, data, airplane, latencyMs, kbps, block, …}, `http` {record, exchange, har, netlog, replay, routes, addRoute, clearRoutes, …}, `pcap`, `wifi` {op}, `bluetooth` {op}: [simulator-network.md](./simulator-network.md) |
| Screen power | `screen` {state}, `ambient`, `tilt` / `wake`, `palm` / `sleep`: [simulator-wear.md](./simulator-wear.md#ambient-mode-and-screen-power) |
| Data Layer | `dataLayer` {action, …} with `--pair` or `--data-layer agent`: [simulator-wear.md](./simulator-wear.md) |
| Home screen (`--launcher`) | `home`, `drawer`, `shortcuts`, `shortcut`, `widgets`, `widget` {action}, `picker` |
| Wear system UI | `home`, `launcher`, `notifications` {op}, `ongoing`, `tiles` {op}, `watchface` {op}, `clock`, `health`, `weather`, `quickSettings`, `wearComplications`: [simulator-wear.md](./simulator-wear.md) |
| End | `quit` |

**Back** goes where a device sends it. A window that opted in to the callback API
(`android:enableOnBackInvokedCallback`, API 33+) gets its `OnBackInvokedCallback` (Compose's
`BackHandler`, Navigation, Wear's `SwipeDismissableNavHost`), so one Back pops one screen; any
other window gets `KEYCODE_BACK`. The `back` reply's `via` says which: `key`,
`OnBackInvokedCallback`, `Activity.onBackPressed` or `system`. The predictive back gesture is not
simulated: use `back`, not an edge swipe, on an opted-in window.

### Runtime permissions

Requests are answered with no dialog on screen, the way a device's permission controller answers
them. What a device decides without a dialog is decided the same way, and named in each result's
`by`: `alreadyGranted`, `notInManifest`, `installTime`, `groupGranted`, `dontAskAgain`, or
`ignored` for a permission the platform drops (newer than the simulated SDK, fine location without
coarse, background location before foreground). The Android XR tracking permissions and
`ACCESS_LOCAL_NETWORK` (Android 17) are runtime permissions, asked about like any other. The rest
are the dialog's (`by: dialog`), answered by the policy:

- `grant` (the default) or `deny`: every dialog answered at once. `grant` / `deny` with names set
  per-permission answers and apply now (a deny revokes).
- `ask`: the request waits, as a `permissions` event `{state:"waiting", requestId, ask:[…]}`,
  until `permissions` with `answer`: `grant`, `deny`, `dismiss` (backed out, not counted),
  `approximate` (coarse location only), `selected` (Android 14+ partial photo access), or an
  object of permission → answer.

```
→ {"cmd":"permissions","policy":"ask"}
→ {"cmd":"tap","text":"Find nearby"}
← {"event":"permissions","state":"waiting","requestId":3,"ask":["android.permission.ACCESS_FINE_LOCATION","android.permission.ACCESS_COARSE_LOCATION"],…}
→ {"cmd":"permissions","answer":"approximate"}
← {"event":"permissions","state":"answered","requestId":3,"granted":["android.permission.ACCESS_COARSE_LOCATION"],"denied":["android.permission.ACCESS_FINE_LOCATION"],…}
```

Denials count as on a device: after one dialog deny `shouldShowRequestPermissionRationale` is
true (test the rationale UI); after two the permission is denied without asking ("don't ask
again", `dontAskAgain: true`) until `grant` (as from Settings) or `reset`. Every request ends with
a `permissions` event, `state: "answered"`, with `granted`, `denied` and per permission `by`,
`rationale` and `dontAskAgain`. `permissions` with no arguments returns the policy, waiting
requests and each permission's state. As under a device's dialog, the requesting activity is paused
while its request waits and resumed after its result.

### Google Play services

The device reports Google Play services installed (25.42), so `isGooglePlayServicesAvailable` is
`SUCCESS` and an app takes its Play-services path. Play services itself does not run: its common
clients are answered by simulated ones, each with a control command (the Commands table above),
and the Wearable Data Layer under `--pair` / `--data-layer agent`. To test the app's error paths, `launch --play-services none|outdated|disabled|invalid` (MCP
`playServices`), or while it runs `{"cmd":"playServices","state":"outdated"}`: every check then
reports `SERVICE_MISSING`, `SERVICE_VERSION_UPDATE_REQUIRED`, `SERVICE_DISABLED` or
`SERVICE_INVALID`, `getErrorDialog` builds Play services' own dialog, and the package broadcast a
device sends goes out. An app that cached an earlier answer keeps it.

### Sign-in, credentials and backup

Upstream: [Prompts, sign-in and the
keystore](https://github.com/yschimke/android-simulator/blob/main/docs/SIMULATOR.md#prompts-sign-in-and-the-keystore)
and [Backup, restore and Restore
Credentials](https://github.com/yschimke/android-simulator/blob/main/docs/SIMULATOR.md#backup-restore-and-restore-credentials).

- **Google accounts.** The device holds one or more Google accounts; the current one is what One
  Tap, Credential Manager and `AuthorizationClient` hand out. `auth` `addAccount` / `removeAccount`
  / `selectAccount` (an email) manage them, and `accounts` (a list of emails or account objects,
  the first current) replaces them all, also in a `--state` fixture:
  `{"auth":{"picker":"ask","accounts":["ada@example.com","bob@example.com"]}}`. The accounts go
  with every backup transport.
- **Legacy `GoogleSignIn`** separates the device's account from the app's sign-in, as a phone
  does: `getLastSignedInAccount` is null until the app signs in. `getSignInIntent`'s account picker
  follows `auth` `picker`: `auto` (the default) picks the current account, `cancel` backs out, and
  `ask` draws "Choose an account" over the app and raises a `prompt` event (`kind: googleSignIn`,
  `step: chooseAccount`, then `consent` for an account new to the app). Answer by tapping an
  account's email, or with `auth` `answer` (`account` with an `email`?, `continue`, `cancel`);
  `"answer":"account","consent":true` does both steps. `appSignedIn: true` (or an email) starts
  the app signed in, `action: appSignOut` signs it out, and `authorized: false` makes the account
  new to the app again.
- **Credential Manager** (API 34+): a saved password is returned to a password request (`credentials`
  `save` adds one); `{"cmd":"credentials","policy":"ask"}` makes each request a `credentials` event
  to answer. **Sign in with Google** (`GetGoogleIdOption`, `GetSignInWithGoogleOption`) is answered
  with the `auth` command's account (`simulator@example.com` by default): an ID token for the
  request's server client id and nonce. `filterByAuthorizedAccounts` finds no account until it has
  signed in once (`auth` `authorized: true` makes a returning user); `auth` `signOut` gives none.
  One Tap uses the same account.
- **Biometric and screen lock**: `biometric` answers `BiometricPrompt` (`policy` `ask` / `succeed` /
  `cancel`), and `secure: true` sets a screen lock. A launch has none: `--screen-lock` starts with
  one, the only way to give an `--instrument` / `--android-test` run one.
- **Restore Credentials** (zero-tap sign-in restoration): `CreateRestoreCredentialRequest` and
  `GetRestoreCredentialOption` work, one restore key per app; a cloud-backed key needs a screen lock
  (else `E2eeUnavailableException`). `restoreCredential` shows the keys. `--play-services outdated`
  makes the app take its no-Restore-Credentials path, as a device with Play services older than 24.22
  does.
- **Backup**: `{"cmd":"backup","to":"/tmp/set","transport":"cloud"}` writes what auto backup would
  take, by the manifest's `allowBackup`, `dataExtractionRules` (with
  `disableIfNoEncryptionCapabilities`, which needs a screen lock) or `fullBackupContent`, and lists
  every file included and excluded, with why. `transport` is `cloud`, `d2d` or `reinstall`; Block
  Store entries and restore keys go with it as that transport carries them.
- **Restore**: `{"cmd":"restore","from":"/tmp/set"}` starts the app on a new phone (a fresh JVM: an
  empty keystore, no `noBackupFilesDir`), with the set's files, Block Store and restore key back,
  and a full-backup agent's `onRestoreFinished` called first. Without `from` it backs up first.

```
→ {"cmd":"biometric","secure":true}
→ {"cmd":"backup","to":"/tmp/set","transport":"cloud"}
→ {"cmd":"restore","from":"/tmp/set"}
→ {"cmd":"restoreCredential"}
```

Check a zero-tap restore by escrowing in a device test (run it with `--android-test`, with and
without `--screen-lock`), then checking the app on a `restore`d phone is still signed in.

### Firebase

The simulator supports both **real Firebase Local Emulator Suite backends** and **local emulation**
for Firebase services without an official emulator. Upstream:
[Firebase](https://github.com/yschimke/android-simulator/blob/main/docs/SIMULATOR.md#firebase).

- **Local Emulator Suite (`--firebase-emulator`).** Pass bare service names such as
  `--firebase-emulator auth` or `--firebase-emulator auth,firestore` (reuses an already-running
  Emulator Hub if it serves those services; otherwise writes a temporary `firebase.json` cleaned
  up on exit and starts `firebase emulators:start --only ...`, falling back to
  `npx --yes firebase-tools` when `firebase` is not on `PATH`), `--firebase-emulator auto`
  (discovers running emulators via Emulator Hub `127.0.0.1:4400`), `hub=host:port`, explicit ports
  (`auth=9099,firestore=8080,database=9000,storage=9199,functions=5001`), or a `firebase.json`
  path (reuses a running Hub on its configured port, or starts `firebase emulators:start` and
  tears it down on exit). `--firebase-project <id>` overrides the project ID (defaults to
  `.firebaserc`, the APK's `string/project_id` resource from `google-services.json`, the app's
  `FirebaseOptions`, or `demo-simulator`). Bundled `FirebaseAuth`,
  `FirebaseFirestore`, `FirebaseDatabase`, `FirebaseStorage`, and `FirebaseFunctions` (including
  regional `FirebaseFunctions.getInstance("europe-west1")` clients) are wired via `useEmulator()`
  before `Application.onCreate()`. Connections to `10.0.2.2` are also rewritten to `127.0.0.1`
  automatically.
- **Control channel (`firebase`).**
  - Emulator admin: `status`, `connect`, `clear` (`service: "all"|"firestore"|"auth"|"database"`),
    `authCreateUser`, `authListUsers`, `authOobCodes`, `authVerificationCodes`, `firestoreGet`,
    `firestoreSet`, `firestoreDelete`, `databaseGet`, `databaseSet`.
  - **FCM (local IPC):** `fcmToken`, `fcmRotateToken`, `fcmSend` (delivers `RECEIVE` / `NEW_TOKEN`
    to the app's `FirebaseMessagingService`), `fcmMessages`, `fcmClear`.
  - **Remote Config, Analytics, Crashlytics:** `remoteConfigSet`, `remoteConfigGet`,
    `remoteConfigClear`, `analyticsEvents`, `analyticsClear`, `crashlytics`, `crashlyticsClear`.
- **Sign in with Google into Firebase Auth** works end to end against the Auth emulator: the
  simulator answers [Sign in with Google](#sign-in-credentials-and-backup) and the emulator accepts
  its token, which nobody signs. Real Firebase rejects it, so the app stays signed out. Launch
  with one flag — `--firebase-emulator auth` (MCP: `firebaseEmulator: "auth"`) — to auto-start the
  Auth emulator and infer the project ID from the APK's `google-services` resources, sign in, then
  `authListUsers` shows the user with a `google.com` provider. (Against an emulator you started
  yourself, pass `--firebase-emulator auth=9099 --firebase-project <id>`.)

```
→ {"cmd":"firebase","action":"authCreateUser","email":"test@example.com","password":"password123"}
→ {"cmd":"firebase","action":"firestoreSet","path":"items/1","fields":{"title":"Hello"}}
→ {"cmd":"firebase","action":"fcmSend","data":{"type":"promo"},"notification":{"title":"Hi"}}
→ {"cmd":"firebase","action":"remoteConfigSet","key":"new_home","value":true}
→ {"cmd":"firebase","action":"analyticsEvents"}
```

## adb equivalents

`{"cmd":"shell","command":"am start -a android.intent.action.VIEW -d https://…"}` runs the control
command an `adb shell` line means; a leading `adb [-s serial] shell` is dropped. One command per
line: pipes, `;` and `&&` are refused (a trailing `> file` on `screencap`, `uiautomator dump` and
`run-as … cat` is fine). The reply is `{command, result}`, JSON rather than adb's text.

| adb | Simulator |
| --- | --- |
| `am start` (`-a -d -n -f --es --ez --ei …`, `-S`, `--display <id>`) | `startActivity` |
| `am start-service` / `stopservice`, `am broadcast` | `startService` / `stopService`, `broadcast` |
| `am force-stop`, `pm clear` | `forceStop`, `clearData` (partial: one process) |
| `am stack list`, `dumpsys activity`, `dumpsys notification` | `activities`, `services`, `notifications` |
| `pm grant` / `revoke` / `reset-permissions` | `permissions` |
| `pm list packages` / `pm path` / `pm dump` | `packages` / `package` |
| `input tap` / `swipe` / `text` / `keyevent` / `draganddrop` (`-d <id>`) | `tap` / `swipe` / `text` / `key` / `swipe` with `holdMs` |
| `input keyevent KEYCODE_POWER` | `key POWER` (sleep / wake the screen) |
| `settings get` / `put` / `delete` | `settings` (`global airplane_mode_on` / `wifi_on` / `mobile_data` / `bluetooth_on`, `system font_scale`, `global animator_duration_scale` and a few others are applied) |
| `svc wifi` / `svc data`, `cmd connectivity airplane-mode`, `cmd netpolicy set restrict-background` | `network` |
| `cmd wifi status` / `start-scan` / `list-scan-results` / `connect-network`, `svc bluetooth enable` / `disable` | `wifi`, `bluetooth` |
| `dumpsys connectivity` / `wifi` / `bluetooth_manager` | `network` / `wifi` / `bluetooth` |
| `content query` / `insert` / `update` / `delete` | `content` |
| `cmd uimode night yes` / `no` | `qualifiers` `+night` / `+notnight` |
| `wm size` / `wm density` | `display` |
| `logcat -d -c -s -t -e` | `logcat` |
| `screencap -p [file]` (`-d <id>`), `uiautomator dump` | `screenshot`, `hierarchy` (JSON, not XML) |
| `run-as <pkg> ls` / `cat` / `rm` / `mkdir`, `adb pull` / `push` | `files` |
| `getprop`, `monkey -p <pkg> 1` | `getprop`, `launch` |

Device paths map to host directories, returned as `hostPath`: relative and `/data/data/<pkg>/…`
are the app's data dir, `/sdcard/…` its external storage. Not supported: `install` /
`uninstall`, `am instrument`, profiling, `dumpsys meminfo` / `gfxinfo`, `svc power` / `nfc` /
`usb`, `reboot`, `intent:` URIs, other packages' paths.

## Form factors

`launch` reads the APK's manifest and dex for the device it targets; `--form-factor` overrides the
detection, `--qualifiers` the display.

| Form factor | Detected by | Display | Extra input |
| --- | --- | --- | --- |
| phone | anything else | `w360dp-h640dp-hdpi` | |
| wear | required `android.hardware.type.watch` feature | 454×454 round (`wearos_large_round`) | `rotary` |
| glimmer | an `xr_projected` activity, or code using `androidx.xr.glimmer` | 450×394 at 160 dpi, the AI glasses emulator's projected display | `touchpad`, the glasses' D-pad |
| xr | a *required* `android.software.xr.api.*` feature (an optional one stays a phone) | `w1024dp-h640dp-large-land-night-xhdpi`, the XR emulator's Home Space panel | |
| car | a required `android.hardware.type.automotive` feature, or a Car App Library `CarAppService` with no launcher activity | `w1024dp-h768dp-land-car-mdpi` | the car host's back |

- **Wear.** `isScreenRound()` and the `watch` UI mode read as on a watch. `screenshot` is cropped
  to the circle, transparent outside it (`"square":true` keeps the corners). `rotary`
  {`delta`? (-1 scrolls down), `count`?, `intervalMs`?} turns the crown, which is what
  `ScalingLazyColumn` / `TransformingLazyColumn` scroll on; the scroll animates, so `wait` a second
  before the screenshot. The watch face, tiles, notifications, ambient mode and the Data Layer are
  on [simulator-wear.md](./simulator-wear.md). For single-screen checks,
  [compose-preview/references/wear-ui.md](https://github.com/yschimke/skills/blob/main/skills/compose-preview/references/wear-ui.md) previews are still cheaper.
- **Glimmer / AI glasses.** The app's projected activity starts instead of its phone launcher.
  Cards answer `tap`; `touchpad` {`gesture`} strokes the glasses' touchpad, so a Glimmer list moves
  its focus on `swipe_forward` / `swipe_backward` and clicks on `tap`. Launched as a phone
  (`--form-factor phone`), an app with a projected activity gets a pair of glasses connected
  (display 1): `isProjectedDeviceConnected` is true and "show on glasses" starts the projected
  activity there (`screenshot` `"display":"all"`). A stand-in for Glasses Core's Projected service
  answers `ProjectedDeviceController`; `glasses` sets its battery, active state and presses the
  camera button.
- **XR.** Home Space: spatial UI composes its 2D fallback (an `Orbiter` renders inline);
  `requestFullSpace()` answers `Unsupported`.

## Devices and folds

The emulator's extended controls. Each is a real configuration change: the top activity gets
`onConfigurationChanged` if its manifest `configChanges` covers it, and is recreated otherwise.
Each reply is the `display` object.

| Command | Arguments |
| --- | --- |
| `device` | `value`: `phone` (411×891dp), `foldable` (673×841dp, flat vertical fold, zero width), `foldable-folded`, `tablet` (1280×800dp), `desktop` (1920×1080dp); also `launch --device <preset>` |
| `resize` | `widthDp`, `heightDp`, `density`?, `posture`?, `orientation`?, `hingeDp`? (no fold unless `posture` gives one) |
| `rotate` | `value`?: `0` / `90` / `180` / `270`, `portrait`, `landscape` (default a quarter turn) |
| `posture` | `value`: `none`, `flat`, `half-opened`, `book`, `tabletop`; `orientation`?; `hingeDp`? (a hinge band, not a fold) |
| `fontScale` | `value` |
| `display` | none to read; `size` (`WxH` px or `reset`), `density` |
| `battery` | `level`?, `plugged`? (`ac` / `usb` / `wireless` / `none`), `powerSave`? |
| `location` | `lat`, `lng`, `accuracy`?, … (platform `LocationManager` only, not the fused provider) |
| `timezone` | `value` (`Asia/Tokyo`) |

Folds reach the app through **Jetpack WindowManager**, as on a device: `WindowInfoTracker` reports
one `FoldingFeature` across the middle of the window, so `currentWindowAdaptiveInfo()` sees the
posture (`isTabletop`) and hinges, and Material 3 adaptive scaffolds react. A typical foldable
check: `device foldable`, screenshot, `posture tabletop`, screenshot, `device foldable-folded`,
screenshot. Activity embedding and rear-display window areas report unsupported.

## Multiple displays

An app can present on a second screen, as a phone with a TV or monitor attached does.
`launch --display 1280x720@mdpi,name=TV` (repeatable; `type=` `external` / `virtual` / `rear`)
connects one before start, and `displays` manages them while running:

```
→ {"cmd":"displays","action":"add","name":"TV","widthDp":960,"heightDp":540,"density":"mdpi"}
← {"event":"display","state":"added","display":{"id":1,"name":"TV","type":"external",...}}
→ {"cmd":"startActivity","intent":{"component":".SecondActivity"},"display":1}
→ {"cmd":"tap","textContains":"play","display":1}
→ {"cmd":"screenshot","display":"all","path":"/tmp/shot.png"}   # shot.png, shot-display1.png
→ {"cmd":"displays","action":"remove","display":1}
```

The app hears `DisplayListener` callbacks; `external` and `virtual` displays are presentation
displays, so an `android.app.Presentation` draws there. Input, `hierarchy`, `find` and `finish`
take `display` (default display otherwise). An activity started on a display (by the app's
`ActivityOptions.setLaunchDisplayId`, or `startActivity` / `launch` with `display`) gets that
display's configuration; removing the display finishes its activities.

## Home screen and widgets

`launch --launcher` puts a home screen under a phone app, so the app can be left and returned to,
and its **app widgets** and **shortcuts** exercised the way a launcher does. Use it to check a
widget's sizes, updates and taps, or the app's behavior across `onStop` / `onRestart`, with no
emulator. `--widget <provider>` (repeatable; implies `--launcher`) starts with one placed. Upstream:
[Home screen and widgets](https://github.com/yschimke/android-simulator/blob/main/docs/SIMULATOR.md#home-screen-and-widgets).

```
→ {"cmd":"home"}                                                    # app stops; the grid shows
→ {"cmd":"widget","action":"add","provider":"TaskListWidgetReceiver"}
← {"event":"widget","state":"configuring","widgetId":1,…}           # its configure activity runs
→ {"cmd":"tap","textContains":"work"}
← {"event":"widget","state":"configured","widgetId":1,"spanX":3,"spanY":3,…}
→ {"cmd":"tap","textContains":"Work task 2"}                        # a row in the widget
← {"event":"widget","state":"updated","widgetId":1,"partial":true,"reason":"click",…}
→ {"cmd":"widget","action":"resize","widgetId":1,"spanX":4,"spanY":4}
→ {"cmd":"launch"}                                                  # the icon: the task comes back
```

- Adding a widget binds it, sends `APPWIDGET_ENABLED` / `APPWIDGET_UPDATE` to the app's receiver
  (Glance's included), runs a configure activity if there is one, and sends the size options, so
  a responsive `RemoteViews(Map<SizeF, RemoteViews>)` picks its layout. Each redraw is a `widget`
  `updated` event with a best-guess `reason` (`click`, `options`, `app`, …).
- Widget taps, Glance `actionRunCallback`s and collection rows (`RemoteViewsService` or
  `RemoteCollectionItems`) are delivered as the system delivers them.
- `shortcuts` lists static, dynamic and pinned shortcuts; `shortcut {shortcutId}` opens one.
  `requestPinAppWidget` shows a sheet answered by `widget {action:"pin", answer:"accept"}`.
- Home-screen views carry `sim:id/…` resource ids (`icon`, `widget`, `pin_accept`, …), and a
  widget's own views appear under its `widget` node, so `find` and `tap` reach both.

Limits: the app's own widgets only (one package), no notification shade, wallpaper or keyguard,
no drag between cells (`widget add` takes `cellX` / `cellY`), and the default display only. On a
Wear app, `--launcher` gives the watch's system UI instead: see
[simulator-wear.md](./simulator-wear.md#the-watch-face-tiles-and-notifications).

## Gotchas

- **Java 21.** The simulator JVM needs Java 21+ even though the CLI runs on 17. Pass `--java <jdk>`
  or set `COMPOSE_PREVIEW_SIMULATOR_JAVA` (for the MCP server, in its environment). It also needs
  an Android SDK platform's `android.jar`: `ANDROID_HOME`, or `local.properties` `sdk.dir`.
- **First run is slow.** The dex conversion takes tens of seconds per new APK, and the first use
  of an SDK level downloads Robolectric's `android-all` (about 200 MB), provisioned before the
  simulator starts so parallel launches share one download. Run `--prepare` ahead if a timeout
  matters. A rebuilt APK at the same path reconverts only the classes that changed. The cache
  is pruned to eight APKs or 2 GB, least recently used first, never one a running simulator uses.
- **Memory.** Each simulator JVM's heap is an eighth of the machine, between 768 MB and 2 GB;
  `--pair` runs two, and `--standby` a third. `--max-heap` overrides it: `1g` suits a phone app,
  `768m` a watch. The conversion itself fits in about 1 GB.
- **Keep stdin open until `ready`.** EOF on stdin ends the simulator, so `echo '{…}' | compose-preview
  launch …` exits before the app starts. Hold the pipe open and read stdout for `ready` first.
- **Use a debug APK.** A debug build works best; that is what was tested (Now in Android's demo
  flavor, Confetti with `--sdk 36`). R8-minified APKs defeat the Data Layer simulation.
- **The app skips real work under Robolectric?** Some apps check `Build.FINGERPRINT ==
  "robolectric"` and show canned preview data; pass `--fingerprint <a device fingerprint>`
  (`--model` for `Build.MODEL`).
- **Network** is the host's when online: requests go out through the host JVM, its proxy and trust
  store. The simulated network decides whether they may, and how fast
  ([simulator-network.md](./simulator-network.md)).

## Plugins and control panels

Every simulated Play services, Play Store, Health Connect and Firebase API is a plugin loaded
through android-simulator's published SPI (`ee.schimke.composeai:simulator-plugin-api`), and an app
or SDK can add its own. Upstream:
[Plugins](https://github.com/yschimke/android-simulator/blob/main/docs/SIMULATOR.md#plugins).

- `{"cmd":"plugins"}` lists the loaded plugins, their `order` and their commands.
- `--plugin <jar-or-dir>` (repeatable) loads one; a plugin packaged in a debug or `androidTest`
  APK is found without it. `--disable-plugin <id>` (repeatable or comma-separated) turns one off,
  e.g. `--disable-plugin splash-screen`.
- **Control panels** are each plugin's simulated state as controls: `location`, `fused-location`,
  `whs` (watch), `wear-watchface`, `wear-widgets`, `wear-complications`, `gms-auth`,
  `play-billing`, `gms-pay`, `gms-ads`, `gms-cast`, `gms-home`, `gms-nearby`, `gms-scanner`,
  `gms-maps`, `play-core`, `health-connect`, `firebase`, `gms-blockstore`,
  `gms-restore-credential`, `play-install-referrer`, and AI glasses. Each reports whether the app
  is using it (`active`).

```
→ {"cmd":"controls"}                                              # every panel: controls, values, active
→ {"cmd":"controls","op":"set","panel":"whs","key":"steps","value":9000}
→ {"cmd":"controls","op":"set","panel":"location","values":{"lat":51.5,"lng":-0.12}}
← {"event":"controls","panel":{…}}                                # a panel's values or activity changed
```

A panel's `action` controls are buttons (`"value"` omitted presses one) and its `status` lines are
read-only. Prefer a plugin's own command (`auth`, `billing`, `health`, …) when you know it; use
`controls` to discover what a plugin simulates and to see which ones the app actually touched.
The desktop window shows the same panels under View › Controls, and sim.coo.ee under the device.

## Audio

`AudioTrack` (Media3 / ExoPlayer's sink), `MediaPlayer` and `SoundPool` play in real time, paced at
the track's rate. With a window they play through the host's speakers (`--audio host`); headless
(`--control stdio`) they are silent but metered (`--audio mute`); `--audio none` keeps
Robolectric's no-op audio. MP3, AAC, FLAC, Opus and Vorbis decoders and an AAC encoder are in
`MediaCodecList` when `ffmpeg` is on the `PATH`; `MediaExtractor` also reads Matroska and WebM.
`audio` reports what is playing and its level, so an agent can check playback without listening:

```
→ {"cmd":"audio"}                          # state, tracks, outputs, volume, rmsDb / peakDb, nonSilentFrames
→ {"cmd":"audio","volume":10}              # STREAM_MUSIC; VOLUME_CHANGED_ACTION is broadcast
→ {"cmd":"audio","record":"/tmp/out.wav"}  # …then "record": false; or launch --audio-record <wav>
```

For recording input (`AudioRecord` / `MediaRecorder`), see `microphone` ([below](#camera-microphone-sms-and-roles)).
No video codecs or `MediaMuxer`.

## Clock, Doze and App Standby

From v0.31.0, `clock`, `idle` and `standby` control device time and background-work throttling on
every form factor:

- **`clock`**: `set` (ISO-8601 instant/date or epoch ms; ticks forward and broadcasts
  `ACTION_TIME_CHANGED`), `advance` (ISO-8601 like `P30D`, `PT2H`, `P1W`, or shorthand `30d`, `2h`)
  or `advanceMs`, `freeze` / `frozen`, `rate`, `timeZone`, `autoTime`, `is24Hour`, `reset`.
  `clock advance` moves wall time and monotonic time (`SystemClock.elapsedRealtime()`, main
  `Looper`) together, stepping chronologically through due alarms, `JobScheduler` jobs, WorkManager
  periodic work, Doze maintenance windows, DST transitions, and plugin timers (such as Play Billing
  subscription renewals/expiries). Host JDK TLS stays on real time so long jumps do not invalidate
  HTTPS certificates. A `--state` `clock:` section applies before `Application.onCreate()`.
- **`idle`** (Doze): `{enabled?, whitelist?, maintenance?}` sets `PowerManager.isDeviceIdleMode()`
  and broadcasts `ACTION_DEVICE_IDLE_MODE_CHANGED`. For non-whitelisted apps, Doze blocks network
  outside maintenance windows, defers standard alarms/jobs until a maintenance window, and
  throttles `set*AndAllowWhileIdle` alarms to once every 9 minutes.
- **`standby`**: `{bucket: active | working_set | frequent | rare | restricted}` sets
  `UsageStatsManager`'s App Standby bucket and throttles alarms and jobs to the bucket cadence.

```
→ {"cmd":"clock","set":"2026-06-01T09:00:00Z"}
→ {"cmd":"clock","advance":"P30D"}
→ {"cmd":"idle","enabled":true}
→ {"cmd":"standby","bucket":"rare"}
```

## Inspecting state: `prefs`, `navigation` and `toasts`

- **`prefs`** (v0.31.0+): inspects and live-edits `SharedPreferences` (notifying live
  `OnSharedPreferenceChangeListener`s), Jetpack Preferences DataStore
  (`files/datastore/*.preferences_pb`), and Proto DataStore (`files/datastore/*.pb`, with runtime
  Protobuf schema introspection and DataStore auto-detection). `op`: `list` (default), `get`, `set`,
  `remove`, `clear`; optional `store` (`sharedprefs` | `datastore` | `proto`), `name`, `key`,
  `value`, `field`, `protoClass`.
- **`navigation`** (v0.31.0+): reports `activity`, `activityBackStack`, Jetpack Navigation
  `controllers` (each `graph.destinations`, `current` destination, and `backStack`), active
  AndroidX `fragments`, and screen `coverage` (`destinationsVisited` / `destinationsTotal`,
  `unvisitedDestinations`, `activitiesVisited` / `activitiesTotal`, `fragmentsVisited`); `clear:
  true` resets visited counts. Each destination change also emits a `navigation` event.
- **`toasts`** (v0.32.0+): returns the toasts the app showed (last 50, oldest first, with `text`,
  `duration`, `time`; `clear: true` empties the list) and emits `toast` events as they appear.
  Robolectric draws no toast window, so toasts never appear in `screenshot` or `hierarchy`.

## Camera, microphone, SMS and roles

- **`camera`** (v0.31.0+ / v0.32.0): back (`0`) and front (`1`, mirrored) phone cameras for
  Camera2, CameraX and legacy `Camera` API — preview surfaces (15 fps), `ImageReader`
  (YUV/JPEG/RGBA, so barcode/QR scanners work), autofocus locks, and JPEG still capture. Feed an
  `image` (PNG/JPEG path; `null` for test card), a `video` (decoded by `ffmpeg`, up to 60 s,
  `loop?`), or live `frame`s (`{"base64":…}`, `live: false` to stop). Set `size` (0..1; e.g. `0.4`
  for QR/barcode scan windows). `camera` events (`state: open|closed`) let the desktop window and
  hosted viewer prompt the person to stream their own camera.
- **`microphone`** (v0.32.0): feeds `AudioRecord` and `MediaRecorder` on the device clock from a
  sine `tone` (Hz; `0` for silence), an `audio` file (decoded by `ffmpeg`, `loop?`), or live 16-bit
  LE mono PCM `samples` (`{"base64":…}`, `rate?` default 48000, `live: false` to stop).
  `microphone` events (`state: open|closed`) let the desktop window and hosted viewer prompt to
  stream the person's microphone.
- **`roles`** & **`sms`** (v0.30.0+): `roles` (`grant` / `revoke`: `sms`, `dialer`, `browser`,
  `assistant`, `call_screening`, `call_redirection`, or `android.app.role.<NAME>`; `policy`:
  `grant` | `cancel`) sets default app roles; `sms` (`from?`, `body?`, `clear?`) delivers incoming
  3GPP PDUs (`SMS_DELIVER` / `SMS_RECEIVED`) and reports `received` and `sent` messages alongside
  in-memory Telephony (`content://sms`, `content://mms`, `content://mms-sms`) and Calendar
  (`content://com.android.calendar`) providers.

## Splash screen

On API 31+ a phone launch shows Android 12's splash screen, drawn from the activity's theme
(`windowSplashScreenBackground`, the animated or launcher icon, the branding image) and taken away
when the app's first frame draws, or later if it holds it (`setKeepOnScreenCondition`). It is a
`TYPE_APPLICATION_STARTING` window: in screenshots, but never touched, so taps and `hierarchy`
reach the app beneath. `splash` events say `shown` and `hidden` (with `ms` and `reason`:
`drawn`, `transferred`, `destroyed`, `timeout`, `command`). `{"cmd":"splash","op":"show"}` holds
the resumed activity's splash up to look at until `op: "hide"`. No exit animation;
`--disable-plugin splash-screen` launches without it. Watches, cars and TVs get none.
