# Running on a simulator service: `android-simulator remote`

The same simulator, run by a deployed `simulator-service` (by default
[sim.coo.ee](https://sim.coo.ee)) instead of on this machine. Use it when this machine can't run
the simulator (no Java 21, no Android SDK, too little memory), when the app is already registered
on the service, or to open a pull request's build. Upstream:
[On a simulator service](https://github.com/yschimke/android-simulator/blob/main/docs/SIMULATOR.md#on-a-simulator-service)
and
[`SIMULATOR_SERVICE.md`](https://github.com/yschimke/android-simulator/blob/main/docs/SIMULATOR_SERVICE.md).

**Availability.** `android-simulator remote` ships from v0.23.0. The MCP tools do not start sessions
there: drive one from a shell, or through the session daemon (`start --server`). They can join one the
person has open (`simulator_attach` with its link, [simulator.md](./simulator.md#joining-a-session-the-person-has-open)). Check
`android-simulator remote --help` before relying on a flag.

## Signing in

```sh
android-simulator remote login     # opens the service's sign-in in a browser; a token for a week
android-simulator remote whoami    # who the service takes you for
android-simulator remote apps      # what you may start ([download]: and download)
android-simulator remote logout
```

`remote login` needs a browser on this machine. The token is kept in `remote.json` under the
per-user config directory (`~/.config/android-simulator` on Linux). Where no browser can open (CI,
a cloud sandbox), set `ANDROID_SIMULATOR_TOKEN` to a login token; `--server` or
`ANDROID_SIMULATOR_SERVER` picks another service, which must use https unless it is local. If
neither works, say so: don't try to sign in some other way.

## Running there, driving it from here

```sh
android-simulator remote run confetti --mode paired          # --control stdio over the session
android-simulator remote run confetti --mode phone --window  # and a desktop window of the screens
```

`remote run <app> [--mode phone|watch|paired] [--version <tag>]` starts a session on the service
and speaks the local `--control stdio` protocol: commands on stdin, replies with your own `id`s and
events on stdout, one `ready` per device once it is live. For a shell agent the session daemon is
easier:

```sh
android-simulator start --server sim.coo.ee confetti --mode paired
android-simulator cmd --device phone tap --text Next
android-simulator cmd --device watch screenshot --path watch.png   # fetched and written here
android-simulator stop
```

- **What it may do is the service's decision.** A signed-in account gets the viewer tier: input
  and reading the screen (`tap`, `swipe`, `text`, `key`, `back`, `find`, `hierarchy`, `screenshot`,
  display settings such as `uimode`, `fontScale` and, on a phone, `posture` / `device`). The
  `ready` event lists the commands allowed; anything else is refused. Operators get the rest.
- `screenshot` with a `path` is written on this machine, never on the service. `quit` ends the
  session; `--keep` leaves it running when the command ends.
- Commands go over the session's WebSocket. Where a proxy drops WebSocket upgrades, `remote run`
  says so and falls back to REST (`--transport rest`): commands and screenshots still work, but
  **events do not arrive**, so poll with `find` / `hierarchy` instead of waiting for one.
- An idle session sleeps and wakes on the next command; a guest account has short sessions (a few
  minutes) and few starts per hour.

## Running here, from the service's APKs

```sh
android-simulator remote pull confetti --device phone -o ./apks   # checked against the service's SHA-256
android-simulator remote local confetti --mode paired [launch flags…]
```

`remote local` downloads an app's APKs to the cache and runs them as
`android-simulator <phone.apk> [--pair <watch.apk>]` would, so every local flag and the MCP tools
work. The app's operator decides whether it may be downloaded (`"download": true`).

## A pull request's build and the hosted viewer

Repositories that use android-simulator's reusable `sim-publish` workflow get a sticky PR comment
with a **Run on sim.coo.ee** link (`https://sim.coo.ee/b/<id>`) to that PR's build, visible to
accounts with write access to the repository, and gone an hour after the PR closes. PR builds also
appear under **Pull requests** in the app's version menu. A line `Simulator: <deep link>` in the PR
description (for example `Simulator: myapp://screen/settings`) opens the build at that screen;
`?start=<link>` on the `/b/<id>` URL does the same for one visit. The link must be the app's own
deep link with a scheme (no `intent:`, `file:` or `content:`). When you open a PR that changes a
screen, add that line so reviewers land on it.

Recent viewer and service features (v0.27.0–v0.32.0):

- **AI glasses display:** a phone with connected AI glasses exposes a Phone / Glasses switcher in
  the viewer; on Glasses, wheel, arrow keys, Enter and Space send `touchpad` strokes.
- **Operator Logcat & panels:** operator-tier sessions include a Logcat control panel (latest 3,000
  lines per device, level/text filters); multi-device sessions group the "Add a control panel" menu
  by device.
- **Scenario recording:** the viewer's **Record scenario** button captures interactive steps as a
  replayable `--scenario` YAML ([simulator-qa.md](./simulator-qa.md#scenarios-recording-crash-matching-and-androidtest-export)).
- **Live camera & microphone:** when an app opens the camera or starts recording audio, the browser
  viewer prompts the person to share their own camera or microphone while streaming.
- **Service health:** `GET /status` (human) and `GET /status.json` (monitor JSON), plus
  `GET /version` and `GET /healthz`.
