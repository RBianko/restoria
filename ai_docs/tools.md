# Tools

## `tools/objedit.py`: object data editor

wc3-forge 1.0.7 rewrites a whole object file on save and guesses value types (unreal → int/real, string → int), so object edits go through `tools/objedit.py` instead. It parses the 7 object files (`w3u w3t w3b w3d w3a w3h w3q`, format versions 1–3), keeps every value as its raw stored bytes and type, and re-serializes byte-exact; only the requested entries change.

Run it with `python -I` from the repo root. The file kind comes from the extension (`--ext w3a` before the command overrides it).

| Command | Does |
| --- | --- |
| `dump <file>` | one line per modification: object, set, field, level, data pointer, type, value |
| `diff <old> <new>` | typed differences; exit 1 if any |
| `diffgit <repo> <rev> [w3a,w3u]` | typed diff of `map/war3map.*` working copy against a git revision |
| `get <file> <obj> [field] [level]` | an object's entries; `TRIGSTR_n` values also show the `war3map.wts` text |
| `set <file> <obj> <field> <level> <value>` | change one entry (preview unless `--write`) |
| `delete-field <file> <obj> <field> [level]` | remove one level, or every level when the level is omitted |
| `delete-object <file> <obj>` | remove one custom or original-modified object record |

Rules of `set`:
- An existing entry keeps its stored type and data pointer; `--type` that disagrees is refused (delete the field first to change its type).
- A new entry needs `--type int|real|unreal|string`. In `w3a/w3d/w3q` a new level > 0 copies the data pointer of the field's other levels, else needs `--data N`; level 0 uses data 0. Non-leveled files take level `0`.
- `--wts` edits the `war3map.wts` text a `TRIGSTR_n` value points to (the object file stays untouched; `\n` becomes the file's line ending). `--wts-file` overrides the default `war3map.wts` next to the object file.
- `--value-file <path>` reads a long value from a UTF-8 file. `--set N` / `--data N` disambiguate when several entries match.
- `<obj>` is the 4-letter id (custom new id or original id) or the full key from `dump` (`custom:A01K<-ACdc`) when the id is ambiguous.

Safety: every edit re-parses its output and compares it with the input plus exactly the intended change; any other difference aborts without writing. The input must round-trip byte-exact before it is edited, and the write is atomic (temp file + rename) and refused if the file changed on disk meanwhile.

Example:
```
python -I tools/objedit.py set map/war3map.w3a A01K aret 0 "Learn Deception of Death [|cffffcc00Level %d|r] (|cffffcc00E|r)" --type string
custom:A01K<-ACdc aret lvl=0 data=0 set=0: (absent) -> string='Learn Deception of Death [|cffffcc00Level %d|r] (|cffffcc00E|r)'
(preview; pass --write to save)
```

Not supported: creating new objects, changing an entry's type or data pointer in place, and field-name/metadata lookups (fields are raw 4-letter ids such as `aret`, `atp1`, `Udc1`). Tests: `tests/objedit_test.py` (run by `python3 tools/test.py`, or alone with `python -I tests/objedit_test.py`).
