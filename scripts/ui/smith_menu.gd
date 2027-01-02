extends CanvasLayer
## 錬成所。鍛冶屋に話しかけると開く。装備は「錬成の樹」（gear_tree.gd）の形でならび、作るときはハンマーで3回打つ（forge_hammer.gd）。
## 左右：種類（上のタブ）　下：中へ　矢印：選ぶ（いちばん上で さらに上：タブへ。左右のはしで さらに：となりのタブ）　E／Enter／A：錬成する（持っている物は 装備する／はずす）　R：目標にする／持っている武器は 鍛える（＋1〜＋5）　F：素材をさがしに行く／打ち直す　D／Esc：とじる
##
## 左＝樹、右＝着けた姿と 強さの前後、下＝説明と値段。足りない錬成素材は、もとの素材があれば一緒に作られる（Game.craft_plan）。
## タブを足す・名前を変えるときは、下の TABS を直す。

const C_TEXT := Color(0.9, 0.88, 0.8)
const C_GOLD := Color(0.95, 0.78, 0.4)
const C_DIM := Color(0.74, 0.71, 0.66)
const C_BAD := Color(1.0, 0.6, 0.53)
const C_CAN := Color(0.62, 1.0, 0.55)      # いま作れる物
## タブ：[画面に出す名前, 中身, しるしの絵]。中身は EQUIPMENT の slot の名前か、"sub"（サブ武器の改造）、"refine"（素材の錬成）、"use"（消耗品）
const TABS := [["武器", "weapon", "iron_sword"], ["よろい", "armor", "steel_armor"], ["盾", "shield", "iron_shield"], ["かぶと", "helmet", "iron_helm"], ["くつ", "shoes", "hide_shoes"],
	["アクセ", "accessory", "gold_ring"], ["サブ武器", "sub", "sub_boomerang"], ["素材", "refine", "ingot"], ["消耗品", "use", "arrow_iron"]]
const TREE := Rect2(6, 36, 260, 112)       # 樹を見せる場所
const CELL := Vector2(46, 38)              # 樹の1ますの大きさ
const GRID_COLS := 5                       # サブ武器と素材の、横の数
const HERO := Rect2(270, 36, 82, 112)      # 着けた姿のわく
const STATS := Rect2(356, 36, 118, 166)    # 強さの前後
const INFO := Rect2(6, 152, 346, 50)       # 名前と説明
const MATS := Rect2(6, 206, 468, 46)       # 必要な素材
## 強さの行：[名前, Game から数字を出す時の名前, うしろに付く字]
const STAT_ROWS := [["攻撃", "atk", ""], ["防御", "defense", ""], ["軽減", "def", "％"], ["魔力", "mind", ""], ["HP", "hp", ""], ["MP", "mp", ""], ["スタミナ", "stamina", ""], ["足", "speed", "％"]]

const MAKE_PARTS := "E：素材を錬成する"
## はじめの骨の剣の案内（本体）："tour"＝画面の見方を1つずつ（_tour。中身は そこに足す）、"make"＝骨の剣を作らせる、"wear"＝着けさせる、"done"＝とじる、""＝ふつう。骨の剣ができるまで ほかの操作は受けない
var _guide := ""
var _step := 0                    # "tour" の何番めか
var _tour_steps: Array = []       # [明るくする所のならび, 言葉のならび, 札の左上]
var _on_tabs := true              # 上のタブの行にいる（左右でタブが動く）
var _guide_t := 0.0
var _guide_c: Control
var _no := 0.0                    # ちがうキーを押した直後に 光らせる残り時間
static var no_tour := false      # true の間は 骨の剣の案内を出さない（テスト用）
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
var _gain := ""                   # 鍛えると どれだけ強くなるか（値段の下に出す）
var _forging := false             # 下の値段が「鍛える」の値段か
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
var _box: RefineBox              # 小窓「素材を錬成する」
var _t := 0.0
var _dust: Array = []             # 背景の火の粉 [位置, 速さ, 明るさ]
var _back: Control
var _icons: Dictionary = {}     # id → 絵


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("smith_menu")
	_make_lists()
	for t in TABS:
		_pos.append("")
	_build()
	if no_tour:      # テスト
		pass
	elif Game.first_sword_quest():
		_guide = "tour"
		_pos[0] = "bone_sword"
		last_tab = 0
	elif not Tutor.quiet and not Tutor.seen("smith_tour"):      # 前から遊んでいる人にも、見方は1回だけ見せる
		_guide = "tour"
		last_tab = 0
	_set_tab(clampi(last_tab, 0, TABS.size() - 1))
	get_tree().paused = true
	if _guide != "":
		_guide_c = Control.new()
		_guide_c.size = Vector2(480, 270)
		_guide_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_guide_c.draw.connect(_draw_guide)
		add_child(_guide_c)
		_on_tabs = false
		_go_step(0)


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
		elif kind == "use":
			if Game.sub_level("bow") > 0:      # 矢は、弓を持っている人にだけ（ネタバレ防止）
				ids.append_array(Items.CONSUMABLES)
		elif kind == "refine":
			for id in Game.REFINED:
				if Items.CONSUMABLES.has(id):
					continue
				ids.append(id)      # 全部ならべる。行けないワールドの物は 影と「？」（_hidden_item）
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
	for i in 26:
		_dust.append([Vector2(randf() * 480.0, randf() * 270.0), Vector2(randf_range(-4, 4), randf_range(-16, -6)), randf_range(0.25, 0.8)])
	_back = _canvas(Rect2(0, 0, 480, 270), _draw_back)
	_info = _canvas(Rect2(0, 0, 480, 270), _draw_info)
	_tree = _canvas(TREE, _draw_tree, true)
	_top = _canvas(Rect2(0, 0, 480, 40), _draw_top)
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
	_hero.position = Vector2(31, 100) - Vector2(64, 90) * 2.0     # 足もとを わくの下に合わせる
	var look := ShaderMaterial.new()
	look.shader = load("res://assets/shaders/player_look.gdshader")
	_hero.material = look
	_hero_box.add_child(_hero)
	# 下：名前・説明
	_name = _label(INFO.position + Vector2(8, -4), Vector2(210, 20), C_GOLD)
	_state = _label(Vector2.ZERO, Vector2(200, 20))      # ボタンの言葉（絵は _draw_keys が描く）
	_state.visible = false
	_desc = _label(INFO.position + Vector2(8, 13), Vector2(INFO.size.x - 12, 38))
	_desc.clip_text = false
	_desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_desc.add_theme_constant_override("line_spacing", -4)


func _kind() -> String:
	return TABS[_tab][1]


func _is_gear() -> bool:
	return _kind() not in ["sub", "refine", "use"]


func _set_tab(t: int) -> void:
	if not _ids.is_empty():
		_pos[_tab] = _ids[_index]
	_tab = (t + TABS.size()) % TABS.size()
	last_tab = _tab
	_ids = _lists[_tab]
	_on_tabs = _on_tabs or _ids.is_empty()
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


## まだ見せない物か（影と「？」にする）。装備と、行けないワールドの錬成素材
func _hidden_item(id: String) -> bool:
	if _is_gear():
		return Game.craft_secret(id)
	return _kind() == "refine" and Game.material_count(id) <= 0 and not Game.world_unlocked(Game.material_world(id))


## いま作れる（改造できる）か。もう持っている装備は数えない
func _can_make(id: String, kind: String) -> bool:
	if kind == "sub":
		return Game.can_upgrade(id)
	if kind == "refine" or kind == "use":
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
	_forging = false
	_gain = ""
	_hero_box.visible = _is_gear()
	_state.add_theme_color_override("font_color", C_DIM)
	if _ids.is_empty() and _kind() == "use":
		_name.text = "消耗品"
		_desc.text = "使うと なくなる物を、ここで作れる。\nいま作れる物は、まだない"
		_state.text = ""
	elif _ids.is_empty():   # サブ武器：まだ1つも持っていないとき
		_name.text = "サブ武器（改造）"
		_desc.text = "まだ1つも持っていない。\n手に入れると、ここで改造できる"
		_state.text = ""
	elif _kind() == "sub":
		_refresh_upgrade(_ids[_index])
	elif _kind() == "refine" or _kind() == "use":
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


## 値段の行を作る。足りない錬成素材で、一緒に作れる物は「一緒に作る」と書く
func _show_cost(cost: Dictionary, before := "") -> void:
	var plan := Game.craft_plan(cost)
	if before != "":
		_costs.append([before, "育てる", Game.owned.has(before), false])
	for m in cost.get("mats", {}):
		var need := int(cost["mats"][m])
		var made: int = plan["make"].get(m, 0)
		var together: bool = made > 0 and Game.REFINED[m]["mats"].keys().all(func(r): return not plan["short"].has(r))
		var count := "%d/%d" % [Game.material_count(m), need]
		if together:      # 一緒に作る物は、字で言う（1つだけなら 数は書かない）
			count = "一緒に作る" if need == 1 else count + " 一緒に作る"
		_costs.append([m, count, Game.material_count(m) >= need or together, together])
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
		_say_state("F：素材を探しに行く")
	elif Game.craft_plan(cost)["short"].is_empty():
		_say_state("お金か経験値が足りない")
	else:
		_say_state("素材が足りない")
	if RefineBox.can_open(cost):      # 足りない錬成素材を、ここで作れる
		_state.text = MAKE_PARTS + "　" + _state.text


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
	_name.text = Game.gear_name(id) + Elements.tag_of("weapon", id)      # 属性のある剣は〔火〕などを付ける（scripts/core/elements.gd）
	_desc.text = it["desc"]
	if WeaponTraits.TRAITS.has(id):      # 武器は、2行目に個性（weapon_traits.gd）。ふりの速さは、強さの「魔力」の行のかわりに出す
		var words := Array(String(it["desc"]).split("、")).filter(func(w): return not w.begins_with("リーチ"))
		if Game.forge_level(id) > 0:
			words.insert(1, "鍛えて＋%d％" % roundi(Game.forge_level(id) * Game.FORGE_UP * 100.0))
		_desc.text = "、".join(PackedStringArray(words))      # リーチも 強さの行（スタミナのかわり）に出す
		var keep := Game.equipped
		var now := roundi(Game.reach() * 100.0)
		Game.equipped = after
		_stats[6] = ["リーチ", now, roundi(Game.reach() * 100.0), "％"]
		Game.equipped = keep
		_desc.text += "\n" + WeaponTraits.TRAITS[id][1]
		var old: String = Game.equipped.get("weapon", "")
		_stats[3] = ["ふり", WeaponTraits.pace(old)[0] if WeaponTraits.TRAITS.has(old) else "", WeaponTraits.pace(id)[0], ""]
	if Game.owned.has(id):
		_say_state("E：はずす" if Game.is_equipped(id) else "E：装備する", not Game.is_equipped(id))
		_forging = not Game.forge_cost(id).is_empty()
		if _forging:      # 武器：下には鍛える値段を出す（打ち直しの値段は、ハンマーの画面に出る）
			_state.text += "　R：鍛える"
			_show_cost(Game.forge_cost(id))
			_gain = _forge_gain(id)
		if Game.grade_of(id) < 2 and (not _forging or Game.can_reforge(id)):
			_state.text += "　F：打ち直す"
			if not _forging:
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
			"def": out.append(roundi(Game.armor_cut() * 100.0))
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
	if _hidden_item(id):
		_name.text = "？？？"
		_desc.text = "まだ見たことのない素材で作る 錬成素材"
		_say_state("まだ作れない")
		return
	var uses := 0
	for e in Game.EQUIPMENT:
		if Game.EQUIPMENT[e].get("mats", {}).has(id):
			uses += 1
	_name.text = Game.MATERIALS[id]
	_desc.text = "錬成素材。装備 %d種に使う。\n足りないときは、装備と一緒に作られる" % uses
	_show_cost(Game.REFINED[id])
	var arrow := Items.ARROWS.has(id)
	if arrow:
		_desc.text = "%s。\n1回で%d本できる" % [Items.ARROWS[id]["desc"], Game.REFINED[id]["make"]]
	if arrow and Game.material_count(id) >= Items.ARROW_MAX:
		_say_state("もう持てない")
	elif Game.can_refine(id):
		_say_state("E：%d本作る" % Game.REFINED[id]["make"] if arrow else "E：1つ作る", true)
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
	c.draw_string(_font(), at + Vector2(0, -1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, UiSkin.FS, color)
	return UiSkin.width(s)


## 区切りのわく。上の線に光、四すみに金具
func _panel(c: Control, r: Rect2, glow := Color(0.95, 0.62, 0.28, 0.10)) -> void:
	var top := Color(0.075, 0.07, 0.115, 0.94)
	var low := Color(0.03, 0.028, 0.05, 0.94)
	c.draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), PackedColorArray([top, top, low, low]))
	c.draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.position + Vector2(r.size.x, 18), r.position + Vector2(0, 18)]), PackedColorArray([glow, glow, Color(glow, 0), Color(glow, 0)]))
	c.draw_rect(r.grow(0.5), Color(0.42, 0.33, 0.2), false, 1.0)
	c.draw_rect(Rect2(r.position + Vector2(10, -1), Vector2(r.size.x - 20, 1)), Color(0.8, 0.62, 0.34))
	for k in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var at: Vector2 = r.position + r.size * k
		var d: Vector2 = Vector2.ONE - k * 2.0
		c.draw_line(at - d, at + Vector2(d.x * 6, -d.y), C_GOLD, 1.0)
		c.draw_line(at - d, at + Vector2(-d.x, d.y * 6), C_GOLD, 1.0)


## 見出しの帯。右へうすくなる
func _head(c: Control, r: Rect2, s: String) -> void:
	var on := Color(0.62, 0.36, 0.12, 0.75)
	c.draw_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), PackedColorArray([on, Color(on, 0.05), Color(on, 0.05), on]))
	c.draw_rect(Rect2(r.position, Vector2(3, r.size.y)), C_GOLD)
	_text(c, r.position + Vector2(8, 13), s, Color(1.0, 0.9, 0.68))


## キーの形。となりの文まで描いて、右はしの x を返す
func _key(c: Control, at: Vector2, key: String, s: String, hot := false) -> float:
	if s == "":
		UiSkin.key_dot(c, at + Vector2(8, 7), key)
		return at.x + 16.0
	return UiSkin.button(c, at + Vector2(0, -2), key, s, hot) - 5.0


## 背景：下から炉の明かり、のぼる火の粉
func _draw_back() -> void:
	var all := PackedVector2Array([Vector2.ZERO, Vector2(480, 0), Vector2(480, 270), Vector2(0, 270)])
	var up := Color(0.02, 0.018, 0.035, 0.97)
	var fire := 0.16 + 0.02 * sin(_t * 3.1) + 0.012 * sin(_t * 7.7)
	_back.draw_polygon(all, PackedColorArray([up, up, Color(fire, fire * 0.36, 0.035, 0.97), Color(fire, fire * 0.36, 0.035, 0.97)]))
	for d in _dust:
		var a: float = d[2] * (0.6 + 0.4 * sin(_t * 5.0 + d[0].x))
		_back.draw_rect(Rect2(d[0].round(), Vector2.ONE * (2.0 if d[2] > 0.6 else 1.0)), Color(1.0, 0.55, 0.2, a))


func _draw_top() -> void:
	_key(_top, Vector2(6, 10), "<", "")
	_key(_top, Vector2(280, 10), ">", "")
	for i in TABS.size():
		var on := i == _tab
		var box := Rect2(25 + i * 28.0, 4 if on else 5, 26, 26).abs()
		box.position = box.position.round()
		if on:
			_top.draw_rect(box.grow(1), Color(0.55, 0.3, 0.1, 0.55 + 0.15 * sin(_t * 3.0)))
		else:
			_top.draw_rect(box, Color(0.05, 0.045, 0.08, 0.85))
		_top.draw_rect(box.grow(0.5), C_GOLD if on else Color(0.3, 0.26, 0.24), false, 2.0 if on and _on_tabs else 1.0)
		if on and _on_tabs and not _ids.is_empty():      # 下で 中へ入れる
			var m := Vector2(box.get_center().x, 33.0 + sin(_t * 4.0))
			_top.draw_colored_polygon(PackedVector2Array([m + Vector2(-5, -1), m + Vector2(5, -1), m + Vector2(0, 4)]), C_GOLD)
		_top.draw_texture_rect(_tex(TABS[i][2]), Rect2(box.position + Vector2(1, 1), Vector2(24, 24)), false, Color.WHITE if on else Color(0.55, 0.53, 0.58))
		if _tab_can[i]:           # 作れる物があるタブ
			_top.draw_rect(Rect2(box.position + Vector2(19, 1), Vector2(6, 6)), Color(0.02, 0.08, 0.02))
			_top.draw_rect(Rect2(box.position + Vector2(20, 2), Vector2(4, 4)), C_CAN)
	_text(_top, Vector2(303, 23), TABS[_tab][0], C_GOLD)
	var x := 474.0 - _wide(str(Game.souls))
	_text(_top, Vector2(x, 23), str(Game.souls), C_TEXT)
	_top.draw_texture_rect(_tex("souls"), Rect2(x - 19, 9, 16, 16), false)
	x -= 28.0 + _wide(str(Game.gold))
	_text(_top, Vector2(x, 23), str(Game.gold), C_TEXT)
	_top.draw_texture_rect(_tex("gold"), Rect2(x - 19, 9, 16, 16), false)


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
	var off := _scroll.round()
	for gx in range(-int(off.x * 0.5) % 16, int(TREE.size.x), 16):      # うすい点の地もよう（樹より ゆっくり動く）
		for gy in range(-int(off.y * 0.5) % 16, int(TREE.size.y), 16):
			_tree.draw_rect(Rect2(gx, gy, 1, 1), Color(0.6, 0.5, 0.45, 0.16))
	if not _cells.is_empty():         # 選んだ物のまわりの明かり
		for k in 5:
			_tree.draw_circle(_node_at(_index), 50.0 - k * 9.0, Color(1.0, 0.5, 0.18, 0.028))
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
			if has_it:                    # 持っている枝を、火の光が流れる
				var full := (mid - a.x) + absf(b.y - a.y) + (b.x - mid)
				var go := fposmod(_t * 34.0 + i * 13.0, full + 40.0)
				if go < full:
					var at := Vector2(a.x + go, a.y)
					if go > mid - a.x:
						at = Vector2(mid, a.y + minf(go - (mid - a.x), absf(b.y - a.y)) * signf(b.y - a.y))
					if go > mid - a.x + absf(b.y - a.y):
						at = Vector2(b.x - (full - go), b.y)
					_tree.draw_circle(at, 3.0, Color(1.0, 0.7, 0.3, 0.35))
					_tree.draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 2)), Color(1.0, 0.95, 0.75))
	for i in _ids.size():
		var at := _node_at(i)
		if at.x < -20 or at.x > TREE.size.x + 20 or at.y < -20 or at.y > TREE.size.y + 20:
			continue
		var id: String = _ids[i]
		var gear := _is_gear()
		var box := Rect2(at - Vector2(14, 14), Vector2(28, 28))
		var secret := _hidden_item(id)
		# 持っている物：明るいわく（装備は絵も明るい）。作れない物：絵を暗くする。どのタブも同じ（ユーザー 2027-01-02）
		var mine: bool = Game.owned.has(id) if gear else (_kind() == "sub" or Game.material_count(id) > 0)
		var lit: bool = _can[i] or (gear and mine) or (_kind() == "sub" and Game.sub_level(id) >= 3)
		_tree.draw_style_box(UiSkin.box("slot_on" if mine else "slot", 3, 3), box)
		var tone := Color.WHITE if lit else (Color(0.03, 0.03, 0.05, 0.85) if secret else Color(0.36, 0.36, 0.42))
		_tree.draw_texture_rect(_tex(("sub_" + id) if _kind() == "sub" else id), Rect2(at - Vector2(12, 12), Vector2(24, 24)), false, tone)
		if secret:
			_text(_tree, at + Vector2(-_wide("？") * 0.5, 6), "？", Color(0.55, 0.52, 0.58))
		if _can[i]:                       # いま作れる：緑のわくと「作」の札
			_tree.draw_rect(box.grow(0.5), Color(C_CAN, 0.65 + 0.35 * sin(_t * 5.0)), false, 1.0)
			_tag(at, "改" if _kind() == "sub" else "作", C_CAN, Color(0.04, 0.12, 0.05))
		elif gear and Game.is_equipped(id):
			_tag(at, "装", C_GOLD, Color(0.14, 0.08, 0.02))
		elif gear and mine:
			_tag(at, "持", Color(0.5, 0.44, 0.34), Color(0.08, 0.05, 0.02))
		elif _kind() == "sub":
			_text(_tree, at + Vector2(6, 17), str(Game.sub_level(id)), C_GOLD)
		elif not gear and not secret:
			var n := str(Game.material_count(id))
			_tree.draw_string_outline(_font(), at + Vector2(13 - _wide(n), 14), n, HORIZONTAL_ALIGNMENT_LEFT, -1, UiSkin.FS, 4, Color(0, 0, 0, 0.9))
			_text(_tree, at + Vector2(13 - _wide(n), 15), n, C_GOLD if mine else Color(0.55, 0.53, 0.52))
		if gear and mine and Game.grade_of(id) < 0:      # ひび割れ
			_tree.draw_polyline(PackedVector2Array([at + Vector2(-11, -13), at + Vector2(-6, -7), at + Vector2(-9, -3), at + Vector2(-3, 3)]), C_BAD, 2.0)
		elif gear and mine:      # 出来ばえのしるし（点の数）
			var py := 21 if Game.forge_level(id) > 0 else 0      # 鍛えた武器は、左上に段が出るので 左下へ
			for k in Game.grade_of(id):
				_tree.draw_rect(Rect2(at + Vector2(-12 + k * 6, -13 + py), Vector2(5, 5)), Color(0.1, 0.06, 0.02))
				_tree.draw_rect(Rect2(at + Vector2(-11 + k * 6, -12 + py), Vector2(3, 3)), C_GOLD)
		if gear and mine and Game.forge_level(id) > 0:      # 鍛えた段
			var plus := "＋%d" % Game.forge_level(id)
			_tree.draw_string_outline(_font(), at + Vector2(-15, -5), plus, HORIZONTAL_ALIGNMENT_LEFT, -1, UiSkin.FS_S, 4, Color(0.08, 0.04, 0.02))
			_tree.draw_string(_font(), at + Vector2(-15, -5), plus, HORIZONTAL_ALIGNMENT_LEFT, -1, UiSkin.FS_S, Color(1.0, 0.85, 0.45))
		if gear and mine and Game.can_forge(id):            # いま鍛えられる：右上に「鍛」
			_tree.draw_rect(Rect2(at + Vector2(3, -17), Vector2(14, 14)), Color(1.0, 0.62, 0.25))
			_tree.draw_string(_font(), at + Vector2(4.5, -6), "鍛", HORIZONTAL_ALIGNMENT_LEFT, -1, UiSkin.FS_S, Color(0.16, 0.06, 0.02))
		if gear and Game.goal_item == id:  # 目標の旗
			_tree.draw_rect(Rect2(at + Vector2(8, -18), Vector2(1, 11)), C_TEXT)
			_tree.draw_colored_polygon(PackedVector2Array([at + Vector2(9, -18), at + Vector2(17, -15), at + Vector2(9, -11)]), Color(1.0, 0.36, 0.3))
		if i == _index and _on_tabs:      # タブの行にいる間は うすく
			_tree.draw_rect(box.grow(2.5), Color(C_GOLD, 0.45), false, 1.0)
		elif i == _index:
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
	_text(_tree, at + Vector2(9.0 - _wide(s) * 0.5, 14), s, ink)


func _draw_info() -> void:
	var gear := _is_gear()
	var id: String = "" if _ids.is_empty() else _ids[_index]
	var mine: bool = gear and Game.owned.has(id)
	_panel(_info, TREE)
	_panel(_info, HERO, Color(1.0, 0.6, 0.25, 0.18))
	_panel(_info, STATS)
	_panel(_info, INFO)
	_panel(_info, MATS)
	# まん中：着けた姿の、上からの光と台
	var mid := HERO.position.x + 41.0
	var foot := HERO.end.y - 11.0
	_info.draw_polygon(PackedVector2Array([Vector2(mid - 12, HERO.position.y), Vector2(mid + 12, HERO.position.y), Vector2(mid + 36, foot), Vector2(mid - 36, foot)]), PackedColorArray([Color(1.0, 0.8, 0.5, 0.2), Color(1.0, 0.8, 0.5, 0.2), Color(1.0, 0.7, 0.4, 0.02), Color(1.0, 0.7, 0.4, 0.02)]))
	_info.draw_set_transform(Vector2(mid, foot + 1), 0.0, Vector2(1.0, 0.24))
	_info.draw_circle(Vector2(0, 10), 34.0, Color(0.2, 0.15, 0.13))
	_info.draw_circle(Vector2.ZERO, 34.0, Color(0.42, 0.31, 0.22))
	_info.draw_circle(Vector2.ZERO, 30.0, Color(0.25, 0.19, 0.17))
	_info.draw_set_transform(Vector2.ZERO)
	# 右：強さ
	_head(_info, Rect2(STATS.position + Vector2(1, 1), Vector2(STATS.size.x - 2, 16)), "強さ" if gear else {"sub": "改造", "use": "消耗品"}.get(_kind(), "素材"))
	if gear:
		for i in _stats.size():
			_draw_stat(_stats[i], Rect2(STATS.position + Vector2(1, 18 + i * 18.5), Vector2(STATS.size.x - 2, 18)), i % 2 == 0)
	elif id != "":
		_info.draw_texture_rect(_tex(("sub_" + id) if _kind() == "sub" else id), Rect2(HERO.position + Vector2(5, 20), Vector2(72, 72)), false, Color(0.03, 0.03, 0.05, 0.85) if _hidden_item(id) else Color.WHITE)
		var rows := []
		if _kind() == "sub":
			var lv := Game.sub_level(id)
			rows = [["いま", "Lv %d" % lv]] + ([["改造後", "Lv %d" % (lv + 1)]] if lv < 3 else [])
		else:
			rows = [["持ち数", "%d" % Game.material_count(id) if not Items.ARROWS.has(id) else "%d/%d" % [Game.material_count(id), Items.ARROW_MAX]]]
		for i in rows.size():
			_info.draw_rect(Rect2(STATS.position + Vector2(1, 22 + i * 22), Vector2(STATS.size.x - 2, 20)), Color(1, 1, 1, 0.04))
			_text(_info, STATS.position + Vector2(8, 37 + i * 22), rows[i][0], C_DIM)
			_text(_info, STATS.position + Vector2(70, 37 + i * 22), rows[i][1], C_GOLD)
	# 名前の行の帯。右はしに出来ばえ
	_info.draw_rect(Rect2(INFO.position + Vector2(1, 1), Vector2(INFO.size.x - 2, 16)), Color(0.55, 0.32, 0.1, 0.3))
	_info.draw_rect(Rect2(INFO.position + Vector2(1, 1), Vector2(3, 16)), C_GOLD)
	if mine:
		var g := Game.grade_of(id)
		var t: String = Game.QUALITY[g][0] + ("" if g == 0 else (" ＋%d％" if g > 0 else " -%d％") % absi(roundi(Game.QUALITY[g][1] * 100.0)))
		_text(_info, Vector2(INFO.end.x - 6 - _wide(t), INFO.position.y + 14), t, {-1: C_BAD, 0: C_DIM, 1: C_CAN, 2: C_GOLD}[g])
	elif gear and not _costs.is_empty() and Game.owned.has(GearTree.parent(id)) and not Game.EQUIPMENT[id].has("from"):
		var off := "素材とお金 %d％引き" % roundi(GearTree.DISCOUNT * 100)
		_text(_info, Vector2(INFO.end.x - 6 - _wide(off), INFO.position.y + 14), off, C_CAN)
	_draw_costs(mine)
	_draw_keys(gear, mine, id)


func _draw_stat(s: Array, r: Rect2, stripe: bool) -> void:
	if s[2] is String:                   # 数字でない行（ふりの速さ）
		if s[1] != s[2]:
			_info.draw_rect(r, Color(C_GOLD, 0.12))
			_info.draw_rect(Rect2(r.position, Vector2(2, r.size.y)), C_GOLD)
		elif stripe:
			_info.draw_rect(r, Color(1, 1, 1, 0.035))
		_text(_info, r.position + Vector2(6, 14), s[0], C_TEXT if s[1] != s[2] else C_DIM)
		_text(_info, Vector2(r.end.x - 13.0 - _wide(s[2]), r.position.y + 14), s[2], C_GOLD if s[1] != s[2] else C_TEXT)
		return
	var up: int = s[2] - s[1]
	if up != 0:                          # 変わる行は、地の色と左の線で目立たせる
		_info.draw_rect(r, Color(C_CAN if up > 0 else C_BAD, 0.13))
		_info.draw_rect(Rect2(r.position, Vector2(2, r.size.y)), C_CAN if up > 0 else C_BAD)
	elif stripe:
		_info.draw_rect(r, Color(1, 1, 1, 0.035))
	var y := r.position.y + 14.0
	_text(_info, Vector2(r.position.x + 6, y), s[0], C_TEXT if up != 0 else C_DIM)
	var c := C_TEXT if up == 0 else (C_CAN if up > 0 else C_BAD)
	var num := "%d%s" % [s[2], s[3]]
	var x := r.end.x - 13.0 - _wide(num)
	_text(_info, Vector2(x, y), num, c)
	if up == 0:
		return
	if r.position.x + 8.0 + _wide(s[0]) < x - 11.0 - _wide(str(s[1])):        # 長い名前の行は、前の数字を出す場所がない
		_info.draw_colored_polygon(PackedVector2Array([Vector2(x - 8, y - 9), Vector2(x - 4, y - 5.5), Vector2(x - 8, y - 2)]), C_DIM)
		_text(_info, Vector2(x - 11 - _wide(str(s[1])), y), str(s[1]), C_DIM)
	var m := Vector2(r.end.x - 6, y - 6)      # 上がる・下がるの三角
	var d := -4.0 if up > 0 else 4.0
	_info.draw_colored_polygon(PackedVector2Array([m + Vector2(0, d), m + Vector2(4, -d * 0.6), m + Vector2(-4, -d * 0.6)]), c)


## 必要な素材：左に縦書きの見出し、右に札をならべる（絵・名前・数）。入らなければ次の行へ
func _draw_costs(mine: bool) -> void:
	_info.draw_rect(Rect2(MATS.position + Vector2(1, 1), Vector2(20, MATS.size.y - 2)), Color(0.55, 0.32, 0.1, 0.42))
	_info.draw_rect(Rect2(MATS.position + Vector2(1, 1), Vector2(2, MATS.size.y - 2)), C_GOLD)
	var word := "鍛える" if _forging else ("打直し" if mine else "素材")
	for k in word.length():
		_text(_info, MATS.position + Vector2(5, 15 + k * 14 + (0 if word.length() == 3 else 7)), word[k], Color(1.0, 0.9, 0.68))
	if _costs.is_empty():
		_text(_info, MATS.position + Vector2(30, 28), "これ以上は 打ち直せない" if mine else "なし", C_DIM)
	if _gain != "":
		_text(_info, Vector2(MATS.position.x + 27, MATS.end.y - 3), _gain, C_GOLD)
	for r in _cost_rects():
		var c: Array = r[0]
		var at: Vector2 = r[1]
		var box := Rect2(at, Vector2(r[2], 14))
		_info.draw_rect(box, Color(0.3, 0.75, 0.3, 0.13) if c[2] else Color(0.9, 0.3, 0.22, 0.15))
		_info.draw_rect(Rect2(at, Vector2(1, 14)), C_CAN if c[2] else C_BAD)
		_cost_icon(c, at + Vector2(2, -1))
		var nm: String = Game.MATERIALS.get(c[0], "")
		if nm != "":
			_text(_info, at + Vector2(20, 12), nm, C_TEXT)
		var w := _wide(c[1])
		_text(_info, at + Vector2(r[2] - w - 3, 12), c[1], C_CAN if c[2] else C_BAD)
		if not c[2]:                     # 足りない物は 下に線
			_info.draw_rect(Rect2(at.x + r[2] - w - 3, at.y + 13, w, 1), C_BAD)


## 素材の札の場所 [値段の行, 左上, 幅]
func _cost_rects() -> Array:
	var out := []
	var at := MATS.position + Vector2(25, 2)
	for c in _costs:
		var nm: String = Game.MATERIALS.get(c[0], "")
		var wide: float = 24.0 + _wide(nm) + _wide(c[1]) + (3.0 if nm != "" else 0.0)
		if at.x + wide > MATS.end.x - 1:
			at = Vector2(MATS.position.x + 25, at.y + 15)
		out.append([c, at, wide])
		at.x += wide + 4.0
	return out


## いちばん下：いま押せるボタン。左は決定など、右は目標ととじる
func _draw_keys(gear: bool, mine: bool, id: String) -> void:
	var x := 8.0
	for part in _state.text.split("　", false):
		if part.contains("："):
			var hot: bool = part == MAKE_PARTS or part == "R：鍛える" and Game.can_forge(id) or part.begins_with("E") and (id != "" and (_can[_index] or (mine and not Game.is_equipped(id))))
			x = _key(_info, Vector2(x, 254), part[0], part.substr(2), hot) + 6.0
		else:
			x += _text(_info, Vector2(x, 267), part, C_BAD if gear else C_DIM) + 12.0
	x = 474.0 - UiSkin.button_width("D", "とじる")
	_key(_info, Vector2(x, 254), "D", "とじる")
	if gear and not mine and id != "" and not Game.craft_secret(id) and not Game._grown(id):
		var s := "目標をやめる" if Game.goal_item == id else "目標にする"
		_key(_info, Vector2(x - 5.0 - UiSkin.button_width("R", s), 254), "R", s)


func _wide(t: String) -> float:
	return UiSkin.width(t)


func _cost_icon(c: Array, at: Vector2) -> void:
	_info.draw_texture_rect(_tex(c[0]), Rect2(at, Vector2(16, 16)), false, Color.WHITE if c[2] else Color(0.62, 0.6, 0.64))


func _process(delta: float) -> void:
	_t += delta
	if _guide_c != null:
		_guide_t += delta
		_no = maxf(0.0, _no - delta)
		_guide_c.visible = _guide != ""
		_guide_c.queue_redraw()
	_hero_tex.region = Rect2((int(_t * 8.0) % 8) * 128, 0, 128, 96)      # 立ちポーズ
	_scroll = _scroll.lerp(_scroll_want(), 1.0 - exp(-delta * 14.0))
	for d in _dust:
		d[0] += d[1] * delta
		if d[0].y < -4.0:
			d[0] = Vector2(randf() * 480.0, 272.0)
	for c in [_back, _tree, _info, _top]:
		c.queue_redraw()


# ---------------------------------------------------------------- 操作
## 樹の中を、その向きの いちばん近い物へ動く
func _move(dir: Vector2i) -> bool:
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
	return best >= 0


## 左右：タブの行にいれば タブを動かす。中にいれば となりの物へ、はしで さらに押すと となりのタブへ
func _side(step: int, first: bool) -> void:
	if not _on_tabs and _move(Vector2i(step, 0)):
		return
	if first:
		Game.sfx("ui", -8.0)
		_set_tab(_tab + step)


func _input(event: InputEvent) -> void:
	if event is InputEventMouse or not event.is_pressed() or LessonView.now != null or (_guide != "" and GetShow.active):      # 操作の説明が出ている間は そちらが受ける
		return
	get_viewport().set_input_as_handled()
	if _hammer != null:
		if not event.is_echo():
			_hammer.press(event)
		return
	if _box != null:
		_box.press(event)
		return
	if _guide != "":
		_guide_press(event)
		return
	var key := (event as InputEventKey).physical_keycode if event is InputEventKey else KEY_NONE
	if key == KEY_W or key == KEY_TAB or key == KEY_Q:
		Game.sfx("ui", -8.0)
		_set_tab(_tab + (-1 if key == KEY_Q else 1))
		return
	if event.is_action_pressed("roll") or event.is_action_pressed("pause"):
		_close()
		return
	if event.is_action_pressed("ui_right", true) or event.is_action_pressed("ui_left", true):
		_side(1 if event.is_action_pressed("ui_right", true) else -1, not event.is_echo())
		_refresh()
		return
	if _ids.is_empty():   # 何もないタブでは、とじる・タブ切りかえだけ
		return
	var id: String = _ids[_index]
	if event.is_action_pressed("ui_down", true) or event.is_action_pressed("menu_down", true):
		if _on_tabs:
			_on_tabs = false
			Game.sfx("ui", -10.0)
		else:
			_move(Vector2i.DOWN)
	elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("menu_up", true):
		if not _on_tabs and not _move(Vector2i.UP) and not event.is_echo():
			_on_tabs = true
			Game.sfx("ui", -10.0)
	elif event.is_echo():
		return
	elif key == KEY_R:
		if _is_gear() and Game.owned.has(id):
			if Game.can_forge(id):
				_forge(id)
				return
			Game.sfx("ui", -4.0, 0.0)
		elif _is_gear() and not Game.owned.has(id) and not Game.craft_secret(id) and not Game._grown(id):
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
	if _state.text.begins_with(MAKE_PARTS):
		_open_box(id)
		return
	if _kind() == "sub":
		done = Game.upgrade_sub(id)
	elif _kind() == "refine" or _kind() == "use":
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


## その物を作る・改造する値段
func _cost_of(id: String) -> Dictionary:
	match _kind():
		"sub": return Game.upgrade_cost(id)
		"refine", "use": return Game.REFINED[id]
	return Game.craft_cost(id)


## 足りない錬成素材を作る小窓を開く
func _open_box(id: String) -> void:
	_box = RefineBox.new()
	_box.menu = self
	_box.title = _name.text
	_box.cost = _cost_of.bind(id)
	_box.made.connect(func():
		_fix_player()
		_refresh())
	_box.closed.connect(func():
		_box.queue_free()
		_box = null
		_refresh())
	add_child(_box)
	Game.sfx("ui", -4.0)


## 値段を1行の字にする
func _price(cost: Dictionary) -> String:
	var plan := Game.craft_plan(cost)
	var out := []
	for m in cost["mats"]:
		out.append("%s %d" % [Game.MATERIALS[m], cost["mats"][m]])
	out.append("お金 %d" % plan["gold"])
	return "、".join(PackedStringArray(out))


## ハンマー打ちを始める。終わったら作る（持っている物なら 打ち直す）
func _start_hammer(id: String) -> void:
	_hammer_id = id
	_hammer = ForgeHammer.new()
	_hammer.icon = _tex(id)
	_hammer.title = Game.EQUIPMENT[id]["name"] + ("を 打ち直す" if Game.owned.has(id) else "を 錬成する")
	if Game.owned.has(id):
		_hammer.before = Game.grade_of(id)
		_hammer.price = _price(Game.reforge_cost(id))
		_hammer.results = {-1: 0, 0: 0, 1: 0, 2: 0}
		for h in _hammer.results:
			_hammer.results[h] = Game.reforge_result(id, h)
	_hammer.done.connect(_hammer_done)
	_hammer.canceled.connect(_end_hammer)
	add_child(_hammer)
	Game.sfx("ui", -4.0)


## 「鍛えると 攻撃 31 » 34、骨のかけら 5個 » 7個」
func _forge_gain(id: String) -> String:
	var worn := _worn_with(id)
	var n := Game.forge_level(id)
	var tier := Game.forge_tier(id)
	var before: int = _numbers(worn)[0]
	Game.forged[id] = n + 1
	var out := "鍛えると　攻撃 %d » %d" % [before, _numbers(worn)[0]]
	var after := Game.forge_tier(id)
	if n > 0: Game.forged[id] = n
	else: Game.forged.erase(id)
	if after > tier and WeaponTraits.GROWS.has(id):
		var g: Array = WeaponTraits.GROWS[id]
		out += "、%s %s » %s" % [g[0], g[1 + tier], g[1 + after]]
	return out


## 武器を鍛える。素材をはらって＋1 し、演出（forge_show.gd）を出す
func _forge(id: String) -> void:
	var worn := _worn_with(id)
	var fx := ForgeShow.new()
	var before: int = _numbers(worn)[0]
	var tier := Game.forge_tier(id)
	if not Game.forge(id):
		return
	fx.icon = _tex(id)
	fx.weapon_name = Game.EQUIPMENT[id]["name"]
	fx.level = Game.forge_level(id)
	fx.attack = [before, _numbers(worn)[0]]
	var after := Game.forge_tier(id)
	if after > tier and WeaponTraits.GROWS.has(id):
		var g: Array = WeaponTraits.GROWS[id]
		fx.grow = "%s %s » %s" % [g[0], g[1 + tier], g[1 + after]]
	_hammer = fx
	fx.canceled.connect(_end_hammer)
	add_child(fx)
	_fix_player()


func _end_hammer() -> void:
	if _hammer != null:
		_hammer.queue_free()
	_hammer = null
	_refresh()


func _hammer_done(grade: int) -> void:
	if Game.owned.has(_hammer_id):
		Game.reforge(_hammer_id, grade)
		if not Game.owned.has(_hammer_id):      # 壊れた
			_make_lists()
			_ids = _lists[_tab]
			_index = maxi(0, _ids.find(_hammer_id))
	elif Game.craft(_hammer_id, maxi(0, grade)):
		_make_lists()
		_ids = _lists[_tab]
		_index = maxi(0, _ids.find(_hammer_id))
	if _guide == "make" and Game.owned.has("bone_sword"):
		_guide = "done" if Game.is_equipped("bone_sword") else "wear"
		_guide_t = 0.0
	_fix_player()
	_end_hammer()


# ---------------------------------------------------------------- はじめの骨の剣の案内
## 画面の見方。番号 n の所を明るくして、鍛冶屋が話す。終わったら 骨の剣づくり（または ふつうの画面）へ
func _go_step(n: int) -> void:
	_step = n
	_guide_t = 0.0
	if n == 0:
		_tour_steps = _tour()
	if n >= _tour_steps.size():
		if not Tutor.seen("smith_tour"):
			Game.collected.append("tip_smith_tour")
		_guide = "make" if Game.first_sword_quest() else ""
	# 6番め（素材が足りない時）からは、本当に足りない物を えらんで見せる。ほかは 骨の剣
	var want := _ids.find("bone_sword")
	if _guide == "tour" and n >= TOUR_SHORT:
		for i in _ids.size():
			_index = i
			_refresh()
			if _state.text.contains("F：素材") and not _can[i]:
				want = i
				break
			if not _can[i] and not Game.craft_secret(_ids[i]) and want == _ids.find("bone_sword"):
				want = i      # 探しに行ける所が まだ無い時は、ただ足りない物
	_index = maxi(0, want)
	_refresh()


const TOUR_SHORT := 6

func _tour() -> Array:
	var purse := 474.0 - _wide(str(Game.souls)) - 28.0 - _wide(str(Game.gold)) - 22.0
	return [
		[[Rect2(3, 2, 288, 32)], ["まず、この画面の見方を教えてやろう。", "上に並ぶ絵は、作れる物の種類だ。武器、よろい、盾などがある。", "左右の矢印で種類を切り替え、下の矢印で中の物を選べる。", "緑の点がついた種類には、いますぐ作れる物があるぞ。"], Vector2(60, 62)],
		[[TREE], ["ここに、その種類で作れる物が並ぶ。矢印で選ぶんだ。", "線でつながった右の物ほど、強い装備になる。", "「作」の印は、いますぐ作れる物。暗い絵は、まだ作れない物。", "「持」は持っている物、「装」は身につけている物だ。"], Vector2(60, 158)],
		[[INFO], ["選んだ物の名前と説明は、ここに出る。", "攻撃力がどれだけ上がるか、その武器だけの", "特別な力があるかも、ここでわかる。"], Vector2(60, 68)],
		[[HERO], ["選んだ物を身につけた時の、お前の姿だ。", "作る前に、見た目をたしかめられる。"], Vector2(20, 84)],
		[[STATS], ["選んだ物を身につけた時の、強さの変化だ。", "左の数字がいまの強さ、右の数字が変わった後の強さ。", "緑の数字は強くなり、赤の数字は弱くなる。"], Vector2(20, 84)],
		[[MATS, Rect2(purse, 3, 477.0 - purse, 30)], ["作るのに必要な素材とお金は、ここに出る。", "「8/8」なら、左が持っている数、右が必要な数だ。", "足りていれば緑、足りなければ赤い字になる。", "持っているお金と経験値は、右上に出ているぞ。"], Vector2(40, 106)],
		[[MATS, Rect2(3, 251, 250, 18)], ["これは、まだ素材が足りない物だ。数字が赤いだろう。", "こういう時は F の「素材を探しに行く」を押すといい。", "その素材を落とす敵がいる場所を、教えてやる。", "そこの篝火まで、すぐに移動することもできるぞ。"], Vector2(40, 106)],
		[[MATS], ["できた武器は、R で「鍛える」ことができる。必ず成功するぞ。", "＋1から＋5まであって、1つごとに攻撃が1割ずつ強くなる。", "＋3と＋5では、その武器だけの特別な力も強くなる。", "「鍛」の印がついた武器は、いますぐ鍛えられる物だ。"], Vector2(40, 106)],
		[[Rect2(300, 251, 177, 18)], ["作りたい物が決まったら、R で「目標」にしておけ。", "足りない素材の数が、旅の間も画面に出るようになる。", "この画面をとじる時は D だ。", "説明は終わりだ。さあ、骨の剣を打つぞ。" if Game.first_sword_quest() else "説明は終わりだ。ほしい物を選ぶといい。"], Vector2(120, 146)],
	]


func _guide_press(event: InputEvent) -> void:
	if event.is_echo() or _guide_t < (0.35 if _guide == "tour" else 0.7) or LessonView.now != null:
		return
	if _guide == "tour" and _step > 0 and event.is_action_pressed("ui_left"):      # 1つ前へ
		Game.sfx("ui", -8.0)
		_go_step(_step - 1)
		return
	if not (event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept")):
		if _guide == "done" and (event.is_action_pressed("roll") or event.is_action_pressed("pause")):
			_close()
			return
		_no = 0.5
		Game.sfx("ui", -6.0, 0.0)
		return
	match _guide:
		"tour":
			Game.sfx("ui", -8.0)
			_go_step(_step + 1)
		"make":
			if not Tutor.seen("forge"):      # 鍛え方の説明（動画）を見てから 打ち始める
				Game.collected.append("tip_forge")
				await LessonView.pop(self, "forge").closed
			_start_hammer("bone_sword")
		"wear":
			Game.toggle_equip("bone_sword")
			Game.sfx("clang", -6.0, 0.0)
			_fix_player()
			_guide = "done"
			_guide_t = 0.0
			_refresh()
		"done":
			_close()


## 暗くして、見てほしい所だけ 明るく囲む。その横に 鍛冶屋の言葉
func _draw_guide() -> void:
	if _hammer != null:
		return
	var c := _guide_c
	if _guide == "tour":
		var st: Array = _tour_steps[_step]
		Tour.paint(c, st[0], st[1], st[2], "鍛冶屋", _guide_t, _step, _tour_steps.size(), _no > 0.0)
		return
	if _guide == "":
		return
	var a := clampf(_guide_t * 4.0, 0.0, 1.0)
	var cell := Rect2(TREE.position + _node_at(_index) - Vector2(19, 19), Vector2(38, 38))
	var keys := Rect2(5, 251, UiSkin.button_width("E", "装備する" if _guide == "wear" else "錬成する") + 8.0, 21)
	var holes: Array = {"make": [cell, MATS, keys], "wear": [HERO, STATS, keys], "done": [HERO, STATS]}[_guide]
	Tour.shade(c, holes, a)
	var k := 0.6 + 0.4 * sin(_guide_t * 5.0)
	for h: Rect2 in holes:
		if h == MATS or h == STATS:
			continue
		c.draw_rect(h.grow(1.0), Color(1.0, 0.80, 0.40, a * k), false, 1.5 + (1.5 if _no > 0.0 else 0.0))
	# 言葉の札
	var words: Array = {
		"make": ["これが骨の剣だ。素材はそろっている。", "E を押せば、打ち始めるぞ。"],
		"wear": ["骨の剣ができたぞ。さっそく右手に持て。", "E を押すと、身につけられる。"],
		"done": ["攻撃の数字が上がったのがわかるだろう。", "ほかの装備も、素材がそろえば作ってやる。"]}[_guide]
	var box := Rect2(112, 44, 240, 50) if _guide == "make" else Rect2(14, 70, 246, 50)
	Tour.card(c, box, "鍛冶屋", words, a, _no > 0.0)
	if _guide == "make":
		c.draw_colored_polygon(PackedVector2Array([Vector2(box.position.x + 1, box.position.y + 14), Vector2(box.position.x + 1, box.position.y + 26), Vector2(cell.end.x + 4, cell.get_center().y)]), Color(0.72, 0.58, 0.34, a))
	elif _guide == "done":
		UiSkin.button(c, Vector2(box.end.x - 62, box.end.y - 8), "E", "とじる", true)


## 足りない素材が出る所へ：この画面をとじて、かがり火の移動の画面を その場所に合わせて開く
func _go_look() -> void:
	var Travel: GDScript = load("res://scripts/ui/travel_menu.gd")
	Travel.want = _place["bonfire"]
	Travel.want_mat = _place["mat"]      # 移動の画面で、さがしている素材を金色にする（本体の担当が足した1行）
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
