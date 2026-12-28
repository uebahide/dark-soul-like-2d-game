extends CanvasLayer
## 錬成の画面。鍛冶屋に話しかけると開く。
## ↑↓：選ぶ　E／Enter／A：錬成する（持っている物は 装備する／はずす）　D／Esc：とじる
## 装備の一覧と値段は scripts/core/game.gd の EQUIPMENT にある。

const ROWS := 9  # 一度に見える行数
const C_TEXT := Color(0.9, 0.88, 0.8)
const C_GOLD := Color(0.95, 0.78, 0.4)
const C_DIM := Color(0.55, 0.53, 0.5)
const C_BAD := Color(0.85, 0.45, 0.4)
const C_OK := Color(0.6, 0.9, 0.6)

var _ids: Array = []
var _index := 0
var _top := 0
var _rows: Array[Label] = []
var _row_icons: Array[TextureRect] = []
var _name: Label
var _desc: Label
var _costs: Array[Label] = []
var _state: Label
var _bag: Label


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ids = Game.EQUIPMENT.keys()
	for id in Game.SUBWEAPONS:      # サブ武器の改造（「up:弓の名前」の形でならべる）
		_ids.append("up:" + id)
	_build()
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


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.03, 0.05, 0.93)
	bg.size = Vector2(480, 270)
	add_child(bg)
	_label(Vector2(8, 2), Vector2(464, 20), C_GOLD).text = "錬成所　↑↓選ぶ　Q・W種類　E錬成/装備　Dとじる"
	for i in ROWS:
		_rows.append(_label(Vector2(8, 26 + i * 22), Vector2(188, 22)))
		var ic := TextureRect.new()
		ic.position = Vector2(200, 24 + i * 22)
		ic.size = Vector2(24, 24)
		ic.scale = Vector2(0.85, 0.85)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(ic)
		_row_icons.append(ic)
	_name = _label(Vector2(230, 26), Vector2(244, 22), C_GOLD)
	_desc = _label(Vector2(230, 46), Vector2(246, 60))
	_desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_desc.add_theme_constant_override("line_spacing", -2)
	for i in 5:
		_costs.append(_label(Vector2(230, 108 + i * 19), Vector2(246, 20)))
	_state = _label(Vector2(230, 204), Vector2(246, 22), C_GOLD)
	_state.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_bag = _label(Vector2(8, 228), Vector2(464, 42))
	_bag.add_theme_constant_override("line_spacing", -3)


func _refresh() -> void:
	_top = clampi(_top, _index - ROWS + 1, _index)
	for i in ROWS:
		var k := _top + i
		if k >= _ids.size():
			_rows[i].text = ""
			_row_icons[i].texture = null
			continue
		var id: String = _ids[k]
		var item: Dictionary = _item(id)
		var mark := "　"
		if id.begins_with("up:"):
			var lv := Game.sub_level(id.substr(3))
			_rows[i].text = "%s　 %s%s" % ["＞" if k == _index else "　", item["name"], "" if lv <= 0 else " Lv%d" % lv]
			_row_icons[i].texture = load("res://assets/icons/sub_%s.png" % id.substr(3))
			_rows[i].add_theme_color_override("font_color", C_GOLD if k == _index else (C_TEXT if lv > 0 else C_DIM))
			continue
		if Game.equipped.get(item["slot"], "") == id:
			mark = "装"
		elif Game.owned.has(id):
			mark = "持"
		_rows[i].text = "%s%s %s" % ["＞" if k == _index else "　", mark, item["name"]]
		_row_icons[i].texture = load("res://assets/icons/%s.png" % id) if ResourceLoader.exists("res://assets/icons/%s.png" % id) else null
		var color := C_TEXT if (Game.owned.has(id) or Game.can_craft(id)) else C_DIM
		_rows[i].add_theme_color_override("font_color", C_GOLD if k == _index else color)

	var sel: String = _ids[_index]
	_bag.text = "お金 %d　残り火 %d\n%d／%d こ 持っている（素材は I の持ち物で見られる）" % [Game.gold, Game.souls, Game.owned.size(), Game.EQUIPMENT.size()]
	if sel.begins_with("up:"):
		_refresh_upgrade(sel.substr(3))
		return
	var it: Dictionary = Game.EQUIPMENT[sel]
	_name.text = "%s（%s）" % [it["name"], Game.SLOTS[it["slot"]]]
	_desc.text = "効果：" + it["desc"]
	var lines := []
	lines.append(["お金 %d（今 %d）" % [it.get("gold", 0), Game.gold], Game.gold >= int(it.get("gold", 0))])
	if int(it.get("souls", 0)) > 0:
		lines.append(["残り火 %d（今 %d）" % [it["souls"], Game.souls], Game.souls >= int(it["souls"])])
	for m in it.get("mats", {}):
		lines.append(["%s %d（今 %d）" % [Game.MATERIALS[m], it["mats"][m], Game.material_count(m)], Game.material_count(m) >= int(it["mats"][m])])
	for i in _costs.size():
		if i < lines.size() and not Game.owned.has(sel):
			_costs[i].text = lines[i][0]
			_costs[i].add_theme_color_override("font_color", C_OK if lines[i][1] else C_BAD)
		else:
			_costs[i].text = ""
	if Game.equipped.get(it["slot"], "") == sel:
		_state.text = "装備中（E：はずす）"
	elif Game.owned.has(sel):
		_state.text = "持っている（E：装備する）"
	elif Game.can_craft(sel):
		_state.text = "E：錬成する"
	else:
		_state.text = "素材かお金が足りない"


func _input(event: InputEvent) -> void:
	if event is InputEventMouse or not event.is_pressed():
		return
	get_viewport().set_input_as_handled()
	var key := (event as InputEventKey).physical_keycode if event is InputEventKey else KEY_NONE
	if key == KEY_W or key == KEY_Q or key == KEY_TAB:
		_jump(-1 if key == KEY_Q else 1)
		_refresh()
		return
	if event.is_action_pressed("ui_down", true) or event.is_action_pressed("menu_down", true):
		_index = (_index + 1) % _ids.size()
		Game.sfx("ui", -10.0)
	elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("menu_up", true):
		_index = (_index - 1 + _ids.size()) % _ids.size()
		Game.sfx("ui", -10.0)
	elif event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		var id: String = _ids[_index]
		if id.begins_with("up:"):
			if Game.upgrade_sub(id.substr(3)):
				Game.sfx("clang", -2.0, 0.0)
				Game.sfx("skill", -6.0)
			else:
				Game.sfx("ui", -4.0, 0.0)
		elif Game.owned.has(id):
			Game.toggle_equip(id)
			Game.sfx("ui", -4.0)
		elif Game.craft(id):
			Game.sfx("clang", -2.0, 0.0)
			Game.sfx("skill", -6.0)
		else:
			Game.sfx("ui", -4.0, 0.0)
		_fix_player()
	elif event.is_action_pressed("roll") or event.is_action_pressed("pause"):
		get_tree().paused = false
		queue_free()
		return
	_refresh()


## 最大HPが変わったとき、今のHPがはみ出さないようにする
func _fix_player() -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		p.hp = minf(p.hp, Game.max_hp())
		p.stamina = minf(p.stamina, Game.max_stamina())


## 次（dir=+1）／前（-1）の種類（剣→よろい→盾…）の先頭へとぶ
func _jump(dir: int) -> void:
	var slot: String = _item(_ids[_index])["slot"]
	var i := _index
	if dir > 0:
		while i < _ids.size() and _item(_ids[i])["slot"] == slot:
			i += 1
		_index = 0 if i >= _ids.size() else i
	else:
		while i > 0 and _item(_ids[i - 1])["slot"] == slot:
			i -= 1                                  # いまの種類の先頭
		if i == _index:                             # もう先頭にいたら、前の種類の先頭へ
			i = (i - 1 + _ids.size()) % _ids.size()
			var prev: String = _item(_ids[i])["slot"]
			while i > 0 and _item(_ids[i - 1])["slot"] == prev:
				i -= 1
		_index = i
	_top = _index
	Game.sfx("ui", -8.0)


## 一覧の1行ぶんの情報。装備は EQUIPMENT、サブ武器の改造（up:◯◯）は SUBWEAPONS から作る
func _item(id: String) -> Dictionary:
	if id.begins_with("up:"):
		return {"slot": "sub", "name": Game.SUBWEAPONS[id.substr(3)]["name"]}
	return Game.EQUIPMENT[id]


## サブ武器の改造の、右がわの表示
func _refresh_upgrade(id: String) -> void:
	var info: Dictionary = Game.SUBWEAPONS[id]
	var lv := Game.sub_level(id)
	_name.text = "%s（サブ武器の改造）" % info["name"]
	for c in _costs:
		c.text = ""
	if lv <= 0:
		_desc.text = info["desc"]
		_state.text = "まだ持っていない（宝箱にある）"
		return
	if lv >= 3:
		_desc.text = "Lv3（最大）。これ以上は改造できない"
		_state.text = "改造は終わっている"
		return
	_desc.text = "Lv%d → Lv%d：%s" % [lv, lv + 1, info["up"][lv - 1]]
	var cost := Game.upgrade_cost(id)
	var lines := [["お金 %d（今 %d）" % [cost.get("gold", 0), Game.gold], Game.gold >= int(cost.get("gold", 0))]]
	for m in cost.get("mats", {}):
		lines.append(["%s %d（今 %d）" % [Game.MATERIALS[m], cost["mats"][m], Game.material_count(m)], Game.material_count(m) >= int(cost["mats"][m])])
	for i in lines.size():
		_costs[i].text = lines[i][0]
		_costs[i].add_theme_color_override("font_color", C_OK if lines[i][1] else C_BAD)
	_state.text = "E：改造する" if Game.can_upgrade(id) else "素材かお金が足りない"
