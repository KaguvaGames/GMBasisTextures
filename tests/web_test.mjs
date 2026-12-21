// The web part without a browser: reads files, runs the three WebAssembly modules, and compares with the other platforms' pixels.
//   node tests/web_test.mjs
import fs from 'node:fs'; import crypto from 'node:crypto'; import path from 'node:path'; import { fileURLToPath } from 'node:url'; import vm from 'node:vm';
const root = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', 'source', 'GMBasisTextures_gml');
const data = path.join(root, 'datafiles');
globalThis.document = { currentScript: { src: 'http://x/html5game/a.js?b' }, getElementById: () => null };
globalThis.fetch = async (url) => { const f = path.join(data, decodeURIComponent(url.replace('http://x/html5game/', ''))); return fs.existsSync(f) ? { ok: true, arrayBuffer: async () => { const b = fs.readFileSync(f); return b.buffer.slice(b.byteOffset, b.byteOffset + b.length); } } : { ok: false, status: 404 }; };
globalThis.Worker = undefined; // without workers: the way for old browsers
vm.runInThisContext(fs.readFileSync(path.join(root, 'extensions/GMBasisTexturesWeb/GMBasisTexturesWeb.js'), 'utf8'));
const W = vm.runInThisContext('GMBasisTexturesWeb');
let good = 0, bad = 0;
const ok = (x, what) => { x ? good++ : (bad++, console.log('FAILED', what)); };
const read = (f) => { const b = fs.readFileSync(path.join(data, f)); return b.buffer.slice(b.byteOffset, b.byteOffset + b.length); };
const run = async (buffer, format, first = 0, count = 1, layer = 0) => {
    const id = W.start(buffer, buffer.byteLength, format, first, count, layer, true);
    while (W.state(id) === 1) await new Promise((r) => setTimeout(r, 1));
    const out = { state: W.state(id), code: W.code(id), message: W.message(id), bytes: W.value(id, 'bytes'), width: W.value(id, 'width'), height: W.value(id, 'height'), time: W.value(id, 'time') };
    if (out.state === 2) { out.data = new ArrayBuffer(out.bytes); W.copy(id, out.data); }
    W.drop(id);
    return out;
};
const md5 = (b) => crypto.createHash('md5').update(Buffer.from(b)).digest('hex');
for (const [f, level, sum] of [['basis_demo/hills.ktx2', 0, '68a4bf53af6ffa62dd37fcf1ea014f21'], ['basis_demo/game_uastc.ktx2', 0, 'ca1682c165ac223da177be6650ae0bd0'], ['basis_demo/bricks.ktx2', 0, 'fea8ddd797ea0d369784965b61749455'],
    ['basis_demo/bricks.ktx2', 3, '8385cf832532b59251818eb4a66f075e'], ['basis_test/odd.ktx2', 0, '3ca640f439ad1a5a9e5ffe0185a9d5e9']]) {
    const r = await run(read(f), 0, level);
    ok(r.state === 2 && md5(r.data) === sum, `${f} ${level}: ${r.message} ${r.data && md5(r.data)}`);
}
for (const f of ['game', 'game_uastc', 'hills', 'bricks']) for (let format = f.startsWith('game') ? 2 : 1; format < 6; format++) { const r = await run(read(`basis_demo/${f}.ktx2`), format, 0, 0); ok(r.state === 2 && r.bytes > 0, `${f} as ${format}: ${r.message}`); }
{ const b = read('basis_demo/big.ktx2'); for (const f of [3, 5]) { const r = await run(b, f); console.log(`big.ktx2 as ${f}: ${r.time.toFixed(1)} ms`); } }
const info = JSON.parse(W.inspect(read('basis_demo/game.ktx2'), read('basis_demo/game.ktx2').byteLength));
ok(info.width === 480 && info.alpha === true && info.srgb === true && JSON.parse(info.layout).sprites.length === 6, JSON.stringify(info));
for (const f of ['xuastc.ktx2', 'xubc7.ktx2', 'astc.ktx2', 'hdr.ktx2', 'cube.ktx2', 'old.basis']) { const b = read('basis_test/' + f), r = JSON.parse(W.inspect(b, b.byteLength)); ok(r.code < 0 && r.message.length > 10, `${f} ${JSON.stringify(r)}`); }
{ const b = read('basis_test/array.ktx2'), r = JSON.parse(W.inspect(b, b.byteLength)); ok(r.code === 0 && r.layers === 2, JSON.stringify(r)); ok((await run(b, 0, 0, 1, 1)).state === 2, 'the second picture'); ok((await run(b, 0, 0, 1, 2)).state === 3, 'a third picture'); }
// damaged files: an answer each time, and the module goes on working
let seed = 7, refused = 0; const random = (n) => (seed = seed * 16807 % 2147483647) % n;
for (let i = 0; i < 600; i++) {
    let b = new Uint8Array(read(['basis_demo/bricks.ktx2', 'basis_test/odd.ktx2', 'basis_demo/game.ktx2'][i % 3])).slice();
    if (i % 2) b = b.slice(0, random(b.length)); else for (let k = 0; k <= i % 4; k++) b[random(i % 4 ? Math.min(b.length, 400) : b.length)] = random(256);
    const r = b.length ? JSON.parse(W.inspect(b.buffer, b.length)) : { code: -7 };
    if (r.code < 0) { refused++; continue; }
    const t = await run(b.buffer, [0, 3, 5][i % 3]);
    ok(t.state === 2 || (t.code < 0 && t.message), `damaged ${i}: ${JSON.stringify(t)}`);
    if (t.state === 3) refused++;
}
const again = await run(read('basis_test/odd.ktx2'), 0); ok(again.state === 2 && md5(again.data) === '3ca640f439ad1a5a9e5ffe0185a9d5e9', 'after all that');
console.log(`${good} good, ${bad} bad, ${refused} damaged files refused`);
process.exit(bad ? 1 : 0);
