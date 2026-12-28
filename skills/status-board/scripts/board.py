#!/usr/bin/env python3
"""Keep a data-backed status board: one JSON file in, one HTML page out.

  board.py init    BOARD.json --title "..." [--goal "..."]
  board.py add     BOARD.json SECTION '{"id": "...", ...}' ...   (or - to read a JSON object or list from stdin)
  board.py set     BOARD.json ID field=value ...                 (field= clears it; lists and objects as JSON)
  board.py set     BOARD.json -                                  (many at once: {"ID": {"field": value}} on stdin)
  board.py refresh BOARD.json                                    (read tickets and pull requests, then render)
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

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import model  # noqa: E402
import page  # noqa: E402
import sources  # noqa: E402

TOP = {"title", "goal", "links", "terms", "sources", "stale_after_hours"}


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
                raise Refused(f"another session is writing the board; delete {lock} if none is")
            time.sleep(0.05)
    try:
        yield
    finally:
        with contextlib.suppress(OSError):
            lock.unlink()


def replace(path, text):
    temp = path.with_name(f"{path.name}.{os.getpid()}.tmp")
    temp.write_text(text, encoding="utf-8", newline="\n")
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
        return json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError:
        raise Refused(f"{path} doesn't exist; create it with init")
    except ValueError as e:
        raise Refused(f"{path} isn't valid JSON: {e}")


def save(path, data):
    bad = model.problems(data)
    if bad:
        raise Refused("nothing was written:\n  " + "\n  ".join(bad))
    replace(path, json.dumps(data, indent=1, ensure_ascii=False) + "\n")
    out = path.with_suffix(".html")
    replace(out, page.render(data))
    return out


def find(data, ident):
    for section in model.SECTIONS:
        for row in data.get(section, []):
            if row["id"] == ident:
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
    if path.exists():
        raise Refused(f"{path} already exists")
    data = {"title": args.title, "goal": args.goal or "", "terms": {}, "sources": {}, "changed": now(), "read": {}}
    data.update({s: [] for s in model.SECTIONS})
    print(save(path, data))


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
        before = model.compute(data)["status"]
        for ident, changes in edits.items():
            change(data, ident, changes)
        data["changed"] = now()
        save(path, data)
    after = model.compute(data)["status"]
    for ident in edits:
        old, new = before.get(ident), after.get(ident)
        print(f"{ident}: {old} -> {new}" if old != new else f"{ident}: updated")


def change(data, ident, changes):
    if ident == "board":
        unknown = set(changes) - TOP
        if unknown:
            raise Refused(f"unknown board field: {', '.join(sorted(unknown))} (allowed: {', '.join(sorted(TOP))})")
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


def cmd_refresh(path, _args):
    data = load(path)
    rows = [data] + [row for s in ("items", "pieces", "asks") for row in data.get(s, [])]
    refs = sorted({r for row in rows for r in row.get("refs", []) + row.get("links", []) if not model.is_web(r)})
    if not refs:
        print("no tickets or pull requests on the board")
        return
    facts = sources.read_all(refs, data.get("sources", {}))  # before the lock: the network can be slow
    at, failed = now(), []
    with locked(path):
        data = load(path)
        old = model.compute(data)["status"]
        read = data.setdefault("read", {})
        for ref, fact in facts.items():
            if "error" in fact:
                read.setdefault(ref, {})["error"] = fact["error"]  # keep the last good state beside the error
                failed.append(f"{model.label(ref)}: {fact['error']}")
            else:
                read[ref] = {**fact, "at": at}
        if len(failed) < len(facts):
            data["read_at"] = at
        save(path, data)
    new = model.compute(data)["status"]
    changed = [f"  {k}: {old.get(k)} -> {v}" for k, v in new.items() if old.get(k) != v]
    print(f"read {len(facts) - len(failed)} of {len(facts)}; {len(changed)} changed")
    print("\n".join(changed) if changed else "", end="\n" if changed else "")
    unmapped = sorted({f["state"] for f in facts.values() if f.get("status") == "unknown"})
    if unmapped:
        print(f"no meaning set for: {', '.join(unmapped)}. Map them in sources.ado.states "
              f"to one of todo, active, review, done, dropped")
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
    data = load(path)
    c = model.compute(data)
    names = {i["id"]: i["title"] for i in data["items"]}
    print(f"{data['title']}: " + ", ".join(f"{n} {s}" for s, n in c["counts"].items()))
    print(f"states read: {data.get('read_at', 'never')}")
    for p in data["pieces"]:
        print(f"piece {p['id']} ({p['name']}): {c['status'][p['id']]}")
    for a in data["asks"]:
        if c["status"][a["id"]] == "ask":
            print(f"decision for {a.get('who', '(no one named)')}: {a['id']}: {a['question']} "
                  f"(holds up {len(c['holds'].get(a['id'], []))})")
    for s in ("blocked", "active", "review", "unknown"):
        for i in names:
            if c["status"][i] == s:
                held = f" (can't finish before {', '.join(c['waits'][i])})" if c["waits"][i] else ""
                print(f"{s}: {i}: {names[i]}{held}")
    for i in c["ready"]:
        print(f"ready to start: {i}: {names[i]}")
    for i, s, ref, state in model.lagging(data, c["status"]):
        print(f"ticket behind the work: {model.label(ref)} is {state}, but {i} is {s}")


def main(argv=None):
    for stream in (sys.stdout, sys.stderr):
        stream.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="cmd", required=True)
    for name in ("init", "add", "set", "refresh", "check", "summary", "render"):
        p = sub.add_parser(name)
        p.add_argument("board", type=pathlib.Path)
        if name == "init":
            p.add_argument("--title", required=True)
            p.add_argument("--goal")
        if name == "add":
            p.add_argument("section", choices=model.SECTIONS)
            p.add_argument("json", nargs="+")
        if name == "set":
            p.add_argument("id")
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
