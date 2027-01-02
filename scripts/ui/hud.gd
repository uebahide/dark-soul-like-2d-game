class_name Hud
extends CanvasLayer
## 画面の表示：HP・スタミナ・回復びん・経験値・ボスのHP・メッセージ・かがり火メニュー。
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


var player: Player
var boss: Boss
var _goal_tag: GoalTag
var _keys: KeyGuide
var _purse: Control           # お金と経験値（右下）のまとまり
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
var _tool_slots: Array[TextureRect] = []
var _prompt_box: PanelContainer
var _toast_box: PanelContainer
var ring: ToolRing
var _tool_icons: Array[TextureRect] = []
var _tool_keys: Array[Label] = []
var _arrow_label: Label            # 弓を選んでいるときの、矢の残り（弓のわくの下）
var _arrow_icon: TextureRect       # その種類の絵
var _arrow_kind := ""
var _tool_shown := ["", ""]
var _st_back: NinePatchRect
var _flask_label: Label
var _souls_label: Label
var _gold_label: Label
var _toast: Label
var _log: LootLog
var _toast_time := 0.0
var _bag_label: Label
var _prompt: Label
var _banner: Control
var _banner_text := ""
var _banner_small := ""
var _banner_color := C_TEXT
var _banner_k := 0.0:
	set(v):
		_banner_k = v
		_banner.queue_redraw()
var _boss_box: Control
var _boss_bar: TextureRect
var _boss_lag: TextureRect
var _boss_name: Label
var _fade: ColorRect
var _death_label: Label
var _level: LevelScreen      # かがり火の画面（scripts/ui/level_screen.gd）
var _pause: Panel
var _skill_list: Label
var _clear: Panel

var _menu_open := false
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
	Game.got.connect(func(what: Dictionary): GetShow.play(self, player, what))
	Game.loot.connect(_show_loot)
	Game.souls_changed.connect(func(): pass)
	_souls_shown = Game.souls


func setup(p: Player) -> void:
	player = p
	ring.player = p
	Air.attach(get_parent())      # 光と空気の演出（scripts/core/air.gd）


# ---------- 部品を作る ----------
func _rect(parent: Node, pos: Vector2, size: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r


func _label(parent: Node, pos: Vector2, size: Vector2, text: String, font_size := UiSkin.FS, color := C_TEXT, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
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
	_level_label = _label(root, Vector2(2, 5), Vector2(28, 20), "1", UiSkin.FS, Color(1.0, 0.93, 0.74), HORIZONTAL_ALIGNMENT_CENTER)

	# 回復びん（バーの下）と、いまのサブ武器・魔法のアイコン
	_flask_icon = UiSkin.image(root, "flask", Vector2(6, 37))
	_flask_label = _label(root, Vector2(24, 40), Vector2(30, 20), "3")
	for i in 2:
		var slot := UiSkin.image(root, "tool_slot", Vector2(52 + i * 42, 36))
		_tool_slots.append(slot)
		var ic := TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE      # 絵は2倍の細かさ。大きさは size で決める
		ic.position = Vector2(54 + i * 42, 38)
		ic.size = Vector2(24, 24)
		ic.scale = Vector2(0.75, 0.75)
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		root.add_child(ic)
		_tool_icons.append(ic)
		_tool_keys.append(_label(root, Vector2(75 + i * 42, 39), Vector2(20, 20), "G" if i == 0 else "F", UiSkin.FS, Color(0.7, 0.7, 0.75)))

	_arrow_icon = TextureRect.new()
	_arrow_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arrow_icon.position = Vector2(53, 57)
	_arrow_icon.size = Vector2(16, 16)
	_arrow_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	root.add_child(_arrow_icon)
	_arrow_label = _label(root, Vector2(71, 57), Vector2(24, 16), "", UiSkin.FS, Color.WHITE)

	# お金と経験値（右下）。しるし＋数字
	_purse = Control.new()
	_purse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_purse)
	UiSkin.image(_purse, "fade_plate", Vector2(396, 228))
	UiSkin.image(_purse, "coin", Vector2(408, 233))
	UiSkin.image(_purse, "ember", Vector2(408, 249))
	_gold_label = _label(_purse, Vector2(330, 229), Vector2(144, 20), "0", UiSkin.FS, C_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_souls_label = _label(_purse, Vector2(330, 246), Vector2(144, 20), "0", UiSkin.FS, C_TEXT, HORIZONTAL_ALIGNMENT_RIGHT)

	# 手に入れた物の知らせ（左下）と、「E：休む」などの案内（下の中央）。文字の長さに合わせて札がのびる
	_toast_box = _plate(root, Vector2(6, 242), Vector2(300, 22), false)
	_toast = _toast_box.get_child(0)
	add_child(Tutor.new())        # 初めての時の操作の説明
	_log = LootLog.new()
	root.add_child(_log)
	_toast.add_theme_color_override("font_color", C_GOLD)
	_prompt_box = _plate(root, Vector2(90, 194), Vector2(300, 22), true)
	_prompt_box.add_theme_stylebox_override("panel", StyleBoxEmpty.new())      # ボタンに札がついているので、下じきは無し
	_prompt = KeyLine.on(_prompt_box.get_child(0), true)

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
	_label(_goal_box, Vector2(0, 4), Vector2(196, 20), "ボスの目安（今／目安）", UiSkin.FS, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	UiSkin.divider(_goal_box, Vector2(18, 22), 160, false)
	for i in 4:
		_goal_rows.append(_label(_goal_box, Vector2(26, 25 + i * 17), Vector2(160, 20), ""))

	# ボスのHP（下）
	_boss_box = Control.new()
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.visible = false
	root.add_child(_boss_box)
	_boss_name = _label(_boss_box, Vector2(90, 206), Vector2(300, 20), "", UiSkin.FS, C_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	UiSkin.frame(_boss_box, "boss_frame", Vector2(80, 230), Vector2(320, 13), 14, 3)
	_boss_lag = UiSkin.stretch(_boss_box, "bar_lag", Vector2(90, 233), Vector2(300, 7))
	_boss_bar = UiSkin.stretch(_boss_box, "bar_hp", Vector2(90, 233), Vector2(300, 7))

	# キーの案内（コントローラーの形）
	_keys = KeyGuide.new()
	root.add_child(_keys)

	# 画面を暗くする幕と、中央のメッセージ
	_fade = _rect(root, Vector2.ZERO, Vector2(480, 270), Color(0, 0, 0, 0))
	# 知らせの札（金の線にはさまれた字。描き方は GetShow.paint_plate）
	_banner = Control.new()
	_banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.draw.connect(func(): GetShow.paint_plate(_banner, 44.0, _banner_small, _banner_text, "", _banner_color, _banner_k))
	root.add_child(_banner)
	_death_label = _label(root, Vector2(0, 108), Vector2(480, 40), "旅は、まだ終わらない", 32, Color(0.95, 0.82, 0.55), HORIZONTAL_ALIGNMENT_CENTER)
	_death_label.modulate.a = 0.0

	# かがり火メニュー
	_level = LevelScreen.new()
	root.add_child(_level)
	_level.picked.connect(_on_rest_pick)

	# 一時停止
	_pause = _panel(root, Vector2(24, 22), Vector2(432, 226))
	_label(_pause, Vector2(0, 7), Vector2(432, 20), "一時停止", UiSkin.FS, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	UiSkin.divider(_pause, Vector2(96, 28), 240)
	_label(_pause, Vector2(236, 36), Vector2(190, 20), "覚えた技", UiSkin.FS, C_GOLD)
	_skill_list = _label(_pause, Vector2(236, 54), Vector2(190, 140), "")
	_skill_list.add_theme_constant_override("line_spacing", -5)
	var help := Control.new()          # 左：操作の一覧（アイコンつきのボタン）
	help.position = Vector2(14, 36)
	help.draw.connect(func():
		UiSkin.key_table(help, Vector2.ZERO, 105.0, 20.0)
		UiSkin.text(help, Vector2(2, 102), "防御の直後の一撃は 強い", UiSkin.C_DIM, UiSkin.FS_S))
	_pause.add_child(help)
	UiSkin.divider(_pause, Vector2(16, 172), 400, false)
	_bag_label = KeyLine.on(_label(_pause, Vector2(0, 178), Vector2(432, 20), "", UiSkin.FS, C_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	KeyLine.on(_label(_pause, Vector2(0, 200), Vector2(432, 20), "E：操作方法（動画）　Esc・P：もどる　T：タイトルへ", UiSkin.FS, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER))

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
	# 体力（スタミナ）が足りない合図：ゲージの枠が 赤く光って、左右にゆれる
	var lack := player.short_t > 0.0
	_st_back.modulate = Color(3.2, 0.7, 0.5) if lack and fmod(player.short_t, 0.2) > 0.1 else Color.WHITE
	_st_back.position.x = BAR_X - 3 + (roundf(sin(player.short_t * 60.0) * 2.0) if lack else 0.0)
	_st_bar.position.x = _st_back.position.x + 3.0
	_hp_tip.position.x = BAR_X + maxf(0.0, hp_w * hp_ratio - 1.0)
	_hp_tip.visible = hp_ratio > 0.02
	# HPが3割より少ないと、HPのバーが赤くまたたく（あぶない合図）
	_hp_bar.modulate = Color(1.6, 0.7, 0.7) if hp_ratio > 0.0 and hp_ratio < 0.3 and fmod(Time.get_ticks_msec() / 1000.0, 0.5) < 0.25 else Color.WHITE
	_flask_label.text = "×%d" % Game.flasks
	_level_label.text = "%d" % Game.player_level()
	_flask_icon.texture = UiSkin.tex("flask" if Game.flasks > 0 else "flask_empty")
	_flask_label.modulate = Color.WHITE if Game.flasks > 0 else Color(0.6, 0.6, 0.66)
	var spell := Game.current_spell()
	_mp_back.visible = spell != "" or Game.sub_equipped == "torch"       # たいまつもMPを使う
	_mp_bar.visible = _mp_back.visible
	_mp_bar.size.x = MP_W * clampf(Game.mp / Game.max_mp(), 0.0, 1.0)
	var tool_ids := ["sub_" + Game.sub_equipped if Game.sub_equipped != "" else "", "spell_" + spell if spell != "" else ""]
	for i in 2:
		_tool_icons[i].visible = tool_ids[i] != ""
		_tool_slots[i].visible = tool_ids[i] != ""
		_tool_keys[i].visible = tool_ids[i] != ""
		if tool_ids[i] != "" and _tool_shown[i] != tool_ids[i]:
			_tool_shown[i] = tool_ids[i]
			_tool_icons[i].texture = load("res://assets/icons/%s_18.png" % tool_ids[i])      # この大きさ（18）用の絵
	_arrow_label.visible = Game.sub_equipped == "bow"
	_arrow_icon.visible = _arrow_label.visible
	if _arrow_kind != Game.current_arrow():
		_arrow_kind = Game.current_arrow()
		_arrow_icon.texture = load("res://assets/icons/%s.png" % _arrow_kind)
	_arrow_label.text = str(Game.arrows())
	_arrow_label.modulate = Color(1.0, 0.5, 0.42) if Game.arrows() <= 3 else Color.WHITE
	_tool_icons[0].modulate = Color(0.4, 0.4, 0.45) if Game.sub_equipped == "bow" and Game.arrows() <= 0 else Color.WHITE
	if spell != "":
		_tool_icons[1].modulate = Color.WHITE if Game.mp >= float(Game.SPELLS[spell]["mp"]) else Color(0.4, 0.4, 0.45)

	# 経験値は、数字がするすると増える
	_souls_shown = move_toward(_souls_shown, float(Game.souls), maxf(60.0, absf(Game.souls - _souls_shown) * 4.0) * real)
	_souls_label.text = "%d" % int(round(_souls_shown))
	_gold_label.text = "%d" % Game.gold
	_toast_time = maxf(0.0, _toast_time - real)
	_toast_box.modulate.a = clampf(_toast_time * 2.0, 0.0, 1.0)
	_toast_box.visible = _toast_time > 0.0

	# キーの案内（コントローラーの形）が出ている間は、ボタンと重ならない所へ：お金は右上、知らせはボタンの右、ボスのHPは少し下
	var keys := _keys.shown()
	var fight := keys and _boss_box.visible
	var wide := _keys.wide_touch      # 横向きの携帯：お金がジャンプのボタンに隠れるので、右上のボタンの下へ
	_purse.position.y = -226.0 if keys else (-196.0 if wide else 0.0)
	_goal_tag.position.y = 46.0 if keys else (76.0 if wide else 4.0)
	_goal_box.position = Vector2(196, 26) if keys else Vector2(196 if wide else 280, 32 if wide else 4)
	_boss_box.position = Vector2(2, 20) if keys else Vector2.ZERO
	_toast_box.get_parent().position = Vector2(114 if keys else 6, 172 if fight else 242)
	# 拾った物：お金と経験値の すぐ下（作る物の札が出ていれば その下）。お金が画面の下にある時は その上へ のびる
	_log.up = not keys and not wide
	_log.position = Vector2(476, 226.0 if _log.up else _purse.position.y + 273.0)
	if not _log.up and _goal_tag.visible:
		_log.position.y = _goal_tag.position.y + _goal_tag.tall()
	_log.tick(real)

	# 調べる案内
	var target := player.interact_target
	if target != null and is_instance_valid(target) and player.state == Player.State.FREE and not _menu_open:
		_prompt.text = "E：%s" % target.get_prompt()
		_prompt.goods = target.prompt_goods() if target is LootDrop else []
	else:
		_prompt.text = ""
	_prompt_box.visible = _prompt.text != ""

	if boss != null and is_instance_valid(boss):
		var ratio := boss.hp / boss.max_hp
		_boss_lag_v = maxf(ratio, move_toward(_boss_lag_v, ratio, real * 0.3))
		_boss_bar.size.x = 300.0 * ratio
		_boss_lag.size.x = 300.0 * _boss_lag_v


func _unhandled_input(event: InputEvent) -> void:
	if LessonView.now != null or DeathHints.now != null:      # 操作の説明やヒントを見ている間は、キーを受けない
		return
	if GetShow.active:      # 手に入れた演出の間は、一時停止や持ち物を開かない
		return
	if Game.mover != null and Game.mover.busy:      # ステージを移る演出の間も 同じ
		return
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
	elif _pause.visible and event.is_action_pressed("interact"):
		LessonView.book(self)
	elif _pause.visible and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		Game.next_voice()      # 声を 男性 → 女性 → なし と変える
		_refresh_bag()
	elif _pause.visible and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_N:
		Game.next_difficulty()
		_refresh_bag()
	elif _pause.visible and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_K:
		Game.toggle_key_guide()
		_refresh_bag()
	elif get_tree().paused and event is InputEventKey and event.pressed and event.physical_keycode == KEY_T:
		Game.save_game()
		Game.go_to_title()


func _show_loot(text: String) -> void:
	_toast.text = text
	_toast_time = 2.2


## 一時停止のいちばん下の行：難しさ（N で変える）・主人公の声（R）・キーの案内（K）。レベルとお金は いつも画面に出ている
func _refresh_bag() -> void:
	_bag_label.text = "N：難しさ（%s）　R：声（%s）　K：キーの案内（%s）" % [Game.difficulty_name(), Game.voice_name(), "あり" if Game.key_guide else "なし"]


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
## 画面の上のほうに出る知らせ。text＝大きな字、sub＝その上の小さな字
func show_banner(text: String, sub := "", color := C_TEXT) -> void:
	if Game.mover != null and Game.mover.shows_name():      # ステージを移る演出の札が、名前を見せる
		return
	_banner_text = text
	_banner_small = sub
	_banner_color = color
	if _banner_tween:
		_banner_tween.kill()
	_banner_k = 0.0
	_banner.modulate.a = 1.0
	_banner_tween = create_tween()
	_banner_tween.set_ignore_time_scale(true)
	_banner_tween.tween_property(self, "_banner_k", 1.0, 0.6)
	_banner_tween.tween_interval(2.2)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.7)
	_banner_tween.tween_callback(func(): _banner_k = 0.0)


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
		# 足りていれば白、あと少し（9割から上）なら うすい黄色、はっきり足りないと赤
		var col := C_TEXT if r[1] >= r[2] else (Color(0.96, 0.84, 0.5) if r[1] >= r[2] * 0.9 else Color(0.98, 0.42, 0.36))
		_goal_rows[i].add_theme_color_override("font_color", col)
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
	_label(_clear, Vector2(0, 12), Vector2(300, 20), "全ステージ クリア", UiSkin.FS, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_clear, Vector2(0, 38), Vector2(300, 40), "最初の王は眠りについた", UiSkin.FS, C_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_clear, Vector2(0, 86), Vector2(300, 20), "時間 %d分%02d秒　　倒れた回数 %d" % [minutes, seconds, Game.deaths], UiSkin.FS, C_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_label(_clear, Vector2(0, 108), Vector2(300, 20), "遊んでくれて、ありがとう", UiSkin.FS, C_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	KeyLine.on(_label(_clear, Vector2(0, 140), Vector2(300, 20), "E：タイトルへ", UiSkin.FS, C_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	_clear.visible = true


# ---------- かがり火メニュー ----------
func open_rest_menu() -> void:
	_menu_open = true
	_level.open(player)


func _close_rest_menu() -> void:
	_menu_open = false
	_level.close()
	for i in 2:      # とじた その押しで、回避や攻撃をしてしまわないように
		await get_tree().physics_frame
	if player:
		player.stop_rest()


func _menu_input(event: InputEvent) -> void:
	_level.handle(event)


## かがり火の画面で えらんだもの（"leave"）。かがり火への移動とワールドは、その画面のタブの中にある
func _on_rest_pick(_what: String) -> void:
	_close_rest_menu()
