#!/usr/bin/env python3
"""Check the diagrams on Markdown pages and report what a reader would trip over.

Usage:
    python check_diagrams.py PAGE [PAGE ...] [--host github|azure-devops] [--render DIR]
                             [--max-elements N] [--require-diagram] [--json]

PAGE is a Markdown file, a .mmd file holding one bare Mermaid diagram, or - for
Markdown on stdin. --render draws each Mermaid diagram with the local mmdc.
An embedded picture counts as a diagram when its source lies beside it.

Exit status: 0 no errors, 1 at least one error, 2 bad usage or unreadable file.
"""

import argparse
import difflib
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile
from dataclasses import dataclass, field
from pathlib import Path, PureWindowsPath
from urllib.parse import unquote

SEQUENCE_LIMIT = 6
MESSAGE_LIMIT = 15
LABEL_LIMIT = 45
# Characters of a block's condition that fit between two neighbouring participants.
CONDITION_LIMIT = 25
RENDER_TIMEOUT = 180
# Pixels a drawing may need before a page shrinks its text too far to read, and the
# sizes that estimate them for Mermaid's 16 px text.
WIDTH_LIMIT = 1200
CHARACTER, WRAP, BOX_PADDING, LABELLED_GAP, BARE_GAP = 7.5, 200, 30, 100, 30

FENCE = re.compile(r"^([ \t]*)(`{3,}|~{3,})[ \t]*(.*)$")
COLON_FENCE = re.compile(r"^([ \t]*):::[ \t]*mermaid[ \t]*$")
INLINE_TAGS = r"</?(?:sub|sup|em|i|b|strong|small|span|p|center|figcaption)\b[^>]*>"
NOT_PROSE = re.compile(r"^(#{1,6}(\s|$)|[-*+]\s|\d+[.)]\s|\||```|~~~|:::|</?[A-Za-z]|([-*_][ \t]*){3,}$)")
# A line with nothing but an embedded picture, maybe inside a link, or with a title or Azure DevOps' "=WIDTHxHEIGHT".
PICTURE = re.compile(r'''^\s*\[?!\[((?:[^\[\]]|\[[^\[\]]*\])*)\]\(<?([^<>()\s]+)>?(?:\s+(?:"[^"]*"|=\d*x\d*))*\s*\)'''
                     r'''(?:\]\([^()\s]*\))?\s*$''')
# What a drawing is made from. A logo, a badge or a screenshot has none of these beside it.
PICTURE_SOURCES = (".json", ".puml", ".plantuml", ".mmd", ".d2", ".dot", ".drawio")
LIST_ITEM = re.compile(r"\s*(?:[-*+]|\d+[.)])\s+")

GRAPH_TYPES = ("graph", "flowchart", "flowchart-elk")
STATE_TYPES = ("stateDiagram", "stateDiagram-v2")
# Types and limits: https://learn.microsoft.com/azure/devops/project/wiki/markdown-guidance#work-with-mermaid-diagrams
AZURE_TYPES = ("graph", "sequenceDiagram", "gantt", "classDiagram", "stateDiagram", "stateDiagram-v2", "journey",
               "pie", "requirementDiagram", "gitGraph", "erDiagram", "timeline")
KNOWN_TYPES = AZURE_TYPES + (
    "flowchart", "flowchart-elk", "classDiagram-v2", "requirement", "mindmap", "quadrantChart", "sankey", "sankey-beta",
    "xychart", "xychart-beta", "block", "block-beta", "packet", "packet-beta", "architecture", "architecture-beta",
    "kanban", "radar", "radar-beta", "treemap", "treemap-beta", "zenuml", "info", "C4Context", "C4Container",
    "C4Component", "C4Dynamic", "C4Deployment")
# These write titles, dates or legends straight onto the page, so only the page's own theme suits them.
PAGE_THEME_TYPES = ("gantt", "timeline", "pie", "journey")
LIGHT_THEMES = ("neutral", "default", "base")
# Statements that belong inside a diagram. One of these where the type should be means nothing is drawn.
NOT_A_TYPE = ("classDef", "class", "style", "linkStyle", "click", "subgraph", "end", "direction", "participant",
              "actor", "autonumber", "note", "Note", "rect", "state", "section", "title")

VAGUE_LABELS = ("uses", "calls", "connects", "connects to", "talks to", "interacts with")
CHANGE_CLASSES = ("new", "changed", "removed", "unconfirmed")
# Not "command-line": a hyphenated word says nothing about what the lines mean.
LINE_WORDS = re.compile(r"(?<![\w-])(lines?|arrows?)(?![\w-])", re.IGNORECASE)
KEY_WORDS = re.compile(
    r"\b(red|green|blue|yellow|orange|purple|violet|pink|grey|gray|black|white|brown|teal|cyan|magenta|amber"
    r"|key|legend|dashed|dotted|thick|thin|bold|border|outline)(s|d|ed)?\b",
    re.IGNORECASE,
)

# "D1.", "Figure 2:" and the like, after any emphasis marks.
NUMBERED_CAPTION = re.compile(r"^[*_\s]*(?:[A-Z]{1,3}|Fig(?:ure|\.)?)\s?\d+\s*[.:)]", re.IGNORECASE)
LOOKS_LIKE_MERMAID = re.compile(
    r"\s*(%%\{\s*init\b|(graph|flowchart)[ \t]+(TB|TD|BT|LR|RL)\b|(sequenceDiagram|stateDiagram(-v2)?|erDiagram|"
    r"classDiagram|gantt)[ \t]*(\n|$))")
PINNED_THEME = re.compile(r"""['"]?\btheme['"]?\s*:\s*['"]?([\w-]+)""")

# What makes a style mean something to a reader, unlike a font size or a line's curve.
VISIBLE_STYLE = re.compile(r"\b(fill|stroke[\w-]*|color|background)\s*:")
# A single "-" may sit inside an id; "--" and "-." start a line instead.
NODE_ID = re.compile(r"(?:(?!--|-\.)[^\s\[\](){}<>&|;:@\"`,=~])+")
EDGE_ID = re.compile(r"[\w-]+@(?=[<ox]?(?:--|==|-\.|~~~))")
WHOLE_LINK = re.compile(r"[<ox]?(?:--+[-xo>]|==+[=xo>]|-\.+-[xo>]?)|~~~+")
OPEN_LINK = re.compile(r"[<ox]?(--|==|-\.)")
CLOSE_LINK = {"--": re.compile(r"--+[-xo>]"), "==": re.compile(r"==+[=xo>]"), "-.": re.compile(r"\.+-[xo>]?")}
SHAPES = [("(((", [")))"]), ("((", ["))"]), ("([", ["])"]), ("(-", ["-)"]), ("(", [")"]), ("[[", ["]]"]),
          ("[(", [")]"]), ("[/", ["/]", "\\]"]), ("[\\", ["\\]", "/]"]), ("[", ["]"]), ("{{", ["}}"]),
          ("{", ["}"]), (">", ["]"])]
KEYWORD = re.compile(r"(style|classDef|class|linkStyle|click|subgraph|end|direction|accTitle|accDescr)(?![\w-])")

SEQUENCE_MESSAGE = re.compile(
    r"^(.+?)\s*(<<-->>|<<->>|-->>|->>|-->|->|--x|-x|--\)|-\))\s*[+-]?\s*([^:]+?)\s*:(.*)$")
SEQUENCE_PARTICIPANT = re.compile(r"^(?:create\s+)?(?:participant|actor)\s+(.+?)(?:\s+as\s+(.+))?$")
SEQUENCE_BLOCK = re.compile(r"^(alt|opt|loop|par|par_over|critical|break|rect|box)(?:\s+(.*))?$", re.IGNORECASE)
SEQUENCE_BRANCH = re.compile(r"^(?:else|and|option)\s+(.*)$", re.IGNORECASE)
SEQUENCE_OTHER = re.compile(
    r"^(end|autonumber|activate|deactivate|destroy|note|title|accTitle|accDescr|links?|properties|details)(\s|:|$)",
    re.IGNORECASE)
SEQUENCE_NOTE = re.compile(r"^note\s+(?:over|left\s+of|right\s+of)\s+([^:]+?)\s*:", re.IGNORECASE)

STATE_NAME = r"(\[\*\]|[^\s:{}\[\]]+?)(?::::([\w-]+))?"
STATE_LINE = re.compile(rf"^{STATE_NAME}\s*-->\s*{STATE_NAME}\s*(?::(.*))?$")
STATE_DECLARATION = re.compile(r'^state\s+(?:"([^"]*)"\s+as\s+)?([^\s{:<]+?)(?::::([\w-]+))?\s*(<<\w+>>)?\s*(\{)?$')
STATE_DESCRIPTION = re.compile(rf"^{STATE_NAME}(?:\s*:(?!:)(.*))?$")


@dataclass
class Diagram:
    line: int
    first_body_line: int
    body: str
    language: str
    colon_fence: bool = False
    caption: str = ""
    captioned_above: bool = False
    closed: bool = True
    type: str = ""
    # The alt text and the file of an embedded picture.
    alt: str = ""
    file: str = ""


@dataclass
class Link:
    source: str
    target: str
    arrow: str
    label: str
    line: int


@dataclass
class Block:
    """A loop, choice or coloured band in a sequence, with everyone who takes part in it."""
    kind: str
    conditions: list = field(default_factory=list)
    names: set = field(default_factory=set)


@dataclass
class Content:
    """What a diagram draws. Containers (subgraphs, composite states) are not elements."""
    labels: dict = field(default_factory=dict)
    classes: dict = field(default_factory=dict)
    lines_of: dict = field(default_factory=dict)
    links: list = field(default_factory=list)
    containers: set = field(default_factory=set)
    parents: dict = field(default_factory=dict)
    blocks: list = field(default_factory=list)
    # What Mermaid rejects, as (line, message).
    broken: list = field(default_factory=list)
    # Forks, joins and choices in a state diagram, by name.
    pseudo: dict = field(default_factory=dict)
    # Lines of the links with no band or outer state behind them.
    bare_links: list = field(default_factory=list)
    styled: bool = False

    def add(self, name, line, label=None):
        self.lines_of.setdefault(name, line)
        if label is not None:
            self.labels[name] = label

    def read_label(self, raw, line):
        """Clean a label as written, noting a bracket that Mermaid would read as the start of a shape."""
        if raw is None:
            return None
        label = clean_label(raw)
        if not raw.strip().startswith('"') and re.search(r"[\[\](){}]", raw):
            self.broken.append((line, f"the label {label} has a bracket outside quotes, which Mermaid cannot read: "
                                      'put the whole label in "quotes"'))
        return label

    def add_class(self, name, class_name):
        self.classes.setdefault(name, set()).add(class_name)
        self.styled = True

    def elements(self):
        return [name for name in self.lines_of if name not in self.containers]

    def label(self, name):
        return self.labels.get(name, name)


def problem(line, severity, code, message):
    return {"line": line, "severity": severity, "code": code, "message": message}


# --- Finding diagrams -------------------------------------------------------

def indent_of(line):
    line = line.expandtabs(4)
    return len(line) - len(line.lstrip())


def in_code_block(lines, index):
    """Four spaces make a code block, unless they only line up with a list item above."""
    indent = indent_of(lines[index])
    for line in reversed(lines[:index]):
        if indent < 4:
            return False
        if line.strip() and indent_of(line) < indent:
            item = LIST_ITEM.match(line.expandtabs(4))
            if item:
                return indent - len(item[0]) >= 4
            indent = indent_of(line)
            if indent < 4:
                return True
    return indent >= 4


def after_comment(lines, index):
    """The index of the line after the HTML comment that starts on this line."""
    while index < len(lines) and "-->" not in lines[index]:
        index += 1
    return index + 1


def find_fences(lines):
    """Every fenced block a page shows, as (index, end, language, indent, whether it is a ::: block)."""
    index = 0
    while index < len(lines):
        if lines[index].lstrip().startswith("<!--"):
            index = after_comment(lines, index)
            continue
        colon = COLON_FENCE.match(lines[index])
        fence = None if colon else FENCE.match(lines[index])
        # A backtick in the info string makes it inline code, not a fence.
        if fence and fence[2][0] == "`" and "`" in fence[3]:
            fence = None
        if not colon and not fence or in_code_block(lines, index):
            index += 1
            continue
        if colon:
            language, indent, closes = "mermaid", colon[1], re.compile(r"^[ \t]*:::[ \t]*$")
        else:
            words = fence[3].split()
            language, indent = words[0].lower() if words else "", fence[1]
            closes = re.compile(rf"^[ \t]*{fence[2][0]}{{{len(fence[2])},}}[ \t]*$")
        end = index + 1
        while end < len(lines) and not closes.match(lines[end]):
            end += 1
        yield index, end, language, len(indent), bool(colon)
        index = end + 1


def find_diagrams(lines):
    diagrams = []
    for index, end, language, indent, colon in find_fences(lines):
        if language in ("mermaid", "plantuml"):
            body = "\n".join(dedent(line, indent) for line in lines[index + 1:end])
            above = next((line for line in reversed(lines[:index]) if line.strip()), "")
            diagrams.append(Diagram(index + 1, index + 2, body, language, colon, caption_after(lines, end),
                                    bool(NUMBERED_CAPTION.match(above.strip())), end < len(lines)))
    return diagrams


def has_source(folder, address):
    """Whether the file that a picture was drawn from lies beside it."""
    path = PureWindowsPath(unquote(address))
    # An address such as //host/a.png would make Windows ask that computer, so look only below the page's folder tree.
    if "://" in address or path.anchor or not path.suffix:
        return False
    return any((folder / unquote(address)).with_suffix(suffix).is_file() for suffix in PICTURE_SOURCES)


def find_pictures(lines, folder):
    """The embedded pictures that are drawings, which their source beside them tells."""
    fenced = {number for index, end, *_ in find_fences(lines) for number in range(index, end + 1)}
    found, index = [], 0
    while index < len(lines):
        if index not in fenced and lines[index].lstrip().startswith("<!--"):
            index = after_comment(lines, index)
            continue
        picture = None if index in fenced or in_code_block(lines, index) else PICTURE.match(lines[index])
        if picture and has_source(folder, picture[2]):
            above = next((line for line in reversed(lines[:index]) if line.strip()), "")
            found.append(Diagram(index + 1, index + 1, "", "picture", caption=caption_after(lines, index),
                                 captioned_above=bool(NUMBERED_CAPTION.match(above.strip())),
                                 alt=picture[1], file=picture[2]))
        index += 1
    return found


def check_shown_as_text(lines):
    """A diagram in a plain fence shows its source, which is only right on a page about Mermaid."""
    for index, end, language, _, _ in find_fences(lines):
        if language in ("", "text", "txt", "plaintext") and LOOKS_LIKE_MERMAID.match("\n".join(lines[index + 1:end])):
            yield problem(index + 1, "warning", "shown-as-text",
                          "this is a Mermaid diagram in a plain fence, so the page shows its source and no picture: "
                          "start the fence with ```mermaid")


def dedent(line, width):
    return line[min(width, len(line) - len(line.lstrip())):]


def caption_after(lines, closing):
    """The paragraph a reader sees right under the diagram."""
    index = closing + 1
    paragraph = []
    while index < len(lines):
        text = lines[index].strip()
        if text.startswith("<!--") and not paragraph:
            index = after_comment(lines, index)
            continue
        text = re.sub(INLINE_TAGS, "", text).strip()
        if NOT_PROSE.match(text) or not text and paragraph:
            break
        if text:
            paragraph.append(text)
        index += 1
    return " ".join(paragraph)


def without_preamble(body):
    """Blank out frontmatter, directives and comments, keeping every line number."""
    def blank(match):
        return "\n" * match[0].count("\n")

    body = re.sub(r"\A\s*^---[ \t]*$.*?^---[ \t]*$", blank, body, flags=re.DOTALL | re.MULTILINE)
    body = re.sub(r"%%\{.*?\}%%", blank, body, flags=re.DOTALL)
    return re.sub(r"^[ \t]*%%.*$", "", body, flags=re.MULTILINE)


def diagram_type(source):
    word = re.match(r"\s*([A-Za-z][\w-]*)", source)
    return word[1] if word else "unknown"


# --- Reading a graph --------------------------------------------------------

def skip_quoted(text, start):
    end = text.find('"', start + 1)
    return len(text) if end < 0 else end + 1


def find_outside_quotes(text, start, pattern):
    index = start
    while index < len(text):
        if text[index] == '"':
            index = skip_quoted(text, index)
            continue
        match = pattern.match(text, index)
        if match:
            return match
        index += 1
    return None


def statement_end(text, start):
    """The end of a statement: a newline or ";" outside quotes and brackets."""
    depth = 0
    index = start
    while index < len(text):
        char = text[index]
        if char == '"':
            index = skip_quoted(text, index)
            continue
        if char in "[({":
            depth += 1
        elif char in "])}":
            depth -= 1
        elif char == "\n" or (char == ";" and depth <= 0):
            break
        index += 1
    return index


def skip_spaces(text, index):
    while index < len(text) and text[index] in " \t":
        index += 1
    return index


def clean_label(text):
    text = text.strip()
    if len(text) > 1 and text[0] == text[-1] == '"':
        text = text[1:-1]
    return text.strip("`").strip()


def read_shape(text, index):
    """Return (label as written, end) for the shape opening at index, or (None, index)."""
    for opener, closers in SHAPES:
        if not text.startswith(opener, index):
            continue
        start = index + len(opener)
        quoted = re.compile(r'\s*"[^"]*"').match(text, start)
        search_from = quoted.end() if quoted else start
        found = [(text.find(closer, search_from), closer) for closer in closers]
        found = [(position, closer) for position, closer in found if position >= 0]
        if found:
            position, closer = min(found)
            return text[start:position], position + len(closer)
    return None, index


def read_attributes(text, index):
    """Read "@{ shape: ..., label: ... }". Return (label, end)."""
    closing = find_outside_quotes(text, index + 2, re.compile(r"\}"))
    end = closing.end() if closing else len(text)
    found = re.search(r"""\blabel\s*:\s*(?:"([^"]*)"|'([^']*)'|([^,}\n]+))""", text[index:end])
    label = next((group for group in found.groups() if group is not None), None) if found else None
    return (None if label is None else clean_label(label)), end


def read_node(text, index, graph, line, edge_ids):
    index = skip_spaces(text, index)
    match = NODE_ID.match(text, index)
    if not match:
        return None, index
    name, index = match[0], match.end()
    if name in edge_ids and text.startswith("@{", index):
        return None, statement_end(text, index)
    if name == "end":
        graph.broken.append((line, '"end" closes a subgraph, so Mermaid does not take it as the name of a box: '
                                   'write "End" or another name'))
    raw, index = read_shape(text, index)
    unclosed = text[index:index + 1] in ("[", "(", "{") if raw is None else "\n" in raw and re.search(r"[\[({]", raw)
    if unclosed and not (raw or "").strip().startswith('"'):
        graph.broken.append((line, f'the bracket after "{name}" is never closed'))
        label = None if raw is None else clean_label(raw)
    else:
        label = graph.read_label(raw, line)
    if text.startswith("@{", index):
        label, index = read_attributes(text, index)
    graph.add(name, line, label)
    class_name = re.compile(r":::([\w-]+)").match(text, index)
    if class_name:
        graph.add_class(name, class_name[1])
        index = class_name.end()
    return name, index


def read_group(text, index, graph, line_at, edge_ids):
    """Read "a" or "a & b". Return (names, end)."""
    names = []
    while True:
        name, index = read_node(text, index, graph, line_at(index), edge_ids)
        if name is None:
            return names, index
        names.append(name)
        after = skip_spaces(text, index)
        if not text.startswith("&", after):
            return names, index
        index = after + 1


def read_link(text, index):
    """Return (arrow, label, end) for the line starting at index, or None.

    A label between pipes is returned as written, for its quotes to be checked. Mermaid
    reads brackets in "-- label -->" as they are, so that one is returned in quotes.
    Dashes are the opposite: they end such a label, unless it is quoted.
    """
    whole = WHOLE_LINK.match(text, index)
    if whole:
        arrow, label, end = whole[0], "", whole.end()
    else:
        opening = OPEN_LINK.match(text, index)
        closing = opening and find_outside_quotes(text, opening.end(), CLOSE_LINK[opening[1]])
        if not closing:
            return None
        arrow = ("-" + closing[0]) if opening[1] == "-." else closing[0]
        written, end = text[opening.end():closing.start()], closing.end()
        label = f'"{clean_label(written)}"'
        if opening[1] == "--" and not written.strip().startswith('"') and (
                "--" in written or closing[0][-1] in "xo" and re.match(r"\w+ .*--", text[end:])):
            label = None
    piped = re.compile(r'\s*\|(\s*"[^"]*"\s*|[^|]*)\|').match(text, end)
    if piped:
        label, end = piped[1], piped.end()
    return arrow, label, end


def read_keyword(keyword, rest, graph, line, open_subgraphs):
    if keyword == "subgraph":
        named = re.match(r'\s*"?([^\["]*)', rest)
        name = named[1].strip() if named else ""
        titled = re.match(r'[^\["]*\[(.*)\]$', rest.strip(), re.DOTALL)
        graph.read_label(titled[1] if titled else rest, line)
        graph.containers.add(name)
        open_subgraphs.append(name)
    elif keyword == "end":
        if rest.strip():
            graph.broken.append((line, '"end" closes a subgraph, so Mermaid does not take it as the name of a box: '
                                       'write "End" or another name'))
        del open_subgraphs[-1:]
    elif keyword == "class":
        parts = rest.split()
        if len(parts) >= 2:
            for name in "".join(parts[:-1]).split(","):
                graph.add_class(name, parts[-1])
    elif keyword in ("style", "linkStyle") or keyword == "classDef" and rest.split()[:1] == ["default"]:
        graph.styled = graph.styled or bool(VISIBLE_STYLE.search(rest))


def read_graph(source, first_line):
    graph = Content()
    edge_ids = set()
    open_subgraphs = []

    def line_at(position):
        return first_line + source.count("\n", 0, position)

    header = re.match(r"\s*[\w-]+(?:[ \t]+(?:TB|TD|BT|RL|LR)\b|[ \t]*[<>^v](?=\s|;|$))?", source)
    index = header.end() if header else 0
    while index < len(source):
        if source[index] in " \t\r\n;":
            index += 1
            continue
        keyword = KEYWORD.match(source, index)
        if keyword:
            if keyword[1] == "accDescr" and source[skip_spaces(source, keyword.end()):].startswith("{"):
                closing = source.find("}", keyword.end())
                index = len(source) if closing < 0 else closing + 1
                continue
            end = statement_end(source, keyword.end())
            read_keyword(keyword[1], source[keyword.end():end], graph, line_at(index), open_subgraphs)
            index = end
            continue
        known = set(graph.lines_of)
        index = read_chain(source, index, graph, line_at, edge_ids)
        for name in set(graph.lines_of) - known:
            graph.parents[name] = list(open_subgraphs)
    return graph


def read_chain(source, index, graph, line_at, edge_ids):
    """Read one statement such as "a & b -->|label| c --> d". Return where it ends."""
    sources, index = read_group(source, index, graph, line_at, edge_ids)
    while sources:
        start = skip_spaces(source, index)
        # A line may continue on the next source line, before its arrow.
        while source.startswith("\n", start):
            start = skip_spaces(source, start + 1)
        edge_id = EDGE_ID.match(source, start)
        if edge_id:
            edge_ids.add(edge_id[0][:-1])
            start = edge_id.end()
        link = read_link(source, start)
        if not link:
            if re.match(r"<(--|==|-\.)", source[start:start + 3]):
                graph.broken.append((line_at(start), "Mermaid has no arrow that points only left: swap the two ends"))
            break
        arrow, raw, end = link
        if raw is None:
            graph.broken.append((line_at(start), 'the text on this line contains "--", which Mermaid reads as the '
                                                 'end of the text: put the text in "quotes"'))
            break
        label = graph.read_label(raw, line_at(start))
        targets, index = read_group(source, skip_blank(source, end), graph, line_at, edge_ids)
        if not arrow.startswith("~"):
            graph.links += [Link(a, b, arrow, label, line_at(start)) for a in sources for b in targets]
        sources = targets
    # Anything left unread belongs to this statement; skip it.
    return statement_end(source, skip_spaces(source, index))


def skip_blank(text, index):
    while index < len(text) and text[index] in " \t\r\n":
        index += 1
    return index


# --- Reading state and sequence diagrams ------------------------------------

def read_state(source, first_line):
    graph = Content()
    in_note = in_description = False
    depth = 0
    for number, text in enumerate(source.split("\n"), first_line):
        text = text.strip().rstrip(";")
        if in_note:
            in_note = text != "end note"
        elif in_description:
            in_description = "}" not in text
        elif re.match(r"note\s", text):
            in_note = ":" not in text and '"' not in text
        elif re.match(r"accDescr\s*\{", text):
            in_description = "}" not in text
        elif not re.match(r"(stateDiagram|direction\s|accTitle|accDescr|classDef\s|scale\s|hide\s|click\s|--$|\}$|$)",
                          text):
            known = len(graph.links)
            read_state_statement(text, number, graph)
            if len(graph.links) > known and depth == 0:
                graph.bare_links.append(number)
            depth += text.endswith("{")
        elif text == "}":
            depth -= 1
        elif text.startswith("classDef default "):
            graph.styled = graph.styled or bool(VISIBLE_STYLE.search(text))
    return graph


def read_state_statement(text, number, graph):
    if text.startswith("style "):
        graph.styled = True
    elif text.startswith("class "):
        parts = text.split()[1:]
        if len(parts) >= 2:
            for name in "".join(parts[:-1]).split(","):
                graph.add_class(name, parts[-1])
    elif line := STATE_LINE.match(text):
        source, source_class, target, target_class, label = line.groups()
        for name, class_name in ((source, source_class), (target, target_class)):
            if name != "[*]":
                graph.add(name, number)
                if class_name:
                    graph.add_class(name, class_name)
        graph.links.append(Link(source, target, "-->", (label or "").strip(), number))
    elif declared := STATE_DECLARATION.match(text):
        label, name, class_name, stereotype, opens = declared.groups()
        graph.add(name, number, label)
        if stereotype:
            graph.pseudo[name] = stereotype.strip("<>").lower()
        if class_name:
            graph.add_class(name, class_name)
        if opens:
            graph.containers.add(name)
    elif described := STATE_DESCRIPTION.match(text):
        name, class_name, description = described.groups()
        if name == "[*]":
            return
        if description is not None and name in graph.labels:
            description = f"{graph.labels[name]}\n{description.strip()}"
        graph.add(name, number, None if description is None else description.strip())
        if class_name:
            graph.add_class(name, class_name)


def sequence_statements(text):
    """Split a line at its semicolons. Return the statements, or None when one ends inside a text."""
    text = re.sub(r"#\w+;", "#", text).strip()
    first, *others = [part.strip() for part in text.split(";")]
    others = [part for part in others if part]
    known = (SEQUENCE_PARTICIPANT, SEQUENCE_BLOCK, SEQUENCE_BRANCH, SEQUENCE_OTHER, SEQUENCE_MESSAGE)
    return [first, *others] if all(any(form.match(part) for form in known) for part in others) else None


def read_sequence(source, first_line):
    sequence = Content()
    open_blocks = []
    in_description = False
    for number, line in enumerate(source.split("\n"), first_line):
        if in_description or re.match(r"\s*accDescr\s*\{", line):
            in_description = "}" not in line
            continue
        statements = [line.strip()] if re.match(r"\s*(links?|properties|details)\s", line) else sequence_statements(line)
        if statements is None:
            sequence.broken.append((number, "a semicolon ends a Mermaid statement, so the rest of this text is lost: "
                                            "use a comma, or write #59; (and #lt; or #gt; for a pointed bracket)"))
            statements = [line.strip()]
        for text in statements:
            read_sequence_statement(text, number, sequence, open_blocks)
    return sequence


def read_sequence_statement(text, number, sequence, open_blocks):
    if text.lower() == "end":
        del open_blocks[-1:]
    elif declared := SEQUENCE_PARTICIPANT.match(re.sub(r"@\{.*?\}", "", text)):
        sequence.add(declared[1].strip(), number, declared[2] and declared[2].strip())
    elif opened := SEQUENCE_BLOCK.match(text):
        open_blocks.append(Block(opened[1].lower(), [(opened[2] or "", number)]))
        sequence.blocks.append(open_blocks[-1])
    elif (branch := SEQUENCE_BRANCH.match(text)) and open_blocks:
        open_blocks[-1].conditions.append((branch[1], number))
    elif note := SEQUENCE_NOTE.match(text):
        for block in open_blocks:
            block.names.update(name.strip() for name in note[1].split(","))
    elif not SEQUENCE_OTHER.match(text) and (message := SEQUENCE_MESSAGE.match(text)):
        source_name, arrow, target, label = (part.strip() for part in message.groups())
        sequence.add(source_name, number)
        sequence.add(target, number)
        sequence.links.append(Link(source_name, target, arrow, label, number))
        for block in open_blocks:
            block.names.update((source_name, target))
        if not any(block.kind == "rect" for block in open_blocks):
            sequence.bare_links.append(number)


def read_content(diagram, source):
    if diagram.type in GRAPH_TYPES:
        return read_graph(source, diagram.first_body_line)
    if diagram.type in STATE_TYPES:
        return read_state(source, diagram.first_body_line)
    if diagram.type == "sequenceDiagram":
        return read_sequence(source, diagram.first_body_line)
    return Content()


# --- Rules ------------------------------------------------------------------

def check_caption(diagram, content):
    if not diagram.caption:
        yield problem(diagram.line, "error", "no-caption",
                      "its caption is above it: move it under the diagram, where every other page has it"
                      if diagram.captioned_above else
                      "the diagram has no caption: add a sentence under it saying what it shows")
    if content.styled and not KEY_WORDS.search(diagram.caption):
        yield problem(diagram.line, "error", "colour-without-key",
                      "the diagram uses colour or styling and the caption does not say what it means")


def check_picture(diagram):
    if diagram.language == "picture" and not diagram.alt.strip():
        yield problem(diagram.line, "warning", "no-alt-text",
                      "the picture has no alt text: say in one sentence what it shows, for readers who can't see it")


def joins_only(link, content):
    """The start and end of a life cycle, and the bars of a fork, are drawn without a word."""
    ends = (link.source, link.target)
    return ("[*]" in ends or any(content.pseudo.get(end) in ("fork", "join") for end in ends)
            or content.pseudo.get(link.target) == "choice")


def check_links(diagram, content):
    needs_labels = diagram.type in GRAPH_TYPES + STATE_TYPES and not LINE_WORDS.search(diagram.caption)
    for link in content.links:
        if link.label.lower() in VAGUE_LABELS:
            yield problem(link.line, "warning", "vague-label",
                          f'"{link.label}" on "{link.source} {link.arrow} {link.target}" does not say what for')
        elif needs_labels and not link.label and not joins_only(link, content):
            yield problem(link.line, "error", "unlabelled-line",
                          f'"{link.source} {link.arrow} {link.target}" says nothing about what it is for')


def label_lines(label):
    return [re.sub(r"<[^<>]*>|\*\*", "", part).strip() for part in re.split(r"<br\s*/?>|\\n|\n", label)]


def check_type(diagram, source):
    """An unknown first word means nothing below it was read, so say so instead of passing the page."""
    name = diagram.type
    if name in KNOWN_TYPES:
        return
    close = difflib.get_close_matches(name.lower(), [known.lower() for known in KNOWN_TYPES], 1, 0.8)
    if not source.strip():
        reason = "the diagram is empty"
    elif name in NOT_A_TYPE:
        reason = f'it starts with "{name}", not with its type: put the type, such as graph TB, right after the init line'
    elif close:
        meant = next(known for known in KNOWN_TYPES if known.lower() == close[0])
        reason = f'"{name}" is not a type Mermaid knows: write "{meant}"'
    else:
        yield problem(diagram.line, "warning", "unknown-type",
                      f'"{name}" is not a type this check knows, so nothing in it was checked: render it to be sure')
        return
    yield problem(diagram.line, "error", "does-not-render", reason)


def check_syntax(content):
    for line, message in content.broken:
        yield problem(line, "error", "does-not-render", message)


def check_labels(content):
    for name in content.elements():
        longest = max(label_lines(content.label(name)), key=len)
        if len(longest) > LABEL_LIMIT:
            yield problem(content.lines_of[name], "warning", "long-label",
                          f'"{name}" has a label line of {len(longest)} characters (limit {LABEL_LIMIT}): '
                          "break it with <br>")


def check_conditions(content):
    """A block is as wide as the participants in it, and a longer condition runs over its edge."""
    order = list(content.lines_of)
    for block in content.blocks:
        places = [order.index(name) for name in block.names if name in order]
        if block.kind in ("rect", "box") or not places:
            continue
        room = CONDITION_LIMIT * max(1, max(places) - min(places))
        for text, line in block.conditions:
            longest = max(label_lines(text), key=len)
            if len(longest) > room:
                yield problem(line, "warning", "long-label",
                              f'"{longest}" is wider than its {block.kind} block, which fits about {room} '
                              "characters: shorten it")


def check_changes(content):
    for name in content.elements():
        label = content.label(name)
        for class_name in sorted(content.classes.get(name, set()) & set(CHANGE_CLASSES)):
            said = re.search(rf"\b{class_name}\b", label, re.IGNORECASE)
            if not said and not (class_name == "unconfirmed" and "?" in label):
                yield problem(content.lines_of[name], "error", "change-by-colour-only",
                              f'"{name}" is marked {class_name} by its class only: '
                              f'put "{class_name}" in its label')


def check_size(diagram, content, max_elements):
    count = len(content.elements())
    sequence = diagram.type == "sequenceDiagram"
    limit = SEQUENCE_LIMIT if sequence else max_elements
    if count > limit:
        what = "participants" if sequence else "elements"
        yield problem(diagram.line, "warning", "too-many-elements",
                      f"{count} {what} (limit {limit}): split the diagram or leave out detail")
    if sequence and len(content.links) > MESSAGE_LIMIT:
        yield problem(diagram.line, "warning", "too-many-elements",
                      f"{len(content.links)} messages (limit {MESSAGE_LIMIT}): show shared steps once, "
                      "or leave out detail")


def text_width(label):
    return min(WRAP, CHARACTER * max(len(line) for line in label_lines(label)))


def check_width(diagram, source, content):
    """Boxes side by side add up, and a page shrinks a wide drawing until nobody can read it."""
    sideways = (diagram.type in GRAPH_TYPES and re.match(r"\s*[\w-]+\s+(LR|RL)\b", source)
                or diagram.type in STATE_TYPES and re.search(r"^\s*direction\s+(LR|RL)\b", source, re.MULTILINE))
    # A drawing this large is reported by its size, and could exhaust the recursion below.
    if not sideways or len(content.lines_of) > 200:
        return
    following, widest = {}, {}
    for link in content.links:
        following.setdefault(link.source, []).append(link)

    def reach(name, before):
        """Width of the longest chain that starts at this box."""
        if name not in widest:
            before = before | {name}
            rest = [(text_width(link.label) + LABELLED_GAP if link.label else BARE_GAP) + reach(link.target, before)
                    for link in following.get(name, []) if link.target not in before]
            widest[name] = text_width(content.label(name)) + BOX_PADDING + max(rest, default=0)
        return widest[name]

    width = max((reach(name, frozenset()) for name in content.elements()), default=0)
    if width > WIDTH_LIMIT:
        yield problem(diagram.line, "warning", "too-wide",
                      f"about {round(width, -2):.0f} pixels wide, so a page shrinks its text until nobody can read "
                      "it: run it top to bottom with TB, or split it")


def check_isolated(diagram, content):
    if diagram.type not in GRAPH_TYPES:
        return
    ends = {end for link in content.links for end in (link.source, link.target)}
    for name in content.elements():
        if name not in ends and not ends.intersection(content.parents.get(name, [])):
            yield problem(content.lines_of[name], "warning", "isolated-element", f'"{name}" has no line')


def pinned_theme(body):
    """The theme set in an init directive or in frontmatter, or None."""
    settings = re.findall(r"%%\{.*?\}%%", body, re.DOTALL)
    settings += re.findall(r"\A\s*---.*?^---", body, re.DOTALL | re.MULTILINE)
    found = PINNED_THEME.search("\n".join(settings))
    return found[1] if found else None


def check_dark_page(diagram, source, content):
    """Many readers see a dark page, where the host picks a pale theme of its own."""
    def error(message, line=diagram.line):
        return problem(line, "error", "unreadable-on-dark", message)

    theme = pinned_theme(diagram.body)
    state = diagram.type in STATE_TYPES
    panel = "one outer state" if state else "a rect band"
    if not theme:
        if content.styled or any(block.kind == "rect" for block in content.blocks):
            yield error('it sets colours but no theme, so a dark page puts pale text on them: '
                        'start with %%{init: {"theme": "neutral"}}%%'
                        + (f" and put everything inside {panel}" if state else ""))
    elif theme not in LIGHT_THEMES:
        return
    elif diagram.type in PAGE_THEME_TYPES:
        yield error(f"the {theme} theme writes its titles and dates dark on dark: leave the theme out")
    elif content.bare_links:
        yield error(f"the {theme} theme draws this dark on dark: put everything inside {panel}",
                    content.bare_links[0])
    elif diagram.type == "sequenceDiagram" and re.search(r"^[ \t]*(create\s+)?actor\s", source, re.MULTILINE):
        yield error("an actor's name sits outside the bands and disappears: use participant")


def check_same_look(diagrams):
    """A diagram that takes the page's colours looks foreign beside ones that pin theirs."""
    themes = [(diagram, pinned_theme(diagram.body)) for diagram in diagrams
              if diagram.language == "mermaid" and diagram.type not in PAGE_THEME_TYPES]
    pinned = [theme for _, theme in themes if theme]
    if not pinned:
        return
    usual = max(pinned, key=pinned.count)
    for diagram, theme in themes:
        if theme != usual:
            yield problem(diagram.line, "warning", "mixed-look",
                          f"it looks different from the page's other diagrams, which set the {usual} theme: "
                          f'start with %%{{init: {{"theme": "{usual}"}}}}%%')


def check_numbering(diagrams):
    """Text, reviews and tickets cite a diagram by its number once a page has several."""
    if len(diagrams) < 2:
        return
    for diagram in diagrams:
        if diagram.caption and not NUMBERED_CAPTION.match(diagram.caption):
            yield problem(diagram.line, "warning", "unnumbered-diagram",
                          "the page has several diagrams: start each caption with its number, such as D1.")


def check_host(diagram, source, content, host):
    def error(line, message):
        return problem(line, "error", "host-syntax", message)

    if diagram.language == "plantuml":
        yield error(diagram.line, f"{host} does not render plantuml fences: use mermaid")
        return
    if diagram.language == "picture":
        if host == "azure-devops" and diagram.file.lower().endswith(".svg"):
            yield error(diagram.line, "azure-devops serves an SVG as plain text and shows no picture: embed a PNG")
        return
    if host == "github":
        if diagram.colon_fence:
            yield error(diagram.line, "github does not render ::: mermaid: use a ```mermaid fence")
        return
    if diagram.type in ("flowchart", "flowchart-elk"):
        yield error(diagram.line, f'azure-devops does not render "{diagram.type}": write "graph"')
    elif diagram.type not in AZURE_TYPES:
        yield error(diagram.line, f'azure-devops does not render "{diagram.type}" diagrams')
    for number, text in enumerate(source.split("\n"), diagram.first_body_line):
        for tag in re.finditer(r"(?<!<)</?([A-Za-z][\w-]*)(\s[^<>]*)?/?>", text):
            if tag[1].lower() != "br":
                yield error(number, f"azure-devops does not render the HTML tag {tag[0]}: only <br> works")
        if re.search(r"\bfa[a-z]?:fa-", text):
            yield error(number, "azure-devops does not render fa: icons")
    if diagram.type not in GRAPH_TYPES:
        return
    for link in content.links:
        if is_long_arrow(link.arrow):
            yield error(link.line, f'azure-devops does not render the long arrow "{link.arrow}"')
        for end in (link.source, link.target):
            if end in content.containers:
                yield error(link.line, f'azure-devops does not render a line to or from the subgraph "{end}"')


def is_long_arrow(arrow):
    body = arrow.lstrip("<ox")
    return body.count(".") > 1 if "." in body else len(body) > 3


def check_diagram(diagram, args, bare):
    """Return the diagram's report entry and its problems."""
    problems = []
    content = Content()
    source = ""
    if diagram.language == "mermaid":
        source = without_preamble(diagram.body)
        diagram.type = diagram_type(source)
        content = read_content(diagram, source)
        problems.extend(check_type(diagram, source))
    else:
        diagram.type = diagram.language
    # A bare .mmd file has nowhere to put a caption.
    if not diagram.closed:
        problems.append(problem(diagram.line, "warning", "unclosed-fence",
                                "its fence is never closed, so the rest of the page is read as part of the diagram"))
    elif not bare:
        problems.extend(check_caption(diagram, content))
    problems.extend(check_picture(diagram))
    problems.extend(check_links(diagram, content))
    problems.extend(check_syntax(content))
    problems.extend(check_labels(content))
    problems.extend(check_conditions(content))
    problems.extend(check_changes(content))
    problems.extend(check_size(diagram, content, args.max_elements))
    problems.extend(check_isolated(diagram, content))
    if diagram.language == "mermaid":
        problems.extend(check_width(diagram, source, content))
        problems.extend(check_dark_page(diagram, source, content))
    if args.host:
        problems.extend(check_host(diagram, source, content, args.host))
    entry = {"line": diagram.line, "type": diagram.type, "elements": len(content.elements()),
             "lines": len(content.links), "image": None}
    return entry, problems


# --- Rendering --------------------------------------------------------------

def find_mmdc():
    if os.name == "nt":
        return shutil.which("mmdc.cmd") or shutil.which("mmdc")
    return shutil.which("mmdc")


def kill_tree(process):
    # mmdc starts a browser; killing only the launcher would leave it running.
    if os.name == "nt":
        subprocess.run(["taskkill", "/T", "/F", "/PID", str(process.pid)], capture_output=True)
    else:
        os.killpg(process.pid, signal.SIGKILL)
    process.wait()


def renderer_message(output):
    lines = [line.strip() for line in output.splitlines() if line.strip()]
    for index, line in enumerate(lines):
        if "error" in line.lower():
            # Mermaid puts the reason on a later line than "Parse error on line N".
            reason = next((later for later in lines[index + 1:] if later.startswith("Expecting")), "")
            return f"{line} {reason}".strip()[:300]
    return lines[0][:300] if lines else "mmdc wrote no image"


def render(mmdc, body, image):
    """Draw one diagram into image. Return None, or (severity, code, why) when it was not drawn."""
    # Only temporary paths go on the command line: mmdc.cmd runs through cmd.exe,
    # which would act on characters such as "&" in a page or folder name.
    with tempfile.TemporaryDirectory() as tmp:
        source, drawn, log = (Path(tmp) / name for name in ("diagram.mmd", "diagram.png", "mmdc.log"))
        source.write_text(body + "\n", encoding="utf-8")
        with log.open("wb") as output:
            process = subprocess.Popen(
                [mmdc, "-i", str(source), "-o", str(drawn), "-b", "white"],
                stdin=subprocess.DEVNULL, stdout=output, stderr=subprocess.STDOUT,
                start_new_session=os.name != "nt",
            )
            try:
                process.wait(timeout=RENDER_TIMEOUT)
            except subprocess.TimeoutExpired:
                kill_tree(process)
                # A busy machine, more often than a bad diagram.
                return "warning", "not-rendered", f"mmdc took over {RENDER_TIMEOUT} seconds: run this again"
        if process.returncode != 0 or not drawn.exists():
            return "error", "does-not-render", renderer_message(log.read_text(encoding="utf-8", errors="replace"))
        shutil.move(str(drawn), str(image))
    return None


def render_page(diagrams, entries, found, stem, folder):
    """Draw each diagram. The renderer has the last word on whether one draws, and the source explains why not."""
    mmdc = find_mmdc()
    for number, (diagram, entry, own) in enumerate(zip(diagrams, entries, found), 1):
        if diagram.language != "mermaid":
            continue
        if not mmdc:
            yield problem(diagram.line, "warning", "not-rendered", "mmdc is not installed, so nothing was drawn")
            return
        image = folder / f"{stem}-{number}.png"
        if image.exists():
            image.unlink()
        failure = render(mmdc, diagram.body, image)
        explained = any(item["code"] == "does-not-render" for item in own)
        if not failure:
            entry["image"] = str(image)
            own[:] = [item for item in own if item["code"] != "does-not-render"]
        elif not (explained and failure[1] == "does-not-render"):
            yield problem(diagram.line, *failure)


# --- Command ----------------------------------------------------------------

def read_page(path):
    data = sys.stdin.buffer.read() if path == "-" else Path(path).read_bytes()
    return data.decode("utf-8-sig").replace("\r\n", "\n").replace("\r", "\n")


def is_bare(path):
    return path.lower().endswith(".mmd")


def check_page(path, text, args, stem):
    bare, lines = is_bare(path), text.split("\n")
    diagrams = [Diagram(1, 1, text, "mermaid")] if bare else sorted(
        find_diagrams(lines) + find_pictures(lines, Path(path).parent), key=lambda diagram: diagram.line)
    checked = [check_diagram(diagram, args, bare) for diagram in diagrams]
    entries, found = [entry for entry, _ in checked], [own for _, own in checked]
    problems = [*check_numbering(diagrams), *check_same_look(diagrams)]
    if not bare:
        problems.extend(check_shown_as_text(lines))
    if args.require_diagram and not diagrams:
        problems.append(problem(1, "error", "no-diagram",
                                "the page has no diagram: a picture counts when it has a line of its own "
                                "and its source lies beside it"))
    if args.render:
        problems.extend(render_page(diagrams, entries, found, stem, args.render))
    problems.extend(item for own in found for item in own)
    problems.sort(key=lambda item: item["line"])
    return {"path": path, "diagrams": entries, "problems": problems}


def unique_stems(paths):
    """Name the images of each page, so that two README.md files don't collide."""
    stems = []
    for path in paths:
        base = "stdin" if path == "-" else Path(path).stem
        stem, number = base, 1
        while stem.lower() in (taken.lower() for taken in stems):
            number += 1
            stem = f"{base}-{number}"
        stems.append(stem)
    return stems


def count(number, noun):
    return f"{number} {noun}{'' if number == 1 else 's'}"


def severity_count(problems, severity):
    return sum(item["severity"] == severity for item in problems)


def print_text(pages):
    for page in pages:
        for item in page["problems"]:
            print(f"{page['path']}:{item['line']}: {item['severity']} {item['code']}: {item['message']}")
        print(f"{page['path']}: {count(len(page['diagrams']), 'diagram')}, "
              f"{count(severity_count(page['problems'], 'error'), 'error')}, "
              f"{count(severity_count(page['problems'], 'warning'), 'warning')}")


def parse_arguments():
    parser = argparse.ArgumentParser(description="Check the diagrams on Markdown pages.")
    parser.add_argument("pages", nargs="+", metavar="PAGE", help=".md file, .mmd file, or - for stdin")
    parser.add_argument("--host", choices=("github", "azure-devops"), help="also check what this host can show")
    parser.add_argument("--render", type=Path, metavar="DIR", help="draw each Mermaid diagram into DIR with mmdc")
    parser.add_argument("--max-elements", type=int, default=15, metavar="N")
    parser.add_argument("--require-diagram", action="store_true", help="fail a page that has no diagram")
    parser.add_argument("--json", action="store_true", help="print one JSON object")
    return parser.parse_args()


def main():
    # A Windows console or pipe may default to cp1252.
    for stream in (sys.stdout, sys.stderr):
        stream.reconfigure(encoding="utf-8", errors="backslashreplace")
    args = parse_arguments()
    try:
        texts = [read_page(path) for path in args.pages]
        if args.render:
            args.render.mkdir(parents=True, exist_ok=True)
        pages = [check_page(path, text, args, stem)
                 for path, text, stem in zip(args.pages, texts, unique_stems(args.pages))]
    except (OSError, UnicodeDecodeError) as error:
        print(f"Error: {error}", file=sys.stderr)
        return 2
    problems = [item for page in pages for item in page["problems"]]
    errors = severity_count(problems, "error")
    if args.json:
        report = {"pages": pages, "errors": errors, "warnings": severity_count(problems, "warning")}
        print(json.dumps(report, ensure_ascii=False, indent=2))
    else:
        print_text(pages)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
