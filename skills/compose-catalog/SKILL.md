---
name: compose-catalog
description: Look up and render library Compose components (Material 3, Wear Material 3 and other published catalogs) on the hosted preview server, with no project or local build. Use when asked what a library component looks like, to compare candidate components, or to read a published catalog render, its history or its accessibility data.
---

# Compose catalog

The hosted component catalogs (`https://preview.coo.ee/mcp`, or another `compose-render serve`
deployment) publish renders of library components. Use them for library components; use the
`compose-preview` skill for the person's own `@Preview`s.

**Never** add preview files to the person's project just to show a library component unless they
ask for one.

## The loop

1. **Find it.** `catalog_list_projects` gives the catalog ids (for example `m3`, `wear-m3`);
   `catalog_list_previews` lists a catalog's previews and their metadata.
2. **Read the published snapshot** with `resources/read`. It costs no render and needs only
   `preview` access.
3. **Render to order only when needed.** `catalog_render_preview` (with `overrides`) and
   `catalog_render_matrix` need `live` access; ask for `live` up front if you expect to re-render.
   Prefer `observe: "hash"` for sweeps and fetch pixels only for what you must look at.
4. **Say which version.** A catalog renders one fixed library version, which may differ from the
   project's `libs.versions.toml`; say so when it matters.

Every catalog read needs an access grant. If a call answers `authorization_required`, use
`request_access`, show the person the link **and** the code verbatim, then `poll_access`
([catalog-mcp.md § Getting in](./references/catalog-mcp.md#getting-in-without-leaving-mcp)). UI
Builder (`ui_builder_*`) reads need the `ui-builder-read` capability, not a scope: name every
capability the task needs in that one request (see the `compose-ui-builder` skill). Never
ask for the server's own `--token`. A connection failure before any server response is a setup
problem, not an expired grant: report it and don't clone the catalog or start a local build.

## Reference index

| Topic | Read |
| --- | --- |
| The tool surface, scopes, `resources/read` vs `catalog_render_preview`, observations, the viewer, choosing between components with a platform skill, history and flakes | [catalog-mcp.md](./references/catalog-mcp.md) |
| Getting a grant: scopes, what to ask for, `compose-render auth request`, what will not work | [server-access.md](./references/server-access.md) |

To review a catalog render against design guidelines, use the `compose-design-review` skill. To
design a screen from catalog components, use `compose-ui-builder`.
