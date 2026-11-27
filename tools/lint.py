import argparse
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from compare_scripts import tokenize

ROOT = Path(__file__).resolve().parent.parent
API = ROOT / "tools" / "api" / "wc3_globals.txt"
LUA_GLOBALS = {
    "_G", "_ENV", "_VERSION", "assert", "collectgarbage", "coroutine", "error", "getmetatable", "ipairs",
    "load", "math", "next", "pairs", "pcall", "print", "rawequal", "rawget", "rawlen", "rawset", "select",
    "setmetatable", "string", "table", "tonumber", "tostring", "type", "utf8", "xpcall", "os",
    "FourCC", "__jarray", "self",
}
KEYWORDS = {
    "and", "break", "do", "else", "elseif", "end", "false", "for", "function", "goto", "if", "in",
    "local", "nil", "not", "or", "repeat", "return", "then", "true", "until", "while",
}


def scan(tokens):
    defined = set()
    reads = []
    exec_funcs = []
    locals_stack = [set()]
    pending_params = False
    for i, (kind, value, line) in enumerate(tokens):
        prev = tokens[i - 1][1] if i else None
        nxt = tokens[i + 1][1] if i + 1 < len(tokens) else None
        if kind == "name" and value == "ExecuteFunc" and nxt == "(" and i + 2 < len(tokens) and tokens[i + 2][0] == "str":
            exec_funcs.append((tokens[i + 2][1][1:-1], line))
        if kind != "name" or value in KEYWORDS:
            continue
        if prev in (".", ":") or (nxt == "=" and prev in ("{", ",") and _in_table(tokens, i)):
            continue
        if prev == "local" or (prev == "," and _local_list(tokens, i)) or _is_param(tokens, i) or _for_var(tokens, i):
            locals_stack[-1].add(value)
            continue
        if prev == "function":
            if nxt not in (".", ":"):
                defined.add(value)
            continue
        if nxt == "=" and tokens[i + 2][1] != "=" if i + 2 < len(tokens) else False:
            defined.add(value)
        reads.append((value, line))
    return defined, reads, exec_funcs


def _in_table(tokens, i):
    depth = 0
    for j in range(i - 1, -1, -1):
        v = tokens[j][1]
        if v in (")", "]", "}"):
            depth += 1
        elif v in ("(", "["):
            if depth == 0:
                return False
            depth -= 1
        elif v == "{":
            if depth == 0:
                return True
            depth -= 1
    return False


def _local_list(tokens, i):
    for j in range(i - 1, -1, -1):
        k, v, _ = tokens[j]
        if v == "local":
            return True
        if not (k == "name" or v == ","):
            return False
    return False


def _is_param(tokens, i):
    for j in range(i - 1, -1, -1):
        k, v, _ = tokens[j]
        if v == "(":
            return j > 0 and (tokens[j - 1][1] == "function" or (tokens[j - 1][0] == "name" and j > 1 and tokens[j - 2][1] in ("function", ".", ":")))
        if not (k == "name" or v in (",", "...")):
            return False
    return False


def _for_var(tokens, i):
    for j in range(i - 1, -1, -1):
        k, v, _ = tokens[j]
        if v == "for":
            return True
        if not (k == "name" or v == ","):
            return False
    return False


def find_problems(text):
    tokens = tokenize(text)
    defined, reads, exec_funcs = scan(tokens)
    known = defined | LUA_GLOBALS | set(API.read_text().split())
    local_names = set()
    for i, (k, v, _) in enumerate(tokens):
        if k == "name" and (tokens[i - 1][1] == "local" or _is_param(tokens, i) or _for_var(tokens, i) or (tokens[i - 1][1] == "," and _local_list(tokens, i))):
            local_names.add(v)
    problems = {}
    for name, line in reads:
        if name not in known and name not in local_names:
            problems.setdefault(name, line)
    for name, line in exec_funcs:
        if name not in defined:
            problems.setdefault(f'ExecuteFunc("{name}")', line)
    return [f"line {line}: undefined {name}" for name, line in sorted(problems.items(), key=lambda x: x[1])]


def main():
    parser = argparse.ArgumentParser(description="Report names that are read but never defined, and ExecuteFunc targets that do not exist.")
    parser.add_argument("script", nargs="?", default=str(ROOT / "map" / "war3map.lua"))
    args = parser.parse_args()
    problems = find_problems(Path(args.script).read_text(encoding="utf-8"))
    if problems:
        print("\n".join(problems))
        print(f"{len(problems)} undefined name(s)", file=sys.stderr)
        sys.exit(1)
    print("no undefined names")


if __name__ == "__main__":
    main()
