# Skills

**Let your agent see your Compose UI:** <https://preview.coo.ee/start/>

**Design a new screen with an agent:** <https://ui.coo.ee/start>

## Install

Claude Code:

```text
/plugin marketplace add yschimke/compose-agent-plugins
/plugin install compose-render@compose-agent-plugins
```

(or `android-simulator@compose-agent-plugins`, `compose-ui-builder@compose-agent-plugins`; install
the ones you want, they combine).

Codex:

```sh
codex plugin marketplace add yschimke/compose-agent-plugins
```

then enable `compose-render`, `android-simulator` or `compose-ui-builder` from `/plugins`.

Antigravity (the same per-tool plugins), then restart Antigravity:

```sh
curl -fsSL https://raw.githubusercontent.com/yschimke/compose-agent-plugins/main/scripts/antigravity-install.py | python3 - --plugin compose-render --plugin android-simulator
```

Any other agent (Gemini CLI, Copilot, …), or no plugin system (Cursor and OpenCode have their own
[installers](https://github.com/yschimke/compose-agent-plugins/blob/main/docs/host-setup.md#install-per-host)):

```sh
curl -fsSL https://raw.githubusercontent.com/yschimke/skills/main/scripts/install.sh | bash
```

(installs the `compose-render` CLI, the five default skills, and the `android-simulator` CLI from
[its own installer](https://github.com/yschimke/android-simulator#install) when it is missing;
`--no-simulator-cli` skips that). Or, with Node (then install the `android-simulator` CLI yourself; its skill gives the command):

```sh
npx skills add yschimke/skills --global --yes --skill compose-preview --skill compose-ui-builder --skill compose-catalog --skill compose-design-review --skill android-simulator
```

Then ask your agent to render one of your previews. Installer flags, updating
and [other hosts](https://github.com/yschimke/compose-agent-plugins/blob/main/docs/host-setup.md)
are in [setup.md](skills/compose-preview/references/setup.md).

### Standalone CLIs

Plugins and `npx skills add` install **skills only** — they do not silently install binaries (each
plugin's onboarding skill checks for its binary and asks before running the installer). Install only
the CLIs you need:

| Tool | What it does | Install | Updates | Notes |
| --- | --- | --- | --- | --- |
| `compose-render` (`compose-preview` is its deprecated alias) | Render, inspect, and diff `@Preview` composables offline | `curl -fsSL https://raw.githubusercontent.com/yschimke/compose-ai-tools/main/scripts/install.sh \| bash -s -- --cli-only` | **Manual** (`compose-render self-update` or re-run `install.sh`); **Fixed** via `install.sh <version>` | Java 17+. |
| `compose-preview-mcp` | Local stdio MCP server behind `compose-render mcp serve` | Auto-fetched by `compose-render mcp serve` | **Auto** (refreshed daily from latest release); **Fixed** via `COMPOSE_PREVIEW_MCP_VERSION` | Java 17+. |
| `android-simulator` | Run an Android, Wear, car, or XR APK without an emulator | `curl -fsSL https://raw.githubusercontent.com/yschimke/android-simulator/main/scripts/install.sh \| bash` | **Manual** (`android-simulator self-update` or OS package manager); **Fixed** via `install.sh <version>` | Java 21+ (or `.deb`/`.msi`/`.dmg`/pacman). |
| `compose-preview-server` | Local preview server (`serve`, `browse`, `ui`, `design`, `a2ui`) | `curl -fsSL https://raw.githubusercontent.com/yschimke/compose-preview-server/main/scripts/install.sh \| bash` | **Manual** (re-run `install.sh`); **Fixed** via `install.sh <version>` | Java 17+ (Java 21 for UI Builder PNG/SVG export). |
| `compose-ui-builder` | Standalone UI Builder desktop/CLI app | `curl -fsSL https://raw.githubusercontent.com/yschimke/compose-ui-builder/main/scripts/install.sh \| bash` | **Manual** (re-run `install.sh` or desktop installer); **Fixed** via `install.sh <version>` | Optional — the hosted UI Builder and catalogs at `https://preview.coo.ee/mcp` are **Auto** (hosted) and need no local install. |

## Skills

| Skill | What it does | Installed |
|---|---|---|
| [`compose-preview`](skills/compose-preview/SKILL.md) | Render your project's `@Preview` composables to PNG and look at them, verify UI edits, compare before/after. | Default |
| [`compose-catalog`](skills/compose-catalog/SKILL.md) | Look up and render library components (Material 3, Wear M3) on the hosted catalogs, with no project. | Default |
| [`compose-design-review`](skills/compose-design-review/SKILL.md) | Review Compose UI against design guidelines and accessibility (ATF) checks. | Default |
| [`android-simulator`](skills/android-simulator/SKILL.md) | Run a whole Android, Wear, car, XR or AI-glasses app in Robolectric's simulator, locally or on sim.coo.ee, with no emulator or device (including Play Store / Fastlane screenshots, findings, accessibility, localization and privacy audits). | Default |
| [`compose-ui-builder`](skills/compose-ui-builder/SKILL.md) | Design a screen or Wear widget in the UI Builder over MCP and turn it into Compose code. | Default |
| [`compose-preview-review`](skills/compose-preview-review/SKILL.md) | Review a pull request that changes Compose UI by rendering base and head and diffing them. | Optional: `install.sh --skills compose-preview-review,compose-preview-ci`, `npx skills add yschimke/skills --skill compose-preview-review`, or `/plugin install compose-review@compose-agent-plugins` |
| [`compose-preview-ci`](skills/compose-preview-ci/SKILL.md) | Set up GitHub Actions that post before/after renders on PRs, fork PRs included. | Optional, as above |
| [`home-assistant-dashboard`](skills/home-assistant-dashboard/SKILL.md) | Improve a Home Assistant dashboard: choose cards, draft, preview at phone size with the home's real states and no phone, and get approval. | Optional: `install.sh --skills home-assistant-dashboard` or `npx skills add yschimke/skills --skill home-assistant-dashboard` |

Audit results from `compose-preview` follow the same chat summary and
evidence-link convention in every host. App-capable viewers can show measured
render details; UI Builder can show saved guideline reviews in its Issues
panel. See the
[presentation checklist](skills/compose-design-review/references/design-guidelines.md#show-the-review-and-offer-another-run).

The skills are generic and host-neutral; the harness plugins that vendor them
live in [yschimke/compose-agent-plugins](https://github.com/yschimke/compose-agent-plugins).
The CLI, Gradle plugin and renderers ship from
[yschimke/compose-ai-tools](https://github.com/yschimke/compose-ai-tools), and
the preview server and UI Builder from
[yschimke/compose-preview-server](https://github.com/yschimke/compose-preview-server).
This repo is content-only.

## Contributing

Skills live at `skills/<skill-name>/SKILL.md`, flat (no language or
topic nesting). The `name:` in the SKILL.md frontmatter must match the
directory name. See [AGENTS.md](AGENTS.md) for the full contributor
contract.

## License

[Apache 2.0](LICENSE)

## Repository merge policy

Repository settings and required checks are managed by
[yschimke/renovate-config](https://github.com/yschimke/renovate-config/tree/main/repo-policy).
Pull requests use Conventional Commit titles and squash merges. Run
`scripts/install-git-hooks.sh` to enable the same attribution checks locally.
