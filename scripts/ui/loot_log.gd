class_name LootLog
extends Control
## 拾った物の知らせ：お金と経験値の すぐ下に、右へそろえて1行ずつ（アイコン・名前・数）。
## 新しい物は下に足され、古い物が 上から順に 右へすべって消える。消えたら 下の行が上へつまる（ユーザー 2027-01-02）。
## 同じ物を続けて拾うと、その行の数が増える。position は 右上のかど

const MAX := 5                 ## 一度に見せる行の数。多いときは 上が消えるのを待って、下から出る
const ROW := 21.0              ## 1行の高さ
const STAY := 2.6              ## 出ている秒数
const STAY_BUSY := 0.9         ## 待っている物があるときは 早く送る
const GAP := 0.28              ## 1行ずつ消える間
const OUT := 0.32              ## 右へすべる秒数
const ICON := 18.0

var up := false                ## 上へ のびる（お金が画面の下にある携帯の縦向き）
var _rows := []                ## 古い順 {id, name, n, pop, age（−＝まだ待っている）, out（−1＝出ている）, y, full}
var _gap := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Game.loot_items.connect(_add)


func _add(list: Array) -> void:
	for it in list:
		var same := _rows.filter(func(r): return r.id == it.id and r.out < 0.0 and r.full == it.get("full", false))
		if not same.is_empty():
			same[0].n += it.n
			same[0].age = minf(same[0].age, 0.3)
			same[0].pop = 1.0
			continue
		_rows.append({"id": it.id, "name": it.name, "n": it.n, "full": it.get("full", false), "pop": 1.0, "age": -1.0, "out": -1.0, "y": -1.0})


## いま見えている行の数
func showing() -> int:
	return _rows.filter(func(r): return r.age >= 0.0 and r.out < 0.0).size()


func tick(real: float) -> void:
	if _rows.is_empty():
		return
	_gap -= real
	var live := _rows.filter(func(r): return r.out < 0.0)
	for i in live.size():
		var r: Dictionary = live[i]
		if i >= MAX:
			break
		var want := i * ROW
		if r.age < 0.0:
			r.age = 0.0
			r.y = want + ROW * 0.8
		r.age += real
		r.pop = maxf(0.0, r.pop - real * 4.0)
		r.y = lerpf(r.y, want, 1.0 - exp(-12.0 * real))
	# いちばん上だけが 消えてよい（1つずつ順番に）
	if not live.is_empty() and _gap <= 0.0 and live[0].age > (STAY_BUSY if live.size() > MAX else STAY):
		live[0].out = 0.0
		_gap = GAP
	for r in _rows:
		if r.out >= 0.0:
			r.out += real / OUT
	_rows = _rows.filter(func(r): return r.out < 1.0)
	queue_redraw()


func _draw() -> void:
	var f := UiSkin._f()
	for r in _rows:
		if r.age < 0.0:
			continue
		var gone: float = clampf(r.out, 0.0, 1.0)
		var a := clampf(r.age * 7.0, 0.0, 1.0) * (1.0 - gone * gone)
		var num := "もう持てない" if r.full else "＋%d" % r.n
		var nw := f.get_string_size(r.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var mw := f.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var w := ICON + 5.0 + nw + 7.0 + mw + 7.0
		var at := Vector2(-w + 150.0 * gone * gone, -r.y - ROW if up else r.y)
		# 左へ うすくなる黒い帯と、右の金の線
		var dark := Color(0.03, 0.025, 0.05, 0.84 * a)
		var clear := Color(dark, 0.0)
		draw_rect(Rect2(at, Vector2(w, ROW - 2.0)), dark)
		draw_polygon([at, at + Vector2(-26.0, 0), at + Vector2(-26.0, ROW - 2.0), at + Vector2(0, ROW - 2.0)], [dark, clear, clear, dark])
		draw_rect(Rect2(at + Vector2(w - 1.5, 0), Vector2(1.5, ROW - 2.0)), Color(0.85, 0.66, 0.34, a))
		if r.pop > 0.0:
			draw_rect(Rect2(at, Vector2(w, ROW - 2.0)), Color(1.0, 0.8, 0.45, 0.35 * r.pop * a))
		var s: float = ICON * (1.0 + 0.3 * r.pop)
		var tex := Finds.pic("res://assets/icons/%s.png" % r.id)
		if tex != null:
			draw_texture_rect(tex, Rect2(at + Vector2(ICON * 0.5, ROW * 0.5 - 1.0) - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(1, 1, 1, a))
		var x := at.x + ICON + 5.0
		draw_string_outline(f, Vector2(x, at.y + 14.0), r.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 3, Color(0, 0, 0, 0.7 * a))
		draw_string(f, Vector2(x, at.y + 14.0), r.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.95, 0.91, 0.83, a))
		x += nw + 7.0
		draw_string_outline(f, Vector2(x, at.y + 14.5), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color(0, 0, 0, 0.7 * a))
		draw_string(f, Vector2(x, at.y + 14.5), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.6, 0.5, a) if r.full else Color(1.0, 0.82, 0.45, a))
