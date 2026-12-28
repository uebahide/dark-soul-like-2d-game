extends CanvasLayer
## 持ち物の画面。I か Tab で開く。
## 上のタブ（武器・防具・アクセサリー・素材）を Q／W（または Tab）で切りかえ、矢印キーでアイコンを選ぶ。
## 選んだ物の効果と、装備したあとのステータスが右に出る。E：装備する／はずす　D・Esc・I：とじる
## アイコンの絵は assets/icons/（描くプログラムは tools/art/icons.py）。

const TABS := [
	{"name": "武器", "slots": ["weapon"]},
	{"name": "防具", "slots": ["armor", "shield", "helmet", "shoes"]},
	{"name": "アクセサリー", "slots": ["accessory"]},
	{"name": "素材", "slots": []},
]
const MATERIAL_INFO := {
	"bone": "骸骨などが落とす", "fang": "狼・蜘蛛など けものが落とす", "iron": "兵士や騎士が落とす",
	"magic": "司祭・亡霊・死神などが落とす", "scale": "竜・トロール・ボスが落とす",
}
const COLS := 5
const ROWS := 4
const CELL := 28
const GRID := Vector2(10, 30)
const C_TEXT := Color(0.9, 0.88, 0.8)
const C_GOLD := Color(0.95, 0.78, 0.4)
const C_DIM := Color(0.55, 0.53, 0.5)
const C_UP := Color(0.55, 0.9, 0.55)
const C_DOWN := Color(0.9, 0.5, 0.45)

var _tab := 0
var _index := 0
var _ids: Array = []          # いまのタブに並んでいる物
var _tab_labels: Array[Label] = []
var _cells: Array[Panel] = []
var _icons: Array[TextureRect] = []
var _marks: Array[ColorRect] = []
var _cursor: Panel
var _name: Label
var _desc: Label
var _head: Label
var _stats: Array[Label] = []
var _action: Label
var _foot: Label


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("inventory_menu")
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.03, 0.06, 0.94)
	bg.size = Vector2(480, 270)
	add_child(bg)
	var x := 10.0
	for t in TABS:
		var l := _label(Vector2(x, 3), Vector2(110, 20), C_DIM)
		l.text = t["name"]
		_tab_labels.append(l)
		x += 16.0 * t["name"].length() + 18.0
	_label(Vector2(330, 3), Vector2(146, 20), C_DIM).text = "Q・W：切りかえ"
	for i in COLS * ROWS:
		var cell := Panel.new()
		cell.position = GRID + Vector2(i % COLS, i / COLS) * CELL
		cell.size = Vector2(CELL - 2, CELL - 2)
		cell.add_theme_stylebox_override("panel", _box(Color(0.1, 0.09, 0.14), Color(0.25, 0.23, 0.32)))
		add_child(cell)
		_cells.append(cell)
		var icon := TextureRect.new()
		icon.position = Vector2(1, 1)
		icon.size = Vector2(24, 24)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cell.add_child(icon)
		_icons.append(icon)
		var mark := ColorRect.new()      # 右上の金色のしるし＝いま着けている
		mark.color = C_GOLD
		mark.position = Vector2(19, 1)
		mark.size = Vector2(6, 6)
		cell.add_child(mark)
		_marks.append(mark)
	_cursor = Panel.new()
	_cursor.size = Vector2(CELL, CELL)
	_cursor.add_theme_stylebox_override("panel", _box(Color(0, 0, 0, 0), C_GOLD, 2))
	add_child(_cursor)
	var px := 160.0
	_name = _label(Vector2(px, 28), Vector2(312, 20), C_GOLD)
	_desc = _label(Vector2(px, 48), Vector2(306, 46))
	_desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_desc.add_theme_constant_override("line_spacing", -2)
	_head = _label(Vector2(px, 94), Vector2(312, 20), C_GOLD)
	for i in 5:
		_stats.append(_label(Vector2(px + 8, 113 + i * 18), Vector2(304, 20)))
	_action = _label(Vector2(px, 208), Vector2(312, 20), C_GOLD)
	_foot = _label(Vector2(10, 246), Vector2(464, 20), C_DIM)
	_label(Vector2(10, 146), Vector2(146, 20), C_DIM).text = "矢印キー：選ぶ"
	_label(Vector2(10, 164), Vector2(146, 20), C_DIM).text = "D：とじる"
	_label(Vector2(10, 190), Vector2(146, 20), C_DIM).text = "金のしるし＝装備中"
	_refresh()
	get_tree().paused = true


func _box(fill: Color, border: Color, width := 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(width)
	return sb


func _label(pos: Vector2, size: Vector2, color := C_TEXT) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.clip_text = true
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l


func _icon(id: String) -> Texture2D:
	var path := "res://assets/icons/%s.png" % id
	return load(path) if ResourceLoader.exists(path) else null


## タブを切りかえる（dir：+1 で右、-1 で左）
func switch_tab(dir: int) -> void:
	_tab = (_tab + dir + TABS.size()) % TABS.size()
	_index = 0
	Game.sfx("ui", -8.0)
	_refresh()


func _is_material_tab() -> bool:
	return TABS[_tab]["slots"].is_empty()


func _refresh() -> void:
	for i in TABS.size():
		_tab_labels[i].add_theme_color_override("font_color", C_GOLD if i == _tab else C_DIM)
		_tab_labels[i].text = ("［%s］" if i == _tab else "　%s　") % TABS[i]["name"]
	_ids = []
	if _is_material_tab():
		_ids = ["gold", "souls"] + Game.MATERIALS.keys()
	else:
		for id in Game.EQUIPMENT:
			if Game.owned.has(id) and TABS[_tab]["slots"].has(Game.EQUIPMENT[id]["slot"]):
				_ids.append(id)
	_index = clampi(_index, 0, maxi(0, _ids.size() - 1))
	for i in _cells.size():
		_icons[i].texture = _icon(_ids[i]) if i < _ids.size() else null
		_icons[i].modulate = Color.WHITE
		_cells[i].add_theme_stylebox_override("panel", _box(Color(0.1, 0.09, 0.14), Color(0.25, 0.23, 0.32)))
		_marks[i].visible = false
		if i < _ids.size():
			if _is_material_tab():
				if _count(_ids[i]) <= 0:
					_icons[i].modulate = Color(0.35, 0.35, 0.4, 0.7)
			elif Game.equipped.get(Game.EQUIPMENT[_ids[i]]["slot"], "") == _ids[i]:
				_marks[i].visible = true
				_cells[i].add_theme_stylebox_override("panel", _box(Color(0.2, 0.16, 0.08), C_GOLD.darkened(0.3)))
	_cursor.visible = not _ids.is_empty()
	_cursor.position = GRID + Vector2(_index % COLS, _index / COLS) * CELL - Vector2(1, 1)
	_foot.text = "お金 %d　　残り火 %d" % [Game.gold, Game.souls]
	for s in _stats:
		s.text = ""
	_head.text = ""
	_action.text = ""
	if _ids.is_empty():
		_name.text = "まだ何も持っていない"
		_desc.text = "かがり火の横の錬成所で、素材とお金から作れる"
		return
	var id: String = _ids[_index]
	if _is_material_tab():
		_name.text = "%s　×%d" % [_item_name(id), _count(id)]
		_desc.text = {"gold": "敵が落とす。錬成に使う", "souls": "敵を倒すと手に入る。レベルアップと、強い装備の錬成に使う"}.get(id, "%s。錬成の材料" % MATERIAL_INFO.get(id, ""))
		return
	var item: Dictionary = Game.EQUIPMENT[id]
	var on: bool = Game.equipped.get(item["slot"], "") == id
	_name.text = "%s（%s）" % [item["name"], Game.SLOTS[item["slot"]]]
	_desc.text = "効果：" + item["desc"]
	_head.text = "はずすと：" if on else "装備すると："
	_action.text = "装備中　　E：はずす" if on else "E：装備する"
	# いまのステータスと、切りかえたあとのステータスをくらべる
	var now := _status(Game.equipped)
	var changed: Dictionary = Game.equipped.duplicate()
	if on:
		changed.erase(item["slot"])
	else:
		changed[item["slot"]] = id
	var after := _status(changed)
	for i in now.size():
		var a: float = now[i][1]
		var b: float = after[i][1]
		var unit: String = now[i][2]
		if is_equal_approx(a, b):
			_stats[i].text = "%s　%d%s" % [now[i][0], roundi(a), unit]
			_stats[i].add_theme_color_override("font_color", C_DIM)
		else:
			_stats[i].text = "%s　%d%s → %d%s" % [now[i][0], roundi(a), unit, roundi(b), unit]
			_stats[i].add_theme_color_override("font_color", C_UP if b > a else C_DOWN)


func _item_name(id: String) -> String:
	return {"gold": "お金", "souls": "残り火"}.get(id, Game.MATERIALS.get(id, id))


func _count(id: String) -> int:
	if id == "gold":
		return Game.gold
	if id == "souls":
		return Game.souls
	return Game.material_count(id)


## その装備の組み合わせのときのステータス。[名前, 値, 単位] のならび
func _status(equip_set: Dictionary) -> Array:
	var keep: Dictionary = Game.equipped
	Game.equipped = equip_set
	var out := [
		["最大HP", Game.max_hp(), ""],
		["スタミナ", Game.max_stamina(), ""],
		["攻撃力", float(Game.attack_power()), ""],
		["ダメージ軽減", minf(Game.equip("def"), 0.8) * 100.0, "％"],
		["足の速さ", (1.0 + Game.equip("speed")) * 100.0, "％"],
	]
	Game.equipped = keep
	return out


func _move(dx: int, dy: int) -> void:
	if _ids.is_empty():
		return
	var col := clampi(_index % COLS + dx, 0, COLS - 1)
	var row := clampi(_index / COLS + dy, 0, ROWS - 1)
	_index = mini(row * COLS + col, _ids.size() - 1)
	Game.sfx("ui", -10.0)


func _input(event: InputEvent) -> void:
	if event is InputEventMouse or not event.is_pressed():
		return
	get_viewport().set_input_as_handled()
	var key := (event as InputEventKey).physical_keycode if event is InputEventKey else KEY_NONE
	if key == KEY_TAB or key == KEY_W:
		switch_tab(1)
		return
	if key == KEY_Q:
		switch_tab(-1)
		return
	if event.is_action_pressed("ui_right", true):
		_move(1, 0)
	elif event.is_action_pressed("ui_left", true):
		_move(-1, 0)
	elif event.is_action_pressed("ui_down", true):
		_move(0, 1)
	elif event.is_action_pressed("ui_up", true):
		_move(0, -1)
	elif event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		if not _ids.is_empty() and not _is_material_tab():
			Game.toggle_equip(_ids[_index])
			Game.sfx("ui", -4.0)
			var p := get_tree().get_first_node_in_group("player") as Player
			if p != null:
				p.hp = minf(p.hp, Game.max_hp())
				p.stamina = minf(p.stamina, Game.max_stamina())
	elif event.is_action_pressed("roll") or event.is_action_pressed("pause") or event.is_action_pressed("inventory"):
		get_tree().paused = false
		queue_free()
		return
	_refresh()
