extends CanvasLayer
## 持ち物の画面。I か Tab で開く。
## 上のタブ（ステータス・武器・防具・アクセサリー・素材）を Q／W（または Tab）で切りかえ、矢印キーでアイコンを選ぶ。
## 選んだ物の効果と、装備したあとのステータスが右に出る。E：装備する／はずす　D・Esc・I：とじる
## アイコンの絵は assets/icons/（描くプログラムは tools/art/icons.py）。

const TABS := [
	{"name": "ステータス", "slots": [], "status": true},
	{"name": "武器", "slots": ["weapon"]},
	{"name": "防具", "slots": ["armor", "shield", "helmet", "shoes"]},
	{"name": "アクセサリー", "slots": ["accessory"]},
	{"name": "素材", "slots": []},
	{"name": "サブ", "slots": [], "kind": "sub"},      # サブ武器（G）
	{"name": "魔法", "slots": [], "kind": "spell"},    # 魔法（F）
]
const MATERIAL_INFO := {
	"bone": "骸骨や 墓の手が落とす", "fang": "狼・こうもり・カラスなどが落とす", "hide": "オーク・魚人などが落とす",
	"silk": "蜘蛛が落とす", "iron": "兵士・弓兵・槍兵などが落とす", "steel": "重い騎士や聖騎士が落とす",
	"magic": "司祭・目玉・どろどろが落とす", "spirit": "亡霊や死神が落とす", "ember": "火のこうもり・鍛冶屋が落とす",
	"scale": "竜・ボス・この先の強敵が落とす",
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
var _scroll := 0             # 格子を何行ぶん 下へ送っているか（物が多いタブ用）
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
var _trait: Label
var _stars: Array[Polygon2D] = []
var _more: Label
var _grid_nodes: Array[Control] = []      # ステータスのタブでは かくす物
var _status_nodes: Array[Control] = []    # ステータスのタブだけで 見せる物
var _portrait: TextureRect
var _portrait_tex: AtlasTexture
var _st_rows: Array[Label] = []
var _st_equip: Array[Label] = []
var _st_skills: Label
var _st_skills2: Label
var _t := 0.0


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("inventory_menu")
	UiSkin.backdrop(self)
	var x := 10.0
	for t in TABS:
		var l := _label(Vector2(x, 3), Vector2(110, 20), C_DIM)
		l.text = t["name"]
		_tab_labels.append(l)
		x += 16.0 * t["name"].length() + 14.0
	for i in COLS * ROWS:
		var cell := Panel.new()
		cell.position = GRID + Vector2(i % COLS, i / COLS) * CELL
		cell.size = Vector2(CELL - 2, CELL - 2)
		cell.add_theme_stylebox_override("panel", UiSkin.box("slot", 3, 3))
		add_child(cell)
		_cells.append(cell)
		_grid_nodes.append(cell)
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
	_cursor.add_theme_stylebox_override("panel", UiSkin.box("slot_sel", 9, 9))
	add_child(_cursor)
	_grid_nodes.append(_cursor)
	var px := 160.0
	_name = _label(Vector2(px, 28), Vector2(312, 20), C_GOLD)
	_desc = _label(Vector2(px, 48), Vector2(306, 46))
	_desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_desc.add_theme_constant_override("line_spacing", -2)
	for i in 5:
		var star := Polygon2D.new()
		var pts := PackedVector2Array()
		for k in 10:
			var r := 6.5 if k % 2 == 0 else 2.8
			pts.append(Vector2(sin(k * PI / 5.0), -cos(k * PI / 5.0)) * r)
		star.polygon = pts
		star.position = Vector2(px + 62 + i * 15, 60)
		star.visible = false
		add_child(star)
		_stars.append(star)
	_head = _label(Vector2(px, 94), Vector2(312, 20), C_GOLD)
	for i in 5:
		_stats.append(_label(Vector2(px + 8, 113 + i * 18), Vector2(304, 20)))
	_action = _label(Vector2(px, 208), Vector2(312, 20), C_GOLD)
	_foot = _label(Vector2(268, 250), Vector2(208, 20), C_DIM)
	_trait = _label(Vector2(10, 228), Vector2(466, 20))      # 武器の個性（中身は scripts/core/weapon_traits.gd）
	_more = _label(Vector2(10, 142), Vector2(146, 20), C_DIM)
	_grid_nodes.append(_more)
	for row in [[176, "矢印キー：選ぶ"], [194, "金のしるし＝装備中"]]:
		var hint := _label(Vector2(10, row[0]), Vector2(146, 20), C_DIM)
		hint.text = row[1]
		_grid_nodes.append(hint)
	_label(Vector2(10, 250), Vector2(250, 20), C_DIM).text = "Q・W：タブ　D：とじる"
	_grid_nodes.append_array([_name, _desc, _head, _action])
	for st in _stats:
		_grid_nodes.append(st)
	_build_status()
	_refresh()
	get_tree().paused = true


## ステータスのタブ：主人公の絵、レベルと強さ、いまの装備、覚えた技
func _build_status() -> void:
	var frame := Panel.new()
	frame.position = Vector2(10, 28)
	frame.size = Vector2(140, 112)
	frame.add_theme_stylebox_override("panel", UiSkin.box("slot", 3, 3))
	frame.clip_contents = true
	add_child(frame)
	_status_nodes.append(frame)
	_portrait_tex = AtlasTexture.new()
	_portrait_tex.atlas = load("res://assets/sprites/player.png")
	_portrait_tex.region = Rect2(0, 0, 128, 96)      # 主人公の1コマの大きさ（tools/art/hero.py の W, H）
	_portrait = TextureRect.new()
	_portrait.texture = _portrait_tex
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.stretch_mode = TextureRect.STRETCH_SCALE
	_portrait.size = Vector2(128, 96) * 1.9
	_portrait.position = Vector2(70, 110) - Vector2(64, 90) * 1.9     # 足もとを わくの下に合わせる
	var look := ShaderMaterial.new()
	look.shader = load("res://assets/shaders/player_look.gdshader")
	_portrait.material = look
	frame.add_child(_portrait)
	for i in 6:
		var l := _label(Vector2(162, 28 + i * 18), Vector2(310, 20))
		_st_rows.append(l)
		_status_nodes.append(l)
	var head := _label(Vector2(162, 140), Vector2(200, 20), C_GOLD)
	head.text = "いまの装備"
	_status_nodes.append(head)
	for i in 6:
		var l := _label(Vector2(162 + (i % 2) * 156, 158 + (i / 2) * 18), Vector2(154, 20))
		_st_equip.append(l)
		_status_nodes.append(l)
	_st_skills = _label(Vector2(162, 213), Vector2(318, 20), C_DIM)     # 覚えた技（3つずつ、2行）
	_st_skills2 = _label(Vector2(162, 230), Vector2(312, 20), C_DIM)
	_status_nodes.append(_st_skills)
	_status_nodes.append(_st_skills2)
	var who := _label(Vector2(10, 144), Vector2(146, 20), C_DIM)
	who.text = "主人公"
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_nodes.append(who)


func _process(delta: float) -> void:
	# 主人公の絵を ゆっくり動かす（立ちポーズの4コマ）
	_t += delta
	if _portrait_tex != null:
		_portrait_tex.region = Rect2((int(_t * 5.0) % 4) * 128, 0, 128, 96)


func _refresh_status() -> void:
	Game.apply_look(_portrait.material as ShaderMaterial)
	_portrait_tex.atlas = Game.hero_texture()
	var p := get_tree().get_first_node_in_group("player") as Player
	var st := _status(Game.equipped)
	_st_rows[0].text = "レベル %d" % Game.player_level()
	_st_rows[0].add_theme_color_override("font_color", C_GOLD)
	_st_rows[1].text = "HP　%d／%d" % [roundi(p.hp) if p != null else roundi(st[0][1]), roundi(st[0][1])]
	_st_rows[2].text = "スタミナ　%d" % roundi(st[1][1])
	_st_rows[3].text = "攻撃力 %d　魔法 %d　軽減 %d％" % [roundi(st[2][1]), Game.magic_power(), roundi(st[3][1])]
	_st_rows[4].text = "足の速さ　%d％　　リーチ　%d％" % [roundi(st[4][1]), roundi(Game.reach() * 100.0)]
	_st_rows[5].text = "生命%d 持久%d 筋力%d 防御%d 魔力%d" % [Game.vitality + 1, Game.endurance + 1, Game.strength + 1, Game.defense_total() + 1, Game.magic_total() + 1]     # かがり火の画面と同じく、1から数える
	_st_rows[5].add_theme_color_override("font_color", C_DIM)
	var i := 0
	for slot in Game.SLOTS:
		var id: String = Game.equipped.get(slot, "")
		var short: String = {"weapon": "剣", "armor": "鎧", "shield": "盾", "helmet": "頭", "shoes": "靴", "accessory": "飾"}.get(slot, "")
		_st_equip[i].text = "%s：%s" % [short, Game.EQUIPMENT[id]["name"] if id != "" else "なし"]
		_st_equip[i].add_theme_color_override("font_color", C_TEXT if id != "" else C_DIM)
		if slot == "accessory" and Game.accessory_slots > 1:      # 2つ以上付けられるときは、数だけ出す（名前はアクセサリーのタブ）
			var worn := _worn_accessories()
			_st_equip[i].text = "飾：%d／%d こ装備" % [worn, Game.accessory_slots]
			_st_equip[i].add_theme_color_override("font_color", C_TEXT if worn > 0 else C_DIM)
		i += 1
	var names := []
	for sk in Game.skills:
		if Game.SKILLS.has(sk):
			names.append(Game.SKILLS[sk]["name"])
	_st_skills.text = "技 " + ("・".join(names.slice(0, 3)) if not names.is_empty() else "まだない")
	_st_skills2.text = "　 " + "・".join(names.slice(3)) if names.size() > 3 else ""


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
	_scroll = 0
	Game.sfx("ui", -8.0)
	_refresh()


func _is_status_tab() -> bool:
	return TABS[_tab].get("status", false)


func _is_material_tab() -> bool:
	return TABS[_tab]["slots"].is_empty() and not _is_status_tab() and _kind() == ""


## "sub"（サブ武器のタブ）、"spell"（魔法のタブ）、それ以外は ""
func _kind() -> String:
	return TABS[_tab].get("kind", "")


func _refresh() -> void:
	_trait.text = ""
	_show_stars(0)
	for i in TABS.size():
		_tab_labels[i].add_theme_color_override("font_color", C_GOLD if i == _tab else C_DIM)
		_tab_labels[i].text = ("［%s］" if i == _tab else "　%s　") % TABS[i]["name"]
	for n in _grid_nodes:
		n.visible = not _is_status_tab()
	for n in _status_nodes:
		n.visible = _is_status_tab()
	_foot.text = "お金 %d　残り火 %d" % [Game.gold, Game.souls]
	_ids = []
	if _is_status_tab():
		_refresh_status()
		return
	if _is_material_tab():
		# 手に入れた物だけを出す（まだ持っていない素材は見せない）
		for id in ["gold", "souls"] + Game.MATERIALS.keys():
			if _count(id) > 0:
				_ids.append(id)
	elif _kind() == "sub":
		for id in Game.SUBWEAPONS:
			if Game.sub_level(id) > 0:
				_ids.append(id)
	elif _kind() == "spell":
		_ids = Game.known_spells()
	else:
		for id in Game.EQUIPMENT:
			if Game.owned.has(id) and TABS[_tab]["slots"].has(Game.EQUIPMENT[id]["slot"]):
				_ids.append(id)
	_index = clampi(_index, 0, maxi(0, _ids.size() - 1))
	_scroll = clampi(_scroll, maxi(0, _index / COLS - ROWS + 1), _index / COLS)
	var first := _scroll * COLS
	for cell_i in _cells.size():
		var i := first + cell_i
		_show_cell(cell_i, i)
	_more.text = "↓ つづきあり" if _ids.size() > first + COLS * ROWS else ("↑ 上にもある" if _scroll > 0 else "")
	_cursor.visible = not _ids.is_empty()
	_cursor.position = GRID + Vector2(_index % COLS, _index / COLS - _scroll) * CELL - Vector2(1, 1)
	for s in _stats:
		s.text = ""
	_show_stars(0)
	_head.text = ""
	_action.text = ""
	if _ids.is_empty():
		_name.text = "まだ何も持っていない"
		_desc.text = "敵を倒すと、お金や素材を落とす" if _is_material_tab() else "かがり火の横の錬成所で、素材とお金から作れる"
		if _kind() == "sub":
			_desc.text = "宝箱の中に入っている。G キーで使う"
		elif _kind() == "spell":
			_desc.text = "魔法の本を読むと覚える。F キーで使う"
		return
	if _kind() != "":
		_refresh_tool(_ids[_index])
		return
	var id: String = _ids[_index]
	if _is_material_tab():
		_show_stars(int(Game.RARITY.get(id, 0)))
		_name.text = "%s　×%d" % [_item_name(id), _count(id)]
		_desc.text = {"gold": "敵が落とす。錬成に使う", "souls": "敵を倒すと手に入る。レベルアップと、強い装備の錬成に使う"}.get(id, "レア度\n%s" % MATERIAL_INFO.get(id, "錬成所の「素材」タブで作る" if Game.REFINED.has(id) else _world_info(id)))
		if Game.MATERIALS.has(id) and not Game.REFINED.has(id) and int(Game.RARITY.get(id, 0)) < 5:      # items.gd の CARRY
			_trait.text = "この先の ステージやワールドでも出る"
		return
	var item: Dictionary = Game.EQUIPMENT[id]
	var on: bool = Game.is_equipped(id)
	_name.text = "%s（%s）" % [item["name"], Game.SLOTS[item["slot"]]]
	if item["slot"] == "accessory" and Game.accessory_slots > 1:      # アクセサリーを2つ以上付けられるとき：いくつ付けているか
		_name.text = "%s（飾 %d／%d）" % [item["name"], _worn_accessories(), Game.accessory_slots]
	_desc.text = item["desc"]
	var q := int(Game.quality.get(id, 0))
	if q > 0 and Game.owned.has(id):      # 錬成所のハンマーで付いた 出来ばえ
		_name.text += "　" + Game.QUALITY[q][0]
	if WeaponTraits.TRAITS.has(id):      # 武器は、ふりの速さと個性も出す
		_name.text = "%s%s（ふり：%s）" % [item["name"], Elements.tag_of("weapon", id), WeaponTraits.pace(id)[0]]
		_trait.text = "個性：" + WeaponTraits.TRAITS[id][1]
	_head.text = "はずすと：" if on else "装備すると："
	_action.text = "装備中　　E：はずす" if on else "E：装備する"
	# いまのステータスと、切りかえたあとのステータスをくらべる
	var now := _status(Game.equipped)
	var changed: Dictionary = Game.equipped.duplicate()
	if on:
		changed.erase(Game.slot_of(id))
	else:
		# Game.toggle_equip と同じ決まり：アクセサリーは空いた所へ。全部うまっていれば、いちばん前に付けた物がはずれる
		var slot := Game.free_slot(id)
		if item["slot"] == "accessory" and changed.get(slot, "") != "":
			var names := Game.accessory_names()
			for k in names.size() - 1:
				changed[names[k]] = changed.get(names[k + 1], "")
			slot = names[-1]
		changed[slot] = id
	var after := _status(changed)
	for i in now.size():
		var a: float = now[i][1]
		var b: float = after[i][1]
		var unit: String = now[i][2]
		if is_equal_approx(a, b):
			_stats[i].text = "%s　%d%s" % [now[i][0], roundi(a), unit]
			_stats[i].add_theme_color_override("font_color", C_DIM)
		else:
			_stats[i].text = "%s　%d%s » %d%s" % [now[i][0], roundi(a), unit, roundi(b), unit]
			_stats[i].add_theme_color_override("font_color", C_UP if b > a else C_DOWN)


## いま付けているアクセサリーの数
func _worn_accessories() -> int:
	var n := 0
	for slot in Game.accessory_names():
		if Game.equipped.get(slot, "") != "":
			n += 1
	return n


## 格子の cell_i 番目のマスに、ならびの i 番目の物を出す
func _show_cell(cell_i: int, i: int) -> void:
	_icons[cell_i].texture = _icon((_kind() + "_" if _kind() != "" else "") + _ids[i]) if i < _ids.size() else null
	_icons[cell_i].modulate = Color.WHITE
	_cells[cell_i].add_theme_stylebox_override("panel", UiSkin.box("slot", 3, 3))
	_marks[cell_i].visible = false
	if i >= _ids.size():
		return
	if _kind() != "":
		if _ids[i] == (Game.sub_equipped if _kind() == "sub" else Game.current_spell()):
			_marks[cell_i].visible = true
			_cells[cell_i].add_theme_stylebox_override("panel", UiSkin.box("slot_on", 3, 3))
	elif _is_material_tab():
		if _count(_ids[i]) <= 0:
			_icons[cell_i].modulate = Color(0.35, 0.35, 0.4, 0.7)
	elif Game.is_equipped(_ids[i]):
		_marks[cell_i].visible = true
		_cells[cell_i].add_theme_stylebox_override("panel", UiSkin.box("slot_on", 3, 3))


## サブ武器・魔法のタブの右がわ
func _refresh_tool(id: String) -> void:
	if _kind() == "sub":
		var info: Dictionary = Game.SUBWEAPONS[id]
		var lv := Game.sub_level(id)
		_name.text = "%s%s　Lv%d" % [info["name"], Elements.tag_of("sub", id), lv]
		_desc.text = info["more"]
		_head.text = "改造（かがり火の横の錬成所で）"
		for i in 2:
			_stats[i].text = "Lv%d：%s" % [i + 2, info["up"][i]]
			_stats[i].add_theme_color_override("font_color", C_UP if lv >= i + 2 else C_DIM)
		_stats[3].text = "G キーで使う"
		_stats[3].add_theme_color_override("font_color", C_DIM)
		_action.text = "装備中" if Game.sub_equipped == id else "E：装備する"
	else:
		var sp: Dictionary = Game.SPELLS[id]
		_name.text = "%s%s　MP %d" % [sp["name"], Elements.tag_of("spell", id), int(sp["mp"])]
		_desc.text = sp["desc"]
		_stats[0].text = "F キーで使う（MPは時間で回復する）"
		_stats[0].add_theme_color_override("font_color", C_DIM)
		_action.text = "えらんでいる" if Game.current_spell() == id else "E：これにする"


## レア度の星を n 個、金色にする（0 なら星をかくす）。星は文字ではなく絵で描く（ブラウザ版の文字に ★ が無いため）
func _show_stars(n: int) -> void:
	for i in _stars.size():
		_stars[i].visible = n > 0
		_stars[i].color = C_GOLD if i < n else Color(0.28, 0.26, 0.32)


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
		["ダメージ軽減", float(Game.defense_power()), "％"],     # 防具と「防御力」を合わせた数
		["足の速さ", (1.0 + Game.equip("speed")) * 100.0, "％"],
	]
	Game.equipped = keep
	return out


func _move(dx: int, dy: int) -> void:
	if _ids.is_empty():
		return
	var col := clampi(_index % COLS + dx, 0, COLS - 1)
	var row := clampi(_index / COLS + dy, 0, maxi(0, (_ids.size() - 1) / COLS))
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
		if not _ids.is_empty() and _kind() == "sub":
			Game.sub_equipped = _ids[_index]
			Game.sfx("ui", -4.0)
			Game.save_game()
		elif not _ids.is_empty() and _kind() == "spell":
			Game.spell_equipped = _ids[_index]
			Game.sfx("ui", -4.0)
			Game.save_game()
		elif not _ids.is_empty() and not _is_material_tab():
			Game.toggle_equip(_ids[_index])
			Game.sfx("ui", -4.0)
			var p := get_tree().get_first_node_in_group("player") as Player
			if p != null:
				p.hp = minf(p.hp, Game.max_hp())
				p.stamina = minf(p.stamina, Game.max_stamina())
	elif event.is_action_pressed("roll") or event.is_action_pressed("pause") or event.is_action_pressed("inventory"):
		_close()
		return
	_refresh()


## 第2・第3ワールドの素材の説明（どの敵が落とすかを items.gd の DROPS から調べて出す）
func _world_info(id: String) -> String:
	var who := ""
	for e in Game.DROPS:
		if Game.DROPS[e] == id:
			who = e
			break
	for b in Game.BOSS_DROPS:
		if Game.BOSS_DROPS[b] == id:
			return "第%dワールドの ボスが落とす" % (2 if Game.WORLDS[1]["bosses"].has(b) else 3)
	if who.begins_with("w2_"):
		return "第2ワールド（沈んだ海の都）の敵が落とす"
	if who.begins_with("w3_"):
		return "第3ワールド（毒の沼と大樹の森）の敵が落とす"
	return ""


## とじる。D でとじた その押しで、主人公が回避してしまわないように、少し待ってからゲームを動かす
func _close() -> void:
	visible = false
	set_process_input(false)
	for i in 2:
		await get_tree().physics_frame
	get_tree().paused = false
	queue_free()
