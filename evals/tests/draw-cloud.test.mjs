import { after, describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { execFile, spawnSync } from 'node:child_process';
import { copyFileSync, existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const diagrams = resolve(here, '../../skills/diagrams');
const script = join(diagrams, 'scripts/draw_cloud.py');
const python = ['python3', 'python'].find((command) => {
  const probe = spawnSync(command, ['-c', 'import sys; sys.exit(sys.version_info < (3, 9))']);
  return probe.status === 0;
});
const suite = { skip: python ? false : 'Python 3.9 or later is not installed', concurrency: 4 };

// Every download goes to a closed port, so no test depends on the network.
const env = Object.fromEntries(Object.entries(process.env).filter(([name]) => !/_proxy$/i.test(name)));
Object.assign(env, { http_proxy: 'http://127.0.0.1:9', https_proxy: 'http://127.0.0.1:9' });

const folder = mkdtempSync(join(tmpdir(), 'draw-cloud-'));
after(() => rmSync(folder, { recursive: true, force: true }));

const start = (file, args) => new Promise((done) => {
  execFile(python, [file, ...args], { env }, (error, stdout, stderr) => done({ status: error ? error.code : 0, said: stdout + stderr }));
});
const run = (...args) => start(script, args);

let specs = 0;
function save(spec) {
  const path = join(folder, `spec-${++specs}.json`);
  writeFileSync(path, typeof spec === 'string' ? spec : JSON.stringify(spec));
  return path;
}

async function draw(spec, ...options) {
  const path = save(spec);
  const picture = path.replace(/json$/, 'svg');
  const result = await run(path, ...options);
  return { ...result, path, picture, svg: existsSync(picture) ? readFileSync(picture, 'utf8') : '' };
}

const box = (id, at, more = {}) => ({ id, at, label: id, ...more });
const arrow = (from, to, more = {}) => ({ from, to, label: 'HTTPS', ...more });
const network = box('network', [0, 0, 20, 6]);
const shop = { title: 'A shop', boxes: [network, box('site', [1, 2, 4, 2]), box('api', [12, 2, 4, 2])], arrows: [arrow('site', 'api')] };
const withBoxes = (...boxes) => ({ title: 'A shop', boxes, arrows: [] });
// A network just large enough for two boxes with a gap between them.
const tight = (gap, more = {}) => withBoxes(
  box('network', [0, 0, 8.5 + gap, 2.25], more), box('site', [0.25, 1, 4, 1]), box('api', [4.25 + gap, 1, 4, 1]));

// Git may check files out with Windows line ends.
const read = (path) => readFileSync(path, 'utf8').replaceAll('\r\n', '\n');
const page = read(join(diagrams, 'references/cloud.md'));
const example = page.match(/```json\n([\s\S]*?)```/)[1];

describe('draw_cloud.py', suite, () => {
  it("the reference page's picture matches the spec on it", async () => {
    const { status, said } = await run(save(example), '--check', '--out', join(diagrams, 'references/cloud.svg'));
    assert.equal(status, 0, `${said}Save the page's spec and draw it again with --out skills/diagrams/references/cloud.svg.`);
    assert.equal(page.match(/!\[([^\]]*)\]\(cloud\.svg\)/)[1], JSON.parse(example).title);
  });

  it('the inside works: ways, icons and PNG files', async () => {
    const { status, said } = await start(join(here, 'test_draw_cloud.py'), []);
    assert.equal(status, 0, said);
  });

  it('a picture stands alone and says what it shows', async () => {
    const { status, said, svg } = await draw(shop);
    assert.equal(status, 0, said);
    assert.match(svg, /role="img" aria-labelledby="title"/);
    assert.match(svg, /<title id="title">A shop<\/title>/);
    assert.doesNotMatch(svg.replace('xmlns="http://www.w3.org/2000/svg"', ''), /https?:|<script|\son\w+=/);
  });

  it('text that looks like markup is shown as text', async () => {
    const { svg } = await draw(withBoxes(box('a', [0, 0, 8, 2], { label: '<b>R&D</b>', note: null, items: [2024] })));
    assert.match(svg, />&lt;b&gt;R&amp;D&lt;\/b&gt;</);
    assert.doesNotMatch(svg, /<b>|None/);
  });

  it('the key explains the marks that the picture uses, and no others', async () => {
    for (const [spec, expected] of [
      [shop, []],
      [withBoxes(box('a', [0, 0, 4, 2], { ours: true })), ['>ours<']],
      [withBoxes(box('a', [0, 0, 4, 2], { new: true })), ['>new<']],
      [{ ...shop, arrows: [arrow('site', 'api', { undecided: true })] }, ['>not decided yet<']],
    ]) {
      const { svg } = await draw(spec);
      assert.deepEqual(['>ours<', '>new<', '>not decided yet<'].filter((words) => svg.includes(words)), expected);
      const [, left, , width] = svg.match(/viewBox="([\d.]+) ([\d.]+) ([\d.]+)/);
      for (const [, x] of svg.matchAll(/<text x="([\d.]+)"[^>]*>not decided yet</g))
        assert.ok(Number(x) + 90 < Number(left) + Number(width), 'the key is cut off');
    }
  });

  const problems = {
    'two boxes overlap': [withBoxes(box('a', [0, 0, 4, 2]), box('b', [3, 1, 4, 2])), /a and b overlap or touch/],
    'two boxes touch': [withBoxes(box('a', [0, 0, 4, 2]), box('b', [4, 0, 4, 2])), /a and b overlap or touch/],
    'a word is too wide': [withBoxes(box('a', [0, 0, 2, 2], { label: 'Authentication' })), /"Authentication" is wider than its box/],
    'a box is too low': [withBoxes(box('a', [0, 0, 4, 1], { note: 'takes and stores orders' })), /a: the text needs a height of 1.5 units, and the box has 1/],
    'a name is covered': [withBoxes(network, box('a', [0.5, 0.5, 4, 2])), /a covers the name of network: start it 1 unit below its top/],
    'a border is touched': [withBoxes(network, box('a', [0, 2, 4, 2])), /a touches the border of network/],
    'the picture is too wide': [withBoxes(box('a', [0, 0, 4, 2]), box('b', [22, 0, 4, 2])), /26 units wide, and a page can show 24/],
    'there are too many boxes': [
      withBoxes(...Array.from({ length: 16 }, (_, n) => box(`b${n}`, [(n % 4) * 5, Math.floor(n / 4) * 3, 4, 2]))), /16 boxes are too many/],
    'a key is unknown': [withBoxes(box('a', [0, 0, 4, 2], { colour: 'red' })), /a: "colour" is not a key it can have, only id, at/],
    'a mark is not a yes or no': [withBoxes(box('a', [0, 0, 4, 2], { ours: 'false' })), /a: "ours" is either true or false/],
    'items would be lost': [withBoxes({ ...network, items: ['API'] }, box('a', [1, 2, 4, 2])), /network has other boxes inside, so make its items boxes too/],
    'an arrow has no label': [{ ...shop, arrows: [{ from: 'site', to: 'api' }] }, /from site to api doesn't say what crosses it/],
    'an arrow joins a box to the one around it': [{ ...shop, arrows: [arrow('site', 'network')] }, /joins a box to the one around it/],
    'the title is missing': [{ ...shop, title: '' }, /"title" is missing/],
    'a label is a sentence': [
      { ...shop, arrows: [arrow('site', 'api', { label: 'uploads the readings of every sensor in the field, each one with its own identity' })] },
      /the label of the arrow from site to api is too long: say what crosses it in a few words/],
    // The wall leaves no way inside the network, and a way around it outside would be untrue.
    'an arrow would have to leave the network': [
      { ...shop, boxes: [...shop.boxes, box('wall', [7, 0.25, 3, 5.5])] },
      /from site to api finds no way inside network, which it can't leave: move what is between the two/],
    'a label has no room': [
      { ...tight(1.25, { note: 'a note that fills the top' }), arrows: [arrow('site', 'api', { label: 'uploads readings' })] },
      /from site to api has no room for its label: leave about 3 units free between the two/],
    'another arrow takes the only room': [
      { ...tight(4), arrows: ['reads', 'answers', 'asks again'].map((label) => arrow('site', 'api', { label })) },
      /finds no place, because of the arrow from site to api: make their boxes larger or move them/],
  };
  for (const [name, [spec, message]] of Object.entries(problems))
    it(`it draws nothing and says what to change when ${name}`, async () => {
      const { status, said, svg } = await draw(spec);
      assert.equal(status, 1, said);
      assert.match(said, message);
      assert.equal(svg, '');
    });

  it('an arrow that has to make a detour is drawn, with advice', async () => {
    const { status, said, svg } = await draw({ ...tight(1.25), arrows: [arrow('site', 'api', { label: 'uploads every reading' })] });
    assert.equal(status, 0, said);
    assert.match(said, /warning: the arrow from site to api takes a detour.*leave about 4 units free between the two/);
    assert.match(svg, />uploads every reading</);
  });

  it('a spec that makes no sense is refused without a stack trace', async () => {
    for (const spec of ['{', '[]', {}, withBoxes(), withBoxes({ id: 'a' }), withBoxes(box('a', [0, 0, 4, 2]), box('a', [5, 0, 4, 2])),
      withBoxes(box('a', [0, 0, 4, 2], { items: 'API' })), { ...shop, arrows: 5 }, { ...shop, arrows: [arrow(['site'], 'api')] },
      { ...shop, arrows: [arrow('site', 'nowhere')] }, { ...shop, arrows: ['site'] }]) {
      const { status, said } = await draw(spec);
      assert.equal(status, 2, said);
      assert.match(said, /^error: /);
      assert.doesNotMatch(said, /Traceback/);
    }
  });

  const icon = (inside = '<path d="M0 0h9v9z"/>', attributes = '') => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 9 9"${attributes}>${inside}</svg>`;
  function drawWithIcon(content, name = 'own.svg') {
    writeFileSync(join(folder, name), content);
    return draw(withBoxes(box('a', [0, 0, 5, 2], { icon: name })));
  }

  it('an icon of your own is kept inside the picture', async () => {
    const { status, said, svg } = await drawWithIcon(icon());
    assert.equal(status, 0, said);
    assert.doesNotMatch(said, /warning/);
    assert.match(svg, /<image data-icon="own\.svg" href="data:image\/svg\+xml;base64,/);
  });

  it('an icon that could run code or load something is left out', async () => {
    for (const [content, reason] of [
      [icon('<script>alert(1)</script>'), /holds a <script>/],
      [icon('<foreignObject/>'), /holds a <foreignobject>/],
      [icon('', ' onload="alert(1)"'), /runs code or loads another file/],
      [icon('<image href="https://example.com/a.png"/>'), /runs code or loads another file/],
      [`<!DOCTYPE svg [<!ENTITY a "b">]>${icon()}`, /declares a document type/],
      ['not a picture', /neither an SVG nor a PNG/],
    ]) {
      const { status, said, svg } = await drawWithIcon(content, 'unsafe.svg');
      assert.equal(status, 0, said);
      assert.match(said, reason);
      assert.doesNotMatch(svg, /<image/);
    }
  });

  it('an icon of your own is read again each time, and only from beside the spec', async () => {
    const { path, said } = await drawWithIcon(icon(), 'edited.svg');
    assert.doesNotMatch(said, /warning/);
    writeFileSync(join(folder, 'edited.svg'), icon('<path d="M9 9H0V0z"/>'));
    assert.equal((await run(path, '--check')).status, 1);
    for (const name of ['../own.svg', '//192.0.2.1/own.svg', 'C:/own.svg', '/own.svg']) {
      const elsewhere = await draw(withBoxes(box('a', [0, 0, 5, 2], { icon: name })));
      assert.equal(elsewhere.status, 0, elsewhere.said);
      assert.match(elsewhere.said, /drawn without the icon .*an icon of your own lies beside the spec/, name);
    }
  });

  it('a missing network costs the icons and not the picture', async () => {
    const { status, said, svg } = await draw(withBoxes(box('a', [0, 0, 5, 2], { icon: 'azure:storage/Storage_Accounts' })));
    assert.equal(status, 0, said);
    assert.match(said, /warning: drawn without the icon azure:storage\/Storage_Accounts/);
    assert.match(svg, />a</);
    const search = await run('--find-icon', 'storage');
    assert.equal(search.status, 2);
    assert.match(search.said, /^error: the icon lists can't be read/);
  });

  it('drawing again keeps the icons the picture has, and changes nothing else', async () => {
    const path = save(example);
    copyFileSync(join(diagrams, 'references/cloud.svg'), path.replace(/json$/, 'svg'));
    const { status, said } = await run(path);
    assert.equal(status, 0, said);
    assert.doesNotMatch(said, /warning/);
    assert.equal(read(path.replace(/json$/, 'svg')), read(join(diagrams, 'references/cloud.svg')));
  });

  it('--check notices a changed spec and a missing icon, and writes nothing', async () => {
    const { path, picture, svg } = await draw(shop);
    assert.equal((await run(path, '--check')).status, 0);
    writeFileSync(path, JSON.stringify({ ...shop, arrows: [arrow('api', 'site')] }));
    const changed = await run(path, '--check');
    assert.equal(changed.status, 1);
    assert.match(changed.said, /is out of date, draw it again/);
    assert.equal(readFileSync(picture, 'utf8'), svg);
    const plain = await draw(withBoxes(box('a', [0, 0, 5, 2], { icon: 'azure:storage/Storage_Accounts' })));
    assert.equal((await run(plain.path, '--check')).status, 1);
  });

  it('an icon in the picture that somebody swapped for a link is not kept', async () => {
    const path = save(example);
    const picture = path.replace(/json$/, 'svg');
    const link = 'http://192.0.2.1/spy.svg';
    writeFileSync(picture, read(join(diagrams, 'references/cloud.svg')).replace(/href="data:[^"]*"/, `href="${link}"`));
    assert.equal((await run(path, '--check')).status, 1);
    assert.equal((await run(path)).status, 0);
    assert.ok(!read(picture).includes(link));
  });

  it('--out may name a folder that is not there yet', async () => {
    const out = join(folder, 'new/folder/shop.svg');
    const { status, said } = await run(save(shop), '--out', out);
    assert.equal(status, 0, said);
    assert.ok(existsSync(out));
    const png = await run(save(shop), '--out', join(folder, 'shop.png'));
    assert.equal(png.status, 2);
    assert.match(png.said, /--out names the SVG file; --png writes a PNG beside it/);
    assert.ok(!existsSync(join(folder, 'shop.png')));
  });

  it('a PNG is drawn on request, kept up to date, and checked', async (context) => {
    const { status, said, path, picture } = await draw(shop, '--png');
    if (said.includes('install Chrome, Edge or rsvg-convert')) return context.skip('nothing here can draw a PNG');
    const png = picture.replace(/svg$/, 'png');
    assert.equal(status, 0, said);
    const before = readFileSync(png);
    assert.equal(before.subarray(1, 4).toString(), 'PNG');
    writeFileSync(path, JSON.stringify({ ...shop, arrows: [arrow('api', 'site')] }));
    assert.match((await run(path)).said, /drew .*\.png/);
    assert.notDeepEqual(readFileSync(png), before);
    assert.equal((await run(path, '--check')).status, 0);
    writeFileSync(png, before);
    const stale = await run(path, '--check');
    assert.equal(stale.status, 1);
    assert.match(stale.said, /\.png: is out of date, draw it again/);
  });
});
