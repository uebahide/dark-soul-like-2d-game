#!/usr/bin/env python3
"""ブラウザ版のデータ（index.pck）を、置き場所の上限（1ファイル 32MB）をこえないように分ける。
使い方： python3 tools/web/split_pack.py <index.pck> <出力フォルダ> [1つの大きさ(MB)。なければ 24]
pack-<中身のしるし>.wasm をいくつか作り、index.html に「読みこむときに全部つないでゲームへ渡す」しくみを入れる。
名前に中身のしるし（sha256 の頭10字）を入れるのは、ブラウザ版を入れかえる途中で、新しい部品と古い部品が
まざって開けなくなるのを防ぐため（2026-12-31 に起きた）。中身が同じ部品は同じ名前なので、送り直さなくてよい。
送る順：新しい名前の部品を先に送る（古い index.html は古い部品を読むので、こわれない）→ 最後に index.html を送り、
いらなくなった古い部品を消す。
1つにおさまるときは、今までどおり pack.wasm だけ。何度実行してもよい。"""
import hashlib, re, sys, pathlib

pck = pathlib.Path(sys.argv[1]).read_bytes()
out = pathlib.Path(sys.argv[2])
chunk = int(float(sys.argv[3]) * 1024 * 1024) if len(sys.argv) > 3 else 24 * 1024 * 1024
parts = [pck[i:i + chunk] for i in range(0, len(pck), chunk)]
if len(parts) > 1:
    names = ["pack-%s.wasm" % hashlib.sha256(d).hexdigest()[:10] for d in parts]
else:
    names = ["pack.wasm"]
for old in out.glob("pack*.wasm"):
    if old.name not in names:
        old.unlink()
for name, data in zip(names, parts):
    (out / name).write_bytes(data)

page = out / "index.html"
html = page.read_text(encoding="utf-8")
html = re.sub(r"\n?/\* split:begin \*/.*?/\* split:end \*/\n?", "\n", html, flags=re.S)
html = html.replace("startSplit({", "engine.startGame({")
html = re.sub(r'"mainPack":"[^"]*"', '"mainPack":"%s"' % names[0], html)
html = re.sub(r'"pack[^"]*\.wasm":[0-9]+', '"%s":%d' % (names[0], len(parts[0])), html)
if len(parts) > 1:
    code = """
/* split:begin */
// データが大きいので、いくつかのファイルに分けてある。全部とってきて1つにつなぎ、ゲームへ渡す。
// どこまで進んだかを画面の下に字で出す（止まって見えるとき、写真でどこか分かるように）
const PACK_PARTS = @NAMES@;
const PACK_SIZES = @SIZES@;
const PACK_MARK = "@MARK@";
function startSplit(options) {
	const exe = GODOT_CONFIG.executable;
	const wasmSize = (GODOT_CONFIG.fileSizes || {})[exe + '.wasm'] || 0;
	let packTotal = 0;
	const starts = PACK_SIZES.map(function (n) { const at = packTotal; packTotal += n; return at; });
	const got = PACK_PARTS.map(function () { return 0; });
	let wasmGot = 0, stage = 'load', lastMove = Date.now(), failed = false;
	const line = document.createElement('div');
	line.id = 'load-line';
	line.style.cssText = 'position:absolute;left:0;right:0;bottom:3%;text-align:center;color:#cfc8b8;font:13px/1.5 sans-serif;padding:0 12px;white-space:pre-line;';
	const holder = document.getElementById('status');
	if (holder) { holder.appendChild(line); }
	function mb(n) { return (n / 1048576).toFixed(0); }
	function show(extra) {
		let packGot = 0;
		got.forEach(function (n) { packGot += n; });
		let text = '';
		if (stage === 'load') {
			text = '読みこみ中… ' + mb(wasmGot + packGot) + ' / ' + mb(wasmSize + packTotal) + ' MB';
		} else if (stage === 'start') {
			text = 'ゲームを始めています…（10〜30秒かかります）';
		}
		if (extra) { text += '\\n' + extra; }
		line.textContent = text + '\\n版 ' + PACK_MARK;
		if (options && options.onProgress && stage === 'load') { options.onProgress(wasmGot + packGot, wasmSize + packTotal); }
	}
	function moved() { lastMove = Date.now(); show(''); }
	const watch = setInterval(function () {
		if (!line.isConnected) { clearInterval(watch); return; }
		const wait = Math.round((Date.now() - lastMove) / 1000);
		if (!failed && stage === 'load' && wait >= 15) { show('通信が ' + wait + ' 秒 止まっています。長く続くときは、ページを開き直してください'); }
		if (!failed && stage === 'start' && wait >= 60) { show(wait + ' 秒たっても始まりません。ページを開き直してください'); }
	}, 1000);
	function fail(what) {
		if (!line.isConnected) { return; }
		failed = true;
		line.style.color = '#ffb0a0';
		show('エラー：' + what);
	}
	window.addEventListener('error', function (e) { fail(String(e.message || e.error || e)); });
	window.addEventListener('unhandledrejection', function (e) { fail(String((e.reason && e.reason.message) || e.reason)); });
	engine.config.update(Object.assign({}, options, {
		onProgress: function (current, total) { if (current > wasmGot) { wasmGot = current; moved(); } },
	}));
	const all = new Uint8Array(packTotal);
	function getPart(i, tries) {
		const url = PACK_PARTS[i];
		got[i] = 0;
		return fetch(url).then(function (r) {
			if (!r.ok) { throw new Error("Failed loading file '" + url + "' (" + r.status + ")"); }
			if (!r.body || !r.body.getReader) {
				return r.arrayBuffer().then(function (b) { all.set(new Uint8Array(b), starts[i]); got[i] = b.byteLength; moved(); });
			}
			const reader = r.body.getReader();
			function pump() {
				return reader.read().then(function (res) {
					if (res.done) { return null; }
					if (got[i] + res.value.length > PACK_SIZES[i]) { throw new Error("File '" + url + "' is larger than expected"); }
					all.set(res.value, starts[i] + got[i]);
					got[i] += res.value.length;
					moved();
					return pump();
				});
			}
			return pump();
		}).then(function () {
			if (got[i] !== PACK_SIZES[i]) { throw new Error("File '" + url + "' is incomplete (" + got[i] + " / " + PACK_SIZES[i] + ")"); }
		}).catch(function (e) {
			if (tries <= 1) { throw e; }
			return new Promise(function (ok) { setTimeout(ok, 1500); }).then(function () { return getPart(i, tries - 1); });
		});
	}
	show('');
	const getParts = Promise.all(PACK_PARTS.map(function (url, i) { return getPart(i, 3); }));
	return Promise.all([engine.init(exe), getParts]).then(function () {
		stage = 'start';
		moved();
		if (options && options.onProgress) { options.onProgress(0, 0); }
		return engine.preloadFile(all.buffer, exe + '.pck');
	}).then(function () {
		return engine.start({ args: ['--main-pack', exe + '.pck'] });
	}).then(function () {
		clearInterval(watch);
	}, function (e) {
		fail(String((e && e.message) || e));
		throw e;
	});
}
/* split:end */
""".replace("@NAMES@", str(names).replace("'", '"')).replace("@SIZES@", str([len(d) for d in parts])).replace("@MARK@", hashlib.sha256(pck).hexdigest()[:6])
    mark = "const engine = new Engine(GODOT_CONFIG);"
    if mark not in html or "engine.startGame({" not in html:
        sys.exit("index.html の形が変わっていて、しくみを入れられない")
    html = html.replace(mark, mark + code, 1).replace("engine.startGame({", "startSplit({", 1)
page.write_text(html, encoding="utf-8")
print("pack:", ", ".join("%s %.1fMB" % (n, len(d) / 1048576) for n, d in zip(names, parts)))
