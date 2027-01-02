extends CanvasLayer
## 持ち物の画面。I か Tab で開く。
## 上のタブ（ステータス・武器・防具・アクセサリー・素材・消耗品・サブ・魔法）は、左右の矢印か Q／W（Tab）で切りかえる。
##   ・タブの行にいる間（ステータスのタブ、または格子のいちばん上で「上」）：左右でタブが動く。「下」で格子へ
##   ・格子の中：矢印で物を選ぶ。左はし・右はしで さらに左右を押すと、となりのタブへ
## 選んだ物の効果と、装備したあとのステータスが右に出る。E：装備する／はずす　D・Esc・I：とじる
## タブの行・下の案内・ステータスのページは _paint() が自分で描く（字の道具は UiSkin）。
## アイコンの絵は assets/icons/（描くプログラムは tools/art/icons.py）。

const TABS := [
	{"name": "ステータス", "slots": [], "status": true},
	{"name": "武器", "slots": ["weapon"]},
	{"name": "防具", "slots": ["armor", "shield", "helmet", "shoes"]},
	{"name": "アクセサリー", "slots": ["accessory"]},
	{"name": "素材", "slots": []},
	{"name": "消耗品", "slots": [], "use": true},      # 回復びんと、items.gd の CONSUMABLES
	{"name": "サブ", "slots": [], "kind": "sub"},      # サブ武器（G）
	{"name": "魔法", "slots": [], "kind": "spell"},    # 魔法（F）
]
const MATERIAL_INFO := {
	"bone": "骸骨や 墓の手が落とす", "fang": "狼・こうもり・カラスなどが落とす", "hide": "オーク・魚人などが落とす",
	"silk": "蜘蛛が落とす", "iron": "兵士・弓兵・槍兵などが落とす", "steel": "重い騎士や聖騎士が落とす",
	"magic": "目玉・どろどろが落とす", "spirit": "司祭・亡霊・死神が落とす", "ember": "火のこうもり・鍛冶屋が落とす",
	"scale": "氷の竜・初代の王・この先の強敵が落とす",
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
var _icon_kept := {}
var _on_tabs := true         # タブの行にいる（左右でタブが動く）
var _canvas: Control         # タブの行・下の案内・ステータスのページを描く所
var _cells: Array[Panel] = []
var _icons: Array[TextureRect] = []
var _marks: Array[ColorRect] = []
var _cursor: Panel
var _name: Label
var _desc: Label
var _head: Label
var _stats: Array[Label] = []
var _action: Label
var _trait: Label
var _stars: Array[Polygon2D] = []
var _more: Label
var _grid_nodes: Array[Control] = []      # ステータスのタブでは かくす物
var _status_nodes: Array[Control] = []    # ステータスのタブだけで 見せる物
var _portrait: TextureRect
var _portrait_tex: AtlasTexture
var _t := 0.0


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("inventory_menu")
	UiSkin.backdrop(self)
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_paint)
	add_child(_canvas)
	for i in COLS * ROWS:
		var cell := Panel.new()
		cell.position = GRID + Vector2(i % COLS, i / COLS) * CELL
		cell.size = Vector2(CELL - 2, CELL - 2)
		cell.add_theme_stylebox_override("panel", UiSkin.box("slot", 3, 3))
		add_child(cell)
		_cells.append(cell)
		_grid_nodes.append(cell)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE      # 絵は2倍の細かさ。大きさは size で決める
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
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
	var px := 168.0
	_name = _label(Vector2(px, 32), Vector2(298, 22), C_GOLD)
	_name.add_theme_font_size_override("font_size", UiSkin.FS_L)
	_desc = _label(Vector2(px, 61), Vector2(296, 42))
	_desc.clip_text = false
	_desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_desc.add_theme_constant_override("line_spacing", -1)
	for i in 5:
		var star := Polygon2D.new()
		var pts := PackedVector2Array()
		for k in 10:
			var r := 6.5 if k % 2 == 0 else 2.8
			pts.append(Vector2(sin(k * PI / 5.0), -cos(k * PI / 5.0)) * r)
		star.polygon = pts
		star.position = Vector2(px + 52 + i * 15, 71)
		star.visible = false
		add_child(star)
		_stars.append(star)
	_head = _label(Vector2(px, 104), Vector2(298, 18), C_GOLD)
	_head.add_theme_font_size_override("font_size", UiSkin.FS_S)
	for i in 5:
		_stats.append(_label(Vector2(px + 8, 120 + i * 16), Vector2(288, 18)))
	_action = _label(Vector2(px, 201), Vector2(296, 18), C_GOLD)
	_action.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	KeyLine.on(_action)
	_trait = _label(Vector2(12, 228), Vector2(456, 18))      # 武器の個性（中身は scripts/core/weapon_traits.gd）
	_trait.add_theme_font_size_override("font_size", UiSkin.FS_S)
	_more = _label(Vector2(10, 144), Vector2(146, 18), C_DIM)
	_more.add_theme_font_size_override("font_size", UiSkin.FS_S)
	_grid_nodes.append(_more)
	_grid_nodes.append_array([_name, _desc, _head, _action])
	for st in _stats:
		_grid_nodes.append(st)
	_build_status()
	_refresh()
	get_tree().paused = true


## ステータスのタブ：主人公の絵、レベルと強さ、いまの装備、覚えた技
func _build_status() -> void:
	var frame := Panel.new()
	frame.position = Vector2(12, 32)
	frame.size = Vector2(140, 112)
	frame.add_theme_stylebox_override("panel", UiSkin.box("slot", 3, 3))
	frame.clip_contents = true
	add_child(frame)
	_status_nodes.append(frame)
	_portrait_tex = AtlasTexture.new()
	_portrait_tex.atlas = Game.hero_texture()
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


func _process(delta: float) -> void:
	# 主人公の絵を ゆっくり動かす（立ちポーズの4コマ）
	_t += delta
	if _portrait_tex != null:
		_portrait_tex.region = Rect2((int(_t * 5.0) % 4) * 128, 0, 128, 96)
	if _on_tabs:
		_canvas.queue_redraw()      # タブの左右のしるしが ゆれる


func _refresh_status() -> void:
	Game.apply_look(_portrait.material as ShaderMaterial)
	_portrait_tex.atlas = Game.hero_texture()


## 小さな絵を1枚 描く（ドットのまま）
func _pic(tex: Texture2D, pos: Vector2, mod := Color.WHITE) -> void:
	if tex != null:
		_canvas.draw_texture(tex, pos.round(), mod)


## タブの行・下の案内・（ステータスのタブなら）ステータスのページを描く
func _paint() -> void:
	var c := _canvas
	# ---- タブの行 ----
	var pad := 12.0
	var total := 0.0
	for t in TABS:
		total += UiSkin.width(t["name"]) + pad
	var x := roundf((480.0 - total) * 0.5 + pad * 0.5)
	UiSkin.key_dot(c, Vector2(13, 13), "Q")
	UiSkin.key_dot(c, Vector2(467, 13), "W")
	for i in TABS.size():
		var name: String = TABS[i]["name"]
		var w := UiSkin.width(name)
		if i == _tab:
			if _on_tabs:      # タブの行にいる間は、下じきと 左右のしるしを出す
				c.draw_texture_rect(UiSkin.tex("band"), Rect2(x - 12, 5, w + 24, 17), false, Color(1, 1, 1, 0.9))
				var bob := roundf(sin(_t * 6.0))
				UiSkin.text(c, Vector2(x - 11 - bob, 5), "＜", C_GOLD, UiSkin.FS_S)
				UiSkin.text(c, Vector2(x + w + bob, 5), "＞", C_GOLD, UiSkin.FS_S)
			UiSkin.text(c, Vector2(x, 4), name, C_GOLD)
			c.draw_rect(Rect2(x - 2, 22, w + 4, 1), C_GOLD)
			UiSkin.gem(c, Vector2(roundf(x + w * 0.5), 22))
		else:
			UiSkin.text(c, Vector2(x, 4), name, C_DIM)
		x += w + pad
	UiSkin.rule_center(c, Vector2(240, 24), 464.0, 1.0, false, Color(UiSkin.C_LINE, 0.8))
	# ---- 下の案内と、お金・残り火 ----
	UiSkin.rule_center(c, Vector2(240, 247), 464.0, 1.0, false, Color(UiSkin.C_LINE, 0.6))
	var kx := 10.0
	if _on_tabs:
		kx = UiSkin.button(c, Vector2(kx, 250), "左右", "タブ")
		if not _is_status_tab() and not _ids.is_empty():
			kx = UiSkin.button(c, Vector2(kx, 250), "下", "中へ")
	else:
		kx = UiSkin.button(c, Vector2(kx, 250), "矢印", "えらぶ")
		kx = UiSkin.button(c, Vector2(kx, 250), "上", "タブへ")
	kx = UiSkin.button(c, Vector2(kx, 250), "D", "とじる")
	var souls := str(Game.souls)
	var gold := str(Game.gold)
	var rx := 470.0 - UiSkin.width(souls)
	UiSkin.text(c, Vector2(rx, 249), souls, C_TEXT)
	_pic(UiSkin.tex("ember"), Vector2(rx - 16, 250))
	rx -= 30.0 + UiSkin.width(gold)
	UiSkin.text(c, Vector2(rx, 249), gold, C_GOLD)
	_pic(UiSkin.tex("coin"), Vector2(rx - 15, 253))
	if _is_status_tab():
		_paint_status()
	else:
		# 右の説明の下じき
		c.draw_rect(Rect2(160, 28, 312, 196), Color(0.02, 0.02, 0.05, 0.35))
		for edge in [Rect2(160, 28, 312, 1), Rect2(160, 223, 312, 1), Rect2(160, 28, 1, 196), Rect2(471, 28, 1, 196)]:
			c.draw_rect(edge, Color(UiSkin.C_LINE, 0.45))
		if not _ids.is_empty():
			UiSkin.rule(c, Vector2(168, 57), 296.0, Color(UiSkin.C_LINE, 0.8))
		c.draw_rect(Rect2(12, 164, 6, 6), C_GOLD)
		UiSkin.text(c, Vector2(22, 159), "装備中のしるし", C_DIM, UiSkin.FS_S)


## ステータスのページ：左に主人公とレベル、右に強さ・5つの数字・いまの装備・覚えた技
func _paint_status() -> void:
	var c := _canvas
	var p := get_tree().get_first_node_in_group("player") as Player
	var st := _status(Game.equipped)
	# 左：レベル
	UiSkin.rule_center(c, Vector2(82, 150), 130.0)
	var lv := str(Game.player_level())
	var lw := UiSkin.width("レベル", UiSkin.FS_S) + 6.0 + UiSkin.width(lv, UiSkin.FS_XL)
	var lx := roundf(82.0 - lw * 0.5)
	UiSkin.text(c, Vector2(lx, 167), "レベル", C_DIM, UiSkin.FS_S)
	UiSkin.text(c, Vector2(lx + UiSkin.width("レベル", UiSkin.FS_S) + 6.0, 153), lv, C_GOLD, UiSkin.FS_XL)
	# 右：強さ（2列の表。名前は うすく、数字は右にそろえる）
	var x0 := 166.0
	var colw := 146.0
	UiSkin.section(c, Vector2(x0, 28), 304.0, "強さ")
	var hp_now := roundi(p.hp) if p != null else roundi(st[0][1])
	var rows := [
		["HP", "%d／%d" % [hp_now, roundi(st[0][1])], "スタミナ", "%d" % roundi(st[1][1])],
		["攻撃力", "%d" % roundi(st[2][1]), "魔法の力", "%d" % Game.magic_power()],
		["ダメージ軽減", "%d％" % roundi(st[3][1]), "足の速さ", "%d％" % roundi(st[4][1])],
		["リーチ", "%d％" % roundi(Game.reach() * 100.0), "", ""],
	]
	for r in rows.size():
		var y := 44.0 + r * 16.0
		for k in 2:
			var cx := x0 + 4.0 + k * (colw + 12.0)
			if rows[r][k * 2] == "":
				continue
			UiSkin.text(c, Vector2(cx, y), rows[r][k * 2], C_DIM)
			UiSkin.text_right(c, Vector2(cx + colw - 6.0, y), rows[r][k * 2 + 1], C_TEXT)
			c.draw_rect(Rect2(cx, y + 16, colw - 6.0, 1), Color(UiSkin.C_LINE, 0.22))
	# 5つの数字（かがり火で上げる。かがり火の画面と同じく「上げた回数＋1」）
	var five := [["vitality", "生命", Game.vitality + 1], ["endurance", "持久", Game.endurance + 1], ["strength", "筋力", Game.strength + 1],
		["defense", "防御", Game.defense_total() + 1], ["magic", "魔力", Game.magic_total() + 1]]
	for i in five.size():
		var fx := x0 + 4.0 + i * 61.0
		_pic(UiSkin.tex("stat_" + five[i][0]), Vector2(fx, 115))
		var fw := UiSkin.text(c, Vector2(fx + 17, 112), five[i][1], C_DIM, UiSkin.FS_S)
		UiSkin.text(c, Vector2(fx + 20 + fw, 110), str(five[i][2]), C_TEXT)
	# いまの装備（絵つき）
	UiSkin.section(c, Vector2(x0, 131), 304.0, "いまの装備")
	var i := 0
	var slot_box := UiSkin.box("slot", 3, 3)
	for slot in Game.SLOTS:
		var id: String = Game.equipped.get(slot, "")
		var short: String = {"weapon": "剣", "armor": "鎧", "shield": "盾", "helmet": "頭", "shoes": "靴", "accessory": "飾"}.get(slot, "")
		var at := Vector2(x0 + 4.0 + (i % 2) * (colw + 12.0), 146.0 + (i / 2) * 27.0)
		c.draw_style_box(slot_box, Rect2(at, Vector2(26, 26)))
		var name := str(Game.EQUIPMENT[id]["name"]) if id != "" else "なし"
		var icon_id := id
		if slot == "accessory" and Game.accessory_slots > 1:      # 2つ以上付けられるときは、数だけ出す（名前はアクセサリーのタブ）
			var worn := _worn_accessories()
			name = "%d／%d こ装備" % [worn, Game.accessory_slots]
			for an in Game.accessory_names():
				if icon_id == "" and Game.equipped.get(an, "") != "":
					icon_id = Game.equipped[an]
			id = icon_id
		if icon_id != "":
			var pic := _icon(icon_id)
			if pic != null:
				c.draw_texture_rect(pic, Rect2((at + Vector2(1, 1)).round(), Vector2(24, 24)), false)
		UiSkin.text(c, at + Vector2(31, 7), short, C_DIM, UiSkin.FS_S)
		UiSkin.text(c, at + Vector2(46, 5), name, C_TEXT if id != "" else C_DIM)
		i += 1
	# 覚えた技（入るだけ ならべて、あふれたら次の行）
	var names := []
	for sk in Game.skills:
		if Game.SKILLS.has(sk):
			names.append(Game.SKILLS[sk]["name"])
	# 左下：覚えた技（入るだけ ならべて、あふれたら次の行。5行まで）
	UiSkin.section(c, Vector2(12, 188), 140.0, "覚えた技")
	if names.is_empty():
		UiSkin.text(c, Vector2(16, 202), "まだない", C_DIM, UiSkin.FS_S)
	var tx := 16.0
	var ty := 202.0
	for n in names.size():
		var word: String = names[n] + ("・" if n < names.size() - 1 else "")
		var ww := UiSkin.width(word, UiSkin.FS_S)
		if tx + ww > 154.0 and tx > 16.0:
			tx = 16.0
			ty += 11.0
		if ty > 236.0:
			break
		UiSkin.text(c, Vector2(tx, ty), word, C_TEXT, UiSkin.FS_S)
		tx += ww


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
	# 一度読んだ絵は持っておく（_paint で描く絵は、だれかが持っていないと 白い四角になる）
	if not _icon_kept.has(id):
		var path := "res://assets/icons/%s.png" % id
		_icon_kept[id] = UiSkin.tex("flask") if id == "flask" else (load(path) if ResourceLoader.exists(path) else null)
	return _icon_kept[id]


## タブを切りかえる（dir：+1 で右、-1 で左）
## Q・W で動かしたときは、すぐ格子の中へ（keep_on_tabs＝矢印で動かしたとき：タブの行にいるまま）
func switch_tab(dir: int, keep_on_tabs := false) -> void:
	_on_tabs = keep_on_tabs
	_tab = (_tab + dir + TABS.size()) % TABS.size()
	_index = 0
	_scroll = 0
	Game.sfx("ui", -8.0)
	_refresh()


func _is_status_tab() -> bool:
	return TABS[_tab].get("status", false)


func _is_material_tab() -> bool:
	return TABS[_tab]["slots"].is_empty() and not _is_status_tab() and _kind() == "" and not _is_use_tab()


## 消耗品のタブか
func _is_use_tab() -> bool:
	return TABS[_tab].get("use", false)


## "sub"（サブ武器のタブ）、"spell"（魔法のタブ）、それ以外は ""
func _kind() -> String:
	return TABS[_tab].get("kind", "")


func _refresh() -> void:
	_trait.text = ""
	_show_stars(0)
	_canvas.queue_redraw()
	for n in _grid_nodes:
		n.visible = not _is_status_tab()
	for n in _status_nodes:
		n.visible = _is_status_tab()
	_ids = []
	if _is_status_tab():
		_on_tabs = true
		_refresh_status()
		return
	if _is_material_tab():
		# 手に入れた物だけを出す（まだ持っていない素材は見せない）
		for id in ["gold", "souls"] + Game.MATERIALS.keys():
			if _count(id) > 0 and not Items.CONSUMABLES.has(id):
				_ids.append(id)
	elif _is_use_tab():
		_ids = ["flask"]
		for id in Items.CONSUMABLES:      # 骨の矢は、弓を手に入れたら 0本でも出す
			if _count(id) > 0 or (id == "arrow_bone" and Game.sub_level("bow") > 0):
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
	if _ids.is_empty():
		_on_tabs = true
	_cursor.visible = not _ids.is_empty() and not _on_tabs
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
	if _is_use_tab():
		_refresh_use(id)
		return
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
	var q := Game.grade_of(id)
	if q != 0 and Game.owned.has(id):      # 錬成所のハンマーで付いた 出来ばえ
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
	elif _is_material_tab() or _is_use_tab():
		if _count(_ids[i]) <= 0:
			_icons[cell_i].modulate = Color(0.35, 0.35, 0.4, 0.7)
		elif _is_use_tab() and _ids[i] == Game.current_arrow():      # いま使う矢
			_marks[cell_i].visible = true
			_cells[cell_i].add_theme_stylebox_override("panel", UiSkin.box("slot_on", 3, 3))
	elif Game.is_equipped(_ids[i]):
		_marks[cell_i].visible = true
		_cells[cell_i].add_theme_stylebox_override("panel", UiSkin.box("slot_on", 3, 3))


## 消耗品のタブの右がわ
func _refresh_use(id: String) -> void:
	if id == "flask":
		_name.text = "回復びん　%d／%d" % [Game.flasks, Game.flasks_max]
		_desc.text = "飲むと、HPが回復する"
		_stats[0].text = "かがり火で休むと、いっぱいにもどる"
	else:
		_name.text = "%s　%d／%d本" % [Game.MATERIALS[id], Game.material_count(id), Items.ARROW_MAX]
		_desc.text = Items.ARROWS[id]["desc"]
		_stats[0].text = {"arrow_bone": "弓兵と骸骨が落とす", "arrow_iron": "弓兵が落とす"}.get(id, "敵は落とさない")
		_action.text = "使っている" if Game.current_arrow() == id else ("E：この矢を使う" if _count(id) > 0 else "")
		_stats[1].text = "錬成所の「消耗品」で、10本ずつ作れる"
	for s in _stats:
		s.add_theme_color_override("font_color", C_DIM)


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
	if id == "flask":
		return Game.flasks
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
	var first_press := not event.is_echo()
	var grid := not _on_tabs and not _is_status_tab() and not _ids.is_empty()
	if event.is_action_pressed("ui_right", true):
		if not grid:
			if first_press:
				switch_tab(1, true)
			return
		if _index % COLS == COLS - 1 or _index == _ids.size() - 1:      # 右はしで さらに右：となりのタブへ
			if first_press:
				switch_tab(1)
			return
		_move(1, 0)
	elif event.is_action_pressed("ui_left", true):
		if not grid:
			if first_press:
				switch_tab(-1, true)
			return
		if _index % COLS == 0:                                          # 左はしで さらに左：となりのタブへ
			if first_press:
				switch_tab(-1)
			return
		_move(-1, 0)
	elif event.is_action_pressed("ui_down", true):
		if _on_tabs:
			if not _is_status_tab() and not _ids.is_empty():
				_on_tabs = false
				Game.sfx("ui", -10.0)
		else:
			_move(0, 1)
	elif event.is_action_pressed("ui_up", true):
		if grid and _index / COLS == 0:                                 # いちばん上で さらに上：タブの行へ
			_on_tabs = true
			Game.sfx("ui", -10.0)
		elif grid:
			_move(0, -1)
	elif event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		if _on_tabs:
			if not _is_status_tab() and not _ids.is_empty():      # タブの行で決定：格子へ入る
				_on_tabs = false
		elif not _ids.is_empty() and _kind() == "sub":
			Game.sub_equipped = _ids[_index]
			Game.sfx("ui", -4.0)
			Game.save_game()
		elif not _ids.is_empty() and _is_use_tab():
			if Items.ARROWS.has(_ids[_index]) and _count(_ids[_index]) > 0:
				Game.arrow_equipped = _ids[_index]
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
