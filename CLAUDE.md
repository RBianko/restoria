# Project: Warcraft III map (Restoria ORPG)

- The editable map is the extracted folder `map/`; open it in wc3-forge via Open Map Folder.
- Scripts are still JASS (`map/war3map.j`); Lua conversion is a separate, deliberate step.
- Edit the map only through the wc3-forge MCP tools; never hand-edit files in `map/`.
- Wrap each series of edits in `history_begin_group` / `history_end_group`.
- After each finished task: `map_save`, then `git commit`.
- Never modify `Restoria_Orpg_v0.9_alfa.w3x` or `Restoria_Orpg_v0.9_alfa_test.w3x`: they are the untouched originals.
