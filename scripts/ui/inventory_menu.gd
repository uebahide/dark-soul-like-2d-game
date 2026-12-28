extends CanvasLayer
## 持ち物の画面。I か Tab で開く。
## 左：お金・残り火・素材　右：持っている装備（↑↓で選び、E で装備／はずす）　D／Esc／I：とじる

const ROWS := 7
const C_TEXT := Color(0.9, 0.88, 0.8)
const C_GOLD := Color(0.95, 0.78, 0.4)
const C_DIM := Color(0.55, 0.53, 0.5)

var _ids: Array = []
var _index := 0
var _top := 0
var _left: Array[Label] = []
var _rows: Array[Label] = []
var _desc: Label
var _sum: Label


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("inventory_menu")
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.03, 0.05, 0.93)
	bg.size = Vector2(480, 270)
	add_child(bg)
	_label(Vector2(8, 2), Vector2(464, 20), C_GOLD).text = "持ち物　　↑↓：選ぶ　E：装備／はずす　D：とじる"
	_label(Vector2(8, 26), Vector2(200, 20), C_GOLD).text = "お金と素材"
	for i in 7:
		_left.append(_label(Vector2(16, 46 + i * 20), Vector2(200, 20)))
	_label(Vector2(216, 26), Vector2(256, 20), C_GOLD).text = "装備（装＝いま着けている）"
	for i in ROWS:
		_rows.append(_label(Vector2(216, 46 + i * 20), Vector2(258, 20)))
	_desc = _label(Vector2(8, 190), Vector2(464, 40), C_GOLD)
	_desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_desc.add_theme_constant_override("line_spacing", -2)
	_sum = _label(Vector2(8, 234), Vector2(464, 36))
	_sum.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_sum.add_theme_constant_override("line_spacing", -3)
	_refresh()
	get_tree().paused = true


func _label(pos: Vector2, size: Vector2, color := C_TEXT) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.clip_text = true
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l


func _refresh() -> void:
	_left[0].text = "お金　　　%d" % Game.gold
	_left[1].text = "残り火　　%d" % Game.souls
	var i := 2
	for m in Game.MATERIALS:
		_left[i].text = "%s　×%d" % [Game.MATERIALS[m], Game.material_count(m)]
		_left[i].add_theme_color_override("font_color", C_TEXT if Game.material_count(m) > 0 else C_DIM)
		i += 1
	# 持っている装備（EQUIPMENT の順）
	_ids = []
	for id in Game.EQUIPMENT:
		if Game.owned.has(id):
			_ids.append(id)
	_index = clampi(_index, 0, maxi(0, _ids.size() - 1))
	_top = clampi(_top, maxi(0, _index - ROWS + 1), _index)
	for r in ROWS:
		var k := _top + r
		if _ids.is_empty() and r == 0:
			_rows[r].text = "まだない（錬成所で作れる）"
			_rows[r].add_theme_color_override("font_color", C_DIM)
		elif k < _ids.size():
			var item: Dictionary = Game.EQUIPMENT[_ids[k]]
			var on: bool = Game.equipped.get(item["slot"], "") == _ids[k]
			_rows[r].text = "%s%s %s：%s" % ["＞" if k == _index else "　", "装" if on else "　", Game.SLOTS[item["slot"]], item["name"]]
			_rows[r].add_theme_color_override("font_color", C_GOLD if k == _index else C_TEXT)
		else:
			_rows[r].text = ""
	_desc.text = "" if _ids.is_empty() else "%s：%s" % [Game.EQUIPMENT[_ids[_index]]["name"], Game.EQUIPMENT[_ids[_index]]["desc"]]
	_sum.text = "いまの強さ　最大HP %d　スタミナ %d　攻撃力 ×%.2f" % [Game.max_hp(), Game.max_stamina(), Game.damage_mult()]


func _input(event: InputEvent) -> void:
	if event is InputEventMouse or not event.is_pressed():
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_down", true) or event.is_action_pressed("menu_down", true):
		if not _ids.is_empty():
			_index = (_index + 1) % _ids.size()
		Game.sfx("ui", -10.0)
	elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("menu_up", true):
		if not _ids.is_empty():
			_index = (_index - 1 + _ids.size()) % _ids.size()
		Game.sfx("ui", -10.0)
	elif event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		if not _ids.is_empty():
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
