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
// データが大きいので、いくつかのファイルに分けてある。全部とってきて1つにつなぎ、ゲームへ渡す
const PACK_PARTS = %s;
function startSplit(options) {
	engine.config.update(options);
	if (options && options.onProgress) { options.onProgress(0, 0); }
	const exe = GODOT_CONFIG.executable;
	function getPart(url, tries) {
		return fetch(url).then(function (r) {
			if (!r.ok) { throw new Error("Failed loading file '" + url + "'"); }
			return r.arrayBuffer();
		}).catch(function (e) {
			if (tries <= 1) { throw e; }
			return new Promise(function (ok) { setTimeout(ok, 1500); }).then(function () { return getPart(url, tries - 1); });
		});
	}
	const getParts = Promise.all(PACK_PARTS.map(function (url) { return getPart(url, 3); })).then(function (bufs) {
		let total = 0;
		bufs.forEach(function (b) { total += b.byteLength; });
		const all = new Uint8Array(total);
		let at = 0;
		bufs.forEach(function (b) { all.set(new Uint8Array(b), at); at += b.byteLength; });
		return all.buffer;
	});
	return Promise.all([engine.init(exe), getParts]).then(function (r) {
		return engine.preloadFile(r[1], exe + '.pck');
	}).then(function () {
		return engine.start({ args: ['--main-pack', exe + '.pck'] });
	});
}
/* split:end */
""" % str(names).replace("'", '"')
    mark = "const engine = new Engine(GODOT_CONFIG);"
    if mark not in html or "engine.startGame({" not in html:
        sys.exit("index.html の形が変わっていて、しくみを入れられない")
    html = html.replace(mark, mark + code, 1).replace("engine.startGame({", "startSplit({", 1)
page.write_text(html, encoding="utf-8")
print("pack:", ", ".join("%s %.1fMB" % (n, len(d) / 1048576) for n, d in zip(names, parts)))
