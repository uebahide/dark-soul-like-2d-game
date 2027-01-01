#!/bin/bash
# ブラウザ版を作る。使い方： tools/web/make_web.sh <Godot の場所> <出力フォルダ>
# 出力フォルダには、前に Godot が書き出した index.html・index.js・index.wasm などが入っていること。
# 曲（assets/audio/music*.ogg）は本体のデータに入れず、music/ フォルダに置く（ゲームが必要なときに取りに行く）。
set -e
G="$1"; OUT="$2"; cd "$(dirname "$0")/../.."
python3 tools/list_travel.py   # かがり火の移動の一覧を、いまのステージに合わせる
python3 tools/art/travel_art.py   # 移動の画面の、敵の顔絵とステージの景色を、いまの絵に合わせる
python3 tools/power_table.py   # 敵とボスの強さの表を、いまの敵とステージに合わせる
# 明朝の字のファイルを、使う字だけの軽い物（8.2MB → 約1.8MB）に さしかえて作る。終わったら もとにもどす（tools/web/slim_font.py）
FONT=assets/fonts/ShipporiMincho-SemiBold.ttf
CFG=export_presets.cfg
cp "$CFG" /tmp/web_presets_full.cfg
SLIM=0
put_back() { cp /tmp/web_presets_full.cfg "$CFG"; if [ "$SLIM" = 1 ]; then cp /tmp/web_font_full.ttf "$FONT"; fi; }
trap put_back EXIT
# いま遊べるステージ（game.gd の OPEN_STAGES）に出てこない敵の絵を、書き出しから外す（tools/web/only_open.py。終わったら もとにもどす）
python3 tools/web/only_open.py "$CFG"
if [ "$(stat -c %s "$FONT")" -gt 4000000 ]; then
  cp "$FONT" /tmp/web_font_full.ttf
  SLIM=1
  python3 tools/web/slim_font.py /tmp/web_font_full.ttf "$FONT"
fi
timeout 600 "$G" --headless --path . --import > /tmp/web_import.log 2>&1 || true
python3 tools/web/squeeze_tex.py   # 読みこんだ絵を、強く圧縮し直す（絵は変わらない。データが2〜3割へる。新しい絵が多いと数分かかる）
timeout 300 "$G" --headless --path . --export-release Web build/web/index.html > /tmp/web_export.log 2>&1
grep -i "SCRIPT ERROR\|Parse Error" /tmp/web_import.log /tmp/web_export.log && { echo "スクリプトのエラーあり"; exit 1; }
python3 tools/web/add_touch.py "$OUT/index.html"
python3 tools/web/split_pack.py build/web/index.pck "$OUT" ${PACK_MB:-24}   # 大きければ pack-<しるし>.wasm に分ける
SZ=$(stat -c %s build/web/index.pck)
mkdir -p "$OUT/music"; rm -f "$OUT"/music/*.ogg; cp assets/audio/music*.ogg "$OUT/music/"
echo "index.pck $SZ bytes / music $(ls "$OUT/music" | wc -l) files $(du -sm "$OUT/music" | cut -f1) MB"
