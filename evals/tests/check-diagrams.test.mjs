import test from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { existsSync, mkdtempSync, readdirSync, readFileSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const script = resolve(dirname(fileURLToPath(import.meta.url)), '../../skills/diagrams/scripts/check_diagrams.py');
const python = ['python3', 'python'].find((command) => {
  const probe = spawnSync(command, ['-c', 'import sys; sys.exit(sys.version_info < (3, 9))']);
  return probe.status === 0;
});
const skip = python ? false : 'Python 3.9 or later is not installed';
const hasMmdc = spawnSync(process.platform === 'win32' ? 'where' : 'which', ['mmdc']).status === 0;

const folder = mkdtempSync(join(tmpdir(), 'check-diagrams-'));
test.after(() => rmSync(folder, { recursive: true, force: true }));

let pages = 0;
function write(content, extension = 'md') {
  const path = join(folder, `page-${++pages}.${extension}`);
  writeFileSync(path, content);
  return path;
}

function run(args, options = {}) {
  const result = spawnSync(python, [script, ...args], { encoding: 'utf8', ...options });
  return { status: result.status, stdout: result.stdout, stderr: result.stderr };
}

function check(content, ...options) {
  const { status, stdout, stderr } = run([write(content), '--json', ...options]);
  assert.ok(status === 0 || status === 1, stderr);
  const report = JSON.parse(stdout);
  const [page] = report.pages;
  return { status, report, diagrams: page.diagrams, problems: page.problems };
}

const fence = (body, caption = 'What the picture shows.', language = 'mermaid') =>
  `\`\`\`${language}\n${body}\n\`\`\`\n${caption ? `\n${caption}\n` : ''}`;
const neutral = '%%{init: {"theme": "neutral"}}%%';
const graph = (body, caption) => fence(`graph TB\n${body}`, caption);
const coloured = (body, caption = 'Red is hot.') => fence(`${neutral}\ngraph TB\n${body}`, caption);
// The source beside it makes an embedded picture a drawing.
writeFileSync(join(folder, 'shop.json'), '{}');
const picture = (line, caption = '*D1. The shop.*') => `${line}\n${caption ? `\n${caption}\n` : ''}`;
const codes = (content, ...options) => check(content, ...options).problems.map((item) => item.code);
const messages = (content, ...options) => check(content, ...options).problems.map((item) => item.message);
const has = (code, content, ...options) => codes(content, ...options).includes(code);

function each(code, triggering, passing, options = []) {
  test(code, { skip }, () => {
    for (const page of triggering) assert.ok(has(code, page, ...options), `expected ${code}:\n${page}`);
    for (const page of passing) assert.ok(!has(code, page, ...options), `unexpected ${code}:\n${page}`);
  });
}

each(
  'no-diagram',
  ['# Title\n', fence('print()', '', 'python'), picture('![Logo](logo.svg)')],
  [graph('a -->|sends| b'), picture('![A shop](shop.svg)')],
  ['--require-diagram'],
);

each(
  'no-caption',
  [
    picture('![A shop](shop.svg)', ''),
    graph('a -->|sends| b', ''),
    ...['## Next', '- item', '1. item', '| a | b |', '```\ncode\n```', '---', '</details>']
      .map((next) => graph('a -->|sends| b', next)),
  ],
  [
    graph('a -->|sends| b', 'Plain text.'),
    graph('a -->|sends| b', '*Italic caption.*'),
    graph('a -->|sends| b', '**Bold** caption.'),
    '```mermaid\ngraph TB\na -->|sends| b\n```\nRight below.\n',
    `${graph('a -->|sends| b', '')}\n\n\nStill the next thing a reader sees.\n`,
    graph('a -->|sends| b', '<!-- prettier-ignore -->\n*D1. After a comment.*'),
    graph('a -->|sends| b', '<sub>D1. In small print.</sub>'),
  ],
);

test('a caption on the wrong side is told apart from a missing one', { skip }, () => {
  const drawing = graph('a -->|sends| b', '');
  assert.match(messages(`*D1. One.*\n\n${drawing}`)[0], /above it/);
  assert.match(messages(`Some text.\n\n${drawing}`)[0], /no caption/);
});

each(
  'unlabelled-line',
  [
    graph('a --> b'),
    graph('a -->|""| b'),
    fence('flowchart LR\na --- b'),
    fence('stateDiagram-v2\nIdle --> Busy'),
    graph('a --> b', 'Sessions use a command-line tool.'),
  ],
  [
    graph('a -->|sends| b'),
    graph('a --> b', 'An arrow means "depends on".'),
    graph('a --> b', 'Lines are calls made at run time.'),
    fence('stateDiagram\n[*] --> Idle\nIdle --> [*]\nIdle --> Busy : job arrives'),
    fence('sequenceDiagram\nA->>B: '),
    graph('a ~~~ b'),
  ],
);

each(
  'vague-label',
  ['uses', 'Calls', 'CONNECTS', 'connects to', 'talks to', 'interacts with'].map((label) => graph(`a -->|${label}| b`)),
  [graph('a -->|calls the billing API| b'), graph('a -->|reuses| b')],
);

each(
  'colour-without-key',
  [
    graph('a -->|sends| b\nclassDef hot fill:#f00\nclass a hot'),
    graph('a:::hot -->|sends| b'),
    graph('a -->|sends| b\nstyle a fill:#f00'),
    graph('a -->|sends| b\nlinkStyle 0 stroke:#f00'),
    graph('a -->|sends| b\nclassDef default fill:#f00'),
    fence('stateDiagram-v2\nclassDef hot fill:#f00\nIdle --> Busy : job\nclass Idle hot'),
  ],
  [
    graph('a -->|sends| b\nclassDef unused fill:#f00'),
    graph('a -->|sends| b\nstyle a fill:#f00', 'Red is the part that fails.'),
    graph('a:::hot -->|sends| b', 'A thick border marks the entry point.'),
    graph('a:::hot -->|sends| b', 'Key: see above.'),
    graph('a -->|sends| b'),
  ],
);

each(
  'change-by-colour-only',
  [
    graph('a[Cache]:::new -->|fills| b', 'Green is new.'),
    graph('a[Newsletter] -->|sends| b\nclass a new', 'Green is new.'),
    graph('a[Cache] -->|fills| b\nclass a,b removed', 'Red is removed.'),
    graph('a[Cache]:::changed -->|fills| b', 'Blue is changed.'),
    graph('a[Cache]:::unconfirmed -->|fills| b', 'Grey is unconfirmed.'),
    fence('stateDiagram-v2\nstate "Paused" as p\np --> Busy : resume\nclass p new', 'Green is new.'),
  ],
  [
    graph('a["Cache (new)"]:::new -->|fills| b', 'Green is new.'),
    graph('a["Cache?"]:::unconfirmed -->|fills| b', 'Grey is unconfirmed.'),
    graph('a[Cache]:::external -->|fills| b', 'Grey is outside.'),
    fence('stateDiagram-v2\nstate "Paused, new" as p\np:::new --> Busy : resume', 'Green is new.'),
  ],
);

const chain = (count) => Array.from({ length: count }, (_, index) => `n${index}`).join(' -->|then| ');
const messagesBetween = (count) =>
  Array.from({ length: count - 1 }, (_, index) => `P${index}->>P${index + 1}: step`).join('\n');

each(
  'too-many-elements',
  [graph(chain(16)), fence(`sequenceDiagram\n${messagesBetween(7)}`)],
  [
    graph(chain(15)),
    graph(`subgraph one\n${chain(15)}\nend`),
    fence(`sequenceDiagram\n${messagesBetween(6)}`),
  ],
);

const band = 'rect rgb(255, 240, 217)\n  a->>b: ask\nend';

each(
  'unreadable-on-dark',
  [
    fence('graph TB\na:::hot -->|sends| b\nclassDef hot fill:#fde4e2', 'Red fails.'),
    fence(`sequenceDiagram\n${band}`, 'Today, in amber.'),
    fence(`${neutral}\nsequenceDiagram\nactor a\nparticipant b\n${band}`, 'Today, in amber.'),
    fence(`${neutral}\nsequenceDiagram\na->>b: ask`),
    fence(`${neutral}\nstateDiagram-v2\na --> b: paid`),
    fence('---\nconfig:\n  theme: neutral\n---\nstateDiagram-v2\na --> b: paid'),
    fence(`${neutral}\nsequenceDiagram\n${band}\na->>b: outside the band`, 'Today, in amber.'),
    fence(`${neutral}\nsequenceDiagram\nopt it fails\n  a->>b: ask\nend`),
    fence(`${neutral}\nstateDiagram-v2\nstate "Order" as order {\n  a --> b: paid\n}\nb --> c: outside`),
    fence(`${neutral}\ngantt\ndateFormat YYYY-MM-DD\nBuild :a, 2030-01-01, 3d`),
  ],
  [
    graph('a -->|sends| b'),
    fence(`${neutral}\ngraph TB\na:::hot -->|sends| b\nclassDef hot fill:#fde4e2`, 'Red fails.'),
    fence(`${neutral}\nsequenceDiagram\nparticipant a\nparticipant b\n${band}`, 'Today, in amber.'),
    fence('---\nconfig:\n  theme: neutral\n---\ngraph TB\na:::hot -->|sends| b', 'Red fails.'),
    fence('sequenceDiagram\nactor a\na->>b: ask'),
    fence('stateDiagram-v2\na --> b: paid'),
    fence(`${neutral}\nsequenceDiagram\nrect rgb(243, 245, 247)\n  opt it fails\n    a->>b: ask\n  end\n  b-->>a: ok\nend`,
      'Grey is one request.'),
    fence(`${neutral}\nstateDiagram-v2\nstate "Order" as order {\n  [*] --> a\n  a --> b: paid\n}`),
    fence('gantt\ndateFormat YYYY-MM-DD\nBuild :a, 2030-01-01, 3d'),
  ],
);

const row = (direction, boxes) => fence(`graph ${direction}\n${Array.from({ length: boxes - 1 },
  (_, k) => `n${k}["Orders service ${k}"] -->|"order and its rows"| n${k + 1}["Orders service ${k + 1}"]`).join('\n')}`);

each(
  'too-wide',
  [
    row('LR', 5),
    row('RL', 6),
    fence(`stateDiagram-v2\ndirection LR\n${Array.from({ length: 6 }, (_, k) => `s${k} --> s${k + 1}: payment confirmed`).join('\n')}`),
  ],
  [
    row('LR', 3),
    row('TB', 9),
    graph('a -->|sends| b\nb -->|answers| a'),
    fence('graph LR\na["1. Table"] --> b["2. Copy"] --> c["3. Screen"] --> d["4. Letters"] --> e["5. Drop"]', 'A line means "first".'),
  ],
);

// Each of these was drawn with mmdc: Mermaid rejects the first list and accepts the second.
test('a bracket outside quotes is an error exactly where Mermaid rejects it', { skip }, () => {
  const rejected = [
    'a[Cache [NEW]] -->|sends| b', 'a[Foo (bar)] -->|x| b', 'a[Foo\\n(bar)] -->|x| b', 'a[Foo {bar}] -->|x| b', 'a[Foo ) bar] -->|x| b',
    'a(Foo [bar]) -->|x| b', 'a{Foo (bar)?} -->|x| b', 'a[(Store (main))] -->|x| b', 'a([Foo (bar)]) -->|x| b', 'a{{Foo (bar)}} -->|x| b', 'a>Foo (bar)] -->|x| b',
    'a -->|x (y)| b', 'a -->|gone [REMOVED]| b', 'a -->|x {y}| b',
    'subgraph s[Foo (bar)]\na -->|x| b\nend', 'subgraph Foo (bar)\na -->|x| b\nend',
  ];
  const accepted = [
    'a["Cache [NEW]"] -->|sends| b', 'a -->|"gone [REMOVED]"| b', 'a -- x (y) --> b', 'a -- gone [REMOVED] --> b', 'a -- "gone [REMOVED]" --> b',
    'a([Buyer]) -->|sends| b[(Store)]', 'a{{Six}} -->|sends| b[[Queue]]', 'a@{ shape: rect, label: "Cache [NEW]" } -->|sends| b',
    'subgraph s["Foo (bar)"]\na -->|x| b\nend', 'subgraph "Foo (bar)"\na -->|x| b\nend', 'subgraph s [Foo]\na -->|x| b\nend',
  ];
  for (const body of rejected) assert.ok(has('does-not-render', graph(body)), body);
  for (const body of accepted) assert.ok(!has('does-not-render', graph(body)), body);
});

test('other text that Mermaid rejects is an error, and what it accepts is not', { skip }, () => {
  const sequence = (body) => fence(`sequenceDiagram\n${body}`);
  const rejected = [
    graph('a -->|x| end'), graph('end --> a'), graph('a <-- b'), graph('a <--|x| b'), graph('a[Start -->|x| b'), graph('a[Start --> b\nc[Other] --> d'),
    graph('a -- with --flag set --> b'), graph('a -- with --output set --> b'),
    sequence('a->>b: one; two'), sequence('a->>b: List&lt;X&gt;'), sequence('Note over a,b: one; two'), sequence('alt one; two\na->>b: x\nend'),
    fence(''), fence('grpah TB\na --> b'), fence('Graph TB\na --> b'), fence('sequencediagram\na->>b: x'),
  ];
  const accepted = [
    graph('a -->|x| End'), graph('a -->|x| endpoint'), graph('subgraph s\na -->|x| b\nend\nc -->|x| a'), graph('a <-->|x| b'), graph('a[Start\nmore] -->|x| b'),
    graph('a -- "with --flag set" --> b'), graph('a -- text --o b'),
    sequence('a->>b: one#59; two'), sequence('a->>b: one; b-->>a: two'), sequence('a->>b: one;'), sequence('a->>b: the end'), sequence('a->>b: issue #12 now'),
    fence('mindmap\n  root'), fence('newDiagram-beta\n  thing'),
  ];
  for (const page of rejected) assert.ok(has('does-not-render', page), page);
  for (const page of accepted) assert.ok(!has('does-not-render', page), page);
  assert.ok(has('unknown-type', accepted.at(-1)));
  assert.equal(check(sequence('a->>b: one; b-->>a: two')).diagrams[0].lines, 2);
});

test('statements that carry no meaning for a reader raise nothing', { skip }, () => {
  const states = (body) => fence(`${neutral}\nstateDiagram-v2\nstate "Parcel" as p {\n${body}\n}`);
  const banded = (body) => fence(`${neutral}\nsequenceDiagram\n${body}`, 'D1. Grey is one request.');
  for (const page of [
    states('state f <<fork>>\nstate j <<join>>\n[*] --> f\nf --> A\nf --> B\nA --> j\nB --> j\nj --> [*]'),
    states('state c <<choice>>\n[*] --> A\nA --> c\nc --> B: paid\nc --> C: refused'),
    banded('rect rgb(243, 245, 247)\npar_over a,b\na->>b: x\nend\na->>b: y\nend'),
    banded('accDescr {\na->>b means: x\n}\nrect rgb(243, 245, 247)\na->>b: y\nend'),
    banded('participant a\nlinks a: {"a->>b": "u"}\nrect rgb(243, 245, 247)\na->>b: y\nend'),
    graph('a -->|x| b\nlinkStyle default interpolate basis'),
    graph('a -->|x| b\nclassDef default font-size:14px'),
  ]) assert.deepEqual(codes(page), [], page);
  assert.ok(has('unlabelled-line', states('state c <<choice>>\nA --> c\nc --> B')));
  assert.ok(has('colour-without-key', graph('a -->|x| b\nlinkStyle 0 stroke:red')));
});

test('a statement where the type should be is an error, not a clean page', { skip }, () => {
  const colours = 'classDef new fill:#e3f4e7';
  assert.ok(has('does-not-render', fence(`${neutral}\n${colours}\ngraph LR\na:::new -->|sends| b`, 'Green is new.')));
  assert.ok(!has('does-not-render', fence(`${neutral}\ngraph LR\na:::new -->|sends| b\n${colours}`, 'Green is new.')));
  assert.ok(!has('does-not-render', fence('mindmap\n  root')));
});

const pinned = fence(`${neutral}\ngraph TB\na -->|sends| b`, 'D1. One.');

each(
  'mixed-look',
  [
    `${pinned}\n${fence('sequenceDiagram\na->>b: ask', 'D2. Two.')}`,
    `${pinned}\n${pinned}\n${fence('%%{init: {"theme": "dark"}}%%\ngraph TB\na -->|sends| b', 'D3. Three.')}`,
  ],
  [
    pinned,
    `${pinned}\n${pinned}`,
    `${pinned}\n${fence('gantt\ndateFormat YYYY-MM-DD\nBuild :a, 2030-01-01, 3d', 'D2. When.')}`,
    `${graph('a -->|sends| b', 'D1. One.')}\n${fence('sequenceDiagram\na->>b: ask', 'D2. Two.')}`,
  ],
);

test('a block condition may be as wide as its block', { skip }, () => {
  const block = (kind, condition, inside) =>
    fence(`sequenceDiagram\nparticipant a\nparticipant b\nparticipant c\n${kind} ${condition}\n${inside}\nend`);
  const condition = 'approval too small or agent not ready';
  assert.ok(has('long-label', block('break', condition, 'a->>b: stop')));
  assert.ok(has('long-label', block('alt', 'ok', `a->>b: go\nelse ${condition}\na->>b: stop`)));
  assert.ok(has('long-label', block('opt', condition, 'Note over a,b: nothing starts')));
  assert.ok(!has('long-label', block('break', condition, 'a->>c: stop')));
  assert.ok(!has('long-label', block('break', 'approval too small<br/>or agent not ready', 'a->>b: stop')));
  assert.ok(!has('long-label', block('rect', 'rgb(243, 245, 247, 0.123456789012)', 'a->>b: stop')));
});

test('an embedded picture is a diagram only when its source lies beside it', { skip }, () => {
  const types = (page) => check(page).diagrams.map((item) => item.type);
  for (const line of [
    '![A shop](shop.svg)', '![A shop](shop.png =800x)', '![A shop](<shop.png> "The shop")', '[![A shop](shop.svg)](shop.svg)',
    '![A shop with a [NEW] till](shop.svg)',
  ])
    assert.deepEqual(types(picture(line)), ['picture'], line);
  for (const line of [
    '![Logo](logo.svg)', '![Build](https://example.com/shop.svg)', 'See ![A shop](shop.svg) here.',
    '```text\n![A shop](shop.svg)\n```', '<!--\n![A shop](shop.svg)\n-->', '    ![A shop](shop.svg)', '![A shop](.)',
    // These could reach outside the page's folders, on Windows even another computer.
    '![A shop](//192.0.2.1/shop.svg)', '![A shop](%5C%5C192.0.2.1%5Cshop.svg)', `![A shop](${join(folder, 'shop.svg').replaceAll('\\', '/')})`,
  ])
    assert.deepEqual(types(picture(line)), [], line);
});

each('no-alt-text', [picture('![](shop.svg)')], [picture('![A shop](shop.svg)')]);

each(
  'unnumbered-diagram',
  [
    graph('a -->|sends| b', '*D1. Sending.*') + graph('b -->|stores| c', '*Storing.*'),
    graph('a -->|sends| b', '*D1. Sending.*') + picture('![A shop](shop.svg)', '*The shop.*'),
  ],
  [
    graph('a -->|sends| b', '*D1. Sending.*') + picture('![A shop](shop.svg)', '*D2. The shop.*'),
    graph('a -->|sends| b', 'Only one diagram.'),
    graph('a -->|sends| b', '*D1. Sending.*') + graph('b -->|stores| c', '**D2.** Storing.'),
    graph('a -->|sends| b', 'Figure 1: sending.') + graph('b -->|stores| c', 'Figure 2: storing.'),
  ],
);

test('every skill uses the colours that diagrams defines', () => {
  const skills = resolve(dirname(script), '../..');
  const classes = (path) => [...readFileSync(path, 'utf8').matchAll(/^ *classDef (\w+) (.+)$/gm)].map(([, name, style]) => [name, style]);
  const palette = new Map(classes(join(skills, 'diagrams/SKILL.md')));
  assert.ok(palette.size > 5);
  const pages = readdirSync(skills, { recursive: true }).filter((path) => path.endsWith('.md'));
  for (const page of pages)
    for (const [name, style] of classes(join(skills, page)))
      if (palette.has(name)) assert.equal(style, palette.get(name), `${page}: ${name}`);
});

test('the examples the skill tells people to copy pass on every host', { skip }, () => {
  const examples = resolve(dirname(script), '../references');
  const paths = readdirSync(examples).filter((name) => name.endsWith('.md')).map((name) => join(examples, name));
  paths.push(join(examples, '../SKILL.md'));
  for (const host of ['github', 'azure-devops']) {
    const { status, stdout } = run([...paths, '--host', host]);
    assert.equal(status, 0, stdout);
    assert.doesNotMatch(stdout, /: warning /);
  }
});

test('--max-elements changes the graph limit but not the sequence limit', { skip }, () => {
  assert.ok(has('too-many-elements', graph(chain(3)), '--max-elements', '2'));
  assert.ok(!has('too-many-elements', fence(`sequenceDiagram\n${messagesBetween(6)}`), '--max-elements', '2'));
});

const long = 'x'.repeat(46);
each(
  'long-label',
  [graph(`a["${long}"] -->|sends| b`), graph(`a["short<br>${long}"] -->|sends| b`)],
  [
    graph(`a["${'x'.repeat(45)}"] -->|sends| b`),
    graph(`a["${'x'.repeat(30)}<br>${'x'.repeat(30)}<br/>${'x'.repeat(30)}\\n${'x'.repeat(30)}"] -->|sends| b`),
    graph(`a["<b>${'x'.repeat(45)}</b>"] -->|sends| b`),
  ],
);

each(
  'isolated-element',
  [graph('a -->|sends| b\nc'), graph('a ~~~ b'), fence('flowchart LR\nalone[Alone]')],
  [
    graph('subgraph g[Group]\na\nb\nend\ng -->|send| c'),
    graph('a -->|sends| b'), fence('stateDiagram-v2\nstate Alone'), graph('subgraph s\na\nend\nb -->|sends| s\na -->|to| b')],
);

test('every node form is read with its label', { skip }, () => {
  const forms = [
    'n', 'n[Text]', 'n["Text"]', 'n(Text)', 'n([Text])', 'n[(Text)]', 'n[[Text]]', 'n{Text}', 'n{{Text}}',
    'n((Text))', 'n>Text]', 'n[/Text/]', 'n(((Text)))', 'n@{ shape: cyl, label: "Text" }',
  ];
  for (const form of forms) {
    for (const node of [form, `${form}:::hot`]) {
      const { diagrams, problems } = check(coloured(`${node} -->|sends| z`));
      assert.deepEqual([diagrams[0].elements, diagrams[0].lines], [2, 1], node);
      assert.deepEqual(problems, [], node);
    }
    if (form !== 'n') {
      const labelled = form.replace('Text', `${long}`);
      assert.ok(has('long-label', graph(`${labelled} -->|sends| z`)), form);
    }
  }
});

test('every line form is read, with and without a label', { skip }, () => {
  const bare = ['-->', '---', '-.->', '-.-', '==>', '===', '---->', '-..->', '====>', '<-->', '--o', '--x', 'o--o'];
  for (const arrow of bare) {
    assert.deepEqual(messages(graph(`a ${arrow} b`)), [`"a ${arrow} b" says nothing about what it is for`]);
    assert.deepEqual(codes(graph(`a ${arrow}|sends| b`)), [], arrow);
  }
  for (const line of ['-- sends -->', '-. sends .->', '== sends ==>', '-- sends ---', '-- "a --> b" -->']) {
    const { diagrams, problems } = check(graph(`a ${line} b`));
    assert.deepEqual([diagrams[0].elements, diagrams[0].lines, problems], [2, 1, []], line);
  }
  assert.deepEqual(codes(graph('a-->b')), ['unlabelled-line']);
});

test('chains, groups, semicolons and dashed ids', { skip }, () => {
  const shape = (body) => {
    const [diagram] = check(graph(body, 'Lines are calls.')).diagrams;
    return [diagram.elements, diagram.lines];
  };
  assert.deepEqual(shape('a --> b --> c'), [3, 2]);
  assert.deepEqual(shape('a & b --> c'), [3, 2]);
  assert.deepEqual(shape('a --> b & c --> d'), [4, 4]);
  assert.deepEqual(shape('a --> b; b --> c;'), [3, 2]);
  assert.deepEqual(shape('api-gateway-->user_db.main'), [2, 1]);
  assert.deepEqual(shape('a e1@--> b\ne1@{ animate: true }'), [2, 1]);
});

test('arrows inside labels are not lines, and other statements are not elements', { skip }, () => {
  const body = [
    'direction LR',
    'accTitle: a --> b',
    'accDescr {\n  c --> d\n}',
    'subgraph one [Title --> here]',
    '  a["x --> y; z"] -->|"p --> q | r"| b',
    'end',
    'subgraph two["Other"]',
    '  c',
    'end',
    'b -->|sends| c',
    'classDef hot fill:#f00,stroke:#000;',
    'class a,b hot',
    'click a "https://example.com/a-->b" "tip"',
    '%% d --> e',
  ].join('\n');
  const { diagrams, problems } = check(coloured(body));
  assert.deepEqual([diagrams[0].elements, diagrams[0].lines, problems], [3, 2, []]);
});

test('a later text replaces the id as the label', { skip }, () => {
  assert.ok(has('long-label', graph(`a -->|sends| b\na["${long}"]`)));
  assert.ok(!has('change-by-colour-only', graph('a:::new -->|sends| b\na["Cache, new"]', 'Green is new.')));
});

test('state diagram forms', { skip }, () => {
  const body = [
    'stateDiagram-v2',
    'direction LR',
    '[*] --> Idle',
    'state "Waiting for work" as w',
    'Idle --> w : job queued',
    'w : holds the job',
    'state Running {',
    '  [*] --> step',
    '  --',
    '  step --> [*]',
    '}',
    'w --> Running : worker free',
    'note right of w',
    '  a --> b',
    'end note',
    'note left of Idle : c --> d',
    'classDef hot fill:#f00',
    'class Idle hot',
    'Running:::hot --> Idle : done',
  ].join('\n');
  const { diagrams, problems } = check(fence(body, 'Red is busy.'));
  // Colours are always flagged on a state diagram; this test is about reading its forms.
  const found = problems.map((item) => item.code);
  assert.deepEqual([diagrams[0].elements, diagrams[0].lines, found], [3, 6, ['unreadable-on-dark']]);
});

test('sequence participants are counted once, however they are named', { skip }, () => {
  const body = 'sequenceDiagram\nactor A as Skill author\nparticipant C as Command line\nA->>+C: run\n'
    + 'C-->>-A: done\nC-)Log server: event\nNote over A,C: x->>y: z';
  const [diagram] = check(fence(body)).diagrams;
  assert.deepEqual([diagram.type, diagram.elements, diagram.lines], ['sequenceDiagram', 3, 3]);
});

test('diagram type is read past frontmatter, directives and comments', { skip }, () => {
  const body = '---\ntitle: flowchart\n---\n%%{init: {\n  "theme": "neutral"\n}}%%\n%% graph\ngraph TD\na --> b';
  const { diagrams, problems } = check(fence(body));
  assert.equal(diagrams[0].type, 'graph');
  assert.deepEqual(problems.map((item) => item.line), [10]);
});

test('fences of every kind are found', { skip }, () => {
  const body = 'graph TB\na -->|sends| b';
  const found = [
    `\`\`\`\`mermaid\n${body}\n\`\`\`\``,
    `~~~mermaid\n${body}\n~~~`,
    `- item\n\n  \`\`\`mermaid\n  ${body.replace('\n', '\n  ')}\n  \`\`\``,
    `1. item\n\n      \`\`\`mermaid\n      ${body.replace('\n', '\n      ')}\n      \`\`\``,
    `::: mermaid\n${body}\n:::`,
    '```plantuml\nA -> B\n```',
    '~~~plantuml\nA -> B\n~~~',
  ];
  for (const page of found) assert.equal(check(`${page}\n\nCaption.\n`).diagrams.length, 1, page);
});

test('a diagram the page only shows as text is not checked', { skip }, () => {
  const body = 'graph TB\na --> b';
  const indented = (width) => `\`\`\`mermaid\n${body}\n\`\`\``.replace(/^/gm, ' '.repeat(width));
  for (const page of [`<!--\n${fence(body, '')}-->\n`, `Text.\n\n${indented(4)}\n`, `- item\n\n${indented(6)}\n`]) {
    assert.deepEqual(check(page).diagrams, [], page);
  }
  assert.equal(check(`<!-- one line -->\n${fence(body)}`).diagrams.length, 1);
});

each(
  'shown-as-text',
  [
    fence('graph TB\na --> b', '', 'text'), fence(`${neutral}\nflowchart LR\na --> b`, '', ''), fence('sequenceDiagram\na->>b: x', '', 'text'),
    `~~~~markdown\n~~~~\n\n${fence('stateDiagram-v2\na --> b', '', 'text')}`,
  ],
  [
    graph('a -->|sends| b'), fence('graph of the week', '', 'text'), fence('ls -la', '', ''), fence('graph TB\na --> b', '', 'js'),
    `~~~~markdown\n${fence('graph TB\na --> b', '', 'text')}~~~~\n`,
  ],
);

test('a fence that is never closed is named as such', { skip }, () => {
  assert.deepEqual(codes('```mermaid\ngraph TB\na -->|sends| b\n'), ['unclosed-fence']);
});

test('a fence inside another fence is not a diagram', { skip }, () => {
  const inner = fence('graph TB\na --> b', '');
  for (const page of [`~~~markdown\n${inner}~~~\n`, `\`\`\`\`markdown\n${inner}\`\`\`\`\n`]) {
    assert.deepEqual(check(page).diagrams, [], page);
  }
});

test('problems carry the line of the page, with CRLF and a BOM', { skip }, () => {
  const page = `\ufeff# Title\n\nText.\n\n${graph('a -->|sends| b\nb --> c')}`.replaceAll('\n', '\r\n');
  const { diagrams, problems } = check(page);
  assert.equal(diagrams[0].line, 5);
  assert.deepEqual(problems.map((item) => [item.code, item.line]), [['unlabelled-line', 8]]);
});

test('host rules need --host', { skip }, () => {
  const page = fence('flowchart LR\na ---->|sends| b');
  assert.deepEqual(codes(page), []);
  assert.deepEqual(codes(page, '--host', 'github'), []);
  assert.ok(has('host-syntax', page, '--host', 'azure-devops'));
});

each(
  'host-syntax',
  [fence('A -> B', 'Caption.', 'plantuml'), '::: mermaid\ngraph TB\na -->|sends| b\n:::\n\nCaption.\n'],
  [graph('a -->|sends| b'), picture('![A shop](shop.svg)')],
  ['--host', 'github'],
);

test('azure-devops syntax', { skip }, () => {
  const rejected = [
    fence('A -> B', 'Caption.', 'plantuml'),
    fence('flowchart LR\na -->|sends| b'),
    fence('mindmap\n  root'),
    graph('a ---->|sends| b'),
    graph('a -..->|sends| b'),
    graph('a -- sends ---> b'),
    graph('subgraph s\nb\nend\na -->|sends| s'),
    graph('subgraph s\nb\nend\ns -->|sends| a'),
    graph('a["<b>Bold</b>"] -->|sends| b'),
    graph('a["fa:fa-user Person"] -->|sends| b'),
    picture('![A shop](shop.svg)'),
  ];
  for (const page of rejected) assert.ok(has('host-syntax', page, '--host', 'azure-devops'), page);
  const accepted = [
    graph('a["one<br>two<br/>three"] <-->|sends| b\nb -.->|sends| a\na ==>|sends| b\nb ---|sends| a'),
    '::: mermaid\ngraph TB\na -->|sends| b\n:::\n\nCaption.\n',
    fence('sequenceDiagram\nA-->>B: reply'),
    fence('stateDiagram-v2\nstate c <<choice>>\nIdle --> c : check'),
    picture('![A shop](shop.png)'),
  ];
  for (const page of accepted) assert.ok(!has('host-syntax', page, '--host', 'azure-devops'), page);
});

test('a bare .mmd file is one diagram and needs no caption', { skip }, () => {
  const { status, stdout } = run([write(`${neutral}\ngraph TB\n  a --> b\n  a:::hot\n`, 'mmd'), '--json']);
  const [page] = JSON.parse(stdout).pages;
  assert.equal(status, 1);
  assert.deepEqual(page.diagrams.map((diagram) => diagram.line), [1]);
  assert.deepEqual(page.problems.map((item) => [item.code, item.line]), [['unlabelled-line', 3]]);
});

test('stdin and non-ASCII labels survive a cp1252 console', { skip }, () => {
  const env = { ...process.env, PYTHONIOENCODING: 'cp1252', PYTHONUTF8: '0' };
  const { status, stdout } = run(['-'], { input: graph('a["Zürich → Łódź"] --> b'), env });
  assert.equal(status, 1);
  assert.match(stdout, /^-:3: error unlabelled-line: "a --> b"/);
  const vague = run(['-'], { input: graph('Zürich -->|uses| Łódź'), env });
  assert.match(vague.stdout, /"Zürich --> Łódź"/);
});

test('exit codes and the text summary', { skip }, () => {
  const good = write(graph('a -->|sends| b'));
  const warned = write(graph('a -->|uses| b'));
  const bad = write(graph('a --> b'));
  assert.equal(run([good]).status, 0);
  const warning = run([warned]);
  assert.equal(warning.status, 0);
  assert.ok(warning.stdout.includes(`${warned}: 1 diagram, 0 errors, 1 warning`));
  const both = run([good, bad]);
  assert.equal(both.status, 1);
  assert.ok(both.stdout.includes(`${bad}:3: error unlabelled-line: "a --> b" says nothing about what it is for`));
  assert.equal(run([]).status, 2);
  assert.equal(run([good, '--host', 'elsewhere']).status, 2);
  assert.equal(run([join(folder, 'missing.md')]).status, 2);
  assert.equal(run([write(Buffer.from([0xff, 0xfe, 0x00]))]).status, 2);
});

test('--render without mmdc warns once per page', { skip }, () => {
  const page = write(`${graph('a -->|sends| b', 'D1. Sending.')}\n${graph('a -->|sends| b', 'D2. Sending.')}`);
  const env = Object.fromEntries(Object.entries(process.env).filter(([name]) => name.toUpperCase() !== 'PATH'));
  const where = spawnSync(python, ['-c', 'import sys; print(sys.executable)'], { encoding: 'utf8' }).stdout.trim();
  const result = spawnSync(where, [script, page, '--json', '--render', join(folder, 'none')], {
    encoding: 'utf8',
    env: { ...env, PATH: '' },
  });
  assert.equal(result.status, 0, result.stderr);
  assert.deepEqual(JSON.parse(result.stdout).pages[0].problems.map((item) => item.code), ['not-rendered']);
});

test('--render draws good diagrams and reports broken ones', {
  skip: skip || (hasMmdc ? false : 'mmdc is not installed'),
}, () => {
  const page = write(`${graph('a -->|sends| b')}\n${graph('a[unclosed -->|sends| b')}`);
  const out = join(folder, 'images & more');
  const { status, stdout, stderr } = run([page, '--json', '--render', out]);
  assert.equal(status, 1, stderr);
  const [result] = JSON.parse(stdout).pages;
  const [good, broken] = result.diagrams;
  assert.ok(existsSync(good.image) && statSync(good.image).size > 0);
  assert.equal(broken.image, null);
  const failures = result.problems.filter((item) => item.code === 'does-not-render');
  assert.equal(failures.length, 1, 'the source explains the failure, so the renderer does not repeat it');
  assert.ok(failures[0].line > broken.line);
  assert.match(failures[0].message, /never closed/);
});
