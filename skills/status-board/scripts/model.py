"""The board's data rules: validation, derived status, and where shared work sits.

Everything the page shows is computed here from one JSON file. Nothing derived is written back.
"""
import re

import words

SETTLED = {"done", "dropped"}
# What no tracker holds, so it may be typed on a card that has refs. "review" there means the work is
# finished and its ticket hasn't been moved; it can never be typed as done.
BY_HAND = {"blocked", "parked", "dropped", "review"}
STATUSES = ["done", "review", "active", "todo", "blocked", "parked", "dropped"]
MEANINGS = ["todo", "active", "review", "blocked", "done", "dropped"]  # what a tracker's state can mean
SOURCES = {"ado": {"org", "project", "states"}, "gh": set()}
TOP = {"title", "goal", "links", "left_out", "terms", "sources", "stale_after_hours"}
WRITTEN = {"read", "read_at", "changed"}  # the tool's own fields
IMPACTS = ["high", "medium", "low"]  # in the order lists show them; unrated comes last
SECTIONS = ["phases", "rows", "pieces", "items", "asks", "sessions"]
FIELDS = {
    "phases": {"id", "name", "collapsed"},
    "rows": {"id", "name", "note"},
    "pieces": {"id", "name", "note", "phase", "later", "needs", "refs", "links", "status", "why", "at"},
    "items": {"id", "title", "piece", "row", "needs", "refs", "links", "status", "why", "at", "size", "note", "added",
              "impact"},
    "asks": {"id", "question", "who", "status", "answer", "links", "since", "impact"},
    "sessions": {"id", "name", "harness", "resume", "on", "note", "ended"},
}
REQUIRED = {"phases": ["name"], "rows": ["name"], "pieces": ["name"], "items": ["title"],
            "asks": ["question"], "sessions": ["name"]}
LISTS = {"needs", "refs", "links", "on"}
# A whole session ID of Claude Code or Copilot CLI, OpenCode, or Goose. Never part of a path or a longer word.
SESSION_ID = re.compile(r"(?<![\w/\\.-])(?:[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}|ses_[0-9A-Za-z]{8,64}"
                        r"|[0-9]{8}_[0-9]{1,9})(?!\.?[\w/\\-])")


def problems(data):
    """Every reason the data can't be trusted, as readable lines. Empty means valid."""
    if not isinstance(data, dict):
        return ["the file must hold one JSON object"]
    out = [f"unknown board field '{k}' (allowed: {', '.join(sorted(TOP))})"
           for k in sorted(set(data) - TOP - WRITTEN - set(SECTIONS))]
    if not str(data.get("title") or "").strip():
        out.append("title: missing")
    out += word_problems(data.get("terms", {})) + source_problems(data.get("sources", {}))
    seen = {}
    for section in SECTIONS:
        for n, row in enumerate(data.get(section, [])):
            where = f"{section}[{n}]"
            if not isinstance(row, dict) or not isinstance(row.get("id"), str) or not row["id"].strip():
                out.append(f"{where}: id must be text, in quotes")
                continue
            where = f"{section} {row['id']}"
            if row["id"] in seen:
                out.append(f"{where}: id already used in {seen[row['id']]}")
            seen[row["id"]] = section
            for field in REQUIRED[section]:
                if not str(row.get(field) or "").strip():
                    out.append(f"{where}: {field} is missing")
            for field in {"piece", "row", "phase"} & set(row):
                if not isinstance(row[field], str):
                    out.append(f"{where}: {field} must be text")
            if "impact" in row and row["impact"] not in IMPACTS and "impact" in FIELDS[section]:
                out.append(f"{where}: impact '{row['impact']}' isn't one of {', '.join(IMPACTS)}")
            for field in {"later", "collapsed"} & set(row):
                if not isinstance(row[field], bool):
                    out.append(f"{where}: {field} must be true or false")
            for field in sorted(set(row) - FIELDS[section]):
                out.append(f"{where}: unknown field '{field}' (allowed: {', '.join(sorted(FIELDS[section]))})")
            for field in LISTS & set(row):
                if not isinstance(row[field], list) or not all(isinstance(v, str) for v in row[field]):
                    out.append(f"{where}: {field} must be a list of strings")
    for field in ("links", "left_out"):
        if not isinstance(data.get(field, []), list) or not all(isinstance(v, str) for v in data.get(field, [])):
            out.append(f"{field} must be a list of strings")
    if out:
        return out  # the checks below assume well-formed rows
    for where, links in [("board", data.get("links", []))] + [
            (f"asks {a['id']}", a.get("links", [])) for a in data.get("asks", [])]:
        out += [f"{where}: '{x}' isn't a link or a ref" for x in links if not (is_web(x) or valid_ref(x))]
    out += [f"left_out: '{x}' isn't a ref" for x in data.get("left_out", []) if not valid_ref(x)]

    ids = {s: {r["id"] for r in data.get(s, [])} for s in SECTIONS}
    needable = ids["items"] | ids["pieces"] | ids["asks"]
    for p in data.get("pieces", []):
        if data.get("phases") and p.get("phase") not in ids["phases"]:
            out.append(f"pieces {p['id']}: phase '{p.get('phase')}' isn't in phases")
    for i in data.get("items", []):
        if i.get("piece") and i["piece"] not in ids["pieces"]:
            out.append(f"items {i['id']}: piece '{i['piece']}' doesn't exist")
        if i.get("row") and i["row"] not in ids["rows"]:
            out.append(f"items {i['id']}: row '{i['row']}' doesn't exist")
    for section in ("items", "pieces"):
        for r in data.get(section, []):
            where = f"{section} {r['id']}"
            for need in r.get("needs", []):
                if need not in needable:
                    out.append(f"{where}: needs '{need}', which doesn't exist")
            for ref in r.get("refs", []) + [x for x in r.get("links", []) if not is_web(x)]:
                if not valid_ref(ref):
                    out.append(f"{where}: '{ref}' isn't a ref (ado:wi/123, ado:pr/123, gh:owner/repo#12, "
                               "board:folder/other.json)")
            status = r.get("status")
            if status is None:
                continue
            if status not in STATUSES:
                out.append(f"{where}: status '{status}' isn't one of {', '.join(STATUSES)}")
            elif status not in BY_HAND and r.get("refs"):
                out.append(f"{where}: status is read from its refs, so '{status}' can't be typed; "
                           "remove it, or fix the ticket or pull request")
            elif status not in BY_HAND - {"review"} and section == "pieces" and any(
                    i.get("piece") == r["id"] for i in data.get("items", [])):
                out.append(f"{where}: status comes from its items, so '{status}' can't be typed")
            elif status in BY_HAND | {"done"} and not str(r.get("why") or "").strip():
                out.append(f"{where}: '{status}' needs a why")
    for a in data.get("asks", []):
        if a.get("status", "open") not in ("open", "answered"):
            out.append(f"asks {a['id']}: status must be open or answered")
        if a.get("status") == "answered" and not str(a.get("answer", "")).strip():
            out.append(f"asks {a['id']}: answered needs an answer")
    for s in data.get("sessions", []):
        for target in s.get("on", []):
            if target not in needable:
                out.append(f"sessions {s['id']}: on '{target}', which doesn't exist")
    if not out:
        loop = find_loop(data)
        if loop:
            out.append("needs form a loop: " + " -> ".join(loop))
    return out


def word_problems(terms):
    if not isinstance(terms, dict) or not isinstance(terms.get("status", {}), dict):
        return ["terms must be an object, and so must terms.status"]
    unknown = (set(terms) - set(words.TERMS) - {"status"}) | (set(terms.get("status", {})) - set(words.LABELS))
    return [f"terms: unknown word '{w}' (allowed: {', '.join(words.TERMS)}, and status with "
            f"{', '.join(words.LABELS)})" for w in sorted(unknown)]


def source_problems(found):
    if not isinstance(found, dict) or not all(isinstance(v, dict) for v in found.values()):
        return ["sources must be an object of objects"]
    out = [f"unknown source '{s}' (allowed: {', '.join(SOURCES)})" for s in sorted(set(found) - set(SOURCES))]
    for name in sorted(set(found) & set(SOURCES)):
        out += [f"sources.{name}: unknown field '{f}'" for f in sorted(set(found[name]) - SOURCES[name])]
        states = found[name].get("states", {})
        if not isinstance(states, dict):
            out.append(f"sources.{name}.states must be an object")
            continue
        out += [f"sources.{name}.states: '{v}' isn't one of {', '.join(MEANINGS)}"
                for v in states.values() if v not in MEANINGS]
    return out


def session_id(session):
    """A session's full ID, or None when its fields don't say for certain which one it is."""
    resume, note = (str(session.get(f) or "") for f in ("resume", "note"))
    found = set(SESSION_ID.findall(resume))
    short = re.search(r"\battach ([0-9a-f]{8})(?![\w-])", resume)
    if short and not found:  # a note can name other sessions too
        found = {i for i in SESSION_ID.findall(note) if i.startswith(short[1])}
    return found.pop() if len(found) == 1 else None


def tracked(data):
    """Every ticket, pull request and other board named anywhere on the board."""
    rows = [data] + [r for s in ("items", "pieces", "asks") for r in data.get(s, [])]
    return {x for r in rows for x in r.get("refs", []) + r.get("links", []) if not is_web(x)}


def is_web(link):
    return link.startswith(("https://", "http://"))


def is_board(ref):
    return ref.startswith("board:")


def valid_ref(ref):
    if is_board(ref):
        # A relative path only: a board is a shared file, so it must not be able to name another computer.
        path = ref[6:]
        return path.endswith(".json") and not path.startswith("/") and not set(path) & set('\\:') and path.isprintable()
    if ref.startswith(("ado:wi/", "ado:pr/")):
        return ref.split("/", 1)[1].isdigit()
    if ref.startswith("gh:"):
        repo, _, num = ref[3:].partition("#")
        return num.isdigit() and repo.count("/") == 1 and all(repo.split("/"))
    return False


def edges(data):
    """What each item or piece waits on. A piece also waits on its own items."""
    out = {r["id"]: list(r.get("needs", [])) for s in ("items", "pieces") for r in data.get(s, [])}
    for i in data.get("items", []):
        if i.get("piece"):
            out[i["piece"]].append(i["id"])
    return out


def reach(start, graph):
    """Everything reachable from start, nearest first."""
    seen, queue = [], [start]
    while queue:
        for n in graph.get(queue.pop(0), []):
            if n not in seen:
                seen.append(n)
                queue.append(n)
    return seen


def find_loop(data):
    graph, state, path = edges(data), {}, []

    def visit(node):
        state[node] = "open"
        path.append(node)
        for nxt in graph.get(node, []):
            if state.get(nxt) == "open":
                return path[path.index(nxt):] + [nxt]
            if nxt not in state:
                found = visit(nxt)
                if found:
                    return found
        path.pop()
        state[node] = "closed"
        return None

    for node in graph:
        if node not in state:
            found = visit(node)
            if found:
                return found
    return None


def from_refs(refs, facts):
    """Status from tickets and pull requests, plus the sentence that explains it."""
    known = [(r, facts.get(r) or {}) for r in refs]
    why = "; ".join(f"{label(r)} {f.get('state', 'not read yet')}" for r, f in known)
    live = [(is_pr(r, f), f.get("status", "unknown")) for r, f in known if f.get("status") != "dropped"]
    aside, live = live, [x for x in live if x[1] != "parked"] or live  # a parked board says nothing about the rest
    if not live:
        # An abandoned pull request leaves the work undone; a removed ticket cancels it.
        cancelled = any(not is_pr(r, f) for r, f in known)
        return ("dropped" if cancelled else "todo"), why
    prs = {s for pr, s in live if pr}
    issues = {s for pr, s in live if not pr}
    every = prs | issues
    if every == {"done"}:
        return ("done" if len(aside) == len(live) else "parked"), why
    if "unknown" in every:
        return "unknown", why
    if every == {"parked"}:  # only another board can say this
        return "parked", why
    if "blocked" in issues:
        return "blocked", why
    if prs - {"done"}:
        return ("active" if "active" in prs else "review"), why
    if issues <= {"done", "review"}:
        return "review", why
    if issues == {"todo"} and not prs:
        return "todo", why
    return "active", why


def follows(row, facts, piece):
    """Whether a pull request on the piece decides this item, because the item has no refs of its own."""
    return not row.get("refs") and any(is_pr(r, facts.get(r) or {}) for r in piece.get("refs", []))


def item_status(row, facts, piece):
    """Tickets and pull requests decide progress; a person decides what they can't know.

    A ticket on the piece only settles the item: while it is open, it doesn't say which items have started.
    """
    typed, reason = row.get("status"), row.get("why", "")
    if typed in ("parked", "dropped"):
        return typed, reason
    derived, why = None, ""
    if row.get("refs"):
        derived, why = from_refs(row["refs"], facts)
    elif piece.get("refs"):
        whole, because = from_refs(piece["refs"], facts)
        if follows(row, facts, piece) or (not typed and whole in SETTLED | {"unknown"}):
            derived, why = whole, because
    if derived is None or (typed in ("blocked", "review") and derived != "done"):
        return typed or "todo", reason
    return derived, why


def piece_status(piece, statuses, facts):
    typed, reason = piece.get("status"), piece.get("why", "")
    if typed in ("parked", "dropped"):
        return typed, reason
    own, why = from_refs(piece["refs"], facts) if piece.get("refs") else (None, "")
    kinds = {s for s in [*statuses, own] if s and s not in ("parked", "dropped")}
    if not kinds:  # nothing live: say why it stopped
        if typed:
            return typed, reason
        return own or ("parked" if "parked" in statuses else "dropped" if statuses else "todo"), why
    if kinds == {"done"}:
        return ("parked" if own == "parked" else "done"), why
    if typed in ("blocked", "review"):
        return typed, reason
    if own == "blocked":
        return "blocked", why
    if kinds <= {"done", "review"}:
        return "review", why
    if kinds & {"active", "review", "done"}:
        return "active", why
    if "blocked" in kinds:
        return "blocked", why
    return ("unknown" if kinds == {"unknown"} else "todo"), why


def compute(data):
    """Everything the page needs, keyed by id."""
    facts = data.get("read", {})
    items, pieces = data.get("items", []), data.get("pieces", [])
    status, why = {}, {}
    by_id = {p["id"]: p for p in pieces}
    for i in items:
        status[i["id"]], why[i["id"]] = item_status(i, facts, by_id.get(i.get("piece"), {}))
    for p in pieces:
        status[p["id"]], why[p["id"]] = piece_status(
            p, [status[i["id"]] for i in items if i.get("piece") == p["id"]], facts)
    for a in data.get("asks", []):
        status[a["id"]] = "done" if a.get("status") == "answered" else "ask"

    waits = {r["id"]: [n for n in r.get("needs", []) if status[n] not in SETTLED] for r in items + pieces}
    direct = {}
    for r in items + pieces:
        if status[r["id"]] not in SETTLED:
            for n in waits[r["id"]]:
                direct.setdefault(n, []).append(r["id"])
    # Follow the whole chain of `needs`: a card that blocks one card that blocks ten holds up eleven. A held
    # piece counts as one, whatever is in it.
    holds = {n: reach(n, direct) for n in direct}

    graph, over = edges(data), {}
    shared = {i["id"] for i in items if not i.get("piece")}
    # Work a committed piece needs belongs above that piece, even when a postponed or stopped one needs it too.
    for p in sorted(pieces, key=lambda p: (bool(p.get("later")), status[p["id"]] in ("parked", "dropped"))):
        for n in reach(p["id"], graph):
            if n in shared:
                over.setdefault(n, p["id"])

    later = {p["id"] for p in pieces if p.get("later")}
    home = {i["id"]: i.get("piece") or over.get(i["id"]) for i in items}
    committed = [i for i in items if home[i["id"]] not in later]
    # Unfinished cards of a parked or dropped piece stopped with it, so they aren't work left to do.
    counted = {i: status[home[i]] if status.get(home[i]) in ("parked", "dropped") and status[i] != "done" else status[i]
               for i in home}
    def idle(row):
        """Whether the card stands for other boards on which no card can start."""
        found = [facts.get(r) or {} for r in row.get("refs", [])]
        live = [f for f in found if f.get("status") != "dropped"]
        return bool(live) and all(f.get("waiting") for f in live)

    ready = [i["id"] for i in committed
             if status[i["id"]] == "todo" and not idle(i) and not waits[i["id"]] and not waits.get(i.get("piece"))
             and status.get(home[i["id"]]) not in ("parked", "dropped") and status.get(i.get("piece")) != "blocked"]
    counts = {}
    for i in committed:
        counts[counted[i["id"]]] = counts.get(counted[i["id"]], 0) + 1

    impact = {r["id"]: r.get("impact") for r in items + data.get("asks", [])}

    def first(idents):
        """The highest impact, then what holds up the most."""
        return sorted(idents, key=lambda i: ((IMPACTS + [None]).index(impact[i]), -len(holds.get(i, []))))

    asks = {a["id"]: a for a in data.get("asks", []) if status[a["id"]] == "ask"}
    moving = [i for s in ("blocked", "review", "active") for i in first(
        [r["id"] for r in items if status[r["id"]] == s])]
    return {"status": status, "why": why, "waits": waits, "holds": holds, "over": over,
            "ready": first(ready), "asks": [asks[i] for i in first(asks)], "moving": moving, "impact": impact,
            "counts": counts, "counted": counted}


def whole(data):
    """What another board says about this one: its status, and the counts that explain it."""
    c = compute(data)
    parts = [s for s, n in c["counts"].items() for _ in range(n)]
    pieces = {p["id"]: c["status"][p["id"]] for p in data.get("pieces", []) if not p.get("later")}
    states = set(parts) | set(pieces.values())
    live = states - {"parked", "dropped"}
    # A piece counts as started once one of its cards is done, so its own status can't show that work is moving.
    # What it is typed as, or what its own refs say, can.
    split, own = {i.get("piece") for i in data.get("items", [])}, set(parts)
    for p in data.get("pieces", []):
        if p["id"] in pieces and not p.get("status") and p.get("refs"):
            own.add(from_refs(p["refs"], data.get("read", {}))[0])
        elif p["id"] in pieces and (p.get("status") or p["id"] not in split):
            own.add(pieces[p["id"]])
    # A decision only holds the effort up through work that is committed and hasn't been stopped.
    later, stopped = {p["id"] for p in data.get("pieces", []) if p.get("later")}, ("parked", "dropped")
    going = {p for p, s in pieces.items() if s not in stopped} | {
        i["id"] for i in data.get("items", []) if c["counted"][i["id"]] not in stopped
        and (i.get("piece") or c["over"].get(i["id"])) not in later}
    stuck = "blocked" in own or any(going & set(c["holds"].get(a["id"], [])) for a in c["asks"])
    if not live:
        status = "parked" if "parked" in states else "dropped" if states else "todo"
    elif live <= {"done", "review"}:
        status = "done" if live == {"done"} and not c["asks"] else "review"  # an open decision isn't finished work
    elif own & {"active", "review"}:
        status = "active"
    elif "unknown" in live | own:
        status = "unknown"
    elif stuck and not c["ready"]:  # one stuck card doesn't block an effort that has other work to start
        status = "blocked"
    else:
        status = "active" if "done" in live | own else "todo"
    return {"status": status, "done": parts.count("done"), "decisions": len(c["asks"]), "unread": parts.count("unknown"),
            "waiting": bool(data.get("items")) and not c["ready"],
            "total": len([s for s in parts if s not in ("parked", "dropped")])}


def lagging(data, status):
    """Tickets that say less than the card or piece they are on: work moved, but nobody moved the ticket."""
    facts, out = data.get("read", {}), []
    for i in data.get("items", []) + data.get("pieces", []):
        s, refs = status[i["id"]], i.get("refs", [])
        if s not in ("active", "review", "done"):
            continue
        prs = {facts[r].get("status") for r in refs if r in facts and is_pr(r, facts[r])} - {"dropped"}
        landed = prs == {"done"} or i.get("status") == "review"
        for r in refs + i.get("links", []):
            f = facts.get(r, {})
            if is_board(r) or is_pr(r, f) or f.get("status") != "todo":
                continue
            # GitHub issues have no "in progress": one that stays open is only behind once its work has landed.
            if not r.startswith("gh:") or (r in refs and landed):
                out.append((i["id"], s, r, f["state"]))
    return out


def is_pr(ref, fact):
    """GitHub numbers issues and pull requests together, so only what was read says which it is."""
    return ref.startswith("ado:pr/") or fact.get("kind") == "pr"


def label(ref):
    if is_board(ref):
        return ref[6:-5].split("/")[-1]
    if ref.startswith("ado:pr/"):
        return "PR " + ref[7:]
    if ref.startswith("ado:wi/"):
        return ref[7:]
    if ref.startswith("gh:"):
        return ref[3:].split("/", 1)[1]
    return ref
