class_name UiSkin
extends RefCounted
## 画面の部品の見た目（メニューの枠・バー・しるし）をまとめた道具箱。
## 絵は assets/ui/ にあり、tools/art/ui_art.py で作っている。
## どのメニューも ここの関数を使うので、絵を1枚かえれば全部の画面が変わる。

const DIR := "res://assets/ui/"
const C_GOLD := Color(0.93, 0.76, 0.42)
const C_LINE := Color(0.57, 0.44, 0.25)


# ---- 字の大きさ（書体は assets/fonts/game_font.tres。なめらかな明朝） ----
const FS := 13            # ふつうの字。変えると、自分で描いている画面の字も いっしょに変わる
const FS_S := 11          # 小さな字（説明の足し・キーの案内・見出しの小さな札）
const FS_L := 16          # 少し大きな字（名前・見出し）
const FS_XL := 24         # 大きな字（題名・手に入れた物の名前）
const INK := Color(0.05, 0.04, 0.08)
const C_TEXT := Color(0.9, 0.88, 0.8)
const C_DIM := Color(0.55, 0.53, 0.5)
static var _kept := {}     # 一度読んだ絵は持っておく（描くたびに読み直さない）


static func tex(name: String) -> Texture2D:
	if not _kept.has(name):
		_kept[name] = Art.tex("ui/" + name)      # 2倍の細かさの絵（.tres／.ctex。tools/art/ui_art.py が書く）があれば それを使う。見かけの大きさは同じ
	return _kept[name]


## のびる枠（はしの m ドットは のびない）
static func box(name: String, mx: int, my: int) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex(name)
	sb.texture_margin_left = mx
	sb.texture_margin_right = mx
	sb.texture_margin_top = my
	sb.texture_margin_bottom = my
	return sb


## メニューの枠
static func panel_box() -> StyleBoxTexture:
	return box("panel", 12, 12)


## 案内の文字の下じき（小さな札）
static func plate_box() -> StyleBoxTexture:
	var sb := box("plate", 8, 6)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	return sb


## 枠つきの箱を作る
static func panel(parent: Node, pos: Vector2, size: Vector2) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = size
	p.add_theme_stylebox_override("panel", panel_box())
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


## 全画面のメニューの背景
static func backdrop(parent: Node) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex("menu_back")
	t.size = Vector2(480, 270)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


## 絵を1枚おく
static func image(parent: Node, name: String, pos: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex(name)
	t.position = pos
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


## のびる絵（バーの中身・えらんでいる行の下じき）
static func stretch(parent: Node, name: String, pos: Vector2, size: Vector2) -> TextureRect:
	var t := image(parent, name, pos)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.size = size
	return t


## のびる枠だけの部品（バーの わく）
static func frame(parent: Node, name: String, pos: Vector2, size: Vector2, mx: int, my: int) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.texture = tex(name)
	n.patch_margin_left = mx
	n.patch_margin_right = mx
	n.patch_margin_top = my
	n.patch_margin_bottom = my
	n.position = pos
	n.size = size
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(n)
	return n


## かざりの線（両はしが消えて、まん中に ひし形）
static func divider(parent: Node, pos: Vector2, width: float, gem := true) -> Control:
	var c := Control.new()
	c.position = pos
	c.size = Vector2(width, 5)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var w := int(width)
		for x in w:
			var k := 1.0 - absf(x - w / 2.0) / (w / 2.0)
			c.draw_rect(Rect2(x, 2, 1, 1), Color(C_LINE, clampf(k * 2.2, 0.0, 1.0)))
		if gem:
			var m := w / 2
			for dy in range(-2, 3):
				var half := 2 - absi(dy)
				c.draw_rect(Rect2(m - half, 2 + dy, half * 2 + 1, 1), C_GOLD if absi(dy) < 2 else C_LINE)
			c.draw_rect(Rect2(m, 2, 1, 1), Color(1.0, 0.95, 0.75)))
	parent.add_child(c)
	return c


## 敵の頭の上のHPバー。ci＝描く相手、w＝はば、y＝高さ、ratio＝今のHP、lag＝へった分が追いかける位置、a＝こさ
static func draw_enemy_bar(ci: CanvasItem, w: float, y: float, ratio: float, lag: float, a: float) -> void:
	var x := -w / 2.0
	ci.draw_rect(Rect2(x - 2, y - 2, w + 4, 7), Color(0.04, 0.03, 0.05, a))                 # 外のふち
	ci.draw_rect(Rect2(x - 1, y - 1, w + 2, 1), Color(0.72, 0.6, 0.42, a))                  # 金属のわく（上は明るく）
	ci.draw_rect(Rect2(x - 1, y + 3, w + 2, 1), Color(0.36, 0.29, 0.21, a))                 # （下は暗く）
	ci.draw_rect(Rect2(x - 1, y, 1, 3), Color(0.55, 0.45, 0.32, a))
	ci.draw_rect(Rect2(x + w, y, 1, 3), Color(0.55, 0.45, 0.32, a))
	ci.draw_rect(Rect2(x, y, w, 3), Color(0.07, 0.04, 0.07, a))                             # 中の暗い所
	if lag > ratio:
		ci.draw_rect(Rect2(x, y, w * lag, 3), Color(0.93, 0.78, 0.42, a))                   # へった分（あとから追いかける）
	if ratio > 0.0:
		var fw := maxf(1.0, w * ratio)
		ci.draw_rect(Rect2(x, y, fw, 1), Color(1.0, 0.5, 0.44, a))                          # つや
		ci.draw_rect(Rect2(x, y + 1, fw, 1), Color(0.8, 0.16, 0.18, a))
		ci.draw_rect(Rect2(x, y + 2, fw, 1), Color(0.5, 0.07, 0.13, a))
		ci.draw_rect(Rect2(x + fw - 1, y, 1, 3), Color(1.0, 0.8, 0.72, 0.7 * a))              # 先の光


## えらんでいる行のしるし（矢じり）。pos は行の左上
static func place_cursor(cursor: Control, band: Control, row_pos: Vector2, row_width: float) -> void:
	var sway := sin(Time.get_ticks_msec() / 160.0) * 1.2
	cursor.position = row_pos + Vector2(2.0 + sway, 6.0).round()
	if band != null:
		band.position = row_pos + Vector2(0, 1)
		band.size = Vector2(row_width, 18)


# ---------- 自分で描く画面のための、字の道具 ----------
static func _f() -> Font:
	if not _kept.has("#font"):
		_kept["#font"] = load("res://assets/fonts/game_font.tres")
	return _kept["#font"]


## 字の幅
static func width(s: String, size := FS) -> float:
	return _f().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## ふちどりのある字を書く。pos は字の左上。書いた幅を返す
static func text(c: CanvasItem, pos: Vector2, s: String, col: Color, size := FS, outline := 3) -> float:
	if s == "":
		return 0.0
	var f := _f()
	var base := Vector2(roundf(pos.x), roundf(pos.y) + f.get_ascent(size))
	if outline > 0:
		c.draw_string_outline(f, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(INK, col.a))
	c.draw_string(f, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	return width(s, size)


## 右はしを合わせて書く
static func text_right(c: CanvasItem, right: Vector2, s: String, col: Color, size := FS, outline := 3) -> void:
	text(c, right - Vector2(width(s, size), 0), s, col, size, outline)


## まん中を合わせて書く
static func text_center(c: CanvasItem, mid: Vector2, s: String, col: Color, size := FS, outline := 3) -> void:
	text(c, mid - Vector2(width(s, size) * 0.5, 0), s, col, size, outline)


## キーのしるし（白い札に キーの名前）と、その右の説明。次に書ける x を返す
static func keycap(c: CanvasItem, pos: Vector2, key: String, label: String, col := C_DIM) -> float:
	var f := _f()
	var w := width(key, FS_S) + 8.0
	c.draw_rect(Rect2(pos.x, pos.y + 2, w, 13), Color(0.86, 0.84, 0.78))
	c.draw_rect(Rect2(pos.x, pos.y + 15, w, 1), Color(0.5, 0.48, 0.44))
	c.draw_string(f, Vector2(pos.x + 4, pos.y + 1 + f.get_ascent(FS_S)), key, HORIZONTAL_ALIGNMENT_LEFT, -1, FS_S, INK)
	var x := pos.x + w + 4.0
	return x + text(c, Vector2(x, pos.y), label, col, FS_S) + 10.0


## 横の線（左から右へ うすく消える）
static func rule(c: CanvasItem, pos: Vector2, w: float, col := C_LINE) -> void:
	var n := 16
	for i in n:
		c.draw_rect(Rect2(pos.x + w * i / n, pos.y, ceilf(w / n), 1), Color(col, col.a * (1.0 - float(i) / n)))


## 見出し（金の小さな ひし形＋小さな字＋右へ消える線）
static func section(c: CanvasItem, pos: Vector2, w: float, title: String) -> void:
	gem(c, pos + Vector2(3, 9))
	var tw := text(c, pos + Vector2(10, 0), title, C_GOLD, FS_S)
	rule(c, pos + Vector2(16 + tw, 9), w - 16 - tw, Color(C_LINE, 0.9))


## 小さな ひし形
static func gem(c: CanvasItem, at: Vector2, col := C_GOLD) -> void:
	for dy in range(-2, 3):
		var half := 2 - absi(dy)
		c.draw_rect(Rect2(at.x - half, at.y + dy, half * 2 + 1, 1), col)
	c.draw_rect(Rect2(at.x, at.y, 1, 1), Color(1.0, 0.95, 0.75, col.a))


## 両はしが消える線（まん中に ひし形）。mid は線のまん中、k は 0〜1 で のびぐあい
static func rule_center(c: CanvasItem, mid: Vector2, w: float, k := 1.0, with_gem := true, col := C_LINE) -> void:
	var half := int(w * 0.5 * k)
	for x in range(-half, half + 1):
		var a := 1.0 - absf(x) / maxf(1.0, w * 0.5)
		c.draw_rect(Rect2(mid.x + x, mid.y, 1, 1), Color(col, col.a * clampf(a * 2.0, 0.0, 1.0)))
	if with_gem:
		gem(c, mid)
