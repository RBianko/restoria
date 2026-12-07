import json
import os
import re
import subprocess
import sys

from vault_common import ROOT, link, md_table, safe_name, strip_colors, write_note
from vault_items import _display_name as display_name, _objects as custom_objects, _texts as map_texts

MOBS_DIR = "4 Локации/Мобы"
BOSSES_DIR = "4 Локации/Боссы"
QUESTS_DIR = "4 Локации/Квесты"

ZONE_OVERRIDES = {
    "n00J": "Bandit Camps", "n00K": "Bandit Camps",
    "ndrd": "Bandit Camps", "ndrf": "Bandit Camps", "ndrs": "Bandit Camps", "ndrw": "Bandit Camps",
    "n5C2": "The Deadly Way", "n5C3": "The Deadly Way",
}
STOCK_NAMES = {
    "ndrd": "Draenei Darkslayer", "ndrf": "Draenei Guardian", "ndrs": "Draenei Seer", "ndrw": "Draenei Watcher",
}
BOSS_ZONES = {
    "vulfern": "Wolf Forest", "bernaoz": "Deep Forest", "taro": None, "amatista": "Poisonous Lands",
    "noaru": "Magic Grove", "cospar": "Bandit Camps", "askara": "Frozen Valley", "cronk": "Frozen Valley",
    "balar": "Frozen Valley", "grif": "The Deadly Way",
}
INSTANCE_BOSSES = {"amatista", "noaru"}
LEGACY_ZONES = {1: "Wolf Forest", 2: "Wolf Forest", 3: "Wolf Forest", 4: "Deep Forest", 5: "Deep Forest",
                6: "Deep Forest", 7: "Poisonous Lands", 9: "Magic Grove"}
LEGACY_PREREQ = {
    2: "Q1 выполнен", 3: "Q2 выполнен", 4: "Q3 выполнен или в инвентаре I02L",
    5: "Q4 выполнен", 6: "Q5 выполнен", 7: "Q6 выполнен или в инвентаре I02K",
    9: "Q7 выполнен или в инвентаре I02J",
}
QUESTKIT_FILES = {"src/quests/frozen_valley.lua": "Frozen Valley", "src/quests/deadly_way.lua": "The Deadly Way"}
QUESTKIT_ZONES = {"spider_venom": "Poisonous Lands", "sowuh_energy": "Magic Grove", "owl_rage": "Magic Grove"}
QUESTKIT_NUMBERS = {"dw_road": "20a", "dw_bones": "20b", "dw_choir": "20c", "dw_sap": "20d", "dw_dust": "22a"}

LUA_DUMP = r"""
local dummy
local mt = {}
dummy = setmetatable({}, mt)
mt.__index = function() return dummy end
mt.__call = function() return dummy end
for _, k in ipairs({"__add", "__sub", "__mul", "__div", "__mod", "__unm", "__idiv", "__pow"}) do
  mt[k] = function() return 0 end
end
mt.__len = function() return 0 end
mt.__concat = function() return "" end
mt.__lt = function() return false end
mt.__le = function() return false end
setmetatable(_G, {__index = function() return dummy end})
function FourCC(s) return s end

local out = {bosses = {}, quests = {}, givers = {}, drops = {}}
Boss = setmetatable({define = function(t) out.bosses[#out.bosses + 1] = t; return dummy end},
  {__index = function() return dummy end})
QuestKit = setmetatable({
  define = function(t) t.__file = CURRENT; out.quests[#out.quests + 1] = t; return dummy end,
  giver = function(t) out.givers[#out.givers + 1] = t; return dummy end,
}, {__index = function() return dummy end})

local function load(path)
  CURRENT = path
  local chunk = assert(loadfile(path))
  local ok, err = pcall(chunk)
  if not ok then io.stderr:write("skip " .. path .. ": " .. tostring(err) .. "\n") end
end

for _, path in ipairs(arg) do load(path) end
if rawget(_G, "Drops") and rawget(Drops, "creeps") then
  out.drops = {creeps = Drops.creeps, bosses = Drops.bosses}
end

local function enc(v, depth)
  local t = type(v)
  if t == "string" then return string.format("%q", v):gsub("\\\n", "\\n") end
  if t == "number" then return tostring(v) end
  if t == "boolean" then return tostring(v) end
  if t == "table" and v ~= dummy and depth < 8 then
    local n = #v
    local isArray = n > 0
    for k in pairs(v) do
      if type(k) ~= "number" or k < 1 or k > n or k % 1 ~= 0 then isArray = false end
    end
    local parts = {}
    if isArray then
      for i = 1, n do parts[#parts + 1] = enc(v[i], depth + 1) end
      return "[" .. table.concat(parts, ",") .. "]"
    end
    for k, x in pairs(v) do
      parts[#parts + 1] = string.format("%q", tostring(k)) .. ":" .. enc(x, depth + 1)
    end
    return "{" .. table.concat(parts, ",") .. "}"
  end
  if t == "function" then return '"<fn>"' end
  return "null"
end
io.write(enc(out, 0))
"""


def run_lua(paths):
    proc = subprocess.run(["lua", "-", *paths], input=LUA_DUMP, capture_output=True, text=True, cwd=ROOT)
    if proc.returncode != 0:
        sys.exit("lua dump failed: " + proc.stderr)
    text = re.sub(r'\\(\d{1,3})', lambda m: "\\u%04x" % int(m.group(1)), proc.stdout)
    return json.loads(text)


def load_wts():
    with open(os.path.join(ROOT, "map", "war3map.wts"), encoding="utf-8-sig") as f:
        text = f.read()
    return {int(m.group(1)): m.group(2) for m in re.finditer(r"STRING (\d+)\s*\n(?://[^\n]*\n)?\{\n(.*?)\n\}", text, re.S)}


_FIELD = re.compile(r"^\s+(custom|orig):\w{4}(?:<-\w{4})? set=\d+ (\w{4}) lvl=(\S+) data=\S+ (int|real|unreal|string)=(.*)$")


def load_objects(ext, wts):
    proc = subprocess.run([sys.executable, "-I", "tools/objedit.py", "dump", "map/war3map." + ext],
                          capture_output=True, text=True, cwd=ROOT)
    objects, current = {}, None
    for line in proc.stdout.splitlines():
        m = re.match(r"^OBJ (?:custom|orig):(\w{4})", line)
        if m:
            current = objects.setdefault(m.group(1), {})
            continue
        m = _FIELD.match(line)
        if not m or current is None:
            continue
        field, level, kind, raw = m.group(2), m.group(3), m.group(4), m.group(5)
        if level not in ("None", "0", "1"):
            continue
        if kind == "string":
            value = raw.strip()[1:-1] if raw.strip().startswith("'") else raw.strip()
            ref = re.fullmatch(r"TRIGSTR_(\d+)", value)
            if ref:
                value = wts.get(int(ref.group(1)), value)
        elif kind == "int":
            value = int(raw)
        else:
            value = round(float(raw), 2)
        current.setdefault(field, value)
    return objects


def item_names(items):
    names = {code: display_name(strip_colors(obj.get("unam", ""))) for code, obj in items.items()}
    names = {code: name for code, name in names.items() if name}
    counts = {}
    for name in names.values():
        counts[name] = counts.get(name, 0) + 1
    return {code: name if counts[name] == 1 else "%s (%s)" % (name, code) for code, name in names.items()}


def unit_title(obj, code):
    parts = [strip_colors(p) for p in re.split(r"\|n", obj.get("unam", "")) if strip_colors(p)]
    if parts:
        return ", ".join(parts)
    return STOCK_NAMES.get(code, code)


def placed_hostiles():
    with open(os.path.join(ROOT, "src", "generated", "units.lua"), encoding="utf-8") as f:
        text = f.read()
    start = text.index("function CreateNeutralHostile()")
    end = text.index("\nend", start)
    counts = {}
    for m in re.finditer(r'CreateUnit\(p, FourCC\("(\w{4})"\)', text[start:end]):
        counts[m.group(1)] = counts.get(m.group(1), 0) + 1
    return counts


def damage_range(obj):
    base = obj.get("ua1b")
    if base is None:
        return None
    dice, sides = obj.get("ua1d"), obj.get("ua1s")
    if dice is None or sides is None:
        return "%d+" % (base + 1)
    return "%d–%d" % (base + dice, base + dice * sides)


def unit_props(obj):
    return {
        "level": obj.get("ulev"),
        "hp": obj.get("uhpm"),
        "mana": obj.get("umpm"),
        "armor": obj.get("udef"),
        "damage": damage_range(obj),
        "cooldown": obj.get("ua1c"),
        "range": obj.get("ua1r"),
        "abilities": [a for a in (obj.get("uabi") or "").split(",") if a] or None,
    }


def stat_lines(props):
    rows = [("Уровень", props["level"]), ("HP", props["hp"]), ("Мана", props["mana"]), ("Броня", props["armor"]),
            ("Урон", props["damage"]), ("Перезарядка атаки, с", props["cooldown"]), ("Дальность атаки", props["range"]),
            ("Способности", ", ".join(props["abilities"] or []) or None)]
    return md_table(["Стат", "Значение"], [(k, v) for k, v in rows if v is not None]) + \
        "\n\nПусто — поле не менялось в карте, значение стоковое (в репо его нет)."


def drop_section(row, names, conditions):
    if not row:
        return "Дропа нет.", []
    table, links = [], []

    def item(entry):
        code = entry.get("code")
        name = names.get(code, code) if code else entry.get("make")
        if link(name) not in links:
            links.append(link(name))
        return link(name), (conditions.get(code, "по условию") if entry.get("when") else "")
    if "boss" not in row:
        for group in row["groups"]:
            total = sum(e["weight"] for e in group["entries"])
            for entry in group["entries"]:
                name, note = item(entry)
                table.append((group["name"], "%g %%" % group["chance"], name,
                              "%g %%" % round(group["chance"] * entry["weight"] / total, 2), note))
        mode = "группы роллятся независимо, выпавшая группа даёт один свой предмет по весу"
        return "Режим: %s.\n\n%s" % (mode, md_table(["Группа", "Шанс группы", "Предмет", "Шанс за убийство", "Примечание"], table)), links
    for group in row["groups"]:
        total = sum(e.get("weight") or 0 for e in group["entries"])
        for entry in group["entries"]:
            name, note = item(entry)
            count = entry.get("count") or 1
            if count > 1:
                name += " x%d" % count
            if group["kind"] == "always":
                rule, chance = "всегда", "всегда"
            elif group["kind"] == "slot":
                rule, chance = "слот", "%g %%" % round(100 * entry["weight"] / total, 2)
            else:
                rule = "шанс %g %%" % group["chance"]
                chance = "%g %%" % round(group["chance"] * entry["weight"] / total, 2)
            if group.get("scaled"):
                note = "; ".join(n for n in (note, "количество растёт с участниками") if n)
            table.append((group["name"], rule, name, chance, note))
    mode = ("всегда — каждый предмет; слот — 1 предмет по весу, 2 разных при 4-7 участниках убийства; шанс — один бросок, "
            "попадание даёт 1 предмет по весу. Количество указано для 3 участников; где отмечено, при p участниках "
            "оно max(1, round(количество × p / 3)). Шанс за убийство — при 1-3 участниках")
    return "Режим: %s.\n\n%s" % (mode, md_table(["Группа", "Правило", "Предмет", "Шанс за убийство", "Примечание"], table)), links


def trophy_conditions():
    with open(os.path.join(ROOT, "src", "systems", "drops.lua"), encoding="utf-8") as f:
        text = f.read()
    return {m.group(1): "пока квест %s не начат" % m.group(2)
            for m in re.finditer(r'\{"(\w{4})", \d+, when = questNotStarted\((\d+)\)\}', text)}


def export_mobs(units, names, drops, conditions):
    by_unit = {row["unit"]: row for row in drops.get("creeps", [])}
    placed = placed_hostiles()
    mob_names = {}
    for code in sorted(set(placed) | set(by_unit) | set(ZONE_OVERRIDES)):
        zone = by_unit[code]["zone"] if code in by_unit else ZONE_OVERRIDES.get(code)
        if zone is None:
            continue
        obj = units.get(code, {})
        name = safe_name(unit_title(obj, code))
        mob_names[code] = name
        props = unit_props(obj)
        drop_text, drop_links = drop_section(by_unit.get(code), names, conditions)
        fm = {"type": "mob", "rawcode": code, "location": link(zone), "count": placed.get(code)}
        fm.update(props)
        fm["drops"] = drop_links or None
        body = "Моб зоны %s, расставлено в карте: %s.\n\n## Статы\n\n%s\n\n## Дроп\n\n%s" % (
            link(zone), placed.get(code, "0 (появляется скриптом)"), stat_lines(props), drop_text)
        write_note("%s/%s.md" % (MOBS_DIR, name), fm, body)
    return mob_names


def export_bosses(units, names, bosses, drops, conditions):
    by_boss = {row["boss"]: row for row in drops.get("bosses", [])}
    boss_names = {}
    for row in bosses:
        bid, code = row["id"], row["type"]
        obj = units.get(code, {})
        title = unit_title(obj, code)
        name = safe_name((strip_colors(row.get("name", "")) or title).split(",")[0])
        boss_names[code] = name
        props = unit_props(obj)
        if row.get("level"):
            props["level"] = row["level"]
        zone = BOSS_ZONES.get(bid)
        leash = row.get("leash") or {}
        drop_text, drop_links = drop_section(by_boss.get(bid), names, conditions)
        fm = {"type": "boss", "rawcode": code, "boss_id": bid, "title": title,
              "location": link(zone) if zone else None,
              "instance": bid in INSTANCE_BOSSES, "respawn": row.get("respawn")}
        fm.update(props)
        fm["drops"] = drop_links or None
        facts = ["Код: `src/bosses/` id `%s`, дом `%s`." % (bid, row.get("home"))]
        if row.get("respawn"):
            facts.append("Респаун через %g с." % row["respawn"])
        if leash:
            facts.append("Сброс, если героев нет ближе %g в течение %g с." % (leash.get("radius", 0), leash.get("after", 0)))
        body = "%s\n\n%s\n\n## Статы\n\n%s\n\nHP указан для одного игрока, в бою он растёт с числом игроков.\n\n## Дроп\n\n%s" % (
            title, " ".join(facts), stat_lines(props), drop_text)
        write_note("%s/%s.md" % (BOSSES_DIR, name), fm, body)
    return boss_names


def target_links(codes, mob_names, boss_names):
    return [link(boss_names.get(c) or mob_names.get(c) or c) for c in codes]


def legacy_quests():
    with open(os.path.join(ROOT, "src", "quests", "setup.lua"), encoding="utf-8") as f:
        text = f.read()
    blocks = re.split(r"-+ Quest (\d+) -+", text)
    quests = {}
    for i in range(1, len(blocks) - 1, 2):
        number, block = int(blocks[i]), blocks[i + 1]

        def field(key):
            m = re.search(r"udg_%s\[udg_Quest_Index\[udg_Quest_Number\]\] = (.+)" % key, block)
            return m.group(1).strip() if m else None

        def literal(key):
            value = field(key)
            return strip_colors(value.strip('"')) if value and value.startswith('"') else None

        count = field("Kills_Total")
        items = [m.group(1) for m in re.finditer(r'udg_Reward_Item\d\[[^\]]+\]\] = FourCC\("(\w{4})"\)', block)]
        creep = re.search(r'udg_Type_Creeps\[[^\]]+\]\] = FourCC\("(\w{4})"\)', block)
        giver = re.search(r"udg_Quest_Giver_Unit\[[^\]]+\]\] = gg_unit_(\w{4})_\d+", block)
        quests[number] = {
            "name": literal("Quest_Name"), "tag": literal("Quest_Dif"), "objective": literal("Quest_DescriptionR"),
            "creep": creep.group(1) if creep else None,
            "count": count.replace("udg_PlayersCount", "N").replace(" ", "") if count else None,
            "gold": int(field("Reward_Gold")) if field("Reward_Gold") else None,
            "xp": int(field("Reward_Exp")) if field("Reward_Exp") else None,
            "level": int(field("Quest_Reward_Lvl")) if field("Quest_Reward_Lvl") else None,
            "giver": giver.group(1) if giver else None, "items": items,
        }
    return quests


def quest_note_name(name, tag):
    return safe_name("%s (%s)" % (name, tag) if tag else name)


def export_quests(units, names, mob_names, boss_names, kit_quests, kit_givers):
    for number, q in legacy_quests().items():
        if not q["name"]:
            continue
        zone = LEGACY_ZONES.get(number)
        note = quest_note_name(q["name"], q["tag"])
        giver = unit_title(units.get(q["giver"], {}), q["giver"]) if q["giver"] else None
        targets = target_links([q["creep"]], mob_names, boss_names) if q["creep"] else []
        rewards = [link(names.get(c, c)) for c in q["items"]]
        fm = {"type": "quest", "status": "implemented", "number": str(number), "name": q["name"], "tag": q["tag"],
              "location": link(zone), "giver": giver, "targets": targets or None, "count": q["count"],
              "repeatable": q["tag"] == "Repeatable", "level_max": q["level"], "level_min": None,
              "gold": q["gold"], "xp": q["xp"], "rewards": rewards or None}
        lines = ["Квест %s, зона %s, даёт %s." % (number, link(zone), giver),
                 "Цель: %s%s." % (q["objective"], " ×%s" % q["count"] if q["count"] else ""),
                 "Награда: %s золота, %s опыта%s." % (q["gold"], q["xp"],
                                                       (", один предмет из: " + ", ".join(rewards)) if rewards else "")]
        if q["level"]:
            lines.append("Награду получают герои до %s ур." % q["level"])
        if number in LEGACY_PREREQ:
            lines.append("Условие: %s." % LEGACY_PREREQ[number])
        lines.append("Код: старая система квестов, `src/quests/setup.lua` (N = число игроков).")
        write_note("%s/%s.md" % (QUESTS_DIR, note), fm, "\n".join(lines))
    giver_types = {g["id"]: g["type"] for g in kit_givers}
    for q in kit_quests:
        zone = QUESTKIT_ZONES.get(q["id"]) or QUESTKIT_FILES.get(q["__file"])
        tag = strip_colors(q.get("tag", ""))
        note = quest_note_name(q["name"], tag)
        giver_code = giver_types.get(q["giver"])
        giver = unit_title(units.get(giver_code, {}), giver_code) if giver_code else q["giver"]
        targets, objective = [], strip_colors(q.get("objective", ""))
        if q.get("kill"):
            targets = target_links(q["kill"], mob_names, boss_names)
        collect = q.get("collect")
        if collect:
            targets = [link(names.get(collect["item"], collect["item"]))]
            targets += target_links(collect.get("from") or [], mob_names, boss_names)
        if q.get("visit"):
            vcode = giver_types.get(q["visit"])
            objective += " (дойти до %s)" % (unit_title(units.get(vcode, {}), vcode) if vcode else q["visit"])
        count = collect["count"] if collect else q.get("count")
        count_text = ("%s+N" % count if q.get("perPlayer") else str(count)) if count else None
        rewards = [link(names.get(e[0], e[0])) for e in q.get("items") or []]
        reward_chances = ["%s %g %%" % (link(names.get(e[0], e[0])), e[1]) for e in q.get("items") or []]
        if q.get("heroItem"):
            rewards.append(link(names.get(q["heroItem"], q["heroItem"])))
            reward_chances.append("%s каждому герою" % link(names.get(q["heroItem"], q["heroItem"])))
        number = QUESTKIT_NUMBERS.get(q["id"], str(q.get("plan")))
        fm = {"type": "quest", "status": "implemented", "number": number, "name": q["name"], "tag": tag,
              "location": link(zone) if zone else None, "giver": giver, "targets": targets or None,
              "count": count_text, "repeatable": bool(q.get("repeatable")), "level_max": q.get("level"),
              "level_min": q.get("minLevel"), "gold": q.get("gold"), "xp": q.get("exp"), "rewards": rewards or None}
        lines = ["Квест %s, зона %s, даёт %s." % (number, link(zone), giver),
                 "Цель: %s%s." % (objective, " ×" + count_text if count_text else "")]
        if collect and collect.get("from"):
            lines.append("Предмет падает с целей с шансом %g %%, пока квест активен." % collect.get("chance", 0))
        lines.append("Награда: %s золота, %s опыта%s." % (q.get("gold"), q.get("exp"),
                                                         ("; " + ", ".join(reward_chances)) if reward_chances else ""))
        lines.append("Окно уровней: %s–%s." % (q.get("minLevel", 0), q.get("level")))
        lines.append("Код: `QuestKit` id `%s` в `%s`." % (q["id"], q["__file"]))
        write_note("%s/%s.md" % (QUESTS_DIR, note), fm, "\n".join(lines))


def export():
    wts = load_wts()
    units = load_objects("w3u", wts)
    items = custom_objects("w3t", map_texts())
    names = item_names(items)
    boss_files = ["src/bosses/shares.lua"] + sorted(
        os.path.join("src/bosses", f) for f in os.listdir(os.path.join(ROOT, "src", "bosses"))
        if f.endswith(".lua") and f != "shares.lua")
    data = run_lua(["src/systems/drops.lua", *boss_files, "src/quests/frozen_valley.lua", "src/quests/deadly_way.lua",
                    "src/quests/middlestone.lua"])
    conditions = trophy_conditions()
    mob_names = export_mobs(units, names, data["drops"], conditions)
    boss_names = export_bosses(units, names, data["bosses"], data["drops"], conditions)
    export_quests(units, names, mob_names, boss_names, data["quests"], data["givers"])


if __name__ == "__main__":
    export()
