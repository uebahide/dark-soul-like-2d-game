extends CanvasLayer
## 錬成所。鍛冶屋に話しかけると開く。装備は「錬成の樹」（gear_tree.gd）の形でならび、作るときはハンマーで3回打つ（forge_hammer.gd）。
## Q・W：種類　矢印：選ぶ　E／Enter／A：錬成する（持っている物は 装備する／はずす）　R：目標にする　F：素材をさがしに行く／打ち直す　D／Esc：とじる
##
## 左＝樹、右＝着けた姿と 強さの前後、下＝説明と値段。足りない錬成素材は、もとの素材があれば一緒に作られる（Game.craft_plan）。
## タブを足す・名前を変えるときは、下の TABS を直す。

const C_TEXT := Color(0.9, 0.88, 0.8)
const C_GOLD := Color(0.95, 0.78, 0.4)
const C_DIM := Color(0.74, 0.71, 0.66)
const C_BAD := Color(1.0, 0.6, 0.53)
const C_CAN := Color(0.62, 1.0, 0.55)      # いま作れる物
## タブ：[画面に出す名前, 中身, しるしの絵]。中身は EQUIPMENT の slot の名前か、"sub"（サブ武器の改造）、"refine"（素材の錬成）
const TABS := [["武器", "weapon", "iron_sword"], ["よろい", "armor", "steel_armor"], ["盾", "shield", "iron_shield"], ["かぶと", "helmet", "iron_helm"], ["くつ", "shoes", "hide_shoes"],
	["アクセ", "accessory", "gold_ring"], ["サブ武器", "sub", "sub_boomerang"], ["素材", "refine", "ingot"]]
var TREE := Rect2(6, 34, 262, 117)       # 樹を見せる場所
const CELL := Vector2(46, 38)              # 樹の1ますの大きさ
const GRID_COLS := 5                       # サブ武器と素材の、横の数
var HERO := Rect2(272, 34, 82, 117)      # 着けた姿のわく
const STATS := Vector2(360, 34)            # 強さの前後
## 強さの行：[名前, Game から数字を出す時の名前, うしろに付く字]
const STAT_ROWS := [["攻撃", "atk", ""], ["防御", "defense", ""], ["軽減", "def", "％"], ["魔力", "mind", ""], ["HP", "hp", ""], ["MP", "mp", ""], ["スタミナ", "stamina", ""], ["足", "speed", "％"]]

static var last_tab := 0          # 前に開いていたタブ（次に開いたときも同じタブから始める）

var _tab := 0
var _lists: Array = []            # タブごとの id のならび
var _pos: Array = []              # タブごとの、選んでいる物
var _ids: Array = []              # いまのタブのならび
var _index := 0
var _cells: Array[Vector2i] = []  # _ids とおなじ順の、樹のます
var _scroll := Vector2.ZERO
var _can: Array[bool] = []        # _ids とおなじ順：いま作れるか
var _tab_can: Array[bool] = []    # タブごと：作れる物があるか
var _costs: Array = []            # 値段の行 [絵, 文, 足りているか, 一緒に作るか]
var _stats: Array = []            # [名前, 前, 後, うしろの字]
var _place: Dictionary = {}       # 足りない素材が出る所（Game.material_place）。"mat" も入れる
var _name: Label
var _desc: Label
var _state: Label
var _top: Control                 # 上のタブとお金
var _tree: Control
var _info: Control                # 右と下
var _hero_box: Control
var _hero: TextureRect
var _hero_tex: AtlasTexture
var _hammer: ForgeHammer
var _hammer_id := ""
var _t := 0.0
var _icons: Dictionary = {}     # id → 絵


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("smith_menu")
	_make_lists()
	for t in TABS:
		_pos.append("")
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
			for id in Game.REFINED:
				if Game.material_count(id) > 0 or Game.world_unlocked(Game.material_world(id)):
					ids.append(id)
		else:
			for id in GearTree.TREE:
				if Game.EQUIPMENT.has(id) and Game.EQUIPMENT[id]["slot"] == kind:
					ids.append(id)
		_lists.append(ids)


func _label(pos: Vector2, size: Vector2, color := C_TEXT) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.clip_text = true
	l.add_theme_color_override("font_color", color)
	add_child(l)
	return l


func _canvas(rect: Rect2, paint: Callable, clip := false) -> Control:
	var c := Control.new()
	c.position = rect.position
	c.size = rect.size
	c.clip_contents = clip
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.draw.connect(paint)
	add_child(c)
	return c


func _build() -> void:
	UiSkin.backdrop(self)      # 全画面のメニューの背景（どのメニューも同じ絵）
	_tree = _canvas(TREE, _draw_tree, true)
	_info = _canvas(Rect2(0, 0, 480, 270), _draw_info)
	_top = _canvas(Rect2(0, 0, 480, 34), _draw_top)
	# 着けた姿
	_hero_box = Control.new()
	_hero_box.position = HERO.position + Vector2(1, 1)
	_hero_box.size = HERO.size - Vector2(2, 2)
	_hero_box.clip_contents = true
	add_child(_hero_box)
	_hero_tex = AtlasTexture.new()
	_hero_tex.region = Rect2(0, 0, 128, 96)      # 主人公の1コマの大きさ（tools/art/hero.py の W, H）
	_hero = TextureRect.new()
	_hero.texture = _hero_tex
	_hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hero.stretch_mode = TextureRect.STRETCH_SCALE
	_hero.size = Vector2(256, 192)
	_hero.position = Vector2(31, 107) - Vector2(64, 90) * 2.0     # 足もとを わくの下に合わせる
	var look := ShaderMaterial.new()
	look.shader = load("res://assets/shaders/player_look.gdshader")
	_hero.material = look
	_hero_box.add_child(_hero)
	# 下：名前・説明
	_name = _label(Vector2(10, 150), Vector2(210, 20), C_GOLD)
	_state = _label(Vector2(196, 150), Vector2(274, 20))
	_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_desc = _label(Vector2(10, 165), Vector2(462, 38))
	_desc.clip_text = false
	_desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_desc.add_theme_constant_override("line_spacing", -6)


func _kind() -> String:
	return TABS[_tab][1]


func _is_gear() -> bool:
	return _kind() != "sub" and _kind() != "refine"


func _set_tab(t: int) -> void:
	if not _ids.is_empty():
		_pos[_tab] = _ids[_index]
	_tab = (t + TABS.size()) % TABS.size()
	last_tab = _tab
	_ids = _lists[_tab]
	_index = maxi(0, _ids.find(_pos[_tab]))
	if _pos[_tab] == "" and _is_gear():     # はじめは、いま着けている物から
		for i in _ids.size():
			if Game.is_equipped(_ids[i]):
				_index = i
	_cells.clear()
	for i in _ids.size():
		_cells.append(GearTree.cell(_ids[i]) if _is_gear() else Vector2i(i % GRID_COLS, i / GRID_COLS))
	_refresh()
	_scroll = _scroll_want()


## いま作れる（改造できる）か。もう持っている装備は数えない
func _can_make(id: String, kind: String) -> bool:
	if kind == "sub":
		return Game.can_upgrade(id)
	if kind == "refine":
		return Game.can_refine(id)
	return not Game.owned.has(id) and not Game.craft_secret(id) and Game.can_craft(id)


func _refresh() -> void:
	_tab_can.clear()
	for i in TABS.size():
		_tab_can.append(_lists[i].any(func(id): return _can_make(id, TABS[i][1])))
	_can.clear()
	for id in _ids:
		_can.append(_can_make(id, _kind()))
	_costs.clear()
	_stats.clear()
	_place = {}
	_hero_box.visible = _is_gear()
	_state.add_theme_color_override("font_color", C_DIM)
	if _ids.is_empty():   # サブ武器のタブだけ：まだ1つも持っていないとき
		_name.text = "サブ武器（改造）"
		_desc.text = "まだ1つも持っていない。\n手に入れると、ここで改造できる"
		_state.text = ""
	elif _kind() == "sub":
		_refresh_upgrade(_ids[_index])
	elif _kind() == "refine":
		_refresh_refine(_ids[_index])
	else:
		_refresh_equipment(_ids[_index])
	for c in [_top, _tree, _info]:
		c.queue_redraw()


## アイコン。_draw で使う絵は、持っておかないと消えて白い四角になる
func _tex(id: String) -> Texture2D:
	if not _icons.has(id):
		_icons[id] = load("res://assets/icons/%s.png" % id)
	return _icons[id]


func _say_state(text: String, good := false) -> void:
	_state.text = text
	_state.add_theme_color_override("font_color", C_CAN if good else C_DIM)


## 値段の行を作る。足りない錬成素材で、一緒に作れる物は「＋」を付ける
func _show_cost(cost: Dictionary, before := "") -> void:
	var plan := Game.craft_plan(cost)
	if before != "":
		_costs.append([before, "育てる", Game.owned.has(before), false])
	for m in cost.get("mats", {}):
		var need := int(cost["mats"][m])
		var made: int = plan["make"].get(m, 0)
		var together: bool = made > 0 and Game.REFINED[m]["mats"].keys().all(func(r): return not plan["short"].has(r))
		_costs.append([m, "%d/%d" % [Game.material_count(m), need], Game.material_count(m) >= need or together, together])
	if plan["gold"] > 0:
		_costs.append(["gold", str(plan["gold"]), Game.gold >= plan["gold"], false])
	if plan["souls"] > 0:
		_costs.append(["souls", str(plan["souls"]), Game.souls >= plan["souls"], false])
	for m in plan["short"]:       # 足りない素材が出る所を 1つ
		_place = Game.material_place(m)
		if not _place.is_empty():
			_place["mat"] = m
			break


## 足りないときの言葉
func _say_short(cost: Dictionary) -> void:
	if not _place.is_empty():
		_say_state("F：%sを さがしに行く" % Game.MATERIALS[_place["mat"]])
	elif Game.craft_plan(cost)["short"].is_empty():
		_say_state("お金か残り火が足りない")
	else:
		_say_state("素材が足りない")


## 装備の、右と下の表示
func _refresh_equipment(id: String) -> void:
	var it: Dictionary = Game.EQUIPMENT[id]
	var secret := Game.craft_secret(id)
	# 着けた姿と、強さの前後
	var after := _worn_with(id) if not secret else Game.equipped
	Game.apply_look(_hero.material as ShaderMaterial, after)
	_hero_tex.atlas = Game.hero_texture(after)
	var a := _numbers(Game.equipped)
	var b := _numbers(after)
	for i in STAT_ROWS.size():
		_stats.append([STAT_ROWS[i][0], a[i], b[i], STAT_ROWS[i][2]])
	if secret:
		_name.text = "？？？"
		_desc.text = "前の指輪を育てると、作れるようになる" if it.has("from") and Game.world_unlocked(Game.material_world(it["mats"].keys()[-1])) else "まだ見たことのない素材で作る装備"
		_say_state("まだ作れない")
		return
	_name.text = it["name"] + Elements.tag_of("weapon", id)      # 属性のある剣は〔火〕などを付ける（scripts/core/elements.gd）
	_desc.text = it["desc"]
	if WeaponTraits.TRAITS.has(id):      # 武器は、2行目に個性とふりの速さ（weapon_traits.gd）
		_desc.text += "\nふり：%s　%s" % [WeaponTraits.pace(id)[0], WeaponTraits.TRAITS[id][1]]
	if Game.owned.has(id):
		_say_state("E：はずす" if Game.is_equipped(id) else "E：装備する", not Game.is_equipped(id))
		if Game.grade_of(id) < 2:
			_state.text += "　F：打ち直す"
			_show_cost(Game.reforge_cost(id))
		return
	if Game._grown(id):
		_say_state("育てて、次の指輪になった")
		return
	var cost := Game.craft_cost(id)
	_show_cost(cost, it.get("from", ""))
	if Game.can_craft(id):
		_say_state("E：錬成する", true)
	else:
		_say_short(cost)


## その装備を着けたときの、装備の組み合わせ
func _worn_with(id: String) -> Dictionary:
	if Game.is_equipped(id):
		return Game.equipped
	var keep := Game.equipped
	Game.equipped = keep.duplicate()
	var from: String = Game.EQUIPMENT[id].get("from", "")
	if from != "" and not Game.owned.has(id):     # 育てる指輪は、前の指輪と入れかわる
		var s := Game.slot_of(from)
		if s != "":
			Game.equipped.erase(s)
	Game._put_on(id)
	var out := Game.equipped
	Game.equipped = keep
	return out


func _numbers(worn: Dictionary) -> Array:
	var keep := Game.equipped
	Game.equipped = worn
	var out := []
	for r in STAT_ROWS:
		match r[1]:
			"atk": out.append(Game.attack_power())
			"def": out.append(roundi(minf(Game.equip("def"), 0.8) * 100.0))
			"hp": out.append(roundi(Game.max_hp()))
			"mp": out.append(roundi(Game.max_mp()))
			"stamina": out.append(roundi(Game.max_stamina()))
			"speed": out.append(roundi((1.0 + Game.equip("speed")) * 100.0))
			"defense": out.append(Game.defense_total())
			"mind": out.append(Game.magic_total())
	Game.equipped = keep
	return out


## 素材の錬成の表示
func _refresh_refine(id: String) -> void:
	var uses := 0
	for e in Game.EQUIPMENT:
		if Game.EQUIPMENT[e].get("mats", {}).has(id):
			uses += 1
	_name.text = Game.MATERIALS[id]
	_desc.text = "錬成素材。装備 %d種に使う。\n装備を作るとき足りなければ、一緒に作られる" % uses
	_show_cost(Game.REFINED[id])
	if Game.can_refine(id):
		_say_state("E：1つ作る", true)
	else:
		_say_short(Game.REFINED[id])


## サブ武器の改造の表示
func _refresh_upgrade(id: String) -> void:
	var info: Dictionary = Game.SUBWEAPONS[id]
	var lv := Game.sub_level(id)
	_name.text = "%s（改造）" % info["name"]
	if lv >= 3:
		_desc.text = "Lv3（最大）。これ以上は改造できない"
		_say_state("改造は終わっている")
		return
	_desc.text = "Lv%d » Lv%d：%s" % [lv, lv + 1, info["up"][lv - 1]]
	_show_cost(Game.upgrade_cost(id))
	if Game.can_upgrade(id):
		_say_state("E：改造する", true)
	else:
		_say_short(Game.upgrade_cost(id))


# ---------------------------------------------------------------- 絵
func _font() -> Font:
	return _name.get_theme_font("font")


func _text(c: Control, at: Vector2, s: String, color: Color) -> float:
	c.draw_string(_font(), at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color)
	return _font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x


func _draw_top() -> void:
	for i in TABS.size():
		var box := Rect2(6 + i * 29, 3, 27, 27)
		_top.draw_style_box(UiSkin.box("slot_on" if i == _tab else "slot", 3, 3), box)
		_top.draw_texture_rect(_tex(TABS[i][2]), Rect2(box.position + Vector2(2, 2), Vector2(24, 24)), false, Color.WHITE if i == _tab else Color(0.6, 0.58, 0.62))
		if i == _tab:
			_top.draw_rect(Rect2(box.position.x + 2, 31, 23, 2), C_GOLD)
		if _tab_can[i]:           # 作れる物があるタブ
			_top.draw_rect(Rect2(box.position.x + 20, 4, 6, 6), Color(0.02, 0.08, 0.02))
			_top.draw_rect(Rect2(box.position.x + 21, 5, 4, 4), C_CAN)
	_text(_top, Vector2(244, 22), TABS[_tab][0], C_GOLD)
	_top.draw_texture_rect(_tex("gold"), Rect2(318, 8, 16, 16), false)
	_text(_top, Vector2(337, 22), str(Game.gold), C_TEXT)
	_top.draw_texture_rect(_tex("souls"), Rect2(400, 8, 16, 16), false)
	_text(_top, Vector2(419, 22), str(Game.souls), C_TEXT)


## 樹の、そのますのまん中
func _node_at(i: int) -> Vector2:
	return Vector2(_cells[i]) * CELL + Vector2(24, 21) - _scroll.round()


## 選んだ物が まん中に来るように、樹をずらす（はしは こえない）
func _scroll_want() -> Vector2:
	if _cells.is_empty():
		return Vector2.ZERO
	var far := Vector2.ZERO
	for c in _cells:
		far = far.max(Vector2(c))
	var most := (far * CELL + Vector2(48, 42) - TREE.size).max(Vector2.ZERO)
	return (Vector2(_cells[_index]) * CELL + Vector2(24, 21) - TREE.size * 0.5).clamp(Vector2.ZERO, most)


func _draw_tree() -> void:
	_tree.draw_rect(Rect2(Vector2.ZERO, TREE.size), Color(0, 0, 0, 0.3))
	if _is_gear():
		for i in _ids.size():             # 枝
			var from := _ids.find(GearTree.parent(_ids[i]))
			if from < 0:
				continue
			var a := _node_at(from) + Vector2(14, 0)
			var b := _node_at(i) - Vector2(14, 0)
			var has_it: bool = Game.owned.has(_ids[from]) or Game._grown(_ids[from])
			var c := C_GOLD if has_it else Color(0.4, 0.37, 0.42, 0.8)
			var mid := b.x - 8.0
			var w := 2.0 if has_it else 1.0
			_tree.draw_line(a, Vector2(mid, a.y), c, w)
			_tree.draw_line(Vector2(mid, a.y), Vector2(mid, b.y), c, w)
			_tree.draw_line(Vector2(mid, b.y), b, c, w)
	for i in _ids.size():
		var at := _node_at(i)
		if at.x < -20 or at.x > TREE.size.x + 20 or at.y < -20 or at.y > TREE.size.y + 20:
			continue
		var id: String = _ids[i]
		var gear := _is_gear()
		var box := Rect2(at - Vector2(14, 14), Vector2(28, 28))
		var secret := gear and Game.craft_secret(id)
		var mine: bool = Game.owned.has(id) if gear else true
		_tree.draw_style_box(UiSkin.box("slot_on" if gear and mine else "slot", 3, 3), box)
		var tone := Color.WHITE if mine or _can[i] else (Color(0.03, 0.03, 0.05, 0.85) if secret else Color(0.5, 0.5, 0.56))
		_tree.draw_texture_rect(_tex(("sub_" + id) if _kind() == "sub" else id), Rect2(at - Vector2(12, 12), Vector2(24, 24)), false, tone)
		if secret:
			_text(_tree, at + Vector2(-8, 6), "？", Color(0.55, 0.52, 0.58))
		if _can[i]:                       # いま作れる：緑のわくと「作」の札
			_tree.draw_rect(box.grow(0.5), Color(C_CAN, 0.65 + 0.35 * sin(_t * 5.0)), false, 1.0)
			_tag(at, "改" if _kind() == "sub" else "作", C_CAN, Color(0.04, 0.12, 0.05))
		elif gear and Game.is_equipped(id):
			_tag(at, "装", C_GOLD, Color(0.14, 0.08, 0.02))
		elif _kind() == "sub":
			_text(_tree, at + Vector2(6, 17), str(Game.sub_level(id)), C_GOLD)
		elif not gear:
			var n := str(Game.material_count(id))
			_tree.draw_string_outline(_font(), at + Vector2(14 - n.length() * 8, 16), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color(0, 0, 0, 0.9))
			_text(_tree, at + Vector2(14 - n.length() * 8, 16), n, C_TEXT)
		if gear and mine and Game.grade_of(id) < 0:      # ひび割れ
			_tree.draw_polyline(PackedVector2Array([at + Vector2(-11, -13), at + Vector2(-6, -7), at + Vector2(-9, -3), at + Vector2(-3, 3)]), C_BAD, 2.0)
		elif gear and mine:      # 出来ばえのしるし（点の数）
			for k in Game.grade_of(id):
				_tree.draw_rect(Rect2(at + Vector2(-12 + k * 6, -13), Vector2(5, 5)), Color(0.1, 0.06, 0.02))
				_tree.draw_rect(Rect2(at + Vector2(-11 + k * 6, -12), Vector2(3, 3)), C_GOLD)
		if gear and Game.goal_item == id:  # 目標の旗
			_tree.draw_rect(Rect2(at + Vector2(8, -18), Vector2(1, 11)), C_TEXT)
			_tree.draw_colored_polygon(PackedVector2Array([at + Vector2(9, -18), at + Vector2(17, -15), at + Vector2(9, -11)]), Color(1.0, 0.36, 0.3))
		if i == _index:
			_tree.draw_style_box(UiSkin.box("slot_sel", 9, 9), box.grow(3))
	# つづきがある方の しるし
	var far := _scroll_far()
	if _scroll.x > 2: _arrow(Vector2(4, TREE.size.y * 0.5), Vector2.LEFT)
	if _scroll.x < far.x - 2: _arrow(Vector2(TREE.size.x - 4, TREE.size.y * 0.5), Vector2.RIGHT)
	if _scroll.y > 2: _arrow(Vector2(TREE.size.x * 0.5, 4), Vector2.UP)
	if _scroll.y < far.y - 2: _arrow(Vector2(TREE.size.x * 0.5, TREE.size.y - 4), Vector2.DOWN)


func _scroll_far() -> Vector2:
	var far := Vector2.ZERO
	for c in _cells:
		far = far.max(Vector2(c))
	return (far * CELL + Vector2(48, 42) - TREE.size).max(Vector2.ZERO)


func _arrow(at: Vector2, dir: Vector2) -> void:
	var side := Vector2(-dir.y, dir.x)
	_tree.draw_colored_polygon(PackedVector2Array([at + dir * 3.0, at - dir * 3.0 + side * 6.0, at - dir * 3.0 - side * 6.0]), Color(C_GOLD, 0.6 + 0.4 * sin(_t * 4.0)))


func _tag(at: Vector2, s: String, back: Color, ink: Color) -> void:
	_tree.draw_rect(Rect2(at + Vector2(1, 1), Vector2(16, 15)), back)
	_text(_tree, at + Vector2(1, 14), s, ink)


func _draw_info() -> void:
	var gear := _is_gear()
	_info.draw_style_box(UiSkin.box("slot", 3, 3), HERO)
	if gear:
		for i in 5:                      # 足もとの明かり
			_info.draw_circle(HERO.position + Vector2(41, 97), 38.0 - i * 7.0, Color(1.0, 0.6, 0.25, 0.035))
		for i in _stats.size():
			var s: Array = _stats[i]
			var y: float = STATS.y + 13 + i * (14.6)
			var up: int = s[2] - s[1]
			_text(_info, Vector2(STATS.x, y), s[0], C_DIM)
			var c := C_TEXT if up == 0 else (C_CAN if up > 0 else C_BAD)
			var num := "%d%s" % [s[2], s[3]]
			if up != 0:
				if String(s[0]).length() < 4:      # 長い名前の行は、前の数字を出す場所がない
					_text(_info, Vector2(STATS.x + 58 - str(s[1]).length() * 8, y), str(s[1]), C_DIM)
				_info.draw_colored_polygon(PackedVector2Array([Vector2(STATS.x + 61, y - 10), Vector2(STATS.x + 66, y - 6), Vector2(STATS.x + 61, y - 2)]), C_DIM)
				_text(_info, Vector2(STATS.x + 70, y), num, c)
				var m := Vector2(STATS.x + 111, y - 6)      # 上がる・下がるの三角
				var d := -4.0 if up > 0 else 4.0
				_info.draw_colored_polygon(PackedVector2Array([m + Vector2(0, d), m + Vector2(4, -d * 0.6), m + Vector2(-4, -d * 0.6)]), c)
			else:
				_text(_info, Vector2(STATS.x + 70, y), num, c)
	elif not _ids.is_empty():
		var id: String = _ids[_index]
		_info.draw_texture_rect(_tex(("sub_" + id) if _kind() == "sub" else id), Rect2(HERO.position + Vector2(5, 30), Vector2(72, 72)), false)
		var rows := []
		if _kind() == "sub":
			var lv := Game.sub_level(id)
			rows = [["強さ", "Lv %d" % lv]] + ([["改造後", "Lv %d" % (lv + 1)]] if lv < 3 else [])
		else:
			rows = [["持ち数", "%d" % Game.material_count(id)]]
		for i in rows.size():
			_text(_info, Vector2(STATS.x, STATS.y + 44 + i * 22), rows[i][0], C_DIM)
			_text(_info, Vector2(STATS.x + 58, STATS.y + 44 + i * 22), rows[i][1], C_GOLD)
	# 値段：絵・名前・数を ならべ、入らなければ次の行へ
	var x := 10.0
	var y0 := 207.0
	if not _ids.is_empty():
		_info.draw_rect(Rect2(6, 206, 468, 48), Color(0, 0, 0, 0.38))
	if gear and not _ids.is_empty() and Game.owned.has(_ids[_index]):      # 持っている物：1行目に出来ばえ、下に打ち直しにいる物
		var g := Game.grade_of(_ids[_index])
		var col: Color = {-1: C_BAD, 0: C_DIM, 1: C_CAN, 2: C_GOLD}[g]
		var end := 10.0 + _text(_info, Vector2(10, y0 + 13), "出来ばえ：" + Game.grade_text(g), col)
		if g < 2:
			_text(_info, Vector2(end + 14, y0 + 13), "打ち直しに いる物：", C_DIM)
		y0 += 15.5
	for c in _costs:
		var nm: String = Game.MATERIALS.get(c[0], "")
		var wide: float = 20.0 + _wide(nm) + _wide(c[1]) + (4.0 if nm != "" else 0.0)
		if x + wide > 472.0:
			x = 10.0
			y0 += 15.5
		_cost_icon(c, Vector2(x, y0))
		if nm != "":
			_text(_info, Vector2(x + 19, y0 + 13), nm, C_TEXT if c[2] else C_DIM)
		var w := _wide(c[1])
		var cx := x + wide - w
		_text(_info, Vector2(cx, y0 + 13), c[1], C_CAN if c[2] else C_BAD)
		if not c[2]:                     # 足りない物は 下に線
			_info.draw_rect(Rect2(cx, y0 + 14, w, 1), C_BAD)
		x += wide + 12.0
	if gear and not _ids.is_empty() and _costs.size() > 0 and not Game.owned.has(_ids[_index]):
		var id: String = _ids[_index]
		if Game.owned.has(GearTree.parent(id)) and not Game.EQUIPMENT[id].has("from"):
			_info.draw_rect(Rect2(HERO.position + Vector2(2, 2), Vector2(78, 17)), Color(0.04, 0.12, 0.05, 0.9))
			_text(_info, HERO.position + Vector2(9, 16), "%d％引き" % roundi(GearTree.DISCOUNT * 100), C_CAN)
	_text(_info, Vector2(10, 267), "矢印：選ぶ　Q・W：種類%s　D：とじる" % ("　R：目標" if gear else ""), Color(C_DIM, 0.85))


func _wide(t: String) -> float:
	return _font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x


func _cost_icon(c: Array, at: Vector2) -> void:
	_info.draw_texture_rect(_tex(c[0]), Rect2(at, Vector2(16, 16)), false, Color.WHITE if c[2] else Color(0.62, 0.6, 0.64))
	if c[3]:                         # 一緒に作る素材
		_info.draw_rect(Rect2(at + Vector2(10, 9), Vector2(7, 7)), Color(0.03, 0.1, 0.03))
		_info.draw_rect(Rect2(at + Vector2(13, 10), Vector2(1, 5)), C_CAN)
		_info.draw_rect(Rect2(at + Vector2(11, 12), Vector2(5, 1)), C_CAN)


func _process(delta: float) -> void:
	_t += delta
	_hero_tex.region = Rect2((int(_t * 8.0) % 8) * 128, 0, 128, 96)      # 立ちポーズ
	_scroll = _scroll.lerp(_scroll_want(), 1.0 - exp(-delta * 14.0))
	_tree.queue_redraw()


# ---------------------------------------------------------------- 操作
## 樹の中を、その向きの いちばん近い物へ動く
func _move(dir: Vector2i) -> void:
	var best := -1
	var best_score := 1e9
	for i in _cells.size():
		var d := _cells[i] - _cells[_index]
		var along := d.x * dir.x + d.y * dir.y
		if along <= 0:
			continue
		var side := absi(d.x * dir.y) + absi(d.y * dir.x)
		var score := along + side * 2.2
		if dir.x > 0 and _is_gear() and GearTree.parent(_ids[i]) == _ids[_index]:      # 右は、枝の先を先に
			score -= 2.0
		if dir.x < 0 and _is_gear() and GearTree.parent(_ids[_index]) == _ids[i]:      # 左は、もとの枝へ
			score -= 20.0
		if score < best_score:
			best_score = score
			best = i
	if best >= 0:
		_index = best
		Game.sfx("ui", -10.0)


func _input(event: InputEvent) -> void:
	if event is InputEventMouse or not event.is_pressed():
		return
	get_viewport().set_input_as_handled()
	if _hammer != null:
		if not event.is_echo():
			_hammer.press(event)
		return
	var key := (event as InputEventKey).physical_keycode if event is InputEventKey else KEY_NONE
	if key == KEY_W or key == KEY_TAB or key == KEY_Q:
		Game.sfx("ui", -8.0)
		_set_tab(_tab + (-1 if key == KEY_Q else 1))
		return
	if event.is_action_pressed("roll") or event.is_action_pressed("pause"):
		_close()
		return
	if _ids.is_empty():   # 何もないタブでは、とじる・タブ切りかえだけ
		return
	var id: String = _ids[_index]
	if event.is_action_pressed("ui_right", true):
		_move(Vector2i.RIGHT)
	elif event.is_action_pressed("ui_left", true):
		_move(Vector2i.LEFT)
	elif event.is_action_pressed("ui_down", true) or event.is_action_pressed("menu_down", true):
		_move(Vector2i.DOWN)
	elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("menu_up", true):
		_move(Vector2i.UP)
	elif event.is_echo():
		return
	elif key == KEY_R:
		if _is_gear() and not Game.owned.has(id) and not Game.craft_secret(id) and not Game._grown(id):
			Game.set_goal(id)
			Game.sfx("ui", -4.0)
	elif key == KEY_F:
		if _is_gear() and Game.owned.has(id):
			if Game.can_reforge(id):
				_start_hammer(id)
				return
			Game.sfx("ui", -4.0, 0.0)
		elif not _place.is_empty():
			_go_look()
			return
	elif event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		_decide(id)
	_refresh()


func _decide(id: String) -> void:
	var done := false
	if _kind() == "sub":
		done = Game.upgrade_sub(id)
	elif _kind() == "refine":
		done = Game.refine(id)
	elif Game.owned.has(id):
		Game.toggle_equip(id)
		Game.sfx("ui", -4.0)
		_fix_player()
		return
	elif _can_make(id, _kind()):
		_start_hammer(id)
		return
	if done:
		Game.sfx("clang", -2.0, 0.0)
		Game.sfx("skill", -6.0)
	else:
		Game.sfx("ui", -4.0, 0.0)
	_fix_player()


## ハンマー打ちを始める。終わったら作る（持っている物なら 打ち直す）
func _start_hammer(id: String) -> void:
	_hammer_id = id
	_hammer = ForgeHammer.new()
	_hammer.icon = _tex(id)
	_hammer.title = Game.EQUIPMENT[id]["name"] + ("を 打ち直す" if Game.owned.has(id) else "を 錬成する")
	if Game.owned.has(id):
		_hammer.before = Game.grade_of(id)
		_hammer.results = [0, 1, 2].map(func(h): return Game.reforge_result(id, h))
	_hammer.done.connect(_hammer_done)
	_hammer.canceled.connect(_end_hammer)
	add_child(_hammer)
	Game.sfx("ui", -4.0)


func _end_hammer() -> void:
	if _hammer != null:
		_hammer.queue_free()
	_hammer = null
	_refresh()


func _hammer_done(grade: int) -> void:
	if Game.owned.has(_hammer_id):
		Game.reforge(_hammer_id, grade)
	elif Game.craft(_hammer_id, grade):
		_make_lists()
		_ids = _lists[_tab]
		_index = maxi(0, _ids.find(_hammer_id))
	_fix_player()
	_end_hammer()


## 足りない素材が出る所へ：この画面をとじて、かがり火の移動の画面を その場所に合わせて開く
func _go_look() -> void:
	var Travel: GDScript = load("res://scripts/ui/travel_menu.gd")
	Travel.want = _place["bonfire"]
	Game.sfx("ui", -4.0)
	await _close()
	Game.open_travel_menu()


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
