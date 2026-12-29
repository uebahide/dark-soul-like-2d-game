extends "res://tools/test_runner.gd"
## 敵とボスのテスト。【モンスター担当のファイル】
## 使い方は本体と同じ：godot --path . res://tools/test.tscn -- <シナリオ名>
## test_runner.gd の道具（wait・shot・tap・hold・press・tele・player・load_stage・load_world）がそのまま使える。
## ここに func ◯◯() -> void: を足すと、その名前がシナリオになる。最後に get_tree().quit() を呼ぶ。


## 画像なしで速く確かめる：`godot --headless --fixed-fps 60 --path . res://tools/test.tscn -- <シナリオ名>`
## （--headless のときは shot() を飛ばす。数秒で終わる）
func shot(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	RenderingServer.render_loop_enabled = true
	for k in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	get_viewport().get_texture().get_image().save_png(out + n + ".png")
	print("shot ", n)


## 見本：開発者の部屋に敵を1体出して、画像をとる
func monster_sample() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var e: Node2D = load("res://scenes/enemies/skeleton.tscn").instantiate()
	get_tree().current_scene.add_child(e)
	e.global_position = p.global_position + Vector2(70, -4)
	await wait(1.0)
	await shot("monster_sample")
	print("MONSTER SAMPLE DONE hp=", e.get("hp"))
	get_tree().quit()


## 墓場の骸骨：はい出る → のびる腕 → 頭なげ → ばらばら → 組み上がる → 頭をこわす
func bone_digger() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var e: SkeletonDigger = load("res://scenes/enemies/skeleton.tscn").instantiate()
	get_tree().current_scene.add_child(e)
	e.global_position = p.global_position + Vector2(130, -4)
	var ok := {}
	await wait(0.6)
	ok["土の中で待つ"] = e._hidden and not e.take_hit(5.0, p.global_position.x)
	await shot("bone_0_buried")
	p.global_position.x += 50.0
	await wait(0.65)
	await shot("bone_1_emerge")
	await wait(0.8)
	ok["はい出た"] = not e._hidden and e.collision_layer == 4
	# 攻撃を1つずつ（ほかの攻撃が まざらないようにする）
	var all: Array[AttackData] = e.attacks.duplicate()
	var none: Array[AttackData] = []
	e.attacks = none
	await wait(1.6)
	p.global_position.x = e.global_position.x - 60.0
	await wait(0.2)
	e._set_facing(-1)
	e._start_attack(all[0])
	p._invincible = 0.0
	var before: float = p.hp
	await wait(0.54)
	await shot("bone_2_arm")
	await wait(0.2)
	ok["のびる腕が 60 先に当たる"] = p.hp < before
	p._invincible = 9999.0
	await wait(1.6)
	p.global_position.x = e.global_position.x - 100.0
	await wait(0.1)
	e._set_facing(-1)
	e._start_attack(all[2])
	p._invincible = 0.0
	before = p.hp
	await wait(0.8)
	ok["頭が飛ぶ"] = e.is_headless()
	await shot("bone_3_throw")
	await wait(0.25)
	await shot("bone_4_headless")
	var hp0 := e.hp
	e.take_hit(4.0, p.global_position.x, 0.0)
	ok["頭なしは1.5倍"] = is_equal_approx(hp0 - e.hp, 6.0)
	await wait(1.6)
	ok["頭が当たる"] = p.hp < before
	ok["頭がもどる"] = not e.is_headless()
	p._invincible = 9999.0
	e.take_hit(999.0, p.global_position.x)
	await wait(1.0)
	ok["ばらばら"] = e._down
	await shot("bone_5_pile")
	await wait(3.4)
	ok["組み上がる"] = not e._down and e.hp > 0.0 and e.state != Enemy.State.DEAD
	await shot("bone_6_rise")
	# 頭を投げている間に倒しても、頭だけ残らない
	e._start_attack(all[2])
	await wait(0.8)
	e.take_hit(999.0, p.global_position.x)
	await wait(0.4)
	ok["倒すと頭も消える"] = not e.is_headless() and get_tree().get_nodes_in_group("enemy_shots").is_empty()
	e.take_hit(1.0, p.global_position.x)
	await wait(0.25)
	await shot("bone_7_shatter")
	ok["2回目で終わり"] = e.state == Enemy.State.DEAD
	await wait(3.0)
	ok["消える"] = not is_instance_valid(e)
	var bad := ok.keys().filter(func(k): return not ok[k])
	print("BONE DIGGER ", "OK" if bad.is_empty() else "NG: " + str(bad), "  ", ok.size(), "項目")
	get_tree().quit()


## 本物のステージに置いてある骸骨が、全部ちゃんと はい出るか（headless で数秒）。
## 後ろに forest / cathedral を付ける（省略は forest）。画面つきで動かすと、最初の1体の動きを画像にとる
func bone_stage() -> void:
	var args := OS.get_cmdline_user_args()
	var stage: String = args[1] if args.size() > 1 else "forest"
	await load_stage(3 if stage == "cathedral" else 0, 6)
	var p := player()
	p._invincible = 9999.0
	var list := get_tree().get_nodes_in_group("enemies").filter(func(e): return e is SkeletonDigger)
	var bad := []
	var n := 0
	for e: SkeletonDigger in list:
		p.global_position = e.global_position + Vector2(-60, -4)
		p.velocity = Vector2.ZERO
		p.camera.reset_smoothing()
		await wait(0.7)
		if n == 0:
			await shot("bone_s1_emerge")
		await wait(0.8)
		if e._hidden or not e.is_on_floor():
			bad.append(e.name)
		if n == 0:
			p.global_position.x = e.global_position.x - 90.0
			await wait(0.15)
			e._set_facing(-1)
			e._start_attack(e.attacks[2])
			await wait(0.85)
			await shot("bone_s2_throw")
			await wait(1.5)
			e.take_hit(999.0, p.global_position.x)
			await wait(1.0)
			await shot("bone_s3_pile")
		n += 1
		e.collision_layer = 0
	print("BONE STAGE ", stage, " ", list.size(), "体 ", "OK" if bad.is_empty() else "NG: " + str(bad))
	get_tree().quit()


## 「近づいて A を連打」だけで勝てるか。5回戦って、体力がどれだけ減ったかを出す（headless で数秒）
func bone_mash() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	for round_ in 5:
		p.hp = 100.0
		var e: SkeletonDigger = load("res://scenes/enemies/skeleton.tscn").instantiate()
		get_tree().current_scene.add_child(e)
		e.global_position = p.global_position + Vector2(60, -4)
		var time := 0.0
		while time < 20.0 and is_instance_valid(e) and e.state != Enemy.State.DEAD and p.hp > 0.0:
			var dx := e.global_position.x - p.global_position.x
			if absf(dx) > 26.0:
				await tap("move_right" if dx > 0.0 else "move_left", 0.1)
				time += 0.1
			await tap("attack", 0.05)
			await wait(0.05)
			time += 0.1
		print("MASH ", round_, "  秒=%.1f  主人公の体力=%d  骸骨=%s" % [time, p.hp, "倒した" if not is_instance_valid(e) or e.state == Enemy.State.DEAD else "生きてる"])
		if is_instance_valid(e):
			e.queue_free()
		await wait(0.3)
	get_tree().quit()
