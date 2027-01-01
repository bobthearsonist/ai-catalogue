"""Draw the board as one self-contained HTML page.

All layout is HTML and CSS. The one script shows how old the states are and opens a collapsed phase when a link
points into it.
"""
import datetime
import html
import re
import urllib.parse

import model
import words

GLYPHS = {"done": "✓", "review": "◔", "active": "▶", "todo": "○", "blocked": "✕", "parked": "‖", "dropped": "–",
          "unknown": "?"}
ORDER = ["done", "review", "active", "blocked", "unknown", "todo", "parked", "dropped"]


def esc(value):
    return html.escape(str(value), quote=True)


def anchor(ident):
    return "i-" + re.sub(r"[^A-Za-z0-9_-]", lambda m: f"_{ord(m[0]):x}", ident)


def when(iso):
    try:
        t = datetime.datetime.fromisoformat(iso)
    except (TypeError, ValueError):
        return str(iso or "")
    return f"{t.day} {t:%b}" + (f" {t:%H:%M}" if "T" in str(iso) else "")


def text(value):
    """Let long names wrap between camel-case words and after slashes, not mid-word."""
    return re.sub(r"(?<=[a-z])(?=[A-Z])|(?<=/)", "<wbr>", esc(value))


class Page:
    def __init__(self, data):
        self.d = data
        self.c = model.compute(data)
        self.facts = data.get("read", {})
        self.terms = words.terms(data)
        self.labels = words.labels(data)
        self.names = {r["id"]: r.get("title") or r.get("name") or r.get("question")
                      for s in ("items", "pieces", "asks") for r in data.get(s, [])}
        self.drawn = {r["id"] for s in ("items", "pieces") for r in data.get(s, [])}

    # Small parts

    def ref(self, ref, state_text=False):
        if model.is_web(ref):
            host = ref.split("/")[2]
            return f'<a class="ref" href="{esc(ref)}" title="{esc(ref)}">{esc(host)}</a>'
        fact = self.facts.get(ref, {})
        state = fact.get("status") if fact.get("status") in words.LABELS else "unknown"
        note = f'{fact.get("title", "not read yet")} · {fact.get("state", "state unknown")}'
        if fact.get("error"):
            note += f' · last read failed: {fact["error"]}'
        tail = f' {esc(fact["state"])}{self.age(fact)}' if state_text and fact.get("state") else ""
        said = "" if tail else f'<span class="sr"> {esc(self.labels[state])}</span>'
        body = f'<i class="dot s-{state}"></i>{esc(model.label(ref))}{said}{tail}{" ⚠" if fact.get("error") else ""}'
        url = fact.get("url", "")
        if model.is_board(ref):  # its page sits beside its data
            url = urllib.parse.quote(ref[6:-5] + ".html")
        if model.is_board(ref) or url.startswith("https://"):
            return f'<a class="ref" href="{esc(url)}" title="{esc(note)}">{body}</a>'
        return f'<span class="ref" title="{esc(note)}">{body}</span>'

    def age(self, fact):
        """How long an unfinished pull request had been open when it was last read."""
        if fact.get("status") in model.SETTLED or not (fact.get("opened") and fact.get("at")):
            return ""
        days = (datetime.date.fromisoformat(fact["at"][:10]) - datetime.date.fromisoformat(fact["opened"])).days
        return f' · open {days} day{"" if days == 1 else "s"}' if days > 0 else ""

    def boards(self, row):
        """How far along the boards are that this card or piece takes its status from."""
        out = ""
        for f in (self.facts.get(r, {}) for r in row.get("refs", []) if model.is_board(r)):
            if f.get("state"):
                as_of = f' · as of {esc(when(f["as_of"]))}' if f.get("as_of") else ""
                if f.get("total"):
                    out += f'<div class="part"><i style="width:{round(100 * f["done"] / f["total"])}%"></i></div>'
                out += (f'<div class="meta"><b>{esc(f["state"])}</b>{as_of}</div>')
        return out

    def refs(self, row):
        found = row.get("refs", []) + row.get("links", [])
        return f'<div class="refs">{"".join(self.ref(r) for r in found)}</div>' if found else ""

    def jump(self, ident):
        if self.c["status"].get(ident) == "done" and ident not in self.drawn:
            return esc(ident)  # an answered ask is no longer on the page
        return f'<a href="#{anchor(ident)}" title="{esc(self.names.get(ident, ""))}">{esc(ident)}</a>'

    def jumps(self, idents, most=3):
        shown = ", ".join(self.jump(i) for i in idents[:most])
        rest = idents[most:]
        return shown + (f' <span title="{esc(", ".join(rest))}">+{len(rest)}</span>' if rest else "")

    def impact(self, ident):
        rating = self.c["impact"].get(ident)
        return " " + self.rating(rating) if rating else ""

    def rating(self, name):
        return f'<b class="impact i-{name}" title="{name} {esc(self.terms["impact"])}">{name.capitalize()}</b>'

    def card(self, item):
        i, c = item["id"], self.c
        status, held = c["status"][i], c["holds"].get(i, [])
        lines = [self.boards(item)]
        if item.get("why") and c["why"][i] == item["why"]:
            lines.append(f'<div class="why">{esc(c["why"][i])}</div>')
        if c["waits"][i] and status not in model.SETTLED:
            lines.append(f'<div class="meta">waits on {self.jumps(c["waits"][i])}</div>')
        extra = [f'<b title="{esc(", ".join(held))}">holds up {len(held)}</b>'] if held else []
        extra += [esc(item[f]) for f in ("size", "note") if item.get(f)]
        if item.get("added"):
            extra.append(f'<b>added {esc(when(item["added"]))}</b>')
        if extra:
            lines.append(f'<div class="meta">{" · ".join(extra)}</div>')
        cls = " waits" if status == "todo" and i not in c["ready"] else ""
        tip = c["why"][i] or ("nothing in its way" if i in c["ready"] else "")
        return (f'<div class="card s-{status}{cls}" id="{anchor(i)}" title="{esc(tip)}">'
                f'<div class="top"><div><b>{text(i)}</b>{self.impact(i)}</div><span>{GLYPHS[status]} {esc(self.labels[status])}</span></div>'
                f'<div class="what">{text(item["title"])}</div>{"".join(lines)}{self.refs(item)}</div>')

    def tally(self, statuses):
        live = [s for s in statuses if s not in ("parked", "dropped")]
        return f'{live.count("done")} of {len(live)} done'

    # Sections

    def header(self):
        d, counts = self.d, self.c["counts"]
        total = sum(n for s, n in counts.items() if s != "dropped") or 1
        bar = "".join(f'<span class="s-{s}" style="flex:{counts[s]}" title="{counts[s]} {esc(self.labels[s])}">'
                      f'<b>{counts[s]}</b> {esc(self.labels[s])}</span>'
                      for s in ORDER if counts.get(s) and s != "dropped")
        done = round(100 * counts.get("done", 0) / total)
        read = d.get("read_at")
        tracked = any(r.get("refs") or r.get("links") for s in ("items", "pieces") for r in d.get(s, []))
        what = "states" if any(map(model.is_board, model.tracked(d))) else "ticket and pull request states"
        fresh = (f'{what} read <time datetime="{esc(read)}">{esc(when(read))}</time>' if read
                 else f"{what} never read" if tracked else "statuses are kept by hand")
        failed = sum(1 for f in self.facts.values() if f.get("error"))
        links = "".join(self.ref(x) for x in d.get("links", []))
        return (f'<header><h1>{esc(d["title"])}</h1><p>{esc(d.get("goal", ""))}</p>'
                f'<div class="refs">{links}</div>'
                f'<p class="fresh" data-stale="{esc(d.get("stale_after_hours", 24))}">{fresh}'
                f'{f" · <b>{failed} could not be read</b>" if failed else ""}'
                f'{" · board changed " + esc(when(d["changed"])) if d.get("changed") else ""}<span id="age"></span></p>'
                f'<div class="bar" role="group" aria-label="{done}% of {esc(self.terms["items"])} done">{bar}</div></header>')

    def summary(self):
        c, t = self.c, self.terms
        rows = []
        for a in c["asks"]:
            held = c["holds"].get(a["id"], [])
            small = ([f"holds up {self.jumps(held)}"] if held else []) + (
                [f"asked {esc(when(a['since']))}"] if a.get("since") else [])
            tail = f' <span class="meta">{" · ".join(small)}</span>' if small else ""
            links = "".join(self.ref(x) for x in a.get("links", []))
            who = f'<b>{esc(a["id"])}</b>{self.impact(a["id"])}<b>{" · " + esc(a["who"]) if a.get("who") else ""}:</b> '
            rows.append(f'<li id="{anchor(a["id"])}">{who}{esc(a["question"])}{tail} {links}</li>')
        items = {i["id"]: i for i in self.d.get("items", [])}
        flight = [f'<li><span class="pill s-{c["status"][i["id"]]}">{esc(self.labels[c["status"][i["id"]]])}</span> '
                  f'{self.jump(i["id"])}{self.impact(i["id"])} {esc(i["title"])} {"".join(self.ref(r, True) for r in i.get("refs", []))}'
                  + (f' <span class="meta">waits on {self.jumps(c["waits"][i["id"]])}</span>' if c["waits"][i["id"]] else "")
                  + "</li>"
                  for i in map(items.get, c["moving"])]
        start = [f'<li>{self.jump(i)}{self.impact(i)} {esc(self.names[i])}'
                 + (f' <span class="meta">holds up {len(c["holds"][i])}</span>' if c["holds"].get(i) else "")
                 + "</li>" for i in c["ready"]]
        elsewhere = [(r["id"], sum(self.facts.get(x, {}).get("decisions", 0)
                                   for x in r.get("refs", []) if model.is_board(x)))
                     for s in ("pieces", "items") for r in self.d.get(s, [])]
        elsewhere = sorted([x for x in elsewhere if x[1]], key=lambda x: -x[1])
        named = {x for s in ("pieces", "items") for r in self.d.get(s, []) for x in r.get("refs", []) if model.is_board(x)}
        total = sum(self.facts.get(x, {}).get("decisions", 0) for x in named)  # two cards may name the same board
        note = (f'<p class="meta">{total} open on other boards: '
                f'{", ".join(f"{self.jump(i)} {n}" for i, n in elsewhere)}</p>' if elsewhere else "")
        return (f'<section class="now">{self.panel(t["needs_you"], rows, "you", note=note)}'
                f'{self.panel(t["moving"], flight)}{self.panel(t["ready"], start)}</section>')

    def panel(self, title, rows, cls="", most=7, note=""):
        more = (f'<details><summary>{len(rows) - most} more</summary><ul>{"".join(rows[most:])}</ul></details>'
                if len(rows) > most else "")
        body = f'<ul>{"".join(rows[:most])}</ul>{more}' if rows else "" if note else '<p class="meta">nothing</p>'
        return f'<div class="panel {cls}"><h2>{esc(title)} <span>{len(rows)}</span></h2>{body}{note}</div>'

    def block(self, pieces, lane):
        """One grid: shared work on top, then the pieces with their cards on shared rows."""
        now = [p for p in pieces if not p.get("later")]
        later = [p for p in pieces if p.get("later")]
        items = self.d.get("items", [])
        if not pieces:
            return f'<div class="cell even lane">{"".join(map(self.card, lane))}</div>' if lane else ""
        above = {p["id"]: [i for i in items if self.c["over"].get(i["id"]) == p["id"]] for p in pieces}
        rows = [(r["id"], r["name"], r.get("note", "")) for r in self.d.get("rows", [])]
        mine = [i for i in items if i.get("piece") in {p["id"] for p in pieces}]
        if any(not i.get("row") for i in mine) or not rows:
            rows.append((None, self.terms["other_row"] if rows else self.terms["items"], ""))
        rows = [r for r in rows if any(i.get("row") == r[0] for i in mine)] or rows[:1]

        order = now + ([None] if later else []) + later
        widths = " ".join("10px" if p is None else "minmax(158px,1fr)" for p in order)
        out, line = [], 1

        def lab(name, note, at):
            small = f"<small>{esc(note)}</small>" if note else ""
            return f'<div class="label" style="grid-row:{at}"><b>{esc(name)}</b>{small}</div>'

        if any(above.values()):
            n = [i for p in pieces for i in above[p["id"]]]
            out.append(f'<div class="title" style="grid-row:{line}"><b>{esc(self.terms["before"])}:</b> '
                       f'{self.tally([self.c["status"][i["id"]] for i in n])}, '
                       'each above the first column that needs it</div>')
            line += 1
            out.append(lab(self.terms["before"], "must land first", line))
            for col, p in enumerate(order, 2):
                if p:
                    out.append(f'<div class="cell even" style="grid-row:{line};grid-column:{col}">'
                               f'{"".join(self.card(i) for i in above[p["id"]])}</div>')
            line += 1
        if lane:
            out.append(lab(self.terms["anytime"], f'no {self.terms["pieces"]} wait on these', line))
            out.append(f'<div class="cell even lane" style="grid-row:{line}">{"".join(map(self.card, lane))}</div>')
            line += 1
        if line > 1:
            goal = f': </b>{esc(self.d["goal"])}' if self.d.get("goal") else "</b>"
            out.append(f'<div class="title gap" style="grid-row:{line}"><b>{esc(self.terms["whole"])}{goal}</div>')
            line += 1
        for k, (_id, name, note) in enumerate(rows, line + 1):
            out.append(lab(name, note, k))
        for col, p in enumerate(order, 2):
            span = f"grid-column:{col};grid-row:{line}/span {len(rows) + 1}"
            if p is None:
                out.append(f'<div class="divider" style="{span}"><span>{esc(self.terms["later"])} →</span></div>')
                continue
            cells = "".join(
                f'<div class="cell {"odd" if k % 2 else "even"}">'
                + "".join(self.card(i) for i in mine if i["piece"] == p["id"] and i.get("row") == r[0]) + "</div>"
                for k, r in enumerate(rows))
            out.append(self.column(p, pieces, above, cells, span))
        return (f'<div class="scroll"><div class="grid" style="grid-template-columns:104px {widths}">'
                f'{"".join(out)}</div></div>')

    def column(self, p, pieces, above, cells, span):
        i = p["id"]
        status = self.c["status"][i]
        parts = [self.c["status"][x["id"]] for x in self.d.get("items", []) if x.get("piece") == i]
        number = [x["id"] for x in self.d["pieces"]].index(i) + 1
        waiting = [x for x in above[i] if self.c["status"][x["id"]] not in model.SETTLED]
        bits = [f'<h3 class="num">{number} · {text(p["name"])}</h3>']
        if p.get("note"):
            bits.append(f'<div>{esc(p["note"])}</div>')
        bits.append(f'<div class="state">{GLYPHS[status]} {esc(self.labels[status])}'
                    f'{" · " + self.tally(parts) if parts else ""}</div>')
        if self.c["why"][i] and status in ("blocked", "parked", "dropped"):
            bits.append(f'<div class="warn">{esc(self.c["why"][i])}</div>')
        if waiting:
            bits.append(f'<div class="warn">{len(waiting)} before it</div>')
        if self.c["waits"][i]:
            bits.append(f'<div class="warn">waits on {self.jumps(self.c["waits"][i])}</div>')
        bits += [self.boards(p), self.refs(p)]
        cls = "later" if p.get("later") else "lift" if status == "active" else ""
        return (f'<div class="col h-{status} {cls}" id="{anchor(i)}" style="{span}">'
                f'<div class="head" title="{esc(self.c["why"][i])}">{"".join(bits)}</div>{cells}</div>')

    def body(self):
        items, pieces = self.d.get("items", []), self.d.get("pieces", [])
        lane = [i for i in items if not i.get("piece") and i["id"] not in self.c["over"]]
        phases = self.d.get("phases", [])
        if not phases:
            return self.block(pieces, lane)
        out = []
        for n, ph in enumerate(phases):
            mine = [p for p in pieces if p["phase"] == ph["id"]]
            ids = {p["id"] for p in mine}
            parts = [self.c["counted"][i["id"]] for i in items
                     if i.get("piece") in ids or self.c["over"].get(i["id"]) in ids]
            out.append(f'<details class="phase" {"" if ph.get("collapsed") else "open"}><summary>{esc(ph["name"])}'
                       f'<span>{len(mine)} {esc(self.terms["pieces"])} · {self.tally(parts)}</span></summary>'
                       f'{self.block(mine, lane if n == 0 else [])}</details>')
        return "".join(out)

    def footer(self):
        key = "".join(f'<span class="pill s-{s}">{GLYPHS[s]} {esc(self.labels[s])}</span>'
                      for s in ("done", "review", "active", "todo", "blocked", "parked"))
        key += '<span class="pill s-todo waits">{0} {1}, still waiting on something</span>'.format(
            GLYPHS["todo"], esc(self.labels["todo"]))
        if any(self.c["impact"].values()):
            key += f'<span class="rated">{esc(self.terms["impact"])}: {" ".join(map(self.rating, model.IMPACTS))}</span>'
        rows = []
        for s in sorted(self.d.get("sessions", []), key=lambda s: bool(s.get("ended"))):
            on = f' · on {self.jumps(s["on"], 6)}' if s.get("on") else ""
            resume = f'<code>{esc(s["resume"])}</code>' if s.get("resume") else ""
            ended = f'ended {when(s["ended"])}' if s.get("ended") else ""
            info = " · ".join(esc(x) for x in (ended, s.get("harness"), s.get("note")) if x)
            name, ident = f'<b>{esc(s["name"])}</b>', model.session_id(s)
            if ident:
                name = f'<a href="agent-session:{esc(ident)}" title="Opens in Herdr. Elsewhere, run the command below">{name}</a>'
            rows.append(f'<li{" class=ended" if ended else ""}>{name} <span class="meta">{info}{on}</span>{resume}</li>')
        people = f'<section class="panel"><h2>{esc(self.terms["sessions"])}</h2><ul>{"".join(rows)}</ul></section>'
        return f'<div class="key">{key}</div>{people if rows else ""}'

    def html(self):
        return (f'<!doctype html>\n<!-- Generated from the JSON file beside it. Edits here are overwritten. -->\n'
                f'<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width">'
                f'<title>{esc(self.d["title"])}</title><style>{CSS}</style></head><body>'
                f'<main>{self.header()}{self.summary()}{self.body()}{self.footer()}</main><script>{AGE}</script></body></html>\n')


def render(data):
    return Page(data).html()


AGE = """
const f=document.querySelector('.fresh'),t=f.querySelector('time');
if(t){const h=(Date.now()-new Date(t.dateTime))/36e5,o=document.getElementById('age');
if(h>+f.dataset.stale){o.textContent=' · out of date: last read '+(h<48?Math.round(h)+' hours':Math.round(h/24)+' days')+' ago';
f.classList.add('stale')}}
const open=()=>{const e=document.getElementById(location.hash.slice(1));if(!e)return;
for(let d=e.closest('details');d;d=d.parentElement.closest('details'))d.open=true;
e.scrollIntoView({block:'center',inline:'center'})};
addEventListener('hashchange',open);open();
"""

CSS = """
:root{--bg:#fff;--ink:#263238;--soft:#5b6b74;--even:#eef2f4;--odd:#e2e8ec;--line:#cfd8dc;--title:#37474f;
--done:#c8e6c9;--done-i:#1b5e20;--review:#dcd6f7;--review-i:#43318c;--active:#bbdefb;--active-i:#0d47a1;
--todo:#fff3c4;--todo-i:#5d4037;--blocked:#ffcdd2;--blocked-i:#a01313;--parked:#e3e7e9;--parked-i:#546e7a;
--h-done:#2e7d32;--h-review:#5b46b2;--h-active:#1565c0;--h-todo:#37474f;--h-blocked:#b71c1c;--h-parked:#78909c;color-scheme:light}
@media(prefers-color-scheme:dark){:root{--bg:#12181c;--ink:#e3eaee;--soft:#9fb0ba;--even:#1b2429;--odd:#222d33;--line:#34434b;
--title:#2b3a42;--done:#1d3d22;--done-i:#a9e0ad;--review:#2f2857;--review-i:#cbc1fb;--active:#14365c;--active-i:#b0d6fb;
--todo:#453a17;--todo-i:#f6e2a4;--blocked:#561d21;--blocked-i:#ffc2c5;--parked:#2a3338;--parked-i:#a9b8c0;
--h-todo:#3d4f59;--h-parked:#4d5f69;color-scheme:dark}}
*{box-sizing:border-box}body{margin:0;padding:18px;background:var(--bg);color:var(--ink);font:13px/1.4 "Segoe UI",system-ui,sans-serif}
h1{font-size:21px;margin:0}h2{font-size:13px;margin:0 0 6px}h2 span{color:var(--soft);font-weight:400}header p{margin:3px 0;max-width:110ch}
a{color:inherit}.fresh,.meta{color:var(--soft)}.meta{font-size:11px}.stale{color:var(--blocked-i);font-weight:600}
.bar{display:flex;gap:2px;margin:10px 0 14px;border-radius:8px;overflow:hidden}.bar span{padding:4px 8px;min-width:max-content;text-align:center;font-size:12px}
.s-done{background:var(--done);color:var(--done-i)}.s-review{background:var(--review);color:var(--review-i)}
.s-active{background:var(--active);color:var(--active-i)}.s-todo{background:var(--todo);color:var(--todo-i)}
.s-blocked{background:var(--blocked);color:var(--blocked-i)}.s-parked,.s-dropped,.s-unknown{background:var(--parked);color:var(--parked-i)}
.now{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,300px),1fr));gap:10px;margin-bottom:16px;align-items:start}
.panel{border:1px solid var(--line);border-radius:10px;padding:10px 12px;min-width:0}.you{border:2px solid var(--h-active)}
.panel ul{margin:0;padding:0;list-style:none}.panel li{padding:3px 0;overflow-wrap:anywhere}.panel li+li{border-top:1px solid var(--even)}
.ended{opacity:.6}.panel code{display:block;font-size:11px;color:var(--soft);user-select:all}details>summary{cursor:pointer}
.pill{border-radius:7px;padding:1px 8px;font-size:11px;white-space:nowrap}
.phase{margin:0 0 14px}.phase>summary{background:var(--title);color:#fff;border-radius:8px;padding:7px 12px;font-weight:700;margin-bottom:8px}
.phase>summary span{font-weight:400;margin-left:10px;opacity:.85}
.scroll{overflow-x:auto;padding:12px 4px 8px}.grid{display:grid;column-gap:4px;align-items:stretch}
.label{grid-column:1;position:sticky;left:0;z-index:3;background:var(--bg);display:flex;flex-direction:column;justify-content:center;text-align:right;padding-right:9px;line-height:1.25}
.label small{color:var(--soft);font-size:10.5px}.title{grid-column:2/-1;background:var(--title);color:#fff;border-radius:8px;padding:5px 12px;text-align:center;font-size:12px;margin-bottom:6px}
.gap{margin:16px 0 18px}.cell{padding:5px;display:flex;flex-direction:column;gap:5px;min-width:0}.even{background:var(--even)}.odd{background:var(--odd)}
.lane{grid-column:2/-1;flex-flow:row wrap;margin-top:6px;border-radius:8px}.lane .card{flex:1 1 170px;max-width:300px}
.col{display:grid;grid-template-rows:subgrid;border-radius:10px;min-width:0}.col>:last-child{border-radius:0 0 10px 10px}
.head{color:#fff;border-radius:10px 10px 0 0;padding:9px 7px;text-align:center;font-size:11px;line-height:1.35;overflow-wrap:anywhere;display:flex;flex-direction:column;justify-content:center;gap:2px}
.num{font-size:13px;font-weight:700;margin:0}.sr{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%)}.state{font-weight:600}.warn{color:#ffe082}.head .refs{justify-content:center}
.h-done .head{background:var(--h-done)}.h-review .head{background:var(--h-review)}.h-active .head{background:var(--h-active)}
.h-todo .head{background:var(--h-todo)}.h-blocked .head{background:var(--h-blocked)}.h-parked .head,.h-dropped .head,.h-unknown .head,.later .head{background:var(--h-parked)}
.lift{transform:translateY(-10px);box-shadow:0 0 0 3px var(--h-active),0 8px 16px #0004;z-index:2}
.later .cell{background:repeating-linear-gradient(45deg,var(--even) 0 6px,var(--bg) 6px 12px)}
.divider{width:2px;margin:0 auto;background:var(--title);position:relative}.divider span{position:absolute;top:-17px;left:-4px;white-space:nowrap;font-size:11px;font-weight:700}
.card{border-radius:7px;padding:5px 7px;border:1px solid color-mix(in srgb,currentColor 28%,transparent);border-left:4px solid;font-size:11.5px;line-height:1.3;overflow-wrap:anywhere}
.card .meta,.head .meta{color:inherit;opacity:.85;font-size:10.5px}.head .meta{opacity:1}.top{display:flex;justify-content:space-between;gap:6px}.top span{font-size:10px;font-weight:600;white-space:nowrap}
.impact{font-weight:400;font-size:10px;white-space:nowrap;margin-left:3px}.impact::before{content:"";display:inline-block;width:7px;height:7px;margin-right:3px;border-radius:50%;box-shadow:inset 0 0 0 1px #0003}.i-high::before{background:#d32f2f}.i-medium::before{background:#f59f00}.i-low::before{background:#43a047}.rated{font-size:11px;margin-left:8px}
.part{height:5px;margin:4px 0 2px;border-radius:3px;background:color-mix(in srgb,currentColor 18%,transparent);overflow:hidden}.part i{display:block;height:100%;background:currentColor}
.why{font-weight:600;font-size:10.5px}.s-dropped .what{text-decoration:line-through}
.waits{background:color-mix(in srgb,var(--todo) 38%,var(--bg));color:var(--ink);border-style:dashed;border-color:color-mix(in srgb,var(--todo-i) 45%,transparent)}
.pill.waits{border:1px dashed}.card:target,.panel li:target{outline:3px solid var(--h-active);outline-offset:1px}
.refs{display:flex;flex-wrap:wrap;gap:3px;margin-top:3px}.ref{position:relative;display:inline-flex;align-items:center;gap:4px;border-radius:9px;padding:0 7px;font-size:10.5px;font-weight:600;line-height:16px;background:var(--bg);color:var(--ink);border:1px solid var(--line);text-decoration:none;white-space:nowrap}
a.ref:hover,a.ref:focus-visible{text-decoration:underline}.dot{width:8px;height:8px;border-radius:50%;box-shadow:inset 0 0 0 1px #0003}
.dot.s-done{background:#2e7d32}.dot.s-review{background:#7a63d6}.dot.s-active{background:#1e88e5}.dot.s-todo{background:#e0a800}
.key{display:flex;flex-wrap:wrap;gap:6px;margin:6px 0 14px}
"""
