## 「E：決定　D：もどる」のような言葉を、アイコンつきのボタンで出す Label。
## text は ふつうの Label と同じに書けばよい。「キー：動き」を 全角の空白で くぎると、それぞれがボタンになる。
## ボタンにならない言葉は、そのまま字で出る。見た目は UiSkin.button、絵の えらび方は UiSkin.icon_for。
class_name KeyLine
extends Label

const KEYS := ["左右キー", "上下キー", "左右", "上下", "矢印", "↑↓", "上", "下", "Esc", "Enter", "Shift"]
const GAP := 5.0

@export var big := false          ## 大きいボタン（調べる案内など）
const GOODS_SHOW := 4             ## 並べる種類の数。これより多い時は 最後に … を出す
const GOODS_MAX := 262.0          ## 品物つきのボタンの長さ。これをこえるなら 名前を出さず、アイコンと数だけにする
var goods := []:                  ## はじめのボタンの枠の中に並べる物 [[アイコンの名前, 名前, 数]]（落とし物を拾う案内）
	set(v):
		if v != goods:
			goods = v
			queue_redraw()


## すでにある Label を、ボタンを出す Label に変える
static func on(l: Label, large := false) -> Label:
	l.set_script(load("res://scripts/ui/key_line.gd"))
	l.visible_characters = 0          # もとの字は出さない（下の _draw で描く）
	l.big = large
	return l


## 「E：決定」→ ["E", "決定"]。ボタンでなければ 空
static func split_key(part: String) -> Array:
	var at := part.find("：")
	if at <= 0:
		return []
	var key := part.left(at)
	var ok: bool = key in KEYS or key == "Esc・P" or key == "キーをはなす"
	if not ok:      # E・A のような 1文字のキー
		ok = Array(key.split("・")).all(func(k): return k.length() == 1 and k.unicode_at(0) < 128)
	return [key.trim_suffix("キー").replace("キーを", ""), part.substr(at + 1)] if ok else []


func _size() -> int:
	return UiSkin.FS if big else UiSkin.FS_S


func _parts(line: String) -> Array:
	var out := []
	for part in line.split("　", false):
		var k := split_key(part)
		var w := UiSkin.button_width(k[0], k[1], _size()) if not k.is_empty() else UiSkin.width(part, _size()) + 4.0
		out.append([part, k, w])
	return out


## 品物の幅（named＝名前も出す）
func _goods_width(named: bool) -> float:
	var w := 8.0
	for g in goods.slice(0, GOODS_SHOW):
		w += 17.0 + (UiSkin.width(g[1], _size()) + 3.0 if named else 0.0) + UiSkin.width(_count(g), _size()) + 9.0
	return w + (10.0 if goods.size() > GOODS_SHOW else 0.0)


func _count(g: Array) -> String:
	return str(g[2]) if g[0] in ["gold", "souls"] else "×%d" % g[2]


## 「E 拾う ┃ 金貨 お金 29　牙 獣の牙 ×2」を、ひとつの枠に入れて出す
func _draw_goods(k: Array) -> void:
	var s := _size()
	var h := UiSkin.button_height(s)
	var head := UiSkin.button_width(k[0], k[1], s)
	var named := head + _goods_width(true) <= GOODS_MAX
	var total := head + _goods_width(named)
	var x := (size.x - total) * 0.5 if horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else 0.0
	var y := (size.y - h) * 0.5 if vertical_alignment == VERTICAL_ALIGNMENT_CENTER else 0.0
	UiSkin.button(self, Vector2(x, y), k[0], k[1], false, s, "", total)
	x += head + 1.0
	draw_rect(Rect2(x, y + 5.0, 1, h - 10.0), Color(0.80, 0.64, 0.34, 0.6))
	x += 5.0
	var ty := y + (h - UiSkin._f().get_height(s)) * 0.5
	for g in goods.slice(0, GOODS_SHOW):
		var tex := Finds.pic("res://assets/icons/%s.png" % g[0])
		if tex != null:
			draw_texture_rect(tex, Rect2(x, y + h * 0.5 - 8.0, 16, 16), false)
		x += 17.0
		if named:
			x += UiSkin.text(self, Vector2(x, ty), g[1], Color(0.90, 0.87, 0.81), s, 0) + 3.0
		x += UiSkin.text(self, Vector2(x, ty), _count(g), Color(1.0, 0.82, 0.45), s, 0) + 9.0
	if goods.size() > GOODS_SHOW:
		UiSkin.text(self, Vector2(x - 3.0, ty), "…", Color(0.90, 0.87, 0.81), s, 0)
	if get_parent() is Container:
		custom_minimum_size = Vector2(total, h)


func _draw() -> void:
	if not goods.is_empty() and not split_key(text).is_empty():
		_draw_goods(split_key(text))
		return
	var col := get_theme_color("font_color")
	var h := UiSkin.button_height(_size())
	var lines := text.split("\n") if text != "" else PackedStringArray()
	var wide := 0.0
	var y := 0.0
	if vertical_alignment == VERTICAL_ALIGNMENT_CENTER:
		y = (size.y - lines.size() * (h + 1.0)) * 0.5
	for line in lines:
		var parts := _parts(line)
		var total := -GAP
		for p in parts:
			total += p[2] + GAP
		wide = maxf(wide, total)
		var x := 0.0
		if horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
			x = (size.x - total) * 0.5
		elif horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
			x = size.x - total
		for p in parts:
			if p[1].is_empty():
				UiSkin.text(self, Vector2(x + 2.0, y + (h - UiSkin._f().get_height(_size())) * 0.5), p[0], col, _size())
			else:
				UiSkin.button(self, Vector2(x, y), p[1][0], p[1][1], false, _size())
			x += p[2] + GAP
		y += h + 1.0
	if get_parent() is Container:      # 札の中では、ボタンの長さに合わせて 札がのびる
		custom_minimum_size = Vector2(wide, h * lines.size())
