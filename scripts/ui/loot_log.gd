class_name LootLog
extends Control
## 拾った物の知らせ：1行に アイコン・名前・数。新しい物が下、古い物が上へつみ重なる（MAX 行まで）。
## 同じ物を続けて拾うと、その行の数が増える

const MAX := 4
const ROW := 21.0              ## 1行の高さ
const STAY := 2.8              ## 出ている秒数
const ICON := 18.0

var _rows := []                ## {id, name, n, t, pop, age, y, full}
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Game.loot_items.connect(_add)


func _add(list: Array) -> void:
	for it in list:
		var same := _rows.filter(func(r): return r.id == it.id and r.t > 0.25 and r.full == it.get("full", false))
		if not same.is_empty():
			same[0].n += it.n
			same[0].t = STAY
			same[0].pop = 1.0
			continue
		_rows.push_front({"id": it.id, "name": it.name, "n": it.n, "full": it.get("full", false), "t": STAY, "pop": 1.0, "age": 0.0, "y": 0.0})
	while _rows.size() > MAX:
		_rows.pop_back()


func tick(real: float) -> void:
	if _rows.is_empty():
		return
	for i in _rows.size():
		var r: Dictionary = _rows[i]
		r.t -= real
		r.age += real
		r.pop = maxf(0.0, r.pop - real * 4.0)
		r.y = lerpf(r.y, -i * ROW, 1.0 - exp(-16.0 * real))
	_rows = _rows.filter(func(r): return r.t > 0.0)
	queue_redraw()


func _draw() -> void:
	var f := UiSkin._f()
	for r in _rows:
		var a := minf(clampf(r.t * 2.5, 0.0, 1.0), clampf(r.age * 8.0, 0.0, 1.0))
		var at := Vector2(-14.0 * pow(1.0 - clampf(r.age * 6.0, 0.0, 1.0), 2.0), r.y)
		var num := "もう持てない" if r.full else "＋%d" % r.n
		var nw := f.get_string_size(r.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var mw := f.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var w := ICON + 10.0 + nw + 7.0 + mw + 14.0
		# 右へ うすくなる黒い帯と、左の金の線
		var dark := Color(0.03, 0.025, 0.05, 0.84 * a)
		var clear := Color(dark, 0.0)
		draw_rect(Rect2(at, Vector2(w - 14.0, ROW - 2.0)), dark)
		draw_polygon([at + Vector2(w - 14.0, 0), at + Vector2(w + 14.0, 0), at + Vector2(w + 14.0, ROW - 2.0), at + Vector2(w - 14.0, ROW - 2.0)], [dark, clear, clear, dark])
		draw_rect(Rect2(at, Vector2(1.5, ROW - 2.0)), Color(0.85, 0.66, 0.34, a))
		if r.pop > 0.0:
			draw_rect(Rect2(at, Vector2(w - 14.0, ROW - 2.0)), Color(1.0, 0.8, 0.45, 0.35 * r.pop * a))
		var s: float = ICON * (1.0 + 0.3 * r.pop)
		var tex := Finds.pic("res://assets/icons/%s.png" % r.id)
		if tex != null:
			draw_texture_rect(tex, Rect2(at + Vector2(4.0 + ICON * 0.5, ROW * 0.5 - 1.0) - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, a))
		var x := at.x + ICON + 9.0
		draw_string_outline(f, Vector2(x, at.y + 14.0), r.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color(0, 0, 0, 0.7 * a))
		draw_string(f, Vector2(x, at.y + 14.0), r.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.95, 0.91, 0.83, a))
		x += nw + 7.0
		draw_string_outline(f, Vector2(x, at.y + 14.5), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color(0, 0, 0, 0.7 * a))
		draw_string(f, Vector2(x, at.y + 14.5), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.6, 0.5, a) if r.full else Color(1.0, 0.82, 0.45, a))
