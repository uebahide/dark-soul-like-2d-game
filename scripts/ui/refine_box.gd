class_name RefineBox
extends Control
## 錬成所の小窓「素材を錬成する」。作りたい物に足りない錬成素材を、その場で1つずつ作る。【装備・錬成担当のファイル】
## 出すのは、いま要る錬成素材だけ（Game.craft_plan の make）。作るたびに made、とじるときに closed を出す。絵は menu（smith_menu.gd）の _tex から借りる。

signal made
signal closed

const W := 330.0
const ROW := 34.0
const C_GOLD := Color(0.95, 0.78, 0.4)
const C_TEXT := Color(0.92, 0.9, 0.82)
const C_DIM := Color(0.62, 0.6, 0.6)
const C_CAN := Color(0.62, 1.0, 0.55)
const C_BAD := Color(1.0, 0.6, 0.52)

var menu: CanvasLayer
var title := ""
var cost: Callable                  # いまの値段を返す（作ると、要る数が変わる）
var _ids: Array = []                # 出した錬成素材。作り終わっても ✓ の行として残す
var _left := {}                     # 錬成素材 → あといくつ要るか
var _index := 0
var _t := 0.0
var _flash := {}                    # 錬成素材 → 光る残り秒


## 足りない錬成素材のうち、いま作れる物があるか
static func can_open(c: Dictionary) -> bool:
	return Game.craft_plan(c)["make"].keys().any(func(m): return Game.can_refine(m))


func _ready() -> void:
	size = Vector2(480, 270)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count()
	for i in _ids.size():
		if can_make(_ids[i]):
			_index = i
			break


func _count() -> void:
	_left = Game.craft_plan(cost.call())["make"]
	for m in _left:
		if not _ids.has(m):
			_ids.append(m)


func can_make(m: String) -> bool:
	return int(_left.get(m, 0)) > 0 and Game.can_refine(m)


func press(event: InputEvent) -> void:
	if event.is_action_pressed("roll") or event.is_action_pressed("pause"):
		closed.emit()
	elif event.is_action_pressed("ui_down", true) or event.is_action_pressed("menu_down", true):
		_index = (_index + 1) % _ids.size()
		Game.sfx("ui", -10.0)
	elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("menu_up", true):
		_index = (_index + _ids.size() - 1) % _ids.size()
		Game.sfx("ui", -10.0)
	elif event.is_echo():
		return
	elif event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		var m: String = _ids[_index]
		if can_make(m) and Game.refine(m):
			Game.sfx("clang", -2.0, 0.0)
			Game.sfx("skill", -6.0)
			_flash[m] = 0.6
			_count()
			made.emit()
		else:
			Game.sfx("ui", -4.0, 0.0)


func _process(delta: float) -> void:
	_t += delta
	for m in _flash:
		_flash[m] = maxf(0.0, _flash[m] - delta)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), Color(0.01, 0.008, 0.02, 0.72))
	var h := 24.0 + _ids.size() * ROW + 24.0
	var r := Rect2(((480.0 - W) * 0.5), roundf((270.0 - h) * 0.5), W, h)
	menu._panel(self, r)
	menu._head(self, Rect2(r.position + Vector2(1, 1), Vector2(W - 2, 18)), "素材を錬成する")
	UiSkin.text_right(self, r.position + Vector2(W - 8, -1), title, C_DIM, UiSkin.FS, 0)
	for i in _ids.size():
		_row(_ids[i], Rect2(r.position + Vector2(5, 22 + i * ROW), Vector2(W - 10, ROW - 2)), i == _index)
	var y := r.end.y - 20.0
	var now: String = _ids[_index]
	var x: float = r.position.x + 8.0
	if can_make(now):
		draw_rect(Rect2(x - 3, y - 1, 27 + UiSkin.width("1つ作る"), 17), Color(0.25, 0.6, 0.25, 0.24 + 0.08 * sin(_t * 4.0)))
		menu._key(self, Vector2(x, y), "E", "1つ作る", true)
	else:
		menu._text(self, Vector2(x, y + 13), "必要な分は できている" if int(_left.get(now, 0)) == 0 else "もとの素材か お金が足りない", C_DIM)
	menu._key(self, Vector2(r.end.x - 27.0 - UiSkin.width("もどる"), y), "D", "もどる")


## 1行：絵・名前・あといくつ要るか、下に もとの素材
func _row(m: String, r: Rect2, on: bool) -> void:
	var left := int(_left.get(m, 0))
	var ok := can_make(m)
	draw_rect(r, Color(0.62, 0.36, 0.12, 0.3) if on else Color(1, 1, 1, 0.03))
	draw_rect(r.grow(-0.5), C_GOLD if on else Color(0.3, 0.26, 0.22), false, 1.0)
	var glow: float = _flash.get(m, 0.0) / 0.6
	if glow > 0.0:
		draw_rect(r, Color(C_CAN, 0.35 * glow))
	draw_texture_rect(menu._tex(m), Rect2(r.position + Vector2(5, 4), Vector2(24, 24)), false, Color.WHITE if ok or left == 0 else Color(0.55, 0.53, 0.57))
	var at := r.position + Vector2(35, 14)
	menu._text(self, at, Game.MATERIALS[m], C_TEXT)
	var word := "そろった" if left == 0 else "あと%dつ いる（今 %d）" % [left, Game.material_count(m)]
	menu._text(self, Vector2(r.end.x - 6 - UiSkin.width(word), at.y), word, C_CAN if left == 0 else (C_TEXT if ok else C_DIM))
	var x := at.x
	var c: Dictionary = Game.REFINED[m]
	for k in c["mats"]:
		x = _part(k, "%d/%d" % [Game.material_count(k), int(c["mats"][k])], Game.material_count(k) >= int(c["mats"][k]), Vector2(x, at.y + 3))
	_part("gold", str(int(c.get("gold", 0))), Game.gold >= int(c.get("gold", 0)), Vector2(x, at.y + 3))


func _part(id: String, s: String, ok: bool, at: Vector2) -> float:
	draw_texture_rect(menu._tex(id), Rect2(at, Vector2(12, 12)), false)
	var x := at.x + 15.0
	if id != "gold":
		x += UiSkin.width(Game.MATERIALS[id], UiSkin.FS_S) + 3.0
		UiSkin.text(self, at + Vector2(15, -1), Game.MATERIALS[id], C_DIM, UiSkin.FS_S, 0)
	UiSkin.text(self, Vector2(x, at.y - 1), s, C_CAN if ok else C_BAD, UiSkin.FS_S, 0)
	return x + UiSkin.width(s, UiSkin.FS_S) + 9.0
