extends "res://scripts/ui/smith_menu.gd"
## 魔法を育てる画面。錬成所の魔導士（scripts/world/mage.gd）に話しかけると開く。【装備・錬成担当のファイル】
## ↑↓：選ぶ　E／Enter／A：育てる　D／Esc：とじる。覚えた魔法だけが ならぶ。
## 段階ごとの強さ・説明・値段は scripts/player/spells.gd（STAGES・NOTES・COST_*）。色・わく・とじ方は smith_menu.gd の物を使う（smith_menu.gd を直したら、テスト mage も回す）。

## 第1ワールドの素材（はじめから名前を見せる）。ほかは、そのワールドへ行けるまで「？？？」
const KNOWN := ["bone", "fang", "hide", "silk", "iron", "steel", "magic", "spirit", "ember", "scale", "hardbone", "leather", "ingot", "alloy", "crystal", "dragoncore"]
const LIST_ROWS := 8
const C_OK := Color(0.6, 0.9, 0.6)

var _rows: Array[Label] = []
var _row_icons: Array[TextureRect] = []
var _cost_rows: Array[Label] = []
var _cost_icons: Array[TextureRect] = []
var _bag: Label
var _ups: Array[Polygon2D] = []
var _pips: Array = []          # 段階の目もり（1つの魔法に5つ）
var _next: Label
var _nums: Label
var _pic: AnimatedSprite2D
var _glow: ColorRect


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ids = Game.known_spells()
	_index = maxi(0, _ids.find(Game.current_spell()))
	_build()
	_refresh()
	get_tree().paused = true


func _icon(pos: Vector2, s: float) -> TextureRect:
	var ic := TextureRect.new()
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE      # 絵は2倍の細かさ。大きさは size で決める
	ic.position = pos
	ic.size = Vector2(24, 24)
	ic.scale = Vector2(s, s)
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(ic)
	return ic


func _tex(id: String) -> Texture2D:
	var path := "res://assets/icons/%s.png" % id
	return load(path) if ResourceLoader.exists(path) else null


## 値段の行を出す。cost＝{"gold": お金, "souls": 残り火, "mats": {素材: 数}}
func _show_cost(cost: Dictionary, _before := "") -> void:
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
	for i in _cost_rows.size():
		if i < lines.size():
			_cost_icons[i].texture = _tex(lines[i][0])
			_cost_rows[i].text = lines[i][1]
			_cost_rows[i].add_theme_color_override("font_color", C_OK if lines[i][2] else C_BAD)
		else:
			_cost_icons[i].texture = null
			_cost_rows[i].text = ""


func _process(delta: float) -> void:
	_t += delta


func _rect(pos: Vector2, size: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = color
	add_child(r)
	return r


func _build() -> void:
	UiSkin.backdrop(self)      # 全画面のメニューの背景（どのメニューも同じ絵）
	_info = _canvas(Rect2(0, 0, 480, 270), func():
		_panel(_info, Rect2(6, 26, 92, 196), Color(0.45, 0.5, 1.0, 0.16))
		_panel(_info, Rect2(102, 26, 142, 196))
		_panel(_info, Rect2(248, 26, 226, 196)))
	_label(Vector2(8, 1), Vector2(70, 20), C_GOLD).text = "魔導士"
	var keys := KeyLine.on(_label(Vector2(78, 3), Vector2(396, 20), C_DIM))
	keys.text = "上下：えらぶ　E：育てる　D：とじる"
	# 左：魔導士の絵
	_glow = _rect(Vector2(6, 98), Vector2(92, 90), Color(0.4, 0.45, 1.0, 0.06))
	_pic = AnimatedSprite2D.new()
	_pic.sprite_frames = Mage.frames()
	_pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pic.position = Vector2(54, 147)
	add_child(_pic)
	_pic.play("idle")
	_pic.animation_finished.connect(func(): _pic.play("idle"))
	# まん中：覚えた魔法
	for i in LIST_ROWS:
		var y := 31 + i * 24
		_rows.append(_label(Vector2(107, y - 4), Vector2(140, 22)))
		_row_icons.append(_icon(Vector2(120, y - 4), 1.0))
		var up := Polygon2D.new()      # 緑の三角＝いま育てられる
		up.polygon = PackedVector2Array([Vector2(0, 7), Vector2(4, 0), Vector2(8, 7)])
		up.color = Color(0.62, 1.0, 0.55)
		up.position = Vector2(235, y + 4)
		add_child(up)
		_ups.append(up)
		var five := []
		for k in 5:
			five.append(_rect(Vector2(146 + k * 9, y + 19), Vector2(7, 2), C_DIM))
		_pips.append(five)
	# 右：次の段階
	_name = _label(Vector2(254, 26), Vector2(222, 22), C_GOLD)
	_desc = _label(Vector2(254, 44), Vector2(222, 22), C_DIM)
	_next = _label(Vector2(254, 63), Vector2(222, 40))
	_next.clip_text = false
	_next.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_next.add_theme_constant_override("line_spacing", -4)
	_nums = _label(Vector2(254, 99), Vector2(222, 20), Color(0.7, 0.8, 1.0))
	for i in 6:
		_cost_icons.append(_icon(Vector2(254, 123 + i * 16), 0.66))
		_cost_rows.append(_label(Vector2(272, 120 + i * 16), Vector2(204, 20)))
	_state = KeyLine.on(_label(Vector2(254, 201), Vector2(222, 22), C_GOLD))
	_bag = _label(Vector2(8, 223), Vector2(464, 44))
	_bag.add_theme_constant_override("line_spacing", -3)


func _refresh() -> void:
	for i in LIST_ROWS:
		var on := i < _ids.size()
		_rows[i].text = ""
		_row_icons[i].texture = null
		_ups[i].visible = i < _ids.size() and Spells.can_grow(_ids[i])
		if on:
			_rows[i].text = "%s　　%s" % ["＞" if i == _index else "　", Game.SPELLS[_ids[i]]["name"]]
			_rows[i].add_theme_color_override("font_color", C_GOLD if i == _index else C_TEXT)
			_row_icons[i].texture = load("res://assets/icons/spell_%s.png" % _ids[i])
		for k in 5:
			_pips[i][k].visible = on
			_pips[i][k].color = C_DIM.darkened(0.45) if not on or k >= Game.spell_level(_ids[i]) else SpellFx.COLORS[_ids[i]][1]
	_bag.text = "お金 %d　残り火 %d\n育てた魔法は、F を長押しして ためると出せる" % [Game.gold, Game.souls]
	if _ids.is_empty():
		_name.text = "魔法を育てる"
		_desc.text = ""
		_next.text = "まだ魔法を覚えていない。\n宝箱の「魔法の本」を探せ"
		_nums.text = ""
		_state.text = ""
		_show_cost({})
		return
	var id: String = _ids[_index]
	var lv := Game.spell_level(id)
	_name.text = "%s%s　Lv%d" % [Game.SPELLS[id]["name"], Elements.tag_of("spell", id), lv]
	_desc.text = Spells.NOTES[id][lv - 1]
	if lv >= Spells.MAX_STAGE:
		_next.text = "もう教えることはない。\nよくぞ ここまで育てた"
		_nums.text = "MP %d%s" % [int(Spells.mp(id, lv)), _power(id, lv)]
		_state.text = "いちばん上まで育っている"
		_show_cost({})
		return
	_next.text = "» Lv%d\n%s" % [lv + 1, Spells.NOTES[id][lv]]
	_nums.text = "MP %d » %d%s" % [int(Spells.mp(id, lv)), int(Spells.mp(id, lv + 1)), _power(id, lv, lv + 1)]
	var cost := Spells.grow_cost(id, lv)
	_show_cost(cost)
	var hidden := false
	var i := int(cost["gold"] > 0) + int(cost["souls"] > 0)
	for m in cost["mats"]:
		if _secret(m, lv + 1):
			_cost_rows[i].text = "？？？ %d" % int(cost["mats"][m])
			_cost_icons[i].texture = null
			hidden = true
		i += 1
	_state.text = "E：育てる" if Spells.can_grow(id) else ("まだ見ぬ地の素材がいる" if hidden else "素材かお金が足りない")


func _power(id: String, a: int, b := 0) -> String:
	if Spells.of(id, "power", 5) <= 0.0:
		return ""
	return "　威力 %.1f" % Spells.of(id, "power", a) + (" » %.1f" % Spells.of(id, "power", b) if b > 0 else "")


## まだ行けないワールドの素材か（名前を見せない。ネタバレ防止）
func _secret(m: String, to: int) -> bool:
	return m not in KNOWN and Game.material_count(m) == 0 and not Game.world_unlocked(to - 3)


func _input(event: InputEvent) -> void:
	if event is InputEventMouse or not event.is_pressed():
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("roll") or event.is_action_pressed("pause"):
		_close()
		return
	if _ids.is_empty():
		return
	if event.is_action_pressed("ui_down", true) or event.is_action_pressed("menu_down", true):
		_index = (_index + 1) % _ids.size()
		Game.sfx("ui", -10.0)
	elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("menu_up", true):
		_index = (_index - 1 + _ids.size()) % _ids.size()
		Game.sfx("ui", -10.0)
	elif event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		var id: String = _ids[_index]
		if Spells.grow(id):
			Spells.sound(id, "cast", 0.0)
			Game.sfx("skill", -4.0)
			_pic.play("grow")
			var c: Color = SpellFx.COLORS[id][1]
			_glow.color = Color(c.r, c.g, c.b, 0.5)
			create_tween().tween_property(_glow, "color", Color(0.4, 0.45, 1.0, 0.06), 0.9)
		else:
			Game.sfx("ui", -4.0, 0.0)
	_refresh()
