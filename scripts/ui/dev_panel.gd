extends CanvasLayer
## 開発パネル（チート用）。F2 か 数字の2 で開く／閉じる。（F3 か 3＝マップワープ、F1 か 1＝開発者の部屋）Game.DEV_MODE が true のときだけ使える。
## 敵を呼ぶ・技を覚える／忘れる・能力を変える・無敵、などができる。
## F3 は開発者の技「マップワープ」：マップを見わたして、選んだ場所へとぶ。
## 操作：矢印キーで選ぶ、Enter か Space で決定（マウスでも押せる）。

const ENEMY_DIR := "res://scenes/enemies/"

var _root: Control
var _built := false
var _info: Label
var _skill_boxes := {}
var _first: Button
var _open := false
var _pick_box: CheckBox
# ---- マップで場所を選ぶ ----
var _picking := false
var _pick_action: Callable
var _pick_ui: Control
var _pick_label: Label
var _cam: Camera2D
var _stage_names := ["枯れ森と墓地", "暗いお城", "地下牢と水路", "灰の大聖堂", "溶鉱の鍛冶場", "凍った王墓"]


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS


func is_open() -> bool:
	return _open


func _level() -> Level:
	return get_tree().current_scene as Level


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _process(delta: float) -> void:
	# ステージに入った直後に、場所選びを始める
	if Game.dev_pick_on_load and _level() != null and _player() != null:
		Game.dev_pick_on_load = false
		_start_pick(_warp, "入る場所を選ぶ")
	if _picking:
		if _cam == null or not is_instance_valid(_cam):
			_picking = false
			_pick_ui.visible = false
		else:
			var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
			var speed := 900.0 if Input.is_key_pressed(KEY_SHIFT) else 420.0
			var b := _level()._bounds
			var pos := _cam.global_position + dir * speed * delta
			_cam.global_position = Vector2(clampf(pos.x, b.position.x, b.end.x), clampf(pos.y, b.position.y, b.end.y))
	# 無敵
	if Game.dev_invincible:
		var p := _player()
		if p != null:
			p._invincible = maxf(p._invincible, 0.5)


func _input(event: InputEvent) -> void:
	if _picking:
		_pick_input(event)
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	# 開発者の技「マップワープ」：F3 でマップを見わたし、選んだ場所へとぶ
	if event.physical_keycode in [KEY_F3, KEY_3] and _level() != null and (_open or not get_tree().paused):
		get_viewport().set_input_as_handled()
		_start_pick(_warp, "マップワープ：とぶ場所を選ぶ")
		return
	if event.physical_keycode in [KEY_F2, KEY_2] or (_open and event.physical_keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		if _open:
			close()
		elif _level() != null and not get_tree().paused:
			open()


## 開いている間は、ほかの画面（一時停止など）にキーを渡さない
func _unhandled_key_input(_event: InputEvent) -> void:
	if _open or _picking:
		get_viewport().set_input_as_handled()


func open() -> void:
	if not _built:
		_build()
	_refresh()
	_open = true
	_root.visible = true
	get_tree().paused = true
	_first.grab_focus()


func close() -> void:
	_open = false
	if _root != null:
		_root.visible = false
	if not _picking:
		get_tree().paused = false


# ---------------------------------------------------------------- マップで場所を選ぶ
## ゲームを止めたまま、カメラを引いてマップを見わたす。決定した場所を action に渡す
func _start_pick(action: Callable, text: String) -> void:
	var level := _level()
	var p := _player()
	if level == null or p == null:
		return
	if not _built:
		_build()
	close()
	_picking = true
	_pick_action = action
	get_tree().paused = true
	_cam = Camera2D.new()
	_cam.process_mode = Node.PROCESS_MODE_ALWAYS
	_cam.zoom = Vector2(0.5, 0.5)
	level.add_child(_cam)
	_cam.global_position = p.global_position
	_cam.make_current()
	_pick_label.text = "%s\n矢印：動かす　Enter／クリック：決定　Esc：やめる" % text
	_pick_ui.visible = true


func _pick_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		if event.physical_keycode in [KEY_ESCAPE, KEY_F2, KEY_2, KEY_3]:
			_end_pick()
		elif event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E]:
			_confirm_pick(_cam.global_position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		_confirm_pick(_cam.get_global_mouse_position())


func _confirm_pick(pos: Vector2) -> void:
	var action := _pick_action
	_end_pick()
	action.call(pos)


func _end_pick() -> void:
	_picking = false
	_pick_ui.visible = false
	var p := _player()
	if p != null:
		p.camera.make_current()
		p.camera.reset_smoothing()
	if _cam != null and is_instance_valid(_cam):
		_cam.queue_free()
	_cam = null
	get_tree().paused = false


## 選んだ場所を、壁の中ならその上へ、空中ならその下の床へ動かす（on_floor=false なら空中のまま）
func _snap(pos: Vector2, on_floor: bool) -> Vector2:
	var ground := _level().ground
	var cell := ground.local_to_map(ground.to_local(pos))
	var k := 0
	while ground.get_cell_source_id(cell) != -1 and k < 60:
		cell.y -= 1
		k += 1
	if on_floor:
		k = 0
		while ground.get_cell_source_id(cell + Vector2i(0, 1)) == -1 and k < 80:
			cell.y += 1
			k += 1
	var ts := ground.tile_set.tile_size
	return ground.to_global(Vector2(cell.x * ts.x + ts.x / 2.0, (cell.y + 1) * ts.y - (1.0 if on_floor else 8.0)))


func _warp(pos: Vector2) -> void:
	var p := _player()
	if p == null:
		return
	p.global_position = _snap(pos, true)
	p.velocity = Vector2.ZERO
	p.last_safe_pos = p.global_position
	p.camera.reset_smoothing()


func _stage_file(i: int) -> String:
	return "res://scenes/levels/stage%d_%s.tscn" % [i + 1, ["forest", "castle", "dungeon", "cathedral", "forge", "tomb"][i]]


func _go_stage(i: int) -> void:
	close()
	get_tree().paused = false
	Game.level_path = _stage_file(i)
	Game.checkpoint_id = ""
	Game.arrive_door = ""
	Game.dev_pick_on_load = true
	Game.reload_level()


# ---------------------------------------------------------------- 画面を組み立てる
func _build() -> void:
	_built = true
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.06, 0.9)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	var title := Label.new()
	title.text = "開発パネル　2：閉じる　3：マップワープ"
	title.position = Vector2(8, 2)
	title.modulate = Color(1.0, 0.85, 0.5)
	_root.add_child(title)

	# 左：敵を呼ぶ
	var left := _column(Vector2(6, 24), Vector2(168, 240), "敵を呼ぶ")
	_pick_box = CheckBox.new()
	_pick_box.text = "場所を選んで出す"
	left.add_child(_pick_box)
	_first = _button(left, "敵を全部消す", _clear_enemies)
	for path in _enemy_paths():
		var scene: PackedScene = load(path)
		var e := scene.instantiate()
		var label := str(e.get("display_name"))
		if e is Boss:
			label = "ボス：" + label
		var icon := _icon_of(e)
		e.free()
		_button(left, label, _spawn.bind(scene)).icon = icon

	# 中：技
	var mid := _column(Vector2(180, 24), Vector2(138, 240), "技とワープ")
	for id in Game.SKILLS:
		var c := CheckBox.new()
		c.text = Game.SKILLS[id]["name"]
		c.toggled.connect(_set_skill.bind(id))
		mid.add_child(c)
		_skill_boxes[id] = c
	_button(mid, "全部 覚える", _all_skills.bind(true))
	_button(mid, "全部 忘れる", _all_skills.bind(false))
	var wl := Label.new()
	wl.text = "場所を選んでワープ"
	wl.modulate = Color(0.7, 0.9, 1.0)
	mid.add_child(wl)
	_button(mid, "このマップの中", _start_pick.bind(_warp, "ワープする場所を選ぶ"))
	for i in _stage_names.size():
		if not Game.stage_open(_stage_file(i)):
			continue
		_button(mid, "%d %s" % [i + 1, _stage_names[i]], _go_stage.bind(i))

	# 右：能力など
	var right := _column(Vector2(324, 24), Vector2(150, 240), "能力")
	_info = Label.new()
	_info.add_theme_constant_override("line_spacing", -2)
	right.add_child(_info)
	for row in [["HP（生命力）", "vitality"], ["スタミナ（持久力）", "endurance"], ["攻撃力（筋力）", "strength"]]:
		var h := HBoxContainer.new()
		right.add_child(h)
		_button(h, "−5", _stat.bind(row[1], -5))
		_button(h, "＋5", _stat.bind(row[1], 5))
		var l := Label.new()
		l.text = row[0].substr(0, row[0].find("（"))
		h.add_child(l)
	var hf := HBoxContainer.new()
	right.add_child(hf)
	_button(hf, "−1", _flask.bind(-1))
	_button(hf, "＋1", _flask.bind(1))
	var lf := Label.new()
	lf.text = "回復びん"
	hf.add_child(lf)
	_button(right, "無敵 切りかえ", _toggle_invincible)
	_button(right, "全回復", _heal)
	_button(right, "経験値 ＋1000", _souls)
	_button(right, "お金と素材 ＋", _rich)
	_button(right, "サブ武器と魔法 ぜんぶ", _all_tools)
	_button(right, "魔法のレベル ＋1", _spell_levels)
	_button(right, "全ワールド開放・地図", _worlds)
	_button(right, "能力を最初にもどす", _reset_stats)
	_button(right, "ボスを全員 復活", _revive_bosses)
	_button(right, "開発者の部屋へ", _go_room)
	_button(right, "格闘場へ（剣をためす）", _go_arena)


	# 場所選びのときの表示（画面のまん中に十字）
	_pick_ui = Control.new()
	_pick_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pick_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pick_ui.visible = false
	add_child(_pick_ui)
	for r in [Rect2(232, 134, 16, 2), Rect2(239, 127, 2, 16)]:
		var c := ColorRect.new()
		c.position = r.position
		c.size = r.size
		c.color = Color(1.0, 0.9, 0.3)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pick_ui.add_child(c)
	var strip := ColorRect.new()
	strip.color = Color(0, 0, 0, 0.7)
	strip.size = Vector2(480, 38)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pick_ui.add_child(strip)
	_pick_label = Label.new()
	_pick_label.position = Vector2(4, 0)
	_pick_label.add_theme_constant_override("line_spacing", -2)
	_pick_label.add_theme_font_size_override("font_size", 16)
	_pick_ui.add_child(_pick_label)


## 敵の絵（立ち姿の1コマ目）を、まわりの余白を切って 28×24 の小さなアイコンにする
func _icon_of(enemy: Node) -> Texture2D:
	var sprite := enemy.get_node_or_null("Visuals/Sprite") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null or not sprite.sprite_frames.has_animation("idle"):
		return null
	var img := sprite.sprite_frames.get_frame_texture("idle", 0).get_image()
	if img == null:
		return null
	var used := img.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return null
	img = img.get_region(used)
	img.convert(Image.FORMAT_RGBA8)
	var k := minf(28.0 / used.size.x, 24.0 / used.size.y)
	var w := maxi(1, int(used.size.x * k))
	var h := maxi(1, int(used.size.y * k))
	img.resize(w, h, Image.INTERPOLATE_NEAREST if k >= 1.0 else Image.INTERPOLATE_BILINEAR)
	var canvas := Image.create(28, 24, false, Image.FORMAT_RGBA8)
	canvas.blit_rect(img, Rect2i(0, 0, w, h), Vector2i((28 - w) / 2, 24 - h))
	return ImageTexture.create_from_image(canvas)


func _column(pos: Vector2, size: Vector2, heading: String) -> VBoxContainer:
	var head := Label.new()
	head.text = heading
	head.position = pos
	head.modulate = Color(0.7, 0.9, 1.0)
	_root.add_child(head)
	var sc := ScrollContainer.new()
	sc.position = pos + Vector2(0, 20)
	sc.size = size - Vector2(0, 20)
	sc.follow_focus = true
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_root.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	sc.add_child(v)
	return v


func _button(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## 敵のシーンの一覧（書き出したあとは「.remap」がつくので、それも見る）
func _enemy_paths() -> Array:
	var list := []
	for f in DirAccess.get_files_at(ENEMY_DIR):
		var name := f.trim_suffix(".remap")
		if name.ends_with(".tscn") and not list.has(ENEMY_DIR + name):
			list.append(ENEMY_DIR + name)
	list.sort()
	return list


# ---------------------------------------------------------------- ボタンの中身
func _refresh() -> void:
	for id in _skill_boxes:
		_skill_boxes[id].set_pressed_no_signal(Game.has_skill(id))
	_info.text = "HP %d／ST %d\n攻撃 %d／びん %d\n無敵：%s" % [Game.max_hp(), Game.max_stamina(), Game.attack_power(), Game.flasks_max, "ON" if Game.dev_invincible else "OFF"]


func _spawn(scene: PackedScene) -> void:
	var p := _player()
	if _level() == null or p == null:
		return
	if _pick_box.button_pressed:
		_start_pick(_spawn_at.bind(scene), "敵を出す場所を選ぶ")
		return
	close()
	_spawn_at(p.global_position + Vector2(p.facing * 96.0, -24.0), scene)


func _spawn_at(pos: Vector2, scene: PackedScene) -> void:
	var e: Node2D = scene.instantiate()
	var flying: bool = e.get("flying") == true
	_level().get_node("Enemies").add_child(e)
	e.global_position = _snap(pos, not flying)


func _clear_enemies() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var level := _level()
	if level != null:
		level.hud.hide_boss()
	close()


func _set_skill(on: bool, id: String) -> void:
	if on and not Game.skills.has(id):
		Game.skills.append(id)
	elif not on:
		Game.skills.erase(id)
	_refresh()


func _all_skills(on: bool) -> void:
	Game.skills = Game.SKILLS.keys() if on else []
	_refresh()


func _apply_stats() -> void:
	var p := _player()
	if p != null:
		p.hp = Game.max_hp()
		p.stamina = Game.max_stamina()
	Game.stats_changed.emit()
	_refresh()


func _stat(stat: String, by: int) -> void:
	Game.set(stat, clampi(int(Game.get(stat)) + by, 0, 200))
	_apply_stats()


func _flask(by: int) -> void:
	Game.flasks_max = clampi(Game.flasks_max + by, 0, 20)
	Game.flasks = Game.flasks_max
	_apply_stats()


func _toggle_invincible() -> void:
	Game.dev_invincible = not Game.dev_invincible
	_refresh()


func _heal() -> void:
	Game.flasks = Game.flasks_max
	_apply_stats()


func _souls() -> void:
	Game.add_souls(1000)


func _rich() -> void:
	Game.gold += 3000
	for m in Game.MATERIALS:
		Game.materials[m] = Game.material_count(m) + 20
	for a in Items.ARROWS:
		Game.materials[a] = mini(Game.material_count(a), Items.ARROW_MAX)
	Game.loot.emit("お金＋3000　素材ぜんぶ＋20")


func _worlds() -> void:
	Game.dev_all_worlds = true
	close()
	Game.open_world_map()


func _all_tools() -> void:
	for id in Game.SUBWEAPONS:
		if Game.sub_level(id) <= 0:
			Game.subs[id] = 1
	for a in Items.ARROWS:
		Game.materials[a] = Items.ARROW_MAX
	if Game.sub_equipped == "":
		Game.sub_equipped = "bow"
	for id in Game.SPELLS:
		if id != "light_blade" and not Game.spells.has(id):
			Game.spells.append(id)
	Game.mp = Game.MAX_MP
	Game.loot.emit("サブ武器と魔法を ぜんぶ手に入れた")
	Game.save_game()


## 覚えた魔法のレベルを、全部いっしょに1つ上げる（5の次は1にもどる）。ふつうは錬成所の魔導士が育てる
func _spell_levels() -> void:
	var lv := 1
	for id in Game.SPELLS:
		lv = maxi(lv, int(Game.spell_levels.get(id, 1)))
	lv = lv % Game.SPELL_MAX_LEVEL + 1
	for id in Game.SPELLS:
		Game.spell_levels[id] = lv
	Game.loot.emit("魔法のレベル：ぜんぶ Lv%d（F を長押しで ためる）" % lv)
	Game.save_game()


func _reset_stats() -> void:
	Game.vitality = 0
	Game.endurance = 0
	Game.strength = 0
	Game.flasks_max = 3
	Game.flasks = 3
	_apply_stats()


func _revive_bosses() -> void:
	Game.defeated_bosses = []
	Game.banner.emit("ボスが復活した", "ステージに入り直すと 出てくる", Color(1.0, 0.85, 0.5))
	close()


func _go_room() -> void:
	close()
	Game.go_dev_room()


func _go_arena() -> void:
	close()
	Game.go_dev_room("arena_back")
