## 「E：決定　D：もどる」のような言葉を、アイコンつきのボタンで出す Label。
## text は ふつうの Label と同じに書けばよい。「キー：動き」を 全角の空白で くぎると、それぞれがボタンになる。
## ボタンにならない言葉は、そのまま字で出る。見た目は UiSkin.button、絵の えらび方は UiSkin.icon_for。
class_name KeyLine
extends Label

const KEYS := ["左右キー", "上下キー", "左右", "上下", "矢印", "↑↓", "上", "下", "Esc", "Enter", "Shift"]
const GAP := 5.0

@export var big := false          ## 大きいボタン（調べる案内など）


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


func _draw() -> void:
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
