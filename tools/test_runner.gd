extends Node
## 動作確認用：自動で操作して、画面を画像に保存する（ゲーム本体では使わない）。
## 使い方：godot --path . res://tools/test.tscn -- <シナリオ名>

var t := 0.0
var steps: Array = []
var i := 0
var out := "/tmp/shots/"
var scenario := "tour"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		scenario = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	# 描画を止めて速く回す（--fixed-fps 60 が必要。GPUパーティクルを使うなら外すこと）
	RenderingServer.render_loop_enabled = false
	call(scenario)


func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for k in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	get_viewport().get_texture().get_image().save_png(out + n + ".png")
	print("shot ", n)


func player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func tap(action: String, hold := 0.08) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await wait(hold)
	var r := InputEventAction.new()
	r.action = action
	r.pressed = false
	Input.parse_input_event(r)


func tele(tx: float, ty: float) -> void:
	var p := player()
	p.global_position = Vector2(tx * 16, ty * 16)
	p.velocity = Vector2.ZERO
	p.camera.reset_smoothing()
	await wait(0.4)


func start_level() -> void:
	Game.new_game()
	get_tree().change_scene_to_file(Game.FIRST_LEVEL)
	await wait(1.0)


func tour() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await wait(0.5)
	await shot("00_title")
	await start_level()
	await shot("01_start")
	await wait(3.5)
	var p := player()
	p.hp = 9999
	for spot in [[24, 30, "02_gate"], [66, 30, "03_hall"], [124, 30, "04_great"], [131, 21, "05_plat"], [180, 24, "06_stairs"], [192, 22, "07_bonfire"], [226, 22, "08_rampart"], [282, 22, "09_corridor"], [298, 22, "10_heavy"], [340, 22, "11_preboss"]]:
		await tele(spot[0], spot[1])
		p.hp = 9999
		await wait(0.8)
		await shot(spot[2])
	print("errors? done")
	get_tree().quit()


func fight() -> void:
	await start_level()
	var p := player()
	await tele(22, 30)
	Input.action_press("move_right")
	await wait(0.5)
	Input.action_release("move_right")
	for k in 3:
		await tap("attack")
		await wait(0.3)
		if k == 0:
			await shot("20_attack")
	await wait(0.6)
	await shot("21_after")
	await tap("roll")
	await wait(0.2)
	await shot("22_roll")
	await wait(1.0)
	Input.action_press("guard")
	await wait(1.5)
	await shot("23_guard")
	Input.action_release("guard")
	print("hp ", p.hp, " stamina ", p.stamina, " souls ", Game.souls)
	get_tree().quit()


func boss() -> void:
	await start_level()
	var p := player()
	await tele(349, 22)
	await shot("30_gate")
	await tap("interact")
	await wait(1.2)
	await shot("31_boss_start")
	p.hp = 99999
	for k in 12:
		await wait(0.7)
		await shot("32_boss_%02d" % k)
	var b := get_tree().get_first_node_in_group("boss") as Boss
	b.hp = b.max_hp * 0.52
	Input.action_press("move_right")
	await wait(0.6)
	Input.action_release("move_right")
	for k in 6:
		await tap("attack")
		await wait(0.35)
	await wait(0.5)
	await shot("33_phase2")
	for k in 8:
		await wait(0.7)
		await shot("34_p2_%02d" % k)
	b.hp = 1
	for k in 20:
		if not is_instance_valid(b) or b.state == Enemy.State.DEAD:
			break
		var dx := b.global_position.x - p.global_position.x
		Input.action_press("move_right" if dx > 0 else "move_left")
		await wait(0.3)
		Input.action_release("move_right"); Input.action_release("move_left")
		await tap("attack")
		await wait(0.3)
	await wait(1.5)
	await shot("35_dead")
	await wait(3.0)
	await shot("36_after")
	await tele(396.5, 22)
	await shot("37_exit")
	await tap("interact")
	await wait(0.5)
	await shot("38_clear")
	get_tree().quit()


func death() -> void:
	await start_level()
	var p := player()
	Game.add_souls(321)
	await tele(40, 30)
	p.take_hit(9999, 0)
	await wait(1.8)
	await shot("40_death")
	await wait(3.0)
	await shot("41_respawn")
	p = player()
	await tele(192.5, 22)
	await tap("interact")
	await wait(1.0)
	await shot("42_lit")
	await tap("interact")
	await wait(1.5)
	await shot("43_menu")
	await tap("interact")
	await wait(0.3)
	await shot("44_levelup")
	await tap("pause")
	await wait(0.3)
	p = player()
	print("state ", p.state)
	await tap("pause")
	await wait(0.3)
	await shot("45_pause")
	get_tree().quit()


func combat() -> void:
	await start_level()
	var p := player()
	await tele(26, 30)
	await wait(3.0)
	print("idle near soldier: hp ", p.hp)
	p.hp = 100
	Input.action_press("guard")
	await wait(0.1)
	p._set_facing(1)
	await wait(4.0)
	print("guarding: hp ", p.hp, " stamina ", p.stamina)
	Input.action_release("guard")
	p.hp = 100
	await tele(226, 22)
	await wait(3.0)
	await shot("50_archer")
	print("near archer+bats: hp ", p.hp)
	p.hp = 100
	await tele(285.5, 20)
	await wait(1.0)
	print("spikes: hp ", p.hp, " y ", p.global_position.y)
	await shot("51_spikes")
	p.hp = 100
	await tele(300, 22)
	await wait(3.5)
	await shot("52_heavy")
	print("heavy: hp ", p.hp)
	p.hp = 100
	Game.add_souls(500)
	await tele(48, 30)
	Input.action_press("move_right")
	await wait(1.5)
	Input.action_release("move_right")
	await wait(1.5)
	print("pit: state ", p.state, " deaths ", Game.deaths, " drop ", Game.has_drop, Game.drop_pos)
	await wait(3.5)
	p = player()
	await tele(Game.drop_pos.x / 16.0 - 4, 30)
	await shot("54_drop")
	Input.action_press("move_right")
	await wait(1.0)
	Input.action_release("move_right")
	print("recovered souls ", Game.souls)
	await tele(11.5, 30)
	await tap("interact")
	await wait(1.5)
	await shot("55_menu")
	await tap("menu_down")
	await tap("interact")
	await wait(0.3)
	await shot("56_levelup")
	print("endurance ", Game.endurance, " souls ", Game.souls, " max st ", Game.max_stamina())
	await tap("roll")
	await wait(0.3)
	p = player()
	print("after menu state ", p.state)
	await tap("pause")
	await wait(0.3)
	await shot("57_pause")
	await tap("pause")
	await tap("heal")
	await wait(1.0)
	print("flasks ", Game.flasks)
	get_tree().quit()


func ui() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await wait(0.5)
	await tap("menu_down")
	await tap("interact")
	await wait(0.3)
	await shot("60_help")
	await start_level()
	await wait(4.0)
	await tap("pause")
	await wait(0.3)
	await shot("61_pause")
	await tap("pause")
	var p := player()
	p.hp = 30
	p.hp_changed.emit()
	await tap("heal")
	await wait(1.2)
	await shot("62_healed")
	print("hp ", p.hp, " flasks ", Game.flasks)
	Input.action_press("move_right")
	await wait(0.3)
	await tap("jump")
	await wait(0.3)
	await shot("63_jump")
	await tap("heavy")
	await wait(0.42)
	await shot("64_heavy")
	Input.action_release("move_right")
	get_tree().quit()


func press(code: Key, hold := 0.1) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await wait(hold)
	var r := InputEventKey.new()
	r.physical_keycode = code
	r.keycode = code
	r.pressed = false
	Input.parse_input_event(r)


func keys() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await wait(0.5)
	Game.new_game()
	get_tree().change_scene_to_file(Game.FIRST_LEVEL)
	await wait(1.0)
	var p := player()
	var x0 := p.global_position.x
	await press(KEY_RIGHT, 0.6)
	print("moved right ", p.global_position.x - x0 > 20)
	await press(KEY_UP, 0.1)
	await wait(0.1)
	print("jump ", not p.is_on_floor())
	await wait(0.8)
	await press(KEY_A)
	print("attack ", p.state == Player.State.ATTACK)
	await wait(0.6)
	await press(KEY_S)
	print("heavy ", p.state == Player.State.ATTACK and p._attack == "heavy")
	await wait(0.9)
	await press(KEY_D)
	print("roll ", p.state == Player.State.ROLL)
	await wait(0.7)
	var e := InputEventKey.new()
	e.physical_keycode = KEY_W
	e.pressed = true
	Input.parse_input_event(e)
	await wait(0.2)
	print("guard ", p.state == Player.State.GUARD)
	e = InputEventKey.new()
	e.physical_keycode = KEY_W
	e.pressed = false
	Input.parse_input_event(e)
	await wait(0.2)
	p.hp = 20
	await press(KEY_Q)
	await wait(1.0)
	print("heal ", p.hp > 20)
	for en in get_tree().get_nodes_in_group("enemies"):
		en.queue_free()
	await wait(0.8)
	await tele(11.5, 30)
	await press(KEY_E)
	await wait(1.5)
	p = player()
	print("rest ", p.state == Player.State.REST)
	await shot("70_menu")
	await press(KEY_DOWN)
	await wait(0.2)
	await shot("71_menu_down")
	await press(KEY_D)
	await wait(0.2)
	print("menu closed ", p.state == Player.State.FREE)
	await press(KEY_P)
	await wait(0.2)
	await shot("72_pause")
	get_tree().quit()
