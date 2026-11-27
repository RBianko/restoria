import argparse
import re
import sys
from collections import Counter
from pathlib import Path

TOKEN = re.compile(
    r"""
    (?P<ws>\s+)
  | (?P<longcomment>--\[(?P<eq1>=*)\[.*?\](?P=eq1)\])
  | (?P<comment>--[^\n]*)
  | (?P<longstr>\[(?P<eq2>=*)\[.*?\](?P=eq2)\])
  | (?P<str>"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*')
  | (?P<num>0[xX][0-9a-fA-F]+|\d+\.?\d*(?:[eE][+-]?\d+)?|\.\d+(?:[eE][+-]?\d+)?)
  | (?P<name>[A-Za-z_]\w*)
  | (?P<op>\.\.\.|\.\.|==|~=|<=|>=|//|::|<<|>>|[-+*/%^#&~|<>=(){}\[\];:,.])
    """,
    re.S | re.X,
)
OPENERS = {"function", "do", "then", "repeat"}
CLOSERS = {"end", "until"}


def tokenize(text):
    tokens = []
    line = 1
    pos = 0
    while pos < len(text):
        m = TOKEN.match(text, pos)
        if not m:
            raise SystemExit(f"cannot tokenize near line {line}: {text[pos:pos + 40]!r}")
        kind = m.lastgroup
        value = m.group(0)
        if kind not in ("ws", "comment", "longcomment"):
            if kind in ("longstr", "str"):
                kind = "str"
            tokens.append((kind, value, line))
        line += value.count("\n")
        pos = m.end()
    return tokens


def split_statements(tokens):
    chunks = []
    depth = 0
    paren = 0
    after_elseif = False
    current = []
    current_line = None
    for kind, value, line in tokens:
        if depth == 0 and paren == 0 and current and line != current_line and not _continues(current):
            chunks.append(current)
            current = []
        current.append((kind, value, line))
        current_line = line
        if kind == "name":
            if value == "elseif":
                after_elseif = True
            elif value == "then" and after_elseif:
                after_elseif = False
            elif value in OPENERS:
                depth += 1
            elif value in CLOSERS:
                depth -= 1
        elif value in "([{":
            paren += 1
        elif value in ")]}":
            paren -= 1
    if current:
        chunks.append(current)
    if depth != 0 or paren != 0:
        raise SystemExit("unbalanced blocks at end of file")
    return chunks


def _continues(current):
    kind, value, _ = current[-1]
    return kind == "op" and value not in (")", "]", "}")


def describe(chunk):
    values = [v for _, v, _ in chunk]
    if values[0] == "function":
        name = []
        for v in values[1:]:
            if v == "(":
                break
            name.append(v)
        return ("function", "".join(name))
    if values[0] == "local" and values[1] == "function":
        return ("function", "local " + values[2])
    return ("root", None)


def analyze(path):
    tokens = tokenize(Path(path).read_text(encoding="utf-8"))
    functions = {}
    roots = []
    for chunk in split_statements(tokens):
        kind, name = describe(chunk)
        body = " ".join(v for _, v, _ in chunk)
        if kind == "function":
            if name in functions:
                raise SystemExit(f"{path}: function {name} defined twice")
            functions[name] = (body, chunk[0][2])
        else:
            roots.append((body, chunk[0][2], chunk))
    return functions, roots


def assigned_names(chunk):
    names = set()
    values = [(k, v) for k, v, _ in chunk]
    for i, (k, v) in enumerate(values):
        if k == "name" and i + 1 < len(values) and values[i + 1][1] == "=" and (i == 0 or values[i - 1][1] not in (".", ":", "local")):
            names.add(v)
        if v == "function" and i + 1 < len(values) and values[i + 1][0] == "name":
            names.add(values[i + 1][1])
    return names


def referenced_names(chunk):
    return {v for k, v, _ in chunk if k == "name"}


def compare(old_path, new_path):
    old_funcs, old_roots = analyze(old_path)
    new_funcs, new_roots = analyze(new_path)
    problems = []

    for name in sorted(set(old_funcs) | set(new_funcs)):
        if name not in new_funcs:
            problems.append(f"function removed: {name}")
        elif name not in old_funcs:
            problems.append(f"function added: {name}")
        elif old_funcs[name][0] != new_funcs[name][0]:
            problems.append(f"function changed: {name} (old line {old_funcs[name][1]}, new line {new_funcs[name][1]})")

    old_bodies = Counter(b for b, _, _ in old_roots)
    new_bodies = Counter(b for b, _, _ in new_roots)
    for body in sorted(set(old_bodies) | set(new_bodies)):
        if old_bodies[body] != new_bodies[body]:
            problems.append(f"root statement count {old_bodies[body]} -> {new_bodies[body]}: {body[:160]}")

    if not problems:
        new_index = {}
        for i, (body, _, _) in enumerate(new_roots):
            new_index.setdefault(body, []).append(i)
        position = {}
        seen = Counter()
        for i, (body, _, _) in enumerate(old_roots):
            position[i] = new_index[body][seen[body]]
            seen[body] += 1
        writers = {}
        for i, (_, _, chunk) in enumerate(old_roots):
            for name in assigned_names(chunk):
                writers.setdefault(name, []).append(i)
        for i, (body, line, chunk) in enumerate(old_roots):
            touched = referenced_names(chunk)
            for name in touched:
                for w in writers.get(name, []):
                    if w == i:
                        continue
                    if (w < i) != (position[w] < position[i]):
                        problems.append(f"order of root statements touching {name} changed (old lines {old_roots[w][1]} and {line})")

    return problems, len(old_funcs), len(old_roots)


def main():
    parser = argparse.ArgumentParser(description="Check that two war3map.lua builds are equivalent up to comments, whitespace, function order and dependency-safe root statement order.")
    parser.add_argument("old")
    parser.add_argument("new")
    args = parser.parse_args()
    problems, nfuncs, nroots = compare(args.old, args.new)
    if problems:
        print("\n".join(problems[:200]))
        print(f"{len(problems)} difference(s)", file=sys.stderr)
        sys.exit(1)
    print(f"equivalent: {nfuncs} functions, {nroots} root statements")


if __name__ == "__main__":
    main()
