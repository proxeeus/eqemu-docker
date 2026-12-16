"""Indexes the Perl and Lua quest scripts without running them.

Comments are blanked first, strings are kept, and blocks are matched by braces (Perl) or keywords
(Lua), so each hand-in is tied to the rewards inside its own branch.
"""
import collections
import os
import re

EVENT_ALIASES = {  # spelling in the script -> one name for both languages
    "EVENT_ITEM": "EVENT_TRADE", "EVENT_ENTERZONE": "EVENT_ENTER_ZONE", "EVENT_CLICKDOOR": "EVENT_CLICK_DOOR",
}
PROXIMITY_EVENTS = {"EVENT_ENTER", "EVENT_EXIT", "EVENT_PROXIMITY_SAY"}


def mask(src, lua):
    """(code, shape): comments blanked; in shape, string and regex contents are blanked too."""
    code, shape = list(src), list(src)
    i, n, hidden = 0, len(src), False

    def blank(a, b, both):
        for k in range(a, min(b, n)):
            if src[k] != "\n":
                shape[k] = " "
                if both:
                    code[k] = " "

    while i < n:
        c = src[i]
        if lua and src.startswith("--", i):
            m = re.compile(r"--\[(=*)\[").match(src, i)
            e = src.find("]%s]" % m.group(1), i) if m else src.find("\n", i)
            e = n if e < 0 else e + (len(m.group(1)) + 2 if m else 0)
            blank(i, e, True)
            i = e
        elif not lua and c == "#" and (i == 0 or src[i - 1] not in "$\\" and src[i - 2:i] != "${"):
            e = src.find("\n", i)  # Perl ends a comment at \n only, never at a bare \r
            e = n if e < 0 else e
            hidden |= bool(re.search(r"\r\s*[^\s#]", src[i:e]))
            blank(i, e, True)
            i = e
        elif not lua and c == "=" and (i == 0 or src[i - 1] == "\n") and re.match(r"=[a-z]", src[i:i + 2]):
            e = src.find("\n=cut", i)
            e = n if e < 0 else e + 5
            blank(i, e, True)
            i = e
        elif c in "\"'":
            j = i + 1
            while j < n and src[j] != c:
                if lua and src[j] == "\n":
                    break
                j += 2 if src[j] == "\\" else 1
            blank(i + 1, j, False)
            i = j + 1
        elif lua and src.startswith("[[", i):
            e = src.find("]]", i)
            e = n if e < 0 else e
            blank(i + 2, e, False)
            i = e + 2
        elif not lua and src.startswith("=~", i):
            m = re.compile(r"=~\s*(m|s|tr|y)?\s*([/|!{])").match(src, i)
            if m:
                close, j = {"{": "}"}.get(m.group(2), m.group(2)), m.end()
                for _ in range(2 if m.group(1) in ("s", "tr", "y") else 1):
                    start = j
                    while j < n and src[j] != close and src[j] != "\n":
                        j += 2 if src[j] == "\\" else 1
                    blank(start, j, False)
                    j += 1
                i = j
            else:
                i += 2
        else:
            i += 1
    return "".join(code), "".join(shape), hidden


def close_of(shape, i):
    """Position just past the bracket that closes the one at i."""
    pairs = {"(": ")", "{": "}", "[": "]"}
    o, c, depth = shape[i], pairs[shape[i]], 0
    for k in range(i, len(shape)):
        if shape[k] == o:
            depth += 1
        elif shape[k] == c:
            depth -= 1
            if depth == 0:
                return k + 1
    return len(shape)


LUA_WORD = re.compile(r"\b(function|if|do|repeat|end|until|elseif|else|then)\b")


def lua_block(shape, i, stop_at_else=False):
    """End of the Lua block whose body starts at i."""
    depth = 1
    for m in LUA_WORD.finditer(shape, i):
        w = m.group(1)
        if w in ("function", "if", "do", "repeat"):
            depth += 1
        elif w in ("end", "until"):
            depth -= 1
            if depth == 0:
                return m.start()
        elif w in ("elseif", "else") and depth == 1 and stop_at_else:
            return m.start()
    return len(shape)


def split_args(code, shape, a, b):
    """Top-level arguments of the call whose brackets span a..b."""
    out, depth, start = [], 0, a + 1
    for k in range(a + 1, b - 1):
        if shape[k] in "([{":
            depth += 1
        elif shape[k] in ")]}":
            depth -= 1
        elif shape[k] == "," and depth == 0:
            out.append(code[start:k].strip())
            start = k + 1
    last = code[start:b - 1].strip()
    return out + [last] if last or out else []


def number(arg):
    m = re.match(r"^['\"]?\s*(-?\d+)(?:\.0+)?\s*['\"]?$", arg or "")
    return int(m.group(1)) if m else None


def literal(code):
    """String contents in an expression, joined."""
    return " ".join(a or b for a, b in re.findall(r'"((?:[^"\\]|\\.)*)"|\'((?:[^\'\\]|\\.)*)\'', code))


CALL = re.compile(r"(?:\b(quest::|plugin::|eq\.|item_lib\.|items\.)|(\$?\w+(?:\.\w+)?)\s*(?:->|:)\s*)([A-Za-z_]\w*)\s*\(")

# call name (lower case) -> index of the NPC type id / grid / spawn2 id argument
NPC_ARG = {"spawn": 0, "spawn2": 0, "unique_spawn": 0, "signal": 0, "signalwith": 0, "depop": 0,
           "depop_withtimer": 0, "depop_with_timer": 0, "depopall": 0, "depop_all": 0, "attack_npc_type": 0,
           "attacknpctype": 0, "crosszonesignalnpcbynpctypeid": 0, "cross_zone_signal_npc_by_npctype_id": 0,
           "getmobbynpctypeid": 0, "getnpcbynpctypeid": 0, "ismobspawnedbynpctypeid": 0,
           "spawn_from_spawn2": None, "register_npc_event": 2}
GRID_ARG = {"spawn": 1, "spawn2": 1, "unique_spawn": 1, "start": 0, "assignwaypoints": 0, "setgrid": 0}
SPAWN2_ARG = {"update_spawn_timer": 0, "updatespawntimer": 0, "enable_spawn": 0, "disable_spawn": 0,
              "respawn": None, "spawn_from_spawn2": 0}
FACTION_ARG = {"faction": 0, "getcharacterfactionlevel": 0, "getmodcharacterfactionlevel": 0,
               "factionvalue": 0, "setfactionlevel2": 1}
ITEM_ARG = {"summonitem": 0, "summoncursoritem": 0, "hasitem": 0, "addloot": 0, "additem": 0,
            "creategroundobject": 0, "create_ground_object": 0, "keyringcheck": 0, "keyringadd": 0,
            "collectitems": 0, "countitem": 0, "removeitem": 0, "nukeitem": 0}
SPEECH = {"say", "questsay", "emote", "shout", "shout2", "echo", "me", "message", "zone_emote", "ze", "we",
          "whisper", "say2", "gmsay"}


class Calls:
    def __init__(self, code, shape, a=0, b=None):
        self.list = []
        for m in CALL.finditer(shape, a, len(shape) if b is None else b):
            p = m.end() - 1
            e = close_of(shape, p)
            self.list.append({"ns": m.group(1) or "", "obj": m.group(2) or "", "name": m.group(3),
                              "args": split_args(code, shape, p, e), "pos": m.start(), "end": e})


def choices(expr, scope):
    """Item ids an expression can give: ([ids], kind), kind is fixed, random or unresolved."""
    n = number(expr)
    if n is not None:
        return [n] if n > 0 else [], "fixed"
    if re.search(r"ChooseRandom|chooserandom", expr):
        return [int(x) for x in re.findall(r"\b\d{3,6}\b", expr)], "random"
    v = re.match(r"^['\"]?(\$?\w+)['\"]?$", expr)
    if v and re.match(r"^\$item[1-4]$", v.group(1)):
        return [], "returned"
    if v:
        ids = []
        for m in re.finditer(r"(?<![\w$])%s\s*=\s*([^=;][^;\n]*)" % re.escape(v.group(1)), scope):
            ids += choices(m.group(1).strip(), "")[0]
        if ids:
            return sorted(set(ids)), "random" if len(set(ids)) > 1 else "fixed"
    return [], "unresolved"


def rewards(code, shape, spans, scope):
    r = {"items": [], "factions": [], "exp": 0, "coin": {}, "npc_refs": [], "unresolved": []}

    def give(expr):
        ids, how = choices(expr, scope)
        if how == "unresolved":
            r["unresolved"].append(expr[:60])
        r["items"] += [{"id": i, "random": how == "random"} for i in ids]

    def coin(args):
        for k, a in zip(("copper", "silver", "gold", "platinum"), args):
            if number(a):
                r["coin"][k] = r["coin"].get(k, 0) + number(a)
            elif a and number(a) is None:
                r["coin"][k] = "variable"

    for a, b in spans:
        for c in Calls(code, shape, a, b).list:
            n, args = c["name"].lower(), c["args"]
            if n in ("summonitem", "summoncursoritem") and args:
                give(args[0])
            elif n == "faction" and len(args) >= 2 and number(args[0]) is not None:
                r["factions"].append({"id": number(args[0]), "value": number(args[1])})
            elif n in ("exp", "addexp", "giveexp") and args:
                r["exp"] += number(args[0]) or 0
            elif n in ("givecash", "addmoneytopp"):
                coin(args[:4])
            elif n == "questreward" and len(args) >= 2:
                if args[1].startswith("{"):
                    t = args[1]
                    m = re.search(r"items\s*=\s*\{([^}]*)\}", t)
                    for x in re.findall(r"\d+", m.group(1)) if m else []:
                        give(x)
                    m = re.search(r"itemid\s*=\s*([^,}]+)", t)
                    if m:
                        give(m.group(1).strip())
                    for k in ("copper", "silver", "gold", "platinum"):
                        m = re.search(r"\b%s\s*=\s*(\d+)" % k, t)
                        if m and int(m.group(1)):
                            r["coin"][k] = int(m.group(1))
                    m = re.search(r"\bexp\s*=\s*(\d+)", t)
                    r["exp"] += int(m.group(1)) if m else 0
                else:
                    coin(args[1:5])
                    if len(args) > 5:
                        give(args[5])
                    if len(args) > 6:
                        r["exp"] += number(args[6]) or 0
            elif n in NPC_ARG and NPC_ARG[n] is not None and len(args) > NPC_ARG[n] and number(args[NPC_ARG[n]]):
                r["npc_refs"].append({"call": c["name"], "npc_id": number(args[NPC_ARG[n]])})
    return r


# 1 is ally, 4 amiable, 5 indifferent, 9 scowls; GetFactionValue compares raw points instead.
FACTION_TEST = re.compile(r"(?:\$faction|GetFaction(?:Value)?\([^)]*\)|\bfac\b)\s*(<=|<|==|>=|>)\s*(-?\d+)")


def handins(code, shape, lua, a, b):
    """Every branch in a..b that checks for handed-in items, with what that branch gives."""
    found, gated = [], []
    for m in re.finditer(r"\b(if|elseif)\b" if lua else r"\b(if|elsif)\s*\(", shape[a:b]):
        s = a + m.start()
        if lua:
            t = re.compile(r"\bthen\b").search(shape, s, b)
            if not t:
                continue
            cond, body = (a + m.end(), t.start()), (t.end(), min(b, lua_block(shape, t.end(), True)))
        else:
            e = close_of(shape, a + m.end() - 1)
            o = re.compile(r"\s*\{").match(shape, e)
            if not o:
                continue
            cond, body = (a + m.end(), e - 1), (o.end(), close_of(shape, o.end() - 1) - 1)
        checks = []
        for c in Calls(code, shape, *cond).list:
            n = c["name"].lower()
            if n in ("check_handin", "check_turn_in", "takeitems", "takeitemscoin"):
                args, unresolved = " , ".join(c["args"]), False
                if lua:
                    tbl = re.search(r"\{([^{}]*)\}", args)  # "{a} or {b}" is just {a} in Lua
                    pairs = [(x, 1) for x in re.findall(r"\bitem[1-4]\s*=\s*(\d+)", tbl.group(1))] if tbl else []
                    coin = dict(re.findall(r"\b(platinum|gold|silver|copper)\s*=\s*(\d+)", tbl.group(1))) if tbl else {}
                    unresolved = not tbl or bool(re.search(r"\bitem[1-4]\s*=\s*[^\d\s]", tbl.group(1)))
                else:
                    pairs = re.findall(r"['\"]?(\d+)['\"]?\s*=>\s*['\"]?(\d+)", args)
                    coin = {}
                    unresolved = bool(re.search(r"\$\w+\s*=>", args))
                need = collections.OrderedDict()
                for i, q in pairs:
                    if int(i):
                        # Lua slots add up; a key repeated in a Perl hash keeps only its last value.
                        need[int(i)] = (need.get(int(i), 0) if lua else 0) + int(q)
                if n in ("check_handin", "check_turn_in") and not need and not any(map(int, coin.values())):
                    if len(c["args"]) < 2:
                        continue  # check_handin(\%itemcount) with nothing required
                    unresolved = True
                checks.append((need, {k: int(v) for k, v in coin.items() if int(v)}, unresolved))
        text = code[cond[0]:cond[1]]
        gates = [" ".join(g) for g in FACTION_TEST.findall(text)]
        if gates:
            gated.append((body, gates))
        if not lua:
            old = collections.OrderedDict()
            for i, q in re.findall(r"\$itemcount\{\s*['\"]?(\d+)['\"]?\s*\}\s*(?:[=>]=?\s*(\d+))?", text):
                if q != "0":
                    old[int(i)] = int(q or 1)
            if old:
                checks.append((old, {}, False))
            coin = {k: int(v) for k, v in re.findall(r"\$(platinum|gold|silver|copper)\s*(?:==|>=|>)\s*(\d+)", text) if int(v)}
            if coin:
                checks = [(n_, dict(c_, **coin), u) for n_, c_, u in checks] or [(collections.OrderedDict(), coin, False)]
        if checks:
            found.append({"pos": s, "checks": checks, "body": body, "cond": text})
    out = []
    for f in found:
        # What a nested hand-in gives belongs to that hand-in, not to the one around it.
        spans, at = [], f["body"][0]
        for g in found:
            if f["body"][0] <= g["pos"] < f["body"][1] and g["pos"] >= at:
                spans.append((at, g["pos"]))
                at = g["body"][1]
        spans.append((at, f["body"][1]))
        gives = rewards(code, shape, spans, code[a:b])
        gate = FACTION_TEST.findall(f["cond"])
        around = [g for (x, y), gs in gated if x <= f["pos"] < y for g in gs]
        for need, coin, unresolved in f["checks"]:
            out.append({"line": code.count("\n", 0, f["pos"]) + 1,
                        "required_items": [{"id": i, "qty": q} for i, q in need.items()],
                        "required_coin": coin, "unresolved_check": unresolved,
                        "faction_gate": around + [" ".join(g) for g in gate], "gives": gives})
    return out


def parse(path, root, engine):
    with open(path, "rb") as f:
        raw = f.read()
    src = raw.decode("utf8", "replace").replace("\r\n", "\n")
    lua = path.endswith(".lua")
    code, shape, hidden = mask(src, lua)
    rel = os.path.relpath(path, root).replace(os.sep, "/")
    stem = os.path.basename(path).rsplit(".", 1)[0]
    s = {"path": rel, "folder": rel.split("/")[0], "stem": stem, "lang": "lua" if lua else "perl",
         "events": [], "flags": [], "handins": [], "triggers": [], "speech": []}

    blocks = []
    if lua:
        for m in re.finditer(r"\bfunction\b\s*([\w.:]*)\s*\(", shape):
            blocks.append((m.group(1), m.start(), lua_block(shape, close_of(shape, m.end() - 1))))
    else:
        for m in re.finditer(r"\bsub\s+(\w+)\s*(?:\([^)]*\)\s*)?\{", shape):
            blocks.append((m.group(1), m.start(), close_of(shape, m.end() - 1)))
        if shape.count("{") != shape.count("}"):
            s["flags"].append("unbalanced_braces")
    seen = collections.Counter()
    for name, a, b in blocks:
        if re.match(r"event_", name, re.I):
            known = engine["events_lua" if lua else "events_perl"]
            if known and name not in known:
                s["flags"].append("event_never_called:" + name)
            ev = EVENT_ALIASES.get(name.upper(), name.upper())
            seen[ev] += 1
            s["events"].append({"event": ev, "line": code.count("\n", 0, a) + 1})
    s["flags"] += ["duplicate_handler:" + e for e, c in seen.items() if c > 1]
    if hidden:
        s["flags"].append("code_after_bare_cr_in_comment")

    for name, a, b in blocks or [("", 0, len(shape))]:
        if not any(x[1] < a and b <= x[2] for x in blocks):  # outermost functions only
            s["handins"] += handins(code, shape, lua, a, b)

    api, refs = collections.Counter(), collections.defaultdict(set)
    for c in Calls(code, shape).list:
        n, args = c["name"].lower(), c["args"]
        if c["ns"]:
            api[c["ns"] + c["name"]] += 1
            known = engine["api_lua"] if c["ns"] == "eq." else engine["api_perl"] if c["ns"] == "quest::" else None
            if known and c["name"] not in known:
                s["flags"].append("unknown_api:" + c["ns"] + c["name"])
        for table, key in ((NPC_ARG, "npc_ids"), (GRID_ARG, "grid_ids"), (SPAWN2_ARG, "spawn2_ids"),
                           (FACTION_ARG, "faction_ids"), (ITEM_ARG, "item_ids")):
            k = table.get(n)
            if k is not None and len(args) > k:
                ids = choices(args[k], code)[0] if key == "item_ids" else [number(args[k])]
                refs[key].update(i for i in ids if i and i > 0)
        if n == "check_hasitem" and len(args) > 1:
            refs["item_ids"].update(int(x) for x in re.findall(r"\d{3,6}", args[1]))
        if n in ("spawn_condition", "spawncondition"):
            refs["spawn_conditions"].add(" ".join(args).replace('"', "").replace("'", ""))
        if n in ("movepc", "movepcinstance") and args and number(args[0]):
            refs["zone_ids"].add(number(args[0]))
        if n in ("crosszonesignalnpcbynpctypeid", "cross_zone_signal_npc_by_npctype_id") and args and number(args[0]):
            refs["cross_zone_signal_npc_ids"].add(number(args[0]))
        if n in ("assigntask", "assign_task", "taskselector", "task_selector"):
            refs["task_ids"].update(x for x in map(number, args) if x)
        if n in SPEECH and args:
            t = literal(" ".join(args))
            if t:
                s["speech"].append(t)
        if n == "set_proximity":
            s["proximity"] = True
        if n == "try_tome_handins":
            s["flags"].append("generic_tome_handins")
        if n in ("check_handin", "check_turn_in"):
            if any(re.search(r"\b\w+\s*==\s*\d", a) for a in args[1:]):
                s["flags"].append("malformed_handin")  # "==" where "=>" or "=" belongs
            if any(re.search(r"\}\s*or\s*\{", a) for a in args[1:]):
                s["flags"].append("handin_alternatives_ignored")  # Lua never looks past the first table
            ids = [] if lua else re.findall(r"(\d+)['\"]?\s*=>", " ".join(args[1:]))
            if len(ids) != len(set(ids)):
                s["flags"].append("repeated_item_in_handin")
            if any(re.search(r"\b0+\s*=>|\bitem[1-4]\s*=\s*0+\b", a) for a in args[1:]):
                s["flags"].append("placeholder_item_id_0")
    for h in s["handins"]:
        # An NPC gets 4 trade slots and scripts count one item per slot, whatever the stack size.
        if sum(i["qty"] for i in h["required_items"]) > 4:
            s["flags"].append("handin_needs_over_4_slots")
        refs["item_ids"].update(i["id"] for i in h["required_items"] + h["gives"]["items"])
        refs["faction_ids"].update(f["id"] for f in h["gives"]["factions"])
    s["api_calls"] = dict(sorted(api.items()))
    s["refs"] = {k: sorted(v) for k, v in sorted(refs.items()) if v}
    s["triggers"] = sorted({t.strip() for t in (
        re.findall(r"message:(?:findi?|match)\(\s*[\"'](.+?)[\"']\s*\)", code) if lua
        else re.findall(r"\$text\s*=~\s*m?/(.*?)/", code)) if t.strip()})
    s["flags"] = sorted(set(s["flags"]))

    names = {e["event"] for e in s["events"]}
    keywords = [t for t in s["triggers"] if "hail" not in t.lower()]
    gives = any(c in ("summonitem", "summoncursoritem", "questreward")
                for c in (x["name"].lower() for x in Calls(code, shape).list))
    parts = rel.split("/")
    if len(parts) > 2 and parts[1] not in ("encounters", "items", "spells") and not re.match(r"v\d+$", parts[1]):
        s["kind"] = "unreachable"  # the server never looks in this subfolder
    elif "/encounters/" in rel:
        s["kind"] = "encounter"
    elif "/items/" in rel or "/spells/" in rel:
        s["kind"] = "item_or_spell"
    elif s["handins"]:
        s["kind"] = "handin"
    elif gives or s["refs"].get("task_ids"):
        s["kind"] = "gives_without_handin"
    elif keywords:
        s["kind"] = "dialogue"
    elif names & {"EVENT_SIGNAL", "EVENT_WAYPOINT_ARRIVE", "EVENT_TIMER"} or s["refs"].get("npc_ids") or s.get("proximity"):
        s["kind"] = "scripted_event"
    else:
        s["kind"] = "flavour"
    return s


def engine_names(server):
    """Event and API names the server source really registers; empty sets when it isn't there."""
    out = {"events_perl": set(), "events_lua": set(), "api_perl": set(), "api_lua": set()}

    def read(name):
        p = os.path.join(server, "zone", name)
        if not os.path.exists(p):
            return ""
        with open(p, encoding="utf8", errors="replace") as f:
            return f.read()

    m = re.search(r"QuestEventSubroutines\[.*?\};", read("embparser.cpp"), re.S)
    out["events_perl"] = set(re.findall(r'"(EVENT_\w+)"', m.group(0))) if m else set()
    out["events_lua"] = set(re.findall(r'^\s*"(event_\w+)"', read("lua_parser.cpp"), re.M))
    out["api_perl"] = set(re.findall(r'package\.add\("(\w+)"', read("embparser_api.cpp")))
    out["api_lua"] = set(re.findall(r'luabind::def\("(\w+)"', read("lua_general.cpp")))
    return out


def index(quests, server, lua_modules=None):
    engine = engine_names(server)
    if lua_modules and os.path.isdir(lua_modules):  # eq.* functions added by lua_modules
        for f in sorted(os.listdir(lua_modules)):
            if f.endswith(".lua"):
                with open(os.path.join(lua_modules, f), encoding="utf8", errors="replace") as fh:
                    engine["api_lua"] |= set(re.findall(r"\b(?:function\s+eq\.(?=\w+\s*\()|eq\.(?=\w+\s*=[^=]))(\w+)", fh.read()))
    scripts = []
    for folder, dirs, files in os.walk(quests):
        dirs[:] = sorted(d for d in dirs if d not in (".git", "docs"))
        if os.path.samefile(folder, quests):
            continue
        for f in sorted(files):
            if f.endswith((".pl", ".lua")):
                scripts.append(parse(os.path.join(folder, f), quests, engine))
    return scripts
