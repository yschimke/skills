---
name: home-assistant-dashboard
description: Improve a Home Assistant dashboard end to end - choose cards that suit the data, draft the change, see it drawn at phone size with the home's real states without a phone or emulator, and get the person's approval. Use when asked to improve, tidy, redesign or build a Home Assistant (Lovelace) dashboard or card, or to show what a dashboard change will look like.
---

# Improve a Home Assistant dashboard

Read the dashboard and its entities, draft a better one, look at it, then let the person decide. It works with any
Home Assistant. The drafting and preview tools come from [harc](https://github.com/yschimke/homeassistant-remotecompose),
an app that draws Home Assistant dashboards on phones, desktops and wall displays, and its Home Assistant integration,
Terrazzo.

## It is a real home

- **Read and draft only.** Never call a tool that acts on a device, and never press a control to see what it does: it
  may be a boiler, a lock or a garage door. Reading a state, its history or a template is fine.
- **Saving is the person's decision.** Call `apply_draft` only when they ask for that draft in their own words.
  Never save the dashboard by another route.
- **States, names, camera pictures and locations are private.** Keep them out of repositories, pull requests, issues
  and anything else that is published. Work in a scratch directory.

## 1. Read

With Home Assistant's MCP server and the Terrazzo integration: `list_dashboards`, `get_dashboard`, `find_entities`,
`get_entity_state`, `history__get_history`, `get_card_guide`. A client may put a prefix on these names. Note the
dashboard's `revision`.

Check every entity the dashboard shows. One that has been `unavailable` or `unknown` for weeks is often the most useful
thing you find: tell the person which device needs attention, and don't design round it.

## 2. Decide what it is for

Write down the one question the dashboard answers, such as "is the house warm enough, and is the heating working?".
The first phone screen should answer it. A phone opens a view with only its **first section** expanded, so the answer
goes there. Then, in order:

1. Is anything wrong, or does something need the person? Shown only when true (`conditional`).
2. What is happening now? One to four values, or the device itself.
3. What can they do about it? The few controls really used.
4. How has it been going? One or two graphs.
5. Details, on a second view or left to the dialog a tap opens.

The usual fault is a wall of equal tiles, one for each entity an integration offers. A tile earns its place if its
value changes and the person would act on it or be curious about it. Leave out what never changes (serial numbers, IP
addresses), a value already shown by another card, and sample cards.

Lay views out as `sections`, each with a `heading` and three to six cards. [Which card for what](./references/card-choice.md)
has the choice of card and the app's limits.

If the person wants a device to look like the real thing, ask `find_designs` for its main entity, and use the config
it returns. Never invent a `design_id`. Write the card as it should be: don't bend it round something one player or
launcher can't draw. Say what that place won't show instead.

## 3. Draft

Edit a copy of the **complete** config in a file, and keep every view, section and card you weren't asked to change.
Name only entities you have read; a draft that names a missing one is refused.

## 4. Look at it

[`scripts/dashboard-preview.sh`](./scripts/dashboard-preview.sh) draws the draft as the phone app does, in about five
seconds, with no phone, emulator, Android build or display. It reads files and has no connection to the home, so
nothing it does can reach a device.

1. Submit the draft: `start_edit_session` for the dashboard, or the session the person gave you, then `submit_draft`
   with the `revision` you read, the complete config and a one-line summary. This saves nothing on the dashboard.
2. Call `get_preview_data` with the `session_id`. It only reads, and answers with a short-lived link to one file: the
   draft, its entities' current states, its graphs' history and its forecasts.
3. Fetch and draw it, in a scratch directory:

   ```
   curl -fsS '<link>' -o preview-data.json
   scripts/dashboard-preview.sh --from preview-data.json --out out
   ```

   If your machine can't reach the link, call the tool again with `inline: true` and save its answer as that file.

To try a change before submitting it, add `--dashboard edited.json`: it is drawn with the same values. If it shows
entities the draft didn't, name them in the tool's `entities`. If there is no `get_preview_data`, the integration is
older: [gather the states yourself](./references/states-by-hand.md).

Then open the pictures and look:

- `view0-…-opened.png` is what the person sees first. Does it answer the question?
- `view0-…-1.png`, `-2.png` show every section open. Look for cut-off names, empty cards and repeated values.
- `report.json` names, for each card, what drew it, whether it is on the first screen and what it lacks.

Change the draft and draw it again until it's right. Try `--height 1500` to
see more on one page, `--dark`, `--font-scale 1.3`, and `--width 840` for a tablet.

On first use the script fetches the harc desktop app (about 150 MB, Linux x64) and checks its checksum. Elsewhere, install
[a desktop release](https://github.com/yschimke/homeassistant-remotecompose/releases) and the script finds it, or set
`TERRAZZO_BIN` to a build of your own. If it says the release has no preview command, the newest release is older than
the command: build the app from source, or go on with `get_draft_render` below and say you haven't seen the draft
drawn by the app.

It doesn't draw camera pictures. A private `user:` design shows as the app's own card, at that
card's height, unless you give its compiled file with `--design user:<id>=design.rc`. The full list is in
[harc's Dashboard previews](https://github.com/yschimke/homeassistant-remotecompose/blob/main/docs/dashboard-preview.md).
Tell the person about those that matter for their dashboard.

## 5. Get approval

1. **Show the pictures in the chat you share with the person**, attached so they see them there: the first screen, then
   the whole view. This is how they review a draft. Don't send them to an app to look, and don't make them ask. Make
   sure the pictures match the newest draft you submitted.
2. Beside them, say in a few lines what changed, **everything you removed**, any broken device you found, when the
   values were read, and what the preview can't show. If they want to try it
   live, give them the session's `preview_url`, which opens the draft full screen, or its `terrazzo_url` if there is no
   `preview_url`. Pass on the link the tool returned; never build one yourself.
3. If they comment, change the draft, submit it, and show the new pictures. Drafts expire after about a day, so keep
   your copy.
4. When they say to apply it, call `apply_draft` with that `draft_id`. Silence, or praise for one card, isn't that.
   Terrazzo doesn't count a picture in the chat as having seen the draft, so unless `get_edit_session` marks it `seen`,
   also pass `person_request`: their own words asking for it, quoted exactly. Never write those words for them. Where
   the tool has no `person_request`, it refuses until they have opened the draft: say so, with the link. It also refuses
   for someone who isn't an administrator, or if the dashboard has changed since. They can undo it in the app.

The exact protocol, including invite codes and card designs, is in harc's own
[`ha-dashboard` skill](https://github.com/yschimke/homeassistant-remotecompose/blob/main/skills/ha-dashboard/SKILL.md).

## When it looks wrong on the phone

The preview covers the app's dashboard screen, not Home Screen widgets or a tap's effect. For those harc has a second tool,
`scripts/session-capture.py`: it records a session in the phone app (documents, images, states and taps) and replays it
on a computer with a card, a state or a tap changed. A replayed tap is listed, never sent. See
[Session capture](https://github.com/yschimke/homeassistant-remotecompose/blob/main/docs/testing/session-capture.md).
Recording a real home is no leave to press its buttons.
