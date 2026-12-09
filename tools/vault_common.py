import json
import os
import re
import subprocess

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
VAULT = os.path.join(ROOT, "Restoria ORPG")

GEN_START = "%% generated:start %%"
GEN_END = "%% generated:end %%"
NOTES_HEADER = "## Заметки"
STATE_FILE = ".generated.json"

owner_edits = []
moved_notes = []
_state = None

_COLOR = re.compile(r"\|c[0-9a-fA-F]{8}|\|r|\|n")
_BAD_NAME = re.compile(r'[\\/:*?"<>|#^\[\]]')


def strip_colors(text):
    return _COLOR.sub("", text or "").strip()


def tooltip_lines(text):
    return [strip_colors(part) for part in re.split(r"\|n|\n", text or "") if strip_colors(part)]


def safe_name(name):
    return _BAD_NAME.sub("", strip_colors(name)).strip()


def link(name, alias=None):
    name = safe_name(name)
    return "[[%s|%s]]" % (name, alias) if alias else "[[%s]]" % name


class Raw(str):
    pass


def _scalar(value):
    if isinstance(value, Raw):
        return str(value)
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, (int, float)):
        return repr(value) if isinstance(value, float) else str(value)
    text = str(value)
    return '"%s"' % text.replace("\\", "\\\\").replace('"', '\\"')


def dump_frontmatter(props):
    lines = ["---"]
    for key, value in props.items():
        if value is None:
            continue
        if isinstance(value, (list, tuple)):
            if not value:
                continue
            lines.append("%s:" % key)
            lines.extend("  - %s" % _scalar(v) for v in value)
        else:
            lines.append("%s: %s" % (key, _scalar(value)))
    lines.append("---")
    return "\n".join(lines) + "\n"


def _parse_frontmatter(text):
    if not text.startswith("---\n"):
        return {}, [], text
    end = text.find("\n---\n", 4)
    if end < 0:
        return {}, [], text
    block = text[4:end].split("\n")
    rest = text[end + 5:]
    order, props, current = [], {}, None
    for line in block:
        if line.startswith("  - ") and current is not None:
            props[current].append(line[4:])
            continue
        m = re.match(r"^([^:\s][^:]*):\s?(.*)$", line)
        if m:
            current = m.group(1)
            order.append(current)
            props[current] = [] if m.group(2) == "" else m.group(2)
    return props, order, rest


def _norm(value):
    if isinstance(value, (list, tuple)):
        return [_norm(v) for v in value]
    text = str(value).strip()
    if len(text) >= 2 and text[0] == text[-1] and text[0] in "\"'":
        text = text[1:-1].replace('\\"', '"').replace("\\\\", "\\")
    try:
        return repr(float(text))
    except ValueError:
        return text


def _generated_value(value):
    if isinstance(value, (list, tuple)):
        return [_norm(_scalar(v)) for v in value]
    return _norm(_scalar(value))


def load_state():
    global _state
    if _state is None:
        try:
            with open(os.path.join(VAULT, STATE_FILE), encoding="utf-8") as f:
                _state = json.load(f)
        except FileNotFoundError:
            _state = {}
    return _state


def save_state():
    if _state is not None:
        with open(os.path.join(VAULT, STATE_FILE), "w", encoding="utf-8") as f:
            json.dump(_state, f, ensure_ascii=False, indent=1, sort_keys=True)
            f.write("\n")


def read_props(rel_path):
    try:
        with open(os.path.join(VAULT, rel_path), encoding="utf-8") as f:
            return _parse_frontmatter(f.read())[0]
    except FileNotFoundError:
        return None


# An owner edit is a generated property whose note value differs from what the generator last wrote.
def find_owner_edits():
    found = []
    for rel, keys in sorted(load_state().items()):
        props = read_props(rel)
        if props is None:
            continue
        for key, last in keys.items():
            if key in props and _norm(props[key]) != last:
                found.append((rel, key, last, _norm(props[key])))
    return found


_OWNER_COMMENT = re.compile(r"\s*%%\s*claude(?:-reply)?:.*?%%", re.S)


def _key(line):
    return re.sub(r"\s+", "", line)


# Owner comments inside a generated block go back onto the same line, or to the block end if it is gone.
def _carry_comments(old_block, new_block):
    carried = []
    for line in old_block.split("\n"):
        found = _OWNER_COMMENT.findall(line)
        if found:
            carried.append((_key(_OWNER_COMMENT.sub("", line)), "".join(found)))
    if not carried:
        return new_block
    lines = new_block.split("\n")
    orphans = []
    for base, comments in carried:
        for i, line in enumerate(lines):
            if base and _key(line) == base and not _OWNER_COMMENT.search(line):
                stripped = line.rstrip()
                if stripped.startswith("|") and stripped.endswith("|") and len(stripped) > 1:
                    lines[i] = stripped[:-1].rstrip() + comments + " |"
                else:
                    lines[i] = stripped + comments
                break
        else:
            orphans.append(comments.strip())
    if orphans:
        end = lines.index(GEN_END)
        lines[end:end] = orphans
    return "\n".join(lines)


def write_note(rel_path, props, body):
    """Write a generated note. Generated keys and the generated block are replaced; hand-added
    frontmatter keys and every line outside the generated block are kept."""
    path = os.path.join(VAULT, rel_path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    generated = "%s\n%s\n%s\n" % (GEN_START, body.strip("\n"), GEN_END)
    if not os.path.exists(path):
        text = dump_frontmatter(props) + "\n" + generated + "\n" + NOTES_HEADER + "\n\n"
    else:
        with open(path, encoding="utf-8") as f:
            old = f.read()
        old_props, order, rest = _parse_frontmatter(old)
        last = load_state().get(rel_path, {})
        props = dict(props)
        for key, value in list(props.items()):
            if value is None or key not in old_props or key not in last:
                continue
            current, from_map = _norm(old_props[key]), _generated_value(value)
            if current != last[key] and current != from_map:
                old = old_props[key]
                props[key] = [Raw(v) for v in old] if isinstance(old, list) else Raw(old)
                owner_edits.append((rel_path, key, from_map, current))
        head = dump_frontmatter(props)
        extra = [k for k in order if k not in props]
        if extra:
            kept = []
            for k in extra:
                v = old_props[k]
                if isinstance(v, list):
                    kept.append("%s:" % k)
                    kept.extend("  - %s" % x for x in v)
                else:
                    kept.append("%s: %s" % (k, v))
            head = head[:-4] + "\n".join(kept) + "\n---\n"
        start, end = rest.find(GEN_START), rest.find(GEN_END)
        if start >= 0 and end > start:
            generated = _carry_comments(rest[start:end], generated)
            rest = rest[:start] + generated.rstrip("\n") + rest[end + len(GEN_END):]
        else:
            rest = "\n" + generated + rest
        text = head + rest
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    load_state()[rel_path] = {k: _generated_value(v) for k, v in props.items() if v is not None and not isinstance(v, Raw) and not (isinstance(v, list) and v and isinstance(v[0], Raw))}
    for _, key, from_map, _ in [e for e in owner_edits if e[0] == rel_path]:
        _state[rel_path][key] = from_map
    return path


def prop(props, key):
    value = (props or {}).get(key)
    return None if value is None or isinstance(value, list) else _norm(value)


def _git(*args):
    try:
        return subprocess.run(["git", *args], cwd=VAULT, capture_output=True, text=True).returncode == 0
    except FileNotFoundError:
        return False


def _move_file(old, new):
    if _git("ls-files", "--error-unmatch", "--", old):
        tmp = new + ".moving"
        if _git("mv", "--", old, tmp) and _git("mv", "--", tmp, new):
            return
    tmp = os.path.join(VAULT, new + ".moving")
    os.rename(os.path.join(VAULT, old), tmp)
    os.rename(tmp, os.path.join(VAULT, new))


# A renamed entity keeps its note: same file content under the new name (git mv when tracked), state and links follow.
def move_note(old_rel, new_rel):
    old_path, new_path = os.path.join(VAULT, old_rel), os.path.join(VAULT, new_rel)
    if os.path.exists(new_path) and not os.path.samefile(old_path, new_path):
        print("rename skipped, both notes exist: %s -> %s" % (old_rel, new_rel))
        return False
    _move_file(old_rel, new_rel)
    state = load_state()
    if old_rel in state:
        state[new_rel] = state.pop(old_rel)
    moved_notes.append((old_rel, new_rel))
    return True


def _link_pattern(name):
    return re.compile(r"(!?\[\[)((?:[^\]|#\n]*/)?)" + re.escape(name) + r"(?:\.md)?((?:#[^\]|\n]*)?(?:\|[^\]\n]*)?\]\])", re.I)


def _relink(value, patterns):
    if isinstance(value, list):
        return [_relink(v, patterns) for v in value]
    if not isinstance(value, str):
        return value
    for pattern, new in patterns:
        value = pattern.sub(lambda m: m.group(1) + m.group(2) + new + m.group(3), value)
    return value


# Any [[old]] wikilink (folder prefix, heading, alias, embed) points at the new note name.
# The stored state is relinked too: a link the export rewrote itself is not an owner edit.
def rewrite_links(renames):
    patterns = [(_link_pattern(old), new) for old, new in renames.items()]
    for keys in load_state().values():
        for key, value in keys.items():
            keys[key] = _relink(value, patterns)
    changed = []
    for folder, dirs, files in os.walk(VAULT):
        dirs[:] = sorted(d for d in dirs if not d.startswith("."))
        for name in sorted(files):
            if not name.endswith((".md", ".canvas")):
                continue
            path = os.path.join(folder, name)
            with open(path, encoding="utf-8") as f:
                text = f.read()
            new_text = _relink(text, patterns)
            if new_text != text:
                with open(path, "w", encoding="utf-8") as f:
                    f.write(new_text)
                changed.append(os.path.relpath(path, VAULT))
    return changed


def md_table(header, rows):
    out = ["| " + " | ".join(header) + " |", "|" + "---|" * len(header)]
    for row in rows:
        out.append("| " + " | ".join(str(c).replace("|", "\\|") for c in row) + " |")
    return "\n".join(out)
