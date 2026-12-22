# Wear OS in the simulator: system UI, ambient mode and the Data Layer

The Wear half of [simulator.md](./simulator.md). A Wear APK (a required
`android.hardware.type.watch` feature) launches on a 454×454 round display with the crown as
`rotary`; this page covers what goes around the app. Upstream reference:
[Wear system UI](https://github.com/yschimke/android-simulator/blob/main/docs/SIMULATOR.md#wear-system-ui),
[Screen power and ambient mode](https://github.com/yschimke/android-simulator/blob/main/docs/SIMULATOR.md#screen-power-and-ambient-mode),
[A paired phone and watch](https://github.com/yschimke/android-simulator/blob/main/docs/SIMULATOR.md#a-paired-phone-and-watch),
and the design doc
[`SIMULATOR_DATALAYER.md`](https://github.com/yschimke/compose-ai-tools/blob/main/docs/design/SIMULATOR_DATALAYER.md).

Everything here except `--pair` is newer than CLI v2.75.0: check `android-simulator --help`.
Over MCP, `simulator_launch` takes `pair` (the Wear APK) or `pairModule` (with `project`),
`dataLayer: "agent"` and `fingerprint`;
`simulator_command`, `simulator_screenshot`, `simulator_logs`, `simulator_restart`,
`simulator_reload` and `simulator_update` take `device: "watch"`; and `simulator_command` takes
`dataLayer`, `companion`,
`screen`, `ambient`, `tilt`, `wake`, `palm` and `sleep`, and the system UI commands (`rotary`,
`home`, `launcher`, `notifications`, `ongoing`, `tiles`, `watchface`, `clock`, `health`,
`weather`, `quickSettings`). `simulator_launch` takes `launcher`, `tiles`, `widgets`, `watchface`,
`dwfRuntime` and `themeFromWatchface`; `simulator_watchface_snapshot` returns the face's status
and a PNG in one call. From v0.26.0 `simulator_command` also names `whs`, `wearComplications`
and `controls`; up to v0.25.0 use `android-simulator cmd` if your host refuses them.

| You want to check | Use |
| --- | --- |
| a screen of the app | a [compose-preview/references/wear-ui.md](https://github.com/yschimke/skills/blob/main/skills/compose-preview/references/wear-ui.md) preview render (cheaper) |
| navigation, the crown, the whole app | `launch wear.apk --control stdio`, `rotary` |
| tiles, Wear Widgets, notifications, ongoing activities | the app's widgets are added by default; `--launcher` / `--tile <service>` |
| the app's watch face or a Watch Face Format face, complications | `--watchface <apk>`, `watchface` {op} ([below](#watch-faces-and-complications)) |
| the app's ambient UI, or that it pauses when the screen sleeps | `ambient`, `palm`, `tilt` |
| phone ↔ watch sync with both real apps | `phone.apk --pair wear.apk`, or `--project <dir> --module :androidApp --pair-module :wearApp` |
| one app's sync against scripted peer data or errors | `--data-layer agent` |
| a `ChannelClient` stream or file transfer | `--pair`, or `--data-layer agent` with `channelOpen` / `channelWrite` |
| a companion-device association (`CompanionDeviceManager.associate`) | `companion` |

## The watch face, tiles and notifications

**Added by default.** As a person would after installing it, the watch puts the app's Wear Widgets
in its carousel and binds each of its complication data sources to a slot of the watch face when
the session starts, so a Wear app that has either gets the system UI below without `--launcher`.
Tiles stay on the carousel's add page (`tiles {op:"add"}`). `--no-auto-surfaces` adds neither and
leaves the launch as it was; `--tile` chooses the carousel's contents itself. The `wear-widgets`
and `wear-watchface` control panels (`controls`) switch them while the app runs.

`--launcher` on a Wear app (or any `--tile <service>`, repeatable) puts a Wear OS system UI under
it: a demo watch face at the bottom of the back stack, with the launcher, notification stream,
tiles carousel and quick settings around it. Leaving the app stops it and coming back restarts
it, as on a watch; `info` reports the `surface` (`watchface`, `launcher`, `notifications`,
`tiles`, `quickSettings`, `app`).

| On a watch | Command |
| --- | --- |
| Home, back from the app's root | `home`, `key HOME` |
| the side button: the launcher | `key STEM_PRIMARY`, `launcher` {`label`? / `component`? / `index`?} |
| swipe up: the notification stream | `notifications {op:"open"}` |
| swipe left / right: the tiles carousel | `tiles {op:"next" / "prev" / "show"}` |
| swipe down: quick settings | `quickSettings` {`airplane`?, `wifi`?} |

```
→ {"cmd":"tiles","op":"add","component":".tile.WorkoutTileService"}
→ {"cmd":"health","heartRate":142,"steps":5400}        # tiles and widgets redraw with it
→ {"cmd":"screenshot","path":"/tmp/tile.png"}
→ {"cmd":"notification","key":"7","op":"reply","text":"On my way"}
```

Tiles are bound and rendered with the protolayout renderer (a `LoadAction` re-requests the tile, a
`LaunchAction` starts its activity); Wear Widgets (Glance Wear) share one carousel page. `health`
sets the Health Services values tiles and widgets read. Notifications are drawn from their extras
as Wear draws them (actions, `WearableExtender`, inline-reply choices), and `notification` {`key`,
`op`: `tap` / `action` / `reply` / `dismiss` / `snooze`} acts on one; `notifications` without
`op` also says when a watch would hide one (`hiddenBecause`: a blocked channel,
`POST_NOTIFICATIONS` denied — media session players are shown without it, matching Android 13's
exemption). `ongoing` lists and taps `androidx.wear.ongoing` activities. System
views carry `sim:id/…` resource ids (`tile`, `notification_card`, `launcher_item`, …), so `find`
and `tap` reach them too.

Limits: `TileUpdateRequester` is not wired (use `tiles {op:"refresh"}`). A widget is drawn as
its container, at the provider's `preferredType` (small or large), with no card around it.

For Google Play Wear OS store screenshots (WO-G5: 454×454 1:1 square circular crop on solid
`#000000` black, 24-bit no-alpha PNG, no bezel or captions), use `android-simulator store`: see
[simulator-store-screenshots.md](./simulator-store-screenshots.md).

### Watch faces and complications

`watchface {op:"set"}` (or `launch --watchface <apk|pkg|component>`) replaces the demo face with an
androidx `WatchFaceService` face or a Watch Face Format (`watch_face_info.xml`) face. A WFF face
runs on Google's `DeclarativeWatchFaceRuntime.apk` when it is cached (`android-simulator
dwf-runtime pull --from-adb` from a Wear emulator), else compiled to Remote Compose in-process
(`--dwf-runtime auto`, the default for `launch <wff.apk>`).

```
→ {"cmd":"watchface","op":"complication","slot":0,"component":".complication.StepsDataSource"}
→ {"cmd":"health","steps":8200,"stepGoal":10000}       # WFF [STEP_PERCENT] and the source follow
→ {"cmd":"clock","time":"10:10","frozen":true}
→ {"cmd":"watchface","op":"status"}                     # face, slots and their values, palette
→ {"cmd":"screenshot","path":"/tmp/face.png"}
```

- `watchface` ops: `status`, `set` / `unset`, `render`, `config` (user style, `flavor`),
  `complication` / `uncomplication` (a data source in this APK, or one `--install`ed beside it;
  without `component`, an inline fake with `type`, `text`, `title`, `value`, `min`, `max`), `tap`,
  `theme`, and `push` / `pushed` / `removePush` for Watch Face Push.
- `clock` (which from v0.31.0 works on every form factor, including `set` and `advance`), `health`,
  `weather` and `accel` drive what a face shows (time, steps and heart rate, `[WEATHER.*]`, tilt).
- A `ComplicationDataSourceUpdateRequester` push (the `wear-complications` plugin, API 34+) has the
  face ask the source again; `{"cmd":"wearComplications"}` lists the active slots and what each app
  pushed. Only sources in the watch's own process count as active.
- The face's palette becomes the watch's dynamic Material 3 colors (`--no-theme-from-watchface`
  turns that off).
- `--scenario <file.jsonl>` replays steps headlessly with snapshots and `expect` checks, and
  writes `report.json` (exit 2 on a failed step).

**Back** on a watch: an app that opted in to `android:enableOnBackInvokedCallback` gets Back
through its `OnBackInvokedCallback`, which is how `SwipeDismissableNavHost` and Horologist pop one
screen; others get `KEYCODE_BACK`. The `back` reply's `via` says which path ran. An edge `swipe` is
a plain touch: `SwipeToDismissBox` handles it in a window that has not opted in, but an opted-in
window gets no predictive-back progress from it, so use `back`. From the launcher, notification
stream or a tile, Back returns to the watch face.

## Ambient mode and screen power

The screen is `on`, `ambient` (a watch's always-on doze) or `off`. Each change sets
`PowerManager.isInteractive()` and `Display.getState()`, broadcasts `SCREEN_OFF` / `SCREEN_ON`,
and arrives as a `screen` event. Use it to check an app's ambient layout, or that a non-ambient
app pauses and resumes properly. Works with or without `--launcher`.

- **An ambient-aware app** stays resumed and gets `onEnterAmbient` (with `burnIn` / `lowBit`),
  `onUpdateAmbient` once a simulated minute (or on `ambient {op:"update"}`) and `onExitAmbient`:
  androidx.wear `AmbientLifecycleObserver`, the legacy `AmbientModeSupport`, Horologist
  `AmbientAware`, and Wear Compose `rememberAmbientModeManager()`.
- **Any other app** is paused and stopped, and restarts on wake. **Off**, everything stops and
  screenshots are black.

| Command | Does |
| --- | --- |
| `screen` {`state`?: `on` / `ambient` / `off`, `timeoutMs`?, `alwaysOn`?, `burnIn`?, `lowBit`?} | without arguments, the state, including each ambient activity the app registered; `timeoutMs` sleeps after idle; `alwaysOn:false` makes a sleep go off |
| `ambient` {`value`?, `op`?: `update`} | Wear only: enter (`true`) or leave (`false`) ambient, toggles without `value` |
| `palm` / `sleep` | ambient on an always-on watch, off otherwise |
| `tilt` / `wake` | wake; `tilt` first fires `TYPE_WRIST_TILT_GESTURE` to its listeners |
| `key` `POWER` / `SLEEP` / `WAKEUP` | the power button; `input keyevent KEYCODE_POWER` through `shell` |

```
→ {"cmd":"screen","burnIn":true,"lowBit":true}   # details the next onEnterAmbient reports
→ {"cmd":"palm"}
← {"event":"screen","state":"ambient",…}
→ {"cmd":"screenshot","path":"/tmp/ambient.png"} # the app's ambient UI
→ {"cmd":"tilt"}
```

While the screen sleeps, the first `tap`, `swipe`, `rotary` or `key` only wakes it (the reply says
`consumed`), as on a watch. Nothing enforces ambient on the drawing: no dimming, burn-in shift or
frame-rate cap, so judge the app's own ambient UI from the screenshot.

## A paired phone and watch

`android-simulator phone.apk --pair wear.apk --control stdio` runs the watch in a second
simulator (`--pair-qualifiers` for its display) and joins the two over a simulated Wearable Data
Layer. From a Gradle workspace, `android-simulator --project <dir> --module :androidApp
--pair-module :wearApp` (or `android-simulator start ...`, MCP `pairModule`) builds both APKs in
one Gradle invocation, pairs them, and supports `reload` with `"device":"watch"`.
`DataClient`, `MessageClient`, `NodeClient` and `CapabilityClient` answer from the
simulator instead of Play services, so data items, messages, requests and capabilities reach the
other app's listeners and manifest `WearableListenerService`s.

- A command with `"device":"watch"` goes to the watch; without, to the phone. Every JSON line
  carries its `device`, and each crossing is a `datalayer` event naming the path, size and who it
  was `deliveredTo`. Every other line either simulator prints (logcat, Robolectric, stack traces)
  starts `[phone] ` or `[watch] `; over MCP, `simulator_logs {"device":"watch"}` keeps one side's.
- `ChannelClient` works between the two: `openChannel`, the streams, `sendFile` / `receiveFile`,
  `ChannelCallback`s and `CHANNEL_EVENT` services. `{"cmd":"dataLayer"}` lists the open channels.
- As with Play services, a client's `Task` is never complete when returned: it completes on a later
  turn of the main looper, so code that assumes a synchronous answer fails here as on a device.
- Each peer is a `CompanionDeviceManager` association ([below](#companion-devices)), and on the
  watch `RemoteActivityHelper.availabilityStatus` follows the peer connecting and disconnecting.
- `{"cmd":"dataLayer"}` reports the node, its peers, their capabilities and every data item.
  `{"cmd":"dataLayer","addCapability":"horologist_phone"}` (or `removeCapability`) changes this
  node's capabilities as if its `android_wear_capabilities` declared it: the way to unblock a
  peer that looks for a capability the app forgot to declare.
- Remote interactions work both ways: `RemoteActivityHelper.startRemoteActivity` opens the
  activity on the other device (on an API 34+ watch too); Horologist's `DataLayerAppHelper`
  (`isAvailable()`, `connectedNodes()`, `startRemoteOwnApp`, `installOnNode`, `startCompanion`)
  works; on the watch `RemoteAuthClient` (answered on the phone with
  `{"cmd":"dataLayer","oauthResponse":"<redirect URL>"}`), `BridgingManager` and
  `PhoneTypeHelper` work. A remote "start own app" brings the running task forward rather than
  stacking a second activity.
- The paired phone has a simulated Pixel Watch companion app, so `startCompanion` opens it and
  Horologist's Install Tile prompt opens its tile editor.
- Data items behave as Play services syncs them: a `put` with unchanged contents is reported
  `unchanged` and not re-sent, and an empty item stays empty.
- The watch gets a `TIME_TICK` every minute, so `TimeText` and other clocks move.
  `Build.DEVICE` / `Build.MODEL` name the node (`watch-sim`) rather than `robolectric`.
- `restart` / `update` with `"device":"watch"` replace the watch's simulator, the phone's without.
- Each JVM's heap defaults to an eighth of the machine (768 MB to 2 GB); `--max-heap 1g` suits
  the phone, `768m` a watch.

Not simulated: the deprecated `GoogleApiClient` APIs, and R8-minified APKs (the shadow matches the `Wearable` class by name). A watch launched without
`--pair` still has the Wear OS app's services, so `BridgingManager` binds and `RemoteAuthClient`
answers `ERROR_PHONE_UNAVAILABLE`.

## The agent as the peer

`launch app.apk --data-layer agent --control stdio` (MCP: `simulator_launch {"dataLayer":"agent"}`)
simulates the Data Layer for **one** app, phone or watch, with the agent playing every peer. It is
cheaper than `--pair`, needs only one APK, and lets you script what the other side says,
including errors and timeouts.

What the app sends arrives as a `datalayer` event of kind `send`: `type` `hello`, `message` (a
`requestId` when it is a `sendRequest`), `response`, `data`, `capabilities`, `activity` (a
`startRemoteActivity`), `oauth`, or a channel's `channelOpen` (with its `token` and `path`),
`channelData`, `channelEof` and `channelClose`, with the bytes as base64 `data`, a `text` preview, a decoded
`dataMap` when the bytes are a `DataMap`, and a data item's `assets` (base64). That is the form
`put` takes, so a captured item can be replayed as it was. A channel's life on either side is also
a `datalayer` event of kind `channel` (`state` `opened`, `data`, `inputClosed`, `outputClosed`,
`closed`, with its `channel` token). Answer with `{"cmd":"dataLayer","action":…}`:

| `action` | Arguments | The peer… |
| --- | --- | --- |
| `connect` | `node`?, `name`?, `package`?, `capabilities`?, `nearby`? | joins (`getConnectedNodes`, capability listeners) and receives the app's data items |
| `disconnect` | `node`? | leaves |
| `capabilities` | `node`?, `capabilities` | changes what it advertises |
| `put` / `delete` | `node`?, `path`, payload, `assets`? | writes or deletes a data item |
| `message` / `request` | `node`?, `path`, payload | sends a message, or a request the app answers (a `send` of type `response`) |
| `reply` | `requestId`, payload or `error`; `result` (remote activity); `responseUrl` (OAuth) | answers the app's request |
| `config` | `requestTimeoutMs` | how long the app's requests wait (default 30 s, then `TIMEOUT`) |
| `channelOpen` | `node`?, `path`, `channel`? (a token; one is made up) | opens a `ChannelClient` channel to the app (`onChannelOpened`); answers the `channel` token |
| `channelWrite` | `channel`, payload | writes bytes the app's input stream reads |
| `channelEof` | `channel` | closes its output: the app's input ends (`onInputClosed`) |
| `channelClose` | `channel`, `errorCode`? | closes the channel (`onChannelClosed`, remote close) |

A payload is `text`, `data` (base64) or `dataMap` (JSON: strings, booleans and ints bare, others
`{"type":"long"|"float"|"double"|"bytes"|"string[]"|"stringList"|…,"value":…}`). `node` defaults to
the only connected peer; with none, the app's `sendMessage` / `sendRequest` fail with
`TARGET_NODE_NOT_CONNECTED`, which is how to test the "phone not reachable" state.

```
→ {"cmd":"dataLayer","action":"connect","capabilities":["horologist_phone"]}
← {"event":"datalayer","kind":"send","type":"message","path":"/WearGrpcService/…","requestId":3,…}
→ {"cmd":"dataLayer","action":"reply","requestId":3,"error":"unavailable"}   # the error path
→ {"cmd":"dataLayer","action":"put","path":"/wear/settings","dataMap":{"theme":"dark"}}
→ {"cmd":"screenshot","path":"/tmp/watch-synced.png"}
```

```
→ {"cmd":"dataLayer","action":"channelOpen","path":"/sync/log","channel":"log-1"}
← {"id":…,"ok":true,"result":{"channel":"log-1","node":…}}
→ {"cmd":"dataLayer","action":"channelWrite","channel":"log-1","text":"line 1\n"}
→ {"cmd":"dataLayer","action":"channelEof","channel":"log-1"}    # the app's read loop ends
→ {"cmd":"dataLayer","action":"channelClose","channel":"log-1"}
```

## Companion devices

Each Data Layer peer (under `--pair` or `--data-layer agent`) is a `CompanionDeviceManager`
association with a stable MAC; on the phone a watch has `DEVICE_PROFILE_WATCH`. The `companion`
command lists the associations and sets how the app's `associate()` is answered:

- `policy: "accept"` (default) picks the first candidate: a peer, or a Bluetooth device in range
  ([simulator-network.md](./simulator-network.md)) that matches one of the request's device
  filters (address, name pattern, service UUIDs). `"reject"` refuses.
- `policy: "ask"` sends a `companion` event `{state:"chooser", request}` and waits for
  `{"cmd":"companion","answer":"accept"}` (or `"reject"`), with `address` to pick a device and
  `requestId` when several wait.
- `disassociate` (an association id) removes one.

API 33+ gets `onAssociationCreated`; on earlier APIs the chooser `IntentSender` is not driven, so
the callback's `onFailure` runs.

**`--fingerprint`.** Some apps check `Build.FINGERPRINT == "robolectric"` (Robolectric's value) to
show canned preview data and never touch the Data Layer. If the app sends nothing, launch again
with `--fingerprint <a device fingerprint>`.
