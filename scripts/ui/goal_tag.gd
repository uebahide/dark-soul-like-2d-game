class_name GoalTag
extends Control
## 錬成の「目標」にした装備の、残りの素材。遊んでいる間、画面の右上に小さく出す。【装備・錬成担当のファイル】
## 目標は錬成所で R。中身は Game.goal_item と Game.craft_plan。hud.gd が置く。

const W := 116.0
const C_OK := Color(0.62, 1.0, 0.55)
const C_GOLD := Color(0.95, 0.78, 0.4)
var _rows: Array = []      # [絵, 文, 足りている割合, 絵そのもの]
var _name := ""
var _ready_to_make := false


func _ready() -> void:
	position = Vector2(480 - W - 4, 4)
	size = Vector2(W, 80)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Game.stats_changed.connect(refresh)
	Game.souls_changed.connect(refresh)
	refresh()


func refresh() -> void:
	_rows.clear()
	var id := Game.goal_item
	_name = "" if id == "" else str(Game.EQUIPMENT[id]["name"])
	if id != "":
		var cost := Game.craft_cost(id)
		var plan := Game.craft_plan(cost)
		_ready_to_make = plan["ok"]
		for m in plan["short"]:
			var have := Game.material_count(m)
			var need := have + int(plan["short"][m]) if not plan["use"].has(m) else int(plan["use"][m]) + int(plan["short"][m])
			_rows.append([m, "%d／%d" % [mini(have, need), need], float(have) / need])
		if Game.gold < plan["gold"]:
			_rows.append(["gold", "あと%d" % (plan["gold"] - Game.gold), float(Game.gold) / plan["gold"]])
		if Game.souls < plan["souls"]:
			_rows.append(["souls", "あと%d" % (plan["souls"] - Game.souls), float(Game.souls) / plan["souls"]])
		_rows = _rows.slice(0, 3)
		for r in _rows:      # _draw で使う絵は、持っておかないと消えて白い四角になる
			r.append(load("res://assets/icons/%s.png" % r[0]))
	queue_redraw()


## 札の高さ（出していなければ0）。下に 拾った物の知らせがならぶ（hud.gd）
func tall() -> float:
	return 0.0 if _name == "" else 24.0 + (16.0 if _ready_to_make else _rows.size() * 18.0)


func _draw() -> void:
	if _name == "":
		return
	var f := get_theme_font("font", "Label")
	var h := 20.0 + (16.0 if _ready_to_make else _rows.size() * 18.0)
	draw_rect(Rect2(0, 0, W, h), Color(0.04, 0.03, 0.06, 0.62))
	draw_rect(Rect2(0, 0, 2, h), C_GOLD)
	_say(f, Vector2(7, 15), _name, C_GOLD)
	if _ready_to_make:
		_say(f, Vector2(7, 31), "作れる！", C_OK)
		return
	for i in _rows.size():
		var y := 19.0 + i * 18.0
		draw_texture_rect(_rows[i][3], Rect2(5, y, 16, 16), false)
		_say(f, Vector2(25, y + 12), _rows[i][1], Color(0.92, 0.9, 0.82))
		draw_rect(Rect2(25, y + 14, 84, 2), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(25, y + 14, 84 * clampf(_rows[i][2], 0.0, 1.0), 2), C_GOLD)


func _say(f: Font, at: Vector2, s: String, c: Color) -> void:
	draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, UiSkin.FS, 3, Color(0, 0, 0, 0.75))
	draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, UiSkin.FS, c)
