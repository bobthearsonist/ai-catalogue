#!/usr/bin/env python3
"""Keep a data-backed status board: one JSON file in, one HTML page out.

  board.py init    BOARD.json --title "..." [--goal "..."]
  board.py add     BOARD.json SECTION '{"id": "...", ...}' ...   (or - to read a JSON object or list from stdin)
  board.py set     BOARD.json ID field=value ...                 (field= clears it; lists and objects as JSON)
  board.py set     BOARD.json -                                  (many at once: {"ID": {"field": value}} on stdin)
  board.py remove  BOARD.json ID                                 (added by mistake; use status=dropped for cancelled work)
  board.py move    BOARD.json ID OTHER                           (put it before OTHER, in the same section)
  board.py refresh BOARD.json                                    (read tickets, pull requests and other boards, then render)
  board.py check | summary | render BOARD.json

SECTION: phases, rows, pieces, items, asks, sessions. `set BOARD.json board ...` changes the board's own fields.
"""
import argparse
import contextlib
import datetime
import json
import os
import pathlib
import sys
import time

if sys.version_info < (3, 9):
    sys.exit("board.py needs Python 3.9 or later")
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import model  # noqa: E402
import page  # noqa: E402
import sources  # noqa: E402
import words  # noqa: E402


class Refused(Exception):
    pass


def now():
    return datetime.datetime.now().astimezone().isoformat(timespec="seconds")


@contextlib.contextmanager
def locked(path):
    """One writer at a time, across processes. A lock older than a minute was left by a crash."""
    lock = path.with_name(path.name + ".lock")
    deadline = time.monotonic() + 15
    while True:
        try:
            os.close(os.open(lock, os.O_CREAT | os.O_EXCL | os.O_WRONLY))
            break
        except (FileExistsError, PermissionError):  # Windows reports a lock being deleted as PermissionError
            with contextlib.suppress(OSError):
                if time.time() - lock.stat().st_mtime > 60:
                    lock.unlink()
                    continue
            if time.monotonic() > deadline:
                if not lock.exists():
                    raise Refused(f"can't write in {path.parent}")
                raise Refused(f"another session is writing the board; delete {lock} if none is")
            time.sleep(0.05)
    try:
        yield
    finally:
        with contextlib.suppress(OSError):
            lock.unlink()


def replace(path, text):
    temp = path.with_name(f"{path.name}.{os.getpid()}.tmp")
    temp.write_bytes(text.encode("utf-8"))
    for attempt in range(40):
        try:
            os.replace(temp, path)
            return
        except PermissionError:  # a viewer or sync client has the file open for a moment
            if attempt == 39:
                temp.unlink()
                raise
            time.sleep(0.05)


def load(path):
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError:
        raise Refused(f"{path} doesn't exist; create it with init")
    except ValueError as e:
        raise Refused(f"{path} isn't valid JSON: {e}")
    if isinstance(data, dict):
        for section in model.SECTIONS:
            data.setdefault(section, [])
    return data


def load_valid(path):
    data = load(path)
    bad = model.problems(data)
    if bad:
        raise Refused("fix the board first, with set or remove:\n  " + "\n  ".join(bad))
    return data


def save(path, data):
    bad = model.problems(data)
    if bad:
        raise Refused("nothing was written:\n  " + "\n  ".join(bad))
    named = model.tracked(data)
    data["read"] = {r: f for r, f in data.get("read", {}).items() if r in named}
    drawn = page.render(data)  # first, so data the page can't draw is never saved
    replace(path, json.dumps(data, indent=1, ensure_ascii=False) + "\n")
    out = path.with_suffix(".html")
    try:
        replace(out, drawn)
    except PermissionError:
        raise Refused(f"the data was saved, but {out} is open in another program; close it, then run render")
    return out


def find(data, ident):
    for section in model.SECTIONS:
        for row in data.get(section, []):
            if isinstance(row, dict) and str(row.get("id")) == ident:  # also finds an id saved as a number
                return section, row
    raise Refused(f"no '{ident}' on the board")


def parse_value(text):
    if text.startswith(("[", "{")) or text in ("true", "false"):
        try:
            return json.loads(text)
        except ValueError as e:
            raise Refused(f"not valid JSON: {text} ({e})")
    return text


def cmd_init(path, args):
    if path.suffix != ".json":
        raise Refused("name the data file BOARD.json; the page is drawn beside it as BOARD.html")
    for old in (path, path.with_suffix(".html")):
        if old.exists():
            raise Refused(f"{old} already exists")
    path.parent.mkdir(parents=True, exist_ok=True)
    data = {"title": args.title, "goal": args.goal or "", "terms": {}, "sources": {}, "changed": now(), "read": {}}
    data.update({s: [] for s in model.SECTIONS})
    print(save(path, data))


def refuse_typed_progress(data, idents):
    """Say so when a typed status would be ignored, instead of accepting it silently."""
    if model.problems(data):
        return  # save reports these
    facts, pieces = data.get("read", {}), {p["id"]: p for p in data["pieces"]}
    for i in data["items"]:
        piece = pieces.get(i.get("piece"), {})
        if i["id"] in idents and i.get("status", "review") not in model.BY_HAND and model.follows(i, facts, piece):
            refs = ", ".join(model.label(r) for r in piece["refs"])
            raise Refused(f"nothing was written:\n  items {i['id']}: its status is read from {refs} on "
                          f"{piece['id']}, so '{i['status']}' can't be typed")


def cmd_add(path, args):
    rows = []
    for text in args.json:
        try:
            value = json.loads(sys.stdin.read() if text == "-" else text)
        except ValueError as e:
            raise Refused(f"not valid JSON: {e}")
        rows += value if isinstance(value, list) else [value]
    with locked(path):
        data = load(path)
        data.setdefault(args.section, []).extend(rows)
        refuse_typed_progress(data, [r.get("id") for r in rows if isinstance(r, dict)])
        data["changed"] = now()
        save(path, data)
    print(f"added {len(rows)} to {args.section}")


def cmd_set(path, args):
    if args.id == "-":
        try:
            edits = json.loads(sys.stdin.read())
        except ValueError as e:
            raise Refused(f"not valid JSON: {e}")
        if not isinstance(edits, dict) or not all(isinstance(v, dict) for v in edits.values()):
            raise Refused('set - reads {"ID": {"field": value}}')
    else:
        changes = {}
        for pair in args.changes:
            field, eq, value = pair.partition("=")
            if not eq:
                raise Refused(f"'{pair}' isn't field=value")
            changes[field] = parse_value(value)
        if not changes:
            raise Refused("nothing to set: give field=value")
        edits = {args.id: changes}
    with locked(path):
        data = load(path)
        before = {} if model.problems(data) else model.compute(data)["status"]  # a broken board can still be repaired
        for ident, changes in edits.items():
            change(data, ident, changes)
        refuse_typed_progress(data, [i for i, changes in edits.items() if "status" in changes])
        data["changed"] = now()
        save(path, data)
    after = model.compute(data)["status"]
    for ident in edits:
        old, new = before.get(ident), after.get(ident)
        print(f"{ident}: {old} -> {new}" if old != new else f"{ident}: updated")


def change(data, ident, changes):
    if ident == "board":
        unknown = {f for f, v in changes.items() if f not in model.TOP and (v not in ("", None) or f not in data)}
        if unknown:
            raise Refused(f"unknown board field: {', '.join(sorted(unknown))} (allowed: {', '.join(sorted(model.TOP))})")
        row, section = data, "board"
    else:
        section, row = find(data, ident)
    for field, value in changes.items():
        if value in ("", None):
            row.pop(field, None)
        else:
            row[field] = value
    if "status" in changes and section in ("items", "pieces"):
        row["at"] = now()


def cmd_remove(path, args):
    with locked(path):
        data = load(path)
        section, row = find(data, args.id)
        data[section].remove(row)
        data["changed"] = now()
        save(path, data)
    print(f"{args.id}: removed from {section}")


def cmd_move(path, args):
    with locked(path):
        data = load(path)
        section, row = find(data, args.id)
        beside, other = find(data, args.other)
        if section != beside or row is other:
            raise Refused(f"'{args.id}' and '{args.other}' must be two rows of the same section")
        data[section].remove(row)
        data[section].insert(data[section].index(other), row)
        data["changed"] = now()
        save(path, data)
    print(f"{args.id}: now before {args.other}")


def leads_back(child, home):
    """Whether following the boards that a board takes its status from ends at home."""
    seen, queue = set(), [child.resolve()]
    while queue:
        path = queue.pop()
        if path == home.resolve():
            return True
        if path in seen:
            continue
        seen.add(path)
        with contextlib.suppress(Exception):  # one that can't be read leads nowhere
            data = load_valid(path)
            queue += [(path.parent / r[6:]).resolve() for s in ("items", "pieces") for row in data[s]
                      for r in row.get("refs", []) if model.is_board(r)]
    return False


def read_boards(refs, home, deciding):
    """The state of other boards, from their files as they are. Nothing is refreshed or written there."""
    out = {}
    for ref in refs:
        path = home.parent / ref[6:]
        try:
            if not path.is_file():
                raise Refused("no board file there")
            if ref in deciding and leads_back(path, home):
                raise Refused("the two boards take their status from each other; put one of them in links instead")
            out[ref] = board_state(path)
        except Refused as e:
            out[ref] = {"error": str(e)}
    return out


def board_state(path):
    """What another board's file says. The reason it can't be read may quote that file, so it isn't passed on."""
    try:
        data = load_valid(path)
        found, say = model.whole(data), words.labels(data)
        decisions = found["decisions"]
        state = [f"{found['done']} of {found['total']} {say['done']}" if found["total"] else say[found["status"]]]
        if found["unread"]:
            state.append(f"{found['unread']} {say['unknown']}")
        named = {r for s in ("items", "pieces") for row in data[s] for r in row.get("refs", [])}
        failed = sum(1 for r in named if data.get("read", {}).get(r, {}).get("error"))
        if failed:
            state.append(f"{failed} could not be read")
        if decisions:
            state.append(f"{decisions} decision{'' if decisions == 1 else 's'} open")
        # Only a board that reads states can have old ones. One that never has can't say how old they are.
        fact = {**found, "kind": "board", "title": data["title"], "state": ", ".join(state),
                "old": bool(named) and is_old(data), "as_of": data.get("read_at" if named else "changed", "")}
        json.dumps(fact, ensure_ascii=False).encode()  # text that can't be saved would stop this board's own refresh
        return fact
    except Exception:  # noqa: BLE001 - one bad file mustn't stop the others from being read
        raise Refused("can't be read as a board") from None


def is_old(data):
    """Whether a board's own states are older than it allows."""
    try:
        read = datetime.datetime.fromisoformat(data["read_at"])
        return datetime.datetime.now().astimezone() - read > datetime.timedelta(
            hours=float(data.get("stale_after_hours", 24)))
    except (KeyError, TypeError, ValueError, OverflowError):
        return False  # never read, which its state says


def left_out(data):
    """Work under the effort's own tickets that the board never mentions."""
    known = model.tracked(data) | set(data.get("left_out", []))
    found = [r for r in sources.belonging(data.get("links", []), data.get("sources", {})) if r not in known]
    facts = sources.read_all(found, data.get("sources", {})) if found else {}
    return ([f"{model.label(r)}: {f['title']} ({f['state']})" for r, f in facts.items()
             if f.get("status", "dropped") != "dropped"],
            [f"{model.label(r)}: {f['error']}" for r, f in facts.items() if "error" in f])


def cmd_refresh(path, _args):
    data = load_valid(path)
    refs = sorted(model.tracked(data))
    if not refs:
        print("no tickets, pull requests or other boards on the board")
        return
    boards = [r for r in refs if model.is_board(r)]
    deciding = {r for s in ("items", "pieces") for row in data[s] for r in row.get("refs", [])}
    # Before the lock: the network can be slow.
    facts = {**sources.read_all([r for r in refs if r not in boards], data.get("sources", {})),
             **read_boards(boards, path, deciding)}
    at, failed = now(), []
    with locked(path):
        data = load(path)
        old = model.compute(data)["status"]
        read = data.setdefault("read", {})
        for ref, fact in facts.items():
            if "error" in fact:
                read.setdefault(ref, {})["error"] = fact["error"]  # keep the last good state beside the error
                failed.append(f"{ref[6:] if model.is_board(ref) else model.label(ref)}: {fact['error']}")
            else:
                read[ref] = {**fact, "at": at}
        # A board that is only linked says nothing about how fresh this one is.
        if any("error" not in f for r, f in facts.items() if r in deciding or not model.is_board(r)):
            data["read_at"] = at
        save(path, data)
    new = model.compute(data)["status"]
    changed = [f"  {k}: {old.get(k)} -> {v}" for k, v in new.items() if old.get(k) != v]
    print(f"read {len(facts) - len(failed)} of {len(facts)}; {len(changed)} changed")
    print("\n".join(changed) if changed else "", end="\n" if changed else "")
    unsure = sorted({(f["state"], f["status"]) for r, f in facts.items()
                     if not model.is_board(r) and (f.get("status") == "unknown" or f.get("guessed"))})
    if unsure:
        print("states to confirm in sources.ado.states: " + ", ".join(
            f"{state} ({'no meaning' if status == 'unknown' else 'read as ' + status})" for state, status in unsure)
              + f". Meanings: {', '.join(model.MEANINGS)}")
    aged = [r[6:] for r in boards if r in deciding and facts[r].get("old")]
    if aged:
        print("boards whose own states are old (refresh them, then this one): " + ", ".join(aged))
    try:
        extra, unread = left_out(data)
        failed += unread
    except Exception as e:  # noqa: BLE001 - this is a check on top of the refresh, which has already been saved
        failed.append(f"work under the effort's tickets: {e}")
        extra = []
    if extra:
        print("under this effort's tickets but not on the board (add them, or list them in the board's left_out):\n  "
              + "\n  ".join(extra))
    if failed:
        raise Refused("couldn't read:\n  " + "\n  ".join(failed))


def cmd_check(path, _args):
    bad = model.problems(load(path))
    if bad:
        raise Refused("\n  ".join(["problems:"] + bad))
    print("valid")


def cmd_render(path, _args):
    with locked(path):
        print(save(path, load(path)))


def cmd_summary(path, _args):
    data = load_valid(path)
    c, say = model.compute(data), words.labels(data)
    names = {i["id"]: i["title"] for i in data["items"]}

    def held(ident):
        n = len(c["holds"].get(ident, []))
        return f" (holds up {n})" if n else ""

    def rated(ident):
        rating = c["impact"].get(ident)
        return f" [{rating} {words.terms(data)['impact']}]" if rating else ""

    counts = ", ".join(f"{n} {say[s]}" for s, n in c["counts"].items())
    print(f"{data['title']}: {counts or 'no cards yet'}")
    print(f"states read: {data.get('read_at', 'never')}")
    for p in data["pieces"]:
        print(f"{p['name']} [{p['id']}]: {say[c['status'][p['id']]]}")
    for a in c["asks"]:
        print(f"decision for {a.get('who', '(no one named)')}: {a['id']}: {a['question']}{rated(a['id'])}{held(a['id'])}")
    for i in c["moving"] + [i for i in names if c["status"][i] == "unknown"]:
        until = f" (can't finish before {', '.join(c['waits'][i])})" if c["waits"][i] else ""
        print(f"{say[c['status'][i]]}: {i}: {names[i]}{rated(i)}{until}")
    for i in data["items"] + data["pieces"]:
        for f in (data.get("read", {}).get(r, {}) for r in i.get("refs", []) if model.is_board(r)):
            if f.get("state"):
                print(f"board of {i['id']}: {f['title']}: {f['state']} (as of {f['as_of'] or 'an unknown time'})")
    for i in c["ready"]:
        print(f"ready to start: {i}: {names[i]}{rated(i)}{held(i)}")
    for i, s, ref, state in model.lagging(data, c["status"]):
        print(f"ticket behind the work: {model.label(ref)} is {state}, but {i} is {say[s]}")


def main(argv=None):
    for stream in (sys.stdout, sys.stderr):
        stream.reconfigure(encoding="utf-8")
    if hasattr(sys.stdin, "reconfigure"):
        sys.stdin.reconfigure(encoding="utf-8-sig")  # PowerShell can start piped text with a byte order mark
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="cmd", required=True)
    for name in ("init", "add", "set", "remove", "move", "refresh", "check", "summary", "render"):
        p = sub.add_parser(name)
        p.add_argument("board", type=pathlib.Path)
        if name == "init":
            p.add_argument("--title", required=True)
            p.add_argument("--goal")
        if name == "add":
            p.add_argument("section", choices=model.SECTIONS)
            p.add_argument("json", nargs="+")
        if name in ("set", "remove", "move"):
            p.add_argument("id")
        if name == "move":
            p.add_argument("other")
        if name == "set":
            p.add_argument("changes", nargs="*", metavar="field=value")
    args = parser.parse_args(argv)
    try:
        globals()["cmd_" + args.cmd](args.board, args)
    except Refused as e:
        print(f"board.py: {e}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
