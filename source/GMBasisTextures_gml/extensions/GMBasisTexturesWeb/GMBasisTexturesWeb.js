// GMBasisTextures, HTML5 only. The transcoder of Basis Universal runs as WebAssembly in a Web Worker (datafiles/basistextures);
// its result goes to the graphics card with compressedTexImage2D.
//
// GameMaker's web runner has no function for that. Its textures are image elements, which it uploads when they are first drawn,
// with gl.texImage2D(target, 0, RGBA, RGBA, UNSIGNED_BYTE, image). So a page is a small canvas that says it has the page's size
// and carries the compressed data, and the game's own WebGL context gets a texImage2D that uploads that data when it sees such
// a canvas. draw_texture_flush, lost textures and the runner's own bookkeeping work as for any other image.
//
// Sprites are made by the runner's sprite_add from an empty picture (never uploaded); then the texture entries of their frames
// are pointed at the page. The fields of an entry have short names in a finished game, but keep the order of the runner's
// source (Storage.js: x, y, w, h, XOffset, YOffset, CropWidth, CropHeight, ow, oh, tp).
var GMBasisTexturesWeb = (function () {
    'use strict';
    var RGBA = 0, BC1 = 1, BC3 = 2, BC7 = 3, ETC2 = 4, ASTC = 5;
    var KIND = ['astc', 'full', 'full', 'bc7', 'full', 'astc']; // which module makes a format
    var folder = 'html5game/';
    try { if (document.currentScript && document.currentScript.src) folder = document.currentScript.src.replace(/[^\/]*([?#].*)?$/, ''); } catch (e) { }
    var gl = null, formats = null, ext = {}, jobs = {}, last = 0, now = function () { return performance.now(); };

    // --- the game's WebGL context
    function context() {
        if (gl) return gl;
        var canvas = document.getElementById('canvas');
        gl = canvas && (canvas.getContext('webgl2') || canvas.getContext('webgl') || canvas.getContext('experimental-webgl'));
        if (!gl) return null;
        var texImage2D = gl.texImage2D, texParameteri = gl.texParameteri, generateMipmap = gl.generateMipmap;
        gl.texImage2D = function (target, level, inside, format, type, image) {
            if (arguments.length === 6 && image && image.gmbasis) { upload(texImage2D, target, image.gmbasis); return; }
            return texImage2D.apply(gl, arguments);
        };
        gl.generateMipmap = function (target) {
            var t = gl.getParameter(gl.TEXTURE_BINDING_2D);
            if (!t || !t.gmbasisLevels) generateMipmap.call(gl, target);
        };
        // A mipmap filter makes a texture without smaller levels black. And the runner looks at gpu_set_tex_mip_enable only when it
        // creates the texture and when its command list ends, long after the draw call: so a filtered texture always uses its levels
        gl.texParameteri = function (target, name, value) {
            if (name === 0x2801) {
                var t = gl.getParameter(gl.TEXTURE_BINDING_2D), n = t ? t.gmbasisLevels : 0;
                if (n === 1 && value >= 0x2700 && value <= 0x2703) value = value & 1 ? 0x2601 : 0x2600;
                if (n > 1 && value === 0x2601) value = 0x2703;
            }
            texParameteri.call(gl, target, name, value);
        };
        return gl;
    }

    function upload(texImage2D, target, page) {
        var texture = gl.getParameter(gl.TEXTURE_BINDING_2D), i, l;
        var full = page.levels.length === page.full;
        for (i = 0; i < (full ? page.levels.length : 1); i++) {
            l = page.levels[i];
            if (page.format === RGBA) texImage2D.call(gl, target, i, gl.RGBA, l.w, l.h, 0, gl.RGBA, gl.UNSIGNED_BYTE, l.data);
            else gl.compressedTexImage2D(target, i, page.inside, l.w, l.h, 0, l.data);
        }
        if (texture) texture.gmbasisLevels = full ? page.levels.length : 1;
    }

    function find() {
        if (formats !== null) return formats;
        if (!context()) return [];
        ext.astc = gl.getExtension('WEBGL_compressed_texture_astc') || gl.getExtension('WEBKIT_WEBGL_compressed_texture_astc');
        ext.bptc = gl.getExtension('EXT_texture_compression_bptc');
        ext.s3tc = gl.getExtension('WEBGL_compressed_texture_s3tc') || gl.getExtension('WEBKIT_WEBGL_compressed_texture_s3tc');
        ext.etc = gl.getExtension('WEBGL_compressed_texture_etc');
        formats = [];
        if (ext.astc) formats.push(ASTC);
        if (ext.bptc) formats.push(BC7);
        if (ext.s3tc) formats.push(BC3, BC1);
        if (ext.etc) formats.push(ETC2);
        formats.push(RGBA);
        return formats;
    }

    function inside(format, alpha) {
        switch (format) {
            case BC1: return 0x83F0;
            case BC3: return 0x83F3;
            case BC7: return 0x8E8C;
            case ETC2: return alpha ? 0x9278 : 0x9274;
            case ASTC: return 0x93B0; // 4 x 4
        }
        return 0;
    }

    // --- KTX2 files: what the header says. The transcoder checks the rest
    function inspect(b) {
        var fail = function (code, message) { return { code: code, message: message }; };
        var magic = [0xAB, 0x4B, 0x54, 0x58, 0x20, 0x32, 0x30, 0xBB, 0x0D, 0x0A, 0x1A, 0x0A], i;
        if (b.length < 80) return fail(-7, 'this is not a KTX2 file');
        for (i = 0; i < 12; i++) if (b[i] !== magic[i]) return fail(-7, b[0] === 0x73 && b[1] === 0x42 ? 'this is a .basis file: only .ktx2 files are supported' : 'this is not a KTX2 file');
        var v = new DataView(b.buffer, b.byteOffset, b.byteLength), u = function (at) { return v.getUint32(at, true); };
        var r = { code: 0, message: '', width: u(20), height: u(24), layers: Math.max(1, u(32)), levels: Math.max(1, u(40)), source: 0, block_width: 4, block_height: 4, alpha: false, srgb: false, layout: '' };
        if (!r.width || !r.height || r.width > 16384 || r.height > 16384) return fail(-5, "the picture's size is not between 1 and 16384 pixels");
        if (u(28) > 1 || u(36) !== 1) return fail(-5, '3D textures and cube maps are not supported');
        if (r.levels > 15 || (Math.max(r.width, r.height) >> (r.levels - 1)) === 0) return fail(-7, 'the file is damaged: it has more levels than its size allows');
        var dfd = u(48), n = u(52), kv = u(56), kn = u(60);
        if (n < 44 || dfd + n > b.length || kv + kn > b.length) return fail(-7, 'the file is damaged: it ends too early');
        var model = b[dfd + 12], samples = Math.floor((n - 28) / 16);
        if (model === 163) { r.source = 0; r.alpha = samples > 1; }
        else if (model === 166) { r.source = 1; var c = b[dfd + 31] & 15; r.alpha = c === 3 || c === 5; }
        else return fail(-5, 'on HTML5 only files made with the formats etc1s and uastc can be loaded');
        r.srgb = b[dfd + 14] === 2;
        for (i = kv; i + 4 <= kv + kn;) {
            var size = u(i), at = i + 4, end = at + size;
            if (end > kv + kn) return fail(-7, 'the file is damaged: it ends too early');
            var z = b.indexOf(0, at);
            if (z >= 0 && z < end && text(b.subarray(at, z)) === 'GMBasisTextures') { var e = end; while (e > z + 1 && b[e - 1] === 0) e--; r.layout = text(b.subarray(z + 1, e)); }
            i = end + (4 - size % 4) % 4;
        }
        return r;
    }
    function text(b) { return new TextDecoder('utf-8').decode(b); }

    // --- transcoding. This function is the whole program of the worker too: it may not use anything from outside
    function engine() {
        var modules = {};
        function start(kind, binary) {
            if (modules[kind]) return modules[kind];
            var E, nothing = function () { return 52; }, imports = {};
            return modules[kind] = WebAssembly.compile(binary).then(function (m) {
                WebAssembly.Module.imports(m).forEach(function (i) { (imports[i.module] = imports[i.module] || {})[i.name] = nothing; });
                return WebAssembly.instantiate(m, imports);
            }).then(function (instance) { E = instance.exports; if (E._initialize) E._initialize(); return E; });
        }
        function run(E, d) {
            var begin = performance.now(), n = d.data.byteLength, p = E.malloc(n), q = 0;
            function fail(code, message) { if (p) E.free(p); if (q) E.free(q); return { id: d.id, code: code, message: message }; }
            function words(at) { var b = new Uint8Array(E.memory.buffer), e = at; while (b[e]) e++; return new TextDecoder('utf-8').decode(b.subarray(at, e)); }
            if (!p) return fail(-3, 'not enough memory');
            new Uint8Array(E.memory.buffer).set(new Uint8Array(d.data), p);
            var bytes = E.gmb_inspect(p, n) ? E.gmb_layout(d.format, d.first, d.count, d.layer) : 0;
            if (!bytes) return fail(E.gmb_code(), words(E.gmb_error()));
            var l = Array.prototype.slice.call(new Int32Array(E.memory.buffer, E.gmb_numbers(), 8));
            q = E.malloc(bytes);
            if (!q) return fail(-3, 'not enough memory');
            if (!E.gmb_transcode(p, n, d.format, d.first, d.count, d.layer, q, bytes)) return fail(E.gmb_code(), words(E.gmb_error()));
            var out = new Uint8Array(E.memory.buffer, q, bytes).slice().buffer;
            E.free(p); E.free(q);
            return { id: d.id, code: 0, message: '', layout: l, data: out, time: performance.now() - begin };
        }
        return { start: start, run: run };
    }
    function worker(engine) {
        var e = engine();
        onmessage = function (event) {
            var d = event.data;
            e.start(d.kind, d.binary).then(function (E) { var r = e.run(E, d); postMessage(r, r.data ? [r.data] : []); })
                .catch(function (x) { postMessage({ id: d.id, code: -5, message: 'the transcoder did not start: ' + x }); });
        };
    }
    var helper = null, alone = null, sent = {}, binaries = {};

    function broken() { // no workers here, or not from a blob: the game's own thread does it
        if (alone) return;
        alone = engine();
        if (helper) helper.terminate();
        helper = null;
        for (var id in jobs) if (jobs[id].state === 'working') work(jobs[id]);
    }
    function binary(kind) {
        if (!binaries[kind]) {
            binaries[kind] = fetch(folder + 'basistextures/basis_' + kind + '.wasm').then(function (r) {
                if (!r.ok) throw new Error('basistextures/basis_' + kind + '.wasm is missing in the Included Files (' + r.status + ')');
                return r.arrayBuffer();
            });
            binaries[kind].catch(function () { binaries[kind] = null; });
        }
        return binaries[kind];
    }
    function work(job) {
        job.state = 'working';
        binary(job.kind).then(function (code) {
            if (job.state !== 'working') return;
            var d = { id: job.id, kind: job.kind, format: job.format, first: job.first, count: job.count, layer: job.layer, data: job.data };
            if (!alone && !helper) {
                try {
                    helper = new Worker(URL.createObjectURL(new Blob(['"use strict";(' + worker + ')(' + engine + ');'], { type: 'text/javascript' })));
                    helper.onmessage = function (event) { done(event.data); };
                    helper.onerror = function (event) { if (event.preventDefault) event.preventDefault(); broken(); };
                } catch (e) { broken(); return; }
            }
            if (alone) { alone.start(job.kind, code).then(function (E) { done(alone.run(E, d)); }).catch(function (x) { done({ id: job.id, code: -5, message: 'the transcoder did not start: ' + x }); }); return; }
            if (!sent[job.kind]) { sent[job.kind] = true; d.binary = code; }
            helper.postMessage(d);
        }, function (x) { done({ id: job.id, code: -5, message: String(x && x.message || x) }); });
    }
    function done(r) {
        var job = jobs[r.id];
        if (!job || job.state !== 'working') return;
        job.data = null;
        if (r.code !== 0) { job.state = 'failed'; job.code = r.code; job.message = r.message; return; }
        var l = r.layout, w = l[0], h = l[1], at = 0, levels = [];
        for (var i = 0; i < l[4]; i++) {
            var a = Math.max(1, w >> i), b = Math.max(1, h >> i), n = Math.ceil(a / l[5]) * Math.ceil(b / l[6]) * l[7];
            // on Windows the card wants whole blocks for the largest level
            levels.push({ w: i ? a : l[2], h: i ? b : l[3], data: new Uint8Array(r.data, at, n) });
            at += n;
        }
        job.result = r.data;
        job.levels = levels;
        job.width = l[2]; job.height = l[3]; job.bytes = r.data.byteLength; job.time = r.time;
        job.state = 'done';
    }

    // --- sprites
    function entry(handle) {
        if (!handle || typeof handle !== 'object') return null;
        for (var key in handle) {
            var value = handle[key];
            if (!value || typeof value !== 'object') continue;
            var keys = Object.keys(value);
            if (keys.length > 11 && keys.slice(0, 11).every(function (k) { return typeof value[k] === 'number'; })) {
                var texture = keys.filter(function (k) { return value[k] && typeof value[k] === 'object' && (value[k] instanceof HTMLElement || value[k].gmbasisEmpty); })[0];
                if (texture) return { e: value, k: keys, texture: texture };
            }
        }
        return null;
    }
    function free(page) {
        var names = Object.getOwnPropertyNames(page), i, j;
        for (i = 0; i < names.length; i++) {
            var value = page[names[i]];
            if (!value || typeof value !== 'object') continue;
            var inner = Object.getOwnPropertyNames(value);
            for (j = 0; j < inner.length; j++) if (value[inner[j]] instanceof WebGLTexture) {
                gl.deleteTexture(value[inner[j]]);
                page[names[i]] = null; // the runner would make it again, but nothing uses the page any more
                break;
            }
        }
        page.gmbasis = null;
    }

    return {
        formats: function () { return find().join(','); },
        inspect: function (buffer, size) { return JSON.stringify(inspect(new Uint8Array(buffer, 0, size))); },
        fetch: function (name) {
            var job = jobs[++last] = { id: last, state: 'working', code: 0, message: '', time: 0 };
            fetch(/^(https?:|blob:|data:)/.test(name) ? name : folder + name.split('/').map(encodeURIComponent).join('/')).then(function (r) {
                if (!r.ok) throw new Error('not found (' + r.status + ')');
                return r.arrayBuffer();
            }).then(function (b) { if (job.state === 'working') { job.result = b; job.bytes = b.byteLength; job.state = 'done'; } })
                .catch(function (x) { job.state = 'failed'; job.code = -6; job.message = name + ': ' + (x && x.message || x); });
            return last;
        },
        start: function (buffer, size, format, first, count, layer, alpha) {
            var job = jobs[++last] = { id: last, state: 'working', code: 0, message: '', format: format, kind: KIND[format], first: first, count: count, layer: layer, alpha: alpha, time: 0 };
            job.data = new Uint8Array(buffer, 0, size).slice().buffer;
            work(job);
            return last;
        },
        // Loads the module ahead of the first picture
        prepare: function (format) { binary(KIND[format]).catch(function () { }); },
        state: function (id) { var j = jobs[id]; return !j ? -1 : j.state === 'done' ? 2 : j.state === 'failed' ? 3 : 1; },
        code: function (id) { return jobs[id] ? jobs[id].code : -1; },
        message: function (id) { return jobs[id] ? jobs[id].message : 'no such job'; },
        value: function (id, what) { var j = jobs[id]; return j && typeof j[what] === 'number' ? j[what] : 0; },
        copy: function (id, buffer) {
            var j = jobs[id];
            if (!j || !j.result || buffer.byteLength < j.result.byteLength) return 0;
            new Uint8Array(buffer).set(new Uint8Array(j.result));
            return 1;
        },
        drop: function (id) { var j = jobs[id]; if (j) { j.state = 'gone'; if (j.page) free(j.page); delete jobs[id]; } },
        page: function (id) {
            var j = jobs[id];
            if (!j || j.state !== 'done' || !context()) return 0;
            var page = document.createElement('canvas'), side = Math.max(j.width, j.height);
            page.width = page.height = 1;
            // WebGL 1 uses smaller levels only when both sides are powers of two and all levels down to 1 x 1 are there
            var full = (j.width & (j.width - 1)) || (j.height & (j.height - 1)) ? 0 : Math.floor(Math.log(side) / Math.LN2 + 1e-9) + 1;
            Object.defineProperty(page, 'width', { value: j.width });
            Object.defineProperty(page, 'height', { value: j.height });
            Object.defineProperty(page, 'complete', { value: true });
            Object.defineProperty(page, 'gmbasis', { value: { format: j.format, inside: inside(j.format, j.alpha), levels: j.levels, full: full }, writable: true });
            j.page = page;
            j.result = null;
            return 1;
        },
        empty: function (width, height) {
            return 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent('<svg xmlns="http://www.w3.org/2000/svg" width="' + width + '" height="' + height + '"/>');
        },
        // 1 = done, 0 = this runner keeps its textures in another way
        point: function (handle, id, strip_x, x, y, w, h, cut_x, cut_y, width, height) {
            var j = jobs[id], t = entry(handle);
            if (!j || !j.page || !t) return 0;
            var k = t.k, e = t.e, i, values = [x, y, w, h, cut_x, cut_y, w, h, width, height];
            // The empty picture filled the frame: that proves which field is which
            if (!e.gmbasisKnown && (e[k[0]] !== strip_x || e[k[1]] !== 0 || e[k[2]] !== width || e[k[3]] !== height || e[k[4]] !== 0 || e[k[5]] !== 0 || e[k[6]] !== width || e[k[7]] !== height || e[k[8]] !== width || e[k[9]] !== height)) return 0;
            for (i = 0; i < 10; i++) e[k[i]] = values[i];
            e[t.texture] = j.page;
            Object.defineProperty(e, 'gmbasisKnown', { value: true, configurable: true });
            return 1;
        },
        detach: function (handle) {
            var t = entry(handle);
            if (!t) return 0;
            t.e[t.texture] = { width: 1, height: 1, complete: true, gmbasisEmpty: true };
            return 1;
        },
        // Lets a frame show exactly what another one shows: sprite_duplicate draws its copy anew, which changes half transparent pixels a little
        share: function (from, to) {
            var a = entry(from), b = entry(to);
            if (!a || !b) return 0;
            for (var i = 0; i < 11; i++) b.e[b.k[i]] = a.e[a.k[i]];
            b.e[b.texture] = a.e[a.texture];
            return 1;
        }
    };
})();

function __basis_web_formats() { return GMBasisTexturesWeb.formats(); }
function __basis_web_inspect(buffer, size) { return GMBasisTexturesWeb.inspect(buffer, size); }
function __basis_web_fetch(name) { return GMBasisTexturesWeb.fetch(name); }
function __basis_web_start(buffer, size, format, first, count, layer, alpha) { return GMBasisTexturesWeb.start(buffer, size, format, first, count, layer, alpha); }
function __basis_web_prepare(format) { GMBasisTexturesWeb.prepare(format); return 0; }
function __basis_web_state(id) { return GMBasisTexturesWeb.state(id); }
function __basis_web_code(id) { return GMBasisTexturesWeb.code(id); }
function __basis_web_message(id) { return GMBasisTexturesWeb.message(id); }
function __basis_web_value(id, what) { return GMBasisTexturesWeb.value(id, what); }
function __basis_web_copy(id, buffer) { return GMBasisTexturesWeb.copy(id, buffer); }
function __basis_web_drop(id) { GMBasisTexturesWeb.drop(id); return 0; }
function __basis_web_page(id) { return GMBasisTexturesWeb.page(id); }
function __basis_web_empty(width, height) { return GMBasisTexturesWeb.empty(width, height); }
function __basis_web_point(handle, id, strip_x, x, y, w, h, cut_x, cut_y, width, height) { return GMBasisTexturesWeb.point(handle, id, strip_x, x, y, w, h, cut_x, cut_y, width, height); }
function __basis_web_detach(handle) { return GMBasisTexturesWeb.detach(handle); }
function __basis_web_share(from, to) { return GMBasisTexturesWeb.share(from, to); }
