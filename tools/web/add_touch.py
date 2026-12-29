#!/usr/bin/env python3
"""ブラウザ版の index.html に、携帯用の「さわるボタン」を差しこむ。
使い方： python3 tools/web/add_touch.py <index.html の場所>
何度実行してもよい（前に入れた分は入れかえる）。"""
import re, sys, pathlib

page = pathlib.Path(sys.argv[1])
block = (pathlib.Path(__file__).parent / "touch_controls.html").read_text(encoding="utf-8").strip()
html = page.read_text(encoding="utf-8")
html = re.sub(r"\s*<!-- touch:begin.*?<!-- touch:end -->\s*", "\n", html, flags=re.S)
mark = '<script src="index.js"></script>'
if mark not in html:
    sys.exit("index.js を読みこむ行が見つからない")
html = html.replace(mark, block + "\n\t\t" + mark, 1)
page.write_text(html, encoding="utf-8")
print("ok", len(html))
