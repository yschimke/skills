# Gather the states yourself

For a Terrazzo integration without `get_preview_data`, or a home without the integration. The preview then takes the
draft, the states and the history as separate files.

1. Print the templates that read just the states the draft needs, one a line:

   ```
   scripts/dashboard-preview.sh --dashboard draft.json --states-template
   ```

2. Pass each template to Home Assistant's `render_template` tool, which only reads, and save each answer to a file just
   as it comes. For graphs, do the same with `get_history` for their entities.
3. Draw it:

   ```
   scripts/dashboard-preview.sh --dashboard draft.json --states s1.json --states s2.json --history h.json --out out
   ```

The states needn't be read again after a change to the draft, unless it shows another entity. What this way misses:
weather cards have no forecast days, graphs are drawn from averages, and an entity that only a private design reads
isn't in the templates.
