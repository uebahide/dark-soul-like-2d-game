class_name Hud
extends CanvasLayer
## 画面の表示：HP・スタミナ・回復びん・残り火・ボスのHP・メッセージ・かがり火メニュー。
## 表示の部品は、このスクリプトの _build() で作っている（色や位置はここで変えられる）。

const C_BACK := Color(0.04, 0.03, 0.07, 0.85)
const C_HP := Color(0.78, 0.16, 0.17)
const C_STAMINA := Color(0.35, 0.72, 0.36)
const C_GOLD := Color(0.93, 0.76, 0.42)
const C_TEXT := Color(0.9, 0.88, 0.82)
const BAR_X := 31.0      # バーの左はし
const BAR_BASE := 60.0    # HP・スタミナが 100 のときのバーの長さ
const MP_W := 44.0        # MPのバーの長さ
const BAR_MAX := 200.0   # バーの長さの上限

const REST_ITEMS := [
	{"id": "vitality", "label": "生命力", "help": "HPアップ"},
	{"id": "endurance", "label": "持久力", "help": "スタミナアップ"},
	{"id": "strength", "label": "筋力", "help": "攻撃力アップ"},
	{"id": "defense", "label": "防御力", "help": "ダメージ軽減"},
	{"id": "magic", "label": "魔力", "help": "魔法とMPアップ"},
	{"id": "travel", "label": "かがり火へ移動", "help": ""},
	{"id": "world", "label": "ワールドを選ぶ", "help": ""},
	{"id": "leave", "label": "立ち上がる", "help": ""},
]

var player: Player
var boss: Boss
var _goal_tag: GoalTag
var _goal_box: Control
var _goal_rows: Array[Label] = []
var _goal_t := 0.0

var _hp_bar: TextureRect
var _hp_back: NinePatchRect
var _hp_lag: TextureRect
var _hp_tip: ColorRect
var _st_bar: TextureRect
var _mp_back: NinePatchRect
var _mp_bar: TextureRect
var _flask_icon: TextureRect
var _level_label: Label
var _menu_level: Label
var _menu_next: Label
var _tool_slots: Array[TextureRect] = []
var _prompt_box: PanelContainer
var _toast_box: PanelContainer
var _menu_cursor: TextureRect
var _menu_band: TextureRect
var ring: ToolRing
var _tool_icons: Array[TextureRect] = []
var _tool_keys: Array[Label] = []
var _tool_shown := ["", ""]
var _st_back: NinePatchRect
var _flask_label: Label
var _souls_label: Label
var _gold_label: Label
var _toast: Label
var _toast_time := 0.0
var _bag_label: Label
var _prompt: Label
var _banner: Label
var _banner_sub: Label
var _boss_box: Control
var _boss_bar: TextureRect
var _boss_lag: TextureRect
var _boss_name: Label
var _fade: ColorRect
var _death_label: Label
var _menu: Panel
var _menu_labels: Array[Label] = []
var _menu_info: Label
var _pause: Panel
var _skill_list: Label
var _clear: Panel

var _menu_open := false
var _menu_index := 0
var _lag_hp := 1.0
var _boss_lag_v := 1.0
var _souls_shown := 0.0
var _banner_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_build()
	ring = ToolRing.new()        # 魔法とサブ武器の「えらぶ輪」（R・T）
	add_child(ring)
	Game.banner.connect(show_banner)
	Game.loot.connect(_show_loot)
	Game.souls_changed.connect(func(): pass)
	_souls_shown = Game.souls


func setup(p: Player) -> void:
	player = p
	ring.player = p


# ---------- 部品を作る ----------
func _rect(parent: Node, pos: Vector2, size: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _label(parent: Node, pos: Vector2, size: Vector2, text: String, font_size := 16, color := C_TEXT, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# HP・スタミナ・MP（左上）。わく → 中身 → 左の丸いかざり の順に重ねる
	_hp_back = UiSkin.frame(root, "bar_frame", Vector2(BAR_X - 3, 6), Vector2(106, 12), 4, 2)
	_hp_lag = UiSkin.stretch(root, "bar_lag", Vector2(BAR_X, 8), Vector2(100, 8))
	_hp_bar = UiSkin.stretch(root, "bar_hp", Vector2(BAR_X, 8), Vector2(100, 8))
	_hp_tip = _rect(root, Vector2(BAR_X, 8), Vector2(1, 8), Color(1.0, 0.9, 0.8, 0.55))
	_st_back = UiSkin.frame(root, "bar_frame", Vector2(BAR_X - 3, 17), Vector2(106, 8), 4, 2)
	_st_bar = UiSkin.stretch(root, "bar_st", Vector2(BAR_X, 19), Vector2(100, 4))
	# MP（魔法を1つでも使えるときだけ出す）
	_mp_back = UiSkin.frame(root, "bar_frame", Vector2(BAR_X - 3, 24), Vector2(MP_W + 6, 7), 4, 2)
	_mp_bar = UiSkin.stretch(root, "bar_mp", Vector2(BAR_X, 26), Vector2(MP_W, 3))
	# 左の丸いかざりの中に、今のレベル
	UiSkin.image(root, "emblem", Vector2(2, 2))
	_level_label = _label(root, Vector2(2, 5), Vector2(28, 20), "1", 16, Color(1.0, 0.93, 0.74), HORIZONTAL_ALIGNMENT_CENTER)

	# 回復びん（バーの下）と、いまのサブ武器・魔法のアイコン
	_flask_icon = UiSkin.image(root, "flask", Vector2(6, 37))
	_flask_label = _label(root, Vector2(24, 40), Vector2(30, 20), "3")
	for i in 2:
		var slot := UiSkin.image(root, "tool_slot", Vector2(52 + i * 42, 36))
		_tool_slots.append(slot)
		var ic := TextureRect.new()
		ic.position = Vector2(54 + i * 42, 38)
		ic.size = Vector2(24, 24)
		ic.scale = Vector2(0.75, 0.75)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		root.add_child(ic)
		_tool_icons.append(ic)
		_tool_keys.append(_label(root, Vector2(75 + i * 42, 39), Vector2(20, 20), "G" if i == 0 else "F", 16, Color(0.7, 0.7, 0.75)))

	# お金と残り火（右下）。しるし＋数字
	UiSkin.image(root, "fade_plate", Vector2(396, 228))
	UiSkin.image(root, "coin", Vector2(408, 233))
	UiSkin.image(root, "ember", Vector2(408, 249))
	_gold_label = _label(root, Vector2(330, 229), Vector2(144, 20), "0", 16, C_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_souls_label = _label(root, Vector2(330, 246), Vector2(144, 20), "0", 16, C_TEXT, HORIZONTAL_ALIGNMENT_RIGHT)

	# 手に入れた物の知らせ（左下）と、「E：休む」などの案内（下の中央）。文字の長さに合わせて札がのびる
	_toast_box = _plate(root, Vector2(6, 242), Vector2(300, 22), false)
	_toast = _toast_box.get_child(0)
	_toast.add_theme_color_override("font_color", C_GOLD)
	_prompt_box = _plate(root, Vector2(90, 194), Vector2(300, 22), true)
	_prompt = _prompt_box.get_child(0)

	# 錬成の目標の残り素材（右上。goal_tag.gd）
	_goal_tag = GoalTag.new()
	root.add_child(_goal_tag)

	# ボスの目安（右上。霧の門の近くにいる間だけ出る）
	_goal_box = Control.new()
	_goal_box.position = Vector2(280, 4)
	_goal_box.visible = false
	_goal_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_goal_box)
	UiSkin.panel(_goal_box, Vector2.ZERO, Vector2(196, 98)).modulate.a = 0.92
	_label(_goal_box, Vector2(0, 4), Vector2(196, 20), "ボスの目安（今／目安）", 16, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	UiSkin.divider(_goal_box, Vector2(18, 22), 160, false)
	for i in 4:
		_goal_rows.append(_label(_goal_box, Vector2(26, 25 + i * 17), Vector2(160, 20), ""))

	# ボスのHP（下）
	_boss_box = Control.new()
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.visible = false
	root.add_child(_boss_box)
	_boss_name = _label(_boss_box, Vector2(90, 206), Vector2(300, 20), "", 16, C_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	UiSkin.frame(_boss_box, "boss_frame", Vector2(80, 230), Vector2(320, 13), 14, 3)
	_boss_lag = UiSkin.stretch(_boss_box, "bar_lag", Vector2(90, 233), Vector2(300, 7))
	_boss_bar = UiSkin.stretch(_boss_box, "bar_hp", Vector2(90, 233), Vector2(300, 7))

	# 画面を暗くする幕と、中央のメッセージ
	_fade = _rect(root, Vector2.ZERO, Vector2(480, 270), Color(0, 0, 0, 0))
	_banner_sub = _label(root, Vector2(0, 50), Vector2(480, 20), "", 16, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_banner = _label(root, Vector2(0, 68), Vector2(480, 40), "", 32, C_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_banner.modulate.a = 0.0
	_banner_sub.modulate.a = 0.0
	_death_label = _label(root, Vector2(0, 108), Vector2(480, 40), "力尽きた", 32, Color(0.75, 0.12, 0.12), HORIZONTAL_ALIGNMENT_CENTER)
	_death_label.modulate.a = 0.0

	# かがり火メニュー
	_menu = _panel(root, Vector2(232, 14), Vector2(238, 242))
	_label(_menu, Vector2(16, 8), Vector2(100, 20), "かがり火", 16, C_GOLD)
	_menu_level = _label(_menu, Vector2(110, 8), Vector2(112, 20), "", 16, C_TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	UiSkin.divider(_menu, Vector2(24, 28), 190)
	_menu_band = UiSkin.stretch(_menu, "band", Vector2.ZERO, Vector2(214, 18))
	for i in REST_ITEMS.size():
		_menu_labels.append(_label(_menu, Vector2(26, 36 + i * 19), Vector2(204, 20), ""))
	_menu_cursor = UiSkin.image(_menu, "cursor", Vector2.ZERO)
	UiSkin.divider(_menu, Vector2(24, 192), 190, false)
	_menu_info = _label(_menu, Vector2(8, 196), Vector2(222, 20), "", 16, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_menu_next = _label(_menu, Vector2(8, 214), Vector2(222, 20), "", 16, Color(0.62, 0.6, 0.66), HORIZONTAL_ALIGNMENT_CENTER)

	# 一時停止
	_pause = _panel(root, Vector2(24, 22), Vector2(432, 226))
	_label(_pause, Vector2(0, 7), Vector2(432, 20), "一時停止", 16, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	UiSkin.divider(_pause, Vector2(96, 28), 240)
	_label(_pause, Vector2(236, 36), Vector2(190, 20), "覚えた技", 16, C_GOLD)
	_skill_list = _label(_pause, Vector2(236, 54), Vector2(190, 140), "")
	_skill_list.add_theme_constant_override("line_spacing", -5)
	var help := _label(_pause, Vector2(18, 36), Vector2(250, 150),
		"移動　　　左右キー
ジャンプ　↑／スペース
降りる　　↓ 長押し
攻撃 A　　強攻撃 S
回避 D　　走る シフト／C
防御 W　　直後の一撃が強い
回復 Q　　調べる E")
	help.add_theme_constant_override("line_spacing", -5)
	UiSkin.divider(_pause, Vector2(16, 172), 400, false)
	_bag_label = _label(_pause, Vector2(18, 178), Vector2(410, 20), "", 16, C_TEXT)
	_label(_pause, Vector2(0, 198), Vector2(432, 20), "Esc・P：もどる　I：持ち物　T：タイトルへ", 16, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER)

	# クリア画面
	_clear = _panel(root, Vector2(90, 50), Vector2(300, 170))


func _panel(parent: Node, pos: Vector2, size: Vector2) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = size
	p.add_theme_stylebox_override("panel", UiSkin.panel_box())
	p.visible = false
	parent.add_child(p)
	return p


## 文字の長さに合わせて のびる札。center＝まん中にそろえる
func _plate(parent: Node, pos: Vector2, size: Vector2, center: bool) -> PanelContainer:
	var holder := HBoxContainer.new()
	holder.position = pos
	holder.size = size
	holder.alignment = BoxContainer.ALIGNMENT_CENTER if center else BoxContainer.ALIGNMENT_BEGIN
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiSkin.plate_box())
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(box)
	var l := _label(box, Vector2.ZERO, Vector2.ZERO, "")
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.visible = false
	return box


## HP・スタミナのバーの長さ。100 のとき BAR_BASE ドットで、数字が4倍になると長さが2倍（のび方を ゆるくしてある）
static func bar_width(value: float) -> float:
	return roundf(clampf(BAR_BASE * sqrt(maxf(value, 1.0) / 100.0), 24.0, BAR_MAX))


# ---------- 毎フレームの更新 ----------
func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var real := delta / maxf(Engine.time_scale, 0.05)
	_goal_t -= real
	if _goal_t <= 0.0:
		_goal_t = 0.25
		_refresh_goal()
	var max_hp := Game.max_hp()
	var max_st := Game.max_stamina()
	# バーの長さは最大値に合わせて伸びる
	var hp_w := bar_width(max_hp)
	var st_w := bar_width(max_st)
	_hp_back.size.x = hp_w + 6.0
	_st_back.size.x = st_w + 6.0
	var hp_ratio := player.hp / max_hp
	_lag_hp = maxf(hp_ratio, move_toward(_lag_hp, hp_ratio, real * 0.5))
	_hp_bar.size.x = hp_w * hp_ratio
	_hp_lag.size.x = hp_w * _lag_hp
	_st_bar.size.x = st_w * player.stamina / max_st
	_st_bar.modulate = Color.WHITE if player.stamina > 0.0 else Color(0.5, 0.5, 0.5)
	_hp_tip.position.x = BAR_X + maxf(0.0, hp_w * hp_ratio - 1.0)
	_hp_tip.visible = hp_ratio > 0.02
	# HPが3割より少ないと、HPのバーが赤くまたたく（あぶない合図）
	_hp_bar.modulate = Color(1.6, 0.7, 0.7) if hp_ratio > 0.0 and hp_ratio < 0.3 and fmod(Time.get_ticks_msec() / 1000.0, 0.5) < 0.25 else Color.WHITE
	_flask_label.text = "×%d" % Game.flasks
	_level_label.text = "%d" % Game.player_level()
	_flask_icon.texture = UiSkin.tex("flask" if Game.flasks > 0 else "flask_empty")
	_flask_label.modulate = Color.WHITE if Game.flasks > 0 else Color(0.6, 0.6, 0.66)
	var spell := Game.current_spell()
	_mp_back.visible = spell != ""
	_mp_bar.visible = spell != ""
	_mp_bar.size.x = MP_W * clampf(Game.mp / Game.max_mp(), 0.0, 1.0)
	var tool_ids := ["sub_" + Game.sub_equipped if Game.sub_equipped != "" else "", "spell_" + spell if spell != "" else ""]
	for i in 2:
		_tool_icons[i].visible = tool_ids[i] != ""
		_tool_slots[i].visible = tool_ids[i] != ""
		_tool_keys[i].visible = tool_ids[i] != ""
		if tool_ids[i] != "" and _tool_shown[i] != tool_ids[i]:
			_tool_shown[i] = tool_ids[i]
			_tool_icons[i].texture = load("res://assets/icons/%s.png" % tool_ids[i])
	if spell != "":
		_tool_icons[1].modulate = Color.WHITE if Game.mp >= float(Game.SPELLS[spell]["mp"]) else Color(0.4, 0.4, 0.45)

	# 残り火は、数字がするすると増える
	_souls_shown = move_toward(_souls_shown, float(Game.souls), maxf(60.0, absf(Game.souls - _souls_shown) * 4.0) * real)
	_souls_label.text = "%d" % int(round(_souls_shown))
	_gold_label.text = "%d" % Game.gold
	_toast_time = maxf(0.0, _toast_time - real)
	_toast_box.modulate.a = clampf(_toast_time * 2.0, 0.0, 1.0)
	_toast_box.visible = _toast_time > 0.0

	# 調べる案内
	var target := player.interact_target
	if target != null and is_instance_valid(target) and player.state == Player.State.FREE and not _menu_open:
		_prompt.text = "E：%s" % target.get_prompt()
	else:
		_prompt.text = ""
	_prompt_box.visible = _prompt.text != ""
	if _menu_open:
		UiSkin.place_cursor(_menu_cursor, _menu_band, Vector2(10, 36 + _menu_index * 19), 216)

	if boss != null and is_instance_valid(boss):
		var ratio := boss.hp / boss.max_hp
		_boss_lag_v = maxf(ratio, move_toward(_boss_lag_v, ratio, real * 0.3))
		_boss_bar.size.x = 300.0 * ratio
		_boss_lag.size.x = 300.0 * _boss_lag_v


func _unhandled_input(event: InputEvent) -> void:
	if _clear.visible:
		if event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
			Game.go_to_title()
		return
	if _menu_open:
		_menu_input(event)
		return
	if event.is_action_pressed("inventory") and not get_tree().paused and player != null and player.state != Player.State.DEAD:
		var inv := CanvasLayer.new()
		inv.set_script(load("res://scripts/ui/inventory_menu.gd"))
		add_child(inv)
		return
	if event.is_action_pressed("pause") and player != null and player.state != Player.State.DEAD:
		_set_paused(not get_tree().paused)
	elif _pause.visible and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		Game.next_voice()      # 声を 男性 → 女性 → なし と変える
		_refresh_bag()
	elif get_tree().paused and event is InputEventKey and event.pressed and event.physical_keycode == KEY_T:
		Game.save_game()
		Game.go_to_title()


func _show_loot(text: String) -> void:
	_toast.text = text
	_toast_time = 2.2


## 一時停止のいちばん下の行：レベル・お金と、主人公の声（R で変える）
func _refresh_bag() -> void:
	_bag_label.text = "レベル %d　　お金 %d　　R：主人公の声（%s）" % [Game.player_level(), Game.gold, Game.voice_name()]


func _set_paused(value: bool) -> void:
	get_tree().paused = value
	_pause.visible = value
	if value:
		_refresh_bag()
		var lines := ""
		for id in Game.skills:
			if Game.SKILLS.has(id):
				lines += "%s　%s\n" % [Game.SKILLS[id]["name"], Game.SKILLS[id]["key"]]
		_skill_list.text = lines if lines != "" else "まだない\nボスを倒すと覚える"


# ---------- メッセージ ----------
func show_banner(text: String, sub := "", color := C_TEXT) -> void:
	_banner.text = text
	_banner_sub.text = sub
	_banner.add_theme_color_override("font_color", color)
	if _banner_tween:
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.set_ignore_time_scale(true)
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.5)
	_banner_tween.parallel().tween_property(_banner_sub, "modulate:a", 1.0, 0.5)
	_banner_tween.tween_interval(2.2)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.8)
	_banner_tween.parallel().tween_property(_banner_sub, "modulate:a", 0.0, 0.8)


func show_death() -> void:
	_prompt.text = ""
	var t := create_tween()
	t.set_ignore_time_scale(true)
	t.tween_interval(0.6)
	t.tween_property(_death_label, "modulate:a", 1.0, 0.8)
	t.parallel().tween_property(_fade, "color:a", 0.6, 0.8)
	t.tween_interval(1.0)
	t.tween_property(_fade, "color:a", 1.0, 0.6)


## 霧の門の近くにいる間、この先のボスの「目安の強さ」と、いまの自分の強さをならべて出す。足りない所は赤い字
## （目安は resources/power.json の goal。作るのは tools/power_table.py）
func _refresh_goal() -> void:
	var goal := Game.stage_goal()
	var near := false
	var b := get_tree().get_first_node_in_group("boss") as Boss
	if not goal.is_empty() and b != null and not b.active and b.hp > 0.0 and not Game.defeated_bosses.has(b.boss_id):
		for g in get_tree().get_nodes_in_group("boss_gates"):
			var d: Vector2 = (g as Node2D).global_position - player.global_position
			if absf(d.x) < 150.0 and absf(d.y) < 80.0:
				near = true
	_goal_box.visible = near and not _menu_open
	_goal_tag.visible = not _goal_box.visible and not _menu_open
	if not near:
		return
	var rows := [
		["レベル", Game.player_level(), int(goal["level"])],
		["攻撃力", Game.attack_power(), int(goal["attack"])],
		["HP", roundi(Game.max_hp()), int(goal["hp"])],
		["魔法Lv", Game.best_spell_level(), int(goal["magic"])],
	]
	for i in _goal_rows.size():
		var r: Array = rows[i]
		_goal_rows[i].text = "%s　%d／%d" % r
		_goal_rows[i].add_theme_color_override("font_color", C_TEXT if r[1] >= r[2] else Color(0.98, 0.42, 0.36))
	# 魔法をまだ持っていなくても行ける所（目安が Lv1）では、魔法の行は出さない
	_goal_rows[3].visible = int(goal["magic"]) > 1


func show_boss(b: Boss) -> void:
	boss = b
	_boss_lag_v = 1.0
	_boss_name.text = b.display_name
	_boss_box.visible = true


func hide_boss() -> void:
	_boss_box.visible = false
	boss = null


func show_clear() -> void:
	get_tree().paused = true
	Game.save_game()
	for c in _clear.get_children():
		c.queue_free()
	var minutes := int(Game.play_time) / 60
	var seconds := int(Game.play_time) % 60
	_label(_clear, Vector2(0, 12), Vector2(300, 20), "全ステージ クリア", 16, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_clear, Vector2(0, 38), Vector2(300, 40), "最初の王は眠りについた", 16, C_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_clear, Vector2(0, 86), Vector2(300, 20), "時間 %d分%02d秒　　倒れた回数 %d" % [minutes, seconds, Game.deaths], 16, C_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_clear, Vector2(0, 108), Vector2(300, 20), "遊んでくれて、ありがとう", 16, C_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_clear, Vector2(0, 140), Vector2(300, 20), "E：タイトルへ", 16, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_clear.visible = true


# ---------- かがり火メニュー ----------
func open_rest_menu() -> void:
	_menu_open = true
	_menu_index = 0
	_menu.visible = true
	_refresh_menu()


func _close_rest_menu() -> void:
	_menu_open = false
	_menu.visible = false
	if player:
		player.stop_rest()


func _refresh_menu() -> void:
	var values := {"vitality": Game.vitality, "endurance": Game.endurance, "strength": Game.strength, "defense": Game.defense, "magic": Game.magic}
	for i in REST_ITEMS.size():
		var item: Dictionary = REST_ITEMS[i]
		var text: String = item["label"]
		if values.has(item["id"]):
			text = "%s %d　%s" % [item["label"], values[item["id"]] + 1, item["help"]]
		_menu_labels[i].text = text
		_menu_labels[i].add_theme_color_override("font_color", C_GOLD if i == _menu_index else C_TEXT)
	_menu_level.text = "レベル %d" % Game.player_level()
	_menu_next.text = "あと%d回で レベルアップ" % Game.level_ups_left()
	var cost := Game.level_cost()
	if REST_ITEMS[_menu_index]["id"] in ["leave", "world", "travel"]:
		_menu_info.text = "残り火 %d" % Game.souls
	else:
		_menu_info.text = "必要 %d ／ 残り火 %d" % [cost, Game.souls]
		_menu_info.add_theme_color_override("font_color", C_GOLD if Game.souls >= cost else Color(0.7, 0.4, 0.4))


func _menu_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_down") or event.is_action_pressed("menu_down"):
		_menu_index = (_menu_index + 1) % REST_ITEMS.size()
		Game.sfx("ui", -10.0)
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("menu_up"):
		_menu_index = (_menu_index - 1 + REST_ITEMS.size()) % REST_ITEMS.size()
		Game.sfx("ui", -10.0)
	elif event.is_action_pressed("interact") or event.is_action_pressed("attack") or event.is_action_pressed("ui_accept"):
		var id: String = REST_ITEMS[_menu_index]["id"]
		if id == "leave":
			_close_rest_menu()
			get_viewport().set_input_as_handled()
			return
		if id == "world":
			_close_rest_menu()
			get_viewport().set_input_as_handled()
			Game.open_world_map()
			return
		if id == "travel":
			_close_rest_menu()
			get_viewport().set_input_as_handled()
			Game.open_travel_menu()
			return
		if Game.try_level_up(id):
			Game.sfx("soul", -4.0)
		else:
			Game.sfx("ui", -4.0, 0.0)
	elif event.is_action_pressed("roll") or event.is_action_pressed("pause"):
		_close_rest_menu()
		get_viewport().set_input_as_handled()
		return
	else:
		return
	get_viewport().set_input_as_handled()
	_refresh_menu()
