extends CanvasLayer
## 錬成の画面。鍛冶屋に話しかけると開く。上にタブがならび、種類ごとに分かれている。
## Q・W か 左右キー：タブを切りかえる　↑↓：選ぶ　E／Enter／A：錬成する（持っている物は 装備する／はずす）　D／Esc：とじる
##
## タブ：武器・よろい・盾・かぶと・くつ・アクセサリー … 装備（scripts/core/items.gd の EQUIPMENT。安い順にならぶ）
## 　　　サブ武器 … サブ武器の改造（SUBWEAPONS）
## 　　　素材 … 錬成素材を作る（REFINED）。強い装備は、ここで作った錬成素材がないと作れない
## タブを足す・名前を変えるときは、下の TABS を直す。

const ROWS := 8  # 一度に見える行数
const C_TEXT := Color(0.9, 0.88, 0.8)
const C_GOLD := Color(0.95, 0.78, 0.4)
const C_DIM := Color(0.55, 0.53, 0.5)
const C_BAD := Color(0.85, 0.45, 0.4)
const C_OK := Color(0.6, 0.9, 0.6)
## タブ：[画面に出す名前, 中身]。中身は EQUIPMENT の slot の名前か、"sub"（サブ武器の改造）、"refine"（素材の錬成）
const TABS := [["武器", "weapon"], ["よろい", "armor"], ["盾", "shield"], ["かぶと", "helmet"], ["くつ", "shoes"], ["アクセ", "accessory"], ["サブ武器", "sub"], ["素材", "refine"]]

static var last_tab := 0          # 前に開いていたタブ（次に開いたときも同じタブから始める）

var _tab := 0
var _lists: Array = []            # タブごとの id のならび
var _pos: Array = []              # タブごとの、選んでいる行
var _ids: Array = []              # いまのタブのならび
var _index := 0
var _top := 0
var _tabs: Array[Label] = []
var _tab_mark: ColorRect
var _rows: Array[Label] = []
var _row_icons: Array[TextureRect] = []
var _more: Label
var _name: Label
var _desc: Label
var _costs: Array[Label] = []
var _cost_icons: Array[TextureRect] = []
var _state: Label
var _bag: Label


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_make_lists()
	for t in TABS:
		_pos.append(0)
	_build()
	_set_tab(clampi(last_tab, 0, TABS.size() - 1))
	get_tree().paused = true


## タブごとの一覧を作る（錬成すると中身が変わることがあるので、そのたびに作り直す）
func _make_lists() -> void:
	_lists.clear()
	for t in TABS:
		var kind: String = t[1]
		var ids := []
		if kind == "sub":
			# 手に入れたサブ武器だけ出す（まだ見つけていない物を見せるとネタバレになるため）
			for id in Game.SUBWEAPONS:
				if Game.sub_level(id) > 0:
					ids.append(id)
		elif kind == "refine":
			ids = Game.REFINED.keys()
		else:
			for id in Game.EQUIPMENT:
				if Game.EQUIPMENT[id]["slot"] == kind and Game.craft_visible(id):
					ids.append(id)
			# 安い順（＝だいたい弱い順）にならべる。同じ値段なら items.gd に書いた順
			var order: Array = Game.EQUIPMENT.keys()
			ids.sort_custom(func(a, b):
				var ga := int(Game.EQUIPMENT[a].get("gold", 0))
				var gb := int(Game.EQUIPMENT[b].get("gold", 0))
				return ga < gb if ga != gb else order.find(a) < order.find(b))
		_lists.append(ids)


func _label(pos: Vector2, size: Vector2, color := C_TEXT) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.clip_text = true
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l


func _icon(pos: Vector2, s: float) -> TextureRect:
	var ic := TextureRect.new()
	ic.position = pos
	ic.size = Vector2(24, 24)
	ic.scale = Vector2(s, s)
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(ic)
	return ic


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.03, 0.05, 0.97)
	bg.size = Vector2(480, 270)
	add_child(bg)
	_label(Vector2(8, 1), Vector2(60, 20), C_GOLD).text = "錬成所"
	_label(Vector2(70, 1), Vector2(404, 20), C_DIM).text = "Q・W／左右：タブ　E：決定　D：とじる"
	# タブ（名前の長さに合わせて横にならべる）
	var line := ColorRect.new()
	line.color = Color(0.95, 0.78, 0.4, 0.5)
	line.position = Vector2(6, 40)
	line.size = Vector2(468, 1)
	add_child(line)
	_tab_mark = ColorRect.new()
	_tab_mark.color = Color(0.95, 0.78, 0.4, 0.22)
	add_child(_tab_mark)
	var x := 8.0
	for t in TABS:
		var w: float = String(t[0]).length() * 16.0 + 12.0
		var l := _label(Vector2(x, 20), Vector2(w, 20))
		l.text = t[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_tabs.append(l)
		x += w + 2.0
	# 左：一覧
	for i in ROWS:
		_rows.append(_label(Vector2(8, 44 + i * 20), Vector2(214, 22)))
		_row_icons.append(_icon(Vector2(28, 44 + i * 20), 0.8))     # アイコンは「＞」と名前のあいだ
	_more = _label(Vector2(8, 206), Vector2(216, 20), C_DIM)
	# 右：選んだ物の説明と値段
	var split := ColorRect.new()
	split.color = Color(0.95, 0.78, 0.4, 0.25)
	split.position = Vector2(226, 46)
	split.size = Vector2(1, 178)
	add_child(split)
	_name = _label(Vector2(234, 44), Vector2(242, 22), C_GOLD)
	_desc = _label(Vector2(234, 62), Vector2(242, 46))
	_desc.clip_text = false
	_desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_desc.add_theme_constant_override("line_spacing", -2)
	for i in 6:
		_cost_icons.append(_icon(Vector2(234, 110 + i * 16), 0.66))
		_costs.append(_label(Vector2(252, 108 + i * 16), Vector2(224, 20)))
	_state = _label(Vector2(234, 206), Vector2(242, 22), C_GOLD)
	_bag = _label(Vector2(8, 227), Vector2(464, 44))
	_bag.add_theme_constant_override("line_spacing", -3)


func _kind() -> String:
	return TABS[_tab][1]


func _set_tab(t: int) -> void:
	_pos[_tab] = _index
	_tab = (t + TABS.size()) % TABS.size()
	last_tab = _tab
	_ids = _lists[_tab]
	_index = clampi(_pos[_tab], 0, maxi(0, _ids.size() - 1))
	_top = maxi(0, _index - ROWS + 1)
	for i in _tabs.size():
		_tabs[i].add_theme_color_override("font_color", C_GOLD if i == _tab else C_DIM)
	_tab_mark.position = _tabs[_tab].position
	_tab_mark.size = _tabs[_tab].size
	_refresh()


func _refresh() -> void:
	_top = clampi(_top, maxi(0, _index - ROWS + 1), _index)
	var kind := _kind()
	for i in ROWS:
		var k := _top + i
		if k >= _ids.size():
			_rows[i].text = ""
			_row_icons[i].texture = null
			continue
		var id: String = _ids[k]
		var cur := "＞" if k == _index else "　"
		var color := C_TEXT
		if kind == "sub":
			var lv := Game.sub_level(id)
			_rows[i].text = "%s　　%s%s" % [cur, Game.SUBWEAPONS[id]["name"], "" if lv <= 0 else " Lv%d" % lv]
			_row_icons[i].texture = load("res://assets/icons/sub_%s.png" % id)
			color = C_TEXT if lv > 0 else C_DIM
		elif kind == "refine":
			_rows[i].text = "%s　　%s ×%d" % [cur, Game.MATERIALS[id], Game.material_count(id)]
			_row_icons[i].texture = _tex(id)
			color = C_TEXT if Game.can_refine(id) else C_DIM
		else:
			var mark := ""
			if Game.is_equipped(id):
				mark = " 装"
			elif Game.owned.has(id):
				mark = " 持"
			_rows[i].text = "%s　　%s%s" % [cur, Game.EQUIPMENT[id]["name"], mark]
			_row_icons[i].texture = _tex(id)
			color = C_TEXT if (Game.owned.has(id) or Game.can_craft(id)) else C_DIM
		_rows[i].add_theme_color_override("font_color", C_GOLD if k == _index else color)
	if _ids.is_empty():   # いまはサブ武器のタブだけ：まだ1つも持っていないとき
		_more.text = ""
		_name.text = "サブ武器（改造）"
		_desc.text = "まだ1つも持っていない。\n手に入れると、ここで改造できる"
		_show_cost({})
		_state.text = ""
		_bag.text = "お金 %d　残り火 %d" % [Game.gold, Game.souls]
		return
	_more.text = "%d／%d%s" % [_index + 1, _ids.size(), "　↓ つづきあり" if _top + ROWS < _ids.size() else ""]

	var sel: String = _ids[_index]
	var have := 0
	for id in Game.EQUIPMENT:
		if Game.owned.has(id) and Game.EQUIPMENT[id]["slot"] == kind:
			have += 1
	var count := "" if kind == "sub" or kind == "refine" else "　%s %d／%d" % [TABS[_tab][0], have, _ids.size()]
	_bag.text = "お金 %d　残り火 %d%s\n「錬・」は錬成素材。「素材」タブで作れる" % [Game.gold, Game.souls, count]
	if kind == "sub":
		_refresh_upgrade(sel)
	elif kind == "refine":
		_refresh_refine(sel)
	else:
		_refresh_equipment(sel)


func _tex(id: String) -> Texture2D:
	var path := "res://assets/icons/%s.png" % id
	return load(path) if ResourceLoader.exists(path) else null


## 値段の行を出す。cost＝{"gold": お金, "souls": 残り火, "mats": {素材: 数}}
func _show_cost(cost: Dictionary) -> void:
	var lines := []   # [アイコン, 文, 足りているか]
	var g := int(cost.get("gold", 0))
	var s := int(cost.get("souls", 0))
	var mats: Dictionary = cost.get("mats", {})
	var before: String = cost.get("from", "")
	if s > 0 and mats.size() + (0 if before == "" else 1) > 4:      # 行が足りないときは、お金と残り火を1行にまとめる
		lines.append(["gold", "お金 %d・残り火 %d" % [g, s], Game.gold >= g and Game.souls >= s])
	else:
		if g > 0:
			lines.append(["gold", "お金 %d（今 %d）" % [g, Game.gold], Game.gold >= g])
		if s > 0:
			lines.append(["souls", "残り火 %d（今 %d）" % [s, Game.souls], Game.souls >= s])
	if before != "":
		lines.append([before, "%s（育てる）" % Game.EQUIPMENT[before]["name"], Game.owned.has(before)])
	for m in mats:
		var need := int(mats[m])
		var mat_name: String = ("錬・" if Game.REFINED.has(m) else "") + Game.MATERIALS[m]
		lines.append([m, "%s %d（今 %d）" % [mat_name, need, Game.material_count(m)], Game.material_count(m) >= need])
	for i in _costs.size():
		if i < lines.size():
			_cost_icons[i].texture = _tex(lines[i][0])
			_costs[i].text = lines[i][1]
			_costs[i].add_theme_color_override("font_color", C_OK if lines[i][2] else C_BAD)
		else:
			_cost_icons[i].texture = null
			_costs[i].text = ""


## 装備の、右がわの表示
func _refresh_equipment(id: String) -> void:
	var it: Dictionary = Game.EQUIPMENT[id]
	_name.text = it["name"] + Elements.tag_of("weapon", id)      # 属性のある剣は〔火〕などを付ける（scripts/core/elements.gd）
	_desc.text = it["desc"]
	if WeaponTraits.TRAITS.has(id):      # 武器は、いちばん下に個性とふりの速さを出す（weapon_traits.gd）
		_bag.text = "お金 %d　残り火 %d　ふり：%s\n個性：%s" % [Game.gold, Game.souls, WeaponTraits.pace(id)[0], WeaponTraits.TRAITS[id][1]]
	_show_cost({} if Game.owned.has(id) else it)
	if Game.is_equipped(id):
		_state.text = "装備中（E：はずす）"
	elif Game.owned.has(id):
		_state.text = "持っている（E：装備する）"
	elif Game.can_craft(id):
		_state.text = "E：錬成する"
	else:
		_state.text = "素材かお金が足りない"


## 素材の錬成の、右がわの表示
func _refresh_refine(id: String) -> void:
	var uses := 0
	for e in Game.EQUIPMENT:
		if Game.EQUIPMENT[e].get("mats", {}).has(id):
			uses += 1
	var mats := 0
	for r in Game.REFINED:
		if Game.REFINED[r]["mats"].has(id):
			mats += 1
	_name.text = "%s　×%d" % [Game.MATERIALS[id], Game.material_count(id)]
	_desc.text = "錬成素材。装備 %d種%s に使う" % [uses, "" if mats == 0 else "と、ほかの錬成素材 %d種" % mats]
	_show_cost(Game.REFINED[id])
	_state.text = "E：1つ作る" if Game.can_refine(id) else "素材かお金が足りない"


## サブ武器の改造の、右がわの表示
func _refresh_upgrade(id: String) -> void:
	var info: Dictionary = Game.SUBWEAPONS[id]
	var lv := Game.sub_level(id)
	_name.text = "%s（改造）" % info["name"]
	_show_cost({})
	if lv <= 0:
		_desc.text = info["more"]
		_state.text = "まだ持っていない（宝箱にある）"
		return
	if lv >= 3:
		_desc.text = "Lv3（最大）。これ以上は改造できない"
		_state.text = "改造は終わっている"
		return
	_desc.text = "Lv%d » Lv%d：%s" % [lv, lv + 1, info["up"][lv - 1]]
	_show_cost(Game.upgrade_cost(id))
	_state.text = "E：改造する" if Game.can_upgrade(id) else "素材かお金が足りない"


func _input(event: InputEvent) -> void:
	if event is InputEventMouse or not event.is_pressed():
		return
	get_viewport().set_input_as_handled()
	var key := (event as InputEventKey).physical_keycode if event is InputEventKey else KEY_NONE
	if key == KEY_W or key == KEY_TAB or event.is_action_pressed("ui_right"):
		Game.sfx("ui", -8.0)
		_set_tab(_tab + 1)
		return
	if key == KEY_Q or event.is_action_pressed("ui_left"):
		Game.sfx("ui", -8.0)
		_set_tab(_tab - 1)
		return
	var empty := _ids.is_empty()   # 何もないタブでは、上下と決定は何もしない（とじる・タブ切りかえだけ）
	if empty and not (event.is_action_pressed("roll") or event.is_action_pressed("pause")):
		return
	if event.is_action_pressed("ui_down", true) or event.is_action_pressed("menu_down", true):
		_index = (_index + 1) % _ids.size()
		if _index == 0:
			_top = 0
		Game.sfx("ui", -10.0)
	elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("menu_up", true):
		_index = (_index - 1 + _ids.size()) % _ids.size()
		Game.sfx("ui", -10.0)
	elif event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		var id: String = _ids[_index]
		var kind := _kind()
		var done := false
		if kind == "sub":
			done = Game.upgrade_sub(id)
		elif kind == "refine":
			done = Game.refine(id)
		elif Game.owned.has(id):
			Game.toggle_equip(id)
			Game.sfx("ui", -4.0)
			_fix_player()
			_refresh()
			return
		else:
			done = Game.craft(id)
			if done:              # 指輪を育てると、一覧の中身が変わる。選んでいる物はそのまま
				_make_lists()
				_ids = _lists[_tab]
				_index = maxi(0, _ids.find(id))
		if done:
			Game.sfx("clang", -2.0, 0.0)
			Game.sfx("skill", -6.0)
		else:
			Game.sfx("ui", -4.0, 0.0)
		_fix_player()
	elif event.is_action_pressed("roll") or event.is_action_pressed("pause"):
		_close()
		return
	_refresh()


## とじる。少し待ってから時間を動かす（すぐ動かすと、とじるボタン（回避と同じ）で主人公が回避してしまう）
func _close() -> void:
	visible = false
	set_process_input(false)
	for i in 2:
		await get_tree().physics_frame
	get_tree().paused = false
	queue_free()


## 最大HPが変わったとき、今のHPがはみ出さないようにする
func _fix_player() -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		p.hp = minf(p.hp, Game.max_hp())
		p.stamina = minf(p.stamina, Game.max_stamina())
