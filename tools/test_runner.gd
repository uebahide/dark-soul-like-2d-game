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
	if DisplayServer.get_name() == "headless":   # 画面なし（--headless）では画像を飛ばす。待ちつづけて止まるのを防ぐ
		return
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
	var lv := get_tree().current_scene as Level          # 小道の奥（ふつうの道の外）へ飛ぶときは、そこの カメラの範囲にする
	if lv != null and lv.main_right > 0:
		p.camera.set_limits(lv.main_bounds())
		for w in get_tree().get_nodes_in_group("side_ways"):
			if w.view.has_point(p.global_position):
				p.camera.set_limits(w.view)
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


# ---------------------------------------------------------------- 全ステージの確認
const STAGE_FILES := ["stage1_forest", "stage2_castle", "stage3_dungeon", "stage4_cathedral", "stage5_forge", "stage6_tomb"]
const ALL_SKILLS := ["double_jump", "plunge", "air_dash", "light_blade", "flame_sword", "frost_step"]     # flame_sword は いまは魔法。ステージの番号とそろえるため残す


func load_stage(n: int, skills: int) -> void:
	Game.new_game()
	Game.skills = ALL_SKILLS.slice(0, skills)
	Game.seen_intro = ["forest", "castle", "dungeon", "cathedral", "forge", "tomb"]
	Game.level_path = "res://scenes/levels/%s.tscn" % STAGE_FILES[n]
	get_tree().change_scene_to_file(Game.level_path)
	await wait(0.8)


## 各ステージの見た目を画像にする
func stages() -> void:
	var args := OS.get_cmdline_user_args()
	var spots := [
		[[12, 30], [60, 30], [110, 25], [200, 24], [240, 30], [296, 29], [330, 29]],
		[[12, 30]],
		[[12, 30], [60, 31], [95, 28], [145, 25], [204, 27], [262, 31], [330, 30]],
		[[12, 30], [30, 23], [70, 27], [133, 23], [194, 30], [230, 20], [330, 24]],
		[[12, 30], [42, 28], [56, 30], [72, 28], [176, 24], [224, 26], [330, 28]],
		[[12, 30], [46, 30], [86, 28], [126, 26], [155, 27], [234, 24], [330, 27]],
	]
	for n in STAGE_FILES.size():
		if args.size() > 1 and int(args[1]) != n + 1:
			continue
		await load_stage(n, n)
		var k := 0
		for s in spots[n]:
			var p := player()
			p._invincible = 9999.0
			await tele(s[0], s[1] - 0.2)
			await wait(0.7)
			await shot("s%d_%d" % [n + 1, k])
			k += 1
	get_tree().quit()


## 右へ走りつづけて、最後まで行けるかを調べる（穴や段差で止まる場所を見つける）
func walk() -> void:
	var args := OS.get_cmdline_user_args()
	for n in STAGE_FILES.size():
		if args.size() > 1 and int(args[1]) != n + 1:
			continue
		await load_stage(n, n)
		var p := player()
		var goal := 298.0 * 16.0 if n != 1 else 348.0 * 16.0
		var best := p.global_position.x
		var stall := 0.0
		var stuck: Array = []
		var time := 0.0
		var space := p.get_world_2d().direct_space_state
		Input.action_press("move_right")
		while p.global_position.x < goal and time < 400.0:
			await get_tree().physics_frame
			time += 1.0 / 60.0
			p = player()
			if p == null:
				await wait(0.5)
				continue
			p._invincible = 9999.0
			p.hp = 999.0
			p.stamina = 100.0
			var pos := p.global_position
			# 前の足元に床があるか
			var q := PhysicsRayQueryParameters2D.create(pos + Vector2(14, -4), pos + Vector2(14, 44), 9)
			var ahead := not space.intersect_ray(q).is_empty()
			var q2 := PhysicsRayQueryParameters2D.create(pos + Vector2(0, -12), pos + Vector2(12, -12), 1)
			var wall := not space.intersect_ray(q2).is_empty()
			var want_jump := false
			if p.is_on_floor() and (not ahead or wall):
				want_jump = true
			elif not p.is_on_floor() and p.velocity.y > 60.0 and p._air_jump and Game.has_skill("double_jump"):
				var q3 := PhysicsRayQueryParameters2D.create(pos, pos + Vector2(0, 60), 9)
				if space.intersect_ray(q3).is_empty() or wall:
					want_jump = true
			if want_jump:
				p._queued = "jump"
				p._queued_time = 0.1
			if pos.x > best + 2.0:
				best = pos.x
				stall = 0.0
			else:
				stall += 1.0 / 60.0
			if stall > 7.0:
				stuck.append(int(best / 16.0))
				# 先へ運んで、つづきを調べる
				p.global_position = Vector2(best + 8 * 16.0, pos.y - 80.0)
				p.velocity = Vector2.ZERO
				best = p.global_position.x
				stall = 0.0
		Input.action_release("move_right")
		print("WALK stage%d reached=%d time=%.0fs stuck_at=%s" % [n + 1, int(best / 16.0), time, str(stuck)])
	get_tree().quit()


## 各ステージのボス戦：始まる・形態が変わる・倒すと技を覚える・出口で次へ進む
func bosses() -> void:
	var args := OS.get_cmdline_user_args()
	for n in STAGE_FILES.size():
		if args.size() > 1 and int(args[1]) != n + 1:
			continue
		await load_stage(n, n)
		var p := player()
		var level := get_tree().current_scene as Level
		var b := get_tree().get_first_node_in_group("boss") as Boss
		var gate := get_tree().get_first_node_in_group("boss_gates")
		var gt: Vector2 = gate.global_position / 16.0      # 霧の門のマス
		await tele(gt.x - 1.0, gt.y - 0.2)
		await wait(0.5)
		gate.interact(p)
		await wait(2.0)
		await shot("b%d_start" % (n + 1))
		var seen_phase := 1
		var time := 0.0
		var took := 0.0
		Game.vitality = 60               # レベル1のままだと、先のボスの一撃で負けてしまうので、HPを大きくして測る
		var full := Game.max_hp()
		p.hp = full
		# 30秒ほど、なにもせず立って受ける（ボスの攻撃が当たるか）
		while time < 14.0 and is_instance_valid(b):
			await wait(0.5)
			time += 0.5
			if p.state == Player.State.DEAD:
				break
			took += full - p.hp
			p.hp = full
		print("BOSS %d %s: damage taken in 14s = %.0f" % [n + 1, b.display_name, took])
		p._invincible = 9999.0
		# 削っていく
		var shot_done := false
		while is_instance_valid(b) and b.state != Enemy.State.DEAD and time < 120.0:
			b.take_hit(b.max_hp * 0.06, p.global_position.x, 0.5, 0.0)
			await wait(0.7)
			time += 0.7
			if not is_instance_valid(b):     # 倒れて消えた
				break
			seen_phase = maxi(seen_phase, b.phase)
			if b.phase >= 2 and not shot_done and b.state != Enemy.State.SPECIAL:
				shot_done = true
				await wait(1.2)
				await shot("b%d_phase2" % (n + 1))
		await wait(5.0)
		var id: String = ["red_wolf", "ash_king", "drowned_warden", "bell_bishop", "forge_giant", "first_king"][n]
		print("BOSS %d dead=%s phase_seen=%d skills=%s" % [n + 1, str(Game.defeated_bosses.has(id)), seen_phase, str(Game.skills)])
		await shot("b%d_after" % (n + 1))
		# 出口
		var door := level.get_node("Checkpoints/ExitDoor")
		await tele(gt.x + 46.5, gt.y - 0.2)
		print("  door can_interact=", door.can_interact(), " next=", door.next_level)
		door.interact(player())
		await wait(1.0)
		print("  after door: level=", Game.level_path.get_file(), " clear_visible=", (get_tree().current_scene as Level).hud._clear.visible)
		get_tree().paused = false
	get_tree().quit()


## 技の確認
func skills() -> void:
	await load_stage(0, 6)
	var p := player()
	p._invincible = 9999.0
	await tele(20, 29.8)
	var y0 := p.global_position.y
	await tap("jump")
	var top := y0
	for k in 20:
		await wait(0.02)
		top = minf(top, p.global_position.y)
	var single := y0 - top
	await wait(1.0)
	await tap("jump")
	await wait(0.3)
	await tap("jump")
	top = y0
	for k in 40:
		await wait(0.02)
		top = minf(top, p.global_position.y)
	print("jump height single=%.0f double=%.0f" % [single, y0 - top])
	await wait(1.0)
	# 空中ダッシュ
	var x0 := p.global_position.x
	await tap("jump")
	await wait(0.25)
	Input.action_press("move_right")
	await tap("roll")
	await wait(0.1)
	await shot("k_dash")
	await wait(0.2)
	Input.action_release("move_right")
	print("air dash moved=%.0f" % (p.global_position.x - x0))
	await wait(1.0)
	# 落下斬り：狼の上から
	var w := get_tree().current_scene.get_node("Enemies").get_child(3) as Enemy
	w.global_position = p.global_position + Vector2(16, 0)
	var hp0 := w.hp
	await tap("jump")
	await wait(0.3)
	await tap("heavy")
	await wait(0.12)
	await shot("k_plunge")
	await wait(0.8)
	print("plunge: %s hp %.0f -> %.0f, state=%d" % [w.display_name, hp0, w.hp if is_instance_valid(w) else -1.0, p.state])
	# 骸骨：倒す → 起き上がる → もう一度倒して追い打ち
	var sk := get_tree().current_scene.get_node("Enemies").get_child(12) as Enemy
	sk.global_position = p.global_position + Vector2(200, 0)
	sk.take_hit(999.0, p.global_position.x)
	var souls0 := Game.souls
	await wait(1.0)
	print("skeleton down: state=%d down=%s souls+%d" % [sk.state, str(sk._down), Game.souls - souls0])
	await wait(3.5)
	print("skeleton after wait: state=%d hp=%.0f" % [sk.state, sk.hp])
	sk.take_hit(999.0, p.global_position.x)
	await wait(0.3)
	print("skeleton killed again: state=%d (5=dead) souls+%d" % [sk.state, Game.souls - souls0])
	# 光の刃
	var s := get_tree().current_scene.get_node("Enemies").get_child(14) as Enemy
	s.global_position = p.global_position + Vector2(70 * p.facing, 0)
	s.home = s.global_position
	var hp1 := s.hp
	await tap("skill")
	await wait(0.25)
	await shot("k_blade")
	await wait(0.6)
	print("light blade: enemy hp %.0f -> %.0f" % [hp1, s.hp if is_instance_valid(s) else -1.0])
	# 一時停止の技一覧
	await tap("pause")
	await wait(0.2)
	await shot("k_pause")
	get_tree().quit()


## 仕掛けの確認：水・くずれる床・昇降機・溶岩・炎・氷
func hazards() -> void:
	await load_stage(2, 2)
	var p := player()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await tele(40, 29.9)
	Input.action_press("move_right")
	await wait(1.0)
	var v_land := p.velocity.x
	await tele(56, 30.9)
	await wait(1.0)
	print("water: speed on land=%.0f in water=%.0f mult=%.2f" % [v_land, p.velocity.x, p.speed_mult])
	Input.action_release("move_right")
	p.global_position = Vector2(94 * 16, 479)
	p.velocity = Vector2.ZERO
	await wait(0.25)
	var on := p.is_on_floor()
	await wait(1.2)
	print("falling floor: stood=%s, then fell=%s (y=%.0f)" % [str(on), str(not p.is_on_floor() or p.global_position.y > 31 * 16), p.global_position.y])
	# 大聖堂の昇降機
	await load_stage(3, 3)
	p = player()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await tele(197, 29.9)
	var top := p.global_position.y
	for k in 70:
		await wait(0.1)
		top = minf(top, p.global_position.y)
	print("elevator: start y=%d highest y=%d (upper floor is %d)" % [30 * 16, int(top), 20 * 16])
	# 鍛冶場：溶岩と炎
	await load_stage(4, 4)
	p = player()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	p.hp = 999.0
	await tele(41.5, 29.5)
	await wait(0.2)
	print("lava: damage=%.0f" % (999.0 - p.hp))
	await tele(52, 29.9)
	p.hp = 100.0
	p._invincible = 0.0
	await wait(3.2)
	print("flame jet: hp=%.0f" % p.hp)
	await tele(74, 28.9)
	await wait(0.1)
	p.hp = 100.0
	p._invincible = 0.0
	var ride := 0
	for k in 40:
		await wait(0.1)
		if p.is_on_floor() and p.global_position.y < 29.5 * 16:
			ride += 1
	print("moving platform over lava: frames riding=%d/40, hp=%.0f" % [ride, p.hp])
	# 王墓：氷
	await load_stage(5, 5)
	p = player()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await tele(20, 29.9)
	Input.action_press("move_right")
	await wait(1.5)
	Input.action_release("move_right")
	var x0 := p.global_position.x
	await wait(1.5)
	var slide := p.global_position.x - x0
	var stone := get_tree().current_scene.get_node("Checkpoints/SkillStone")
	await tele(46, 29.9)
	await tap("interact")
	await wait(0.6)
	await shot("h_stone")
	await tele(20, 29.9)
	Input.action_press("move_right")
	await wait(1.5)
	Input.action_release("move_right")
	x0 = p.global_position.x
	await wait(1.5)
	print("ice: slide before=%.0fpx after frost_step=%.0fpx skills=%s" % [slide, p.global_position.x - x0, str(Game.skills)])
	get_tree().quit()


# ---------------------------------------------------------------- 作り直したステージ（森・地下牢）の確認
func rework() -> void:
	await load_stage(0, 0)
	var p := player()
	p._invincible = 9999.0
	for s in [["f_start", 10, 39.9], ["f_tree", 140, 25.9], ["f_grave", 244, 39.9], ["f_crypt", 240, 53.9], ["f_orc", 376, 35.9], ["f_troll", 404, 32.9], ["f_sky", 452, 21.9]]:
		await tele(s[1], s[2])
		await wait(1.2)
		await shot(s[0])
	print("forest enemies: ", get_tree().get_nodes_in_group("enemies").size())
	# 地下の出口 → 地下牢
	await tele(206.3, 53.9)
	await wait(0.6)
	print("target at under door: ", p.interact_target)
	await tap("interact")
	await wait(1.5)
	p = player()
	p._invincible = 9999.0
	print("after passage: ", Game.level_path, " pos cell=", (p.global_position / 16.0).round())
	await shot("d_arrive")
	# 二段ジャンプなし：高い段に登れない
	await tele(23, 14.9)
	Input.action_press("move_right")
	await tap("jump")
	await wait(0.3)
	await tap("jump")
	await wait(1.2)
	Input.action_release("move_right")
	print("high step without double jump: cell=", (p.global_position / 16.0).round(), " (10行より下なら登れていない)")
	Game.skills = ["double_jump"]
	await tele(23, 14.9)
	Input.action_press("move_right")
	await tap("jump")
	await wait(0.28)
	await tap("jump")
	await wait(1.2)
	Input.action_release("move_right")
	print("high step with double jump: cell=", (p.global_position / 16.0).round())
	await shot("d_step")
	# ひびの床：落下斬りなしでは くだけない
	await tele(8, 40.9)
	await wait(1.0)
	await tap("jump")
	await wait(0.25)
	await tap("heavy")
	await wait(1.2)
	print("cracked without plunge: cell=", (p.global_position / 16.0).round(), " floors=", get_tree().get_nodes_in_group("x").size())
	await shot("d_crack")
	Game.skills = ["double_jump", "plunge"]
	await tele(8, 40.9)
	await tap("jump")
	await wait(0.25)
	await tap("heavy")
	await wait(1.5)
	print("cracked with plunge: cell=", (p.global_position / 16.0).round(), " collected=", Game.collected)
	for s in [["d_floor1", 44, 14.9], ["d_floor2", 60, 40.9], ["d_troll", 98, 66.9], ["d_reaper", 96, 92.9]]:
		await tele(s[1], s[2])
		await wait(1.2)
		await shot(s[0])
	# かくし部屋：ひびの床をくだいて降り、もどれるか
	await tele(105, 92.9)
	await tap("jump")
	await wait(0.25)
	await tap("heavy")
	await wait(1.5)
	print("secret room: cell=", (p.global_position / 16.0).round())
	await shot("d_secret")
	await tele(100.3, 100.9)
	await wait(0.5)
	print("target at forge door: ", p.interact_target, " prompt=", p.interact_target.get_prompt() if p.interact_target else "")
	await tap("interact")
	await wait(1.5)
	p = player()
	print("after forge passage: ", Game.level_path, " cell=", (p.global_position / 16.0).round())
	await shot("g_arrive")
	await tap("interact")
	await wait(1.5)
	print("back: ", Game.level_path, " cell=", (player().global_position / 16.0).round())
	print("REWORK DONE")
	get_tree().quit()


# ---------------------------------------------------------------- とべる距離をはかる／お城（塔）の確認
func _leap(kind: int) -> float:
	var p := player()
	await tele(8, 120.9)
	await wait(0.4)
	var x0 := p.global_position.x
	Input.action_press("move_right")
	await wait(0.25)
	x0 = p.global_position.x
	await tap("jump", 0.3)
	if kind >= 1:
		await wait(0.12)
		await tap("jump", 0.3)
	if kind >= 2:
		await wait(0.2)
		await tap("roll")
	for k in 200:
		await wait(0.02)
		if p.is_on_floor():
			break
	var d := p.global_position.x - x0
	Input.action_release("move_right")
	await wait(0.3)
	return d / 16.0


func castle() -> void:
	await load_stage(1, 3)
	var p := player()
	p._invincible = 9999.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.y > 110 * 16 and e.global_position.x < 60 * 16:
			e.queue_free()
	await wait(0.3)
	print("leap tiles: single=%.1f double=%.1f double+dash=%.1f" % [await _leap(0), await _leap(1), await _leap(2)])
	Game.skills = ["double_jump"]
	# 塔の足場（5マス上）へ
	await tele(93, 120.9)
	await tap("jump", 0.3)
	await wait(0.1)
	await tap("jump", 0.3)
	await wait(1.2)
	print("tower step: cell y=", p.global_position.y / 16.0, " (116 なら成功)")
	# とげの大穴（7マス）
	await tele(59, 92.9)
	Input.action_press("move_left")
	await wait(0.16)
	await tap("jump", 0.3)
	await wait(0.12)
	await tap("jump", 0.3)
	await wait(1.2)
	Input.action_release("move_left")
	print("pit: cell=", p.global_position / 16.0, " hp=", p.hp, " (x<50, y=93 なら成功)")
	for s in [["c_hall", 60, 120.9], ["c_f2", 60, 92.9], ["c_f3", 46, 64.9], ["c_spire", 16, 45], ["c_cellar", 46, 127.9]]:
		await tele(s[1], s[2])
		await wait(1.0)
		await shot(s[0])
	print("CASTLE DONE")
	get_tree().quit()


# ---------------------------------------------------------------- 大聖堂・鍛冶場・王墓の仕掛けの確認
func late() -> void:
	await load_stage(3, 3)
	var p := player()
	p._invincible = 9999.0
	await tele(41, 112.9)
	Input.action_press("move_right")
	await wait(0.2)
	await tap("jump", 0.3)
	await wait(0.12)
	await tap("jump", 0.3)
	await wait(0.2)
	await tap("roll")
	await wait(1.2)
	Input.action_release("move_right")
	print("cathedral dash pit: cell=", (p.global_position / 16.0).round(), " (x>=54, y=113 なら成功)")
	await tele(45, 84.9)
	await tap("jump")
	await wait(0.25)
	await tap("heavy")
	await wait(1.5)
	print("cathedral cracked: cell=", (p.global_position / 16.0).round(), " (y=91 なら床下)")
	for s in [["k_nave", 30, 112.9], ["k_f2", 60, 84.9], ["k_tunnel", 40, 90.9], ["k_f3", 34, 56.9], ["k_roof", 80, 21.9], ["k_crypt", 72, 118.9]]:
		await tele(s[1], s[2])
		await wait(1.0)
		await shot(s[0])
	# 鍛冶場
	await load_stage(4, 4)
	p = player()
	p._invincible = 9999.0
	await tele(25, 20.9)
	Input.action_press("move_right")
	await wait(0.1)
	Input.action_release("move_right")
	await wait(0.3)
	await tap("attack")
	await wait(0.8)
	print("forge gate after sword: ", Game.collected)
	await tap("skill")
	await wait(1.5)
	print("forge gate after light blade: ", Game.collected, " gates left=", get_tree().get_nodes_in_group("switch_gates").size())
	await shot("g_gate")
	for s in [["g_f2", 30, 42.9], ["g_lake", 34, 69], ["g_lake2", 66, 69], ["g_dragon", 88, 40.9], ["g_top", 64, 19.9]]:
		await tele(s[1], s[2])
		await wait(1.6)
		await shot(s[0])
	# 王墓
	await load_stage(5, 4)
	p = player()
	p._invincible = 9999.0
	await tele(19.5, 14.9)
	Input.action_press("move_right")
	await wait(0.6)
	Input.action_release("move_right")
	await tap("heavy")
	await wait(1.2)
	print("tomb ice wall without flame: x=", p.global_position.x / 16.0, " ", Game.collected)
	Game.skills = ALL_SKILLS.slice(0, 5)
	await tap("heavy")
	await wait(1.2)
	print("tomb ice wall with flame: ", Game.collected)
	await shot("t_ice")
	for s in [["t_f2", 46, 42.9], ["t_f3", 66, 70.9], ["t_dragon", 78, 98.9], ["t_bottom", 22, 116.9]]:
		await tele(s[1], s[2])
		await wait(1.6)
		await shot(s[0])
	print("LATE DONE")
	get_tree().quit()


# ---------------------------------------------------------------- 開発者の部屋と開発パネル
func dev() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	print("dev room: ", Game.level_path, " cell=", (p.global_position / 16.0).round())
	await shot("v_room")
	var panel = Game.dev_panel
	panel.open()
	await wait(0.3)
	await shot("v_panel")
	var k := InputEventKey.new()
	k.physical_keycode = KEY_F3
	k.pressed = true
	Input.parse_input_event(k)
	await wait(0.3)
	print("F3 picking=", panel._picking)
	await shot("v_f3")
	panel._end_pick()
	var paths: Array = panel._enemy_paths()
	print("enemy kinds: ", paths.size())
	# 魔法のレベルのボタン：1 → 2 → … → 5 → 1
	var levels := []
	for i in 5:
		panel._spell_levels()
		levels.append(Game.spell_level("fire_ball"))
	print("spell levels: ", levels, " OK=", levels == [2, 3, 4, 5, 1])
	panel.close()
	# 全部の敵を1体ずつ呼んでみる（エラーが出ないか）
	Game.dev_invincible = true
	for path in paths:
		panel._spawn_at(p.global_position + Vector2(90, -20), load(path))
		await wait(0.5)
	await wait(2.0)
	await shot("v_all")
	print("spawned: ", get_tree().get_nodes_in_group("enemies").size(), " hp=", p.hp)
	panel._clear_enemies()
	await wait(0.3)
	# 能力と技
	panel.open()
	panel._stat("vitality", 5)
	panel._stat("strength", 5)
	panel._set_skill(true, "double_jump")
	panel.close()
	print("stats: hp=", Game.max_hp(), " player.hp=", p.hp, " dmg=", Game.damage_mult(), " skills=", Game.skills)
	# マップで場所を選んでワープ
	panel._start_pick(panel._warp, "テスト")
	await wait(0.3)
	Input.action_press("ui_right")
	await wait(1.0)
	Input.action_release("ui_right")
	await shot("v_pick")
	panel._confirm_pick(panel._cam.global_position)
	await wait(0.6)
	print("warped: cell=", (p.global_position / 16.0).round(), " paused=", get_tree().paused, " on_floor=", p.is_on_floor())
	# ステージへ行って場所を選ぶ
	panel._go_stage(2)
	await wait(1.5)
	p = player()
	print("stage: ", Game.level_path, " picking=", panel._picking)
	panel._cam.global_position = Vector2(60 * 16, 36 * 16)
	await wait(0.2)
	await shot("v_stagepick")
	panel._confirm_pick(panel._cam.global_position)
	await wait(0.8)
	print("landed: cell=", (p.global_position / 16.0).round(), " on_floor=", p.is_on_floor())
	# 扉
	Game.go_dev_room()
	await wait(1.0)
	p = player()
	await tele(12.3, 27.9)
	await wait(0.4)
	print("door prompt: ", p.interact_target.get_prompt() if p.interact_target else "none")
	await tap("interact")
	await wait(1.2)
	print("door leads to: ", Game.level_path)
	print("DEV DONE")
	get_tree().quit()


# ---------------------------------------------------------------- 戻る門と、カメラの下の余白
func back() -> void:
	for n in range(1, 6):
		await load_stage(n, n)
		Game.defeated_bosses = []
		var p0 := player()
		for d in get_tree().get_nodes_in_group("passages"):
			if d.get("door_id") == "back":
				p0.global_position = d.global_position
		await wait(0.5)
		var pr0: String = p0.interact_target.get_prompt() if p0.interact_target else "none"
		await tap("interact")
		await wait(1.0)
		print("stage %d sealed: [%s] still in %s" % [n + 1, pr0, Game.level_path.get_file()])
		Game.defeated_bosses = ["red_wolf", "ash_king", "drowned_warden", "bell_bishop", "forge_giant"]
		var p := player()
		var door: Node = null
		for d in get_tree().get_nodes_in_group("passages"):
			if d.get("door_id") == "back":
				door = d
		p.global_position = door.global_position
		await wait(0.5)
		var prompt: String = p.interact_target.get_prompt() if p.interact_target else "none"
		await tap("interact")
		await wait(1.3)
		p = player()
		var near := ""
		for d in get_tree().get_nodes_in_group("passages"):
			if d.get("door_id") == "boss_exit":
				near = "exit door dist=%.0f" % p.global_position.distance_to(d.global_position)
		print("stage %d back: [%s] -> %s %s boss_alive=%s" % [n + 1, prompt, Game.level_path.get_file(), near, get_tree().get_first_node_in_group("boss") != null])
	await load_stage(1, 2)
	await tele(46, 127.9)
	await wait(0.8)
	await shot("back_cellar")
	print("BACK DONE")
	get_tree().quit()


func bars() -> void:
	Game.new_game()
	Game.go_dev_room()
	await wait(1.0)
	var p := player()
	Game.dev_invincible = true
	var i := 0
	for n in ["ice_dragon", "troll", "reaper", "orc", "soldier", "hand", "gazer", "heavy_knight"]:
		var e: Node2D = load("res://scenes/enemies/%s.tscn" % n).instantiate()
		get_tree().current_scene.get_node("Enemies").add_child(e)
		e.global_position = p.global_position + Vector2(-150 + i * 44, -8 if not e.get("flying") else -70)
		e.set_physics_process(false)
		e.take_hit(5.0, p.global_position.x, 0.0, 0.0)
		i += 1
	await wait(0.3)
	await shot("bars")
	get_tree().quit()


# ---------------------------------------------------------------- 素材・錬成所・装備
func smith() -> void:
	await load_stage(0, 0)
	var p := player()
	p._invincible = 9999.0
	# 敵を倒して素材とお金
	for n in ["skeleton", "wolf", "soldier", "priest", "troll"]:
		var e: Node2D = load("res://scenes/enemies/%s.tscn" % n).instantiate()
		get_tree().current_scene.get_node("Enemies").add_child(e)
		e.global_position = p.global_position + Vector2(60, -4)
		e.set("drop_chance", 1.0)
		e.set("revives", 0)
		await wait(0.2)
		e.take_hit(9999.0, p.global_position.x, 9.0, 0.0)
		await wait(0.3)
	await wait(0.8)
	print("on ground: ", get_tree().get_nodes_in_group("loot").size(), " gold still=", Game.gold)
	var xs := []
	for d in get_tree().get_nodes_in_group("loot"):
		xs.append(int(d.global_position.x - p.global_position.x))
	print("loot dx from player (enemies died at +60): ", xs)
	await shot("s_loot")
	for k in 8:
		if get_tree().get_nodes_in_group("loot").is_empty():
			break
		var d: Node2D = get_tree().get_nodes_in_group("loot")[0]
		p.global_position = d.global_position + Vector2(4, 0)
		await wait(0.4)
		if k == 0:
			print("pick prompt: ", p.interact_target.get_prompt() if p.interact_target else "none")
		await tap("interact")
		await wait(0.3)
	print("loot: gold=", Game.gold, " materials=", Game.materials, " left=", get_tree().get_nodes_in_group("loot").size())
	Game.owned = ["bone_sword", "steel_sword", "steel_helm", "wind_shoes", "steel_armor", "bone_shield", "ash_cape", "dragon_charm"]
	Game.equipped = {"weapon": "bone_sword", "armor": "steel_armor"}
	await tap("inventory")
	await wait(0.3)
	var inv: Node = get_tree().get_first_node_in_group("inventory_menu")
	Game.skills = ALL_SKILLS.duplicate()
	Game.vitality = 2
	inv.switch_tab(0)
	await wait(0.2)
	await shot("s_inv_status")
	inv.switch_tab(1)
	await tap("ui_right")
	await wait(0.1)
	await shot("s_inv_weapon")
	inv.switch_tab(1)
	await tap("ui_right")
	await tap("ui_right")
	await tap("ui_right")
	await wait(0.1)
	await shot("s_inv_armor")
	await tap("interact")
	await wait(0.1)
	await shot("s_inv_armor2")
	inv.switch_tab(1)
	await tap("ui_right")
	await wait(0.1)
	await shot("s_inv_acc")
	inv.switch_tab(1)
	await tap("ui_right")
	await tap("ui_right")
	await tap("ui_right")
	await wait(0.1)
	await shot("s_inv_mat")
	print("inv open=", get_tree().get_nodes_in_group("inventory_menu").size(), " equipped=", Game.equipped)
	await tap("inventory")
	await wait(0.3)
	print("inv closed=", get_tree().get_nodes_in_group("inventory_menu").size(), " paused=", get_tree().paused)
	Game.owned = []
	Game.equipped = {}
	# かがり火の横の扉
	var fire: Node2D = null
	for b in get_tree().get_nodes_in_group("bonfires"):
		if b.bonfire_id == "forest_1":
			fire = b
	p.global_position = fire.global_position + Vector2(40, 0)
	await wait(0.6)
	await shot("s_door")
	print("door prompt: ", p.interact_target.get_prompt() if p.interact_target else "none")
	await tap("interact")
	await wait(1.3)
	p = player()
	print("in: ", Game.level_path.get_file(), " return=", Game.smith_return_level.get_file(), "/", Game.smith_return_bonfire)
	var smith := get_tree().current_scene.find_child("Blacksmith", true, false) as Node2D
	p.global_position = smith.global_position + Vector2(-24, 0)
	await wait(0.6)
	await shot("s_room")
	print("smith prompt: ", p.interact_target.get_prompt() if p.interact_target else "none")
	await tap("interact")
	await wait(0.4)
	await shot("s_menu1")
	Game.gold += 3000
	Game.souls += 5000
	for m in Game.MATERIALS:
		Game.materials[m] = 20
	var hp0 := Game.max_hp()
	var dmg0 := Game.damage_mult()
	var forge = get_tree().get_first_node_in_group("smith_menu")
	await tap("interact")          # 武器タブの先頭（骨の剣）。ハンマー打ちが始まり、押さなくても作れる
	print("hammer=", forge._hammer != null)
	await wait(8.0)
	await shot("s_menu_long")
	for k in 3:                    # W：かぶとのタブへ
		await press(KEY_W)
	forge._index = forge._ids.find("steel_helm")
	forge._refresh()
	await shot("s_menu_jump")
	await tap("interact")          # 鋼のかぶと（鉄ののべ棒は、鉄から一緒に作られる）
	await wait(8.0)
	print("steel_helm: ", Game.owned.has("steel_helm"))
	await wait(0.3)
	await shot("s_menu2")
	print("owned=", Game.owned, " equipped=", Game.equipped)
	print("dmg %.2f -> %.2f, hp %d -> %d, gold=%d" % [dmg0, Game.damage_mult(), hp0, Game.max_hp(), Game.gold])
	await tap("roll")
	await wait(0.4)
	print("menu closed paused=", get_tree().paused)
	var ex := get_tree().current_scene.find_child("SmithExit", true, false) as Node2D
	p.global_position = ex.global_position
	await wait(0.6)
	await tap("interact")
	await wait(1.3)
	p = player()
	print("back: ", Game.level_path.get_file(), " cell=", (p.global_position / 16.0).round())
	print("SMITH DONE")
	get_tree().quit()



# ---------------------------------------------------------------- 装備の見た目
func look() -> void:
	await load_stage(0, 0)
	var p := player()
	p._invincible = 9999.0
	var sets := [{}, {"weapon": "fang_dagger", "armor": "leather_armor", "helmet": "hide_hood", "shield": "hide_shield", "shoes": "wolf_shoes", "accessory": "ash_cape"},
		{"weapon": "ember_sword", "armor": "magic_robe", "helmet": "spirit_mask", "shield": "iron_shield", "shoes": "ember_boots", "accessory": "silk_cape"},
		{"weapon": "dragon_sword", "armor": "dragon_armor", "helmet": "dragon_helm", "shield": "dragon_shield", "shoes": "dragon_boots", "accessory": "dragon_charm"}]
	for i in sets.size():
		Game.equipped = sets[i]
		Game.owned = sets[i].values()
		Game.equipment_changed.emit()
		print("set ", i, " swaps=", Game.look_colors()[0].size())
		await tap("guard", 0.5)
		await shot("look_%d" % i)
		await wait(0.3)
	print("reach=", Game.reach(), " hitbox scale=", p.hitbox.scale)
	Game.owned = Game.EQUIPMENT.keys()
	Game.equipped = {"helmet": "steel_helm", "weapon": "silk_rapier", "armor": "silk_robe"}
	Game.equipment_changed.emit()
	await tap("inventory")
	await wait(0.3)
	await shot("look_menu2")
	var inv: Node = get_tree().get_first_node_in_group("inventory_menu")
	inv.switch_tab(1)
	inv.switch_tab(1)
	for k in 5:
		await tap("ui_down")
	await tap("ui_right")
	await wait(0.1)
	await shot("look_grid")
	inv.switch_tab(1)
	inv.switch_tab(1)
	await wait(0.1)
	await shot("look_mats")
	Game.give_loot({"bone": 3, "spirit": 2, "scale": 1}, 50)
	inv.switch_tab(1)
	inv.switch_tab(-1)
	for k in 3:
		await tap("ui_right")
	await wait(0.1)
	await shot("look_mats2")
	await tap("inventory")
	await wait(0.3)
	Game.equipped = sets[3]
	Game.equipment_changed.emit()
	await tap("inventory")
	await wait(0.3)
	await shot("look_menu")
	var hi: Image = Game.hero_texture().get_image()
	var cnt := {}
	for y in range(0, 72):
		for x in range(0, 96):
			var c := hi.get_pixel(x, y)
			if c.a > 0.5:
				var k := "%d,%d,%d" % [c.r8, c.g8, c.b8]
				cnt[k] = int(cnt.get(k, 0)) + 1
	print("hero frame0 colors: ", cnt)
	var pr := Game.look_colors()
	for i in pr[0].size():
		print("swap ", (pr[0][i] * 255.0).round(), " -> ", (pr[1][i] * 255.0).round())
	print("LOOK DONE")
	get_tree().quit()


## 主人公の2倍細かい絵：見かけの大きさは もとのまま（1024×1632）、中身は2倍。装備を変えても同じ。写真で コマのずれが無いかを見る
func hero_hd() -> void:
	var ng := []
	Air.enabled = false            # 写真を速くとるため（光の演出は、ここでは見ない）
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var tex := Game.hero_texture()
	var im := tex.get_image()
	print("HERO_HD size=", tex.get_size(), " image=", im.get_size())
	if tex.get_size() != Vector2(2048, 2016):
		ng.append("見かけの大きさが 2048×2016 でない：%s" % tex.get_size())
	if im.get_size() != Vector2i(4096, 4032):
		ng.append("絵が2倍でない：%s" % im.get_size())
	var at := p.sprite.sprite_frames.get_frame_texture("idle", 0) as AtlasTexture
	if at == null or at.atlas != tex or at.region.size != Vector2(128, 96):
		ng.append("コマの切り出しが変わっている")
	# 装備を変えても、絵がそろっている（重ね絵も2倍）
	var t0 := Time.get_ticks_msec()
	var sets := [{"weapon": "steel_sword", "armor": "steel_armor", "helmet": "steel_helm", "shield": "steel_shield", "shoes": "steel_boots"}, {"weapon": "bone_sword", "armor": "hide_armor", "helmet": "hide_hood", "shield": "wood_shield", "shoes": "hide_boots"}]
	var n := 0
	for st in sets:
		for k in st:
			if Game.EQUIPMENT.has(st[k]):
				Game.equipped[k] = st[k]
		Game.equipment_changed.emit()
		await wait(0.3)
		var t := Game.hero_texture()
		if t.get_size() != Vector2(2048, 2016) or t.get_image().get_size() != Vector2i(4096, 4032):
			ng.append("装備を変えると 大きさが変わる")
		Input.action_press("move_right")
		await wait(0.35)
		await shot("hero_hd_%d_run" % n)
		Input.action_release("move_right")
		await tap("attack")
		await wait(0.16)
		await shot("hero_hd_%d_attack" % n)
		await wait(0.6)
		Input.action_press("guard")
		await wait(0.3)
		await shot("hero_hd_%d_guard" % n)
		Input.action_release("guard")
		await tap("roll")
		await wait(0.2)
		await shot("hero_hd_%d_roll" % n)
		await wait(0.6)
		n += 1
	# 作り直しの速さ（装備を1つ変えたときの、絵の重ね直し）
	t0 = Time.get_ticks_msec()
	Game.equipped["weapon"] = "iron_sword"
	Game._hero_cache.clear()
	Game._hero_cache_order.clear()
	Game.hero_texture()
	print("HERO_HD compose ms=", Time.get_ticks_msec() - t0)
	await tap("inventory")
	await wait(0.4)
	await shot("hero_hd_inv")
	await tap("inventory")
	await wait(0.3)
	print("HERO_HD NG=", ng)
	get_tree().quit()


## サブ武器と魔法：開発者の部屋で全部を1回ずつ使い、敵のHPがへるか・絵が出るかを見る
func tools() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	Game.dev_invincible = true
	# 宝箱を1つ開ける・魔法の本を1つ読む
	await tele(50.5, 26)
	await tap("interact")
	await wait(0.3)
	await tele(65.5, 26)
	await tap("interact")
	await wait(0.3)
	print("chest: subs=", Game.subs, " spells=", Game.spells, " equipped=", Game.sub_equipped, "/", Game.current_spell())
	await shot("w_chest")
	Game.dev_panel._all_tools()
	Game.skills.append("light_blade")
	Game.gold = 99999
	for m in Game.MATERIALS:
		Game.materials[m] = 99
	var orc: PackedScene = load("res://scenes/enemies/troll.tscn")
	await tele(70, 26)
	p._set_facing(1)
	var foe: Node2D = null
	for id in Game.SUBWEAPONS:
		for lv in [3]:
			if foe == null or not is_instance_valid(foe) or foe.hp <= 0.0:
				foe = orc.instantiate()
				get_tree().current_scene.add_child(foe)
			foe.global_position = p.global_position + Vector2(52, 0)
			foe.hp = 9999.0
			foe.set_physics_process(false)
			Game.subs[id] = lv
			Game.materials["arrow_bone"] = 30
			Game.sub_equipped = id
			p.stamina = 100.0
			p.tools._cool = 0.0
			p.global_position = Vector2(70 * 16, 26 * 16)
			p._set_facing(1)
			await wait(0.35)
			tap("sub")
			await wait(0.24)
			if id in ["bow", "whip", "torch", "hammer", "boomerang"]:
				await shot("w_sub_" + id)
			await wait(0.9 if id in ["bomb", "boomerang", "hookshot"] else 0.5)
			print("sub ", id, " Lv", lv, " damage=", snappedf(9999.0 - foe.hp, 0.1), " player x=", snappedf(p.global_position.x / 16.0, 0.1))
	# フックショット：敵のいない所で、かべへ飛ぶ
	foe.global_position = Vector2(0, 0)
	Game.sub_equipped = "hookshot"
	await tele(120, 26)
	p._set_facing(1)
	p.tools._cool = 0.0
	var x0 := p.global_position.x
	tap("sub")
	await wait(0.3)
	await shot("w_sub_hook")
	await wait(0.6)
	print("hook to wall: moved ", snappedf((p.global_position.x - x0) / 16.0, 0.1), " マス")
	await tele(70, 26)
	print("upgrade bow: ", Game.upgrade_sub("bow"), " (Lv3 なので false が正しい)")
	Game.subs["bow"] = 1
	print("upgrade bow Lv1→2: ", Game.upgrade_sub("bow"), " lv=", Game.sub_level("bow"))
	for id in Game.known_spells():
		foe.global_position = p.global_position + Vector2(60, 0)
		foe.hp = 9999.0
		Game.spell_equipped = id
		Game.mp = Game.MAX_MP
		p.hp = 40.0
		p.global_position = Vector2(70 * 16, 26 * 16)
		p._set_facing(1)
		await wait(0.1)
		tap("skill")
		await wait(0.3)
		if id in ["fire_ball", "thunder", "wind_blade", "barrier"]:
			await shot("w_spell_" + id)
		await wait(0.5)
		print("spell ", id, " damage=", snappedf(9999.0 - foe.hp, 0.1), " mp=", snappedf(Game.mp, 0.1), " hp=", p.hp, " barrier=", snappedf(p.tools.barrier, 0.1))
	# バリアが1回防ぐか
	Game.dev_invincible = false
	var hp0 := p.hp
	print("barrier blocks: ", p.take_hit(30.0, p.global_position.x + 20.0), " hp ", hp0, "→", p.hp, " barrier=", p.tools.barrier)
	Game.dev_invincible = true
	foe.queue_free()
	await wait(0.2)
	await tap("inventory")
	await wait(0.2)
	var inv: Node = get_tree().get_first_node_in_group("inventory_menu")
	inv.switch_tab(-1)
	await wait(0.1)
	await shot("w_inv_spell")
	inv.switch_tab(-1)
	for k in 3:
		await tap("ui_right")
	await wait(0.1)
	await shot("w_inv_sub")
	await tap("roll")
	await wait(0.2)
	await shot("w_hud")
	print("TOOLS DONE")
	get_tree().quit()


func worlds() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.dev_invincible = true
	var files := ["w2_1_beach", "w2_2_coral", "w2_3_town", "w2_4_temple", "w2_5_abyss", "w2_6_seathrone",
		"w3_1_swamp", "w3_2_roots", "w3_3_canopy", "w3_4_hollow", "w3_5_mush", "w3_6_crown"]
	for f in files:
		Game.level_path = "res://scenes/levels/%s.tscn" % f
		Game.checkpoint_id = ""
		Game.arrive_door = ""
		Game.reload_level()
		await wait(1.5)
		var p := player()
		print(f, ": player=", p != null, " floor=", p.is_on_floor() if p else false, " pos=", (p.global_position / 16.0) if p else Vector2.ZERO,
			" enemies=", get_tree().get_nodes_in_group("enemies").size(), " world=", Game.world_of(Game.level_path))
		if f in ["w2_1_beach", "w2_4_temple", "w3_1_swamp", "w3_5_mush"]:
			await tap("move_right", 1.2)
			await shot("wl_" + f)
	# かくし部屋：浜のつたを 火で焼いて、宝箱を開ける
	Game.level_path = "res://scenes/levels/w2_1_beach.tscn"
	Game.reload_level()
	await wait(1.5)
	await tele(17, 37)
	await shot("wl_barrier")
	var b: Node = null
	for n in get_tree().current_scene.find_children("Barrier*", "StaticBody2D", true, false):
		b = n
	print("barrier found: ", b != null)
	var px := player().global_position.x
	await tap("move_left", 1.0)
	print("blocked by vines: ", player().global_position.x > 13.5 * 16, " x=", player().global_position.x / 16.0)
	if b:
		b.call("fire_hit")
	await wait(0.8)
	await tap("move_left", 1.6)
	await tap("interact")
	await wait(0.4)
	print("after burn: x=", player().global_position.x / 16.0, " subs=", Game.subs)
	# 魔法しか効かない敵・反撃する敵
	Game.go_dev_room()
	await wait(1.2)
	Game.dev_panel._all_tools()
	Game.dev_invincible = false
	await tele(70, 26)
	var wisp: Node2D = load("res://scenes/enemies/w2_wisp.tscn").instantiate()
	get_tree().current_scene.add_child(wisp)
	wisp.global_position = player().global_position + Vector2(26, -8)
	wisp.set_physics_process(false)
	await wait(0.3)
	var h0: float = wisp.get("hp")
	for i in 3:
		await tap("attack")
		await wait(0.45)
	print("wisp vs sword: ", h0, " -> ", wisp.get("hp"))
	Game.spell_equipped = "fire_ball"
	Game.mp = 60
	await tap("skill")
	await wait(1.0)
	print("wisp vs magic: ", h0, " -> ", wisp.get("hp") if is_instance_valid(wisp) else "dead")
	if is_instance_valid(wisp):
		wisp.queue_free()
	await tele(80, 26)
	var kn: Node2D = load("res://scenes/enemies/w2_knight.tscn").instantiate()
	get_tree().current_scene.add_child(kn)
	kn.global_position = player().global_position + Vector2(30, 0)
	kn.set("counter", 1.0)
	await wait(0.4)
	var k0: float = kn.get("hp")
	var ph: float = Game.hp if "hp" in Game else 0.0
	await tap("attack")
	await wait(1.6)
	print("knight counter: hp ", k0, " -> ", kn.get("hp"), "  player hp ", ph, " -> ", Game.hp if "hp" in Game else 0.0, " state=", kn.get("state"))
	kn.queue_free()
	# ワールドを選ぶ画面
	Game.dev_invincible = true
	Game.open_world_map()
	await wait(0.5)
	await shot("wl_map1")
	Game.dev_all_worlds = true
	await press(KEY_RIGHT)
	await wait(0.3)
	await shot("wl_map2")
	await press(KEY_E)
	await wait(1.8)
	print("travel: ", Game.level_path, " player=", player() != null)
	print("WORLDS DONE")
	get_tree().quit()


func tricks() -> void:
	Game.new_game()
	Game.seen_intro = ["w2_beach"]
	Game.dev_invincible = true
	Game.level_path = "res://scenes/levels/w2_1_beach.tscn"
	Game.reload_level()
	await wait(1.5)
	await tap("move_right", 1.2)
	await shot("wt_beach")
	for n in get_tree().current_scene.find_children("Barrier*", "StaticBody2D", true, false):
		n.call("fire_hit")
	await wait(0.8)
	await tele(7, 37)
	await tap("interact")
	await wait(0.4)
	print("chest behind vines: subs=", Game.subs)
	Game.go_dev_room()
	await wait(1.2)
	await tele(70, 26)
	var wisp: Node2D = load("res://scenes/enemies/w2_wisp.tscn").instantiate()
	get_tree().current_scene.add_child(wisp)
	wisp.global_position = player().global_position + Vector2(26, -8)
	wisp.set_physics_process(false)
	var h0: float = wisp.get("hp")
	var r1: bool = wisp.call("take_hit", 30.0, player().global_position.x)
	var h1: float = wisp.get("hp")
	Game.magic_hit = true
	var r2: bool = wisp.call("take_hit", 30.0, player().global_position.x)
	Game.magic_hit = false
	print("wisp: sword ", r1, " ", h0, "->", h1, "  magic ", r2, " ->", wisp.get("hp"))
	wisp.queue_free()
	var kn: Node2D = load("res://scenes/enemies/w2_knight.tscn").instantiate()
	get_tree().current_scene.add_child(kn)
	kn.global_position = player().global_position + Vector2(30, 0)
	kn.set("counter", 1.0)
	kn.set_physics_process(false)
	var k0: float = kn.get("hp")
	var r3: bool = kn.call("take_hit", 30.0, player().global_position.x)
	print("knight front light hit: ", r3, " hp ", k0, "->", kn.get("hp"), " state=", kn.get("state"), " (ATTACK=", Enemy.State.ATTACK, ")")
	kn.set("state", Enemy.State.IDLE)
	var r4: bool = kn.call("take_hit", 30.0, player().global_position.x + 200.0)
	print("knight back hit: ", r4, " hp ->", kn.get("hp"))
	kn.queue_free()
	# 的を撃つと 格子が開く
	Game.level_path = "res://scenes/levels/w2_3_town.tscn"
	Game.reload_level()
	await wait(1.5)
	var gates := get_tree().get_nodes_in_group("switch_gates")
	var tg := get_tree().current_scene.find_children("Target*", "StaticBody2D", true, false)
	print("gates=", gates.size(), " targets=", tg.size())
	if tg.size() > 0:
		player().global_position = tg[0].global_position + Vector2(40, 40)
		await wait(0.5)
		await shot("wt_gate")
		tg[0].call("arrow_hit")
		await wait(0.8)
		print("gate after hit: ", get_tree().get_nodes_in_group("switch_gates").size())
	print("TRICKS DONE")
	get_tree().quit()


# ================================================================ 第2・第3ワールドの追加ぶんの確認
const W_FILES := ["w2_1_beach", "w2_2_coral", "w2_3_town", "w2_4_temple", "w2_5_abyss", "w2_6_seathrone",
	"w3_1_swamp", "w3_2_roots", "w3_3_canopy", "w3_4_hollow", "w3_5_mush", "w3_6_crown"]


func load_world(file: String) -> void:
	Game.level_path = "res://scenes/levels/%s.tscn" % file
	Game.checkpoint_id = ""
	Game.arrive_door = ""
	Game.reload_level()
	await wait(1.5)


func find_node_named(prefix: String, nth := 0) -> Node2D:
	var found := get_tree().current_scene.find_children(prefix + "*", "", true, false)
	return found[nth] as Node2D if found.size() > nth else null


func hold(action: String, on: bool) -> void:
	# キーを押したのと同じ道すじで送る（次のフレームの頭で届くので「押した瞬間」も正しく伝わる）
	var e := InputEventAction.new()
	e.action = action
	e.pressed = on
	Input.parse_input_event(e)


## 泳ぎ・息・毒・壁けり・受け流し・大樹の加護・新しい装備
func w23a() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.skills = ["double_jump", "plunge", "air_dash"]
	# ---- 泳ぎ
	await load_world("w2_2_coral")
	var p := player()
	var dw := find_node_named("DeepWater")
	var body := dw.get_node("Body") as ColorRect
	print("deep water at ", dw.position / 16.0, " size ", body.size / 16.0)
	var left: float = dw.position.x
	var top: float = dw.position.y
	await tele(left / 16.0 + 2.0, top / 16.0 - 1.0)
	await wait(1.6)
	print("SWIM swimming=", p.is_swimming(), " underwater=", p.is_underwater(), " y=", (p.global_position.y - top) / 16.0, " breath=", p.breath)
	await shot("w23_swim1")
	await wait(2.0)
	var b0: float = p.breath
	var y0 := p.global_position.y
	print("SWIM after 3.6s: underwater=", p.is_underwater(), " depth=", (y0 - top) / 16.0, " breath=", b0)
	for k in 4:
		await tap("jump")
		await wait(0.25)
	print("SWIM stroke: rose ", (y0 - p.global_position.y) / 16.0, " tiles")
	# 入口の岸から、かべの下をくぐって向こう岸まで泳ぐ
	await tele(left / 16.0 - 1.5, top / 16.0 - 0.2)
	var start_x := p.global_position.x
	var goal_x: float = left + body.size.x + 12.0
	var time := 0.0
	hold("move_right", true)
	while time < 16.0 and p.global_position.x < goal_x:
		# 浅い所では沈むのを待ち、かべをこえたら上へかく
		var past_wall := p.global_position.x > left + 7.5 * 16.0
		if past_wall or p.global_position.y > top + 5.2 * 16.0:
			await tap("jump", 0.05)
		await wait(0.15)
		time += 0.2
	hold("move_right", false)
	await wait(0.5)
	print("SWIM crossing: from ", start_x / 16.0, " to ", p.global_position.x / 16.0, " goal ", goal_x / 16.0, " ok=", p.global_position.x >= goal_x, " on_floor=", p.is_on_floor(), " time=", time)
	await shot("w23_swim2")
	# 息が切れる
	await tele(left / 16.0 + 3.0, top / 16.0 + 4.0)
	p.breath = 0.3
	var h0: float = p.hp
	await wait(2.2)
	print("DROWN hp ", h0, " -> ", p.hp, " breath=", p.breath)
	await shot("w23_drown")
	Game.skills.append("mermaid_breath")
	p.breath = 5.0
	p.hp = p.max_hp if "max_hp" in p else 100.0
	h0 = p.hp
	await wait(2.0)
	print("MERMAID hp ", h0, " -> ", p.hp, " breath=", p.breath)
	# ---- 毒
	await load_world("w3_1_swamp")
	p = player()
	var po := find_node_named("Poison")
	await tele(po.position.x / 16.0 + 4.0, po.position.y / 16.0 - 1.0)
	h0 = p.hp
	await wait(2.5)
	print("POISON hp ", h0, " -> ", p.hp, " speed_mult=", p.speed_mult)
	await shot("w23_poison")
	Game.skills.append("poison_ward")
	h0 = p.hp
	await wait(2.0)
	print("POISON WARD hp ", h0, " -> ", p.hp)
	# ---- 大樹の加護（少しずつ回復）
	Game.skills.append("tree_blessing")
	await tele(20, 37)
	p.hp = 40.0
	await wait(3.0)
	print("TREE BLESSING hp 40 -> ", p.hp)
	# ---- 壁けり
	await load_world("w3_3_canopy")
	p = player()
	var hint_node: Node2D = null
	for l in get_tree().get_nodes_in_group("signs"):
		if l.text.begins_with("壁けり"):
			hint_node = l
			break
	var sx0: float = hint_node.get_meta("spot").x + 1.0
	var lfl: float = hint_node.get_meta("spot").y + 12.0
	print("kick shaft at x=", sx0, " lower floor row=", lfl)
	for with_skill in [false, true]:
		if with_skill:
			Game.skills.append("wall_kick")
		await tele(sx0 + 5.5, lfl - 6.2)
		await wait(0.4)
		var best := p.global_position.y
		var held := "move_left"
		hold(held, true)
		await tap("jump", 0.25)
		time = 0.0
		while time < 9.0:
			await wait(0.05)
			time += 0.05
			best = minf(best, p.global_position.y)
			if p.is_on_floor() and time > 0.6:
				if p.global_position.y < (lfl - 12.0) * 16.0:
					break
				await tap("jump", 0.2)
				continue
			var side: int = p._wall_side()
			if side != 0 and with_skill:
				await tap("jump", 0.05)
				hold(held, false)
				held = "move_right" if side < 0 else "move_left"
				hold(held, true)
			elif not with_skill and p.velocity.y > 0.0 and time > 0.3 and time < 0.5:
				await tap("jump", 0.1)       # 二段ジャンプ
		hold(held, false)
		print("WALL KICK skill=", with_skill, ": climbed ", lfl - 1.0 - best / 16.0, " tiles above the lower floor; now at ", p.global_position / 16.0, " on_floor=", p.is_on_floor())
		if with_skill:
			await shot("w23_kick")
	# ---- 受け流し
	Game.go_dev_room()
	await wait(1.2)
	p = player()
	await tele(70, 25.8)
	var kn: Node2D = load("res://scenes/enemies/w2_knight.tscn").instantiate()
	get_tree().current_scene.add_child(kn)
	kn.global_position = p.global_position + Vector2(30, 0)
	kn.set_physics_process(false)
	p.facing = 1
	await wait(0.3)
	h0 = p.hp
	var st0: float = p.stamina
	hold("guard", true)
	await wait(0.1)
	var blocked: bool = p.take_hit(30.0, kn.global_position.x)
	print("GUARD no skill: state=", p.state, " hp ", h0, " -> ", p.hp, " stamina ", st0, " -> ", p.stamina, " ret=", blocked)
	hold("guard", false)
	await wait(1.0)
	Game.skills.append("parry")
	st0 = p.stamina
	hold("guard", true)
	await wait(0.1)
	p.take_hit(30.0, kn.global_position.x)
	print("PARRY: hp ", h0, " -> ", p.hp, " stamina ", st0, " -> ", p.stamina, " knight state=", kn.get("state"))
	hold("guard", false)
	kn.queue_free()
	# ---- 新しい装備
	var before := [Game.max_mp(), Game.equip("breath"), Game.equip("swim"), Game.equip("poison"), Game.attack_power()]
	for id in ["sea_trident", "toad_armor", "deep_helm", "seaweed_shoes", "pearl_ring"]:
		if not Game.owned.has(id):
			Game.owned.append(id)
		Game.equipped[Game.EQUIPMENT[id]["slot"]] = id
	print("EQUIP before ", before, " after ", [Game.max_mp(), Game.equip("breath"), Game.equip("swim"), Game.equip("poison"), Game.attack_power()], " equipped=", Game.equipped)
	if p.has_method("refresh_look"):
		p.refresh_look()
	await wait(0.3)
	await shot("w23_equip")
	Game.owned = Game.EQUIPMENT.keys()
	for m in Game.MATERIALS:
		Game.materials[m] = 9
	await press(KEY_I)
	await wait(0.5)
	await shot("w23_inv1")
	for k in 9:
		await press(KEY_DOWN)
	await wait(0.3)
	await shot("w23_inv2")
	print("W23A DONE")
	get_tree().quit()


## 新しいボス12体：技を1つずつ出させて、当たるか・終わるかを見る。「w23b 0 6」で前半だけ
func w23b() -> void:
	var args := OS.get_cmdline_user_args()
	var from := int(args[1]) if args.size() > 1 else 0
	var to := int(args[2]) if args.size() > 2 else 12
	var ids := ["ghost_captain", "great_octopus", "mermaid_witch", "sea_idol", "lantern_fish", "sea_king", "swamp_toad", "root_worm", "forest_witch", "hollow_knight", "spore_queen", "heart_of_tree"]
	for n in range(from, to):
		Game.new_game()
		Game.seen_intro = []
		Game.skills = ["double_jump", "plunge", "air_dash"]
		await load_world(W_FILES[n])
		var p := player()
		var b := get_tree().get_first_node_in_group("boss") as Boss
		var gate := get_tree().get_first_node_in_group("boss_gates") as Node2D
		await tele(gate.global_position.x / 16.0 + 6.0, gate.global_position.y / 16.0 - 0.3)
		gate.interact(p)
		await wait(2.2)
		var line := "BOSS %s %s hp=%.0f moves=%s:" % [W_FILES[n], b.display_name, b.max_hp, str(b.moves)]
		var k := 0
		for m in b.moves:
			p.hp = 1000.0
			p.global_position = b.global_position + Vector2(-70, 0)
			b.state = Enemy.State.RECOVER
			b._start_move(m)
			var time := 0.0
			var shot_done := false
			while time < 9.0 and b._move != "":
				await wait(0.25)
				time += 0.25
				if b.state != Enemy.State.RECOVER and b.state != Enemy.State.DEAD:
					b.state = Enemy.State.RECOVER       # 技の途中でふつうの攻撃に移らないように
				if time >= 1.5 and not shot_done:
					shot_done = true
					await shot("w23b_%02d_%s" % [n, m])
			var stuck: bool = b._move != ""
			await wait(2.0)       # あとから届く弾・とげも数える
			line += "  %s: %.1fs, damage %.0f%s" % [m, time, 1000.0 - p.hp, " ★終わらない" if stuck else ""]
			k += 1
		print(line)
		# 倒す
		p._invincible = 9999.0
		var time2 := 0.0
		while is_instance_valid(b) and b.state != Enemy.State.DEAD and time2 < 60.0:
			if b.magic_only and time2 > 20.0:
				print("  ★まもりが 20秒たっても消えない")
				b.magic_only = false
			b.take_hit(b.max_hp * 0.08, p.global_position.x, 0.5, 0.0)
			await wait(0.5)
			time2 += 0.5
		await wait(5.0)
		print("  dead=", Game.defeated_bosses.has(ids[n]), " skills=", Game.skills.slice(3), " magic_only_after=", b.get("magic_only") if is_instance_valid(b) else "-")
		get_tree().paused = false
	print("W23B DONE")
	get_tree().quit()


## 見た目：12ステージの景色と、新しい敵25体のならび
func w23c() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.dev_invincible = true
	Game.skills = ["double_jump", "plunge", "air_dash"]
	for f in ([] if OS.get_cmdline_user_args().has("lineup") else W_FILES):
		await load_world(f)
		var p := player()
		print(f, ": pos=", p.global_position / 16.0, " floor=", p.is_on_floor(), " back door=", find_node_named("Passage") != null)
		await shot("w23c_%s_a" % f)
		var spot: Node2D = find_node_named("DeepWater")
		if spot == null:
			spot = find_node_named("Poison")
		if spot:
			await tele(spot.position.x / 16.0 - 3.0, spot.position.y / 16.0 - 1.0)
			await wait(0.5)
			await shot("w23c_%s_b" % f)
	Game.go_dev_room()
	await wait(1.2)
	var names := ["w2_crab", "w2_pirate", "w2_jelly", "w2_eel", "w2_fishman", "w2_mermaid", "w2_clam", "w2_shark", "w2_deepfish", "w2_knight", "w2_serpent", "w2_golem", "w2_wisp",
		"w3_toad", "w3_snake", "w3_shroom", "w3_beetle", "w3_flower", "w3_witch", "w3_wasp", "w3_thorn", "w3_mist", "w3_treant", "w3_guard", "w3_moth"]
	var page := 0
	while page * 9 < names.size():
		for e in get_tree().get_nodes_in_group("enemies"):
			e.queue_free()
		await tele(60, 25.8)
		var k := 0
		for nm in names.slice(page * 9, page * 9 + 9):
			var e: Node2D = load("res://scenes/enemies/%s.tscn" % nm).instantiate()
			get_tree().current_scene.add_child(e)
			e.global_position = Vector2(60 * 16 - 200 + k * 50, 26 * 16 - (30 if e.get("flying") else 0))
			e.set_physics_process(false)
			k += 1
		await wait(0.6)
		await shot("w23c_lineup%d" % page)
		page += 1
	var bosses := ["boss_w2_captain", "boss_w2_octopus", "boss_w2_witch", "boss_w2_idol", "boss_w2_lantern", "boss_w2_king",
		"boss_w3_toad", "boss_w3_worm", "boss_w3_witch", "boss_w3_knight", "boss_w3_queen", "boss_w3_heart"]
	for pg in 3:
		for e in get_tree().get_nodes_in_group("enemies"):
			e.queue_free()
		await tele(60, 25.8)
		for k in 4:
			var e: Node2D = load("res://scenes/enemies/%s.tscn" % bosses[pg * 4 + k]).instantiate()
			get_tree().current_scene.add_child(e)
			e.global_position = Vector2(60 * 16 - 180 + k * 110, 26 * 16)
			e.set_physics_process(false)
		await wait(0.6)
		await shot("w23c_bosses%d" % pg)
	print("W23C DONE")
	get_tree().quit()


## 毒と息切れを 敵のいない状態で測りなおす／持ち物の新しい装備のならび
func w23d() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.skills = ["double_jump", "plunge", "air_dash"]
	await load_world("w2_2_coral")
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var p := player()
	var dw := find_node_named("DeepWater")
	await tele(dw.position.x / 16.0 + 3.0, dw.position.y / 16.0 + 4.0)
	p.breath = 0.3
	var h0: float = p.hp
	await wait(2.2)
	print("DROWN (no enemies) hp ", h0, " -> ", p.hp)
	Game.skills.append("mermaid_breath")
	h0 = p.hp
	await wait(2.0)
	print("MERMAID (no enemies) hp ", h0, " -> ", p.hp)
	await load_world("w3_4_hollow")
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	p = player()
	var mire: Node2D = null
	for n in get_tree().current_scene.find_children("Poison*", "", true, false):
		if n.get("damage") > 15.0:
			mire = n
	await tele(mire.position.x / 16.0 + 6.0, mire.position.y / 16.0 - 1.0)
	h0 = p.hp
	await wait(2.4)
	print("MIRE (no enemies) hp ", h0, " -> ", p.hp)
	await shot("w23d_mire")
	Game.skills.append("poison_ward")
	h0 = p.hp
	await wait(2.0)
	print("MIRE + WARD hp ", h0, " -> ", p.hp)
	Game.go_dev_room()
	await wait(1.2)
	Game.owned = Game.EQUIPMENT.keys()
	for m in Game.MATERIALS:
		Game.materials[m] = 9
	await press(KEY_I)
	await wait(0.4)
	for tab in 3:
		await press(KEY_W)
		await wait(0.3)
		for k in 14:
			await press(KEY_RIGHT, 0.05)
		await wait(0.3)
		await shot("w23d_inv%d" % tab)
	await press(KEY_W)
	await wait(0.3)
	await shot("w23d_inv_mats")
	print("W23D DONE")
	get_tree().quit()


## えらぶ輪（R＝魔法、T＝サブ武器）
func ring() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	await tele(60, 25.8)
	# 何も持っていないとき
	await tap("ring_spell", 0.05)
	await wait(0.2)
	await shot("ring_none")
	Game.dev_panel._all_tools()
	await wait(0.2)
	print("RING start: spell=", Game.current_spell(), " sub=", Game.sub_equipped, " known=", Game.known_spells())
	# 短く押す：次へ
	var s0 := Game.current_spell()
	await tap("ring_spell", 0.05)
	await wait(0.3)
	print("RING tap spell: ", s0, " -> ", Game.current_spell())
	var rg: ToolRing = (get_tree().current_scene as Level).hud.ring
	print("RING debug: size=", rg.size, " pop_t=", rg._pop_t, " pop_id=", rg._pop_id, " label vis=", rg._pop_label.visible, " pos=", rg._pop_label.position, " text=", rg._pop_label.text, " ring visible=", rg.is_visible_in_tree())
	await shot("ring_tap")
	var u0 := Game.sub_equipped
	await tap("ring_sub", 0.05)
	await wait(0.2)
	print("RING tap sub: ", u0, " -> ", Game.sub_equipped)
	# 長押し：輪
	s0 = Game.current_spell()
	var x0 := p.global_position.x
	hold("ring_spell", true)
	await wait(0.6)
	print("RING open: ring_open=", Game.ring_open, " time_scale=", Engine.time_scale)
	await shot("ring_spell1")
	await tap("move_right", 0.06)
	await wait(0.15)
	await tap("move_right", 0.06)
	await wait(0.4)
	await shot("ring_spell2")
	hold("ring_spell", false)
	await wait(0.3)
	print("RING release: ", s0, " -> ", Game.current_spell(), " ring_open=", Game.ring_open, " time_scale=", Engine.time_scale, " player moved=", absf(p.global_position.x - x0) > 2.0)
	await shot("ring_after")
	u0 = Game.sub_equipped
	hold("ring_sub", true)
	await wait(0.6)
	await tap("move_left", 0.06)
	await wait(0.4)
	await shot("ring_sub1")
	hold("ring_sub", false)
	await wait(0.3)
	print("RING sub release: ", u0, " -> ", Game.sub_equipped, " time_scale=", Engine.time_scale)
	# 輪の最中にメニューを開いても、時間が元にもどるか
	hold("ring_spell", true)
	await wait(0.5)
	Game.reload_level()
	hold("ring_spell", false)
	await wait(1.2)
	print("RING after reload: ring_open=", Game.ring_open, " time_scale=", Engine.time_scale)
	await tap("move_right", 0.5)
	print("RING player can move: ", player().global_position.x)
	print("RING DONE")
	get_tree().quit()


## 錬成メニュー（タブ）、錬成素材、強い装備の値段
func forge() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	# 中身のチェック：素材の名前・星・アイコンがそろっているか
	var bad := []
	for id in Game.REFINED:
		if not Game.MATERIALS.has(id) or not Game.RARITY.has(id) or not ResourceLoader.exists("res://assets/icons/%s.png" % id):
			bad.append(id)
		for m in Game.REFINED[id]["mats"]:
			if not Game.MATERIALS.has(m):
				bad.append(id + ":" + m)
	var need := {}
	for id in Game.EQUIPMENT:
		var it: Dictionary = Game.EQUIPMENT[id]
		if not ResourceLoader.exists("res://assets/icons/%s.png" % id) or String(it["name"]).length() > 8 or it["mats"].size() > 5:
			bad.append(id)
		for m in it["mats"]:
			if not Game.MATERIALS.has(m):
				bad.append(id + ":" + m)
			need[m] = int(need.get(m, 0)) + int(it["mats"][m])
	print("equipment=", Game.EQUIPMENT.size(), " refined=", Game.REFINED.size(), " materials=", Game.MATERIALS.size(), " bad=", bad)
	print("need for everything: seaheart=", need.get("seaheart", 0), " heartstone=", need.get("heartstone", 0), " raw seaking=", need.get("seaking", 0), " raw heartwood=", need.get("heartwood", 0))
	if "inv" in OS.get_cmdline_user_args():
		for m in Game.MATERIALS:
			Game.materials[m] = 3
		# 持ち物の素材タブに錬成素材が出るか
		await tap("inventory")
		await wait(0.3)
		var inv: Node = get_tree().get_first_node_in_group("inventory_menu")
		for k in 4:
			inv.switch_tab(1)
		for k in 7:
			await tap("ui_down", 0.03)
		await wait(0.1)
		await shot("f_inv_mat")
		await tap("inventory")
		await wait(0.3)
		await tap("pause")
		await wait(0.3)
		await shot("f_pause")
		get_tree().quit()
		return
	var menu := CanvasLayer.new()
	menu.set_script(load("res://scripts/ui/smith_menu.gd"))
	get_tree().current_scene.add_child(menu)
	await wait(0.3)
	for t in 8:
		if t in [0, 6, 7]:
			await shot("f_tab%d" % t)
		await press(KEY_W)
	print("tab after 8 x W: ", menu._tab, " paused=", get_tree().paused)
	# 素材だけたくさん持たせる（錬成素材は 0）
	Game.gold = 99999
	Game.souls = 99999
	for m in Game.MATERIALS:
		Game.materials[m] = 0 if Game.REFINED.has(m) else 99
	Game.dev_panel._all_tools()
	Game.dev_all_worlds = true         # 第3ワールドの武器も作れるように
	menu._index = menu._ids.find("heartwood_sword")      # いちばん高い武器
	menu._refresh()
	await wait(0.2)
	var top_id: String = menu._ids[menu._index]
	await shot("f_weapon_top")
	await tap("interact")
	print("top weapon=", top_id, " crafted without refined: ", Game.owned.has(top_id))
	if menu._hammer != null:
		menu._hammer_done(0)
	await press(KEY_Q)                 # Q で 素材タブへ
	print("tab after left: ", menu.TABS[menu._tab][0])
	await tap("interact")              # かたい骨材を1つ
	print("hardbone=", Game.material_count("hardbone"), " bone=", Game.material_count("bone"), " fang=", Game.material_count("fang"), " gold=", Game.gold)
	await wait(0.1)
	await shot("f_refine1")
	for k in 19:
		await tap("ui_down", 0.03)
	await shot("f_refine_last")
	await tap("interact")              # 大樹の心臓石（材料の錬成素材が無いので作れない）
	print("heartstone without parts: ", Game.material_count("heartstone"))
	_make("heartstone")                # 材料の錬成素材から順に作る
	_make("beetlesteel")
	_make("beetlesteel")
	for n in 3:
		_make("alloy")
	print("refined now: ", Game.material_count("heartstone"), " ", Game.material_count("dragoncore"), " ", Game.material_count("alloy"), " ", Game.material_count("beetlesteel"))
	await tap("ui_right")              # 右キーで 武器タブへ戻る
	await tap("interact")
	await wait(0.2)
	print("top weapon crafted: ", Game.owned.has(top_id), " equipped=", Game.equipped.get("weapon", ""))
	await shot("f_weapon_made")
	for k in 6:
		await press(KEY_W)
	await tap("ui_down")
	await wait(0.1)
	await shot("f_sub")
	await press(KEY_Q)
	for k in 30:                       # アクセサリーを下まで（スクロール）
		await tap("ui_down", 0.02)
	await shot("f_acc_scroll")
	await tap("roll")
	await wait(0.3)
	print("closed paused=", get_tree().paused, " menu alive=", is_instance_valid(menu))
	print("FORGE DONE")
	get_tree().quit()


## 錬成素材を1つ作る。材料に錬成素材が要るときは、先にそれを作る
func _make(id: String) -> void:
	for m in Game.REFINED[id]["mats"]:
		while Game.REFINED.has(m) and Game.material_count(m) < int(Game.REFINED[id]["mats"][m]):
			_make(m)
	if not Game.refine(id):
		print("could not refine ", id)


## うすい足場の上で ↓ を長押しすると下へ降りる
func dropdown() -> void:
	await load_stage(1, 6)
	var p := player()
	p._invincible = 9999.0
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var layer: TileMapLayer = null
	for n in get_tree().current_scene.find_children("*", "TileMapLayer", true, false):
		if (n as TileMapLayer).tile_set.get_physics_layers_count() >= 2 and layer == null:
			for c in (n as TileMapLayer).get_used_cells():
				var td := (n as TileMapLayer).get_cell_tile_data(c)
				if td.get_collision_polygons_count(1) > 0:
					layer = n
					break
	# うすい足場で、下が3マス以上あいている場所をさがす
	var cell := Vector2i(-1, -1)
	for c in layer.get_used_cells():
		var td := layer.get_cell_tile_data(c)
		if td.get_collision_polygons_count(1) > 0 and layer.get_cell_source_id(c + Vector2i(0, 1)) == -1 and layer.get_cell_source_id(c + Vector2i(0, 2)) == -1 and layer.get_cell_source_id(c + Vector2i(0, 3)) == -1 and layer.get_cell_source_id(c + Vector2i(0, -1)) == -1 and layer.get_cell_source_id(c + Vector2i(0, -2)) == -1:
			cell = c
			break
	print("thin platform at ", cell)
	p.global_position = layer.to_global(layer.map_to_local(cell)) + Vector2(0, -9)
	p.velocity = Vector2.ZERO
	await wait(0.5)
	var y0 := p.global_position.y
	print("on platform: floor=", p.is_on_floor(), " y=", y0)
	await tap("ui_down", 0.08)            # 短く押しただけでは降りない
	await wait(0.3)
	print("short tap: moved ", p.global_position.y - y0, " floor=", p.is_on_floor())
	hold("ui_down", true)
	await wait(0.25)
	await shot("drop_during")
	await wait(0.4)
	hold("ui_down", false)
	await wait(0.6)
	print("long press: moved ", p.global_position.y - y0, " mask4=", p.get_collision_mask_value(4), " floor=", p.is_on_floor())
	# 石の床の上では何も起きない
	await wait(1.0)
	var y1 := p.global_position.y
	var on_floor := p.is_on_floor()
	hold("ui_down", true)
	await wait(0.8)
	hold("ui_down", false)
	print("on stone (floor=", on_floor, "): moved ", p.global_position.y - y1, " mask4=", p.get_collision_mask_value(4))
	# 下からはまた乗れる（ジャンプで足場の上にもどる）
	p.global_position = layer.to_global(layer.map_to_local(cell)) + Vector2(0, 30)
	p.velocity = Vector2(0, -330)
	await wait(0.9)
	print("jump back up: on platform=", absf(p.global_position.y - y0) < 2.0, " floor=", p.is_on_floor())
	# 動く足場
	var mp: Node2D = load("res://scenes/props/moving_platform.tscn").instantiate()
	mp.set("move", Vector2.ZERO)
	mp.position = layer.to_global(layer.map_to_local(cell)) + Vector2(0, -40)
	get_tree().current_scene.add_child(mp)
	await wait(0.1)
	p.global_position = mp.global_position + Vector2(0, -4)
	p.velocity = Vector2.ZERO
	await wait(0.5)
	var y2 := p.global_position.y
	print("on moving platform: floor=", p.is_on_floor())
	hold("ui_down", true)
	await wait(0.6)
	hold("ui_down", false)
	await wait(0.3)
	print("moving platform: moved ", p.global_position.y - y2, " (thin platform is 32 below) exceptions=", p.get_collision_exceptions().size())
	# 一時停止の説明
	await tap("pause")
	await wait(0.3)
	await shot("drop_help")
	print("DROP DONE")
	get_tree().quit()


## 持ち物メニューの武器タブ（ふりの速さと個性の表示）
func invw() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	Game.owned = ["venom_dagger", "anchor_blade", "thorn_rapier", "bone_sword", "steel_armor"]
	Game.equipped = {"weapon": "bone_sword"}
	await tap("inventory")
	await wait(0.3)
	var inv: Node = get_tree().get_first_node_in_group("inventory_menu")
	inv.switch_tab(1)
	await wait(0.1)
	await shot("invw_1")
	await tap("ui_right")
	await tap("ui_right")
	await wait(0.1)
	await shot("invw_2")
	inv.switch_tab(1)
	await wait(0.1)
	await shot("invw_armor")
	print("INVW DONE")
	get_tree().quit()


## ステージの曲と、ボスごとの戦いの曲が鳴るか
func music() -> void:
	Game.new_game()
	var missing := []
	for id in Level.BOSS_MUSIC:
		if not ResourceLoader.exists("res://assets/audio/%s.ogg" % Level.BOSS_MUSIC[id]):
			missing.append(id)
	print("boss tracks missing: ", missing)
	for file in ["stage1_forest", "w2_1_beach", "w2_4_temple", "w3_4_hollow", "w3_6_crown"]:
		Game.seen_intro = ["forest", "castle", "dungeon", "cathedral", "forge", "tomb"]
		Game.level_path = "res://scenes/levels/%s.tscn" % file
		get_tree().change_scene_to_file(Game.level_path)
		await wait(1.0)
		var lv := get_tree().current_scene as Level
		var stage_track: String = Game._music_name
		var playing: bool = Game._music.playing
		var boss := get_tree().get_first_node_in_group("boss") as Boss
		var c := boss.global_position
		lv.start_boss_fight(Rect2(c - Vector2(200, 120), Vector2(400, 200)))
		await wait(0.3)
		print(file, ": stage=", stage_track, " playing=", playing, " | boss ", boss.boss_id, "=", Game._music_name, " playing=", Game._music.playing, " len=", snappedf(Game._music.stream.get_length(), 0.1))
	print("MUSIC DONE")
	get_tree().quit()


## 戦いの手ごたえ：見切り（ぎりぎりの回避）と反撃、スタミナ、敵の攻撃の重さ
func feel() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	await tele(60, 25.8)
	# 敵の攻撃の重さ
	p.take_hit(16.0, p.global_position.x + 30.0)
	print("hit 16 -> hp ", p.hp, " (x", Game.ENEMY_DAMAGE, ")")
	await wait(1.2)
	p.hp = Game.max_hp()
	# スタミナ：3連撃
	for k in 3:
		await tap("attack", 0.05)
		await wait(0.3)
	print("stamina after 3 hits combo: ", snappedf(p.stamina, 0.1))
	await wait(2.5)
	# ふつうの一撃
	var e: Enemy = load("res://scenes/enemies/heavy_knight.tscn").instantiate()
	get_tree().current_scene.add_child(e)
	e.global_position = p.global_position + Vector2(30, 0)
	e.set_physics_process(false)
	await wait(0.2)
	var hp0 := e.hp
	await tap("attack", 0.05)
	await wait(0.5)
	print("normal hit dealt ", snappedf(hp0 - e.hp, 0.1), " state=", e.state)
	await wait(1.5)
	# 見切り：回避の無敵中に攻撃を受ける
	p.stamina = 50.0
	hold("move_left", true)
	await tap("roll", 0.05)
	hold("move_left", false)
	await wait(0.1)
	var got: bool = p.take_hit(30.0, p.global_position.x + 20.0)
	print("dodged: hit=", got, " counter_t=", snappedf(p._counter_t, 0.01), " stamina=", snappedf(p.stamina, 0.1), " hp=", p.hp)
	await wait(0.25)
	await shot("feel_dodge")
	await wait(0.3)
	e.global_position = p.global_position + Vector2(30, 0)
	e.hp = e.max_hp
	hp0 = e.hp
	hold("move_right", true)
	await wait(0.05)
	hold("move_right", false)
	await tap("attack", 0.05)
	await wait(0.22)
	await shot("feel_counter")
	await wait(0.3)
	print("counter hit dealt ", snappedf(hp0 - e.hp, 0.1), " state=", e.state, " (HURT=", Enemy.State.HURT, ") counter_t=", p._counter_t)
	# 時間切れ
	p._counter_t = 0.2
	await wait(0.5)
	print("window over: ", p._counter_t <= 0.0)
	print("FEEL DONE")
	get_tree().quit()


## 森の地下道の「血ぬれの怨骨」を見に行く
func fiend() -> void:
	await load_stage(0, 0)
	var p := player()
	var f: Node2D = get_tree().current_scene.find_child("SkeletonFiend", true, false)
	print("fiend in forest: ", f != null, " hp=", f.get("hp") if f else 0, " elite=", f.get("elite") if f else "")
	if f:
		p.global_position = f.global_position + Vector2(-90, -8)
		p.camera.reset_smoothing()
		p.hp = 9999.0
		await wait(1.0)
		await shot("fiend_1")
		await wait(2.5)
		await shot("fiend_2")
	print("FIEND DONE")
	get_tree().quit()


## 作り直した第1ステージ：橋の谷、待ちぶせ、近道のたて穴
func forest2() -> void:
	await load_stage(0, 0)
	var p := player()
	p._invincible = 9999.0
	print("forest enemies: ", get_tree().get_nodes_in_group("enemies").size())
	var hidden := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.visible:
			hidden += 1
	print("hidden (ambush): ", hidden)
	for s in [["f2_start", 26, 39.9], ["f2_wolf", 52, 39.9], ["f2_bridge", 76, 39.9], ["f2_ravine", 82, 48.9], ["f2_fork", 124, 37.9]]:
		await tele(s[1], s[2])
		await wait(1.0)
		await shot(s[0])
	# 橋を止まらずに歩いてわたる
	await tele(72, 39.9)
	hold("move_right", true)
	await wait(3.2)
	hold("move_right", false)
	print("bridge walk: cell=", (p.global_position / 16.0).round(), " (x が 90 以上・y が 40 なら わたれた)")
	# 橋の上で止まると落ちる
	await tele(76, 39.9)
	await wait(1.5)
	print("bridge stand: cell=", (p.global_position / 16.0).round(), " (y が 49 なら谷底)")
	# 墓地の待ちぶせ
	await tele(247, 39.9)
	await wait(0.5)
	await shot("f2_grave_before")
	hold("move_right", true)
	await wait(0.9)
	hold("move_right", false)
	await wait(0.25)
	await shot("f2_grave_rise")
	await wait(1.2)
	await shot("f2_grave_after")
	var shown := 0
	for e in get_tree().get_nodes_in_group("ambush_forest_1"):
		if e.visible and e.process_mode != Node.PROCESS_MODE_DISABLED:
			shown += 1
	print("grave ambush awake: ", shown, " / 3")
	# 近道のたて穴：ふたの上で ↓ 長押し
	await tele(197.5, 39.9)
	await wait(0.3)
	await shot("f2_shaft_top")
	for k in 6:
		hold("ui_down", true)
		await wait(0.35)
		hold("ui_down", false)
		await wait(0.7)
	print("shaft: cell=", (p.global_position / 16.0).round(), " (y が 55 なら底)")
	hold("move_right", true)
	await wait(0.8)
	hold("move_right", false)
	await shot("f2_gate_closed")
	print("gate blocks from west: x=", snappedf(p.global_position.x / 16.0, 0.1))
	await tele(202.6, 54.9)
	await wait(0.4)
	await tap("interact")
	await wait(0.6)
	hold("move_left", true)
	await wait(1.2)
	hold("move_left", false)
	await shot("f2_gate_open")
	print("after opening, walked west to x=", snappedf(p.global_position.x / 16.0, 0.1), " (198 より小さければ通れた)")
	# 狼の群れ
	await tele(333, 35.9)
	await wait(0.4)
	hold("move_right", true)
	await wait(0.8)
	hold("move_right", false)
	await wait(0.9)
	await shot("f2_wolves")
	for s in [["f2_orc", 360, 35.9], ["f2_nest", 380, 32.9], ["f2_troll", 404, 32.9], ["f2_last", 440, 34.9]]:
		await tele(s[1], s[2])
		await wait(1.0)
		await shot(s[0])
	print("FOREST2 DONE")
	get_tree().quit()


## 描き直した主人公：動きごとの絵、装備を変えた絵、持ち物メニューの絵
func hero() -> void:
	await load_stage(0, 0)
	var p := player()
	p._invincible = 9999.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.x < 60 * 16:
			e.queue_free()
	await tele(20, 39.9)
	await wait(0.4)
	await shot("hero_idle")
	hold("move_right", true)
	await wait(0.45)
	await shot("hero_run")
	hold("move_right", false)
	await wait(0.3)
	await tap("attack")
	await wait(0.17)
	await shot("hero_attack")
	await wait(0.6)
	await tap("heavy")
	await wait(0.4)
	await shot("hero_heavy")
	await wait(0.7)
	hold("guard", true)
	await wait(0.3)
	await shot("hero_guard")
	hold("guard", false)
	await tap("roll")
	await wait(0.18)
	await shot("hero_roll")
	await wait(0.6)
	await tap("jump")
	await wait(0.25)
	await shot("hero_jump")
	await wait(0.8)
	Game.owned = Game.EQUIPMENT.keys()
	var sets := [{"weapon": "fang_dagger", "armor": "leather_armor", "helmet": "hide_hood", "shield": "hide_shield", "shoes": "wolf_shoes", "accessory": "ash_cape"},
		{"weapon": "ember_sword", "armor": "magic_robe", "helmet": "spirit_mask", "shield": "iron_shield", "shoes": "ember_boots", "accessory": "silk_cape"},
		{"weapon": "dragon_sword", "armor": "dragon_armor", "helmet": "dragon_helm", "shield": "dragon_shield", "shoes": "dragon_boots", "accessory": "dragon_charm"},
		{"weapon": "anchor_blade", "armor": "steel_armor", "helmet": "steel_helm", "shield": "steel_shield"}]
	for i in sets.size():
		Game.equipped = sets[i]
		Game.equipment_changed.emit()
		print("set ", i, " swaps=", Game.look_colors()[0].size())
		await wait(0.3)
		await shot("hero_set%d" % i)
		await tap("attack")
		await wait(0.17)
		await shot("hero_set%d_atk" % i)
		await wait(0.6)
	# サブ武器：かまえる・投げる
	Game.subs = {"bow": 1, "knife": 1}
	for id in ["bow", "knife"]:
		Game.sub_equipped = id
		await tap("sub")
		await wait(0.14)
		await shot("hero_sub_" + id)
		print("sub ", id, " anim=", p.sprite.animation)
		await wait(0.8)
	await tap("inventory")
	await wait(0.4)
	await shot("hero_menu")
	print("HERO DONE")
	get_tree().quit()


## 錬成所の「サブ武器」タブ：手に入れた物だけ出るか（持っていない物は見せない）
func smith_sub() -> void:
	Game.new_game()
	Game.gold = 99999
	Game.go_dev_room()
	await wait(1.0)
	var SmithMenu: GDScript = load("res://scripts/ui/smith_menu.gd")
	var tab := 0
	SmithMenu.no_tour = true
	for i in SmithMenu.TABS.size():
		if SmithMenu.TABS[i][1] == "sub":
			tab = i
	for step in 2:
		Game.subs = {} if step == 0 else {"knife": 2, "bow": 1}
		var menu := CanvasLayer.new()
		menu.set_script(SmithMenu)
		SmithMenu.last_tab = tab
		get_tree().current_scene.add_child(menu)
		await wait(0.2)
		print("smith_sub step=", step, " ids=", menu._ids, " state=", menu._state.text, " name=", menu._name.text)
		# 何もないタブで 上下・決定 を押しても止まらないこと
		for a in ["ui_down", "ui_up", "attack"]:
			var e := InputEventAction.new()
			e.action = a
			e.pressed = true
			menu._input(e)
		await shot("smith_sub%d" % step)
		# タブを一周しても止まらないこと
		for k in SmithMenu.TABS.size():
			menu._set_tab(menu._tab + 1)
		print("  after tabs: tab=", menu._tab, " ids=", menu._ids.size())
		menu.queue_free()
		get_tree().paused = false
		await wait(0.2)
	get_tree().quit()


## 属性の相性（scripts/core/elements.gd）：表のまちがい、全部の敵で倍率がかかるか、魔法と剣で本当に効き方が変わるか
func elements() -> void:
	var ng := []
	# 1. 表のまちがい
	var files := []
	for f in DirAccess.get_files_at("res://scenes/enemies"):
		if f.ends_with(".tscn"):
			files.append(f.get_basename())
	for k in Elements.FOES:
		if k not in files:
			ng.append("表にあるが敵がいない: " + k)
		var foe: Dictionary = Elements.FOES[k]
		for el in foe.get("weak", []) + foe.get("resist", []):
			if not Elements.NAMES.has(el):
				ng.append("%s: 知らない属性 %s" % [k, el])
		for el in foe.get("weak", []):
			if el in foe.get("resist", []):
				ng.append("%s: %s が弱点と効かないの両方にある" % [k, el])
	for f in files:
		if not Elements.FOES.has(f):
			ng.append("表に無い敵: " + f)
	for id in Elements.SPELLS:
		if not Game.SPELLS.has(id):
			ng.append("知らない魔法: " + id)
	for id in Elements.WEAPONS:
		if not Game.EQUIPMENT.has(id):
			ng.append("知らない剣: " + id)
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	var x0 := p.global_position
	# 2. 全部の敵：弱点と効かない属性で、ダメージの倍率が合っているか
	var checked := 0
	var skipped := []
	for f in files:
		var foe: Dictionary = Elements.FOES.get(f, {})
		var base := -1.0
		for el in [""] + foe.get("weak", []) + foe.get("resist", []):
			# 1回ごとに新しい敵で はかる（斬られると様子が変わる敵がいるため）
			var e := _element_dummy(f, x0 + Vector2(60, -1))
			await wait(0.05)
			var want := Elements.rate(e, el)
			var got := -1.0
			e.hp = 50000.0
			e._dodge_inv = 0.0
			Game.magic_hit = true
			Elements.now = el
			var ok: bool = e.take_hit(100.0, e.global_position.x - e.facing * 10.0, 0.0, 0.0)
			Elements.now = ""
			Game.magic_hit = false
			if ok and e.hp < 50000.0:
				got = (50000.0 - e.hp) / 100.0
			if el == "":
				base = got
			elif got < 0.0 or base <= 0.0:
				skipped.append("%s %s" % [f, el])
			elif absf(got / base - want) > 0.01:
				ng.append("%s %s: 倍率 %.2f（ほしい %.2f）" % [f, el, got / base, want])
			else:
				checked += 1
			e.queue_free()
			await wait(0.05)
	print("はかれない（戦いが始まるまで無敵のボスなど）: ", skipped.size(), " ", ", ".join(skipped))
	print("rates checked=", checked)
	# 3. 本物の攻撃：火竜に 火の玉・氷のやり・いなずま、火の剣と ふつうの剣
	Game.spells = Game.SPELLS.keys()
	var lines := []
	for foe_name in ["dragon", "spearman", "jailer"]:
		for id in ["fire_ball", "ice_spear", "thunder", "wind_blade", "sword", "ember_sword", "sea_trident"]:
			p.global_position = x0
			p.velocity = Vector2.ZERO
			p._set_facing(1)
			p._invincible = 99.0
			var e := _element_dummy(foe_name, x0 + Vector2(40, -1))
			await wait(0.1)
			e.hp = 50000.0
			if Game.SPELLS.has(id):
				Game.equipped = {}
				Spells.cast(p, id, p.base_damage * Game.damage_mult())
				await wait(0.42)
				if foe_name == "dragon" and id in ["fire_ball", "ice_spear"]:
					await shot("elements_" + id)       # 「効かない」「弱点！」の文字が出ているところ
				await wait(1.18)
			else:
				Game.equipped = {} if id == "sword" else {"weapon": id}
				Game.equipment_changed.emit()
				e.global_position = x0 + Vector2(26, -1)
				p.stamina = 60.0
				await tap("attack")
				await wait(0.8)
			var pops := 0
			for n in get_tree().current_scene.get_children():
				if n is Label and n.text in ["弱点！", "効かない"]:
					pops += 1
			lines.append("%s ← %s: %.1f%s" % [foe_name, id, 50000.0 - e.hp, "" if pops == 0 else "（文字あり）"])
			e.queue_free()
			await wait(0.9)
	for l in lines:
		print(l)
	print("elements NG=", ng.size())
	for l in ng:
		print("  NG ", l)
	get_tree().quit()


func _element_dummy(n: String, at: Vector2) -> Enemy:
	var e: Enemy = load("res://scenes/enemies/%s.tscn" % n).instantiate()
	e.max_hp = 100000.0
	e.attack_cooldown = 999.0
	get_tree().current_scene.add_child(e)
	e.global_position = at
	e.hp = 50000.0
	e.poise_max = 9999.0
	e.front_guard = 0.0
	e.counter = 0.0
	e.set_physics_process(false)
	if e is Boss:
		(e as Boss).active = true        # ボスは戦いが始まるまで無敵なので、始まったことにする
		e.state = Enemy.State.IDLE
	if "_hidden" in e:
		e.set("_hidden", false)          # 土の中の骸骨
	return e


## 王墓のヒント「水晶は F（光の刃）で うつ」が、青い門の後ろにかくれないか（写真で見る）
func tomb_hint() -> void:
	await load_stage(5, 0)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await tele(68, 70)
	await wait(5.0)             # 画面の大きい文字が消えるまで待つ
	await shot("tomb_hint")
	get_tree().quit()


## ダッシュ（シフト／C を押しながら移動）と、魔法のため（F 長押し）
func dash_charge() -> void:
	var ng := []
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	var x0 := p.global_position
	# 1. 歩く速さと、ダッシュの速さ・スタミナ
	hold("move_right", true)
	await wait(0.3)
	var a := p.global_position.x
	await wait(0.5)
	var walk := (p.global_position.x - a) / 0.5
	hold("dash", true)
	await wait(0.3)
	a = p.global_position.x
	var st := p.stamina
	await wait(0.5)
	var run := (p.global_position.x - a) / 0.5
	print("walk=", snappedf(walk, 0.1), " dash=", snappedf(run, 0.1), " stamina ", snappedf(st, 0.1), " -> ", snappedf(p.stamina, 0.1), " dashing=", p.dashing)
	if absf(run / walk - p.dash_speed) > 0.08 or p.stamina >= st - 5.0:
		ng.append("ダッシュの速さかスタミナ")
	await shot("dash")
	print("dash anim=", p.sprite.animation)
	# ダッシュからジャンプ：空中では ふつうの速さ
	await tap("jump")
	await wait(0.15)
	await shot("dash_jump")
	print("air speed=", snappedf(p.velocity.x, 0.1), " floor=", p.is_on_floor())
	if p.velocity.x > walk * 1.05:
		ng.append("ダッシュジャンプが速すぎる")
	await wait(0.8)
	# スタミナが無くなると止まる
	p.stamina = 3.0
	await wait(0.4)
	if p.dashing:
		ng.append("スタミナ0でも走っている")
	hold("dash", false)
	hold("move_right", false)
	await wait(0.4)
	# 2. 魔法のため
	p.global_position = x0
	Game.spells = ["fire_ball"]
	Game.spell_equipped = "fire_ball"
	for level in [1, 3, 5]:
		Game.spell_levels = {"fire_ball": level}
		for sec in [0.05, 1.0, 3.0]:
			Game.mp = Game.max_mp()
			p.global_position = x0
			p.velocity = Vector2.ZERO
			var seen := [0, Game.mp]          # [出た魔法の数, いちばん少なかったMP]
			var on_node := func(n: Node) -> void:
				if n is SpellFx and (n as SpellFx).spell == "fire_ball":
					seen[0] += 1
			get_tree().node_added.connect(on_node)
			hold("skill", true)
			var shown := 0
			var t0 := 0.0
			var f0 := Engine.get_physics_frames()
			while t0 < sec + 0.5:
				if t0 >= sec and Input.is_action_pressed("skill"):
					shown = p.tools.charge_stage() if p.tools.charging else 0
					if level == 5 and sec == 1.0:
						await shot("charge")
					hold("skill", false)
				await get_tree().physics_frame
				t0 = (Engine.get_physics_frames() - f0) / 60.0
				seen[1] = minf(seen[1], Game.mp)
			get_tree().node_added.disconnect(on_node)
			var used: float = Game.max_mp() - seen[1]
			var want := mini(level, 1 + int(sec / p.tools.charge_time()))
			var mp_want := p.tools.spell_mp("fire_ball", want if level > 1 else 1)
			print("Lv", level, " 押す ", sec, "秒: 段階=", shown, "（ほしい ", want if level > 1 else 0, "） MP=", snappedf(used, 0.1), "（ほしい ", mp_want, "） 魔法の数=", seen[0])
			if absf(used - mp_want) > 1.0 or seen[0] <= 0 or shown != (want if level > 1 else 0):
				ng.append("Lv%d %s秒" % [level, sec])
			await wait(1.6)
	# 回避で ためが消える（MPは へらない）
	Game.spell_levels = {"fire_ball": 5}
	Game.mp = Game.max_mp()
	p.stamina = 100.0
	hold("skill", true)
	await wait(0.6)
	await tap("roll")
	await wait(0.2)
	hold("skill", false)
	await wait(0.8)
	print("回避のあと charging=", p.tools.charging, " MP=", Game.mp)
	if p.tools.charging or Game.mp < Game.max_mp() - 0.01:
		ng.append("回避で ためが消えない")
	# ため中は ゆっくり歩く
	hold("skill", true)
	hold("move_right", true)
	await wait(0.5)
	print("ため中の速さ=", snappedf(p.velocity.x, 0.1))
	if p.velocity.x > walk * 0.6:
		ng.append("ため中が速い")
	hold("skill", false)
	hold("move_right", false)
	await wait(0.5)
	print("dash_charge NG=", ng)
	get_tree().quit()


func _count_fx() -> int:
	var n := 0
	for c in get_tree().current_scene.get_children():
		if c is SpellFx:
			n += 1
	return n


## 持ち物の画面：アクセサリーを3個まで付けられるとき（写真で見る）
func inv_acc() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.0)
	var ids := []
	for id in Game.EQUIPMENT:
		if Game.EQUIPMENT[id]["slot"] == "accessory" and ids.size() < 5:
			ids.append(id)
	Game.owned = ids.duplicate()
	Game.accessory_slots = 3
	Game.toggle_equip(ids[0])
	Game.toggle_equip(ids[1])
	await tap("inventory")
	await wait(0.3)
	var inv: Node = get_tree().get_first_node_in_group("inventory_menu")
	await shot("inv_acc_status")
	for k in 3:
		inv.switch_tab(1)
	await wait(0.1)
	await tap("ui_right", 0.03)
	await tap("ui_right", 0.03)
	await wait(0.1)
	print("inv_acc name=", inv._name.text, " head=", inv._head.text, " equipped=", Game.equipped)
	await shot("inv_acc_tab")
	await tap("interact")
	await wait(0.1)
	print("after equip: ", Game.equipped, " name=", inv._name.text)
	await tap("ui_right", 0.03)
	await tap("interact")
	await wait(0.1)
	print("4th: ", Game.equipped)
	get_tree().quit()


## セーブデータを3つ：作る・読む・消す、タイトルの画面（写真つき）
## 注意：このテストは user:// のセーブデータを全部消す
func saves() -> void:
	var ng := []
	for slot in range(1, Game.SAVE_SLOTS + 1):
		Game.delete_save(slot)
	# 1) 何も無いとき：はじめから と 操作方法 だけ
	Game.go_to_title()
	await wait(0.5)
	var title = get_tree().current_scene
	var ids := []
	for it in title._items:
		ids.append(it["id"])
	if ids != ["new", "setting", "help"]:
		ng.append("からのときのメニュー %s" % [ids])
	await shot("saves_empty")
	# 2) 前の形のデータ（場所や時刻が入っていない）は セーブ1 として読める
	var f := FileAccess.open("user://save.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"vitality": 2, "endurance": 1, "strength": 0, "level_path": "res://scenes/levels/w2_1_beach.tscn", "play_time": 754.0, "deaths": 4}))
	f.close()
	var info := Game.save_info(1)
	if info.get("place", "") != "第2ワールド" or info.get("level", 0) != 2 or Game.last_slot() != 1:
		ng.append("前の形のデータ %s" % [info])
	# 3) セーブ3 で始めて、かがり火まで進んだことにする
	Game.new_game(3)
	Game.reload_level()
	await wait(1.0)
	Game.vitality = 5
	Game.deaths = 7
	Game.play_time = 4000.0
	Game.save_game()
	info = Game.save_info(3)
	if Game.save_slot != 3 or not Game.has_save(3) or Game.has_save(2) or info.get("place", "") != "枯れ森と墓地" or info.get("level", 0) != 3:
		ng.append("セーブ3 %s" % [info])
	if Game.last_slot() != 3 or Game.empty_slot() != 2:
		ng.append("最後のデータ %d・あき %d" % [Game.last_slot(), Game.empty_slot()])
	# 4) 読みこむと、そのデータに切りかわる。もう片方は変わらない
	if not Game.load_game(1) or Game.vitality != 2 or Game.save_slot != 1 or Game.deaths != 4:
		ng.append("セーブ1 を読む %s %s %s" % [Game.vitality, Game.save_slot, Game.deaths])
	Game.save_game()                    # セーブ1 に書く（最後に遊んだのは 1 になる）
	if not Game.load_game(3) or Game.vitality != 5 or Game.deaths != 7 or Game.save_slot != 3:
		ng.append("セーブ3 を読む")
	if Game.load_game(2) or Game.last_slot() != 1:
		ng.append("からのセーブ2・最後のデータ %d" % Game.last_slot())
	# 5) タイトル：つづきから（セーブ1）→ セーブデータをえらぶ
	Game.go_to_title()
	await wait(0.5)
	title = get_tree().current_scene
	if title._items[0]["label"] != "つづきから（セーブ1）" or title._items[1]["id"] != "slots":
		ng.append("タイトルのメニュー %s" % [title._items])
	await shot("saves_title")
	await tap("menu_down")
	await wait(0.1)
	await tap("interact")
	await wait(0.2)
	if not title._slots.visible or title._slot != 1:
		ng.append("えらぶ画面が開かない")
	await shot("saves_list")
	# 6) セーブ3 を消す：S → やめる（D）→ S → E
	await tap("menu_up")
	await wait(0.1)
	await tap("heavy")
	await wait(0.1)
	await shot("saves_ask")
	await tap("roll")
	await wait(0.1)
	if title._asking or not Game.has_save(3) or not title._slots.visible:
		ng.append("やめる")
	await tap("heavy")
	await wait(0.1)
	await tap("attack")                 # A では消えない
	await wait(0.1)
	if not Game.has_save(3):
		ng.append("A で消えた")
	await tap("heavy")
	await wait(0.1)
	await tap("interact")
	await wait(0.1)
	if Game.has_save(3) or not Game.has_save(1):
		ng.append("けす")
	await tap("heavy")                  # からっぽでは 何も聞かない
	await wait(0.1)
	if title._asking:
		ng.append("からっぽで けすを聞いた")
	await shot("saves_deleted")
	# 7) からっぽの セーブ2 を選ぶと、そこで はじめから
	await tap("menu_up")
	await wait(0.1)
	await tap("interact")
	await wait(1.5)
	var p := player()
	if p == null or Game.save_slot != 2 or Game.level_path != Game.FIRST_LEVEL or Game.vitality != 0:
		ng.append("セーブ2 で はじめから slot=%d" % Game.save_slot)
	Game.save_game()
	if not Game.has_save(2) or Game.save_info(1).get("level", 0) != 2:
		ng.append("セーブ2 に書けない／セーブ1 が変わった")
	# 8) タイトルにもどって D でとじる → つづきは セーブ2
	Game.go_to_title()
	await wait(0.5)
	title = get_tree().current_scene
	if title._items[0]["label"] != "つづきから（セーブ2）":
		ng.append("つづきから %s" % title._items[0]["label"])
	await tap("interact")
	await wait(1.5)
	if player() == null or Game.save_slot != 2:
		ng.append("つづきから で始まらない")
	for slot in range(1, Game.SAVE_SLOTS + 1):
		Game.delete_save(slot)
	print("saves NG=", ng)
	get_tree().quit()


## かがり火の移動：一覧の表がステージと合っているか、メニューから飛べるか（写真つき）
func travel() -> void:
	var ng := []
	# 1) resources/travel.json が、いまのステージのファイルと合っているか（古ければ python3 tools/list_travel.py）
	var levels := Game.travel_levels()
	if levels.size() != 18:
		ng.append("ステージの数 %d" % levels.size())
	for lv in levels:
		var ids := []
		var state: SceneState = (load(lv["path"]) as PackedScene).get_state()
		for n in state.get_node_count():
			var inst := state.get_node_instance(n)
			if inst == null or not inst.resource_path.ends_with("/props/bonfire.tscn"):
				continue
			var id := "bonfire_1"
			for k in state.get_node_property_count(n):
				if state.get_node_property_name(n, k) == "bonfire_id":
					id = str(state.get_node_property_value(n, k))
			ids.append(id)
		var listed := []
		for b in lv["bonfires"]:
			listed.append(b["id"])
		ids.sort()
		listed.sort()
		if ids != listed or ids.is_empty():
			ng.append("表が古い %s" % lv["path"].get_file())
		if Game.stage_materials(lv).is_empty():
			ng.append("素材なし %s" % lv["name"])
	# 2) 最初は、入口のかがり火だけ
	Game.new_game()
	Game.seen_intro = ["forest"]
	Game.reload_level()
	await wait(1.5)
	var spots := Game.travel_spots()
	if spots[0].size() != 1 or spots[0][0]["label"] != "入口" or not spots[0][0]["here"] or not spots[1].is_empty():
		ng.append("最初の一覧 %s" % [spots[0]])
	if Game.travel_to("castle_gate"):
		ng.append("ともしていない所へ飛べた")
	# 3) いくつか ともしたことにして、かがり火のメニューから開く
	for id in ["forest_3", "forest_boss", "castle_1", "castle_2", "dungeon_2", "tomb_1", "w2_beach_0", "w2_town_1"]:
		Game.lit_bonfires.append(id)
	Game.materials = {"bone": 12, "fang": 3, "iron": 7}
	var p := player()
	p.state = Player.State.REST
	var hud: Hud = get_tree().current_scene.hud
	hud.open_rest_menu()
	await wait(0.2)
	await shot("travel_rest")
	await tap("ui_up")                       # 上：タブへ → 右：かがり火へ移動（中身がすぐ出る）
	await wait(0.08)
	if not hud._level.on_tabs:
		ng.append("上で タブへ行かない")
	await tap("ui_right")
	await wait(0.2)
	if LevelScreen.TABS[hud._level.tab]["id"] != "travel":
		ng.append("ページの位置 %d" % hud._level.tab)
	await tap("ui_down")
	await wait(0.3)
	var menu = get_tree().get_first_node_in_group("travel_menu")
	if menu == null or hud._level.on_tabs:
		ng.append("画面が開かない")
		print("travel NG=", ng)
		get_tree().quit()
		return
	await shot("travel_list")
	if menu._list().size() != 7 or menu._worlds != [0, 1] or menu._index != 0:
		ng.append("一覧 %d %s" % [menu._list().size(), menu._worlds])
	# いまいる所は選べない
	await tap("interact")
	await wait(0.2)
	if get_tree().get_first_node_in_group("travel_menu") == null:
		ng.append("いまいる所へ飛んだ")
	# ワールドを切りかえる
	await tap("move_right")
	await wait(0.15)
	if menu._list().size() != 2 or menu.stage_name() != "難破船の浜":
		ng.append("第2ワールド %s" % menu.stage_name())
	await shot("travel_world2")
	await tap("move_left")
	await wait(0.15)
	# D でとじる → 回避しない
	await tap("roll")
	await wait(0.3)
	p = player()
	if get_tree().paused or get_tree().get_first_node_in_group("travel_menu") != null or p.state == Player.State.ROLL:
		ng.append("とじる state=%d" % p.state)
	# 4) お城の2つ目へ飛ぶ（下へ4回：森3つ目・森ボスの先・お城の入口・お城2つ目）
	Game.flasks = 0
	Game.open_travel_menu()
	await wait(0.3)
	menu = get_tree().get_first_node_in_group("travel_menu")
	for i in 4:
		await tap("menu_down")
		await wait(0.08)
	await shot("travel_castle")
	if menu._list()[menu._index]["id"] != "castle_2":
		ng.append("えらんだ所 %s" % menu._list()[menu._index]["id"])
	await tap("interact")
	await wait(2.0)
	p = player()
	var fire: Node2D = null
	for b in get_tree().get_nodes_in_group("bonfires"):
		if b.bonfire_id == "castle_2":
			fire = b
	if Game.level_path != "res://scenes/levels/stage2_castle.tscn" or Game.checkpoint_id != "castle_2" or fire == null \
			or p == null or p.global_position.distance_to(fire.global_position) > 40.0:
		ng.append("お城へ飛べない %s cp=%s fire=%s p=%s" % [Game.level_path, Game.checkpoint_id, fire, p.global_position if p else null])
	if Game.flasks != Game.flasks_max or get_tree().get_nodes_in_group("enemies").is_empty() or get_tree().paused:
		ng.append("回復・敵の復活")
	await wait(3.5)
	await shot("travel_arrived")
	# 5) セーブに残る：読み直すと お城の2つ目から
	Game.load_game()
	if Game.level_path != "res://scenes/levels/stage2_castle.tscn" or Game.checkpoint_id != "castle_2":
		ng.append("セーブ")
	Game.delete_save(Game.save_slot)
	print("travel NG=", ng)
	get_tree().quit()


## 目安の強さ：敵とボスの強さが表（resources/power.json）どおりか、霧の門の前の表示（写真つき）
func power() -> void:
	var ng := []
	var table := Game.power()
	if table["stages"].size() != 18 or table["bosses"].size() != 18:
		ng.append("表の数 %d %d" % [table["stages"].size(), table["bosses"].size()])
	for path in ["res://scenes/levels/stage1_forest.tscn", "res://scenes/levels/stage6_tomb.tscn", "res://scenes/levels/w2_3_town.tscn"]:
		Game.new_game()
		Game.seen_intro = ["forest", "tomb", "w2_town"]
		Game.level_path = path
		Game.reload_level()
		await wait(1.5)
		var key: String = path.get_file().get_basename()
		var row: Dictionary = table["stages"][key]
		var boss := get_tree().get_first_node_in_group("boss") as Boss
		var want: Dictionary = table["bosses"][boss.boss_id]
		if not is_equal_approx(boss.max_hp, float(want["hp"])) or boss.hp != boss.max_hp:
			ng.append("%s ボスのHP %s（表 %s）" % [key, boss.max_hp, want["hp"]])
		# ふつうの敵：もとの HP × ステージの倍率
		var checked := 0
		for e in get_tree().get_nodes_in_group("enemies"):
			if e is Boss or not (e is Enemy) or e.scene_file_path == "":
				continue
			var name := str(e.scene_file_path).get_file().get_basename()
			var base: float = (load(e.scene_file_path) as PackedScene).instantiate().max_hp
			var hp: float = float(table["elites"][name]["hp"]) if table["elites"].has(name) else base * float(row["hp"])
			# 表より大きいのは、モンスター担当の「強い個体」（HP を自分で増やす敵）なので数えない
			if e.max_hp < hp - 0.6:
				ng.append("%s %s HP %s（表 %s）" % [key, name, e.max_hp, hp])
			elif absf(e.max_hp - hp) <= 0.6:
				checked += 1
		if checked < 10:
			ng.append("%s 敵が少ない %d" % [key, checked])
		# 受けるダメージ：ふつうはステージの倍率、ボスと戦っている間はボスの倍率
		if not is_equal_approx(Game.enemy_damage(), float(row["atk"])):
			ng.append("%s 攻撃の倍率 %s" % [key, Game.enemy_damage()])
		var p := player()
		var gate: Node2D = get_tree().get_first_node_in_group("boss_gates")
		var hud: Hud = get_tree().current_scene.hud
		await wait(0.5)
		if hud._goal_box.visible:
			ng.append("%s 門から遠いのに目安が出ている" % key)
		# 霧の門の前：目安が出る。最初の主人公は足りないので赤い字
		p.global_position = gate.global_position + Vector2(-30, 0)
		p.velocity = Vector2.ZERO
		await wait(0.6)
		var goal: Dictionary = row["goal"]
		if not hud._goal_box.visible or hud._goal_rows[0].text != "レベル　1／%d" % goal["level"]:
			ng.append("%s 目安の表示 %s" % [key, hud._goal_rows[0].text])
		await shot("power_" + key)
		# 目安どおりに育てると、白い字になる
		var points: int = (int(goal["level"]) - 1) * Game.LEVEL_STEP   # レベルは2回上げて1つ
		Game.strength = roundi(points * 0.4)
		Game.vitality = roundi(points * 0.4)
		Game.endurance = points - Game.strength - Game.vitality
		await wait(0.4)
		if hud._goal_rows[0].get_theme_color("font_color") != Hud.C_TEXT:
			ng.append("%s 足りているのに赤い" % key)
		if key == "stage6_tomb":
			await shot("power_tomb_level")
		boss.active = true
		if not is_equal_approx(Game.enemy_damage(), float(want["atk"])):
			ng.append("%s ボスの攻撃の倍率 %s" % [key, Game.enemy_damage()])
		await wait(0.4)
		if hud._goal_box.visible:
			ng.append("%s 戦いの間も目安が出ている" % key)
		boss.active = false
		if key == "w2_3_town":
			var elite: Node2D = null
			for e in get_tree().get_nodes_in_group("enemies"):
				if str(e.scene_file_path).ends_with("w2_den_boss.tscn"):
					elite = e
			if elite == null:
				ng.append("中ボスがいない")
			else:
				p.global_position = elite.global_position + Vector2(-60, 0)
				if not is_equal_approx(Game.enemy_damage(), float(table["elites"]["w2_den_boss"]["atk"])):
					ng.append("中ボスの攻撃の倍率 %s" % Game.enemy_damage())
	print("power NG=", ng)
	get_tree().quit()


## 画面の見た目（バー・回復びん・メニューの枠）の写真をとる
func skin() -> void:
	var ng := []
	await start_level()
	await wait(3.0)
	var p := player()
	var hud: Hud = get_tree().current_scene.hud
	Game.spells = ["fire_ball"]
	Game.spell_equipped = "fire_ball"
	Game.subs = {"bow": 1}
	Game.materials["arrow_bone"] = 30
	Game.sub_equipped = "bow"
	Game.souls = 1015
	Game.gold = 286
	Game.loot.emit("骨 ×2 を手に入れた")
	await wait(0.3)
	await shot("skin_hud")
	if not hud._toast_box.visible:
		ng.append("知らせの札が出ない")
	p.hp = 22
	p.stamina = 0.0
	Game.flasks = 0
	Game.vitality = 12
	await wait(0.2)
	await shot("skin_low")
	if hud._flask_icon.texture != UiSkin.tex("flask_empty"):
		ng.append("空のびんの絵にならない")
	p.hp = Game.max_hp()
	Game.flasks = 3
	p.state = Player.State.REST
	hud.open_rest_menu()
	await wait(0.2)
	await shot("skin_rest")
	for i in 4:
		await tap("menu_down")
		await wait(0.08)
	await shot("skin_rest2")
	if hud._level.index != 4:
		ng.append("えらぶ場所が動かない %d" % hud._level.index)
	hud._close_rest_menu()
	await wait(0.2)
	await tap("pause")
	await wait(0.3)
	await shot("skin_pause")
	await tap("pause")
	await wait(0.2)
	await tap("inventory")
	await wait(0.4)
	await shot("skin_inv")
	var inv = get_tree().get_first_node_in_group("inventory_menu")
	if inv == null:
		ng.append("持ち物が開かない")
	else:
		inv.queue_free()
		get_tree().paused = false
	await wait(0.2)
	Game.lit_bonfires.append("forest_3")
	Game.open_travel_menu()
	await wait(0.3)
	await shot("skin_travel")
	var tm = get_tree().get_first_node_in_group("travel_menu")
	if tm != null:
		tm.queue_free()
		get_tree().paused = false
	# ボスのHPと目安
	var boss := get_tree().get_first_node_in_group("boss") as Boss
	Game.dev_invincible = true
	var gate: Node2D = get_tree().get_first_node_in_group("boss_gates")
	if gate != null:
		p.global_position = gate.global_position + Vector2(-40, 0)
		p.camera.reset_smoothing()
		await wait(0.8)
		await shot("skin_goal")
	p.global_position = boss.global_position + Vector2(-120, 0)
	p.camera.reset_smoothing()
	boss.start_fight()
	hud.show_boss(boss)
	await wait(2.5)
	boss.hp = boss.max_hp * 0.6
	await wait(0.6)
	await shot("skin_boss")
	if not hud._boss_box.visible:
		ng.append("ボスのバーが出ない")
	# えらぶ輪・ワールドの地図・錬成所
	Game.dev_invincible = false
	hold("ring_spell", true)
	await wait(0.6)
	await shot("skin_ring")
	hold("ring_spell", false)
	await wait(0.3)
	Game.open_world_map()
	await wait(0.4)
	await shot("skin_map")
	var wm = get_tree().get_first_node_in_group("world_map")
	if wm != null:
		wm.queue_free()
		get_tree().paused = false
	await wait(0.2)
	var sm := CanvasLayer.new()
	sm.set_script(load("res://scripts/ui/smith_menu.gd"))
	get_tree().current_scene.add_child(sm)
	await wait(0.4)
	await shot("skin_smith")
	sm.queue_free()
	get_tree().paused = false
	Game.save_game()
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await wait(0.6)
	await shot("skin_title")
	await tap("menu_down")
	await tap("interact")
	await wait(0.3)
	await shot("skin_slots")
	print("skin NG=", ng)
	get_tree().quit()


## ジャンプの絵・二段ジャンプの演出・敵のHPバーの写真をとる
func still(n: String) -> void:
	get_tree().paused = true         # 写真の間は時間を止める（写真をとる数コマで動きが進まないように）
	await shot(n)
	get_tree().paused = false


## 回復びんの光：飲んでいる間・回復した瞬間・そのあと を写す
func heal_look() -> void:
	var ng := []
	await start_level()
	await wait(3.0)
	var p := player()
	p.global_position.x += 330.0     # 案内の文字が後ろに無い所で
	p.camera.reset_smoothing()
	await wait(0.5)
	Game.dev_invincible = true
	Game.flasks = 3
	p.hp = 20.0
	p.hp_changed.emit()
	await tap("heal", 0.02)
	await wait(0.3)
	var fx := 0
	for c in p.get_children():
		if c is HealGlow:
			fx += 1
	if fx != 1:
		ng.append("回復の光が %d 個" % fx)
	await still("heal_1_drink")
	await wait(0.22)
	await still("heal_2_burst")
	if p.hp <= 20.0:
		ng.append("回復していない hp=%s" % p.hp)
	await wait(0.12)
	await still("heal_3_rise")
	await wait(0.2)
	await still("heal_4_rise")
	await wait(0.3)
	await still("heal_5_fade")
	await wait(1.2)
	for c in p.get_children():
		if c is HealGlow:
			ng.append("回復の光が残っている")
	# 飲んでいる途中で別の動きに変わったら、光は消える
	p.hp = 20.0
	await tap("heal", 0.02)
	await wait(0.15)
	p._enter(Player.State.HURT)
	await wait(0.2)
	for c in p.get_children():
		if c is HealGlow:
			ng.append("止められたのに光が残っている")
	print("HEAL_LOOK NG=", ng)
	get_tree().quit()


func air() -> void:
	var ng := []
	await start_level()
	await wait(3.0)
	var p := player()
	p.global_position.x += 150.0     # 案内の文字が後ろに無い所で
	p.camera.reset_smoothing()
	await wait(0.5)
	Game.skills.append("double_jump")
	Game.dev_invincible = true
	var names := []
	await tap("jump", 0.02)
	await wait(0.05)
	names.append(p.sprite.animation)
	await still("air_1_takeoff")
	await wait(0.16)
	await still("air_2_rise")
	await wait(0.12)
	await still("air_3_top")
	await wait(0.1)
	await tap("jump", 0.02)          # てっぺんを過ぎた所で、二段ジャンプ
	await wait(0.03)
	names.append(p.sprite.animation)
	var bursts := 0
	for c in p.get_parent().get_children():
		if c is AirBurst:
			bursts += 1
	await still("air_4_kick")
	await wait(0.08)
	await still("air_5_burst")
	await wait(0.14)
	names.append(p.sprite.animation)
	await still("air_6_tuck")
	await wait(0.3)
	names.append(p.sprite.animation)
	await still("air_7_fall")
	await wait(0.22)
	await still("air_8_reach")
	print("anims ", names, " bursts ", bursts)
	if names != [&"jump", &"jump2", &"jump2", &"fall"]:
		ng.append("絵の順番 %s" % [names])
	if bursts != 1:
		ng.append("空気の輪 %d" % bursts)
	await wait(1.2)
	var left := 0
	for c in p.get_parent().get_children():
		if c is AirBurst:
			left += 1
	if left != 0:
		ng.append("輪が消えない")
	# 敵のHPバー
	var e: Enemy = load("res://scenes/enemies/soldier.tscn").instantiate()
	get_tree().current_scene.get_node("Enemies").add_child(e)
	e.global_position = p.global_position + Vector2(46, -4)
	await wait(0.5)
	e.take_hit(e.max_hp * 0.45, p.global_position.x, 0.0, 0.0)
	await wait(0.2)
	print("bar ", e.hp / e.max_hp, " lag ", e._bar_lag)
	if e._bar_lag <= e.hp / e.max_hp:
		ng.append("へった分が出ない")
	await still("air_9_bar")
	print("air NG=", ng)
	get_tree().quit()


## 盾を構えたまま歩く絵と、主人公の声のしくみ（音のファイルが無くても試せるよう、ほかの音を仮の声にする）
func voice() -> void:
	var ng := []
	if FileAccess.file_exists(Game.SETTINGS_PATH):
		DirAccess.remove_absolute(Game.SETTINGS_PATH)
	Game.hero_voice = "male"
	await start_level()
	await wait(3.0)
	var p := player()
	p.global_position.x += 150.0
	p.camera.reset_smoothing()
	Game.dev_invincible = true
	await wait(0.4)
	# 1) 盾を構えて前へ歩く → 後ろへ下がる → 止まる
	Input.action_press("guard")
	await wait(0.2)
	var x0 := p.global_position.x
	Input.action_press("move_right")
	await wait(0.5)
	var a1 := str(p.sprite.animation)
	var s1 := p.sprite.speed_scale
	await still("guard_walk_1")
	await wait(0.3)
	await still("guard_walk_2")
	var x1 := p.global_position.x
	Input.action_release("move_right")
	Input.action_press("move_left")
	await wait(0.6)
	var a2 := str(p.sprite.animation)
	var s2 := p.sprite.speed_scale
	var face := p.facing
	await still("guard_walk_back")
	Input.action_release("move_left")
	await wait(0.5)
	var a3 := str(p.sprite.animation)
	Input.action_release("guard")
	await wait(0.3)
	print("guard walk ", a1, " ", s1, " / ", a2, " ", s2, " / ", a3, " moved ", x1 - x0, " speed after ", p.sprite.speed_scale)
	if a1 != "guard_walk" or s1 <= 0.0 or x1 - x0 < 12.0:
		ng.append("構えて歩く %s %s %s" % [a1, s1, x1 - x0])
	if a2 != "guard_walk" or s2 >= 0.0 or face != 1:
		ng.append("構えて下がる %s %s" % [a2, s2])
	if a3 != "guard" or p.sprite.speed_scale != 1.0:
		ng.append("止まると構えの絵 %s %s" % [a3, p.sprite.speed_scale])
	# 2) 声：音のファイルが無い間は鳴らない
	if not ResourceLoader.exists("res://assets/audio/hero_male_attack1.wav") and Game.voice("attack", true):
		ng.append("ファイルが無いのに鳴った")
	# 仮の声を入れる（男性だけ）
	var fake: AudioStream = load("res://assets/audio/heal.wav")
	for kind in Game.VOICE_COUNT:
		for n in range(1, int(Game.VOICE_COUNT[kind]) + 1):
			Game._sfx_cache["hero_male_%s%d" % [kind, n]] = fake
			if not Game._sfx_cache.has("hero_female_%s%d" % [kind, n]):
				Game._sfx_cache["hero_female_%s%d" % [kind, n]] = null
	Game._voice_player.stop()
	if not Game.voice("heavy") or not Game._voice_player.playing:
		ng.append("強攻撃の声が出ない")
	if Game.voice("attack", true):
		ng.append("前の声の途中なのに重ねた")
	if not Game.voice("hurt"):
		ng.append("ダメージの声が割りこまない")
	var nums := []
	for k in 12:
		Game.voice("hurt")
		nums.append(int(Game._voice_last["hurt"]))
	var repeat := false
	for k in range(1, nums.size()):
		if nums[k] == nums[k - 1]:
			repeat = true
	print("hurt numbers ", nums)
	if repeat:
		ng.append("同じ番号が続いた %s" % [nums])
	# 割合：ふつうの攻撃は 2回に1回くらい
	var said := 0
	for k in 200:
		Game._voice_player.stop()
		if Game.voice("attack"):
			said += 1
	print("attack voices ", said, "/200")
	if said < 70 or said > 130:
		ng.append("攻撃の声の割合 %d/200" % said)
	# 3) 動きに合わせて声が出る（ジャンプは3回に1回なので、二段ジャンプと強攻撃・ダメージで見る）
	Game._voice_player.stop()
	Game._voice_last.clear()
	await tap("heavy", 0.05)
	await wait(0.5)
	if not Game._voice_last.has("heavy"):
		ng.append("強攻撃で声が出ない")
	await wait(0.6)
	Game.dev_invincible = false
	Game._voice_player.stop()
	p._invincible = 0.0
	p.take_hit(1.0, p.global_position.x + 10.0)
	await wait(0.2)
	if not Game._voice_last.has("hurt"):
		ng.append("ダメージで声が出ない")
	Game.dev_invincible = true
	await wait(0.8)
	# 4) 声を変える：男性 → 女性 → なし → 男性。設定のファイルに残る
	var order := []
	for k in 3:
		Game.next_voice()
		order.append(Game.hero_voice)
	if order != ["female", "none", "male"]:
		ng.append("声の順番 %s" % [order])
	Game.next_voice()
	Game.hero_voice = "male"
	Game.load_settings()
	if Game.hero_voice != "female":
		ng.append("設定が残らない %s" % Game.hero_voice)
	Game.hero_voice = "none"
	Game._voice_player.stop()
	if Game.voice("death"):
		ng.append("「なし」なのに鳴った")
	# 5) 一時停止で R：声が変わって、下の行に出る
	Game.hero_voice = "male"
	Game.save_settings()
	var hud: Hud = get_tree().current_scene.hud
	await tap("pause")
	await wait(0.3)
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_R
	ev.pressed = true
	Input.parse_input_event(ev)
	await wait(0.2)
	print("pause line: ", hud._bag_label.text)
	if Game.hero_voice != "female" or not hud._bag_label.text.contains("声（女性）"):
		ng.append("一時停止の R %s [%s]" % [Game.hero_voice, hud._bag_label.text])
	await shot("voice_pause")
	await tap("pause")
	await wait(0.3)
	# 6) タイトル：「主人公の声」の行で決定すると変わる
	Game.go_to_title()
	await wait(0.6)
	var title = get_tree().current_scene
	title._open_setting(true)
	for i in title._items.size():
		if title._items[i]["id"] == "voice":
			title._index = i
	title._refresh()
	await tap("interact")
	await wait(0.3)
	var label := ""
	for it in title._items:
		if it["id"] == "voice":
			label = it["label"]
	print("title line: ", label)
	if Game.hero_voice != "none" or label != "主人公の声：なし":
		ng.append("タイトルの声 %s [%s]" % [Game.hero_voice, label])
	if title._foot.text != Game.VOICE_CREDIT:
		ng.append("声の作者名が出ない [%s]" % title._foot.text)
	await shot("voice_title")
	await tap("menu_down")
	await wait(0.2)
	await tap("interact")
	await wait(0.3)
	await shot("voice_help")
	DirAccess.remove_absolute(Game.SETTINGS_PATH)
	Game.hero_voice = "male"
	print("voice NG=", ng)
	get_tree().quit()


## 防御のごほうび（守るスタミナ・盾返し・ぴったり防御）と、新しいステータス（防御力・魔力）
func guard2() -> void:
	var ng := []
	await start_level()
	await wait(3.0)
	var p := player()
	p.global_position.x += 150.0
	p.camera.reset_smoothing()
	await wait(0.4)
	Game.vitality = 20
	p.hp = Game.max_hp()
	# 1) 防御力：受けるダメージがへる
	var mult0 := Game.damage_taken_mult()
	Game.defense = 10
	var mult1 := Game.damage_taken_mult()
	print("taken ", mult0, " -> ", mult1, " shown ", Game.defense_power(), " guard cost ", Game.guard_cost_mult())
	if not is_equal_approx(mult1, mult0 * 0.9) or not is_equal_approx(Game.guard_cost_mult(), 0.8):
		ng.append("防御力の計算 %s %s" % [mult1, Game.guard_cost_mult()])
	Game.defense = 100
	if not is_equal_approx(Game.damage_taken_mult(), mult0 * 0.55) or not is_equal_approx(Game.guard_cost_mult(), 0.5):
		ng.append("防御力の上限")
	Game.defense = 0
	# 2) 魔力：魔法の倍率とMP。筋力は魔法に効かない
	var m0 := Game.magic_mult()
	var mp0 := Game.max_mp()
	Game.strength = 10
	if not is_equal_approx(Game.magic_mult(), m0):
		ng.append("筋力が魔法に効いている")
	Game.strength = 0
	Game.magic = 5
	print("magic ", m0, " -> ", Game.magic_mult(), " mp ", mp0, " -> ", Game.max_mp(), " shown ", Game.magic_power())
	if not is_equal_approx(Game.magic_mult(), m0 * 1.25) or not is_equal_approx(Game.max_mp(), mp0 + 15.0):
		ng.append("魔力の計算")
	Game.magic = 0
	# 3) レベル：5つの数字の合計で数える。上げるのに経験値がいる
	Game.vitality = 0
	Game.souls = 100000
	for id in ["defense", "magic", "defense"]:
		Game.try_level_up(id)
	print("points ", Game.stat_points(), " level ", Game.player_level(), " def ", Game.defense, " magic ", Game.magic)
	if Game.defense != 2 or Game.magic != 1 or Game.player_level() != 2:
		ng.append("かがり火で上げる %d %d Lv%d" % [Game.defense, Game.magic, Game.player_level()])
	if Game.try_level_up("nothing") or Game.souls != 100000 - (80 + 125 + 170):
		ng.append("知らない名前で経験値がへった %d" % Game.souls)
	Game.defense = 0
	Game.magic = 0
	Game.vitality = 20
	p.hp = Game.max_hp()
	# 4) ふつうの防御：スタミナがへる（ダメージ×0.8×敵の倍率）、盾返しがつく
	Input.action_press("guard")
	await wait(0.5)
	p._invincible = 0.0
	var st0 := p.stamina
	var hp0 := p.hp
	p.take_hit(20.0, p.global_position.x + 30.0)
	var used := st0 - p.stamina
	print("block used ", used, " want ", 20.0 * Game.enemy_damage() * 0.8, " counter ", p._counter_t, " x", p._counter_power)
	if p.hp != hp0 or absf(used - 20.0 * Game.enemy_damage() * 0.8) > 0.6:
		ng.append("守るスタミナ %s" % used)
	if p._counter_t <= 0.0 or not is_equal_approx(p._counter_power, 1.4) or p._counter_text != "盾返し！":
		ng.append("盾返しがつかない")
	Input.action_release("guard")
	await wait(0.2)
	# 盾返し：次の一撃が 1.4倍
	var e: Enemy = load("res://scenes/enemies/soldier.tscn").instantiate()
	get_tree().current_scene.get_node("Enemies").add_child(e)
	e.global_position = p.global_position + Vector2(26, -2)
	e.max_hp = 100000.0
	e.hp = 100000.0
	e.set_physics_process(false)
	await wait(0.1)
	p._counter_t = 1.0
	await tap("attack", 0.05)
	await wait(0.45)
	var hit1: float = 100000.0 - e.hp
	e.hp = 100000.0
	await wait(1.0)
	p._counter_t = 0.0
	await tap("attack", 0.05)
	await wait(0.45)
	var hit2: float = 100000.0 - e.hp
	print("counter hit ", hit1, " normal ", hit2)
	if hit2 <= 0.0 or absf(hit1 - p.base_damage * Game.damage_mult() * 1.4) > 0.5:     # 1回目は「弱攻撃の1段目 × 1.4」
		ng.append("盾返しの強さ %s／%s" % [hit1, hit2])
	e.queue_free()
	await wait(1.0)
	# 5) ぴったり防御：構えてすぐ受けると、スタミナがへらない。技が無くてもできる
	Game.skills.erase("parry")
	p.stamina = Game.max_stamina()
	Input.action_press("guard")
	await wait(0.05)
	p._invincible = 0.0
	st0 = p.stamina
	p.take_hit(20.0, p.global_position.x + 30.0)
	print("just guard: state ", p.state, " t ", p._t, " used ", st0 - p.stamina, " x", p._counter_power)
	if p.stamina < st0 or not is_equal_approx(p._counter_power, 1.7):
		ng.append("ぴったり防御 %s" % (st0 - p.stamina))
	await still("guard2_just")
	Input.action_release("guard")
	await wait(0.6)
	# 6) 盾の効果のキー（guard_mp・guard_hp）：仮の盾を持たせて見る
	Game.extra_equip = {"guard_mp": 5.0, "guard_hp": 7.0, "defense": 4.0, "mind": 2.0}
	if Game.defense_total() != 4 or Game.magic_total() != 2 or not is_equal_approx(Game.max_mp(), mp0 + 6.0):
		ng.append("装備の防御力＋・魔力＋ %d %d" % [Game.defense_total(), Game.magic_total()])
	Game.mp = 10.0
	p.hp = 50.0
	Input.action_press("guard")
	await wait(0.5)
	p._invincible = 0.0
	p.take_hit(5.0, p.global_position.x + 30.0)
	print("shield keys: mp ", Game.mp, " hp ", p.hp)
	if Game.mp < 14.9 or Game.mp > 17.0 or not is_equal_approx(p.hp, 57.0):     # MP は待っている間にも少しもどる
		ng.append("盾のキー mp %s hp %s" % [Game.mp, p.hp])
	Input.action_release("guard")
	Game.extra_equip = {}
	await wait(0.3)
	# 7) かがり火のメニューに 防御力と魔力 が出る
	Game.souls = 5000
	Game.vitality = 0
	var hud: Hud = get_tree().current_scene.hud
	hud.open_rest_menu()
	hud._level.index = 3
	await wait(0.3)
	await shot("guard2_menu")
	await tap("interact")
	await wait(0.2)
	if Game.defense != 1:
		ng.append("かがり火の画面で防御力が上がらない %d" % Game.defense)
	hud._close_rest_menu()
	Game.defense = 0
	print("guard2 NG=", ng)
	get_tree().quit()



## かがり火の画面「経験値の星座」：えらぶ・上げる・星がともる・10個そろう・レベルアップ・ページ
func levelup() -> void:
	var ng := []
	await start_level()
	await wait(3.0)
	var p := player()
	var hud: Hud = get_tree().current_scene.hud
	var lv: LevelScreen = hud._level
	Game.vitality = 12
	Game.endurance = 5
	Game.strength = 28
	Game.defense = 3
	Game.magic = 0
	Game.souls = 999999
	Game.extra_equip = {"defense": 2.0}
	p.hp = Game.max_hp()
	p.state = Player.State.REST
	hud.open_rest_menu()
	await wait(0.4)
	await shot("levelup_open")
	if not lv.visible or lv.index != 0:
		ng.append("画面が開かない")
	# 左右でえらぶ
	await tap("ui_right")
	await tap("ui_right")
	await wait(0.2)
	if lv.index != 2:
		ng.append("えらぶ %d" % lv.index)
	# 上げる：経験値が飛んで（途中の写真）、星がともる
	var before := Game.strength
	var level := Game.player_level()
	await tap("interact", 0.03)
	await wait(0.08)
	await still("levelup_fly")
	await wait(0.25)
	await still("levelup_pop")
	if Game.strength != before + 1:
		ng.append("上がらない %d" % Game.strength)
	# もう1回：星が10個そろい（28 → 30）、レベルも上がる
	await wait(0.5)
	await tap("interact", 0.03)
	await wait(0.4)
	await still("levelup_ring")
	await wait(0.6)
	await shot("levelup_after")
	print("strength ", Game.strength, " level ", level, " -> ", Game.player_level(), " fx ", lv._fx.size())
	if Game.strength != 30 or Game.player_level() != level + 1:
		ng.append("2回目 %d Lv%d" % [Game.strength, Game.player_level()])
	# 魔力（0 のすじ）と防御力（装備の＋2）
	await tap("ui_right")
	await wait(0.2)
	await shot("levelup_defense")
	await tap("ui_right")
	await wait(0.2)
	await shot("levelup_magic")
	# 経験値が足りない：上がらず、字が赤くゆれる
	Game.souls = 10
	var magic := Game.magic
	await tap("interact", 0.03)
	await wait(0.1)
	await still("levelup_deny")
	if Game.magic != magic or Game.souls != 10:
		ng.append("足りないのに上がった")
	# ページ：W で かがり火へ移動 → ワールド、Q でもどる
	await tap("guard")
	await wait(0.2)
	await shot("levelup_tab_travel")
	await tap("guard")
	await wait(0.2)
	await shot("levelup_tab_world")
	if LevelScreen.TABS[lv.tab]["id"] != "world":
		ng.append("ページ %d" % lv.tab)
	await tap("heal")
	await tap("heal")
	await wait(0.2)
	if lv.tab != 0:
		ng.append("Q でもどらない %d" % lv.tab)
	# D で立ち上がる
	await tap("roll")
	await wait(0.6)
	if lv.visible or hud._menu_open:
		ng.append("とじない")
	Game.extra_equip = {}
	print("levelup NG=", ng)
	get_tree().quit()


## かがり火の新しい絵：火なし → ともす → 休む（かがり火の画面）
func bonfire_look() -> void:
	var ng := []
	await start_level()
	await wait(3.0)
	var p := player()
	var fire: Node = null
	for b in get_tree().get_nodes_in_group("bonfires"):
		if b.bonfire_id == "forest_1":
			fire = b
	if fire == null:
		ng.append("かがり火が無い")
	else:
		fire._set_lit(false)
		await wait(0.3)
		await shot("bonfire_unlit")
		fire._set_lit(true)
		await wait(0.5)
		await shot("bonfire_lit1")
		await wait(0.25)
		await shot("bonfire_lit2")
		if fire.sprite.sprite_frames.get_frame_count("lit") != 8:
			ng.append("火のコマ数 %d" % fire.sprite.sprite_frames.get_frame_count("lit"))
		p.global_position.x = fire.global_position.x - 26.0
		await wait(0.4)
		await tap("interact")
		await wait(2.5)
		await shot("bonfire_rest")
		var hud: Hud = get_tree().current_scene.hud
		if not hud._menu_open:
			ng.append("休めない")
		await tap("ui_right")
		await wait(0.1)
		if hud._level.index != 1:
			ng.append("左右で ステータスが 動かない")
		await tap("ui_up")
		await wait(0.3)
		await shot("bonfire_tab0")
		await tap("ui_right")
		await wait(0.4)
		await shot("bonfire_tab1")
		await tap("ui_down")
		await wait(0.3)
		await shot("bonfire_tab1in")
		await tap("ui_up")
		await wait(0.1)
		if not hud._level.on_tabs:
			ng.append("上で タブへ もどらない")
		await tap("ui_right")
		await wait(0.5)
		await shot("bonfire_tab2")
		await tap("ui_right")
		await tap("ui_down")
		await wait(0.3)
		if hud._level.tab != 0 or hud._level.on_tabs or hud._level.get_children().any(func(n): return n is CanvasLayer and not n.is_queued_for_deletion()):
			ng.append("強くなるに もどらない")
		Game.souls = 500
		await tap("interact", 0.03)
		await wait(0.1)
		await still("bonfire_raise")
	print("bonfire_look NG=", ng)
	get_tree().quit()


## 「かがり火へ移動」の画面の写真。森・地下牢（行が多い）・第2・第3ワールド、目標の素材の金色
func travel_look() -> void:
	var ng := []
	await start_level()
	await wait(1.0)
	for lv in Game.travel_levels():
		for b in lv["bonfires"]:
			if not Game.lit_bonfires.has(b["id"]):
				Game.lit_bonfires.append(b["id"])
	Game.defeated_bosses.append("red_wolf")
	Game.defeated_bosses.append("first_king")
	Game.materials = {"bone": 14, "fang": 6, "iron": 3, "hide": 1, "steel": 2, "doubloon": 4}
	for id in Game.EQUIPMENT:        # 足りない素材がある装備を「目標」にする
		var short: Dictionary = Game.craft_plan(Game.craft_cost(id))["short"]
		if short.has("iron") and short.has("silk"):
			Game.goal_item = id
			break
	print("travel_look 目標 ", Game.goal_item)
	Game.open_travel_menu()
	await wait(0.5)
	var menu = get_tree().get_first_node_in_group("travel_menu")
	if menu == null:
		ng.append("画面が開かない")
		print("travel_look NG=", ng)
		get_tree().quit()
		return
	await shot("tl_forest")
	if menu.stage_name() != "枯れ森と墓地" or menu._mats.size() < 3 or menu._mats.size() > 7:
		ng.append("森 %s %d" % [menu.stage_name(), menu._mats.size()])
	for i in 9:
		await tap("menu_down")
		await wait(0.05)
	await wait(0.4)
	await shot("tl_dungeon")
	if menu.stage_name() != "地下牢と水路" or menu._mats.size() < 3 or menu._mats.size() > 7:
		ng.append("地下牢 %s %d" % [menu.stage_name(), menu._mats.size()])
	for i in 14:
		await tap("menu_down")
		await wait(0.05)
	await wait(0.4)
	await shot("tl_tomb")
	await tap("move_right")
	await wait(0.5)
	await shot("tl_beach")
	for i in 12:
		await tap("menu_down")
		await wait(0.05)
	await wait(0.4)
	await shot("tl_town")
	await tap("move_right")
	await wait(0.5)
	await shot("tl_swamp")
	await tap("menu_up")
	await wait(0.5)
	await shot("tl_crown")
	# 錬成所の「さがしに行く」：さがしている素材が金色になる
	menu.queue_free()
	get_tree().paused = false
	await wait(0.2)
	Game.goal_item = ""
	var Travel: GDScript = load("res://scripts/ui/travel_menu.gd")
	Travel.want = "castle_gate"
	Travel.want_mat = "steel"
	Game.open_travel_menu()
	await wait(0.5)
	menu = get_tree().get_first_node_in_group("travel_menu")
	await shot("tl_seek")
	if menu.stage_name() != "暗いお城" or menu._seek != "steel":
		ng.append("さがす %s %s" % [menu.stage_name(), menu._seek])
	print("travel_look NG=", ng)
	get_tree().quit()


## ワールドを選ぶ画面の写真（水晶玉の絵）。全部ひらいた形と、第1ワールドだけの形
func world_icons() -> void:
	await start_level()
	await wait(1.0)
	Game.dev_all_worlds = true
	Game.open_world_map()
	await wait(0.6)
	await shot("world_icons_all")
	var m = get_tree().get_first_node_in_group("world_map")
	if m != null:
		m.queue_free()
		get_tree().paused = false
	await wait(0.2)
	Game.dev_all_worlds = false
	Game.open_world_map()
	await wait(0.6)
	await shot("world_icons_first")
	print("world_icons NG=", [] if get_tree().get_first_node_in_group("world_map") != null else ["画面が開かない"])
	get_tree().quit()


## 字の見本の写真：タイトル・移動の画面・かがり火の画面・一時停止・持ち物
## 写す前の数コマだけ描く（--fixed-fps が要る。GPU の粒を使うようになったら この切りかえは外す）
## 持ち物の画面の見た目と、矢印でのタブ移動
func inv_look() -> void:
	var ng := []
	RenderingServer.render_loop_enabled = false
	await start_level()
	await wait(2.5)
	Game.materials = {"bone": 14, "fang": 6, "iron": 3, "hide": 1, "steel": 2}
	Game.souls = 4975
	Game.gold = 16530
	for id in ["iron_sword", "bone_sword", "leather_armor", "iron_helm", "wood_shield", "silk_shoes"]:
		if Game.EQUIPMENT.has(id) and not Game.owned.has(id):
			Game.owned.append(id)
	for id in Game.owned:
		if not Game.is_equipped(id) and Game.equipped.get(Game.EQUIPMENT[id]["slot"], "") == "":
			Game.toggle_equip(id)
	Game.skills.append("double_jump")
	Game.skills.append("plunge")
	Game.give_sub("bow")
	Game.learn_spell("fire_ball")
	await wait(4.0)
	await tap("inventory")
	await wait(0.5)
	var inv: Node = get_tree().get_first_node_in_group("inventory_menu")
	if inv == null:
		print("INV_LOOK NG=", ["開かない"])
		get_tree().quit()
		return
	await shot("inv_1_status")
	await tap("ui_right")            # 矢印でタブが動く
	await wait(0.2)
	if inv._tab != 1:
		ng.append("右でタブが動かない %d" % inv._tab)
	await shot("inv_2_weapon_tabs")
	await tap("ui_down")             # 格子へ
	await wait(0.2)
	if inv._on_tabs:
		ng.append("下で格子に入らない")
	await shot("inv_3_weapon_grid")
	await tap("ui_up")               # いちばん上で上：タブの行へ
	await wait(0.2)
	if not inv._on_tabs:
		ng.append("上でタブの行に戻らない")
	await tap("ui_right")
	await wait(0.2)
	if inv._tab != 2:
		ng.append("タブの行で右：%d" % inv._tab)
	await tap("ui_down")
	await wait(0.2)
	await shot("inv_4_armor")
	await tap("ui_left")             # 左はしで左：となりのタブへ
	await wait(0.2)
	if inv._tab != 1:
		ng.append("左はしで左：%d" % inv._tab)
	for k in 3:
		await tap("ui_right")
		await wait(0.15)
	await shot("inv_5_after_right")
	inv._on_tabs = false
	inv._tab = 4
	inv._refresh()
	await wait(0.2)
	await shot("inv_6_mats")
	inv._tab = 6
	inv._refresh()
	await wait(0.2)
	await shot("inv_7_spell")
	await tap("ui_left")
	await wait(0.2)
	if inv._tab != 5:
		ng.append("魔法のタブで左：%d" % inv._tab)
	await tap("roll")
	await wait(0.4)
	if get_tree().paused:
		ng.append("とじても止まったまま")
	print("INV_LOOK NG=", ng)
	get_tree().quit()


## 何かを手に入れたときの演出：時間が止まる・主人公が手をかかげる・札が出る・E で閉じる
func get_look() -> void:
	var ng := []
	RenderingServer.render_loop_enabled = false
	await start_level()
	await wait(3.0)
	var p := player()
	p.global_position.x += 330.0
	p.camera.reset_smoothing()
	await wait(0.6)
	Game.dev_invincible = true
	var foe: Enemy = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and (foe == null or absf(e.global_position.x - p.global_position.x) < absf(foe.global_position.x - p.global_position.x)):
			foe = e
	if foe != null:
		foe.global_position.x = p.global_position.x + 70.0      # 少しはなれた所から 歩いてくる
	# ふつうの知らせ（時間は止まらない）
	Game.banner.emit("近道が開いた", "", Color(0.9, 0.88, 0.8))
	await wait(1.0)
	await shot("get_0_banner")
	Game.banner.emit("入口", "枯れ森と墓地", Color(0.9, 0.88, 0.8))
	await wait(1.0)
	await shot("get_0_banner2")
	await wait(3.0)
	# 魔法を覚える（演出つき）
	var x0 := foe.global_position.x if foe != null else 0.0
	Game.learn_spell("fire_ball", true)
	await wait(0.15)
	if not GetShow.active or not get_tree().paused:
		ng.append("演出が始まらない／時間が止まらない")
	await shot("get_1_start")
	await wait(0.3)
	await shot("get_2_rise")
	if p.sprite.animation != "get":
		ng.append("かかげる絵にならない：%s" % p.sprite.animation)
	await wait(0.5)
	await shot("get_3_hold")
	await tap("pause")               # 演出の間は 一時停止を開かない
	await wait(0.4)
	if get_tree().current_scene.hud._pause.visible or not get_tree().paused:
		ng.append("演出の途中で一時停止が動いた")
	await shot("get_4_key")
	if foe != null and absf(foe.global_position.x - x0) > 0.5:
		ng.append("敵が動いた")
	await tap("interact")
	await wait(0.6)
	if GetShow.active or get_tree().paused:
		ng.append("E で閉じない")
	await wait(0.5)
	if p.sprite.animation == "get":
		ng.append("絵が戻らない")
	# サブ武器と技を続けて（2つ目は 1つ目が終わってから）
	Game.give_sub("bow", true)
	Game.learn_skill("double_jump", 0.0, true)
	await wait(1.2)
	await shot("get_5_sub")
	await tap("interact")
	await wait(1.5)
	if not GetShow.active:
		ng.append("2つ目が出ない")
	await shot("get_6_skill")
	await wait(4.2)                  # 何も押さなくても閉じる
	if GetShow.active or get_tree().paused:
		ng.append("時間で閉じない")
	Game.flasks_max += 1
	Game.show_get(true, "回復びんを手に入れた", "回復びんが %d本に増えた" % Game.flasks_max, "Q で飲む。かがり火で休むと 満たされる", "res://assets/ui/flask.png", Color(1.0, 0.8, 0.45))
	await wait(1.3)
	await shot("get_7_flask")
	await tap("attack")
	await wait(0.6)
	# 持ち物を開いている間（もう止まっている）は、ふつうの知らせになる
	await tap("inventory")
	await wait(0.4)
	Game.learn_spell("ice_spear", true)
	await wait(0.3)
	if GetShow.active:
		ng.append("メニューの上に演出が出た")
	print("GET_LOOK NG=", ng)
	get_tree().quit()


func font_look() -> void:
	RenderingServer.render_loop_enabled = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await wait(1.0)
	await shot("font_title")
	await start_level()
	await wait(2.5)
	for lv in Game.travel_levels():
		for b in lv["bonfires"]:
			if not Game.lit_bonfires.has(b["id"]):
				Game.lit_bonfires.append(b["id"])
	Game.defeated_bosses.append("red_wolf")
	Game.materials = {"bone": 14, "fang": 6, "iron": 3, "hide": 1, "steel": 2}
	Game.souls = 1234
	Game.gold = 560
	Game.open_travel_menu()
	await wait(0.6)
	await shot("font_travel")
	var menu = get_tree().get_first_node_in_group("travel_menu")
	if menu != null:
		menu.queue_free()
		get_tree().paused = false
	await wait(0.3)
	var hud: Hud = get_tree().current_scene.hud
	hud.open_rest_menu()
	await wait(0.8)
	await shot("font_rest")
	hud._close_rest_menu()
	await wait(0.3)
	await tap("pause")
	await wait(0.4)
	await shot("font_pause")
	await tap("pause")
	await wait(0.3)
	await tap("inventory")
	await wait(0.5)
	await shot("font_inv")
	print("font_look done")
	get_tree().quit()


## 光と空気の演出（scripts/core/air.gd）：森（日のすじ・もや）と、ほかのステージ（にじみと色だけ）を写す
func air_look() -> void:
	var ng := []
	Air.enabled = true
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await wait(0.8)
	await shot("air_0_title")
	await start_level()
	await wait(3.0)
	var p := player()
	Game.dev_invincible = true
	var air := get_tree().current_scene.get_node_or_null("Air") as Air
	if air == null:
		ng.append("森に Air が無い")
	elif air._back == null:
		ng.append("森に 奥の光が無い")
	await still("air_1_forest_start")
	p.global_position.x += 330.0
	p.camera.reset_smoothing()
	await wait(0.6)
	await still("air_2_forest")
	if air != null:
		print("AIR sun=", air._back_mat.get_shader_parameter("sun"), " back=", air._back.global_position, " ", air._back.size)
	for f in ["stage2_castle", "stage3_dungeon", "w2_1_beach"]:
		get_tree().change_scene_to_file("res://scenes/levels/%s.tscn" % f)
		await wait(3.0)
		var a2 := get_tree().current_scene.get_node_or_null("Air") as Air
		if a2 == null:
			ng.append("%s に Air が無い" % f)
		elif a2._back == null:
			ng.append("%s に 奥の光が無い" % f)
		await still("air_3_" + f)
	Air.enabled = false
	get_tree().change_scene_to_file(Game.FIRST_LEVEL)
	await wait(3.0)
	if get_tree().current_scene.get_node_or_null("Air") != null:
		ng.append("切っても Air がある")
	await still("air_4_off")
	Air.enabled = true
	print("AIR_LOOK NG=", ng)
	get_tree().quit()


## 敵の体：歩いては すり抜けられない／転がりは抜けられる／ジャンプでこえられる／危ない体に触れるとダメージ
func body_block() -> void:
	var ng := []
	await start_level()
	await wait(3.0)
	var p := player()
	p.global_position.x += 330.0
	p.camera.reset_smoothing()
	await wait(0.5)
	for e in get_tree().get_nodes_in_group("enemies"):
		if absf((e as Node2D).global_position.x - p.global_position.x) < 500.0:
			e.queue_free()
	await wait(0.1)
	var wolf: Enemy = load("res://scenes/enemies/wolf.tscn").instantiate()
	get_tree().current_scene.add_child(wolf)
	wolf.global_position = p.global_position + Vector2(70, -4)
	await wait(0.4)
	wolf.set_physics_process(false)        # 動かない的にする
	wolf.set_process(false)
	var wx := wolf.global_position.x
	# 1) 歩いて ぶつかる：敵の手前で止まる
	Input.action_press("move_right")
	await wait(1.6)
	Input.action_release("move_right")
	await wait(0.2)
	print("BODY walk: p=%.1f wolf=%.1f" % [p.global_position.x, wx])
	if p.global_position.x > wx - 14.0:
		ng.append("歩いて すり抜けた（p=%.1f 敵=%.1f）" % [p.global_position.x, wx])
	if p.hp < Game.max_hp():
		ng.append("ふつうの敵に触れただけで ダメージを受けた")
	await still("body_1_stop")
	# 2) 転がり：抜けられる
	await tap("roll")
	await wait(0.9)
	print("BODY roll: p=%.1f" % p.global_position.x)
	if p.global_position.x < wx + 10.0:
		ng.append("転がりで 抜けられない（p=%.1f）" % p.global_position.x)
	await still("body_2_rolled")
	# 3) もどり：反対がわからも止まる
	Input.action_press("move_left")
	await wait(1.6)
	Input.action_release("move_left")
	await wait(0.2)
	if p.global_position.x < wx + 14.0:
		ng.append("反対がわから すり抜けた（p=%.1f）" % p.global_position.x)
	# 4) ジャンプでこえる
	Input.action_press("move_left")
	await tap("jump", 0.3)
	await wait(0.25)
	await tap("jump", 0.3)
	await wait(1.2)
	Input.action_release("move_left")
	await wait(0.3)
	print("BODY jump: p=%.1f" % p.global_position.x)
	if p.global_position.x > wx - 10.0:
		ng.append("ジャンプで こえられない（p=%.1f）" % p.global_position.x)
	# 5) 重なった所に置く：そっと押し出される（はさまらない）
	p.global_position.x = wx + 3.0
	await wait(0.8)
	if absf(p.global_position.x - wx) < 14.0:
		ng.append("重なったまま 押し出されない（p=%.1f）" % p.global_position.x)
	# 6) 危ない体：触れるとダメージ
	wolf.touch_damage = 10.0
	var hp0 := p.hp
	Input.action_press("move_left" if p.global_position.x > wx else "move_right")
	await wait(1.0)
	Input.action_release("move_left")
	Input.action_release("move_right")
	print("BODY touch: hp %.1f -> %.1f" % [hp0, p.hp])
	if p.hp >= hp0:
		ng.append("危ない体に触れても ダメージが無い")
	# 6b) 盾で受けながら触れ続けても、スタミナが一気に空にならない（同じ敵からは 0.5秒に1回）
	await wait(0.8)
	p.hp = Game.max_hp()
	p.stamina = Game.max_stamina()
	p._invincible = 0.0
	p._touch_at.clear()
	var st0 := p.stamina
	var hp_b := p.hp
	var hits_b := 0
	var last_hp := p.hp
	var last_st := p.stamina
	Input.action_press("guard")
	Input.action_press("move_left" if p.global_position.x > wx else "move_right")
	for i in 60:
		await get_tree().physics_frame
		if p.hp < last_hp - 0.01 or p.stamina < last_st - 3.0:
			hits_b += 1
		last_hp = p.hp
		last_st = p.stamina
	Input.action_release("guard")
	Input.action_release("move_left")
	Input.action_release("move_right")
	print("BODY guard: 1秒で %d回 当たった  stamina %.1f -> %.1f  hp %.1f -> %.1f" % [hits_b, st0, p.stamina, hp_b, p.hp])
	if hits_b > 3:
		ng.append("盾で受けている間、毎コマ当たっている（%d回）" % hits_b)
	wolf.touch_damage = 0.0
	# 7) すり抜けられる敵
	await wait(1.0)
	wolf.solid_body = false
	var side := 1.0 if p.global_position.x < wx else -1.0
	Input.action_press("move_right" if side > 0.0 else "move_left")
	await wait(1.8)
	Input.action_release("move_left")
	Input.action_release("move_right")
	if (p.global_position.x - wx) * side < 10.0:
		ng.append("solid_body=false でも 止められた（p=%.1f）" % p.global_position.x)
	# 8) 生きている敵：体で止められていても、敵は ちゃんと攻撃してくる（歩いて押しつけ続けても）
	wolf.queue_free()
	var x0 := wx - 40.0
	for kind in ["wolf", "skeleton", "orc"]:
		p.global_position.x = x0
		p.velocity = Vector2.ZERO
		p.hp = Game.max_hp()
		p._invincible = 0.0
		await wait(0.3)
		var foe: Enemy = load("res://scenes/enemies/%s.tscn" % kind).instantiate()
		get_tree().current_scene.add_child(foe)
		foe.global_position = p.global_position + Vector2(-80, -4)
		var hits := 0
		var hp1 := p.hp
		var near := 999.0
		Input.action_press("move_left")
		for i in 420:
			await get_tree().physics_frame
			if p.hp < hp1:
				hits += 1
			hp1 = p.hp
			if p.hp < 40.0:
				p.hp = Game.max_hp()
				hp1 = p.hp
			if is_instance_valid(foe) and p.state == Player.State.FREE:
				near = minf(near, absf(p.global_position.x - foe.global_position.x))
		Input.action_release("move_left")
		print("BODY live %s: hits=%d near=%.1f state=%d" % [kind, hits, near, p.state])
		if hits == 0:
			ng.append("%s が 攻撃してこない（体で止まったまま）" % kind)
		if is_instance_valid(foe):
			foe.queue_free()
		if p.state == Player.State.DEAD:
			ng.append("%s で倒れた" % kind)
			break
		await wait(1.2)
	print("BODY_BLOCK NG=", ng)
	get_tree().quit()


## ステージを移る演出（scripts/ui/stage_move.gd）：森の出口の門から お城へ。
## 見る所：主人公が動けなくなり門へ歩く／画面が閉じてから お城に変わる／札の間は止まっている／開いたら動ける／錬成所は札なし
func stage_move() -> void:
	var ng := []
	StageMove.enabled = true
	Air.enabled = false
	await start_level()
	Game.defeated_bosses = ["red_wolf"]
	Game.seen_intro = []
	Game.reload_level()
	await wait(1.5)
	var want: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "0123456789"     # 写す写真の番号（ソフトの描画は おそいので、えらべる）
	var p := player()
	var door: Node2D = null
	for d in get_tree().get_nodes_in_group("passages"):
		if d is Interactable and d.get("boss_id") != null:
			door = d
	if door == null:
		print("STAGE_MOVE NG=[出口の門が無い]")
		get_tree().quit()
		return
	p.global_position = door.global_position + Vector2(-30, -1)
	p.camera.reset_smoothing()
	await wait(0.4)
	if want.contains("0"):
		await shot("move_0_before")
	door.interact(p)
	if not Game.mover.busy or p.controllable:
		ng.append("演出が始まらない／主人公が動ける")
	await wait(0.3)
	if want.contains("1"):
		await shot("move_1_walk")
	if absf(p.global_position.x - door.global_position.x) > 22.0:
		ng.append("門へ歩いていない（あと %d）" % int(absf(p.global_position.x - door.global_position.x)))
	if not get_tree().current_scene.scene_file_path.ends_with("stage1_forest.tscn"):
		ng.append("閉じる前にステージが変わった")
	await wait(0.2)
	if want.contains("2"):
		await shot("move_2_close")
	await wait(0.9)
	var lv := get_tree().current_scene
	if lv == null or not lv.scene_file_path.ends_with("stage2_castle.tscn"):
		ng.append("お城に変わっていない")
	if not get_tree().paused:
		ng.append("札の間、ゲームが止まっていない")
	if want.contains("3"):
		await shot("move_3_card_open")
	await wait(0.6)
	if want.contains("4"):
		await shot("move_4_card")
	await wait(0.9)
	if want.contains("5"):
		await shot("move_5_card_late")
	var hud := get_tree().get_first_node_in_group("hud")
	await wait(0.75)
	if want.contains("6"):
		await shot("move_6_open")
	await wait(0.25)
	if want.contains("7"):
		await shot("move_7_open2")
	await wait(1.2)
	p = player()
	if Game.mover.busy:
		ng.append("演出が終わらない")
	if get_tree().paused or p == null or not p.controllable or p.visuals.modulate != Color.WHITE:
		ng.append("終わったあと、動けない／色が もどらない")
	if p != null and p.take_hit(1.0, p.global_position.x - 20.0) == false:
		ng.append("終わったあとも 当たらないまま")
	if want.contains("8"):
		await shot("move_8_after")
	# 早送り：札の途中で 攻撃ボタン
	Game.level_path = "res://scenes/levels/stage3_dungeon.tscn"
	Game.checkpoint_id = ""
	Game.move_stage(null, true)
	await wait(1.9)
	var t0 := Time.get_ticks_msec()
	await tap("attack", 0.05)
	var n := 0
	while Game.mover.busy and n < 400:
		await get_tree().process_frame
		n += 1
	if n > 90:
		ng.append("早送りが効かない（%d コマ）" % n)
	if not get_tree().current_scene.scene_file_path.ends_with("stage3_dungeon.tscn"):
		ng.append("地下牢に変わっていない")
	# 札なし（錬成所の出入り）
	Game.level_path = Game.SMITH_ROOM
	Game.move_stage(player(), false)
	await wait(0.3)
	if want.contains("9"):
		await shot("move_9_quick")
	n = 0
	while Game.mover.busy and n < 400:
		await get_tree().process_frame
		n += 1
	if n > 90 or not get_tree().current_scene.scene_file_path.ends_with("smith_room.tscn"):
		ng.append("札なしの移動が おかしい（%d コマ）" % n)
	# かがり火へ移動：別のステージの かがり火へ飛ぶと、札が出て、その かがり火の前に出る
	var spot: Dictionary = Game.travel_levels()[1]["bonfires"][1]
	Game.lit_bonfires.append(spot["id"])
	if not Game.travel_to(spot["id"]):
		ng.append("かがり火へ飛べない")
	await wait(1.6)
	if not get_tree().paused:
		ng.append("かがり火へ飛ぶとき、札が出ない")
	n = 0
	while Game.mover.busy and n < 600:
		await get_tree().process_frame
		n += 1
	var near := false
	for b in get_tree().get_nodes_in_group("bonfires"):
		if b.bonfire_id == spot["id"] and player() != null and player().global_position.distance_to(b.global_position) < 40.0:
			near = true
	if not near or Game.mover.busy:
		ng.append("飛んだ先の かがり火の前に いない")
	# 同じステージの中で飛ぶときは、札なし
	var first: Dictionary = Game.travel_levels()[1]["bonfires"][0]
	Game.lit_bonfires.append(first["id"])
	Game.travel_to(first["id"])
	await wait(1.2)
	if get_tree().paused:
		ng.append("同じステージの中なのに 札が出た")
	n = 0
	while Game.mover.busy and n < 600:
		await get_tree().process_frame
		n += 1
	# タイトルから始める
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await wait(0.6)
	var title := get_tree().current_scene
	if title != null and title.has_method("_start"):
		title._start(1)
		await wait(1.7)
		if want.contains("a"):
			await shot("move_a_title_card")
		n = 0
		while Game.mover.busy and n < 600:
			await get_tree().process_frame
			n += 1
		if not (get_tree().current_scene is Level) or player() == null or not player().controllable:
			ng.append("タイトルから始められない")
	else:
		ng.append("タイトルの画面が無い")
	if hud == null or t0 < 0:
		pass
	print("STAGE_MOVE NG=", ng)
	get_tree().quit()


## ステージを移る演出の「行き先の札」を、ステージごとに写す（引数：ステージのファイル名を いくつでも）
func stage_cards() -> void:
	StageMove.enabled = true
	Air.enabled = false
	await start_level()
	var files := OS.get_cmdline_user_args().slice(1)
	for f in files:
		Game.level_path = "res://scenes/levels/%s.tscn" % f
		Game.checkpoint_id = ""
		Game.move_stage(null, true)
		var n := 0
		while not get_tree().paused and n < 600:
			await get_tree().process_frame
			n += 1
		get_tree().current_scene.visible = false      # 札の後ろのステージは写らないので、描かない（ソフトの描画が速くなる）
		await wait(1.5)
		await shot("card_" + f)
		get_tree().current_scene.visible = true
		while Game.mover.busy:
			await get_tree().process_frame
	print("STAGE_CARDS done")
	get_tree().quit()


## 倒した敵の復活のきまり：かがり火で休む・やられる・かがり火へ移動する と復活する。門を出入りするだけでは倒れたまま
func slain() -> void:
	var ng := []
	await start_level()
	await wait(1.0)
	var lv := get_tree().current_scene
	var foes := get_tree().get_nodes_in_group("enemies").filter(func(e): return e is Enemy and not e is Boss and lv.is_ancestor_of(e))
	var all := foes.size()
	if all < 3:
		ng.append("敵が少なすぎる %d" % all)
	# 1) 2体 倒す
	var marks := await _slay(2)
	if (Game.slain.get(Game.level_path, {}) as Dictionary).size() != 2:
		ng.append("倒した敵が書かれていない %s" % str(Game.slain))
	# 2) かがり火で休む → 全員 復活
	var fire_id := "forest_1"
	Game.lit_bonfires = ["forest_1", "forest_2"]
	Game.rest_at(fire_id)
	await wait(1.5)
	lv = get_tree().current_scene
	var left := get_tree().get_nodes_in_group("enemies").filter(func(e): return e is Enemy and not e is Boss and lv.is_ancestor_of(e)).size()
	print("SLAIN rest: %d → %d" % [all, left])
	if left != all:
		ng.append("休んだあとの敵の数 %d（%d のはず）" % [left, all])
	for m in marks:
		if lv.get_node_or_null(m) == null:
			ng.append("倒した敵が 休んでも もどらない %s" % m)
	var hud_node := lv.get_node_or_null("Hud")
	if hud_node != null and hud_node.has_method("close_rest_menu"):
		hud_node.close_rest_menu()
	get_tree().paused = false
	# 3) もう1体 倒して、もう一度 休む → 全員 復活
	await _slay(1)
	Game.rest_at(fire_id)
	await wait(1.5)
	lv = get_tree().current_scene
	left = get_tree().get_nodes_in_group("enemies").filter(func(e): return e is Enemy and not e is Boss and lv.is_ancestor_of(e)).size()
	if left != all:
		ng.append("2回目に休んだあとの敵の数 %d（%d のはず）" % [left, all])
	await _slay(1)
	get_tree().paused = false
	# 4) かがり火へ移動（同じステージの別のかがり火）→ 全員 復活
	if not Game.travel_to("forest_2"):
		ng.append("forest_2 へ飛べない")
	await wait(1.5)
	lv = get_tree().current_scene
	left = get_tree().get_nodes_in_group("enemies").filter(func(e): return e is Enemy and not e is Boss and lv.is_ancestor_of(e)).size()
	print("SLAIN travel: %d" % left)
	if left != all:
		ng.append("移動したあとの敵の数 %d（%d のはず）" % [left, all])
	# 5) 倒して、やられる → 全員 復活
	await _slay(1)
	var p := player()
	p.take_hit(99999.0, p.global_position.x - 10.0)
	await wait(5.0)
	lv = get_tree().current_scene
	left = get_tree().get_nodes_in_group("enemies").filter(func(e): return e is Enemy and not e is Boss and lv.is_ancestor_of(e)).size()
	print("SLAIN died: %d" % left)
	if left != all:
		ng.append("やられたあとの敵の数 %d（%d のはず）" % [left, all])
	# 6) 倒して、次のステージへ歩いて、もどる → 倒れたまま
	await _slay(1)
	var first := Game.level_path
	Game.level_path = "res://scenes/levels/stage2_castle.tscn"
	Game.reload_level()
	await wait(1.5)
	Game.level_path = first
	Game.reload_level()
	await wait(1.5)
	lv = get_tree().current_scene
	left = get_tree().get_nodes_in_group("enemies").filter(func(e): return e is Enemy and not e is Boss and lv.is_ancestor_of(e)).size()
	if left != all - 1:
		ng.append("ほかのステージから もどったあとの敵の数 %d（%d のはず）" % [left, all - 1])
	# 7) セーブを読むと 全員 復活
	Game.save_game()
	Game.load_game()
	if not Game.slain.is_empty():
		ng.append("セーブを読んでも 倒した敵の記録が残っている")
	print("SLAIN NG=", ng)
	get_tree().quit()


## ステージの敵を n 体 倒して、そのしるしを返す（守りなどで倒れなかった敵は とばす）
func _slay(n: int) -> Array:
	var lv := get_tree().current_scene
	var marks := []
	for e in get_tree().get_nodes_in_group("enemies"):
		if marks.size() >= n:
			break
		if not (e is Enemy) or e is Boss or not lv.is_ancestor_of(e) or (e as Enemy).state == Enemy.State.DEAD:
			continue
		(e as Enemy).take_hit(99999.0, e.global_position.x - 10.0, 0.0, 0.0)
		await wait(0.1)
		if is_instance_valid(e) and (e as Enemy).state == Enemy.State.DEAD:
			marks.append(str(lv.get_path_to(e)))
	await wait(0.4)
	return marks


## 戦いの見た目を写す（手ざわりを直すための写真）：かまえ・弱攻撃が当たった瞬間・敵の合図・くらった瞬間・3段目・強攻撃
func fight_look() -> void:
	Air.enabled = false
	await start_level()
	await wait(3.0)
	var p := player()
	p.global_position.x += 330.0
	p.camera.reset_smoothing()
	await wait(0.5)
	for e in get_tree().get_nodes_in_group("enemies"):
		if absf((e as Node2D).global_position.x - p.global_position.x) < 500.0:
			e.queue_free()
	await wait(0.1)
	var fargs := OS.get_cmdline_user_args()
	var foe_name: String = fargs[1] if fargs.size() > 1 else "wolf"
	var wolf: Enemy = load("res://scenes/enemies/%s.tscn" % foe_name).instantiate()
	get_tree().current_scene.add_child(wolf)
	wolf.global_position = p.global_position + Vector2(42, -4)
	wolf.max_hp = 400.0
	wolf.hp = 400.0
	await wait(0.3)
	wolf.set_physics_process(false)
	await still("fight_1_ready")
	await tap("attack")
	await wait(0.13)
	await still("fight_2_hit1")
	await wait(0.5)
	await tap("attack"); await wait(0.36); await tap("attack"); await wait(0.36); await tap("attack")
	await wait(0.21)
	await still("fight_3_hit3")
	await wait(0.6)
	await tap("heavy")
	await wait(0.36)
	await still("fight_4_heavy")
	await wait(0.6)
	# 敵の番：合図が光った瞬間と、当たった瞬間
	wolf.set_physics_process(true)
	var t := 0.0
	while t < 6.0 and wolf._tell() < 0.5:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	await still("fight_5_tell")
	var hp0 := p.hp
	t = 0.0
	while t < 2.0 and p.hp >= hp0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	await wait(0.05)
	await still("fight_6_hurt")
	print("FIGHT_LOOK done tell_wait=%.2f hp %.0f → %.0f" % [t, hp0, p.hp])
	get_tree().quit()


## 立体から作った主人公（tools/art3d/anims.py）：動きが全部あるか、大剣で動きが変わるか、写真
func hero3d() -> void:
	var ng := []
	Air.enabled = false
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	var sf := p.sprite.sprite_frames
	for a in ["idle", "run", "sprint", "dash", "jump", "jump2", "fall", "land", "roll", "attack1", "attack2", "attack3", "heavy", "attack1_g", "attack2_g", "attack3_g", "heavy_g",
			"guard", "guard_walk", "hurt", "death", "heal", "get", "rest", "charge", "aim", "throw", "plunge"]:
		if not sf.has_animation(a):
			ng.append("動きが無い：" + a)
	# 攻撃の絵の長さが、攻撃の時間（ATTACKS）と合っている
	for a in ["attack1", "attack2", "attack3", "heavy"]:
		for an in [a, a + "_g"]:
			var len := sf.get_frame_count(an) / sf.get_animation_speed(an)
			if absf(len - Player.ATTACKS[a]["time"]) > 0.03:
				ng.append("%s の長さ %.2f が、攻撃の時間 %.2f と合わない" % [an, len, Player.ATTACKS[a]["time"]])
	await shot("hero3d_idle")
	hold("move_right", true)
	await wait(0.4)
	await shot("hero3d_run")
	hold("move_right", false)
	await wait(0.3)
	await tap("attack")
	await wait(0.13)
	if p.sprite.animation != "attack1":
		ng.append("ふつうの剣の攻撃が attack1 でない：%s" % p.sprite.animation)
	await shot("hero3d_attack")
	await wait(0.7)
	await tap("heavy")
	await wait(0.40)
	await shot("hero3d_heavy")
	await wait(0.8)
	hold("guard", true)
	await wait(0.3)
	await shot("hero3d_guard")
	hold("guard", false)
	await tap("jump")
	await wait(0.2)
	await shot("hero3d_jump")
	await wait(0.9)
	# 大剣に持ちかえると、体ごとふる動きになる
	Game.equipped["weapon"] = "knight_sword"
	Game.equipment_changed.emit()
	await wait(0.3)
	await tap("attack")
	await wait(0.16)
	if p.sprite.animation != "attack1_g":
		ng.append("大剣の攻撃が attack1_g でない：%s" % p.sprite.animation)
	await shot("hero3d_great")
	await wait(0.7)
	print("HERO3D NG=", ng)
	get_tree().quit()


## 主人公の動きのつなぎ：攻撃のあとの戻り・ゆるい連撃・ふり向き・左向きの絵（剣は右手のまま）
func hero_turn() -> void:
	var ng := []
	Air.enabled = false
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	var sf := p.sprite.sprite_frames
	for a in ["attack1", "attack2", "attack3", "heavy"]:
		for an in [a + "_r", a + "_g_r"]:
			if not sf.has_animation(an):
				ng.append("戻りの動きが無い：" + an)
	if not sf.has_animation("turn"):
		ng.append("ふり向きの動きが無い")
	var tex_of := func() -> Texture2D: return (sf.get_frame_texture("idle", 0) as AtlasTexture).atlas
	if tex_of.call() != Game.hero_texture(Game.equipped, false):
		ng.append("はじめの絵が 右向き用でない")
	# ---- 攻撃のあと：立ち姿へ戻る絵をはさむ
	await tap("attack")
	await wait(0.42)
	if p.sprite.animation != "attack1_r":
		ng.append("ふり終わりに 戻りの絵が出ない：%s（状態 %d）" % [p.sprite.animation, p.state])
	await shot("turn_recover_a")
	await wait(0.12)
	await shot("turn_recover_b")
	await wait(0.4)
	if p.sprite.animation != "idle":
		ng.append("戻りのあと 立ち姿にならない：%s" % p.sprite.animation)
	# ---- 連撃：ふり終わってから押しても つながる（0.5秒まで）。写真をとる時（画面あり）は時間がかかるので とばす
	if DisplayServer.get_name() == "headless":
		await tap("attack")
		await wait(0.55)            # 1段目は 0.38秒。ふり終わって 0.17秒あと
		await tap("attack")
		await wait(0.08)
		if p._attack != "attack2" or p.state != Player.State.ATTACK:
			ng.append("ふり終わってから押した攻撃が 2段目にならない：%s" % p._attack)
		await wait(0.6)             # 2段目が終わって 0.3秒あと
		await tap("attack")
		await wait(0.08)
		if p._attack != "attack3" or p.state != Player.State.ATTACK:
			ng.append("3段目に つながらない：%s" % p._attack)
		await wait(1.4)
		await tap("attack")
		await wait(0.08)
		if p._attack != "attack1":
			ng.append("間をあけたのに 1段目にもどらない：%s" % p._attack)
		# ふっている間の早い時に押しても、消えずに つながる
		await wait(1.2)
		await tap("attack")
		await wait(0.02)
		await tap("attack")
		await wait(0.5)
		if p._attack != "attack2":
			ng.append("ふり始めに押した攻撃が 2段目にならない：%s" % p._attack)
		await wait(1.2)
	# ---- ふり向き：体を回す絵をはさんで、左向き用の絵に変わる
	hold("move_left", true)
	await wait(0.05)
	if p.sprite.animation != "turn" or p.facing != -1:
		ng.append("ふり向きの絵が出ない：%s 向き %d" % [p.sprite.animation, p.facing])
	if tex_of.call() != Game.hero_texture(Game.equipped, true):
		ng.append("左を向いたのに 左向き用の絵でない")
	await shot("turn_l_a")
	await wait(0.05)
	await shot("turn_l_b")
	await wait(0.05)
	await shot("turn_l_c")
	await wait(0.2)
	if p.sprite.animation != "run":
		ng.append("ふり向きのあと 走りにならない：%s" % p.sprite.animation)
	await shot("turn_l_run")
	hold("move_left", false)
	await wait(0.5)
	await shot("turn_l_idle")
	await tap("attack")
	await wait(0.2)
	await shot("turn_l_attack")
	await wait(0.8)
	hold("guard", true)
	await wait(0.3)
	await shot("turn_l_guard")
	hold("guard", false)
	await wait(0.2)
	hold("move_right", true)
	await wait(0.07)
	if p.sprite.animation != "turn" or p.facing != 1 or tex_of.call() != Game.hero_texture(Game.equipped, false):
		ng.append("右へのふり向きがおかしい：%s 向き %d" % [p.sprite.animation, p.facing])
	await shot("turn_r_a")
	await wait(0.06)
	await shot("turn_r_b")
	hold("move_right", false)
	await wait(0.5)
	# 攻撃しながら向きを変えた時は、ふり向きの絵をはさまない（すぐ ふる）
	hold("move_left", true)
	await tap("attack")
	await wait(0.05)
	hold("move_left", false)
	if p.state != Player.State.ATTACK or not String(p.sprite.animation).begins_with("attack"):
		ng.append("向きを変えながらの攻撃が出ない：%s" % p.sprite.animation)
	await wait(0.8)
	print("HERO_TURN NG=", ng)
	get_tree().quit()


## 足もとの影（scripts/world/ground_shadows.gd）：主人公と敵が 地面に ちゃんと立って見えるか。
## 写真（画面あり）：立ち・走り・ジャンプ中。  引数：feet_look [主人公を右へ ずらす量]
func feet_look() -> void:
	var ng := []
	Air.enabled = false
	await start_level()
	await wait(3.0)
	var p := player()
	var fargs := OS.get_cmdline_user_args()
	p.global_position.x += float(fargs[1]) if fargs.size() > 1 else 330.0
	p.camera.reset_smoothing()
	await wait(0.5)
	for e in get_tree().get_nodes_in_group("enemies"):
		if absf((e as Node2D).global_position.x - p.global_position.x) < 500.0:
			e.queue_free()
	await wait(0.1)
	var made := []
	for a in [["skeleton", 44.0], ["wolf", -52.0], ["spider", 96.0], ["orc", -110.0]]:
		var e: Enemy = load("res://scenes/enemies/%s.tscn" % a[0]).instantiate()
		get_tree().current_scene.add_child(e)
		e.global_position = p.global_position + Vector2(a[1], -6)
		e.sight_range = 0.0
		made.append(e)
	await wait(0.8)
	for e in made:
		e.set_physics_process(false)
	var lv := get_tree().current_scene
	var gs: GroundShadows = lv.get_node_or_null("GroundShadows")
	if gs == null:
		ng.append("影の層 GroundShadows が無い")
	elif lv.has_node("Enemies") and gs.get_index() > lv.get_node("Enemies").get_index():
		ng.append("影の層が 敵より後ろ（手前）にある")
	if gs != null:
		var space := gs.get_world_2d().direct_space_state
		for b in [p] + made:
			var box := GroundShadows.foot_box(b)
			var q := PhysicsRayQueryParameters2D.create(Vector2(box.get_center().x, box.position.y - 7.0), Vector2(box.get_center().x, box.position.y + 96.0), GroundShadows.MASK)
			var hit := space.intersect_ray(q)
			var gap: float = (hit.position.y - box.position.y) if not hit.is_empty() else 999.0
			print("FEET %s 足の下の線=%.1f 地面=%.1f（すきま %.1f） はば=%.0f" % [b.name, box.position.y, box.position.y + gap, gap, box.size.x])
			if b.is_on_floor() and gap > 2.5:
				ng.append("%s：床に立っているのに 地面まで %.1f ドットある" % [b.name, gap])
	if absf(p.sprite.offset.y + 39.0) > 0.01:
		ng.append("主人公の絵の高さが −39 でない：%.1f" % p.sprite.offset.y)
	await still("feet_1")
	Input.action_press("move_right")
	await wait(0.45)
	Input.action_release("move_right")
	await still("feet_2_run")
	await wait(0.4)
	await tap("jump")
	await wait(0.28)
	await still("feet_3_jump")
	print("FEET done NG=", ng)


## 装備の重ね絵（立体の主人公）：いくつかの組み合わせを作って、ならべた絵を /tmp/shots/hero_layers_r.png・_l.png に出す。
## 頭なしでも回る（絵は ゲームの中で重ねた物を そのまま保存する）。引数：hero_layers [r|l|rl]
func hero_layers() -> void:
	var ng := []
	Game.new_game()
	Game.go_dev_room()
	await wait(1.0)
	var p := player()
	var sf := p.sprite.sprite_frames
	var fargs := OS.get_cmdline_user_args()
	var sides: String = fargs[1] if fargs.size() > 1 else "rl"
	var sets := [
		{},
		{"weapon": "bone_sword", "shield": "bone_shield", "helmet": "bone_helm", "armor": "bone_armor", "shoes": "hide_shoes", "accessory": "ash_cape"},
		{"weapon": "iron_sword", "shield": "iron_shield", "helmet": "iron_helm", "armor": "iron_armor", "shoes": "iron_boots"},
		{"weapon": "fang_dagger", "shield": "hide_shield", "helmet": "hide_hood", "armor": "leather_armor", "shoes": "wolf_shoes", "accessory": "petal_cape"},
		{"weapon": "iron_sword", "shield": "bone_shield", "armor": "silk_robe", "shoes": "silk_shoes", "accessory": "silk_cape"},
	]
	var cells := [["idle", 0], ["run", 2], ["attack1", 3], ["attack3", 4], ["heavy", 5], ["guard", 0], ["sprint", 2], ["roll", 2], ["turn", 2], ["heal", 3]]
	for side in sides:
		var left: bool = side == "l"
		var out_img := Image.create_empty(256 * cells.size(), 192 * sets.size(), false, Image.FORMAT_RGBA8)
		out_img.fill(Color(0.27, 0.27, 0.33))
		var base: Image = null
		for si in sets.size():
			Game._hero_cache.clear()
			Game._hero_cache_order.clear()
			var t0 := Time.get_ticks_msec()
			var tex := Game.hero_texture(sets[si], left)
			var ms := Time.get_ticks_msec() - t0
			var img := tex.get_image()
			print("LAYERS %s set%d %d ms size=%s" % [side, si, ms, img.get_size()])
			if img.get_size() != Vector2i(4096, 4032):
				ng.append("%s set%d：絵の大きさが 4096×4032 でない %s" % [side, si, img.get_size()])
				continue
			if tex.get_size() != Vector2(2048, 2016):
				ng.append("%s set%d：見かけの大きさが 2048×2016 でない" % [side, si])
			if si == 0:
				base = img
			elif base != null and img.get_data() == base.get_data():
				ng.append("%s set%d：装備を変えても 絵が同じ" % [side, si])
			if ms > 1500:
				ng.append("%s set%d：重ねるのに %d ms かかった" % [side, si, ms])
			for ci in cells.size():
				var an: String = cells[ci][0]
				if not sf.has_animation(an):
					continue
				var at := sf.get_frame_texture(an, mini(cells[ci][1], sf.get_frame_count(an) - 1)) as AtlasTexture
				var reg := Rect2i(Vector2i(at.region.position * 2.0), Vector2i(at.region.size * 2.0))
				out_img.blend_rect(img, reg, Vector2i(256 * ci, 192 * si))
		out_img.save_png("/tmp/shots/hero_layers_%s.png" % side)
	print("LAYERS done NG=", ng)


## 装備の見た目を ゲームの画面で写す（立体の主人公の重ね絵）。右向き・左向き・攻撃の3枚。引数：gear_photo [組の番号 0〜2]
func gear_photo() -> void:
	Air.enabled = false
	await start_level()
	await wait(2.5)
	var p := player()
	var fargs := OS.get_cmdline_user_args()
	var sets := [
		{"weapon": "bone_sword", "shield": "bone_shield", "helmet": "bone_helm", "armor": "bone_armor", "shoes": "hide_shoes", "accessory": "ash_cape"},
		{"weapon": "iron_sword", "shield": "iron_shield", "helmet": "iron_helm", "armor": "iron_armor", "shoes": "iron_boots"},
		{"weapon": "fang_dagger", "shield": "hide_shield", "helmet": "hide_hood", "armor": "leather_armor", "shoes": "wolf_shoes", "accessory": "petal_cape"},
	]
	var pick: Dictionary = sets[clampi(int(fargs[1]) if fargs.size() > 1 else 0, 0, sets.size() - 1)]
	for k in pick:
		Game.equipped[k] = pick[k]
	Game.equipment_changed.emit()
	p.global_position.x += 330.0
	p.camera.reset_smoothing()
	await wait(0.5)
	for e in get_tree().get_nodes_in_group("enemies"):
		if absf((e as Node2D).global_position.x - p.global_position.x) < 500.0:
			e.queue_free()
	await wait(0.3)
	await still("gear_1_right")
	await tap("move_left", 0.25)
	await wait(0.4)
	await still("gear_2_left")
	await tap("attack")
	await wait(0.16)
	await still("gear_3_attack_left")
	print("GEAR done left=", p._sheet_left, " keys=", Game._hero_cache.keys())


## かがり火のそばの野営（旅の鍛冶屋と魔導士）：火がともると現れ、話しかけると その場で画面が開く
func camp_look() -> void:
	var ng := []
	await start_level()
	await wait(2.0)
	var p := player()
	var args := OS.get_cmdline_user_args()
	var want: String = args[1] if args.size() > 1 else "forest_3"
	var fire: Node2D = null
	Game.owned.append("bone_sword")      # 剣が無いと 鍛冶場から出られない（smith_guide）
	Game.collected.append_array([Game.FORGE_OPEN, ThornWall.ID])      # 入口は 2個めの かがり火のイベントで ひらく（forge_event）
	for b in get_tree().get_nodes_in_group("bonfires"):
		if b.bonfire_id == want:
			fire = b
	if fire == null:
		print("camp_look NG=[かがり火が無い]")
		get_tree().quit()
		return
	var warp := fire.get_node_or_null("Warp") as Node2D
	if warp == null or fire.get_node_or_null("Camp") != null:
		print("camp_look NG=[転移の石が無い・野営が残っている]")
		get_tree().quit()
		return
	p.global_position = fire.global_position + Vector2(-60, -2)
	p.camera.reset_smoothing()
	fire._set_lit(false)
	await wait(0.5)
	if warp.visible:
		ng.append("火の無い時に 見えている")
	p.global_position = fire.global_position + Vector2(WarpZone.WARP_X, -2)
	await wait(0.4)
	if p.interact_target != null and p.interact_target.name == "Door":
		ng.append("火の無い時に 飛べる")
	p.global_position = fire.global_position + Vector2(-20, -2)
	await shot("camp_1_unlit")
	fire._set_lit(true)
	await wait(WarpZone.FADE + 0.6)
	if not warp.visible or warp.modulate.a < 0.99:
		ng.append("火がともっても 現れない")
	var q := PhysicsRayQueryParameters2D.create(warp.global_position + Vector2(0, -12), warp.global_position + Vector2(0, 12), 1)
	var hit := get_viewport().world_2d.direct_space_state.intersect_ray(q)
	if hit.is_empty() or absf(hit["position"].y - warp.global_position.y) > 1.0:
		ng.append("地面から ずれている")
	await still("camp_2_lit")
	p.global_position = fire.global_position + Vector2(WarpZone.WARP_X, -2)
	await wait(0.5)
	if p.interact_target == null or p.interact_target.name != "Door":
		ng.append("転移の石を 調べられない")
	else:
		print("prompt ", p.interact_target.get_prompt())
		await still("camp_3_on_stone")
		await tap("interact")
		await wait(4.0)
		if Game.level_path != Game.SMITH_ROOM:
			ng.append("鍛冶場へ 飛ばない")
		else:
			await shot("camp_4_room")
			p = player()
			var out: Node = null
			for n in get_tree().current_scene.find_children("*", "Area2D", true, false):
				if n.get_script() == load("res://scripts/world/smith_exit.gd"):
					out = n
			if out == null:
				ng.append("帰り道が無い")
			else:
				print("exit prompt ", out.get_prompt())
				out.interact(p)
				await wait(4.0)
				p = player()
				var back: Node2D = null
				for b in get_tree().get_nodes_in_group("bonfires"):
					if b.bonfire_id == want:
						back = b
				if Game.level_path == Game.SMITH_ROOM or back == null or p.global_position.distance_to(back.global_position) > 80.0:
					ng.append("もとの かがり火へ もどらない")
				await shot("camp_5_back")
	print("camp_look NG=", ng)
	get_tree().quit()

func kill_look() -> void:
	var ng := []
	await start_level()
	await wait(1.5)
	var p := player()
	var foe: Enemy = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and not e is Boss and not e.flying and e.scene_file_path.get_file() == "wolf.tscn":
			foe = e
			break
	if foe == null:
		print("kill_look NG=[狼がいない]")
		get_tree().quit()
		return
	p.global_position = foe.global_position + Vector2(-26, -2)
	p.camera.reset_smoothing()
	foe.hp = 1.0
	foe.sight_range = 0.0
	await wait(0.3)
	var before := get_tree().get_nodes_in_group("enemies").size()
	await tap("attack")
	for i in 40:
		await get_tree().physics_frame
		if foe.hp <= 0.0:
			break
	if foe.hp > 0.0:
		ng.append("倒せなかった")
	var fx := get_tree().current_scene.find_children("*", "Node2D", true, false).filter(func(n): return n is KillFx)
	if fx.is_empty():
		ng.append("光が出ない")
	Engine.time_scale = 1.0
	await still("kill_1")
	await wait(0.12)
	await still("kill_2")
	await wait(0.2)
	await still("kill_3")
	print("kill_look NG=", ng, " foes ", before)
	get_tree().quit()


## 弓：矢が まっすぐ飛び、決まった長さで落ちて地面に刺さるか。矢の種類で色が変わるか
func bow_look() -> void:
	var ng := []
	await start_level()
	await wait(1.5)
	var p := player()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	Game.subs = {"bow": 1}
	Game.sub_equipped = "bow"
	var kinds := ["arrow_bone", "arrow_iron", "arrow_silk"]
	for n in (1 if OS.get_cmdline_user_args().has("short") else 3):
		Game.materials = {}
		Game.materials[kinds[n]] = 30
		p.stamina = 100.0
		p.tools._cool = 0.0
		p._set_facing(1)
		await wait(0.4)
		var x0 := p.global_position.x
		await tap("sub")
		if n == 0:                  # つがえる → 引く → 放す → 下ろす
			for k in 4:
				await wait([0.10, 0.10, 0.10, 0.16][k])
				if k == 0 and p.sprite.animation != "bow":
					ng.append("弓の動きが出ない")
				await still("bow_0_%d" % k)
		var arrow: SubFx = null
		var far := 0.0
		var drop := 0.0
		var y0 := 0.0
		var seen := false
		var fell := false
		for i in 240:
			await get_tree().physics_frame
			for c in p.get_parent().get_children():
				if c is SubFx and c.kind == "arrow" and arrow == null:
					arrow = c
					seen = true
					y0 = c.global_position.y
			if arrow != null and is_instance_valid(arrow):
				far = arrow.global_position.x - x0
				drop = arrow.global_position.y - y0
				if n == 0 and i == 30:
					await still("bow_1_fly")
				if n == 0 and drop > 6.0 and not fell:
					fell = true
					await still("bow_2_fall")
			elif seen:
				break
		var stuck := p.get_parent().get_children().filter(func(c): return c is SubFx and c.kind == "arrow_stuck" and c.arrow == kinds[n])
		print("bow ", kinds[n], " far ", snappedf(far, 1.0), " drop ", snappedf(drop, 1.0), " stuck ", stuck.size())
		if not seen:
			ng.append("矢が出ない")
		elif far < 170.0 or far > 300.0:
			ng.append("%s 飛んだ長さが変 %d" % [kinds[n], far])
		elif stuck.is_empty():
			ng.append("%s 地面に刺さらない" % kinds[n])
		if n == 0:
			await still("bow_3_stuck")
	print("bow_look NG=", ng)
	get_tree().quit()


## 崖の端：つかまる → 登る／はなす。森の地面から、登れる壁をさがして両向きで試す
func ledge_look() -> void:
	var ng := []
	await start_level()
	await wait(1.5)
	var p := player()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	p._invincible = 0.0
	var ground: TileMapLayer = get_tree().current_scene.find_child("Ground", true, false)
	var solid := func(c: Vector2i) -> bool:
		var td := ground.get_cell_tile_data(c)
		return td != null and td.get_collision_polygons_count(0) > 0
	var found := {1: 0, -1: 0}
	var tried := {1: 0, -1: 0}
	for c: Vector2i in ground.get_used_cells():
		for dir in [1, -1]:
			if tried[dir] >= 6 or not solid.call(c) or not solid.call(c + Vector2i(0, 1)) or not solid.call(c + Vector2i(0, 2)):
				continue
			var ok := true
			for y in range(-4, 1):
				ok = ok and not solid.call(c + Vector2i(0, y - 1)) and not solid.call(c + Vector2i(dir, y - 1))
			for y in range(-3, 6):
				ok = ok and not solid.call(c + Vector2i(-dir, y)) and not solid.call(c + Vector2i(-2 * dir, y))
			if not ok:
				continue
			tried[dir] += 1
			var at := ground.to_global(ground.map_to_local(c)) + Vector2(-dir * 8.0, -8.0)      # 角
			p._enter(Player.State.FREE)
			p._ledge_wait = 0.0
			p.velocity = Vector2.ZERO
			p._set_facing(dir)
			p._off_dir = dir
			p._off_y = at.y + 22.0
			p.global_position = at + Vector2(-dir * 9.0, 22.0)
			p.camera.reset_smoothing()
			var key := "move_right" if dir > 0 else "move_left"
			Input.action_press(key)
			if tried[dir] == 1:                # 歩いて降りた時は つかまらない
				p._jumped = false
				for i in 40:
					await get_tree().physics_frame
					if p.state == Player.State.LEDGE:
						ng.append("歩いて降りたのに つかまった")
						break
				p._enter(Player.State.FREE)
				p._ledge_wait = 0.0
				p.velocity = Vector2.ZERO
				p.global_position = at + Vector2(-dir * 9.0, 22.0)
			p._jumped = true
			var held := false
			for i in 40:
				await get_tree().physics_frame
				if p.state == Player.State.LEDGE:
					held = true
					break
			if held and found[dir] == 0:
				await still("ledge_%s_1" % ("r" if dir > 0 else "l"))
			if held:
				for i in 60:
					await get_tree().physics_frame
					if found[dir] == 0 and p._ledge_climb and i in [22, 32]:
						await still("ledge_%s_%d" % ["r" if dir > 0 else "l", i])
					if p.state == Player.State.FREE:
						break
			Input.action_release(key)
			await wait(0.1)
			var top: bool = p.is_on_floor() and absf(p.global_position.y - at.y) < 3.0
			print("ledge ", c, " dir ", dir, " held ", held, " top ", top, " off ", (p.global_position - at).round())
			if held and top:
				found[dir] += 1
			elif held:
				ng.append("%s 登れない" % c)
	print("ledge_look NG=", ng, " found ", found, " tried ", tried)
	get_tree().quit()


## ほら穴の中から見た出口3つを写す（入口の まん中に 浮いた物がないか）
func cave_mouths() -> void:
	await start_level()
	await wait(1.0)
	for w in get_tree().get_nodes_in_group("side_ways"):
		if String(w.way_id).ends_with("_in"):
			var at: Vector2 = w.global_position
			print("mouth ", w.way_id, " ", at)
			for n in get_tree().current_scene.find_children("*", "Node2D", true, false):
				if n.global_position.distance_to(at + Vector2(0, -16)) < 40.0:
					print("   near ", n.name, " ", n.get_class(), " ", n.global_position - at)
			await tele(at.x / 16.0 + (3.0 if String(w.way_id) == "cave_0_in" else -3.0), at.y / 16.0 - 1.0)
			await wait(0.6)
			await shot(String(w.way_id))
	print("cave_mouths NG=[]")
	get_tree().quit()


## 宝箱（loot）：中身が飛び出す → 拾うと入る。拾わずに離れても入る
func chest_spill() -> void:
	await start_level()
	var ng := []
	var p := player()
	p._invincible = 9999.0
	var boxes := get_tree().current_scene.find_children("*", "Chest", true, false).filter(func(c): return String(c.content).begins_with("loot:"))
	for i in boxes.size():
		var c: Chest = boxes[i]
		c.guard_group = ""
		await tele(c.global_position.x / 16.0 - 2.0, c.global_position.y / 16.0 - 0.5)
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.global_position.distance_to(c.global_position) < 400.0:
				e.queue_free()
		await wait(0.5)
		var gold := Game.gold
		c.interact(p)
		for k in 3:
			await wait(0.3)
			if i == 0:
				await shot("spill_%d" % k)
		await wait(1.5)
		if i == 0:
			await shot("spill_3")
		var ds := get_tree().get_nodes_in_group("loot")
		print("SPILL ", c.content, " 落ちた物=", ds.map(func(d): return [d.label(), (d.global_position - c.global_position).round()]), " 持ち物=", Game.gold - gold)
		if ds.is_empty() or Game.gold != gold:
			ng.append("drop %s" % c.content)
		if ds.is_empty():
			continue
		if i == 0:          # 拾わずに離れる
			for d in ds:
				d.queue_free()
			await wait(0.1)
		else:
			ds[0].interact(p)
		await wait(0.6)
		if Game.gold - gold < int(c.content.split(":")[1]) or Game.material_count(c.content.split(":")[2]) <= 0:
			ng.append("get %s" % c.content)
		if not get_tree().get_nodes_in_group("loot").is_empty():
			ng.append("left %s" % c.content)
	print("chest_spill NG=", ng)
	get_tree().quit()


## 小道の出入り：丸く閉じて開く画面
func side_move() -> void:
	await start_level()
	var p := player()
	var w: SideWay = get_tree().get_nodes_in_group("side_ways").filter(func(x): return x.way_id == "hill_a")[0]
	await tele(w.global_position.x / 16.0 - 1.0, w.global_position.y / 16.0 - 0.5)
	await wait(3.5)
	var from := p.global_position
	w.interact(p)
	for k in 6:
		await wait(0.25)
		await shot("side_%d" % k)
	await wait(1.0)
	print("side_move NG=", [] if p.global_position.distance_to(from) > 1000.0 and p.controllable and p._invincible == 0.0 and p.visuals.modulate == Color.WHITE and not Game.mover.busy else ["move"])
	get_tree().quit()


## 難しさ：普通は 受けるダメージと攻撃のスタミナが3割少ない。タイトルと一時停止で変えられ、読み直しても残る
func difficulty() -> void:
	var ng := []
	var before := Game.difficulty
	var got := {}
	for d in ["hard", "normal", "easy"]:
		Game.difficulty = d
		await start_level()
		await wait(1.0)
		var p := player()
		p._invincible = 0.0
		var hp: float = p.hp
		p.take_hit(20.0, p.global_position.x + 20.0)
		got[d] = [hp - p.hp]
		await wait(1.5)
		p.stamina = Game.max_stamina()
		p._start_attack("attack1")
		got[d].append(Game.max_stamina() - p.stamina)
		await wait(0.8)
	print("DIFF ", got)
	for i in 2:
		if absf(got.normal[i] / got.hard[i] - 0.7) > 0.03 or absf(got.easy[i] / got.hard[i] - [0.45, 0.5][i]) > 0.03:
			ng.append("倍率 %d" % i)
	Game.difficulty = "easy"
	for k in ["pause", ""]:
		if k != "":
			tap(k, 0.1)
		else:
			var ev := InputEventKey.new()
			ev.physical_keycode = KEY_N
			ev.pressed = true
			Input.parse_input_event(ev)
		await get_tree().create_timer(0.3, true).timeout
	if Game.difficulty != "normal":
		ng.append("一時停止")
	await shot("diff_pause")
	Game.difficulty = "hard"
	Game.load_settings()
	if Game.difficulty != "normal":
		ng.append("設定が残らない")
	get_tree().paused = false
	Game.go_to_title()
	await wait(0.6)
	var t = get_tree().current_scene
	for i in t._items.size():
		if t._items[i]["id"] == "level":
			t._index = i
	t._refresh()
	tap("interact", 0.1)
	await wait(0.3)
	if Game.difficulty != "hard":
		ng.append("タイトル1")
	tap("interact", 0.1)
	await wait(0.3)
	await shot("diff_title")
	if Game.difficulty != "easy":
		ng.append("タイトル")
	Game.difficulty = before
	Game.save_settings()
	print("difficulty NG=", ng)
	get_tree().quit()


## キーの案内：ふつうの画面・持ち物が多いとき・ボス戦・一時停止・消したとき
func key_guide() -> void:
	var ng := []
	Game.key_guide = true
	await start_level()
	var p := player()
	p._invincible = 9999.0
	await wait(3.5)
	Input.action_press("guard")
	await wait(0.3)
	await shot("keys_plain")
	Input.action_release("guard")
	for id in ["bow", "knife"]:
		Game.give_sub(id)
	for id in ["fire_ball", "heal"]:
		Game.learn_spell(id)
	Game.gold = 1234
	Game.souls = 5678
	var hud: Hud = get_tree().current_scene.find_children("*", "Hud", true, false)[0]
	var boss := get_tree().get_first_node_in_group("boss") as Boss
	hud.show_boss(boss)
	hud._show_loot("骨片＋4　獣の牙＋2")
	Input.action_press("attack")
	Input.action_press("move_right")
	await wait(0.3)
	await shot("keys_full")
	Input.action_release("attack")
	Input.action_release("move_right")
	hud.hide_boss()
	tap("pause", 0.1)
	await get_tree().create_timer(0.3, true).timeout
	await shot("keys_pause")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_K
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().create_timer(0.3, true).timeout
	if Game.key_guide or hud._keys.visible:
		ng.append("K で消えない")
	Game.key_guide = true
	Game.load_settings()
	if Game.key_guide:
		ng.append("設定が残らない")
	tap("pause", 0.1)
	await wait(0.4)
	if hud._purse.position.y != 0.0:
		ng.append("お金の場所")
	await shot("keys_off")
	Game.toggle_key_guide()
	Game.go_to_title()
	await wait(0.6)
	await shot("keys_title")
	get_tree().current_scene._help.visible = true
	await wait(0.2)
	await shot("keys_help")
	print("key_guide NG=", ng)
	get_tree().quit()


## キーの案内だけ消した画面（ボタンの案を重ねる下絵）
func guide_bg() -> void:
	await start_level()
	var p := player()
	p._invincible = 9999.0
	Game.give_sub("bow")
	Game.learn_spell("fire_ball")
	await tele(46, 62)
	var hud: Hud = get_tree().current_scene.find_children("*", "Hud", true, false)[0]
	hud._keys.modulate.a = 0.0
	await wait(5.0)
	hud._banner.visible = false
	await wait(0.1)
	await shot("guide_bg")
	get_tree().quit()


## ボタンの見た目（UiSkin.button・KeyLine）の写真：ゲームの中の画面（buttons_a）と、タイトルなど（buttons_b）
func buttons_a() -> void:
	RenderingServer.render_loop_enabled = false
	await start_level()
	await wait(2.5)
	Game.materials = {"bone": 14, "fang": 6, "iron": 3, "hide": 1, "steel": 2}
	Game.souls = 4975
	Game.gold = 16530
	Game.give_sub("bow")
	Game.learn_spell("fire_ball")
	await wait(4.0)
	await tap("pause")
	await wait(0.3)
	await shot("bt_pause")
	await tap("pause")
	await wait(0.2)
	await tap("inventory")
	await wait(0.4)
	await shot("bt_inv")
	await tap("ui_right")
	await tap("ui_down")
	await wait(0.2)
	await shot("bt_inv2")
	await tap("roll")
	await wait(0.3)
	hold("ring_spell", true)
	await wait(0.6)
	await shot("bt_ring")
	hold("ring_spell", false)
	await wait(0.3)
	Game.open_world_map()
	await wait(0.4)
	await shot("bt_map")
	get_tree().get_first_node_in_group("world_map").queue_free()
	get_tree().paused = false
	print("BUTTONS_A NG=[]")
	get_tree().quit()


func buttons_b() -> void:
	RenderingServer.render_loop_enabled = false
	await start_level()
	await wait(2.0)
	Game.materials = {"bone": 14, "fang": 6, "iron": 3, "hide": 1, "steel": 2}
	Game.souls = 4975
	Game.gold = 16530
	Game.learn_spell("fire_ball")
	await wait(3.5)
	for kind in ["smith", "mage", "travel"]:
		var m := CanvasLayer.new()
		m.set_script(load("res://scripts/ui/%s_menu.gd" % kind))
		get_tree().current_scene.add_child(m)
		await wait(0.4)
		await shot("bt_" + kind)
		if kind == "smith":
			await tap("interact")
			await wait(0.5)
			await shot("bt_forge")
		m.queue_free()
		get_tree().paused = false
		await wait(0.1)
	Game.save_game()
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await wait(0.6)
	var t := get_tree().current_scene
	await shot("bt_title")
	t._show_slots(true)
	await wait(0.1)
	await shot("bt_slots")
	await tap("heavy")
	await wait(0.1)
	await shot("bt_ask")
	print("BUTTONS_B NG=[]")
	get_tree().quit()


## 防御のバリア：前に出る・構えている間 体力が減る・切れると割れて しばらく出せない・はなすと また出せる
func barrier() -> void:
	RenderingServer.render_loop_enabled = false
	var ng := []
	await start_level()
	await wait(3.0)
	var p := player()
	p.global_position.x += 230.0
	p.camera.reset_smoothing()
	await wait(0.4)
	hold("guard", true)
	await wait(0.4)
	await shot("barrier_full")
	if not p.guard_fx.visible or p.stamina >= Game.max_stamina():
		ng.append("バリアが出ない・体力が減らない %.1f" % p.stamina)
	p._use_stamina(20.0)
	p.take_hit(6.0, p.global_position.x + 20.0 * p.facing)
	await wait(0.03)
	await shot("barrier_hit")
	p.stamina = 50.0
	await wait(0.1)
	await shot("barrier_half")
	p.stamina = 18.0
	await wait(0.1)
	await shot("barrier_low")
	p.stamina = 0.5
	await wait(0.12)
	await shot("barrier_break")
	if p.state == Player.State.GUARD:
		ng.append("体力が切れても構えたまま")
	await wait(1.6)
	if p.state == Player.State.GUARD:
		ng.append("押しっぱなしで また出た")
	hold("guard", false)
	await wait(0.2)
	hold("guard", true)
	await wait(0.2)
	if p.state != Player.State.GUARD:
		ng.append("はなして押しても出ない")
	# 後ろからの攻撃は 守れない
	var hp0: float = p.hp
	p._invincible = 0.0
	p.take_hit(6.0, p.global_position.x - 20.0 * p.facing)
	if p.hp >= hp0:
		ng.append("後ろからも守れた")
	hold("guard", false)
	print("BARRIER NG=", ng)
	get_tree().quit()


## つかまれた時の「A 連打！」のしるし：這いずる屍と つかむ手。しるしが出る・連打で ふりほどける・はなれると消える
func mash_look() -> void:
	RenderingServer.render_loop_enabled = false
	var ng := []
	await start_level()
	await wait(3.0)
	var p := player()
	p.global_position.x += 230.0
	p.camera.reset_smoothing()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	for n in ["crawler", "hand"]:
		var e: Node2D = load("res://scenes/enemies/%s.tscn" % n).instantiate()
		get_tree().current_scene.get_node("Enemies").add_child(e)
		e.global_position = p.global_position + Vector2(62, -2)
		var held := false
		for i in 900:
			p.hp = Game.max_hp()
			await get_tree().physics_frame
			if n == "hand" and i % 200 == 120:      # つかみの技だけを出させる
				p._invincible = 0.0
				p.global_position = e.global_position + Vector2(-40, 0)
				e._set_facing(-1)
				e._mode = ""
				e._start_attack(e.attacks.filter(func(a): return a.anim == "grab")[0])
			if Enemy.holder == e:
				held = true
				break
		if not held:
			ng.append("%s がつかまない" % n)
			e.queue_free()
			continue
		await wait(0.3)
		if not is_instance_valid(MashMark._now):
			ng.append("%s しるしが出ない" % n)
		await shot("mash_%s_1" % n)
		for i in 3:
			await tap("attack", 0.03)
			await wait(0.03)
		await shot("mash_%s_2" % n)
		for i in 8:
			if Enemy.holder != e:
				break
			await tap("attack", 0.03)
			await wait(0.03)
		if Enemy.holder == e or p.hp < Game.max_hp() * 0.8 and n == "hand":
			ng.append("%s ふりほどけない" % n)
		await wait(0.5)
		if is_instance_valid(MashMark._now):
			ng.append("%s しるしが残る" % n)
		e.queue_free()
		await wait(1.0)
	print("MASH NG=", ng)
	get_tree().quit()


## 拾った物の知らせ（アイコン・名前・数の行）
func loot_log() -> void:
	RenderingServer.render_loop_enabled = false
	var ng := []
	await start_level()
	await wait(3.0)
	var hud: Hud = get_tree().current_scene.hud
	Game.give_loot({}, 61)
	await wait(0.3)
	Game.give_loot({"fang": 2}, 0)
	await wait(0.3)
	Game.give_loot({"fang": 1}, 0)
	await wait(0.4)
	if hud._log._rows.size() != 2 or hud._log._rows[1].n != 3:
		ng.append("まとめ %s" % [hud._log._rows])
	await shot("loot_1")
	Game.materials["arrow_bone"] = Items.ARROW_MAX
	Game.give_loot({"bone": 4, "iron": 1, "arrow_bone": 5}, 0)
	await wait(0.4)
	if hud._log.showing() != LootLog.MAX:
		ng.append("行の数 %d" % hud._log._rows.size())
	await shot("loot_2")
	for m in Items.MATERIALS:
		if Finds.pic("res://assets/icons/%s.png" % m) == null:
			ng.append("絵がない %s" % m)
	await shot("loot_3")
	await wait(2.1)
	await still("loot_4")
	await wait(2.6)
	if not hud._log._rows.is_empty():
		ng.append("消えない")
	# 拾う案内：ひとつの枠に全部
	var at: Vector2 = player().global_position + Vector2(260, 0)
	player().global_position = at
	player().camera.reset_smoothing()
	await wait(0.3)
	for list in [[["gold", 29], ["souls", 40], ["fang", 2]], [["gold", 120], ["fang", 2], ["bone", 3], ["iron", 1], ["hide", 2]]]:
		for g in list:
			LootDrop.spawn(get_tree().current_scene, player().global_position + Vector2(0, -20), g[0], g[1])
		await wait(1.6)
		if not hud._prompt_box.visible or hud._prompt.goods.size() != list.size():
			ng.append("案内 %s" % [hud._prompt.goods])
		await shot("loot_p%d" % list.size())
		await tap("interact")
		await wait(1.0)
		if hud._log.showing() != mini(list.size(), LootLog.MAX):
			ng.append("拾った行 %d" % hud._log.showing())
		await wait(5.0)
	print("LOOTLOG NG=", ng)
	get_tree().quit()


## 弓のため：G を長く押すほど、速く・遠く・強く飛ぶ。軌道の写真と数字
func bow_charge() -> void:
	RenderingServer.render_loop_enabled = false
	var ng := []
	await start_level()
	await wait(1.5)
	var p := player()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	Game.subs = {"bow": 1}
	Game.sub_equipped = "bow"
	var kinds := ["arrow_bone", "arrow_iron", "arrow_silk"]
	var fars := []
	var hits := []
	for n in 3:
		Game.materials = {kinds[n]: 30}
		p.stamina = 100.0
		p.tools._cool = 0.0
		p.sprite.speed_scale = 1.0
		p._set_facing(1)
		await wait(0.3)
		var x0 := p.global_position.x
		Input.action_press("sub")
		await wait([0.05, 0.85, 1.6][n])
		if n > 0:
			if p._cast_done:
				ng.append("押している間に 飛んだ")
			await still("bowc_hold_%d" % n)
		Input.action_release("sub")
		var arrow: SubFx = null
		var far := 0.0
		var path := ""
		var last := 0.0
		for i in 240:
			await get_tree().physics_frame
			if arrow == null:
				for c in p.get_parent().get_children():
					if c is SubFx and c.kind == "arrow":
						arrow = c
			elif not is_instance_valid(arrow):
				break
			else:
				far = arrow.global_position.x - x0
				last = arrow.damage / Items.ARROWS[kinds[n]]["power"]
				if i % 8 == 0:
					path += "(%d,%d) " % [far, arrow.global_position.y - p.global_position.y]
				if far > 90.0 and not path.contains("*"):
					path += "*"
					await still("bowc_fly_%d" % n)
		fars.append(far)
		hits.append(last)
		print("bow ", n, " far ", roundi(far), " dmg ", snappedf(last, 0.1), " ", path)
		await wait(0.1)
		await still("bowc_stuck_%d" % n)
		await wait(0.6)
	if not (fars[0] < fars[1] and fars[1] < fars[2]) or not (hits[0] < hits[1] and hits[1] < hits[2]):
		ng.append("ためても 伸びない %s %s" % [fars, hits])
	# 左向き・回避でやめる（矢は へらない）
	var left: int = Game.materials["arrow_silk"]
	p._set_facing(-1)
	p.tools._cool = 0.0
	p.stamina = 100.0
	Input.action_press("sub")
	await wait(0.7)
	await still("bowc_left")
	await tap("roll")
	Input.action_release("sub")
	await wait(0.1)
	if p.state != Player.State.ROLL or Game.materials["arrow_silk"] != left or p.sprite.speed_scale <= 0.0:
		ng.append("回避で やめられない %d %s" % [p.state, p.sprite.speed_scale])
	print("bow_charge NG=", ng)
	get_tree().quit()


## タイトルの字だけのメニューと「設定」
func title_look() -> void:
	RenderingServer.render_loop_enabled = false
	var ng := []
	Game.go_to_title()
	await wait(1.0)
	var title = get_tree().current_scene
	await shot("title_1")
	title._index = title._items.find_custom(func(it): return it["id"] == "setting")
	await tap("interact")
	await wait(0.2)
	if title._items[0]["id"] != "level":
		ng.append("設定が開かない")
	await shot("title_2")
	var was := Game.difficulty
	await tap("interact")
	if Game.difficulty == was:
		ng.append("難しさが変わらない")
	while Game.difficulty != was:
		Game.next_difficulty()
	await tap("roll")
	await wait(0.2)
	if title._setting or title._items[title._index]["id"] != "setting":
		ng.append("もどれない")
	print("TITLE NG=", ng)
	get_tree().quit()


## 空中ではスタミナがもどらない：走る → とぶ のくり返しで、いつか走れなくなる
func air_regen() -> void:
	RenderingServer.render_loop_enabled = false
	var ng := []
	await start_level()
	await wait(1.5)
	var p := player()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	p.stamina = 40.0
	p._regen_wait = 0.0
	await tap("jump")
	await wait(0.1)
	var s0 := p.stamina
	while not p.is_on_floor():
		await get_tree().physics_frame
		if p.stamina > s0 + 0.01 and not p.is_on_floor():
			ng.append("空中で もどった %f" % (p.stamina - s0))
			break
	await wait(0.3)
	if p.stamina <= s0:
		ng.append("地面で もどらない")
	print("AIR NG=", ng)
	get_tree().quit()


## 2個めの かがり火：転移の石が現れる演出 → 鍛冶場 → 骨の剣 → いばらの壁を切る
func forge_event() -> void:
	RenderingServer.render_loop_enabled = false
	var ng := []
	await start_level()
	await wait(2.0)
	var p := player()
	Game.owned = []
	Game.collected = []
	var fires := {}
	for b in get_tree().get_nodes_in_group("bonfires"):
		fires[b.bonfire_id] = b
	if fires["forest_1"].get_node("Warp").visible:
		ng.append("1個めに 石が出ている")
	var wall: Node2D = get_tree().get_first_node_in_group("thorn_walls")
	var fire: Node2D = fires["forest_2"]
	p.global_position = fire.global_position + Vector2(-10, -2)
	p.camera.reset_smoothing()
	await wait(0.6)
	if fire.get_node("Warp").visible:
		ng.append("火をつける前に 石が出ている")
	# 壁は まだ切れない・とびこえられない
	p.global_position = wall.global_position + Vector2(-40, -4)
	p._set_facing(1)
	await wait(0.4)
	await tap("attack")
	await wait(0.5)
	await shot("forge_0_wall")
	if wall._cut >= 0.0:
		ng.append("骨の剣なしで 切れた")
	Input.action_press("move_right")
	for i in 3:
		await tap("jump")
		await wait(0.5)
	Input.action_release("move_right")
	if p.global_position.x > wall.global_position.x:
		ng.append("壁を こえた")
	p.global_position = fire.global_position + Vector2(-10, -2)
	await wait(0.6)
	await tap("interact")
	await wait(2.2)
	await shot("forge_1_rise")
	await wait(1.9)
	await shot("forge_2_wake")
	await wait(1.6)
	await shot("forge_3_talk")
	for i in 2:
		await tap("interact")
		await wait(0.3)
		await tap("interact")
		await wait(1.6)
	await wait(1.2)
	await shot("forge_4_wall")
	var far: float = p.camera.offset.x
	await wait(1.0)
	if far < 100.0 or absf(p.camera.offset.x - far) > 1.0:
		ng.append("いばらを映したまま 止まっていない %s → %s" % [far, p.camera.offset.x])
	await tap("interact")
	await wait(0.2)
	await tap("interact")
	await wait(1.2)
	if absf(p.camera.offset.x - far) > 1.0:
		ng.append("言葉を閉じたら すぐ もどった")
	await shot("forge_4b_stay")
	await wait(1.7)
	await shot("forge_4c_back")
	if p.controllable or p.camera.offset.x < 10.0 or p.camera.offset.x > far - 10.0:
		ng.append("ゆっくり もどっていない %s" % p.camera.offset.x)
	await wait(2.2)
	if absf(p.camera.offset.x) > 1.0:
		ng.append("カメラが 主人公に もどらない")
	if not p.controllable or not Game.collected.has(Game.FORGE_OPEN) or not fire.get_node("Warp").visible:
		ng.append("演出が 終わらない %s" % [[p.controllable, Game.collected]])
	# 落ちた骨を拾う
	for i in 4:
		if p.interact_target is LootDrop:
			break
		Input.action_press("move_right")
		await wait(0.25)
		Input.action_release("move_right")
		await wait(0.1)
	await shot("forge_5_loot")
	await tap("interact")
	await wait(0.6)
	print("もちもの ", Game.materials, " お金 ", Game.gold, " 足りない ", Game.first_sword_short())
	if not Game.first_sword_short().is_empty():
		ng.append("素材が 足りない")
	if not Game.craft("bone_sword") or not Game.has_first_sword():
		ng.append("骨の剣が 作れない")
	p.global_position = wall.global_position + Vector2(-40, -4)
	p._set_facing(1)
	p.stamina = 100.0
	await wait(0.5)
	await wait(3.0)      # 札が消えるのを待つ
	await tap("attack")
	for i in 60:
		await get_tree().physics_frame
		if not is_instance_valid(wall) or wall._cut >= 0.12:
			break
	await shot("forge_6_cut")
	await wait(0.4)
	await shot("forge_7_fall")
	await wait(2.6)
	if is_instance_valid(wall) or not Game.collected.has(ThornWall.ID):
		ng.append("壁が 切れない")
	print("FORGE NG=", ng)
	get_tree().quit()


## 段差から落ちながら ふり向くと、端につかまるか。走って／歩いて 落ち、ふり向くまでの間（コマ）を変えて ためす
## 板・枝・動く床の端に つかまって登れるか。全部の板の端を ためして、表も出す
## board_look [ステージの道]（無ければ 森）
func board_look() -> void:
	var ng := []
	var args := OS.get_cmdline_user_args()
	await start_level()
	if args.size() > 1:
		Game.level_path = args[1]
		get_tree().change_scene_to_file(args[1])
	await wait(1.5)
	var p := player()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await wait(0.1)
	var space := p.get_world_2d().direct_space_state
	var ends := []       # [角, つかむ向き, 名前]
	for s in get_tree().current_scene.find_children("*", "CollisionShape2D", true, false):
		if s.one_way_collision and s.shape is RectangleShape2D and s.get_parent() is PhysicsBody2D:
			for dir in [1, -1]:
				ends.append([s.global_position + Vector2(-dir * s.shape.size.x / 2.0, -s.shape.size.y / 2.0), dir, str(s.get_parent().name), s.get_parent()])
				ends[-1].append(s.get_parent().to_local(ends[-1][0]))
	var ground: TileMapLayer = get_tree().current_scene.find_child("Ground", true, false)
	var thin := func(c: Vector2i) -> bool:
		var td := ground.get_cell_tile_data(c)
		return td != null and ground.tile_set.get_physics_layers_count() > 1 and td.get_collision_polygons_count(1) > 0
	for c: Vector2i in ground.get_used_cells():
		if thin.call(c):
			for dir in [1, -1]:
				if not thin.call(c - Vector2i(dir, 0)):
					ends.append([ground.to_global(ground.map_to_local(c)) + Vector2(-dir * 8.0, -8.0), dir, "tile", ground])
					ends[-1].append(ground.to_local(ends[-1][0]))
	var count := 0
	var climbed := 0
	for e in ends:
		var at: Vector2 = e[0]
		var dir: int = e[1]
		if e[3] is AnimatableBody2D:
			at = e[3].to_global(e[4])
		var down := space.intersect_ray(PhysicsRayQueryParameters2D.create(at + Vector2(-dir * 9.0, 2), at + Vector2(-dir * 9.0, 400), 9))
		var h: float = down["position"].y - at.y if not down.is_empty() else 999.0
		if not space.intersect_ray(PhysicsRayQueryParameters2D.create(at + Vector2(-dir * 9.0, -24), at + Vector2(-dir * 9.0, 40), 1)).is_empty():
			continue          # 横が すぐ壁か 地面
		count += 1
		var local: Vector2 = e[4]
		p._enter(Player.State.FREE)
		p._ledge_wait = 0.0
		p._jumped = true
		p.velocity = Vector2.ZERO
		p._set_facing(dir)
		p._off_dir = dir
		p._off_y = at.y
		p.global_position = at + Vector2(-dir * 9.0, 30.0)      # いちど 空中に出す
		for i in 3:
			await get_tree().physics_frame
		p._jumped = true
		p._off_dir = dir
		p.velocity = Vector2.ZERO
		at = e[3].to_global(local)
		p.global_position = at + Vector2(-dir * 9.0, 30.0)
		p.camera.reset_smoothing()
		Input.action_press("move_right" if dir > 0 else "move_left")
		var held := false
		for i in 30:
			await get_tree().physics_frame
			if p.state == Player.State.LEDGE:
				held = true
				break
		if held and climbed in [0, 5]:
			await still("board_%d_1" % climbed)
		for i in 75:
			await get_tree().physics_frame
			if held and climbed in [0, 5] and p._ledge_climb and i == 30:
				await still("board_%d_2" % climbed)
			if p.state != Player.State.LEDGE:
				break
		Input.action_release("move_right")
		Input.action_release("move_left")
		await wait(0.15)
		var up: bool = held and p.is_on_floor() and absf(p.global_position.y - e[3].to_global(local).y) < 3.0
		if up: climbed += 1
		print("BOARD %s 列 %.1f 行 %.1f 向き %d 高さ %.0f つかむ=%s 登る=%s" % [e[2], at.x / 16.0, at.y / 16.0, dir, h, held, up])
		if not up: ng.append("%s %.1f,%.1f %d" % [e[2], at.x / 16.0, at.y / 16.0, dir])
	# 板の まん中の下や、↓ を押している時は つかまらない
	print("BOARD %d / %d" % [climbed, count])
	print("BOARD NG=", ng)
	get_tree().quit()


func ledge_turn() -> void:
	var ng := []
	await start_level()
	await wait(1.0)
	var p := player()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var ground: TileMapLayer = get_tree().current_scene.find_child("Ground", true, false)
	var solid := func(c: Vector2i) -> bool:
		var td := ground.get_cell_tile_data(c)
		return td != null and td.get_collision_polygons_count(0) > 0
	var spots := []
	for c: Vector2i in ground.get_used_cells():
		for dir in [1, -1]:      # dir＝落ちていく向き
			var ok: bool = solid.call(c)
			for y in range(0, 6):
				ok = ok and solid.call(c + Vector2i(0, y)) and not solid.call(c + Vector2i(dir, y)) and not solid.call(c + Vector2i(2 * dir, y)) and not solid.call(c + Vector2i(3 * dir, y))
				ok = ok and ground.get_cell_source_id(c + Vector2i(dir, y)) < 0 and ground.get_cell_source_id(c + Vector2i(3 * dir, y)) < 0
			for x in range(-3, 4):
				for y in range(1, 5):
					ok = ok and not solid.call(c + Vector2i(x * dir, -y))
			for x in 3:
				ok = ok and solid.call(c + Vector2i(-x * dir, 0))
			if ok and not (c.x > 470 and c.x < 506 or c.x > 905 and c.x < 925):      # こわれた橋の所は 板に乗れるので のぞく
				spots.append([c, dir])
	spots.shuffle()
	spots = spots.slice(0, 5)
	var table := {}
	for s in spots:
		var dir: int = s[1]
		var at := ground.to_global(ground.map_to_local(s[0])) + Vector2(dir * 8.0, -8.0)
		for dash in [false, true]:
			for late in [2, 6, 10, 14, 18]:
				p._enter(Player.State.FREE)
				p._ledge_wait = 0.0
				p.velocity = Vector2.ZERO
				p.stamina = 100.0
				p.hp = 999.0
				p._set_facing(dir)
				p.global_position = at + Vector2(-dir * 34.0, -1.0)
				p.camera.reset_smoothing()
				await wait(0.1)
				var go := "move_right" if dir > 0 else "move_left"
				var back := "move_left" if dir > 0 else "move_right"
				if dash:
					Input.action_press("dash")
				Input.action_press(go)
				for i in 90:
					await get_tree().physics_frame
					if not p.is_on_floor():
						break
				for i in late:
					await get_tree().physics_frame
				Input.action_release(go)
				Input.action_press(back)
				var got := false
				for i in 40:
					await get_tree().physics_frame
					if p.state == Player.State.LEDGE:
						got = true
						break
				if got and not table.has("shot"):
					table["shot"] = 1
					await wait(0.3)
					if p._ledge_climb:
						ng.append("すぐ登ってしまう")
					await shot("ledge_turn")
				Input.action_release(back)
				Input.action_release("dash")
				var k := "%s%d" % ["走" if dash else "歩", late]
				table[k] = table.get(k, 0) + (1 if got else 0)
				if not got:
					print("だめ ", s, k, " ", p.global_position - at, " ", Ledge.find(p, -dir, true), " ", p._off_dir, p.facing, p._ledge_wait)
				await wait(0.05)
	print("ledge_turn ", spots.size(), "か所 ", table)
	for k in ["歩2", "歩6", "歩10", "走6", "走10"]:
		if table.get(k, 0) < spots.size():
			ng.append("%s %d" % [k, table.get(k, 0)])
	print("ledge_turn NG=", ng)
	get_tree().quit()


## しのび足：かがむ絵・速さ・枝のすり抜け・敵の気づき方
func sneak_look() -> void:
	var ng := []
	await start_level()
	await wait(2.0)
	var p := player()
	p.global_position.x += 90.0
	await wait(0.4)
	Input.action_press("ui_down")
	await wait(0.3)
	await shot("sneak_0")
	if not p.sneaking or p.get_node("Shape").shape.size.y > 20.0:
		ng.append("かがまない")
	Input.action_press("move_right")
	var x := p.global_position.x
	await wait(0.5)
	await shot("sneak_1")
	await wait(0.5)
	print("速さ ", p.global_position.x - x)
	if absf(p.global_position.x - x - 46.0) > 8.0:
		ng.append("速さ")
	Input.action_release("move_right")
	Input.action_release("ui_down")
	await wait(0.2)
	if p.sneaking or p.get_node("Shape").shape.size.y < 25.0:
		ng.append("立たない")
	# 気づき方
	var foe: Enemy = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and not e.flying and (foe == null or e.global_position.x < foe.global_position.x) and e.global_position.x > p.global_position.x:
			foe = e
	foe.set_physics_process(false)
	var want := [[1, false, 60.0, true], [1, true, 60.0, false], [-1, false, 100.0, true], [-1, true, 75.0, false], [-1, true, 45.0, true], [1, true, 20.0, true]]
	for c in want:
		foe.facing = c[0]
		p.global_position = foe.global_position + Vector2(-c[2], -1)
		if c[1]:
			Input.action_press("ui_down")
		await wait(0.2)
		if foe._sees_player() != c[3]:
			ng.append("気づき方 %s" % [c])
		Input.action_release("ui_down")
		await wait(0.1)
	p._invincible = 99.0
	# 枝：かがみ続けると すり抜ける。歩いている間は 降りない
	var bough := get_tree().current_scene.find_children("ThinFloor*", "StaticBody2D", true, false)
	p.global_position = bough[0].global_position + Vector2(-8, -2)
	p.camera.reset_smoothing()
	p.velocity = Vector2.ZERO
	await wait(0.5)
	var y := p.global_position.y
	Input.action_press("ui_down")
	for k in 3:
		Input.action_press("move_right")
		await wait(0.3)
		Input.action_release("move_right")
		Input.action_press("move_left")
		await wait(0.3)
		Input.action_release("move_left")
	if absf(p.global_position.y - y) > 4.0:
		ng.append("しのび足の間に 落ちた")
	await wait(0.2)
	await shot("sneak_2")
	if p.global_position.y > y + 4.0:
		ng.append("すぐ落ちた")
	await wait(0.5)
	print("枝 ", p.global_position.y - y, " ", p._down_t, " ", p._drop_t, " ", p.sneaking, p.is_on_floor(), " ", p.global_position)
	if p.global_position.y < y + 10.0:
		ng.append("すり抜けない")
	Input.action_release("ui_down")
	print("sneak_look NG=", ng)
	get_tree().quit()


## はじめての鍛冶場：よびかけ → 話しかける → 骨の剣だけ作れる → 鍛え方の説明 → ハンマー → 装備 → 出口。途中では出られない
func smith_guide() -> void:
	var ng := []
	Tutor.quiet = true
	Game.owned = []
	Game.materials = {}
	Game.gold = 0
	Game.collected = [Game.FORGE_OPEN]
	Game.lit_bonfires = ["forest_1", "forest_2"]
	Game.smith_return_bonfire = "forest_2"
	get_tree().change_scene_to_file("res://scenes/levels/smith_room.tscn")
	await wait(2.2)
	var p := player()
	await shot("guide_0_call")
	for i in 9:
		if TalkBox.open == 0:
			break
		await tap("interact")
		await wait(0.5)
	await wait(0.4)
	if not p.controllable:
		ng.append("よびかけが 終わらない")
	await shot("guide_1_arrow")
	var exit: Node = get_tree().current_scene.find_child("SmithExit", true, false)
	exit.interact(p)
	await wait(1.8)
	await shot("guide_2_wait")
	for i in 9:
		if TalkBox.open == 0:
			break
		await tap("interact")
		await wait(0.5)
	if get_tree().current_scene.find_child("SmithExit", true, false) == null or (Game.mover != null and Game.mover.busy):
		ng.append("剣なしで 出られた")
	var smith: Node2D = get_tree().current_scene.find_child("SmithGuide", true, false)
	for n in get_tree().current_scene.find_children("*", "Area2D", true, false):
		if n.get_script() != null and n.get_script().resource_path.ends_with("blacksmith.gd"):
			smith = n
	p.global_position.x = smith.global_position.x - 20.0
	await wait(0.4)
	await tap("interact")
	await wait(0.6)
	for i in 9:
		if TalkBox.open == 0 or get_tree().paused:
			break
		await tap("interact")
		await wait(0.3)
	await wait(0.9)
	var menu: CanvasLayer = null
	for n in get_tree().current_scene.get_children():
		if n.get_script() != null and n.get_script().resource_path.ends_with("smith_menu.gd"):
			menu = n
	if menu != null and menu._guide == "tour":      # 画面の見方
		for a in ["roll", "pause", "ui_down"]:
			await tap(a)
			await wait(0.1)
		if not is_instance_valid(menu) or menu._step != 0:
			ng.append("見方の間に ほかの操作を 受けた")
		for i in menu._tour_steps.size():
			await wait(0.5)
			await shot("tour_%d" % i)
			if menu._guide != "tour" or menu._step != i:
				ng.append("見方 %d 番めに 進まない" % i)
			if i == menu.TOUR_SHORT and not menu._state.text.contains("F：素材を探しに行く"):
				ng.append("足りない物が 見せられない")
			if i == 3:
				await tap("ui_left")
				await wait(0.5)
				if menu._step != 2:
					ng.append("前へ もどれない")
				await tap("interact")
				await wait(0.5)
			await tap("interact")
		await wait(0.9)
		if menu._ids[menu._index] != "bone_sword":
			ng.append("骨の剣に もどらない")
	else:
		ng.append("画面の見方が 出ない")
	if menu == null or menu._guide != "make":
		print("GUIDE NG=", ng, " 画面が ひらかない")
		get_tree().quit()
		return
	await shot("guide_3_make")
	for a in ["roll", "pause", "ui_left", "ui_down"]:
		await tap(a)
		await wait(0.1)
	if not is_instance_valid(menu) or menu._tab != 0:
		ng.append("ほかの操作を 受けた")
	await shot("guide_4_no")
	await tap("interact")
	await wait(0.8)
	if LessonView.now == null:
		ng.append("鍛え方の説明が 出ない")
	await shot("guide_5_lesson")
	await tap("interact")
	await wait(0.8)
	if LessonView.now != null or menu._hammer == null:
		ng.append("ハンマーが はじまらない")
	else:
		await shot("guide_6_hammer")
		for i in 900:
			await get_tree().process_frame
			if menu._hammer == null:
				break
			if menu._hammer._t > 0.0 and absf(menu._hammer.radius() - ForgeHammer.RING) < 1.5 and menu._hammer._end < 0.0:
				await tap("interact")
	await wait(1.0)
	for i in 6:      # 手に入れた時の演出を とじる
		if menu._guide in ["wear", "done"] and not GetShow.active:
			break
		await tap("interact")
		await wait(0.6)
	await wait(1.4)
	await shot("guide_7_wear")
	if menu._guide == "wear":
		await tap("interact")
		await wait(0.8)
	await shot("guide_8_done")
	if not Game.is_equipped("bone_sword"):
		ng.append("装備していない")
	await tap("interact")
	await wait(0.5)
	await wait(1.1)
	if is_instance_valid(menu):
		ng.append("とじない")
	await shot("guide_9_back")
	for i in 9:
		if TalkBox.open == 0:
			break
		await tap("interact")
		await wait(0.5)
	await wait(0.4)
	await shot("guide_10_out")
	if not p.controllable:
		ng.append("動けない")
	print("GUIDE NG=", ng)
	get_tree().quit()


## 錬成の画面：左右でタブ、下で中へ、上でタブへ。はしで さらに左右で となりのタブ。はじめての時だけ 見方が出る
func smith_tabs() -> void:
	var ng := []
	Game.new_game()
	Game.owned = ["bone_sword"]
	await start_level()
	await wait(1.0)
	var M: GDScript = load("res://scripts/ui/smith_menu.gd")
	M.last_tab = 0
	var menu := CanvasLayer.new()
	menu.set_script(M)
	get_tree().current_scene.add_child(menu)
	await wait(0.3)
	if menu._guide != "": ng.append("見方が テストで 出た")
	for want in [1, 2, 1]:
		await tap("ui_right" if want != 1 or menu._tab == 0 else "ui_left")
		await wait(0.1)
		if menu._tab != want: ng.append("左右でタブ %d → %d" % [want, menu._tab])
	await tap("ui_left")
	await wait(0.2)
	await shot("tabs_0")
	await tap("ui_down")
	await wait(0.2)
	if menu._on_tabs or menu._tab != 0: ng.append("下で 中へ入らない")
	var was: int = menu._index
	await tap("ui_right")
	await wait(0.2)
	if menu._index == was or menu._tab != 0: ng.append("中で 右へ えらべない")
	await shot("tabs_1")
	for i in 12:
		await tap("ui_up")
		await wait(0.05)
	if not menu._on_tabs: ng.append("上で タブへ もどらない")
	await tap("ui_down")
	for i in 20:
		if menu._tab != 0: break
		await tap("ui_right")
		await wait(0.05)
	if menu._tab != 1 or menu._on_tabs: ng.append("右はしで となりのタブへ 行かない")
	for i in 9:
		menu._set_tab(i)
	menu._set_tab(6)      # サブ武器なし＝からっぽ
	await tap("ui_right")
	await wait(0.1)
	if menu._tab != 7: ng.append("からっぽのタブから 動けない")
	menu._close()
	await wait(0.3)
	Tutor.quiet = false
	menu = CanvasLayer.new()
	menu.set_script(M)
	get_tree().current_scene.add_child(menu)
	await wait(0.6)
	if menu._guide != "tour": ng.append("前から遊ぶ人に 見方が 出ない")
	for i in menu._tour().size():
		await tap("interact")
		await wait(0.5)
	if menu._guide != "" or not Tutor.seen("smith_tour"): ng.append("見方が 終わらない %s" % menu._guide)
	print("TABS NG=", ng)
	get_tree().quit()


## 操作の説明：はじめての窓が 出る順と、とじ方。一覧（Esc とタイトル）
func lessons() -> void:
	var ng := []
	await start_level()
	await wait(1.0)
	for l in Lessons.LIST:
		if Lessons.clip(l[0]) == null:
			print("動画なし ", l[0])
	for id in ["ledge", "guard", "bow", "switch", "grab"]:
		var w := LessonView.pop(get_tree().current_scene, id)
		await wait(1.3)
		await shot("les_" + id)
		await tap("interact")
		await wait(0.5)
		if LessonView.now != null or get_tree().paused:
			ng.append("とじない " + id)
	await tap("pause")
	await wait(0.5)
	await shot("les_pause")
	await tap("interact")
	await wait(1.2)
	if LessonView.now == null:
		ng.append("一時停止から ひらかない")
	await shot("les_book0")
	for i in 7:
		await tap("ui_down")
		await wait(0.15)
	await wait(0.8)
	await shot("les_book1")
	for i in 2:
		await tap("ui_up")
		await wait(0.1)
	for i in Lessons.LIST.size() - 5:
		await tap("ui_down")
		await wait(0.05)
	await wait(0.6)
	await shot("les_book2")
	await tap("roll")
	await wait(0.5)
	if LessonView.now != null or not get_tree().paused:
		ng.append("一時停止に もどらない")
	await tap("pause")
	await wait(0.5)
	if get_tree().paused:
		ng.append("一時停止が とけない")
	# はじめての窓
	Tutor.quiet = false
	Game.collected = []
	var p := player()
	await wait(2.0)
	var foe: Enemy = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and not e.flying and (foe == null or e.global_position.x < foe.global_position.x) and e.global_position.x > p.global_position.x:
			foe = e
	p.global_position = foe.global_position + Vector2(-110, -2)
	p.camera.reset_smoothing()
	var got := []
	for i in 240:
		await wait(0.1)
		if LessonView.now != null:
			var id: String = LessonView.now._items[0][0]
			got.append(id)
			if got.size() == 1:
				await wait(0.9)
				await shot("les_first")
			await wait(0.8)
			await tap("interact")
			await wait(0.4)
		if got.has("guard") and p.hp > 0.0:
			break
	print("出た順 ", got)
	if got.is_empty() or got[0] != "attack" or not got.has("guard"):
		ng.append("はじめての窓")
	print("LESSONS NG=", ng)
	get_tree().quit()


## はじめての木の橋で「橋から降りる」の説明が出て、↓長押しで 下の谷へ降りられる。経験値の玉（拾い物・やられて落とした物）の写真も
func bridge_tip() -> void:
	var ng := []
	Game.collected = ["tip_attack", "tip_roll", "tip_look", "tip_guard", Game.FORGE_OPEN]
	await start_level()
	await wait(0.6)
	Game.collected.append_array(["tip_attack", "tip_roll", "tip_look", "tip_guard", Game.FORGE_OPEN])
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var p := player()
	p.global_position = Vector2(334 * 16, 51 * 16 - 2)
	await wait(0.5)
	Tutor.quiet = false
	await wait(2.0)
	if LessonView.now != null: ng.append("橋の前で もう出た")
	Input.action_press("move_right")
	for i in 60:
		await wait(0.05)
		if LessonView.now != null: break
	Input.action_release("move_right")
	if LessonView.now == null or LessonView.now._items[0][0] != "drop":
		ng.append("説明が 出ない")
	await wait(1.3)
	await shot("bridge_tip")
	await tap("interact")
	await wait(0.6)
	p.global_position = Vector2(349 * 16, 52 * 16 - 2)
	p.camera.reset_smoothing()
	await wait(0.6)
	await shot("bridge_on")
	var y := p.global_position.y
	await hold("ui_down", true)
	await wait(1.2)
	hold("ui_down", false)
	await wait(0.8)
	if p.global_position.y < y + 90.0: ng.append("降りられない")
	await shot("bridge_under")
	Input.action_press("move_right")
	await wait(0.5)
	Input.action_release("move_right")
	if Game.souls <= 0: ng.append("経験値の玉が 拾えない")
	var drop: Node2D = load("res://scenes/props/soul_drop.tscn").instantiate()
	get_tree().current_scene.add_child(drop)
	drop.global_position = p.global_position + Vector2(40, -14)
	Game.has_drop = true
	Game.drop_amount = 120
	await wait(0.5)
	await shot("bridge_orb")
	print("BRIDGE NG=", ng)
	get_tree().quit()


## ゲームオーバーのあとの「旅のヒント」：出る・めくれる・連打で消えない・E で篝火から再開
func game_over() -> void:
	var ng := []
	await start_level()
	await wait(1.0)
	Tutor.quiet = false
	Game.collected.append_array(Lessons.LIST.map(func(l): return "tip_" + l[0]))
	Game.checkpoint_id = "forest_1"
	Game.lit_bonfires = ["forest_1"]
	Game.souls = 120
	for l in DeathHints.STEPS:
		for t in l[3]:
			if UiSkin.width(t, UiSkin.FS_S) > 440.0: ng.append("長い " + t)
	for round in 2:
		player().kill()
		await wait(1.9)
		if round == 0: await shot("over_0")
		await wait(1.5)
		var t := 0.0
		while (DeathHints.now == null or not DeathHints.now.ready_to_go) and t < 6.0:
			await wait(0.1)
			t += 0.1
		var d := DeathHints.now
		if d == null or not d.ready_to_go:
			ng.append("ヒントが 出ない")
			break
		if not get_tree().paused: ng.append("時間が 止まらない")
		await tap("interact", 0.03)
		if d._leaving: ng.append("すぐの連打で 消えた")
		await wait(1.0)
		if round == 0:
			for i in DeathHints.STEPS.size():
				if d.i != i: ng.append("%d 番めで ない（%d）" % [i, d.i])
				await wait(1.2)
				await shot("over_%d" % (i + 1))
				await tap("ui_right")
				await wait(0.1)
			await tap("ui_left")
			if d.i != 3: ng.append("左で もどらない")
			if Game.drop_amount != 120 or not Game.has_drop: ng.append("経験値の記録")
		elif d.i == 1: ng.append("つづきから 始まらない")
		await tap("pause")
		await wait(0.1)
		if not is_instance_valid(d) or d._leaving: ng.append("ほかのキーで 消えた")
		await tap("interact")
		await wait(0.9)
		if DeathHints.now != null or get_tree().paused: ng.append("再開しない")
		await shot("over_back")
		if player().state == Player.State.DEAD: ng.append("倒れたまま")
		var x := player().global_position.x
		Input.action_press("move_right")
		await wait(0.5)
		Input.action_release("move_right")
		if player().global_position.x < x + 15.0: ng.append("動けない")
	print("OVER NG=", ng)
	get_tree().quit()


## 説明の文が 札や画面から はみ出さないか（長さの確かめ）と、全部の窓の写真。 text_look [写真をとる はじめの番号]
func text_look() -> void:
	var ng := []
	for l in Lessons.LIST:
		var rows: PackedStringArray = l[4].split("\n")
		if rows.size() > 3: ng.append("%s %d行" % [l[0], rows.size()])
		for r in rows:
			if UiSkin.width(r, UiSkin.FS_S) > 302.0: ng.append("%s 長い %.0f %s" % [l[0], UiSkin.width(r, UiSkin.FS_S), r])
	print("TEXT NG=", ng)
	if DisplayServer.get_name() != "headless":
		await start_level()
		await wait(1.0)
		for id in ["attack", "guard", "heavy", "bow", "grab"]:
			var w := LessonView.pop(get_tree().current_scene, id)
			await wait(1.0)
			await shot("text_" + id)
			w._close()
			await wait(0.5)
		var b := LessonView.book(get_tree().current_scene, "fire")
		await wait(1.0)
		await shot("text_book")
	get_tree().quit()


## はじめて かがり火の画面を開いた時の説明：順に進む・前へもどれる・ほかのキーは受けない・2回めは出ない
func fire_tour() -> void:
	var ng := []
	await start_level()
	await wait(1.0)
	Game.lit_bonfires = ["forest_1"]
	Game.level_path = "res://scenes/levels/stage1_forest.tscn"
	Tutor.quiet = false
	Game.collected.append_array(["tip_attack", "tip_roll", "tip_guard", "tip_look"])
	var p := player()
	p.state = Player.State.REST
	var hud: Hud = get_tree().current_scene.hud
	hud.open_rest_menu()
	var lv: LevelScreen = hud._level
	await wait(0.5)
	if lv._tour == null:
		print("FIRETOUR NG=出ない")
		get_tree().quit()
		return
	await tap("roll")
	await tap("ui_up")
	await wait(0.3)
	if not lv.visible or lv._tour.n != 0 or lv.on_tabs: ng.append("ほかのキーを 受けた")
	var n := lv._tour.steps.size()
	for i in n:
		if lv._tour == null or lv._tour.n != i or lv.tab != lv._tour.steps[i][3]:
			ng.append("%d 番め" % i)
			break
		await wait(0.5)
		await shot("fire_%d" % i)
		if i == 7:
			await tap("ui_left")
			await wait(0.5)
			if lv._tour.n != 6: ng.append("前へ もどれない")
			await tap("interact")
			await wait(0.5)
		await tap("interact")
		await wait(0.1)
	await wait(0.3)
	if lv._tour != null or lv.tab != 0 or not Tutor.seen("fire_tour"): ng.append("終わらない")
	await tap("roll")
	await wait(1.0)
	if lv.visible: ng.append("とじない")
	p.state = Player.State.REST
	hud.open_rest_menu()
	await wait(0.3)
	if lv._tour != null: ng.append("2回めも 出た")
	print("FIRETOUR NG=", ng)
	get_tree().quit()


## 経験値：敵を倒すと 地面に落ち、拾うと 右上に数が出る。穴の上なら そのまま手に入る
func souls_drop() -> void:
	var ng := []
	await start_level()
	await wait(2.0)
	var p := player()
	var foe: Enemy = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and not e.flying and e.souls > 0 and (foe == null or e.global_position.x < foe.global_position.x) and e.global_position.x > p.global_position.x:
			foe = e
	p.global_position = foe.global_position + Vector2(-50, -2)
	p.camera.reset_smoothing()
	p._invincible = 99.0
	await wait(0.2)
	var s0 := Game.souls
	var want := foe.souls
	foe.take_hit(9999.0, p.global_position.x)
	await wait(0.35)
	await shot("souls_0")
	await wait(1.2)
	if Game.souls != s0:
		ng.append("拾う前に ふえた")
	var at := Vector2.ZERO
	for d in get_tree().get_nodes_in_group("loot"):
		if d.kind == "souls":
			at = d.global_position
	if at == Vector2.ZERO:
		ng.append("落ちていない")
	p.global_position = at + Vector2(0, -2)
	await wait(0.5)
	await shot("souls_1")
	await tap("interact")
	await wait(0.6)
	await shot("souls_2")
	if Game.souls != s0 + want:
		ng.append("数 %d → %d（%d）" % [s0, Game.souls, want])
	Game.drop_loot(Vector2(-5000, 0), "", 0, 0, 25)
	await wait(0.3)
	if Game.souls != s0 + want + 25:
		ng.append("穴の上")
	print("SOULS NG=", ng)
	get_tree().quit()


## 飛んでくる物を剣で壊す：矢・羽・墓石・頭蓋骨・糸は 合わせて振ると壊れて 傷つかない。早すぎ・火の玉は壊れない
func shot_cut() -> void:
	var ng := []
	await start_level()
	await wait(2.0)
	var p := player()
	p.global_position.x += 120.0
	p.camera.reset_smoothing()
	for e in get_tree().get_nodes_in_group("enemies"):
		if absf((e as Node2D).global_position.x - p.global_position.x) < 700.0 and e.scene_file_path != "res://scenes/enemies/skeleton.tscn":
			e.queue_free()
	var foe: Enemy = load("res://scenes/enemies/skeleton.tscn").instantiate()
	p.get_parent().add_child(foe)
	foe.global_position = p.global_position + Vector2(260, -2)
	await wait(0.5)
	foe.set_physics_process(false)
	# [種類, 壊れるはずか, 剣を振りはじめる時の きょり]
	for c in [["arrow", true, 62.0], ["feather", true, 62.0], ["stone", true, 62.0], ["bone", true, 62.0], ["web", true, 60.0], ["arrow", false, 190.0], ["fire", false, 62.0]]:
		p._enter(Player.State.FREE)
		p._set_facing(1)
		p.hp = 100.0
		p.stamina = 100.0
		p._invincible = 0.0
		await wait(0.5)
		var s: Node2D
		var from := p.global_position + Vector2(200, -18)
		match c[0]:
			"bone":
				s = SkeletonSkull.new()
				p.get_parent().add_child(s)
				foe.global_position = from + Vector2(20, 16)
				s.throw(foe, Vector2.LEFT, 10.0, 1.0)
				s._out = 3.0
			"web":
				s = SpiderWeb.new()
				p.get_parent().add_child(s)
				s.launch(Vector2.LEFT, 5.0)
			_:
				s = load("res://scenes/props/%s.tscn" % ("fireball" if c[0] == "fire" else "arrow")).instantiate()
				p.get_parent().add_child(s)
				if c[0] in ["feather", "stone"]:
					s.cut_as = c[0]
				s.launch(Vector2.LEFT, 10.0)
		s.global_position = from
		for i in 200:
			await get_tree().physics_frame
			if not is_instance_valid(s) or s.global_position.x - p.global_position.x < c[2]:
				break
		await tap("attack", 0.02)
		for i in 60:
			await get_tree().physics_frame
			if get_tree().current_scene.find_children("*", "ShotCut", true, false).size() > 0 or p.hp < 100.0:
				break
		var cut := p.hp >= 100.0
		if c[1] and cut:
			await wait(0.06)
			await shot("cut_" + c[0])
		print(c, " → ", "壊した" if cut else "当たった")
		if cut != c[1]:
			ng.append(c)
		await wait(0.5)
		if is_instance_valid(s) and c[0] != "bone":
			s.queue_free()
	foe.set_physics_process(true)
	await wait(3.0)
	if foe.is_headless():
		ng.append("頭が もどらない")
	print("shot_cut NG=", ng)
	get_tree().quit()


## 弓のねらい：上・下・左向きで、点線の先と 本当に着いた所が合うか
func bow_aim() -> void:
	var ng := []
	await start_level()
	await wait(2.0)
	var p := player()
	p.global_position.x += 90.0
	p.camera.reset_smoothing()
	Game.give_sub("bow")
	await wait(3.5)
	var n := 0
	for c in [["ui_up", 0.28, 1], ["ui_up", 0.9, 1], ["ui_down", 0.25, 1], ["ui_down", 0.9, 1], ["ui_up", 0.45, -1], ["", 0.3, 1]]:
		n += 1
		p.stamina = 100.0
		Input.action_press("move_right" if c[2] > 0 else "move_left")
		await wait(0.05)
		Input.action_release("move_right")
		Input.action_release("move_left")
		await wait(0.3)
		hold("sub", true)
		await wait(0.45)
		if c[0] != "":
			hold(c[0], true)
		await wait(c[1])
		if c[0] != "":
			hold(c[0], false)
		await wait(1.5 - c[1] + (2.5 if n == 1 else 0.0))
		await still("aim_%d" % n)
		var path: SubFx = null
		for s in p.get_children():
			if s is SubFx and s.kind == "bow_path":
				path = s
		var goal := Vector2.ZERO if path == null else path.points[path.points.size() - 1]
		var mark := 0 if path == null else path.hit
		if path == null:
			ng.append("点線がない %d" % n)
		hold("sub", false)
		var last := Vector2.ZERO
		for i in 200:
			await get_tree().physics_frame
			if p.state == Player.State.FREE and not p.is_on_floor():
				ng.append("とんだ %d" % n)
				break
			if i == 14:
				await still("aim_%d_go" % n)
			for s in p.get_parent().get_children():
				if s is SubFx and s.kind in ["arrow", "arrow_stuck"] and s._t < 0.05 + 9.0 * float(s.kind == "arrow"):
					last = s.global_position
		print(c, " 角度 ", snappedf(Subs._aim, 1.0), " 点線 ", (goal - p.global_position).round(), " しるし ", mark, " 本当 ", (last - p.global_position).round())
		if mark > 0 and goal.distance_to(last) > 14.0:
			ng.append("ずれ %d %d" % [n, goal.distance_to(last)])
	print("bow_aim NG=", ng)
	get_tree().quit()


## 開発室の格闘場（combat_arena.gd）：人形・記録・ゆっくり・数字を変える画面・外へ出たら もとにもどる
func arena() -> void:
	var ng := []
	if FileAccess.file_exists(CombatArena.SAVE):
		DirAccess.remove_absolute(CombatArena.SAVE)
	CombatArena.tuned = {}
	Game.new_game()
	Game.key_guide = true
	Game.go_dev_room("arena_back")
	await wait(1.2)
	var p := player()
	var ar: CombatArena = get_tree().current_scene.find_child("CombatArena", true, false)
	if not ar.inside:
		ng.append("格闘場に 入っていない")
	await wait(2.2)
	await shot("arena_0")
	var go := func(x: float) -> void:
		p.global_position.x = ar.global_position.x + x
		p._set_facing(1)
		p.velocity = Vector2.ZERO
	go.call(30.0)
	await wait(0.4)
	for i in 3:
		await tap("attack")
		await wait(0.22)
	await shot("arena_1")
	await wait(0.6)
	print("3連：", ar.chain, " ", ar.last)
	if ar.chain["hits"] != 3 or ar.last.get("id") != "attack3":
		ng.append("3連が 3回と数えられていない %s %s" % [ar.chain["hits"], ar.last])
	if p.stamina < Game.max_stamina():
		ng.append("スタミナが へっている")
	# 当たる所・ゆっくり・3体
	await press(KEY_4)
	await press(KEY_5)
	await press(KEY_6)
	if not ar.boxes or not is_equal_approx(Engine.time_scale, 0.5) or ar._list.size() != 3:
		ng.append("4・5・6 のキーが効かない %s %s %d" % [ar.boxes, Engine.time_scale, ar._list.size()])
	await tap("heavy")
	for i in 120:
		await get_tree().physics_frame
		if p.state == Player.State.ATTACK and p._t > 0.36:
			break
	await shot("arena_2")
	await wait(1.6)
	print("強：", ar.last)
	if ar.last.get("hits", 0) < 2:
		ng.append("強攻撃が 並んだ人形の2体以上に当たらない %s" % ar.last)
	if not is_equal_approx(Engine.time_scale, 0.5):
		ng.append("当たったあと、ゆっくりが もどってしまった %.2f" % Engine.time_scale)
	# 数字を変える：強攻撃の「ふりかぶり」を短く、「横に届く長さ」を長く
	await press(KEY_7)
	await wait(0.1)
	if not ar.panel.open or not get_tree().paused:
		ng.append("7 で画面が開かない")
	for i in 1:
		await press(KEY_DOWN, 0.05)
	for i in 10:
		await press(KEY_LEFT, 0.04)
	for i in 7:
		await press(KEY_DOWN, 0.04)
	for i in 10:
		await press(KEY_RIGHT, 0.04)
	await shot("arena_3")
	print("変えた数字：", CombatArena.tuned)
	if not is_equal_approx(Player.ATTACKS["heavy"]["hit_from"], 0.23) or not is_equal_approx(Player.ATTACKS["heavy"].get("reach", 1.0), 1.5):
		ng.append("数字が変わらない %s" % Player.ATTACKS["heavy"])
	await press(KEY_7)
	await wait(0.2)
	if get_tree().paused or ar.panel.open:
		ng.append("7 で画面が閉じない")
	await press(KEY_6)
	await press(KEY_6)
	await press(KEY_6)
	go.call(0.0)
	await wait(0.3)
	await tap("heavy")
	await wait(1.1)
	print("長くした強：", ar.last, " 広さ ", p.hitbox.scale)
	if ar.last.get("hits", 0) < 1 or p.hitbox.scale.x < 1.45:
		ng.append("長くした攻撃が 届かない")
	# つるした人形
	await press(KEY_4)
	go.call(36.0)
	await wait(0.3)
	await tap("jump")
	await wait(0.25)
	await tap("attack")
	await wait(0.1)
	await shot("arena_4")
	await wait(0.5)
	if ar.last.get("hits", 0) < 1:
		ng.append("つるした人形に 当たらない %s" % ar.last)
	# 本物の敵：倒すと また出る
	for i in [3, 4, 5]:
		await press(KEY_4)
		await wait(0.5)
		await shot("arena_foe%d" % i)
		if ar._list.size() != 1:
			ng.append("相手 %d が出ない" % i)
	ar._list[0].take_hit(99999.0, p.global_position.x, 9.0)
	await wait(0.3)
	if not ar._list.is_empty():
		ng.append("倒した相手が 残っている")
	await wait(2.2)
	if ar._list.size() != 1:
		ng.append("倒した相手が また出ない")
	# 外へ出ると、はじめの数字に もどる。もう一度入ると 変えた数字
	ar.call_foe(0)
	p.global_position.x = 60 * 16
	await wait(0.3)
	if ar.inside or not is_equal_approx(Player.ATTACKS["heavy"]["hit_from"], 0.33) or Player.ATTACKS["heavy"].has("reach") or Engine.time_scale != 1.0:
		ng.append("外へ出ても 数字が もどらない %s" % Player.ATTACKS["heavy"])
	go.call(0.0)
	await wait(0.3)
	if not is_equal_approx(Player.ATTACKS["heavy"]["hit_from"], 0.23):
		ng.append("入り直すと 変えた数字が消えている")
	Game.go_dev_room()
	await wait(1.0)
	if Player.ATTACKS["heavy"].has("reach"):
		ng.append("部屋を読み直しても もどらない")
	DirAccess.remove_absolute(CombatArena.SAVE)
	print("ARENA NG=", ng)
	get_tree().quit()
