# Which card for what

Card types are Home Assistant's own unless a design is named. "The app" is
[harc](https://github.com/yschimke/homeassistant-remotecompose), which draws the same dashboards on a phone, tablet,
desktop or wall display. Its limits below were read from its code and seen in app 1.5.0 (December 2026). Check
`get_card_guide`, or a preview, before you rely on one. Home Assistant's own web page doesn't have them.

| To show | Use | Notes |
|---|---|---|
| One current value | `tile` | Two share a row on a phone. Give it a short `name`. |
| Several small related states | `glance`, or `entities` for settings | One card instead of four to eight tiles |
| A number with a known good and bad range | `gauge` with `severity` | Battery, quota, load. Not for a number with no limit. |
| A change over hours or days | `history-graph` | One to three entities |
| Something only sometimes relevant | `conditional` round the card | An error, a running job, an open door, a low battery |
| Which of these are on, or wrong | `entity-filter` | Shows only the matches |
| Heating | `thermostat`, or a thermostat design | Don't repeat its temperature in a tile |
| A garage door | A garage design round its `tile` | From `find_designs` |
| A camera | `picture-entity` | A still in the app, renewed every few minutes |
| Weather | One `weather-forecast` | It replaces most separate weather tiles |
| Lights | `tile` with the `light-brightness` feature | Or `light` when it is the only one |
| Things to act on | `todo-list`, `calendar` | |
| A sentence built from several values | `markdown` with a simple template | For one value use a tile |
| A custom (HACS) card | Avoid unless the person already uses it | The app shows most as a plain list of entities |

## Limits of the app

- **Graphs.** `history-graph` loads at most 7 days whatever `hours_to_show` says, and draws one small line per
  entity, not lines on a shared axis. `statistic` and `statistics-graph` get no data, though the card guide lists them.
- **Markdown templates** run on a subset: `if`, `set`, `states`, `state_attr`, `round`, `selectattr` and `now` work;
  `for` loops, `integration_entities` and `distance` don't.
- **`map`** is a list of names and positions. **`logbook`** shows each entity's state and when it last changed.
- **`visibility:`** on a card isn't supported. Use `conditional`, with `state` or numeric conditions; `screen`, `user`,
  `and` and `or` count as true.
- **Tile features** it doesn't know, such as `light-effect`, are left out without a word.
- **`grid_options`** sizes are used by Home Assistant's pages and the wall display, not by the phone. There, two tile,
  button or entity cards share a row and every other card takes a whole one.

## Controls

- In the app a tap on a plain tile of a light, switch, fan or valve toggles it. In Home Assistant a tap on the tile
  opens its details. Where a slip matters (a boiler plug, a water valve), set `"tap_action": {"action": "more-info"}`.
- Covers, locks and `button` entities open their details. Leave that as it is.
- Keep the controls that move something real few, apart from read-only tiles, and never first.

`float(0)` in a template hides a dead sensor: "Solar now: 0 W" while the inverter is offline. Test for `unavailable`,
or use a tile, which says so.
