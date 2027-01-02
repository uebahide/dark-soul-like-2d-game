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
	# 一部の画像だけほしいとき：SHOTS=hold,throw のように名前の一部を書く（そのぶん速い）
	var only := OS.get_environment("SHOTS")
	if only != "" and not Array(only.split(",")).any(func(o: String) -> bool: return n.contains(o)):
		RenderingServer.render_loop_enabled = false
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
	var waiting := 0
	for e: SkeletonDigger in list:
		p.global_position = e.global_position + Vector2(-60, -4)
		p.velocity = Vector2.ZERO
		p.camera.reset_smoothing()
		await wait(0.7)
		if n == 0:
			await shot("bone_s1_emerge")
		await wait(3.6 if e is SkeletonFiend else 0.8)     # 怨骨は、土の中を追ってきてから出る
		for k in 40:        # 待ちぶせ（ambush.gd）の骸骨は、出てくるまで少しかかる
			if e.can_process() and not e._hidden:
				break
			await wait(0.1)
		if not e.can_process():
			waiting += 1     # 待ちぶせの場所を通っていないので、かくれたまま（正しい）
			continue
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
	print("BONE STAGE ", stage, " ", list.size(), "体（待ちぶせ中 ", waiting, "体） ", "OK" if bad.is_empty() else "NG: " + str(bad))
	get_tree().quit()


## 「近づいて A を連打」だけで勝てるか。5回戦って、体力がどれだけ減ったかを出す（headless で数秒）
## 後ろに敵のファイル名（skeleton_fiend・soldier・wolf など）を付けると、その敵で試す
func bone_mash() -> void:
	var args := OS.get_cmdline_user_args()
	var who: String = args[1] if args.size() > 1 else "skeleton"
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	for round_ in 5:
		p.hp = 1000.0     # とちゅうで倒れないように多くして、減った量を見る
		var e: Enemy = load("res://scenes/enemies/%s.tscn" % who).instantiate()
		get_tree().current_scene.add_child(e)
		e.global_position = p.global_position + Vector2(60, -4)
		if e is Boss:
			e.arena_left = e.global_position.x - 260.0
			e.arena_right = e.global_position.x + 260.0
			e.start_fight()
		var time := 0.0
		while time < 20.0 and is_instance_valid(e) and e.state != Enemy.State.DEAD and p.hp > 0.0:
			var dx := e.global_position.x - p.global_position.x
			if absf(dx) > 26.0:
				await tap("move_right" if dx > 0.0 else "move_left", 0.1)
				time += 0.1
			await tap("attack", 0.05)
			await wait(0.05)
			time += 0.1
		print("MASH ", round_, "  秒=%.1f  受けたダメージ=%d（主人公の体力は100）  敵=%s" % [time, 1000 - p.hp, "倒した" if not is_instance_valid(e) or e.state == Enemy.State.DEAD else "生きてる"])
		if is_instance_valid(e):
			e.queue_free()
		await wait(0.3)
	get_tree().quit()


## 血ぬれの怨骨：土の下から追う → 飛び出す → とびかかり → 往復の斬り → 追いかける頭とつめ → 怒り → とげ → 頭をこわす
func fiend_moves() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var e: SkeletonFiend = load("res://scenes/enemies/%s.tscn" % _kin("skeleton_fiend")).instantiate()
	get_tree().current_scene.add_child(e)
	e.global_position = p.global_position + Vector2(130, -4)
	e.leash = 2000.0
	var ok := {}
	await wait(0.5)
	var x0 := e.global_position.x
	await wait(0.4)
	ok["土の下を追ってくる"] = e._phase == "tunnel" and e.global_position.x < x0 - 15.0
	p._invincible = 0.0
	var before: float = p.hp
	for k in 60:
		await wait(0.05)
		if e._phase == "burst":
			break
	await wait(0.1)
	await shot("fiend_1_burst")
	ok["足もとから飛び出して当たる"] = p.hp < before
	p._invincible = 9999.0
	var all := {}
	for a in e.attacks:
		all[a.anim] = a
	var none: Array[AttackData] = []
	e.attacks = none
	await wait(2.0)
	# とびかかり
	p.global_position.x = e.global_position.x - 120.0
	await wait(0.1)
	e._start_attack(all["pounce"])
	ok["身をかがめる"] = e._mode == "crouch"
	p._invincible = 0.0
	p.hp = 1000.0
	before = p.hp
	await wait(0.3)
	await shot("fiend_2_crouch")
	await wait(0.45)
	await shot("fiend_3_pounce")
	for k in 40:
		await wait(0.05)
		if e._mode == "stuck":
			break
	ok["とびかかりが当たる"] = p.hp < before
	ok["着地のあと動けない"] = e._mode == "stuck"
	p._invincible = 9999.0
	await wait(1.8)
	ok["また動く"] = e._mode == "" and e.state == Enemy.State.CHASE
	# のびる腕 → 斬り上げ
	e.attacks = [all["attack3"]] as Array[AttackData]
	e.chain_chance = 1.0
	e._cooldown = 9.0
	p.global_position.x = e.global_position.x - 62.0
	await wait(0.1)
	e._set_facing(-1)
	e._start_attack(all["attack"])
	e.combo_chance = 0.0
	await wait(1.15)
	ok["斬り上げにつながる"] = e._attack.anim == "attack3" and e.state == Enemy.State.ATTACK
	await wait(0.22)
	await shot("fiend_4_sweep")
	e.attacks = none
	await wait(1.8)
	# 追いかける頭と つめ
	p.global_position.x = e.global_position.x - 90.0
	await wait(0.1)
	e._set_facing(-1)
	e._start_attack(all["throw"])
	await wait(0.9)
	ok["頭が飛ぶ"] = e.is_headless()
	x0 = absf(e.global_position.x - p.global_position.x)
	await wait(0.7)
	await shot("fiend_5_claw")
	ok["頭がない間も近づく"] = absf(e.global_position.x - p.global_position.x) < x0
	await wait(3.0)
	ok["頭がもどる"] = not e.is_headless()
	# 怒り
	var sp := e.move_speed
	e.take_hit(e.hp - e.max_hp * 0.4, p.global_position.x, 0.0)
	ok["怒って速くなる"] = e._mode == "roar" and e.move_speed > sp
	await wait(0.3)
	await shot("fiend_6_roar")
	await wait(1.2)
	e.take_hit(999.0, p.global_position.x)
	await wait(2.6)
	ok["とげを出して組み上がる"] = get_tree().current_scene.find_children("*", "BossHazard", true, false).size() > 0 or e._rising
	await shot("fiend_7_spikes")
	await wait(1.5)
	ok["組み上がった"] = not e._down and e.state != Enemy.State.DEAD
	e.take_hit(999.0, p.global_position.x)
	await wait(0.3)
	e.take_hit(1.0, p.global_position.x)
	ok["2回目で終わり"] = e.state == Enemy.State.DEAD
	await wait(3.0)
	ok["消える"] = not is_instance_valid(e) and get_tree().get_nodes_in_group("enemy_shots").is_empty()
	var bad := ok.keys().filter(func(k): return not ok[k])
	print("FIEND ", "OK" if bad.is_empty() else "NG: " + str(bad), "  ", ok.size(), "項目")
	get_tree().quit()


## 全部の敵とボスを1体ずつ出して、4秒動かす。エラーが出ないかと、ふつうの敵が近づいてくるかを見る（headless で数秒）
func all_enemies() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var base := p.global_position
	var still := []
	var n := 0
	for f in DirAccess.get_files_at("res://scenes/enemies"):
		if not f.ends_with(".tscn"):
			continue
		var e: Enemy = load("res://scenes/enemies/" + f).instantiate()
		get_tree().current_scene.add_child(e)
		p.global_position = base
		e.global_position = base + Vector2(110, -30.0 if e.flying else -4.0)
		if e is Boss:
			e.arena_left = base.x - 200.0
			e.arena_right = base.x + 200.0
			e.start_fight()
		var x0 := e.global_position.x
		await wait(4.0)
		if is_instance_valid(e):
			if absf(e.global_position.x - x0) < 5.0 and e.state == Enemy.State.IDLE and e.move_speed > 0.0:
				still.append(f)
			e.queue_free()
		for g in ["enemies", "enemy_shots"]:
			for o in get_tree().get_nodes_in_group(g):
				o.queue_free()
		n += 1
		await wait(0.1)
	print("FIEND all_enemies ", n, "体  動かなかった敵=", still)
	get_tree().quit()


## 攻撃の合図（当たる直前に体が光る）を画像にとる。兵＝黄、トロール＝赤
func tell_shot() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(3.0)
	var p := player()
	p._invincible = 9999.0
	var base := p.global_position
	var ok := []
	for d in [["soldier", 34.0], ["troll", -60.0]]:
		var e: Enemy = load("res://scenes/enemies/%s.tscn" % d[0]).instantiate()
		get_tree().current_scene.add_child(e)
		e.global_position = base + Vector2(d[1], -4)
		await wait(0.1)
		e._set_facing(-1 if d[1] > 0.0 else 1)
		e._start_attack(e.attacks[0])
		await wait(e.attacks[0].hit_from - 0.1)
		ok.append(e._tell() > 0.0 and e._tell_red() == (d[0] == "troll"))
		e.set_physics_process(false)
	await shot("tell")
	print("FIEND tell ", ok)
	get_tree().quit()


## 飢えた狼：うろつく → 下がる → 遠ぼえで呼ぶ → はさむ → かまえる → とびかかる → よけるとすべる → 斬ると はねて下がる
func wolf() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ws: Array[HungryWolf] = []
	for x in [120.0, 300.0]:
		var w: HungryWolf = load("res://scenes/enemies/wolf.tscn").instantiate()
		w.position = p.global_position + Vector2(x, -4)
		get_tree().current_scene.add_child(w)
		w.leash = 2000.0
		ws.append(w)
	var a := ws[0]
	var b := ws[1]
	var ok := {}
	await wait(0.6)
	ok["遠ぼえする"] = a._mode == "howl"
	await shot("wolf_1_howl")
	ok["呼ばれるまでは寝ている"] = b.state == Enemy.State.IDLE
	await wait(0.7)
	ok["仲間が来る"] = b.state != Enemy.State.IDLE
	var flank := false
	var both := false
	for k in 100:
		await wait(0.05)
		a._cooldown = maxf(a._cooldown, 0.5)
		b._cooldown = maxf(b._cooldown, 0.5)
		flank = flank or (a.global_position.x - p.global_position.x) * (b.global_position.x - p.global_position.x) < -900.0
		if flank and k > 60:
			break
	ok["前と後ろから はさむ"] = flank
	await shot("wolf_2_flank")
	for k in 160:
		await wait(0.05)
		both = both or (a._mode in ["crouch", "leap"] and b._mode in ["crouch", "leap"])
	ok["とびかかるのは1匹ずつ"] = not both
	b.queue_free()
	a._calm(9.0)
	a._side = 0
	a.velocity.x = 0.0
	a.global_position = p.global_position + Vector2(40, -2)
	await wait(0.1)
	a._cooldown = 9.0
	p.facing = 1
	var d0 := absf(a.global_position.x - p.global_position.x)
	for k in 14:
		a._cooldown = 9.0
		await wait(0.05)
	ok["近づくと下がる"] = absf(a.global_position.x - p.global_position.x) > d0 + 12.0
	# 当たる
	a._mode = ""
	a.global_position = p.global_position + Vector2(90, -2)
	a._set_facing(-1)
	a._set_mode("crouch", "crouch")
	await wait(0.4)
	ok["かまえて光る"] = a._tell() > 0.0
	await shot("wolf_3_crouch")
	p._invincible = 0.0
	var before: float = p.hp
	await wait(0.25)
	await shot("wolf_4_leap")
	await wait(0.2)
	ok["とびかかりが当たる"] = p.hp < before
	await wait(0.15)
	ok["当てても そこで止まる"] = a._mode == "skid"
	var x1 := a.global_position.x
	await wait(0.6)
	await shot("wolf_8_land")
	ok["とびのかない"] = absf(a.global_position.x - x1) < 40.0
	# よけられる
	p._invincible = 9999.0
	await wait(1.0)
	a.global_position = p.global_position + Vector2(90, -2)
	a._set_facing(-1)
	a._set_mode("crouch", "crouch")
	await wait(1.05)
	ok["よけると すべる"] = a._mode == "skid"
	await shot("wolf_5_skid")
	var hp0 := a.hp
	a.take_hit(10.0, p.global_position.x)
	ok["すべっている間は1.6倍"] = absf(hp0 - a.hp - 16.0) < 0.1 and a._mode == "skid"
	await wait(1.2)
	a._calm(9.0)
	a._steady = 0.0
	a.take_hit(1.0, p.global_position.x)
	ok["斬ると よろける"] = a.state == Enemy.State.HURT
	await wait(0.3)
	ok["よろけても とびのかない"] = a._mode == "rest"
	await wait(0.6)
	var x2 := a.global_position.x
	await shot("wolf_7_slink")
	ok["ジリジリ下がる"] = a._mode == "slink"
	await wait(0.5)
	ok["ゆっくり"] = absf(a.global_position.x - x2) > 5.0 and absf(a.global_position.x - x2) < 16.0
	a.take_hit(999.0, p.global_position.x)
	await wait(0.8)
	ok["倒せる"] = a.state == Enemy.State.DEAD
	await shot("wolf_6_dead")
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND wolf ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 墓蜘蛛：ぶら下がる → 糸がゆれる → 落ちて当たる → 走って止まる → つきさす → 糸で足がおそくなる → 剣で切れる → ひっくり返る
func spider() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	# 頭の上に天井を置く
	var roof := StaticBody2D.new()
	roof.collision_layer = 1
	var rs := CollisionShape2D.new()
	rs.shape = RectangleShape2D.new()
	rs.shape.size = Vector2(120, 10)
	roof.add_child(rs)
	get_tree().current_scene.add_child(roof)
	roof.global_position = p.global_position + Vector2(130, -145)
	var floor_y := p.global_position.y
	var e: GraveSpider = load("res://scenes/enemies/spider.tscn").instantiate()
	e.position = p.global_position + Vector2(130, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 2000.0
	await wait(0.5)
	ok["天井にぶら下がる"] = e._mode == "hang" and e.global_position.y < floor_y - 50.0
	await shot("spider_1_hang")
	p.global_position.x = e.global_position.x - 20.0
	await wait(0.4)
	ok["糸がゆれて光る"] = e._mode == "warn" and e._tell() > 0.0
	await shot("spider_2_warn")
	p._invincible = 0.0
	var before: float = p.hp
	for k in 20:
		await wait(0.05)
		if e._mode == "land":
			break
	ok["落ちて当たる"] = p.hp < before and e._mode == "land"
	await shot("spider_3_land")
	p._invincible = 9999.0
	roof.queue_free()
	var all := {}
	for a in e.attacks:
		all[a.anim] = a
	e.attacks = [] as Array[AttackData]
	p.global_position.x = e.global_position.x - 230.0
	await wait(0.7)
	var ran := false
	var stopped := false
	for k in 40:
		await wait(0.05)
		ran = ran or absf(e.velocity.x) > 120.0
		stopped = stopped or (ran and absf(e.velocity.x) < 1.0)
	ok["走って、ぴたっと止まる"] = ran and stopped
	# つきさす
	p.global_position.x = e.global_position.x - 40.0
	await wait(0.4)
	p.global_position.x = e.global_position.x - 38.0
	e._set_facing(-1)
	p._invincible = 0.0
	before = p.hp
	e._start_attack(all["attack"])
	await wait(0.5)
	await shot("spider_4_rear")
	await wait(0.18)
	await shot("spider_5_stab")
	await wait(0.2)
	ok["つきさしが当たる"] = p.hp < before
	await wait(1.5)
	# 糸
	p.global_position.x = e.global_position.x - 110.0
	await wait(0.05)
	e._set_facing(-1)
	p._invincible = 0.0
	e._start_attack(all["spit"])
	for k in 40:
		await wait(0.05)
		if SpiderWeb.is_stuck(p):
			break
	ok["糸がからんで おそくなる"] = SpiderWeb.is_stuck(p) and p.speed_mult < 0.6
	p._invincible = 9999.0
	await wait(0.4)
	await shot("spider_6_web")
	await tap("attack", 0.05)
	await wait(0.15)
	ok["剣で切れて、もとの速さにもどる"] = not SpiderWeb.is_stuck(p) and p.speed_mult == 1.0
	await wait(0.6)
	# ひっくり返る
	e._steady = 0.0
	e._enter(Enemy.State.CHASE)
	e.take_hit(2.0, p.global_position.x, 3.0)
	ok["強い攻撃で ひっくり返る"] = e._mode == "flip"
	await wait(0.5)
	await shot("spider_7_flip")
	var h := e.hp
	e.take_hit(5.0, p.global_position.x)
	ok["その間は1.6倍"] = absf(h - e.hp - 8.0) < 0.1
	await wait(1.6)
	ok["起き上がる"] = e._mode == ""
	e.take_hit(999.0, p.global_position.x)
	await wait(0.7)
	await shot("spider_8_dead")
	ok["倒せる"] = e.state == Enemy.State.DEAD
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND spider ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 墓蜘蛛が、森にある木で待つか（枝の巣・幹）と、落ちてくるところ・いなくなったあと：spider_nest
func spider_nest() -> void:
	RenderingServer.render_loop_enabled = false      # 写真の時だけ描く（--fixed-fps が要る）
	await load_stage(0, 6)
	var p := player()
	p._invincible = 9999.0
	for n in get_tree().get_nodes_in_group("enemies"):
		if n is Enemy:
			n.free()
	for n in get_tree().get_nodes_in_group("spider_nests"):
		n.free()
	await wait(0.4)
	var ok := {}
	var probe := SpiderNest.new()
	p.get_parent().add_child(probe)
	probe.kind = "probe"
	var places: Array = [probe._boughs().filter(func(c: Dictionary) -> bool: return c.side > 0.0)[-1], probe._trunks()[1], probe._boughs().filter(func(c: Dictionary) -> bool: return c.side < 0.0)[-1]]
	for i in places.size():
		var c: Dictionary = places[i]
		var k: String = c.kind
		var name_ := "%s%d " % [k, i]
		var g: Vector2 = probe._ray(c.spot, c.spot + Vector2(0, 190)).position
		p.global_position = g + Vector2(-130, -30)
		p.camera.reset_smoothing()
		var e: GraveSpider = load("res://scenes/enemies/spider.tscn").instantiate()
		e.perch = k
		e.position = g + Vector2(20, -4)
		p.get_parent().add_child(e)
		e.leash = 2000.0
		await wait(0.5)
		var nest := e._nest
		ok[name_ + "その木で待つ"] = e._mode == "hang" and nest.kind == k and absf(nest.spot.x - c.spot.x) < 12.0 and nest.spot.y > c.spot.y - 1.0 and e.sprite.animation == ("cling" if k == "web" else "grip")
		ok[name_ + "止まっている"] = e.velocity == Vector2.ZERO
		await shot("nest_%d_wait" % i)
		if i == 2:
			# 上にいる間に斬る（矢・魔法）と、背中から落ちる
			e.take_hit(2.0, p.global_position.x)
			ok["撃たれると ひっくり返って落ちる"] = e._mode == "flip" and nest._torn
			await wait(0.8)
			ok["地面に落ちた"] = e.is_on_floor()
			await shot("nest_%d_flip" % i)
		else:
			p.global_position = g + Vector2(-18, -2)
			await wait(0.3)
			ok[name_ + "ふるえる"] = e._mode == "warn" and e.sprite.animation == ("wake" if k == "web" else "grip_wake")
			await shot("nest_%d_wake" % i)
			p._invincible = 0.0
			var before: float = p.hp
			var fell := false
			for j in 24:
				await wait(0.05)
				if e._mode == "drop" and not fell and e._t > 0.12:
					fell = true
					await shot("nest_%d_fall" % i)
				if e._mode == "land":
					break
			ok[name_ + "落ちて当たる"] = e._mode == "land" and p.hp < before and fell
			p._invincible = 9999.0
			await wait(0.2)
			await shot("nest_%d_land" % i)
			await wait(1.0)
			ok[name_ + "そのあと ふつうに動く"] = e._mode == "" or e.state != Enemy.State.SPECIAL
		e.queue_free()
		await wait(0.2)
		ok[name_ + "新しい木を生やさない"] = nest.get_children().all(func(s: Node) -> bool: return s is Sprite2D and s.texture.resource_path.contains("spider_web"))
		nest.queue_free()
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND spider_nest ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 墓蜘蛛が落ちてくる所の動く絵：spider_film <web か trunk> [何枚めから 何枚めまで]（分けて同時にとれる）。主人公が歩いて下を通る（3コマに1枚、/tmp/shots/sf_<形>_000.png …）
func spider_film() -> void:
	RenderingServer.render_loop_enabled = false      # 写真の時だけ描く（--fixed-fps が要る）
	var a := OS.get_cmdline_user_args()
	var k: String = a[1]
	var from := int(a[2]) if a.size() > 2 else 0
	var to := int(a[3]) if a.size() > 3 else 78
	await load_stage(0, 6)
	var p := player()
	p._invincible = 0.0
	for n in get_tree().get_nodes_in_group("enemies"):
		if n is Enemy:
			n.free()
	for n in get_tree().get_nodes_in_group("spider_nests"):
		n.queue_free()
	# もう森にある木を使う：巣＝乗れる枝の木、幹＝絵に描きこまれた木（3本目）
	var probe := SpiderNest.new()
	p.get_parent().add_child(probe)
	probe.set_physics_process(false)
	var at: Vector2 = probe._boughs().filter(func(c: Dictionary) -> bool: return c.side > 0.0)[-1].spot if k == "web" else probe._trunks()[3].spot
	var g: Vector2 = probe._ray(at, at + Vector2(0, 190)).position
	var q: Vector2 = probe._ray(Vector2(at.x - 170, at.y - 10), Vector2(at.x - 170, at.y + 260)).position
	probe.queue_free()
	p.global_position = q + Vector2(0, -30)
	var e: GraveSpider = load("res://scenes/enemies/spider.tscn").instantiate()
	e.perch = k
	e.position = g + Vector2(0, -4)
	p.get_parent().add_child(e)
	await wait(1.0)
	var hud := get_tree().get_nodes_in_group("hud")
	for h in hud:
		h.hide()
	for i in to:
		if p.global_position.x < e.global_position.x - 42.0 and i > 8 and e._mode == "hang":
			Input.action_press("move_right")
		else:
			Input.action_release("move_right")
		for j in 2:
			await get_tree().physics_frame
		if i < from:
			continue
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/shots/sf_%s_%03d.png" % [k, i])
		RenderingServer.render_loop_enabled = false
	Input.action_release("move_right")
	get_tree().quit()


## 森の墓蜘蛛が、天井にぶら下がれるか・地面の中に入っていないか
func spider_stage() -> void:
	RenderingServer.render_loop_enabled = false      # 写真の時だけ描く（--fixed-fps が要る）
	await load_stage(0, 6)
	var p := player()
	p._invincible = 9999.0
	await wait(0.5)
	var n := 0
	var bad := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is GraveSpider:
			n += 1
			var nest: SpiderNest = e._nest
			var good: bool = e._mode == "hang" and nest.kind in ["web", "trunk", "roof"] and not e.test_move(e.global_transform, Vector2.ZERO)
			bad += 0 if good else 1
			print("FIEND ", "  " if good else "NG", " ", e.name, " マス=", Vector2i(e.global_position / 16.0), " ", nest.kind, " ", "上" if e._mode == "hang" else "地面")
			p.global_position = Vector2(e.global_position.x - 75.0, nest._ray(e.global_position, e.global_position + Vector2(0, 220)).get("position", e.global_position).y - 20.0)
			p.camera.reset_smoothing()
			await wait(0.3)
			await shot("spider_s%d" % n)
	print("FIEND spider_stage ", n - bad, "/", n)
	get_tree().quit()


## 敵の声：全部の敵に4つの声があるか、鳴らす数がうるさくないか（狼と戦って、鳴った声を数える）
func voices() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	var missing := []
	for f in DirAccess.get_files_at("res://scenes/enemies"):
		if f.ends_with(".tscn"):
			var e: Enemy = load("res://scenes/enemies/" + f).instantiate()
			for s in ["alert", "attack", "hurt", "death"]:
				if not EnemyVoice.has(e, s):
					missing.append(f + ":" + s)
			e.free()
	p._invincible = 9999.0
	for x in [90.0, 130.0, -110.0]:
		var w: Enemy = load("res://scenes/enemies/wolf.tscn").instantiate()
		w.position = p.global_position + Vector2(x, -4)
		get_tree().current_scene.add_child(w)
	var n := 0
	var last := EnemyVoice._last
	for k in 600:
		await wait(1.0 / 60.0)
		if EnemyVoice._last != last:
			n += 1
			last = EnemyVoice._last
	print("FIEND voices 足りない声=", missing, "  狼3匹で10秒間に鳴った声=", n)
	get_tree().quit()


## 鏡の盾ではね返した矢が、敵に1回だけ当たるか（10の矢を1.5倍＝15）
func reflect_once() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var lost := []
	for i in 2:
		var es := []
		for k in i + 1:   # 2回目は、敵が2匹重なっているとき
			var e: Enemy = load("res://scenes/enemies/soldier.tscn").instantiate()
			get_tree().current_scene.add_child(e)
			e.global_position = p.global_position + Vector2(90, -4)
			e.set_physics_process(false)
			es.append(e)
		await wait(0.2)
		var before := 0.0
		for e in es:
			before += e.hp
		var a: Node2D = load("res://scenes/props/arrow.tscn").instantiate()
		get_tree().current_scene.add_child(a)
		a.global_position = p.global_position + Vector2(40, -16)
		a.launch(Vector2.LEFT, 10.0)
		a.reflect(1.5)
		await wait(0.6)
		for e in es:
			before -= e.hp
			e.queue_free()
		lost.append(before)
		await wait(0.1)
	print("FIEND reflect_once 減ったHP=", lost, " ", "OK" if lost == [15.0, 15.0] else "NG")
	get_tree().quit()


## 這いずる屍：死んだふり → 目をあける → はい寄る → つかむ → かみつき → 連打でふりほどく → ジャンプでよける → つめがささる → はね起きる
func torn_corpse() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: TornCorpse = load("res://scenes/enemies/crawler.tscn").instantiate()
	e.position = Vector2(int((p.global_position.x + 150.0) / 80.0) * 80 + 20, p.global_position.y - 4.0)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	await wait(0.6)
	ok["死んだふりをする"] = e._mode == "fake" and e.velocity.x == 0.0
	await shot("corpse_1_fake")
	# 先に斬ると 2倍
	var h := e.hp
	e.take_hit(5.0, p.global_position.x)
	ok["ふりの間に斬ると2倍で、起きる"] = absf(h - e.hp - 10.0) < 0.1 and e._mode == "wake"
	e._set_mode("fake", "dead")
	p.global_position.x = e.global_position.x - 66.0
	await wait(0.3)
	ok["近づくと目をあける"] = e._mode == "wake"
	await shot("corpse_2_wake")
	p.global_position.x = e.global_position.x - 220.0
	e.sight_range = 400.0
	var fastest := 0.0
	for k in 70:
		await wait(0.05)
		fastest = maxf(fastest, absf(e.velocity.x))
		if e.state == Enemy.State.ATTACK:
			break
	ok["はい寄って、最後に速くなる"] = fastest > 100.0 and e.state == Enemy.State.ATTACK
	await wait(0.4)
	ok["赤い合図"] = e._tell() > 0.0 and e._tell_red()
	await shot("corpse_3_wind")
	await _corpse_calm(e)
	# つかまって、何もしないと3回かまれる
	p.hp = 100.0
	await _corpse_grab(p, e)
	ok["つかむ"] = e._mode == "hold"
	var x := p.global_position.x
	Input.action_press("move_left")
	var cut := 0
	var hp0 := p.hp
	for k in 60:
		await wait(0.05)
		if p.hp < hp0 and e._mode == "hold":
			cut += 1
			hp0 = p.hp
			if cut == 1:
				ok["歩いても はなれない"] = absf(p.global_position.x - x) < 6.0
				await shot("corpse_4_bite")
		if e._mode != "hold":
			break
	Input.action_release("move_left")
	print("FIEND つかまって何もしない：減ったHP=", 100.0 - p.hp)
	ok["かまれて、最後にはなす"] = cut >= 2 and e._mode != "hold" and p.hp > 0.0 and p.hp < 75.0
	await _corpse_calm(e)
	# 連打すると、ふりほどける
	await wait(0.8)
	p.hp = 100.0
	await _corpse_grab(p, e)
	for k in 8:
		if e._mode != "hold":
			break
		await tap("attack", 0.05)
		await wait(0.05)
	print("FIEND 連打したとき：減ったHP=", 100.0 - p.hp)
	ok["連打で ふりほどける"] = e._mode != "hold" and e.state == Enemy.State.HURT and p.hp > 75.0
	await _corpse_calm(e)
	await wait(0.8)
	# ジャンプでよけると、つめがささる
	p.global_position.x = e.global_position.x - 46.0
	await wait(0.05)
	e._set_facing(-1)
	p._invincible = 0.0
	p.hp = 100.0
	e._start_attack(e.attacks[0])
	await wait(0.38)
	await tap("jump", 0.3)
	await wait(0.32)
	p._invincible = 9999.0
	ok["ジャンプでよけられる"] = p.hp == 100.0
	ok["外すと、つめがささる"] = e._mode == "stuck"
	await shot("corpse_5_stuck")
	h = e.hp
	e.take_hit(5.0, p.global_position.x)
	ok["その間は1.4倍"] = absf(h - e.hp - 7.0) < 0.1
	# 軽い攻撃で倒すと、一度だけ はね起きる
	var souls := Game.souls
	e.take_hit(999.0, p.global_position.x)
	await wait(0.5)
	ok["倒れたふり（経験値は出ない）"] = e._mode == "fallen" and Game.souls == souls
	await shot("corpse_6_fallen")
	await wait(1.6)
	ok["はね起きる"] = e.hp > 0.0 and not e._down and e.state != Enemy.State.DEAD
	await wait(1.5)
	e.take_hit(999.0, p.global_position.x)
	ok["2回目は起きない"] = e.state == Enemy.State.DEAD and Game.souls > souls
	# 強攻撃でとどめ／たおれている間に斬る
	var a: TornCorpse = load("res://scenes/enemies/crawler.tscn").instantiate()
	var b: TornCorpse = load("res://scenes/enemies/crawler.tscn").instantiate()
	for c in [a, b]:
		get_tree().current_scene.add_child(c)
		c.global_position = p.global_position + Vector2(140, -4)
	await wait(0.3)
	a.take_hit(999.0, p.global_position.x, 3.0)
	ok["強攻撃なら、もう起きない"] = a.state == Enemy.State.DEAD
	b.take_hit(999.0, p.global_position.x)
	var early := b.take_hit(5.0, p.global_position.x)
	await wait(0.5)
	b.take_hit(5.0, p.global_position.x)
	ok["たおれている間に斬っても、もう起きない"] = not early and b.state == Enemy.State.DEAD
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND torn_corpse ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


func _corpse_calm(e: TornCorpse) -> void:
	player()._invincible = 9999.0
	e._let_go()
	e._calm(99.0)
	await wait(0.1)


func _corpse_grab(p: Player, e: TornCorpse) -> void:
	p.global_position.x = e.global_position.x - 44.0
	await wait(0.1)
	e._set_facing(-1)
	p._invincible = 0.0
	e._start_attack(e.attacks[0])
	for k in 20:
		await wait(0.05)
		if e._mode != "":
			break


## 森の屍が、地面の中に入っていないか
func corpse_stage() -> void:
	await load_stage(0, 6)
	player()._invincible = 9999.0
	await wait(0.6)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is TornCorpse:
			print("FIEND ", e.name, " マス=", Vector2i(e.global_position / 16.0), " ", e._mode, " 床=", e.is_on_floor(), " 埋まり=", e.test_move(e.global_transform, Vector2.ZERO), " 強敵=", e.elite)
	get_tree().quit()


## つかむ手：かくれる → のびる → たたきつけ → 目が弱点 → もぐって足もとから出る → つかんで投げる
func grave_hand() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: GraveHand = load("res://scenes/enemies/hand.tscn").instantiate()
	e.position = p.global_position + Vector2(150, -4)
	get_tree().current_scene.add_child(e)
	var all := {}
	for a in e.attacks:
		all[a.anim] = a
	e.attacks = [] as Array[AttackData]
	await wait(0.5)
	ok["指だけ出してかくれる"] = e._mode == "hide"
	await shot("hand_1_hide")
	p.global_position.x = e.global_position.x - 60.0
	await wait(0.2)
	ok["近づくとのびる"] = e._mode == "rise"
	await wait(0.7)
	await shot("hand_2_up")
	# たたきつけ
	p._invincible = 0.0
	p.hp = 100.0
	e._start_attack(all["slam"])
	await wait(0.42)
	ok["黄色い合図"] = e._tell() > 0.0 and not e._tell_red()
	await shot("hand_3_tell")
	await wait(0.2)
	ok["たたきつけが当たる"] = p.hp < 100.0
	p._invincible = 9999.0
	await wait(0.35)
	ok["手がのびたまま"] = e._mode == "flat"
	# 遠くからでも、のびた手のひらを斬れる
	p.global_position.x = e.global_position.x - 86.0
	p.velocity = Vector2.ZERO
	await tap("move_right", 0.03)
	var h := e.hp
	await tap("attack", 0.05)
	await wait(0.2)
	await shot("hand_4_flat")
	ok["のびた手のひらを斬れる"] = e.hp < h
	h = e.hp
	e.take_hit(5.0, p.global_position.x, 0.5)
	ok["目は1.8倍"] = absf(h - e.hp - 9.0) < 0.1
	e.hp = e.max_hp
	e.take_hit(5.0, p.global_position.x, 3.0)
	ok["目を強く斬ると苦しむ"] = e._mode == "pain"
	await wait(0.3)
	await shot("hand_5_pain")
	# もぐって、足もとから出る
	p.global_position.x = e.global_position.x - 110.0
	var x0 := e.global_position.x
	var saw := {}
	p.hp = 100.0
	for k in 100:
		await wait(0.05)
		saw[e._mode] = true
		if e._mode == "mound" and saw.size() < 9 and not saw.has("shot") and absf(e.global_position.x - x0) > 40.0:
			saw["shot"] = true
			ok["土の中には当たらない"] = not e.take_hit(5.0, p.global_position.x)
			await shot("hand_6_mound")
		if e._mode == "burst":
			p._invincible = 0.0
		if e._mode == "rise":
			break
	ok["土の中を追ってくる"] = saw.has("mound") and saw.has("burst") and absf(e.global_position.x - p.global_position.x) < 60.0
	ok["足もとから出て当たる"] = p.hp < 100.0
	await shot("hand_7_erupt")
	p._invincible = 9999.0
	await wait(1.2)
	# つかんで投げる
	p.global_position.x = e.global_position.x + 40.0
	p.velocity = Vector2.ZERO
	await wait(0.1)
	e._calm(99.0)
	e._set_facing(1)
	p._invincible = 0.0
	p.hp = 100.0
	e._start_attack(all["grab"])
	await wait(0.4)
	ok["つかみは赤い合図"] = e._tell_red() and e._tell() > 0.0
	for k in 20:
		await wait(0.05)
		if e._mode == "hold":
			break
	ok["つかむ"] = e._mode == "hold"
	await wait(0.35)
	ok["持ち上げる"] = p.global_position.y < e.global_position.y - 20.0
	await shot("hand_8_hold")
	var px0 := e.global_position.x
	await wait(0.45)
	await shot("hand_9_throw")
	await wait(0.6)
	print("FIEND 投げられた：減ったHP=", 100.0 - p.hp, " 飛んだ距離=", p.global_position.x - px0)
	ok["前へ投げられる"] = p.global_position.x > px0 + 80.0 and p.hp < 90.0 and p.hp > 60.0 and not is_instance_valid(Enemy.holder)
	p._invincible = 9999.0
	await wait(1.0)
	e.take_hit(999.0, p.global_position.x)
	await wait(0.6)
	ok["倒せる"] = e.state == Enemy.State.DEAD
	await shot("hand_a_dead")
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND grave_hand ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 置いてある「つかむ手」が、ちゃんと地面から生えるか・もぐれる場所があるか（番号＝ステージ。0が森）
func hand_stage() -> void:
	var args := OS.get_cmdline_user_args()
	for s in [int(args[1]) if args.size() > 1 else 0]:
		await load_stage(s, 6)
		var p := player()
		p._invincible = 9999.0
		await wait(0.6)
		for e in get_tree().get_nodes_in_group("enemies"):
			if e is GraveHand:
				var n := 0
				for k in range(-10, 11):
					n += int(e._spot_ok(e.home.x + k * 14.0))
				print("FIEND ステージ", s + 1, " マス=", Vector2i(e.global_position / 16.0), " ", e._mode, " 生えた=", e._rooted, " 出られる場所=", n, "/21")
	get_tree().quit()


## 骨の弓の射手（弓兵）：ねらい撃ち → 矢の雨 → 刺す → とびのき撃ち → 矢がなくなる → 補充
func bone_archer() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: BoneArcher = load("res://scenes/enemies/archer.tscn").instantiate()
	e.position = p.global_position + Vector2(150, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	await wait(0.1)
	e._cooldown = 99.0
	await wait(0.4)
	# ねらい撃ち
	p._invincible = 0.0
	p.hp = 100.0
	e._set_facing(-1)
	e._set_mode("aim")
	await wait(0.5)
	ok["ねらいの線が出る"] = e._line.visible and e._line.width == 1.0
	await wait(0.35)
	ok["向きが決まると光る（黄）"] = e._line.width == 2.0 and e._tell() > 0.0 and not e._tell_red()
	await shot("archer_1_aim")
	await wait(0.3)
	await shot("archer_2_arrow")
	await wait(0.5)
	ok["矢が当たる"] = p.hp < 100.0
	print("FIEND 矢のダメージ=", 100.0 - p.hp)
	ok["背中の矢がへる"] = e.ammo == 3 and e._ammo_look() == ""
	e._calm(99.0)
	await wait(0.9)
	# 線が決まったあとに転がれば、よけられる
	p.hp = 100.0
	p._invincible = 0.0
	e._set_mode("aim")
	await wait(0.98)
	await tap("roll", 0.05)
	await wait(0.9)
	ok["転がればよけられる"] = p.hp == 100.0
	e._calm(99.0)
	# 矢の雨
	p.hp = 100.0
	e._set_mode("sky")
	await wait(0.8)
	var marks := get_tree().get_nodes_in_group("arrow_rain").size()
	await wait(0.45)
	await shot("archer_3_rain")
	await wait(0.75)
	await shot("archer_4_stuck")
	ok["矢の雨が3本、当たる"] = marks == 3 and p.hp < 100.0 and p.hp > 60.0
	print("FIEND 矢の雨のダメージ=", 100.0 - p.hp)
	e._calm(99.0)
	await wait(0.8)
	# 近づくと、刺して とびのく
	e.ammo = 4
	p.global_position.x = e.global_position.x - 30.0
	p.velocity = Vector2.ZERO
	p._invincible = 0.0
	p.hp = 100.0
	e._cooldown = 0.0
	await wait(0.4)
	ok["近いと刺す"] = e.state == Enemy.State.ATTACK
	await wait(0.13)
	await shot("archer_5_stab")
	var x := e.global_position.x
	await wait(0.45)
	ok["とびのく"] = e._mode == "hop"
	await shot("archer_6_hop")
	await wait(0.5)
	ok["とびのきながら撃つ"] = e.ammo == 3 and absf(e.global_position.x - x) > 40.0 and p.hp < 100.0
	p._invincible = 9999.0
	# 矢がなくなる
	e.ammo = 0
	e._calm(0.0)
	await wait(0.3)
	ok["矢がないと、さがす"] = e._mode == "empty"
	await shot("archer_7_empty")
	var h := e.hp
	e._steady = 5.0
	e.take_hit(4.0, p.global_position.x)
	ok["その間は1.5倍"] = absf(h - e.hp - 6.0) < 0.1
	await wait(2.4)
	ok["矢が4本にもどる"] = e.ammo >= 3
	e.take_hit(999.0, p.global_position.x)
	await wait(0.7)
	ok["倒せる"] = e.state == Enemy.State.DEAD
	await shot("archer_8_dead")
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND bone_archer ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 人面鴉（カラス）：つつく → 仲間と飛び立つ → 急降下 → 地面にささる → 羽 → 倒す
func face_crow() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var es: Array[FaceCrow] = []
	for k in 2:
		var c: FaceCrow = load("res://scenes/enemies/crow.tscn").instantiate()
		c.position = p.global_position + Vector2(160 + k * 60, -80)
		get_tree().current_scene.add_child(c)
		es.append(c)
	var e := es[0]
	await wait(0.4)
	ok["地面でつつく"] = e._mode == "perch" and absf(e.global_position.y - p.global_position.y + FaceCrow.FEET * e._size) < 3.0
	await shot("crow_1_perch")
	p.global_position.x = e.global_position.x - 90.0
	await wait(0.15)
	ok["仲間といっしょに飛び立つ"] = es[0]._mode == "up" and es[1]._mode == "up"
	await wait(0.3)
	await shot("crow_2_up")
	es[1].queue_free()
	await wait(1.2)
	ok["頭の上をまわる"] = e.global_position.y < p.global_position.y - 50.0
	# 急降下が当たる
	e._calm(99.0)
	await wait(0.5)
	p._invincible = 0.0
	p.hp = 100.0
	e._set_mode("caw", "caw")
	await wait(0.4)
	ok["黄色い合図"] = e._tell() > 0.0 and not e._tell_red()
	await shot("crow_3_caw")
	await wait(0.22)
	await shot("crow_4_dive")
	await wait(0.5)
	ok["急降下が当たる"] = p.hp < 100.0
	for k in 10:
		if e._shot_done: break
		await wait(0.05)
	await shot("crow_8_down")
	ok["当てても 地面に落ちて もがく"] = e._mode == "down" and e._shot_done and absf(e.global_position.y - p.global_position.y + FaceCrow.FEET * e._size) < 3.0
	print("FIEND 急降下のダメージ=", 100.0 - p.hp)
	# よけると地面にささる
	p._invincible = 9999.0
	e._calm(99.0)
	await wait(1.0)
	e._set_mode("caw", "caw")
	await wait(0.45)
	p.global_position.x -= 70.0
	for k in 20:
		await wait(0.05)
		if e._mode == "stuck":
			break
	ok["よけると地面にささる"] = e._mode == "stuck"
	await wait(0.2)
	await shot("crow_5_stuck")
	var h := e.hp
	e.take_hit(5.0, p.global_position.x)
	ok["その間は1.6倍"] = absf(h - e.hp - 8.0) < 0.1
	await wait(1.5)
	ok["ぬけて飛ぶ"] = e._mode != "stuck"
	# 羽
	p._invincible = 0.0
	p.hp = 100.0
	e._calm(99.0)
	await wait(1.0)
	e._set_facing(1 if p.global_position.x > e.global_position.x else -1)
	e._set_mode("fan", "fan")
	await wait(0.62)
	ok["羽を3本とばす"] = get_tree().get_nodes_in_group("enemy_shots").size() == 3
	await shot("crow_6_fan")
	await wait(0.6)
	ok["羽が当たる"] = p.hp < 100.0
	await wait(0.5)
	await shot("crow_9_sink")
	ok["羽のあと 低く下りてくる"] = absf(e.global_position.y - p.global_position.y) < 40.0
	e.take_hit(999.0, p.global_position.x)
	await wait(0.8)
	ok["倒すと落ちる"] = e.state == Enemy.State.DEAD and e.is_on_floor()
	await shot("crow_7_dead")
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND face_crow ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 森のカラスが、ちゃんと地面におりているか
func crow_stage() -> void:
	await load_stage(0, 6)
	player()._invincible = 9999.0
	await wait(0.6)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is FaceCrow:
			print("FIEND カラス マス=", Vector2i(e.global_position / 16.0), " ", e._mode, " 埋まり=", e.test_move(e.global_transform, Vector2.ZERO))
	get_tree().quit()


## 肉切りのオーク：横なぎ → たたき切り（ささる） → 鉤で引きよせ → 盾ではじく → 食べる → 倒す
func butcher_orc() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: ButcherOrc = load("res://scenes/enemies/%s.tscn" % _kin("orc")).instantiate()
	e.position = p.global_position + Vector2(140, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	await wait(0.1)
	e._calm(99.0)
	e._hook_cool = 99.0
	e.move_speed = 0.0
	await wait(0.3)
	await shot("orc_0_idle")
	# たたき切り
	p.global_position.x = e.global_position.x - 56.0
	await wait(0.1)
	e._set_facing(-1)
	p._invincible = 0.0
	p.hp = 100.0
	e._start_attack(e.attacks[0])
	await wait(0.42)
	ok["合図"] = e._tell() > 0.0
	await shot("orc_1_wind")
	await wait(0.16)
	await shot("orc_2_chop")
	ok["たたき切りが当たる"] = p.hp < 100.0
	print("FIEND たたき切り=", 100.0 - p.hp)
	await wait(0.5)
	p._invincible = 9999.0
	e._start_attack(e.attacks[0])
	await wait(0.9)
	ok["外すとささる"] = e._mode == "stuck"
	await shot("orc_3_stuck")
	var h := e.hp
	e.take_hit(5.0, p.global_position.x)
	ok["その間は1.4倍"] = absf(h - e.hp - 7.0) < 0.1
	await wait(1.3)
	# 鉤
	e._calm(99.0)
	p.global_position.x = e.global_position.x - 150.0
	p.velocity = Vector2.ZERO
	await wait(0.1)
	p._invincible = 0.0
	p.hp = 100.0
	e._set_facing(-1)
	e._set_mode("throw", "throw")
	await wait(0.5)
	await shot("orc_4_throw")
	for k in 40:
		await wait(0.03)
		if e._mode == "drag":
			break
	ok["鉤が当たって引きよせる"] = e._mode == "drag"
	await wait(0.08)
	await shot("orc_5_drag")
	for k in 40:
		await wait(0.03)
		if e.state == Enemy.State.ATTACK:
			break
	ok["引きよせたあと、たたき切り"] = e.state == Enemy.State.ATTACK and absf(p.global_position.x - e.global_position.x) < 60.0 and not is_instance_valid(Enemy.holder)
	var before := p.hp
	await wait(0.4)
	await tap("roll", 0.05)
	await wait(0.5)
	ok["転がればよけられる"] = p.hp == before
	# 盾ではじく
	p._invincible = 9999.0
	await wait(1.2)
	e._calm(99.0)
	p.global_position.x = e.global_position.x - 130.0
	await wait(0.1)
	await tap("move_right", 0.03)
	await wait(0.2)
	p._invincible = 0.0
	p.hp = 100.0
	p.stamina = 100.0
	e._set_facing(-1)
	e._set_mode("throw", "throw")
	Input.action_press("guard")
	await wait(1.1)
	ok["盾で鉤をはじける"] = p.hp == 100.0 and e._mode in ["hookback", ""]
	Input.action_release("guard")
	p._invincible = 9999.0
	await wait(0.8)
	# 食べる
	e._calm(99.0)
	e.hp = e.max_hp * 0.4
	e._cooldown = 0.0
	p.global_position.x = e.global_position.x - 120.0
	await wait(0.3)
	ok["肉を食べる"] = e._mode == "eat"
	await shot("orc_6_eat")
	e.take_hit(3.0, p.global_position.x)
	ok["斬ると止まる"] = e.state == Enemy.State.HURT
	await wait(0.6)
	h = e.hp
	e._set_mode("eat", "eat")
	await wait(2.0)
	ok["食べ終わると回復"] = e.hp > h + 20.0
	e.take_hit(9999.0, p.global_position.x)
	await wait(0.9)
	ok["倒せる"] = e.state == Enemy.State.DEAD
	await shot("orc_7_dead")
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND butcher_orc ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 墓背負いのトロール：たたきつけと衝撃波 → 動けない → 墓石を投げる → 背中が弱点 → ひざをつく → 倒す
func grave_troll() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: GraveTroll = load("res://scenes/enemies/%s.tscn" % _kin("troll")).instantiate()
	e.position = p.global_position + Vector2(150, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e.move_speed = 0.0
	await wait(0.1)
	e._set_facing(-1)
	e._calm(99.0)
	await wait(0.3)
	await shot("troll_0_idle")
	# たたきつけ
	p.global_position.x = e.global_position.x - 70.0
	await wait(0.1)
	p._invincible = 0.0
	p.hp = 100.0
	e._start_attack(e.attacks[0])
	await wait(0.5)
	ok["赤い合図"] = e._tell() > 0.0 and e._tell_red()
	await shot("troll_1_wind")
	await wait(0.18)
	await shot("troll_2_slam")
	ok["たたきつけが当たる"] = p.hp < 100.0 and p.hp > 0.0
	print("FIEND たたきつけ=", 100.0 - p.hp)
	ok["衝撃波が2つ"] = get_tree().get_nodes_in_group("enemy_shots").size() == 2
	await wait(0.4)
	ok["そのあと動けない"] = e._mode == "down"
	p._invincible = 9999.0
	await wait(1.4)
	# 衝撃波はジャンプでよけられる
	for f in get_tree().get_nodes_in_group("frost_spikes"): f.queue_free()
	p.global_position.x = e.global_position.x - 170.0
	p.velocity = Vector2.ZERO
	await wait(0.1)
	p._invincible = 0.0
	p.hp = 100.0
	e._calm(99.0)
	e._start_attack(e.attacks[0])
	await wait(0.86)
	e._shock = -1.0            # なかまの2回目の衝撃波と とげは kin_moves で見る
	for f in get_tree().get_nodes_in_group("frost_spikes"): f.queue_free()
	await tap("jump", 0.3)
	await wait(0.8)
	ok["衝撃波はジャンプでよけられる"] = p.hp == 100.0
	# 墓石を投げる
	e._calm(99.0)
	await wait(0.2)
	e._set_mode("take")
	await wait(0.7)
	await shot("troll_3_take")
	await wait(0.35)
	await shot("troll_4_throw")
	ok["墓石がへる"] = e.graves == 2 and e._stones.filter(func(s: AnimatedSprite2D) -> bool: return s.visible).size() == 2
	await wait(0.8)
	ok["投げた墓石が当たる"] = p.hp < 100.0
	print("FIEND 墓石=", 100.0 - p.hp)
	p._invincible = 9999.0
	# 背中
	e._calm(99.0)
	e._steady = 99.0
	e.graves = 3
	var h := e.hp
	e.take_hit(10.0, e.global_position.x + 30.0)
	ok["石がある背中は かたい"] = absf(h - e.hp - 4.0) < 0.1
	e.take_hit(1.0, e.global_position.x + 30.0, 3.0)
	ok["強攻撃で石がくだける"] = e.graves == 2
	e.graves = 0
	h = e.hp
	e.take_hit(10.0, e.global_position.x + 30.0)
	ok["石がないと1.7倍"] = absf(h - e.hp - 17.0) < 0.1
	# ふり向くのがおそい
	p.global_position.x = e.global_position.x + 60.0
	await wait(0.3)
	var slow := e.facing == -1
	await wait(0.45)
	ok["ふり向くのがおそい"] = slow and e.facing == 1
	# 体勢をくずす
	e._steady = 0.0
	e._poise = 0.0
	for k in 4:
		e.take_hit(1.0, p.global_position.x, 3.0)
	ok["ひざをつく"] = e._mode == "kneel"
	await wait(0.4)
	await shot("troll_5_kneel")
	e.take_hit(99999.0, p.global_position.x)
	await wait(1.0)
	ok["倒せる"] = e.state == Enemy.State.DEAD
	await shot("troll_6_dead")
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND grave_troll ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 墓守の大狼（ボス）：かみつき・なぎはらい・突進とすき・かねと うで・とびかかり・第2形態・やみ・倒す
func big_wolf() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: GraveWolf = load("res://scenes/enemies/boss_grave_wolf.tscn").instantiate()
	e.position = p.global_position + Vector2(170, -4)
	e.summon = null
	get_tree().current_scene.add_child(e)
	var x0 := e.global_position.x
	e.arena_left = x0 - 260.0
	e.arena_right = x0 + 260.0
	await wait(0.2)
	e._set_facing(-1)
	await shot("bw_0_idle")
	e.start_fight()
	e._toll = 999.0
	e._cooldown = 999.0
	await wait(0.6)
	await shot("bw_1_roar")
	await wait(0.6)
	var calm := func() -> void:
		e._cancel_move()
		e._leaping = false
		e._combo_left = 0
		e._toll = 999.0
		e._vanish = 999.0
		e._cooldown = 999.0
		e._enter(Enemy.State.CHASE)
	# 近くの技
	for a in ["slash", "sweep"]:
		calm.call()
		e.global_position.x = x0
		e._set_facing(-1)
		p.global_position.x = x0 - 86.0
		p.velocity = Vector2.ZERO
		await wait(0.1)
		p._invincible = 0.0
		p.hp = 100.0
		e._begin(e._find_attack(a))
		await wait(0.33)
		ok[a + "の黄色い合図"] = e._tell() > 0.0 and not e._tell_red()
		await shot("bw_2_%s_wind" % a)
		await wait(0.14)
		await shot("bw_3_%s" % a)
		await wait(0.1)
		ok[a + "が当たる"] = p.hp < 100.0
		print("FIEND ", a, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(0.6)
	# 突進：当たる → すべって すき
	calm.call()
	e.global_position.x = x0 + 60.0
	p.global_position.x = x0 - 100.0
	p.velocity = Vector2.ZERO
	await wait(0.4)
	p._invincible = 0.0
	p.hp = 100.0
	e._start_move("rush")
	await wait(0.5)
	ok["突進の合図"] = e._tell() > 0.0 and not e._tell_red()
	await shot("bw_4_rush_ready")
	await wait(0.3)
	await shot("bw_5_rush")
	await wait(0.9)
	ok["突進が当たる"] = p.hp < 100.0
	print("FIEND 突進=", 100.0 - p.hp)
	p._invincible = 9999.0
	ok["すべって すき"] = e.is_open()
	await shot("bw_6_skid")
	var h := e.hp
	e.take_hit(10.0, e.global_position.x, 0.0)
	ok["すきは1.3倍"] = absf(h - e.hp - 13.0) < 0.1
	await wait(1.4)
	ok["突進が終わる"] = e._move != "rush" or e._step == "ready"
	# かね：立ち止まると当たり、走れば当たらない
	for run in [false, true]:
		calm.call()
		e.global_position.x = x0 + 150.0
		p.global_position.x = x0 - 250.0
		await wait(0.3)
		p._invincible = 0.0
		p.hp = 100.0
		e._start_move("toll")
		if run:
			Input.action_press("move_right")
		var t := 0.0
		while t < 2.9:
			await wait(0.1)
			t += 0.1
			if not run and absf(t - 1.5) < 0.05:
				await shot("bw_7_toll")
		Input.action_release("move_right")
		ok["かね：" + ("走れば当たらない" if run else "止まると当たる")] = (p.hp == 100.0) == run
		print("FIEND かね 走る=", run, " ", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(0.6)
	# とびかかり
	calm.call()
	e.global_position.x = x0 + 100.0
	p.global_position.x = x0 - 80.0
	await wait(0.4)
	e._begin(e._find_attack("leap"))
	await wait(0.45)
	await shot("bw_8_leap")
	await wait(0.45)
	ok["着地でたたきつけ"] = e._attack != null and e._attack.anim == "slam"
	await shot("bw_9_slam")
	await wait(0.8)
	# 第2形態
	e._toll = 999.0
	e.take_hit(e.hp - e.max_hp * 0.49, p.global_position.x, 0.0)
	await wait(0.7)
	ok["第2形態の絵"] = e.phase == 2 and str(e.sprite.animation).ends_with("_2")
	await shot("bw_a_phase2")
	await wait(0.6)
	calm.call()
	e._start_move("vanish")
	await wait(0.8)
	h = e.hp
	e.take_hit(10.0, e.global_position.x)
	ok["やみの中は当たらない"] = e.hp == h and e.sprite.modulate.a == 0.0
	await wait(0.7)
	ok["目だけ光る"] = e._eyes.visible
	await shot("bw_b_eyes")
	await wait(0.6)
	ok["あらわれて突進"] = e._move == "rush" and e.sprite.modulate.a == 1.0 and e.collision_layer == 4
	await wait(3.0)
	calm.call()
	e._start_move("rush")
	await wait(1.0)
	e._on_stagger(0.0, 0.0)
	await wait(0.4)
	ok["体勢をくずす"] = e.state == Enemy.State.HURT and e._move == "" and e.sprite.speed_scale == 1.0
	await shot("bw_c_stagger")
	e.take_hit(99999.0, p.global_position.x)
	await wait(1.3)
	ok["倒せる"] = e.state == Enemy.State.DEAD
	await shot("bw_d_dead")
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND big_wolf ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 本物のボス部屋で 人喰い狼と戦う（扉から入る → 立ったまま14秒 → 削って倒す → 技をおぼえる）
func red_wolf_stage() -> void:
	Game.new_game()
	Game.seen_intro = []
	await load_stage(0, 0)
	var p := player()
	var gate: Node2D = get_tree().get_first_node_in_group("boss_gates")
	var b: Boss = get_tree().get_first_node_in_group("boss")
	p.global_position = gate.global_position + Vector2(-16, 0)
	await wait(0.4)
	gate.interact(p)
	await wait(1.6)
	print("FIEND 部屋の幅=", b.arena_right - b.arena_left, " 戦い開始=", b.active)
	await shot("rws_start")
	var took := 0.0
	var seen := {}
	p.hp = 100.0
	for i in 280:
		await wait(0.05)
		seen[b._move if b._move != "" else (b._attack.anim if b.state == Enemy.State.ATTACK else "歩き")] = true
		took += 100.0 - p.hp
		p.hp = 100.0
	print("FIEND 立ったまま14秒のダメージ=", took, " 出した技=", seen.keys())
	p._invincible = 9999.0
	seen = {}
	b.take_hit(b.hp - b.max_hp * 0.48, p.global_position.x, 0.5, 0.0)
	var low := b.arena_right
	var high := b.arena_left
	for i in 500:
		await wait(0.05)
		seen[b._move if b._move != "" else (b._attack.anim if b.state == Enemy.State.ATTACK else "歩き")] = true
		low = minf(low, b.global_position.x)
		high = maxf(high, b.global_position.x)
		if i == 120:
			await shot("rws_phase2")
	print("FIEND 第2形態25秒 技=", seen.keys(), " 部屋の中=", low >= b.arena_left - 8.0 and high <= b.arena_right + 8.0, " はみ出し=%.2f %.2f" % [b.arena_left - low, high - b.arena_right], " 床の上=", b.is_on_floor())
	while is_instance_valid(b) and b.state != Enemy.State.DEAD:
		b.take_hit(80.0, p.global_position.x, 0.5, 0.0)
		await wait(0.3)
	await wait(4.0)
	print("FIEND red_wolf_stage 倒した=", Game.defeated_bosses.has("red_wolf"), " 技=", Game.skills)
	get_tree().quit()


## ろうそくの衛兵：斬る・外すと すき・角ぶえ・火が消える・でたらめな剣が仲間に当たる・火がともる・倒す
func candle_guard() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var mk := func(x: float) -> CandleGuard:
		var e: CandleGuard = load("res://scenes/enemies/soldier.tscn").instantiate()
		e.position = p.global_position + Vector2(x, -4)
		get_tree().current_scene.add_child(e)
		e.leash = 3000.0
		e._horn_cool = 99.0
		return e
	var e: CandleGuard = mk.call(150.0)
	await wait(0.1)
	e._set_facing(-1)
	e._calm(99.0)
	await wait(0.2)
	await shot("cg_0_walk")
	for i in 2:
		e._calm(99.0)
		p.global_position.x = e.global_position.x - [44.0, 60.0][i]
		await wait(0.1)
		p._invincible = 0.0
		p.hp = 100.0
		e._start_attack(e.attacks[i])
		await wait(0.34)
		await shot("cg_1_wind%d" % i)
		await wait(0.18)
		await shot("cg_2_hit%d" % i)
		await wait(0.15)
		ok[e.attacks[i].anim + "が当たる"] = p.hp < 100.0
		print("FIEND ", e.attacks[i].anim, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(0.6)
	# 外すと すき
	e._calm(99.0)
	p.global_position.x = e.global_position.x - 190.0
	e._start_attack(e.attacks[1])
	await wait(0.95)
	ok["外すと すき"] = e._mode == "stuck"
	await shot("cg_3_stuck")
	await wait(0.9)
	# 角ぶえ
	var f: CandleGuard = mk.call(e.global_position.x - p.global_position.x + 46.0)
	await wait(0.3)
	e._calm(0.0)
	e._horn_cool = 0.0
	await wait(0.75)
	await shot("cg_4_horn")
	ok["角ぶえで2人とも いきりたつ"] = e._rally > 0.0 and f._rally > 0.0 and e.move_speed > e._base_speed
	await wait(0.6)
	# 火が消える
	e._calm(99.0)
	f._calm(99.0)
	e.take_hit(5.0, e.global_position.x - 20.0, 3.0)
	ok["強攻撃で火が消える"] = e.is_dark() and e._mode == "snuff" and f._rally > 0.0
	await wait(0.8)
	ok["手さぐり"] = e._mode in ["grope", "flail"]
	await shot("cg_5_grope")
	var h := e.hp
	e.take_hit(10.0, e.global_position.x - 20.0, 0.1)
	ok["暗い間は1.35倍"] = absf(h - e.hp - 13.5) < 0.1
	# でたらめな剣が仲間に
	f.global_position.x = e.global_position.x + 30.0
	f._calm(99.0)
	h = f.hp
	e._blind_dir = 1
	e._set_facing(1)
	e._set_mode("flail")
	await wait(0.4)
	await shot("cg_6_flail")
	ok["仲間に当たる"] = f.hp < h
	await wait(5.5)
	ok["火がまたともる"] = not e.is_dark() and e._mode != "grope" and e._light.enabled
	e.take_hit(9999.0, p.global_position.x)
	await wait(0.9)
	ok["倒せる"] = e.state == Enemy.State.DEAD and not e._light.enabled
	await shot("cg_7_dead")
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND candle_guard ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 皮ばりコウモリ：ぶら下がる・起きる・止まっていれば見つからない・動くと とびこむ・血をすう・ふりはらう・倒す
func skin_bat() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	var ok := {}
	p._invincible = 0.0
	# 天じょうを作る
	var roof := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	cs.shape = RectangleShape2D.new()
	cs.shape.size = Vector2(80, 8)
	roof.add_child(cs)
	get_tree().current_scene.add_child(roof)
	roof.global_position = p.global_position + Vector2(100, -110)
	await wait(0.1)
	var e: SkinBat = load("res://scenes/enemies/bat.tscn").instantiate()
	e.position = p.global_position + Vector2(100, -60)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	await wait(0.3)
	ok["ぶら下がる"] = e._mode == "hang"
	await shot("sb_0_hang")
	Input.action_press("move_right")
	await wait(0.75)
	Input.action_release("move_right")
	ok["下を通ると起きる"] = e._mode != "hang"
	await shot("sb_1_wake")
	await wait(0.6)
	# 止まっていれば見つからない
	p.hp = 100.0
	e._set_mode("echo", "echo")
	await wait(0.4)
	await shot("sb_2_echo")
	await wait(0.5)
	ok["止まっていれば見つからない"] = e._mode != "dive" and p.hp == 100.0
	# 動くと とびこむ → 血をすう
	e._calm(99.0)
	await wait(0.5)
	e.global_position = p.global_position + Vector2(50, -75)
	Input.action_press("move_left")
	e._set_mode("echo", "echo")
	var t := 0.0
	while t < 2.0 and e._mode != "latch":
		await wait(0.03)
		t += 0.03
		if e._mode == "dive" and not ok.has("動くと とびこむ"):
			ok["動くと とびこむ"] = true
			await shot("sb_3_dive")
	Input.action_release("move_left")
	ok["すいつく"] = e._mode == "latch"
	var h := p.hp
	await wait(0.6)
	await shot("sb_4_latch")
	ok["血をすう"] = p.hp < h
	print("FIEND コウモリ とびこみと1口=", 100.0 - p.hp)
	await tap("attack", 0.1)
	await wait(0.15)
	ok["剣で ふりはらう"] = e._mode == "daze" or e.state in [Enemy.State.HURT, Enemy.State.DEAD]
	await shot("sb_5_daze")
	e.take_hit(9999.0, p.global_position.x)
	await wait(0.6)
	ok["倒せる"] = not is_instance_valid(e) or e.state == Enemy.State.DEAD
	await shot("sb_6_dead")
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND skin_bat ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 第2ステージの敵が、本物のステージで ちゃんと置かれているか
func castle_stage() -> void:
	await load_stage(1, 1)
	var n := {}
	var hang := 0
	await wait(0.5)
	for e in get_tree().get_nodes_in_group("enemies"):
		var f: String = e.scene_file_path.get_file()
		n[f] = n.get(f, 0) + 1
		if e is SkinBat:
			hang += 1 if e._mode == "hang" else 0
			print("FIEND コウモリ ", (e.global_position / 16.0).floor(), " ", e._mode)
	print("FIEND castle_stage ", n, " ぶら下がり=", hang)
	get_tree().quit()


## 鉄の処女の騎士：斬る・よろい・とじこめる・連打で出る・よけると すき・ひざをつく・倒す
func maiden_knight() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: MaidenKnight = load("res://scenes/enemies/heavy_knight.tscn").instantiate()
	e.position = p.global_position + Vector2(150, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e.move_speed = 0.0
	await wait(0.1)
	e._set_facing(-1)
	e._calm(99.0)
	e._grab_cool = 999.0
	await wait(0.3)
	await shot("mk_0_idle")
	for i in 2:
		e._calm(99.0)
		p.global_position.x = e.global_position.x - 70.0
		await wait(0.1)
		p._invincible = 0.0
		p.hp = 100.0
		e._start_attack(e.attacks[i])
		await wait(e.attacks[i].hit_from - 0.1)
		await shot("mk_1_wind%d" % i)
		await wait(0.2)
		await shot("mk_2_hit%d" % i)
		ok[e.attacks[i].anim + "が当たる"] = p.hp < 100.0
		print("FIEND ", e.attacks[i].anim, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(0.8)
	# よろい
	e._calm(99.0)
	e._steady = 99.0
	var h := e.hp
	e.take_hit(10.0, e.global_position.x - 30.0, 0.1)
	ok["前の弱攻撃は へる"] = absf(h - e.hp - 5.5) < 0.1
	h = e.hp
	e.take_hit(10.0, e.global_position.x + 30.0, 0.1)
	ok["後ろは へらない"] = absf(h - e.hp - 10.0) < 0.1
	# とじこめる（何もしない → 3回さされる ／ 連打 → はやく出る）
	for mash in [false, true]:
		e._calm(99.0)
		p.global_position.x = e.global_position.x - 80.0
		p.velocity = Vector2.ZERO
		await wait(0.3)
		p._invincible = 0.0
		p.hp = 100.0
		e._set_mode("open")
		await wait(0.55)
		ok["赤い合図"] = e._tell() > 0.0 and e._tell_red()
		if not mash:
			await shot("mk_3_open")
		await wait(0.3)
		if not mash:
			await shot("mk_4_lunge")
		var t := 0.0
		while e._mode == "lunge" and t < 1.0:
			await wait(0.05)
			t += 0.05
		ok["とじこめる"] = e._mode == "closed" and not p.visible
		if not mash:
			await wait(0.2)
			await shot("mk_5_closed")
		t = 0.0
		while e._mode == "closed" and t < 4.0:
			if mash:
				await tap("attack", 0.03)
			await wait(0.03)
			t += 0.06
		print("FIEND とじこめ 連打=", mash, " ダメージ=", 100.0 - p.hp)
		ok["出たら見える"] = p.visible and Enemy.holder == null
		p._invincible = 9999.0
		await wait(0.3)
		if mash:
			ok["ぬけ出すと すき"] = e._mode == "miss"
			await shot("mk_6_miss")
			h = e.hp
			e._steady = 99.0
			e.take_hit(10.0, e.global_position.x - 30.0, 0.1)
			ok["開いた胸は1.6倍"] = absf(h - e.hp - 16.0) < 0.1
		await wait(1.6)
	# 体勢をくずす
	e._calm(99.0)
	e._steady = 0.0
	e._poise = 0.0
	for k in 3:
		e.take_hit(1.0, p.global_position.x, 3.0)
	ok["ひざをつく"] = e._mode == "kneel"
	await wait(0.4)
	await shot("mk_7_kneel")
	e.take_hit(99999.0, p.global_position.x)
	await wait(1.0)
	ok["倒せる"] = e.state == Enemy.State.DEAD and p.visible
	await shot("mk_8_dead")
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND maiden_knight ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 首なしの騎士：ふりまわしと はじき・たたきつけと すき・横なぎ・さけび（向きで変わる）・ひざをつく・倒す
func headless_knight() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: HeadlessKnight = load("res://scenes/enemies/headless.tscn").instantiate()
	e.position = p.global_position + Vector2(150, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e.move_speed = 0.0
	await wait(0.1)
	var calm := func() -> void:
		e._calm(99.0)
		e._whirl_cool = 99.0
		e._scream_cool = 99.0
		p.velocity = Vector2.ZERO
	calm.call()
	await wait(0.3)
	await shot("hk_0_idle")
	for i in 2:
		calm.call()
		p.global_position.x = e.global_position.x - [110.0, 60.0][i]
		await wait(0.1)
		p._invincible = 0.0
		p.hp = 100.0
		e._start_attack(e.attacks[i])
		await wait(e.attacks[i].hit_from - 0.1)
		await shot("hk_1_wind%d" % i)
		await wait(0.22)
		await shot("hk_2_hit%d" % i)
		ok[e.attacks[i].anim + "が当たる"] = p.hp < 100.0
		print("FIEND ", e.attacks[i].anim, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		if i == 0:
			await wait(0.35)
			ok["首がめりこむ"] = e._mode == "stuck"
			var h0 := e.hp
			e._steady = 99.0
			e.take_hit(10.0, e.global_position.x - 100.0, 0.1)
			ok["首をねらうと1.75倍"] = absf(h0 - e.hp - 17.5) < 0.1
		await wait(1.3)
	# ふりまわし
	calm.call()
	p.global_position.x = e.global_position.x - 40.0
	p._invincible = 0.0
	p.hp = 100.0
	e._set_mode("whirl")
	await wait(0.3)
	var h := e.hp
	ok["回っている間は はじく"] = not e.take_hit(10.0, e.global_position.x - 30.0) and e.hp == h
	await shot("hk_3_whirl")
	await wait(0.2)
	ok["ふりまわしが当たる"] = p.hp < 100.0
	print("FIEND ふりまわし=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(3.2)
	# さけび
	for away in [false, true]:
		calm.call()
		p.global_position.x = e.global_position.x - 90.0
		await wait(0.2)
		p.facing = -1 if away else 1
		p._invincible = 0.0
		p.hp = 100.0
		e._set_mode("scream")
		await wait(0.6)
		ok["さけびの赤い合図"] = e._tell() > 0.0 and e._tell_red()
		if not away:
			await shot("hk_4_scream")
		await wait(0.35)
		if not away:
			await shot("hk_5_shriek")
		ok["さけび：" + ("背を向ければ平気" if away else "向いていると しびれる")] = (p.hp == 100.0) == away
		p._invincible = 9999.0
		await wait(1.2)
	calm.call()
	e._steady = 0.0
	e._poise = 0.0
	for k in 3:
		e.take_hit(1.0, p.global_position.x, 3.0)
	ok["ひざをつく"] = e._mode == "kneel"
	await wait(0.3)
	await shot("hk_6_kneel")
	e.take_hit(99999.0, p.global_position.x)
	await wait(1.0)
	ok["倒せる"] = e.state == Enemy.State.DEAD
	await shot("hk_7_dead")
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND headless_knight ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 魂刈りの死神：大鎌とすき・消えて後ろに出る・経験値をうばう・倒すと1.5倍でもどる
func soul_reaper() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: SoulReaper = load("res://scenes/enemies/reaper.tscn").instantiate()
	e.position = p.global_position + Vector2(100, -36)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	await wait(0.1)
	var calm := func() -> void:
		e._calm(99.0)
		e._blink_cool = 99.0
		e._snatch_cool = 99.0
		e.global_position = p.global_position + Vector2(66, -36)
		e._set_facing(-1)
	calm.call()
	await wait(0.3)
	await shot("sr_0_idle")
	calm.call()
	p._invincible = 0.0
	p.hp = 100.0
	e._start_attack(e.attacks[0])
	await wait(0.42)
	ok["黄色い合図"] = e._tell() > 0.0 and not e._tell_red()
	await shot("sr_1_wind")
	await wait(0.18)
	await shot("sr_2_reap")
	await wait(0.1)
	ok["大鎌が当たる"] = p.hp < 100.0
	print("FIEND 大鎌=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.4)
	ok["鎌のあと すき"] = e._mode == "tired"
	await shot("sr_3_tired")
	var h := e.hp
	e._steady = 99.0
	e.take_hit(10.0, p.global_position.x, 0.1)
	ok["すきは1.4倍"] = absf(h - e.hp - 14.0) < 0.1
	# 消えて後ろへ
	calm.call()
	p.facing = 1
	e._set_mode("blink", "idle")
	await wait(0.75)
	ok["消えている間は当たらない"] = not e.take_hit(10.0, p.global_position.x)
	await shot("sr_4_shadow")
	await wait(0.4)
	ok["後ろに出る"] = e.global_position.x < p.global_position.x and e.facing == 1 and e.sprite.modulate.a > 0.1 and e.collision_layer == 4
	await wait(0.1)
	await shot("sr_5_rise")
	await wait(2.0)
	# 経験値をうばう
	calm.call()
	Game.souls = 1000
	p._invincible = 0.0
	p.hp = 100.0
	e._set_mode("snatch", "snatch")
	await wait(0.4)
	ok["赤い合図"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.2)
	await shot("sr_6_snatch")
	await wait(0.3)
	ok["経験値をうばう"] = Game.souls == 800 and e.stolen == 200 and e._mode == "eat"
	print("FIEND うばう ダメージ=", 100.0 - p.hp)
	await shot("sr_7_eat")
	p._invincible = 9999.0
	await wait(1.0)
	ok["食べて強くなる"] = e._fed and str(e.sprite.animation).ends_with("_1")
	await shot("sr_8_fed")
	var gain := e.souls
	e.take_hit(99999.0, p.global_position.x)
	await wait(1.2)
	print("FIEND 経験値=", Game.souls, " 死神の経験値=", gain)
	ok["1.5倍でもどる"] = Game.souls >= 1100
	await shot("sr_9_dead")
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND soul_reaper ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 灰冠の王（ボス）：3つの斬り方・すわりこみ・玉座の守り・第2形態・火の柱・火のあと・倒す
func ash_king() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: AshKing = load("res://scenes/enemies/boss_ash_king.tscn").instantiate()
	e.position = p.global_position + Vector2(170, -4)
	get_tree().current_scene.add_child(e)
	var x0 := e.global_position.x
	e.arena_left = x0 - 260.0
	e.arena_right = x0 + 260.0
	await wait(0.2)
	e._set_facing(-1)
	await shot("ak_0_idle")
	e.start_fight()
	await wait(0.8)
	var y0 := e.global_position.y
	var calm := func(gap: float) -> void:
		e._cancel_move()
		e._leaping = false
		e._combo = 0
		e._sit = 999.0
		e._cooldown = 999.0
		e._enter(Enemy.State.CHASE)
		e.global_position = Vector2(x0, y0)
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
	for a in ["slash", "sweep", "thrust"]:
		calm.call(80.0 if a != "thrust" else 150.0)
		await wait(0.1)
		p._invincible = 0.0
		p.hp = 100.0
		e._begin(e._find_attack(a))
		await wait(0.33)
		ok[a + "の黄色い合図"] = e._tell() > 0.0 and not e._tell_red()
		await shot("ak_1_%s_wind" % a)
		await wait(0.17)
		await shot("ak_2_%s" % a)
		await wait(0.12)
		ok[a + "が当たる"] = p.hp < 100.0
		print("FIEND ", a, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(0.6)
	# すわりこみ
	calm.call(120.0)
	p._invincible = 0.0
	p.hp = 100.0
	e._start_move("sit")
	await wait(0.55)
	ok["すわりこみの赤い合図"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.2)
	await shot("ak_3_sit")
	ok["衝撃波が2つ"] = get_tree().get_nodes_in_group("enemy_shots").size() == 2
	p._invincible = 9999.0
	var h := e.hp
	e.take_hit(10.0, e.global_position.x - 30.0, 0.0)
	ok["すわると すき"] = absf(h - e.hp - 13.0) < 0.1
	await wait(1.4)
	# 玉座の守り
	calm.call(80.0)
	h = e.hp
	e.take_hit(10.0, e.global_position.x + 30.0, 0.0)
	ok["後ろは玉座が守る"] = absf(h - e.hp - 3.5) < 0.1
	# 第2形態
	e.take_hit(e.hp - e.max_hp * 0.49, e.global_position.x - 30.0, 0.0)
	await wait(0.35)
	await shot("ak_4_break")
	await wait(0.4)
	ok["第2形態の絵"] = e.phase == 2 and str(e.sprite.animation).ends_with("_2")
	await wait(0.4)
	calm.call(80.0)
	h = e.hp
	e.take_hit(10.0, e.global_position.x + 30.0, 0.0)
	ok["玉座がないと後ろも効く"] = absf(h - e.hp - 10.0) < 0.1
	calm.call(150.0)
	e._begin(e._find_attack("thrust"))
	await wait(0.75)
	await shot("ak_5_firethrust")
	ok["火のあとが残る"] = get_tree().current_scene.find_children("*", "BossHazard", true, false).size() > 0 or e.get_parent().get_children().any(func(c: Node) -> bool: return c is BossHazard)
	await wait(1.0)
	calm.call(120.0)
	p._invincible = 0.0
	p.hp = 100.0
	e._start_move("sit")
	await wait(1.62)
	await shot("ak_6_pillars")
	await wait(0.6)
	ok["火の柱が当たる"] = p.hp < 100.0
	print("FIEND 火の柱=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(1.0)
	e._on_stagger(0.0, 0.0)
	await wait(0.4)
	ok["体勢をくずす"] = e.state == Enemy.State.HURT
	await shot("ak_7_stagger")
	e.take_hit(99999.0, p.global_position.x)
	await wait(1.2)
	ok["倒せる"] = e.state == Enemy.State.DEAD
	await shot("ak_8_dead")
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND ash_king ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 灰冠の王を、お城のボス部屋で戦う：14秒立っているだけ → 少しずつ削る → 倒すと技をおぼえる
func ash_king_stage() -> void:
	Game.new_game()
	Game.seen_intro = []
	await load_stage(1, 1)
	var p := player()
	var b := get_tree().get_first_node_in_group("boss") as Boss
	var gate := get_tree().get_first_node_in_group("boss_gates")
	await tele(63, 56.8)
	await wait(0.5)
	gate.interact(p)
	await wait(2.0)
	await shot("aks_0")
	var used := {}
	var took := 0.0
	for i in 140:
		p.hp = 1000.0
		await wait(0.1)
		took += 1000.0 - p.hp
		used[b._move if b._move != "" else (b._attack.anim if b.state == Enemy.State.ATTACK else "-")] = true
	print("FIEND ", "OK" if p.global_position.x > gate.global_position.x else "NG", " 主人公が霧の門の外へ出ない")
	print("FIEND 1形態 14秒立っているだけ ダメージ=", took, " わざ=", used.keys())
	used.clear()
	p._invincible = 9999.0
	b.take_hit(b.hp - b.max_hp * 0.49, b.global_position.x + b.facing * 20.0, 0.0)
	for i in 200:
		await wait(0.1)
		used[b._move if b._move != "" else (b._attack.anim if b.state == Enemy.State.ATTACK else "-")] = true
	print("FIEND 2形態 わざ=", used.keys(), " phase=", b.phase)
	b.take_hit(99999.0, p.global_position.x)
	await wait(6.0)
	print("FIEND 倒したあと 技=", Game.has_skill("plunge"), " 消えた=", not is_instance_valid(b))
	get_tree().quit()


## 鍵穴の獄卒：2つの攻撃・おり（つかまる／よける／こわす）・腹が開く・倒す
func keyhole_jailer() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: KeyholeJailer = load("res://scenes/enemies/jailer.tscn").instantiate()
	e.position = p.global_position + Vector2(150, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e._call_cool = 999.0
	e._cooldown = 999.0
	var x0 := e.global_position.x
	await wait(0.4)
	await shot("kj_0_idle")
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._call_cool = 99.0
		e.global_position.x = x0
		e._set_facing(-1)
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	for i in 2:
		calm.call([60.0, 90.0][i])
		await wait(0.1)
		p._invincible = 0.0
		e._start_attack(e.attacks[i])
		await wait(e.attacks[i].hit_from - 0.1)
		ok["合図%d" % i] = e._tell() > 0.0 and e._tell_red() == (i == 0)
		await shot("kj_1_wind%d" % i)
		await wait(0.2)
		await shot("kj_2_hit%d" % i)
		ok[e.attacks[i].anim + "が当たる"] = p.hp < 100.0
		print("FIEND ", e.attacks[i].anim, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(1.0)
	# おり：よける
	e.move_speed = 0.0
	calm.call(120.0)
	p._invincible = 0.0
	e._set_mode("call")
	await wait(0.9)
	await shot("kj_3_shadow")
	p.global_position.x -= 45.0
	await wait(0.6)
	ok["影から出れば よけられる"] = p.hp == 100.0 and not e._trapped()
	await wait(2.2)
	# おり：つかまる
	calm.call(120.0)
	p._invincible = 0.0
	e._set_mode("call")
	await wait(1.3)
	ok["おりに つかまる"] = e._trapped() and p.hp < 100.0
	print("FIEND おり=", 100.0 - p.hp)
	await shot("kj_4_caught")
	var cx := e._cage.global_position.x
	await wait(0.6)
	Input.action_press("move_left")
	await wait(0.6)
	Input.action_release("move_left")
	ok["外へ出られない"] = absf(p.global_position.x - cx) < 12.0
	for i in 4:
		await tap("attack", 0.05)
		await wait(0.3)
		if i == 2:
			await shot("kj_5_breaking")
	ok["攻撃で こわせる"] = not e._trapped() and Enemy.holder == null
	await wait(0.8)
	# つかまったまま：鍵でさされる
	e.move_speed = 32.0
	calm.call(110.0)
	p._invincible = 0.0
	e._set_mode("call")
	await wait(1.4)
	var h := p.hp
	await wait(2.8)
	ok["つかまると さされる"] = p.hp < h
	print("FIEND とじこめ中の つき=", h - p.hp)
	p._invincible = 9999.0
	await wait(1.5)
	# 体勢をくずす
	calm.call(60.0)
	e._on_stagger(0.0, 0.0)
	await wait(0.2)
	h = e.hp
	e.take_hit(10.0, p.global_position.x, 0.1)
	ok["腹が開くと1.5倍"] = absf(h - e.hp - 15.0) < 0.1
	await shot("kj_6_kneel")
	e.take_hit(9999.0, p.global_position.x)
	await wait(0.9)
	await shot("kj_7_dead")
	ok["倒せる"] = not is_instance_valid(e) or e.state == Enemy.State.DEAD
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND keyhole_jailer ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## またたかぬ目：見ている間は動かない・背を向けると来る・光（当たる／よける）・つかれる・倒す
func staring_eye() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: StaringEye = load("res://scenes/enemies/gazer.tscn").instantiate()
	e.position = p.global_position + Vector2(130, -44)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e.stare_time = 999.0
	var at := e.position
	p.facing = 1
	await wait(1.2)
	await shot("se_0_idle")
	ok["見ている間は動かない"] = e.global_position.distance_to(at) < 8.0
	p._set_facing(-1) if p.has_method("_set_facing") else p.set("facing", -1)
	await wait(0.5)
	await shot("se_1_creep")
	ok["背を向けると来る"] = e.global_position.x < at.x - 25.0
	p._invincible = 0.0
	p.hp = 100.0
	for i in 30:
		await wait(0.05)
		if e.state == Enemy.State.ATTACK and e._t > 0.2:
			break
	await shot("se_2_bitewind")
	await wait(0.3)
	await shot("se_3_bite")
	ok["かみつく"] = p.hp < 100.0
	print("FIEND かみつき=", 100.0 - p.hp)
	for dodge in [false, true]:
		p.facing = 1
		p._invincible = 0.0
		p.velocity = Vector2.ZERO
		await wait(0.6)
		p.hp = 100.0
		e._calm(99.0)
		e.global_position = at
		p.global_position.x = at.x - 130.0
		await wait(0.1)
		e._set_mode("charge")
		await wait(0.8)
		ok["赤い合図"] = e._tell() > 0.0 and e._tell_red()
		if dodge:
			p.global_position.y -= 45.0
			p.velocity.y = -120.0
		else:
			await shot("se_4_charge")
		await wait(0.25)
		if not dodge:
			await shot("se_5_beam")
		await wait(0.2)
		ok["よけられる" if dodge else "光が当たる"] = (p.hp == 100.0) == dodge
		if not dodge:
			print("FIEND 光=", 100.0 - p.hp)
			await wait(1.0)
			await shot("se_6_daze")
			ok["つかれて落ちる"] = e._mode == "daze" and e.global_position.y > at.y + 10.0
			var h := e.hp
			e.take_hit(10.0, p.global_position.x, 0.0, 0.0)
			ok["つかれると1.5倍"] = absf(h - e.hp - 15.0) < 0.1
		await wait(2.2)
	e.take_hit(9999.0, p.global_position.x)
	await wait(0.45)
	await shot("se_7_dead")
	ok["倒せる"] = not is_instance_valid(e) or e.state == Enemy.State.DEAD
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND staring_eye ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 水ぶくれの屍：2つの攻撃・うつぶせ・ふくらんで はれつ（主人公と敵に当たる）・はれつ前に倒す
func water_corpse() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var make := func(dx: float) -> WaterCorpse:
		var n: WaterCorpse = load("res://scenes/enemies/bloated.tscn").instantiate()
		n.position = p.global_position + Vector2(dx, -4)
		get_tree().current_scene.add_child(n)
		n.leash = 3000.0
		n._cooldown = 99.0
		return n
	var e: WaterCorpse = make.call(120.0)
	var x0 := e.global_position.x
	await wait(0.4)
	await shot("wc_0_idle")
	for i in 2:
		e._calm(99.0)
		e.global_position.x = x0
		e._set_facing(-1)
		p.global_position.x = x0 - [40.0, 66.0][i]
		p.velocity = Vector2.ZERO
		await wait(0.1)
		p._invincible = 0.0
		p.hp = 100.0
		e._start_attack(e.attacks[i])
		await wait(e.attacks[i].hit_from - 0.12)
		await shot("wc_1_wind%d" % i)
		await wait(0.22)
		await shot("wc_2_hit%d" % i)
		ok[e.attacks[i].anim + "が当たる"] = p.hp < 100.0
		print("FIEND ", e.attacks[i].anim, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		if i == 0:
			await wait(0.4)
			ok["うつぶせになる"] = e._mode == "flat"
			var h := e.hp
			e.take_hit(10.0, p.global_position.x, 0.0, 0.0)
			ok["うつぶせは1.4倍"] = absf(h - e.hp - 14.0) < 0.1
			await shot("wc_3_flat")
		await wait(1.6)
	# はれつ
	var other: Enemy = load("res://scenes/enemies/soldier.tscn").instantiate()
	other.position = Vector2(x0 - 150.0, p.global_position.y - 4.0)
	get_tree().current_scene.add_child(other)
	other.set_physics_process(false)
	e._calm(99.0)
	e.global_position.x = x0
	p.global_position.x = x0 - 130.0
	p.velocity = Vector2.ZERO
	p._invincible = 0.0
	p.hp = 100.0
	var oh := other.hp
	e.take_hit(e.hp - e.max_hp * 0.3, p.global_position.x, 0.0, 0.0)
	await wait(0.6)
	ok["ふくらむ"] = e._mode == "swell"
	await wait(0.7)
	await shot("wc_4_rush")
	for i in 60:
		await wait(0.05)
		if e.state == Enemy.State.DEAD:
			break
	await shot("wc_5_burst")
	await wait(0.2)
	await shot("wc_6_after")
	ok["はれつが当たる"] = p.hp < 100.0
	ok["まわりの敵にも当たる"] = not is_instance_valid(other) or other.hp < oh
	print("FIEND はれつ=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(1.0)
	# はれつ前に倒す
	p.global_position.x = x0 - 100.0
	e = make.call(100.0)
	await wait(0.3)
	p._invincible = 0.0
	p.hp = 100.0
	e.take_hit(e.max_hp * 0.7, p.global_position.x, 0.0, 0.0)
	await wait(0.9)
	e.take_hit(9999.0, p.global_position.x)
	await wait(0.8)
	await shot("wc_7_dead")
	ok["先に倒せば はれつしない"] = p.hp == 100.0 and e.state == Enemy.State.DEAD and e._boom < 0.0
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND water_corpse ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 誘い灯の魚人：さそい（引きよせ／ふりきる）・大かみつきと外したすき・すべり（ジャンプでよける）・つめ・倒す
func lure_fishman() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: LureFishman = load("res://scenes/enemies/fishman.tscn").instantiate()
	e.position = p.global_position + Vector2(150, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	var x0 := e.global_position.x
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._lure_cool = 99.0
		e._slide_cool = 99.0
		e._free = 0.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	calm.call(150.0)
	await wait(0.3)
	await shot("lf_0_idle")
	# さそい
	calm.call(140.0)
	p._invincible = 0.0
	e._set_mode("lure")
	await wait(1.0)
	await shot("lf_1_lure")
	ok["引きよせられる"] = p.global_position.x > x0 - 125.0
	for i in 40:
		await wait(0.05)
		if e.state == Enemy.State.ATTACK and e._t > 0.2:
			break
	ok["赤い合図"] = e._tell() > 0.0 and e._tell_red()
	await shot("lf_2_open")
	await wait(0.2)
	await shot("lf_3_chomp")
	ok["かみつかれる"] = p.hp < 100.0
	print("FIEND 大かみつき=", 100.0 - p.hp)
	await wait(1.2)
	ok["当たったら ささらない"] = e._mode == ""
	calm.call(140.0)
	e._set_mode("lure")
	await wait(0.5)
	Input.action_press("move_left")
	await wait(0.9)
	Input.action_release("move_left")
	ok["反対へ走れば はなれる"] = p.global_position.x < x0 - 140.0
	# 外す
	calm.call(120.0)
	e._start_attack(e.attacks[0])
	await wait(0.85)
	ok["外すと ささる"] = e._mode == "stuck"
	var h := e.hp
	e.take_hit(10.0, p.global_position.x, 0.0, 0.0)
	ok["すきは1.5倍"] = absf(h - e.hp - 15.0) < 0.1
	await shot("lf_4_stuck")
	await wait(1.6)
	# すべり
	for jump in [false, true]:
		calm.call(100.0)
		p._invincible = 0.0
		e._set_mode("slide")
		await wait(0.36)
		if not jump:
			await shot("lf_5_slide")
		else:
			await tap("jump", 0.25)
		await wait(0.6)
		ok["ジャンプで こえる" if jump else "すべりが当たる"] = (p.hp == 100.0) == jump
		if not jump:
			print("FIEND すべり=", 100.0 - p.hp)
		await wait(0.8)
	# つめ
	calm.call(34.0)
	p._invincible = 0.0
	e._start_attack(e.attacks[1])
	await wait(0.4)
	await shot("lf_6_claw")
	await wait(0.4)
	ok["つめが当たる"] = p.hp < 100.0
	print("FIEND つめ=", 100.0 - p.hp)
	p._invincible = 9999.0
	e.take_hit(9999.0, p.global_position.x)
	await wait(0.8)
	await shot("lf_7_dead")
	ok["倒せる"] = not is_instance_valid(e) or e.state == Enemy.State.DEAD
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND lure_fishman ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 第3ステージ：新しい敵が ちゃんと置かれているか
func dungeon_stage() -> void:
	await load_stage(2, 2)
	await wait(1.5)
	var n := {}
	for e in get_tree().get_nodes_in_group("enemies"):
		var f: String = e.scene_file_path.get_file()
		n[f] = n.get(f, 0) + 1
		if e is Enemy and not e.flying and not e is Boss and not e.is_on_floor():
			print("FIEND 床に立っていない ", f, " ", e.global_position)
	print("FIEND dungeon_stage ", n)
	get_tree().quit()


## 溺れた獄長を、地下牢のボス部屋で戦う：14秒立っているだけ → 少しずつ削る → 倒すと技をおぼえる
func drowned_warden_stage() -> void:
	Game.new_game()
	Game.seen_intro = []
	await load_stage(2, 2)
	var p := player()
	var b := get_tree().get_first_node_in_group("boss") as Boss
	var gate := get_tree().get_first_node_in_group("boss_gates")
	await tele(23, 118.8)
	await wait(0.5)
	gate.interact(p)
	await wait(2.0)
	await shot("dws_0")
	var used := {}
	var took := 0.0
	for i in 140:
		p.hp = 1000.0
		await wait(0.1)
		took += 1000.0 - p.hp
		used[b._move if b._move != "" else (b._attack.anim if b.state == Enemy.State.ATTACK else "-")] = true
	print("FIEND ", "OK" if p.global_position.x > gate.global_position.x else "NG", " 主人公が霧の門の外へ出ない")
	print("FIEND 1形態 14秒立っているだけ ダメージ=", took, " わざ=", used.keys())
	used.clear()
	p._invincible = 9999.0
	b.take_hit(b.hp - b.max_hp * 0.49, b.global_position.x + b.facing * 20.0, 0.0)
	for i in 200:
		await wait(0.1)
		used[b._move if b._move != "" else (b._attack.anim if b.state == Enemy.State.ATTACK else "-")] = true
	print("FIEND 2形態 わざ=", used.keys(), " phase=", b.phase)
	b.take_hit(99999.0, p.global_position.x)
	await wait(6.0)
	print("FIEND 倒したあと 技=", Game.has_skill("air_dash"), " 消えた=", not is_instance_valid(b))
	get_tree().quit()


## 溺れた獄長（ボス）：2つの攻撃・いかり投げ（行きと もどり）・水門・もぐって つき上げ・第2形態のウナギ・倒す
func drowned_warden() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: DrownedWarden = load("res://scenes/enemies/boss_warden.tscn").instantiate()
	e.position = p.global_position + Vector2(190, -4)
	get_tree().current_scene.add_child(e)
	var x0 := e.global_position.x
	e.arena_left = x0 - 280.0
	e.arena_right = x0 + 240.0
	await wait(0.3)
	var y0 := e.global_position.y
	e._set_facing(-1)
	await shot("dw_00_idle")
	e.start_fight()
	await wait(0.8)
	var calm := func(gap: float) -> void:
		e._cancel_move()
		e._flood_cool = 999.0
		e._cooldown = 999.0
		e._enter(Enemy.State.CHASE)
		e.global_position = Vector2(x0, y0)
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	for a in ["slash", "slam"]:
		calm.call(84.0)
		await wait(0.1)
		p._invincible = 0.0
		e._begin(e._find_attack(a))
		await wait(0.36)
		ok[a + "の合図"] = e._tell() > 0.0 and e._tell_red() == (a == "slam")
		await shot("dw_01_%s_wind" % a)
		await wait(0.24)
		await shot("dw_02_%s" % a)
		ok[a + "が当たる"] = p.hp < 100.0
		print("FIEND ", a, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(1.0)
	# いかり投げ：行きに当たる／行きを ころがり、もどりに当たる
	calm.call(170.0)
	await wait(0.1)
	p._invincible = 0.0
	e._start_move("throw")
	await wait(0.3)
	ok["投げの合図"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.22)
	await shot("dw_03_throw")
	await wait(0.2)
	ok["投げが当たる"] = p.hp < 100.0
	print("FIEND 投げ=", 100.0 - p.hp)
	p._invincible = 0.55
	await wait(0.02)
	calm.call(170.0)
	p._invincible = 0.95
	e._start_move("throw")
	await wait(1.25)
	await shot("dw_04_drag")
	await wait(0.6)
	ok["もどりが当たる"] = p.hp < 100.0
	print("FIEND もどり=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.8)
	# 水門
	calm.call(150.0)
	e._start_move("valve")
	await wait(0.5)
	await shot("dw_05_valve")
	await wait(2.0)
	ok["水が入る"] = e._flooded()
	var px := p.global_position.x
	await wait(0.6)
	ok["流れに押される"] = absf(p.global_position.x - px) > 8.0
	await shot("dw_06_flood")
	# もぐる
	for dodge in [false, true]:
		calm.call(120.0)
		p._invincible = 0.0
		e._start_move("sub")
		await wait(0.25)
		if not dodge:
			await shot("dw_07_sink")
		await wait(1.5)
		if dodge:
			p.global_position.x -= 75.0
		else:
			await shot("dw_08_bubble")
		await wait(0.47)
		if not dodge:
			await shot("dw_09_rise")
		await wait(0.2)
		ok["はなれれば よけられる" if dodge else "つき上げが当たる"] = (p.hp == 100.0) == dodge
		if not dodge:
			print("FIEND つき上げ=", 100.0 - p.hp)
			await wait(0.5)
			ok["ひざをつく"] = e.is_open()
			var h := e.hp
			e.take_hit(10.0, p.global_position.x, 0.0)
			ok["すきは1.35倍"] = absf(h - e.hp - 13.5) < 0.1
			await shot("dw_10_kneel")
	p._invincible = 9999.0
	await wait(1.0)
	# 第2形態
	calm.call(100.0)
	e.take_hit(e.hp - e.max_hp * 0.49, p.global_position.x, 0.0)
	await wait(0.6)
	await shot("dw_11_break")
	await wait(0.6)
	ok["第2形態の絵"] = e.phase == 2 and str(e.sprite.animation).ends_with("_2")
	calm.call(100.0)
	p._invincible = 0.0
	e._start_move("eels")
	await wait(0.4)
	await shot("dw_12_eels")
	ok["ウナギが当たる"] = p.hp < 100.0
	print("FIEND ウナギ=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(1.0)
	e.take_hit(99999.0, p.global_position.x)
	await wait(1.2)
	ok["倒せる"] = e.state == Enemy.State.DEAD
	await shot("dw_13_dead")
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND drowned_warden ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 百手の司祭：いのりで仲間を守る・斬ると くずれる・光の手（当たる／よける）・おしかえして消える・倒す
func hundred_priest() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: HundredPriest = load("res://scenes/enemies/priest.tscn").instantiate()
	e.position = p.global_position + Vector2(170, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e._cooldown = 999.0
	e._pray_cool = 999.0
	var s: Enemy = load("res://scenes/enemies/jailer.tscn").instantiate()
	s.position = p.global_position + Vector2(90, -4)
	get_tree().current_scene.add_child(s)
	s.leash = 3000.0
	s.set("_call_cool", 999.0)
	s._cooldown = 999.0
	s.move_speed = 0.0
	e.move_speed = 0.0
	await wait(0.6)
	await shot("hp_0_idle")
	var h := s.hp
	s.take_hit(10.0, p.global_position.x, 1.0)
	ok["ふだんは10"] = absf(h - s.hp - 10.0) < 0.1
	e._pray_cool = 0.0
	await wait(0.6)
	ok["いのる"] = e._mode == "pray" and s.blessed > 0.0
	await shot("hp_1_pray")
	h = s.hp
	s.take_hit(10.0, p.global_position.x, 1.0)
	ok["いのりで3"] = absf(h - s.hp - 3.0) < 0.1
	h = e.hp
	e.take_hit(10.0, p.global_position.x, 1.0)
	ok["くずれる"] = e._mode == "broke" and absf(h - e.hp - 16.0) < 0.1
	await wait(0.5)
	ok["守りが消える"] = s.blessed == 0.0
	await shot("hp_2_broke")
	s.queue_free()
	await wait(1.8)
	for dodge_ in [false, true]:
		e._calm(999.0)
		e._pray_cool = 999.0
		p.global_position.x = e.global_position.x - 120.0
		p.hp = 100.0
		p._invincible = 0.0
		e._set_mode("judge")
		await wait(0.3)
		if not dodge_:
			ok["合図は赤"] = e._tell() > 0.0 and e._tell_red()
			await shot("hp_3_judge")
			await wait(0.6)
			await shot("hp_4_circle")
			await wait(0.32)
			await shot("hp_5_land")
			await wait(1.4)
		else:
			for i in 24:
				p.global_position.x -= 5.0
				await wait(0.1)
		print("FIEND 手=", 100.0 - p.hp)
		ok["動けば よけられる" if dodge_ else "手が当たる"] = (p.hp == 100.0) == dodge_
	p._invincible = 9999.0
	await wait(0.5)
	e._calm(0.0)
	e._pray_cool = 999.0
	p.global_position.x = e.global_position.x - 36.0
	p.hp = 100.0
	p._invincible = 0.0
	await wait(0.25)
	await shot("hp_6_push")
	await wait(0.2)
	ok["おしかえす"] = p.hp < 100.0
	print("FIEND push=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.45)
	await shot("hp_7_blink")
	await wait(0.6)
	ok["はなれる"] = absf(e.global_position.x - p.global_position.x) > 70.0
	e.take_hit(999.0, p.global_position.x)
	await wait(0.7)
	await shot("hp_8_dead")
	ok["倒せる"] = e.state == Enemy.State.DEAD
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND hundred_priest ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 硝子の聖騎士：4つの攻撃・盾で受ける・光・ひび・くだける・速くなる・倒す
func glass_paladin() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: GlassPaladin = load("res://scenes/enemies/paladin.tscn").instantiate()
	e.position = p.global_position + Vector2(150, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e._cooldown = 999.0
	e.move_speed = 0.0
	var x0 := e.global_position.x
	await wait(0.4)
	await shot("gp_0_idle")
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e.global_position.x = x0
		e._set_facing(-1)
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	var hit_test := func(i: int, gap: float) -> void:
		calm.call(gap)
		await wait(0.1)
		p._invincible = 0.0
		var a: AttackData = e.attacks[i]
		e._start_attack(a)
		await wait(a.hit_from - 0.08)
		ok[a.anim + "の合図"] = e._tell() > 0.0 and e._tell_red() == (a.anim == "bash")
		await shot("gp_1_%s_wind" % a.anim)
		await wait(0.17)
		await shot("gp_2_%s" % a.anim)
		await wait(0.15)
		ok[a.anim + "が当たる"] = p.hp < 100.0
		print("FIEND ", a.anim, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(0.8)
	await hit_test.call(0, 76.0)
	await hit_test.call(1, 52.0)
	calm.call(50.0)
	await wait(0.1)
	var h := e.hp
	e.take_hit(10.0, x0 + 30.0, 1.0)
	ok["後ろは通る"] = absf(h - e.hp - 10.0) < 0.1
	calm.call(50.0)
	h = e.hp
	p._invincible = 0.0
	for i in 3:
		e.take_hit(10.0, p.global_position.x, 1.0)
	ok["盾で受ける"] = absf(h - e.hp - 3.6) < 0.1
	ok["光をためる"] = e._mode == "flash"
	await wait(0.4)
	ok["光の合図"] = e._tell() > 0.0 and e._tell_red()
	await shot("gp_3_charge")
	await wait(0.22)
	await shot("gp_4_flash")
	ok["光が当たる"] = p.hp < 100.0
	print("FIEND flash=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(1.0)
	calm.call(60.0)
	e.take_hit(10.0, p.global_position.x, 3.0)
	await wait(0.2)
	e.take_hit(10.0, p.global_position.x, 3.0)
	await wait(0.2)
	ok["ひび"] = str(e.sprite.animation).ends_with("_b")
	await shot("gp_5_crack")
	e.take_hit(10.0, p.global_position.x, 3.0)
	await wait(0.25)
	ok["くだける"] = e._mode == "shatter"
	await shot("gp_6_shatter")
	await wait(0.6)
	await shot("gp_7_kneel")
	h = e.hp
	e.take_hit(10.0, p.global_position.x, 1.0)
	ok["すきは15"] = absf(h - e.hp - 15.0) < 0.1
	await wait(1.4)
	ok["速くなる"] = e.move_speed > 90.0
	e.move_speed = 0.0
	await hit_test.call(2, 120.0)
	await hit_test.call(3, 52.0)
	e.take_hit(999.0, p.global_position.x)
	await wait(1.0)
	await shot("gp_8_dead")
	ok["倒せる"] = e.state == Enemy.State.DEAD
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND glass_paladin ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 鐘の司教（ボス）：腕・たおれこみ・鐘の音・ころがる・第2形態・うしろに現れる・落ちる鐘・まぼろし・倒す
func bell_bishop() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: BellBishop = load("res://scenes/enemies/boss_bishop.tscn").instantiate()
	e.position = p.global_position + Vector2(190, -4)
	get_tree().current_scene.add_child(e)
	var x0 := e.global_position.x
	e.arena_left = x0 - 280.0
	e.arena_right = x0 + 200.0
	await wait(0.4)
	var y0 := e.global_position.y
	e._set_facing(-1)
	await shot("bb_00_idle")
	e.start_fight()
	await wait(1.0)
	var calm := func(gap: float) -> void:
		e._cancel_move()
		e._special = 999.0
		e._cooldown = 999.0
		e._enter(Enemy.State.CHASE)
		e.global_position = Vector2(x0, y0)
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	for a in ["slash", "slam"]:
		calm.call(86.0)
		await wait(0.1)
		p._invincible = 0.0
		e._begin(e._find_attack(a))
		await wait(0.38)
		ok[a + "の合図"] = e._tell() > 0.0 and e._tell_red() == (a == "slam")
		await shot("bb_01_%s_wind" % a)
		await wait(0.25)
		await shot("bb_02_%s" % a)
		ok[a + "が当たる"] = p.hp < 100.0
		print("FIEND ", a, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(1.0)
	# かたい鐘：後ろからは はじかれる
	calm.call(80.0)
	var h := e.hp
	e.take_hit(10.0, x0 + 40.0, 0.0)
	ok["後ろは2.5"] = absf(h - e.hp - 2.5) < 0.1
	h = e.hp
	e.take_hit(10.0, x0 - 40.0, 0.0)
	ok["前は10"] = absf(h - e.hp - 10.0) < 0.1
	# 鐘の音
	calm.call(120.0)
	p._invincible = 0.0
	e._start_move("toll")
	await wait(0.45)
	ok["音の合図"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.5)
	await shot("bb_03_ring")
	await wait(0.9)
	ok["音が当たる"] = p.hp < 100.0
	print("FIEND 音=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.6)
	ok["ぐったり"] = e.is_open()
	await shot("bb_04_daze")
	h = e.hp
	e.take_hit(10.0, p.global_position.x, 0.0)
	ok["すきは1.35倍"] = absf(h - e.hp - 13.5) < 0.1
	# ころがる
	calm.call(130.0)
	p._invincible = 0.0
	e._start_move("roll")
	await wait(0.5)
	ok["ころがる合図"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.45)
	await shot("bb_05_roll")
	await wait(0.4)
	ok["ころがりが当たる"] = p.hp < 100.0
	print("FIEND ころがる=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.8)
	ok["かべで ぐったり"] = e.is_open()
	# 第2形態
	calm.call(100.0)
	e.take_hit(e.hp - e.max_hp * 0.49, p.global_position.x, 0.0)
	await wait(0.3)
	await shot("bb_06_break")
	await wait(0.9)
	await shot("bb_07_rise")
	await wait(0.8)
	ok["第2形態の絵"] = e.phase == 2 and str(e.sprite.animation).ends_with("_2")
	calm.call(100.0)
	await wait(0.1)
	p._invincible = 0.0
	e._start_move("blink")
	await wait(0.95)
	await shot("bb_08_wind2")
	await wait(0.25)
	await shot("bb_09_slash2")
	ok["うしろから当たる"] = p.hp < 100.0
	print("FIEND blink=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(1.0)
	calm.call(130.0)
	p._invincible = 0.0
	e._start_move("bells")
	await wait(1.4)
	await shot("bb_10_bells")
	await wait(1.6)
	ok["鐘が当たる"] = p.hp < 100.0
	print("FIEND 落ちる鐘=", 100.0 - p.hp)
	calm.call(130.0)
	p._invincible = 0.0
	e._start_move("bells")
	await wait(0.6)
	p.global_position.x += 31.0
	await wait(1.7)
	print("FIEND すきま=", 100.0 - p.hp)
	ok["すきまは当たらない"] = p.hp == 100.0
	calm.call(125.0)
	p._invincible = 0.0
	e._start_move("choir")
	await wait(1.2)
	ok["まぼろしが2人"] = get_tree().get_nodes_in_group("bell_phantoms").size() == 2
	await shot("bb_11_choir")
	await wait(1.6)
	ok["輪が当たる"] = p.hp < 100.0
	print("FIEND まぼろし=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.8)
	calm.call(125.0)
	e._start_move("choir")
	await wait(1.0)
	e.take_hit(10.0, e.global_position.x + e.facing * 20.0, 0.0)
	await wait(0.4)
	ok["本物を斬ると消える"] = e.is_open() and get_tree().get_nodes_in_group("bell_phantoms").is_empty()
	await shot("bb_12_found")
	e.take_hit(99999.0, p.global_position.x)
	await wait(1.4)
	ok["倒せる"] = e.state == Enemy.State.DEAD
	await shot("bb_13_dead")
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND bell_bishop ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 鐘の司教を 本当のボス部屋で：門の外へ出ない・使う技・第2形態・覚える技
func bell_bishop_stage() -> void:
	Game.new_game()
	Game.seen_intro = []
	await load_stage(3, 3)
	var p := player()
	var b := get_tree().get_first_node_in_group("boss") as Boss
	var gate := get_tree().get_first_node_in_group("boss_gates")
	await tele(69, 21.8)
	await wait(0.5)
	gate.interact(p)
	await wait(2.0)
	await shot("bbs_0")
	var used := {}
	var took := 0.0
	for i in 140:
		p.hp = 1000.0
		await wait(0.1)
		took += 1000.0 - p.hp
		used[b._move if b._move != "" else (b._attack.anim if b.state == Enemy.State.ATTACK else "-")] = true
	print("FIEND ", "OK" if p.global_position.x > gate.global_position.x else "NG", " 主人公が霧の門の外へ出ない")
	print("FIEND 1形態 14秒立っているだけ ダメージ=", took, " わざ=", used.keys())
	used.clear()
	p._invincible = 9999.0
	b.take_hit(b.hp - b.max_hp * 0.49, b.global_position.x + b.facing * 20.0, 0.0)
	while b.phase == 1:
		await wait(0.1)
		b.take_hit(b.hp - b.max_hp * 0.49, b.global_position.x + b.facing * 20.0, 0.0)
	for i in 200:
		await wait(0.1)
		used[b._move if b._move != "" else (b._attack.anim if b.state == Enemy.State.ATTACK else "-")] = true
	await shot("bbs_1")
	print("FIEND 2形態 わざ=", used.keys(), " phase=", b.phase)
	while is_instance_valid(b) and b.state != Enemy.State.DEAD:
		b.take_hit(99999.0, p.global_position.x)
		await wait(0.1)
	await wait(6.0)
	print("FIEND 倒したあと 技=", Game.has_skill("light_blade"), " 消えた=", not is_instance_valid(b))
	get_tree().quit()


## 第4ステージの敵の一覧（場所・床の上か・気づくまで動いていないか）
func cathedral_stage() -> void:
	Game.new_game()
	Game.seen_intro = []
	await load_stage(3, 3)
	await wait(1.0)
	var n := {}
	for e in get_tree().get_nodes_in_group("enemies"):
		var key: String = e.display_name
		n[key] = n.get(key, 0) + 1
		if not e.flying and not e.is_on_floor():
			print("FIEND 床の上にいない ", key, " ", e.global_position)
	print("FIEND cathedral ", n)
	get_tree().quit()


## 炉腹の鍛冶：ふりまわし・たたきつけ・槌を焼く・床が燃える・焼いている間に斬ると こぼれる・倒す
func furnace_smith() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: FurnaceSmith = load("res://scenes/enemies/smith.tscn").instantiate()
	e.position = p.global_position + Vector2(150, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e._cooldown = 999.0
	e._wait = 999.0
	e.move_speed = 0.0
	var x0 := e.global_position.x
	await wait(0.4)
	await shot("fs_0_idle")
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._wait = 99.0
		e.global_position.x = x0
		e._set_facing(-1)
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	for i in 2:
		calm.call(66.0)
		await wait(0.1)
		p._invincible = 0.0
		var a: AttackData = e.attacks[i]
		e._start_attack(a)
		await wait(a.hit_from - 0.08)
		ok[a.anim + "の合図"] = e._tell() > 0.0 and e._tell_red() == (i == 0)
		await shot("fs_1_%s_wind" % a.anim)
		await wait(0.2)
		await shot("fs_2_%s" % a.anim)
		ok[a.anim + "が当たる"] = p.hp < 100.0
		print("FIEND ", a.anim, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(0.9)
	ok["冷たい槌は燃えない"] = get_tree().get_nodes_in_group("fire_patches").is_empty()
	calm.call(100.0)
	e._wait = 0.0
	await wait(0.5)
	ok["焼く"] = e._mode == "stoke"
	await shot("fs_3_stoke")
	await wait(0.9)
	ok["熱くなる"] = e._hot > 0.0 and absf(e.power - e.hot_power) < 0.01
	calm.call(66.0)
	p._invincible = 0.0
	e._start_attack(e.attacks[0])
	await wait(0.62)
	print("FIEND 熱い smash=", 100.0 - p.hp)
	await wait(0.25)
	ok["床が燃える"] = get_tree().get_nodes_in_group("fire_patches").size() == 3
	await shot("fs_4_fire")
	p._invincible = 0.0
	p.hp = 100.0
	p.global_position.x = x0 - 76.0
	await wait(0.4)
	ok["火で焼ける"] = p.hp < 100.0
	print("FIEND 火=", 100.0 - p.hp)
	p._invincible = 9999.0
	e._cool()
	ok["もどる"] = absf(e.power - 1.0) < 0.01
	calm.call(100.0)
	e._set_mode("stoke")
	await wait(0.4)
	e.take_hit(10.0, p.global_position.x, 1.0)
	ok["こぼれる"] = e._mode == "spill"
	await wait(0.6)
	await shot("fs_5_spill")
	var h := e.hp
	e.take_hit(10.0, p.global_position.x, 1.0)
	ok["すきは15"] = absf(h - e.hp - 15.0) < 0.1
	e.take_hit(999.0, p.global_position.x)
	await wait(1.0)
	await shot("fs_6_dead")
	ok["倒せる"] = e.state == Enemy.State.DEAD
	_report("furnace_smith", ok)


## 結果をまとめて出して終わる
func _report(n: String, ok: Dictionary) -> void:
	for k in ok:
		if not ok[k]:
			print("FIEND NG  ", k)
	print("FIEND ", n, " ", ok.values().count(true), "/", ok.size())
	get_tree().quit()


## 溶けた者：流れてくる・おおいかぶさる・岩になる・われる・倒す
func molten_ones() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: MoltenOnes = load("res://scenes/enemies/ooze.tscn").instantiate()
	e.position = p.global_position + Vector2(170, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e._cooldown = 999.0
	e.move_speed = 0.0
	await wait(0.4)
	await shot("mo_0_idle")
	p._invincible = 0.0
	e._cooldown = 0.0
	await wait(0.7)
	ok["流れてくる"] = e._mode == "sink"
	await shot("mo_1_sink")
	var h := e.hp
	e.take_hit(10.0, p.global_position.x, 1.0)
	ok["流れている間は3"] = absf(h - e.hp - 3.0) < 0.1
	for i in 60:
		if e.state == Enemy.State.ATTACK:
			break
		await wait(0.05)
	await wait(0.42)
	ok["合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await shot("mo_2_rise")
	await wait(0.2)
	await shot("mo_3_wave")
	ok["おおいかぶさる"] = p.hp < 100.0
	print("FIEND wave=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.6)
	ok["岩になる"] = e._mode == "cold"
	await shot("mo_4_cold")
	h = e.hp
	e.take_hit(10.0, p.global_position.x, 1.0)
	ok["岩は2.5"] = absf(h - e.hp - 2.5) < 0.1
	h = e.hp
	e.take_hit(10.0, p.global_position.x, 3.0)
	ok["強攻撃で22"] = absf(h - e.hp - 22.0) < 0.1 and e._mode == "crack"
	await wait(0.3)
	await shot("mo_5_crack")
	e.take_hit(999.0, p.global_position.x)
	await wait(1.0)
	await shot("mo_6_dead")
	ok["倒せる"] = e.state == Enemy.State.DEAD
	_report("molten_ones", ok)


## 火の粉コウモリ：火の粉・急降下・火だるまで落ちて はじける・もう一度斬ると はじけない
func cinder_bat() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	var ok := {}
	for twice in [false, true]:
		p._invincible = 9999.0
		var e: CinderBat = load("res://scenes/enemies/ember_bat.tscn").instantiate()
		e.position = p.global_position + Vector2(20, -80)
		get_tree().current_scene.add_child(e)
		e.leash = 3000.0
		e._cooldown = 999.0
		e._wait = 999.0
		await wait(0.4)
		e._cooldown = 999.0
		p.hp = 100.0
		if not twice:
			await shot("cb_0_idle")
			p._invincible = 0.0
			e._wait = 0.0
			await wait(1.0)
			await shot("cb_1_ember")
			await wait(1.2)
			ok["火の粉が当たる"] = p.hp < 100.0
			print("FIEND 火の粉=", 100.0 - p.hp)
			await wait(1.6)
			p._invincible = 0.0
			p.hp = 100.0
			e._start_attack(e.attacks[0])
			e._swoop_dir = (p.global_position + Vector2(0, -14) - e.global_position).normalized()
			await wait(0.4)
			await shot("cb_2_swoop")
			await wait(0.4)
			ok["急降下が当たる"] = p.hp < 100.0
			print("FIEND swoop=", 100.0 - p.hp)
		p._invincible = 0.0
		p.hp = 100.0
		e.global_position = p.global_position + Vector2(20, -80)
		e.take_hit(999.0, p.global_position.x)
		await wait(0.2)
		ok["火だるま%s" % twice] = e._mode == "fall" and e._tell() > 0.0 and e._tell_red()
		if twice:
			e.take_hit(1.0, p.global_position.x)
			ok["もう一度で倒れる"] = e.state == Enemy.State.DEAD
		else:
			await shot("cb_3_fall")
		await wait(1.6)
		ok["はじけない" if twice else "はじける"] = (p.hp == 100.0) == twice
		print("FIEND はじける=", 100.0 - p.hp)
		ok["倒れた%s" % twice] = not is_instance_valid(e) or e.state == Enemy.State.DEAD
	_report("cinder_bat", ok)


## るつぼ頭の番人：こぶし・金とこ・とけた鉄・空になると速い・ひざをつく・倒す
func crucible_guard() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: CrucibleGuard = load("res://scenes/enemies/forge_guard.tscn").instantiate()
	e.position = p.global_position + Vector2(150, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e._cooldown = 999.0
	e._wait = 999.0
	var full := e._speed
	e._speed = 0.0
	var x0 := e.global_position.x
	await wait(0.4)
	await shot("cg_0_idle")
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._wait = 99.0
		e.global_position.x = x0
		e._set_facing(-1)
		p.global_position.x = x0 - gap * e.look
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	for i in 2:
		calm.call([52.0, 90.0][i])
		await wait(0.1)
		p._invincible = 0.0
		var a: AttackData = e.attacks[i]
		e._start_attack(a)
		await wait(a.hit_from - 0.08)
		ok[a.anim + "の合図"] = e._tell() > 0.0 and e._tell_red() == (i == 1)
		await shot("cg_1_%s_wind" % a.anim)
		await wait(0.2)
		await shot("cg_2_%s" % a.anim)
		ok[a.anim + "が当たる"] = p.hp < 100.0
		print("FIEND ", a.anim, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(0.9)
	var h := e.hp
	e.take_hit(10.0, p.global_position.x, 0.0)
	ok["鉄があると7"] = absf(h - e.hp - 7.0) < 0.1
	calm.call(60.0)
	p._invincible = 0.0
	e._set_mode("pour")
	await wait(0.4)
	ok["こぼす合図"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.35)
	await shot("cg_3_pour")
	ok["鉄が当たる"] = p.hp < 100.0
	print("FIEND pour=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.8)
	ok["空になる"] = e._empty > 0.0 and str(e.sprite.animation).ends_with("_1")
	e._speed = full
	await wait(0.05)
	ok["速くなる"] = e.move_speed > full * 1.9
	e._speed = 0.0
	await shot("cg_4_empty")
	h = e.hp
	e.take_hit(10.0, p.global_position.x, 0.0)
	ok["空だと12"] = absf(h - e.hp - 12.0) < 0.1
	e._empty = 0.0
	e._steady = 0.0
	e.take_hit(10.0, p.global_position.x, 20.0)
	await wait(0.4)
	ok["ひざをつく"] = e._mode == "kneel" and e._empty > 0.0
	await shot("cg_5_kneel")
	e.take_hit(999.0, p.global_position.x)
	await wait(1.0)
	await shot("cg_6_dead")
	ok["倒せる"] = e.state == Enemy.State.DEAD
	_report("crucible_guard", ok)


## 鎖の火竜：かみつき・火をはく（当たる／首の下は安全）・ぐったり・つばさ・倒す
func chained_dragon() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: ChainedDragon = load("res://scenes/enemies/dragon.tscn").instantiate()
	e.position = p.global_position + Vector2(200, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e._cooldown = 999.0
	e._wait = 999.0
	e._buffet_wait = 999.0
	e.move_speed = 0.0
	var x0 := e.global_position.x
	await wait(0.4)
	await shot("cd_0_idle")
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._wait = 99.0
		e._buffet_wait = 99.0
		e.velocity = Vector2.ZERO
		e.global_position.x = x0
		e._set_facing(-1)
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	calm.call(110.0)
	await wait(0.1)
	p._invincible = 0.0
	e._start_attack(e.attacks[0])
	await wait(0.4)
	ok["かみつきの合図"] = e._tell() > 0.0 and not e._tell_red()
	await shot("cd_1_wind")
	await wait(0.2)
	await shot("cd_2_bite")
	ok["かみつき"] = p.hp < 100.0
	print("FIEND bite=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.8)
	for under in [false, true]:
		calm.call(66.0 if under else 170.0)
		p._invincible = 0.0
		e._set_mode("breath")
		await wait(0.7)
		if not under:
			ok["火の合図"] = e._tell() > 0.0 and e._tell_red()
			await shot("cd_3_glow")
		await wait(0.8)
		if not under:
			await shot("cd_4_fire")
		await wait(0.6)
		ok["首の下は安全" if under else "火が当たる"] = (p.hp == 100.0) == under
		print("FIEND 火=", 100.0 - p.hp)
		p._invincible = 9999.0
		ok["ぐったり"] = e._mode == "tired"
	await wait(0.3)
	await shot("cd_5_tired")
	var h := e.hp
	e.take_hit(10.0, p.global_position.x, 1.0)
	ok["すきは15"] = absf(h - e.hp - 15.0) < 0.1
	calm.call(-40.0)
	e._buffet_wait = 0.0
	p._invincible = 0.0
	await wait(0.95)
	await shot("cd_6_buffet")
	ok["つばさ"] = p.hp < 100.0
	print("FIEND buffet=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.6)
	e.take_hit(9999.0, p.global_position.x)
	await wait(1.0)
	await shot("cd_7_dead")
	ok["倒せる"] = e.state == Enemy.State.DEAD
	_report("chained_dragon", ok)


## 火床の巨人（ボス）：なぎはらい・ふりおろし・煙突・ふいご（当たる／後ろは安全）・第2形態・床わり・大とび・倒す
func forge_giant() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: ForgeGiant = load("res://scenes/enemies/boss_giant.tscn").instantiate()
	e.position = p.global_position + Vector2(190, -4)
	get_tree().current_scene.add_child(e)
	var x0 := e.global_position.x
	e.arena_left = x0 - 280.0
	e.arena_right = x0 + 200.0
	await wait(0.4)
	var y0 := e.global_position.y
	e._set_facing(-1)
	await shot("fg_00_idle")
	e.start_fight()
	await wait(1.0)
	var calm := func(gap: float) -> void:
		e._cancel_move()
		e._special = 999.0
		e._cooldown = 999.0
		e._enter(Enemy.State.CHASE)
		e.global_position = Vector2(x0, y0)
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		for g in ["fire_patches", "lava_pillars"]:
			for f in get_tree().get_nodes_in_group(g):
				f.queue_free()
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	for a in ["slash", "slam"]:
		calm.call(90.0)
		await wait(0.1)
		p._invincible = 0.0
		e._begin(e._find_attack(a))
		var from: float = e._find_attack(a).hit_from
		await wait(from - 0.08)
		ok[a + "の合図"] = e._tell() > 0.0 and e._tell_red() == (a == "slam")
		await shot("fg_01_%s_wind" % a)
		await wait(0.22)
		await shot("fg_02_%s" % a)
		ok[a + "が当たる"] = p.hp < 100.0
		print("FIEND ", a, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(1.0)
	calm.call(140.0)
	p._invincible = 0.0
	e._start_move("chimney")
	await wait(1.6)
	await shot("fg_03_chimney")
	await wait(1.0)
	ok["火の玉が当たる"] = p.hp < 100.0
	print("FIEND 煙突=", 100.0 - p.hp)
	for back in [false, true]:
		p._invincible = 9999.0
		calm.call(130.0)
		e._start_move("bellows")
		await wait(0.8)
		if not back:
			ok["炎の合図"] = e._tell() > 0.0 and e._tell_red()
			ok["引きよせる"] = absf(p.global_position.x - x0) < 100.0
			await shot("fg_04_inhale")
		else:
			p.global_position.x = x0 + 40.0
		p._invincible = 0.0
		await wait(0.6)
		if not back:
			await shot("fg_05_blast")
		await wait(0.5)
		ok["後ろは安全" if back else "炎が当たる"] = (p.hp == 100.0) == back
		print("FIEND 炎=", 100.0 - p.hp)
	p._invincible = 9999.0
	ok["ひざをつく"] = e.is_open()
	await shot("fg_06_kneel")
	var h := e.hp
	e.take_hit(10.0, p.global_position.x, 0.0)
	ok["すきは13.5"] = absf(h - e.hp - 13.5) < 0.1
	calm.call(100.0)
	e.take_hit(e.hp - e.max_hp * 0.49, p.global_position.x, 0.0)
	await wait(0.6)
	await shot("fg_07_break")
	await wait(1.2)
	ok["第2形態の絵"] = e.phase == 2 and str(e.sprite.animation).ends_with("_2")
	# 床わり：立っていると必ず どちらかに当たる。光っていない所へ うつれば当たらない
	for move_ in [false, true]:
		calm.call(130.0)
		await wait(0.1)
		var near := 0.0
		p._invincible = 0.0
		e._start_move("plunge")
		await wait(0.7)
		ok["床が割れる"] = get_tree().get_nodes_in_group("lava_pillars").size() > 6
		if move_:
			near = 9999.0
			for f in get_tree().get_nodes_in_group("lava_pillars"):
				if f.warn > 1.0 and absf(f.global_position.x - p.global_position.x) < absf(near - p.global_position.x):
					near = f.global_position.x
			p.global_position.x = near
			await wait(1.3)
			p.global_position.x = near + 46.0      # 1回目が消えたら、そこへ うつる
			await wait(0.9)
		else:
			await wait(0.85)
			await shot("fg_08_pillar")
			await wait(1.2)
		ok["うつれば安全" if move_ else "床わりが当たる"] = (p.hp == 100.0) == move_
		print("FIEND 床わり=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(0.6)
	calm.call(200.0)
	p._invincible = 0.0
	e._start_move("leap")
	await wait(0.3)
	ok["とぶ合図"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.5)
	await shot("fg_09_leap")
	await wait(0.65)
	await shot("fg_10_land")
	ok["大とびが当たる"] = p.hp < 100.0
	print("FIEND 大とび=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(1.2)
	e.take_hit(99999.0, p.global_position.x)
	await wait(1.4)
	ok["倒せる"] = e.state == Enemy.State.DEAD
	await shot("fg_11_dead")
	_report("forge_giant", ok)


## 火床の巨人を 本当のボス部屋で：門の外へ出ない・使う技・第2形態・覚える技
func forge_giant_stage() -> void:
	Game.new_game()
	Game.seen_intro = []
	await load_stage(4, 4)
	var p := player()
	var b := get_tree().get_first_node_in_group("boss") as Boss
	var gate := get_tree().get_first_node_in_group("boss_gates")
	await tele(69, 19.8)
	await wait(0.5)
	gate.interact(p)
	await wait(2.0)
	await shot("fgs_0")
	var used := {}
	var took := 0.0
	for i in 140:
		p.hp = 1000.0
		await wait(0.1)
		took += 1000.0 - p.hp
		used[b._move if b._move != "" else (b._attack.anim if b.state == Enemy.State.ATTACK else "-")] = true
	print("FIEND ", "OK" if p.global_position.x > gate.global_position.x else "NG", " 主人公が霧の門の外へ出ない")
	print("FIEND 1形態 14秒立っているだけ ダメージ=", took, " わざ=", used.keys())
	used.clear()
	p._invincible = 9999.0
	b.take_hit(b.hp - b.max_hp * 0.49, b.global_position.x + b.facing * 20.0, 0.0)
	while b.phase == 1:
		await wait(0.1)
		b.take_hit(b.hp - b.max_hp * 0.49, b.global_position.x + b.facing * 20.0, 0.0)
	for i in 200:
		await wait(0.1)
		used[b._move if b._move != "" else (b._attack.anim if b.state == Enemy.State.ATTACK else "-")] = true
	await shot("fgs_1")
	print("FIEND 2形態 わざ=", used.keys(), " phase=", b.phase)
	while is_instance_valid(b) and b.state != Enemy.State.DEAD:
		b.take_hit(99999.0, p.global_position.x)
		await wait(0.1)
	await wait(6.0)
	print("FIEND 倒したあと 技=", "flame_sword" in Game.known_spells(), " 消えた=", not is_instance_valid(b))
	get_tree().quit()


## 第5ステージの敵の一覧（場所・床の上か・気づくまで動いていないか）
func forge_stage() -> void:
	Game.new_game()
	Game.seen_intro = []
	await load_stage(4, 4)
	await wait(1.0)
	var n := {}
	for e in get_tree().get_nodes_in_group("enemies"):
		var key: String = e.display_name
		n[key] = n.get(key, 0) + 1
		if not e.flying and not e.is_on_floor():
			print("FIEND 床の上にいない ", key, " ", e.global_position)
	print("FIEND forge ", n)
	get_tree().quit()


## 氷串の兵：凍って立つ・つき・3回つき・槍投げ→引きぬく・氷のとげ（とべば よけられる）・とびのく
func ice_spearman() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: IceSpearman = load("res://scenes/enemies/spearman.tscn").instantiate()
	e.position = p.global_position + Vector2(200, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e.move_speed = 0.0
	var x0 := e.global_position.x
	await wait(0.6)
	ok["凍って待つ"] = e._mode == "frozen"
	e._set_facing(-1)
	await shot("is_0_frozen")
	var h := e.hp
	e.take_hit(10.0, p.global_position.x)
	ok["氷が守る"] = absf(h - e.hp - 5.0) < 0.1 and e._mode == "thaw"
	await wait(0.3)
	await shot("is_1_thaw")
	await wait(0.6)
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._armed = true
		e._plant_wait = 99.0
		e._back_wait = 99.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	for i in 2:
		calm.call([88.0, 60.0][i])
		await wait(0.1)
		p._invincible = 0.0
		var a: AttackData = e.attacks[i]
		e._start_attack(a)
		await wait(a.hit_from - 0.08)
		ok[a.anim + "の合図"] = e._tell() > 0.0 and not e._tell_red()
		await wait(0.15)
		await shot("is_2_%s" % a.anim)
		await wait(0.4)
		ok[a.anim + "が当たる"] = p.hp < 100.0
		print("FIEND ", a.anim, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(0.8)
	calm.call(150.0)
	p._invincible = 0.0
	e._set_mode("throw")
	await wait(0.42)
	ok["投げる合図"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.2)
	await shot("is_3_throw")
	await wait(0.4)
	ok["槍が当たる"] = p.hp < 100.0
	print("FIEND 槍投げ=", 100.0 - p.hp)
	ok["引きぬく"] = e._mode == "pull" and not e._armed
	h = e.hp
	e.take_hit(10.0, p.global_position.x, 0.0)
	ok["すきは14"] = absf(h - e.hp - 14.0) < 0.1
	await wait(0.4)
	await shot("is_4_pull")
	await wait(0.8)
	ok["また持つ"] = e._armed
	for jump in [false, true]:
		p._invincible = 9999.0
		calm.call(110.0)
		await wait(0.2)
		p._invincible = 0.0
		e._set_mode("plant")
		await wait(0.4)
		ok["とげの合図"] = e._tell() > 0.0 and e._tell_red()
		await wait(0.5)
		if jump:
			p.velocity.y = -330.0
			p.global_position.y -= 4.0
		await wait(0.22)
		if not jump:
			await shot("is_5_spikes")
		await wait(0.5)
		ok["とべば安全" if jump else "とげが当たる"] = (p.hp == 100.0) == jump
		print("FIEND とげ=", 100.0 - p.hp)
	p._invincible = 9999.0
	calm.call(24.0)
	e._back_wait = 0.0
	await wait(0.5)
	ok["とびのく"] = e.global_position.x > x0 + 25.0
	e.take_hit(999.0, p.global_position.x)
	await wait(1.0)
	await shot("is_6_dead")
	ok["倒せる"] = e.state == Enemy.State.DEAD
	_report("ice_spearman", ok)


## 背中あわせの近衛：前と後ろの攻撃・回転斬り→引っぱりあう・はがれて ひとりになる・2回斬り
func twin_guard() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: TwinGuard = load("res://scenes/enemies/ice_knight.tscn").instantiate()
	e.position = p.global_position + Vector2(200, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e._speed = 0.0
	e._cooldown = 99.0
	var x0 := e.global_position.x
	await wait(0.4)
	e._set_facing(-1)
	await shot("tg_0_idle")
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._spin_wait = 99.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	for n: String in ["cleave", "back", "spin"]:
		calm.call(70.0 if n != "back" else -75.0)
		await wait(0.1)
		ok["ふり向かない"] = e.facing == -1
		p._invincible = 0.0
		var a := e._find(n)
		e._start_attack(a)
		await wait(a.hit_from - 0.08)
		ok[n + "の合図"] = e._tell() > 0.0 and e._tell_red() == (n == "spin")
		await wait(0.16)
		await shot("tg_1_%s" % n)
		await wait(0.1)
		ok[n + "が当たる"] = p.hp < 100.0
		print("FIEND ", n, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(0.4)
	ok["引っぱりあう"] = e._mode == "tear"
	await shot("tg_2_tear")
	var h := e.hp
	e.take_hit(10.0, p.global_position.x, 0.0)
	ok["すきは15"] = absf(h - e.hp - 15.0) < 0.1
	calm.call(70.0)
	e.take_hit(e.hp - e.max_hp * 0.4, p.global_position.x, 0.0)
	await wait(0.35)
	ok["はがれる"] = e._solo and e._mode == "split"
	await shot("tg_3_split")
	await wait(0.8)
	ok["ひとりの姿"] = str(e.sprite.animation).ends_with("_1")
	calm.call(70.0)
	h = e.hp
	e.take_hit(10.0, x0 + 50.0, 0.0)
	ok["背中は14"] = absf(h - e.hp - 14.0) < 0.1
	p._invincible = 0.0
	e._start_attack(e._find("chain_1"))
	await wait(0.32)
	await shot("tg_4_chain")
	ok["1回目"] = p.hp < 100.0
	p.hp = 100.0
	p._invincible = 0.0
	p.global_position.x = e.global_position.x - 60.0
	await wait(0.35)
	await shot("tg_5_chain2")
	ok["2回目"] = p.hp < 100.0
	p._invincible = 9999.0
	await wait(0.5)
	e.take_hit(999.0, p.global_position.x)
	await wait(1.0)
	await shot("tg_6_dead")
	ok["倒せる"] = e.state == Enemy.State.DEAD
	_report("twin_guard", ok)


## 泣く侍女：見ている間は動かない・消えて後ろに出る・背中を向けると飛びかかる・ふり向けば うずくまる
func weeping_maid() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	p.facing = 1
	var ok := {}
	var e: WeepingMaid = load("res://scenes/enemies/ghost.tscn").instantiate()
	e.position = p.global_position + Vector2(100, -30)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e.watch_time = 1.5
	var x0 := e.global_position.x
	await wait(1.0)
	ok["見ていると動かない"] = absf(e.global_position.x - x0) < 6.0 and str(e.sprite.animation) == "idle"
	await shot("wm_0_weep")
	await wait(1.9)
	ok["後ろに出る"] = e.global_position.x < p.global_position.x
	await shot("wm_1_behind")
	p._invincible = 0.0
	p.hp = 100.0
	p.stamina = 100.0
	for i in 90:
		await wait(0.02)
		if e.state == Enemy.State.ATTACK:
			break
	await wait(0.3)
	ok["合図"] = e._tell() > 0.0 and not e._tell_red()
	await shot("wm_2_wind")
	for i in 20:
		await wait(0.02)
		if p.hp < 100.0:
			break
	await shot("wm_3_lunge")
	ok["当たる"] = p.hp < 100.0
	ok["スタミナもへる"] = p.stamina < 80.0
	print("FIEND lunge=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(1.5)
	p.facing = 1
	e.global_position = p.global_position + Vector2(-60, -28)
	e._calm(0.0)
	await wait(0.2)
	ok["飛びかかろうとする"] = e.state == Enemy.State.ATTACK
	p.facing = -1
	await wait(0.1)
	ok["ふり向くと うずくまる"] = e._mode == "shame"
	await wait(0.3)
	await shot("wm_4_shame")
	var h := e.hp
	e.take_hit(10.0, p.global_position.x, 0.0)
	ok["すきは15"] = absf(h - e.hp - 15.0) < 0.1
	e.take_hit(999.0, p.global_position.x)
	await wait(0.5)
	await shot("wm_5_dead")
	ok["倒せる"] = e.state == Enemy.State.DEAD
	_report("weeping_maid", ok)


## 氷底の竜：かみつき・つめと氷のとげ・つらら・もぐって飛び出す（はなれれば よけられる）・ぐったり
func under_ice_dragon() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: UnderIceDragon = load("res://scenes/enemies/ice_dragon.tscn").instantiate()
	e.position = p.global_position + Vector2(220, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e._cooldown = 99.0
	var x0 := e.global_position.x
	await wait(0.4)
	e._set_facing(-1)
	await shot("ud_0_idle")
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._howl_wait = 99.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	for i in 2:
		calm.call(100.0)
		await wait(0.1)
		p._invincible = 0.0
		var a: AttackData = e.attacks[i]
		e._start_attack(a)
		await wait(a.hit_from - 0.08)
		ok[a.anim + "の合図"] = e._tell() > 0.0 and e._tell_red() == (i == 1)
		await wait(0.17)
		await shot("ud_1_%s" % a.anim)
		ok[a.anim + "が当たる"] = p.hp < 100.0
		print("FIEND ", a.anim, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(0.45)
		if i == 1:
			await shot("ud_2_spikes")
		await wait(0.8)
	calm.call(130.0)
	p._invincible = 0.0
	e._set_mode("howl", "howl")
	await wait(1.1)
	await shot("ud_3_howl")
	await wait(0.4)
	ok["つららが当たる"] = p.hp < 100.0
	print("FIEND つらら=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(1.0)
	for away in [false, true]:
		calm.call(140.0)
		p._invincible = 0.0
		e._set_mode("dive", "dive")
		await wait(0.55)
		if not away:
			await shot("ud_4_dive")
			var h0 := e.hp
			e.take_hit(10.0, p.global_position.x, 0.0)
			ok["もぐると斬れない"] = e.hp == h0
		await wait(0.4)
		if not away:
			await shot("ud_5_swim")
		for i in 150:
			await wait(0.02)
			if e._mode == "crack":
				break
		ok["真下に来る"] = absf(e.global_position.x - p.global_position.x) < 20.0
		await wait(0.3)
		if away:
			p.global_position.x = e.global_position.x - 75.0
		else:
			await shot("ud_6_crack")
		await wait(0.5)
		if not away:
			await shot("ud_7_erupt")
		ok["はなれれば安全" if away else "飛び出しが当たる"] = (p.hp == 100.0) == away
		print("FIEND 飛び出し=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(0.5)
	ok["ぐったり"] = e._mode == "tired"
	await shot("ud_8_tired")
	var h := e.hp
	e.take_hit(10.0, p.global_position.x, 0.0)
	ok["すきは14.5"] = absf(h - e.hp - 14.5) < 0.1
	e.take_hit(9999.0, p.global_position.x)
	await wait(1.1)
	await shot("ud_9_dead")
	ok["倒せる"] = e.state == Enemy.State.DEAD
	_report("under_ice_dragon", ok)


## 最初の王（ボス）：3つの姿の全部の技・よけ方・攻めどき・倒す
func first_king() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: FirstKing = load("res://scenes/enemies/boss_first_king.tscn").instantiate()
	e.position = p.global_position + Vector2(190, -4)
	get_tree().current_scene.add_child(e)
	var x0 := e.global_position.x
	e.arena_left = x0 - 280.0
	e.arena_right = x0 + 200.0
	await wait(0.4)
	var y0 := e.global_position.y
	e._set_facing(-1)
	await shot("fk_00_idle")
	e.start_fight()
	await wait(1.0)
	var calm := func(gap: float) -> void:
		e._cancel_move()
		e._special = 999.0
		e._cooldown = 999.0
		e._enter(Enemy.State.CHASE)
		e.global_position = Vector2(x0, y0)
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		for g in ["ice_lances", "frost_spikes", "judging_hands"]:
			for f in get_tree().get_nodes_in_group(g):
				f.queue_free()
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	for k: Array in [["swipe", 110.0], ["stomp", 70.0], ["2", 0.0], ["slash_2", 90.0], ["thrust_2", 138.0], ["3", 0.0], ["slash_2", 90.0]]:
		var n: String = k[0]
		if n in ["2", "3"]:
			calm.call(110.0)
			await wait(0.1)
			while e.phase < int(n):
				e.take_hit(maxf(1.0, e.hp - e.max_hp * (0.6 if n == "2" else 0.3)), p.global_position.x, 0.0)
				await wait(0.05)
			await wait(0.45)
			await shot("fk_0%s_change_a" % n)
			await wait(0.65)
			await shot("fk_0%s_change_b" % n)
			await wait(1.0)
			ok["%s形態の絵" % n] = e.phase == int(n) and str(e.sprite.animation).ends_with("_" + n)
			continue
		calm.call(k[1])
		await wait(0.1)
		p._invincible = 0.0
		var a := e._find_attack(n)
		e._begin(a)
		await wait(a.hit_from - 0.08)
		ok[n + "の合図"] = e._tell() > 0.0 and e._tell_red() == (n == "stomp")
		await wait(0.18)
		await shot("fk_%d1_%s" % [e.phase, n])
		await wait(0.1)
		ok[n + "が当たる"] = p.hp < 100.0
		print("FIEND ", n, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(1.0)
		if n == "stomp":
			# 第1の姿の 特別な技
			calm.call(170.0)
			p._invincible = 0.0
			e._start_move("cast")
			await wait(0.6)
			await shot("fk_12_cast")
			await wait(0.6)
			ok["槍が当たる"] = p.hp < 100.0
			p._invincible = 9999.0
			await wait(0.8)
			calm.call(150.0)
			p._invincible = 0.0
			e._start_move("run")
			await wait(0.6)
			ok["突進の合図"] = e._tell() > 0.0 and e._tell_red()
			await wait(0.5)
			await shot("fk_13_run")
			await wait(1.2)
			ok["突進が当たる"] = p.hp < 100.0
			ok["かたむく"] = e._move == "tilt"
			await shot("fk_14_tilt")
			p._invincible = 9999.0
	# 第3の姿の技（第2と共通のものも、ここで たしかめる）
	calm.call(150.0)
	p._invincible = 0.0
	e._start_move("leap")
	await wait(0.6)
	await shot("fk_32_leap")
	await wait(0.75)
	ok["とびおりが当たる"] = p.hp < 100.0
	p._invincible = 9999.0
	await wait(0.8)
	for jump in [false, true]:
		calm.call(130.0)
		await wait(0.2)
		p._invincible = 0.0
		e._start_move("plant")
		await wait(0.85)
		if jump:
			p.global_position.y -= 70.0      # 1回目を とびこえる
			p.velocity.y = -60.0
		await wait(0.12)
		if not jump:
			await shot("fk_33_plant")
		await wait(0.18)
		ok["とげは とべば安全" if jump else "とげが当たる"] = (p.hp == 100.0) == jump
		p._invincible = 9999.0
		await wait(0.9)
	ok["剣がぬけない"] = e.is_open()
	calm.call(100.0)
	p._invincible = 0.0
	e._start_move("float")
	await wait(1.25)
	await shot("fk_34_float")
	# すきまへ入れば当たらない
	var rings := get_tree().get_nodes_in_group("judging_hands").map(func(h: Node2D) -> float: return h.global_position.x)
	rings.sort()
	var gap := 0.0
	for i in rings.size() - 1:
		if rings[i + 1] - rings[i] > 100.0:
			gap = (rings[i] + rings[i + 1]) * 0.5
	ok["すきまがある"] = gap != 0.0
	p.hp = 100.0
	p._invincible = 9999.0
	await wait(0.95)
	calm.call(100.0)
	await wait(0.2)
	e._start_move("float")
	p._invincible = 0.0
	await wait(0.7)
	rings = get_tree().get_nodes_in_group("judging_hands").map(func(h: Node2D) -> float: return h.global_position.x)
	rings.sort()
	for i in rings.size() - 1:
		if rings[i + 1] - rings[i] > 100.0:
			p.global_position.x = (rings[i] + rings[i + 1]) * 0.5
	await wait(1.4)
	ok["すきまは安全"] = p.hp == 100.0
	calm.call(120.0)
	p._invincible = 0.0
	e._start_move("dash")
	await wait(0.35)
	ok["3回突進の合図"] = e._tell() > 0.0 and e._tell_red()
	await shot("fk_35_dash_warn")
	await wait(0.3)
	await shot("fk_36_dash")
	await wait(0.4)
	ok["3回突進が当たる"] = p.hp < 100.0
	print("FIEND dash=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(1.9)
	ok["ひざをつく"] = e._move == "tired"
	await shot("fk_37_tired")
	var h := e.hp
	e.take_hit(10.0, p.global_position.x, 0.0)
	ok["すきは13.5"] = absf(h - e.hp - 13.5) < 0.1
	e.take_hit(99999.0, p.global_position.x)
	await wait(1.4)
	ok["倒せる"] = e.state == Enemy.State.DEAD
	await shot("fk_38_dead")
	_report("first_king", ok)


## 最初の王を 本当のボス部屋で：門の外へ出ない・使う技・第2形態・覚える技
func first_king_stage() -> void:
	Game.new_game()
	Game.seen_intro = []
	await load_stage(5, 5)
	var p := player()
	var b := get_tree().get_first_node_in_group("boss") as Boss
	var gate := get_tree().get_first_node_in_group("boss_gates")
	await tele(31, 116.8)
	await wait(0.5)
	gate.interact(p)
	await wait(2.0)
	await shot("fks_0")
	var used := {}
	var took := 0.0
	for i in 140:
		p.hp = 1000.0
		await wait(0.1)
		took += 1000.0 - p.hp
		used[b._move if b._move != "" else (b._attack.anim if b.state == Enemy.State.ATTACK else "-")] = true
	print("FIEND ", "OK" if p.global_position.x > gate.global_position.x else "NG", " 主人公が霧の門の外へ出ない")
	print("FIEND 1形態 14秒立っているだけ ダメージ=", took, " わざ=", used.keys())
	p._invincible = 9999.0
	for next: int in [2, 3]:
		used.clear()
		var goal: float = b.max_hp * (0.6 if next == 2 else 0.28)
		while b.phase < next:
			b.take_hit(maxf(1.0, b.hp - goal), b.global_position.x + b.facing * 20.0, 0.0)
			await wait(0.1)
		for i in 240:
			await wait(0.1)
			used[b._move if b._move != "" else (b._attack.anim if b.state == Enemy.State.ATTACK else "-")] = true
		await shot("fks_%d" % next)
		print("FIEND ", next, "形態 わざ=", used.keys(), " phase=", b.phase, " 部屋の中=", b.global_position.x >= b.arena_left - 1.0 and b.global_position.x <= b.arena_right + 1.0, " はみ出し=", snappedf(maxf(b.arena_left - b.global_position.x, b.global_position.x - b.arena_right), 0.1))
	while is_instance_valid(b) and b.state != Enemy.State.DEAD:
		b.take_hit(99999.0, p.global_position.x)
		await wait(0.1)
	await wait(6.0)
	print("FIEND 倒したあと 消えた=", not is_instance_valid(b))
	get_tree().quit()


## 第6ステージの敵の一覧（場所・床の上か・気づくまで動いていないか）
func tomb_stage() -> void:
	Game.new_game()
	Game.seen_intro = []
	await load_stage(5, 5)
	await wait(1.0)
	var n := {}
	for e in get_tree().get_nodes_in_group("enemies"):
		var key: String = e.display_name
		n[key] = n.get(key, 0) + 1
		if not e.flying and not e.is_on_floor():
			print("FIEND 床の上にいない ", key, " ", e.global_position)
	print("FIEND tomb ", n)
	get_tree().quit()


## 岩がに：化けて待つ・正面は守る・たたきつけ→ささる・泡・突進
func rock_crab() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: RockCrab = load("res://scenes/enemies/w2_crab.tscn").instantiate()
	e.position = p.global_position + Vector2(200, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e._speed = 0.0
	e.max_hp = 5000.0
	e.hp = 5000.0
	var x0 := e.global_position.x
	await wait(0.5)
	ok["化けて待つ"] = e._mode == "hidden"
	await shot("cb_0_hidden")
	p.global_position.x = x0 - 60.0
	await wait(0.35)
	await shot("cb_1_rise")
	ok["近づくと立ち上がる"] = e._mode == "rise"
	await wait(0.4)
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._foam_wait = 99.0
		e._rush_wait = 99.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		e._steady = 0.0
		e._poise = 0.0
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	calm.call(50.0)
	await wait(0.1)
	var h := e.hp
	e.take_hit(20.0, p.global_position.x)
	ok["正面は防ぐ"] = h - e.hp < 5.0
	await shot("cb_2_guard")
	calm.call(50.0)
	h = e.hp
	e.take_hit(20.0, x0 + 40.0)
	ok["後ろからは効く"] = h - e.hp == 20.0
	calm.call(50.0)
	h = e.hp
	e.take_hit(20.0, p.global_position.x, 3.0)
	ok["強攻撃は効く"] = h - e.hp == 20.0
	await wait(0.4)
	for a: AttackData in e.attacks:
		calm.call(60.0)
		await wait(0.1)
		p._invincible = 0.0
		e._start_attack(a)
		await wait(a.hit_from - 0.08)
		ok[a.anim + "の合図"] = e._tell() > 0.0 and e._tell_red() == a.unblockable
		await shot("cb_3_%s0" % a.anim)
		await wait(0.13)
		await shot("cb_3_%s1" % a.anim)
		await wait(0.08)
		ok[a.anim + "が当たる"] = p.hp < 100.0
		print("FIEND ", a.anim, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		if a.anim == "slam":
			await wait(0.1)
			ok["はさみが ささる"] = e._mode == "stuck"
			h = e.hp
			e.take_hit(20.0, p.global_position.x, 0.0)
			ok["ささっている間は よく効く"] = h - e.hp == 30.0
			await wait(1.7)
			ok["やがて抜ける"] = e._mode != "stuck"
		await wait(0.5)
	calm.call(130.0)
	p._invincible = 0.0
	e._set_mode("foam")
	await wait(0.9)
	await shot("cb_4_foam")
	ok["泡が出る"] = get_tree().get_nodes_in_group("foam_bubbles").size() == 4
	await wait(2.5)
	ok["泡が当たる"] = p.hp < 100.0
	print("FIEND foam=", 100.0 - p.hp)
	await wait(1.5)
	ok["泡は消える"] = get_tree().get_nodes_in_group("foam_bubbles").is_empty()
	calm.call(130.0)
	p._invincible = 0.0
	e._set_mode("brace")
	await wait(0.4)
	ok["突進の合図"] = e._tell() > 0.0
	await wait(0.4)
	await shot("cb_5_rush")
	await wait(0.6)
	ok["突進が当たる"] = p.hp < 100.0
	print("FIEND rush=", 100.0 - p.hp)
	p._invincible = 9999.0
	calm.call(-40.0)
	await wait(0.3)
	ok["すぐには ふり向かない"] = e.facing == -1
	await wait(0.4)
	ok["ふり向く"] = e.facing == 1
	e.hp = 1.0
	e.take_hit(50.0, p.global_position.x, 3.0)
	await wait(0.7)
	await shot("cb_6_death")
	ok["倒れる"] = e.state == Enemy.State.DEAD
	_report("rock_crab", ok)


## しばり首の海ぞく：2回斬り・短筒と弾ごめ・霧になって うしろへ
func hanged_pirate() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: HangedPirate = load("res://scenes/enemies/w2_pirate.tscn").instantiate()
	e.position = p.global_position + Vector2(160, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e.max_hp = 5000.0
	e.hp = 5000.0
	e.move_speed = 0.0
	var x0 := e.global_position.x
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._mist_wait = 99.0
		e._shot_wait = 99.0
		e._loaded = true
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	calm.call(50.0)
	await wait(0.3)
	await shot("hp_0_idle")
	p._invincible = 0.0
	e._start_attack(e.attacks[0])
	await wait(0.27)
	ok["斬る合図"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.15)
	await shot("hp_1_slash1")
	var h1 := p.hp
	ok["1回めが当たる"] = h1 < 100.0
	p._invincible = 0.0
	p.global_position.x = x0 - 50.0
	await wait(0.38)
	await shot("hp_1_slash2")
	ok["2回めも当たる"] = p.hp < h1
	print("FIEND slash=", 100.0 - h1, " + ", h1 - p.hp)
	await wait(0.5)
	calm.call(130.0)
	p._invincible = 0.0
	e._set_mode("shot")
	await wait(0.4)
	ok["うつ合図"] = e._tell() > 0.0
	await wait(0.13)
	await shot("hp_2_shot")
	await wait(0.4)
	ok["弾が当たる"] = p.hp < 100.0
	print("FIEND shot=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.2)
	ok["弾をこめる"] = e._mode == "reload"
	await shot("hp_3_reload")
	var h := e.hp
	e.take_hit(20.0, p.global_position.x, 0.0)
	ok["こめている間は よく効く"] = is_equal_approx(h - e.hp, 28.0)
	await wait(1.2)
	ok["こめ終わる"] = e._loaded and e._mode == ""
	calm.call(40.0)
	await wait(0.1)
	e._mist_wait = 0.0
	press(KEY_A)
	await wait(0.25)
	ok["霧になる"] = e._mode == "mist"
	await shot("hp_4_mist")
	h = e.hp
	e.take_hit(20.0, p.global_position.x)
	ok["霧には当たらない"] = e.hp == h
	await wait(0.65)
	await shot("hp_5_form")
	ok["うしろに出る"] = e.global_position.x < p.global_position.x and e.facing == 1
	await wait(0.35)
	ok["すぐ斬る"] = e.state == Enemy.State.ATTACK
	e.hp = 1.0
	e.take_hit(50.0, p.global_position.x, 3.0)
	await wait(0.4)
	await shot("hp_6_death")
	ok["倒れる"] = e.state == Enemy.State.DEAD
	_report("hanged_pirate", ok)


## 人のみ陸ざめ：砂の中・飛びかかり→じたばた・かみつき・もぐる・強攻撃で引きずり出す
func land_shark() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: LandShark = load("res://scenes/enemies/w2_shark.tscn").instantiate()
	e.position = p.global_position + Vector2(200, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e.max_hp = 5000.0
	e.hp = 5000.0
	e.swim_speed = 0.0
	e.move_speed = 0.0
	var x0 := e.global_position.x
	var calm := func(gap: float, under: bool) -> void:
		e._calm(99.0)
		e._under = under
		e._up_time = 0.0
		e._play("idle")
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	calm.call(100.0, true)
	await wait(0.4)
	await shot("ls_0_swim")
	ok["砂の中"] = str(e.sprite.animation) == "swim"
	var h := e.hp
	e.take_hit(20.0, p.global_position.x)
	ok["砂の中では あまり効かない"] = is_equal_approx(h - e.hp, 6.0)
	p._invincible = 0.0
	e._set_mode("warn")
	await wait(0.4)
	ok["飛ぶ合図"] = e._tell() > 0.0 and not e._tell_red()
	await shot("ls_1_warn")
	await wait(0.4)
	await shot("ls_2_leap")
	await wait(0.65)
	ok["飛びかかりが当たる"] = p.hp < 100.0
	print("FIEND leap=", 100.0 - p.hp)
	p._invincible = 9999.0
	ok["じたばたする"] = e._mode == "flop"
	await shot("ls_3_flop")
	h = e.hp
	e.take_hit(20.0, p.global_position.x)
	ok["じたばた中は よく効く"] = is_equal_approx(h - e.hp, 28.0)
	calm.call(60.0, false)
	await wait(0.2)
	await shot("ls_4_idle")
	p._invincible = 0.0
	e._start_attack(e.attacks[0])
	await wait(0.29)
	ok["かむ合図"] = e._tell() > 0.0
	await wait(0.15)
	await shot("ls_5_bite")
	await wait(0.1)
	ok["かみつきが当たる"] = p.hp < 100.0
	print("FIEND bite=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.6)
	e._cooldown = 0.0
	e._up_time = 99.0
	calm.call(150.0, false)
	e._cooldown = 0.2
	e._up_time = 99.0
	await wait(0.2)
	ok["もぐる"] = e._mode == "dive"
	await wait(0.5)
	ok["もぐり終わる"] = e._under
	calm.call(50.0, true)
	await wait(0.1)
	e.take_hit(20.0, p.global_position.x, 3.0)
	ok["強攻撃で引きずり出す"] = not e._under and e._mode == "flop"
	await wait(0.4)
	e.hp = 1.0
	e.take_hit(50.0, p.global_position.x, 3.0)
	await wait(0.8)
	await shot("ls_6_death")
	ok["倒れる"] = e.state == Enemy.State.DEAD
	_report("land_shark", ok)


## ねむり首の海月：真下への いなずま・光っている間は しびれる・しずむ・2匹のいなずま
func sleeper_jelly() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: SleeperJelly = load("res://scenes/enemies/w2_jelly.tscn").instantiate()
	e.position = p.global_position + Vector2(150, -92)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e.max_hp = 5000.0
	e.hp = 5000.0
	e._link_wait = 99.0
	e._cooldown = 99.0
	await wait(0.6)
	await shot("sj_0_idle")
	p.global_position.x = e.global_position.x
	p.velocity = Vector2.ZERO
	e._enter(Enemy.State.CHASE)
	e._cooldown = 0.0
	p.hp = 100.0
	for i in 60:
		await wait(0.05)
		if e._mode == "charge":
			break
	ok["真上に来ると ためる"] = e._mode == "charge"
	p._invincible = 0.0
	await wait(0.62)
	ok["合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await shot("sj_1_charge")
	await wait(0.3)
	await shot("sj_2_zap")
	ok["いなずまが当たる"] = p.hp < 100.0
	print("FIEND zap=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(1.4)
	ok["しずむ"] = e._mode == "spent" and p.global_position.y - e.global_position.y < 66.0
	await shot("sj_3_spent")
	var h := e.hp
	e.take_hit(20.0, p.global_position.x)
	ok["しずんでいる間は よく効く"] = is_equal_approx(h - e.hp, 26.0)
	await wait(1.0)
	e._set_mode("charge")
	p.global_position.x = e.global_position.x - 30.0
	p.hp = 100.0
	await wait(0.6)
	p._invincible = 0.0
	press(KEY_A)
	await wait(0.05)
	e.take_hit(20.0, p.global_position.x)
	ok["光っている間に斬ると しびれる"] = p.hp < 100.0
	print("FIEND sting=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(3.0)
	var b: SleeperJelly = load("res://scenes/enemies/w2_jelly.tscn").instantiate()
	get_tree().current_scene.add_child(b)
	b.global_position = e.global_position + Vector2(-110, 40)
	b.leash = 3000.0
	b._cooldown = 99.0
	p.global_position.x = e.global_position.x - 60.0
	b._enter(Enemy.State.CHASE)
	e._calm(99.0)
	e._link_wait = 0.0
	b._link_wait = 99.0
	await wait(0.1)
	ok["2匹で つなぐ"] = e._mode == "link" and b._mode == "link"
	await wait(0.95)
	await shot("sj_4_link")
	await wait(0.3)
	e.hp = 1.0
	e.take_hit(50.0, p.global_position.x, 3.0)
	await wait(0.4)
	await shot("sj_5_death")
	ok["倒れる"] = e.state == Enemy.State.DEAD
	_report("sleeper_jelly", ok)


## 錨を引く船長：なぎはらい・ふりおろし→ささる・錨なげ（行きと帰り）・大砲・いっせい砲撃・海の霧
func anchor_captain() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: AnchorCaptain = load("res://scenes/enemies/boss_w2_captain.tscn").instantiate()
	e.summon = null
	get_tree().current_scene.add_child(e)
	e.global_position = p.global_position + Vector2(260, -4)
	var x0 := e.global_position.x
	e.arena_left = x0 - 250.0
	e.arena_right = x0 + 250.0
	e.start_fight()
	await wait(1.2)
	var calm := func(gap: float) -> void:
		e._cancel_move()
		e._enter(Enemy.State.CHASE)
		e._cooldown = 99.0
		e._special = 99.0
		e.move_speed = 0.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	calm.call(80.0)
	await wait(0.3)
	await shot("ac_0_idle")
	for n: String in ["sweep", "smash"]:
		calm.call(80.0)
		await wait(0.1)
		p._invincible = 0.0
		var a := e._find_attack(n)
		e._begin(a)
		await wait(a.hit_from - 0.08)
		ok[n + "の合図"] = e._tell() > 0.0 and e._tell_red() == a.unblockable
		await wait(0.15)
		await shot("ac_1_%s" % n)
		await wait(0.1)
		ok[n + "が当たる"] = p.hp < 100.0
		print("FIEND ", n, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(0.15)
	ok["錨がささる"] = e._move == "stuck"
	var h := e.hp
	e.take_hit(20.0, p.global_position.x, 0.0)
	ok["ささっている間は よく効く"] = is_equal_approx(h - e.hp, 27.0)
	await wait(1.9)
	ok["抜ける"] = e._move == ""
	# 錨なげ
	calm.call(150.0)
	p._invincible = 0.0
	e._start_move("throw")
	await wait(0.36)
	ok["錨なげの合図"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.36)
	await shot("ac_2_throw")
	ok["行きが当たる"] = p.hp < 100.0
	print("FIEND throw=", 100.0 - p.hp)
	p._invincible = 0.0
	p.global_position.x = x0 - 130.0
	var hp1 := p.hp
	var far := 0.0
	for i in 60:
		await wait(0.03)
		far = maxf(far, e._hook)
		if e._chain > 0.0:
			break
	p._invincible = 0.0
	await wait(0.85)
	await shot("ac_3_reel")
	ok["帰りも当たる"] = p.hp < hp1
	ok["とどく距離"] = far > 200.0
	p._invincible = 9999.0
	await wait(0.8)
	ok["錨が もどる"] = e._move == ""
	# とびこえれば当たらない
	calm.call(150.0)
	p._invincible = 0.0
	e._start_move("throw")
	await wait(0.5)
	p.global_position.y -= 40.0
	p.velocity.y = -120.0
	await wait(0.32)
	ok["とべば よけられる"] = p.hp == 100.0
	p._invincible = 9999.0
	await wait(2.0)
	# 大砲
	calm.call(140.0)
	p._invincible = 0.0
	e._start_move("cannon")
	await wait(0.95)
	await shot("ac_4_cannon")
	ok["砲弾が出る"] = get_tree().get_nodes_in_group("sea_bombs").size() >= 2
	await wait(1.8)
	ok["砲弾が当たる"] = p.hp < 100.0
	print("FIEND cannon=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(1.0)
	# 第2形態
	calm.call(120.0)
	e.take_hit(e.hp - e.max_hp * 0.49, p.global_position.x, 0.0)
	ok["第2形態"] = e.phase == 2
	await wait(0.4)
	await shot("ac_5_roar2")
	await wait(0.8)
	calm.call(120.0)
	e._start_move("call")
	await wait(1.7)
	await shot("ac_6_call")
	ok["いっせい砲撃"] = get_tree().get_nodes_in_group("sea_bombs").size() >= 5
	await wait(0.6)
	await shot("ac_7_call")
	await wait(1.6)
	ok["砲撃は消える"] = get_tree().get_nodes_in_group("sea_bombs").is_empty()
	calm.call(100.0)
	p._set_facing(1) if p.has_method("_set_facing") else p.set("facing", 1)
	p._invincible = 0.0
	e._start_move("mist")
	await wait(0.6)
	h = e.hp
	e.take_hit(20.0, p.global_position.x)
	ok["霧には当たらない"] = e.hp == h
	await wait(0.4)
	await shot("ac_8_form")
	ok["うしろに出る"] = e.global_position.x < p.global_position.x
	await wait(0.75)
	ok["なぎはらいが当たる"] = p.hp < 100.0
	ok["また当たるようになる"] = e.collision_layer == 4
	p._invincible = 9999.0
	await wait(0.5)
	e._on_stagger(1.0, 0.0)
	await wait(0.3)
	await shot("ac_9_stagger")
	while e.state != Enemy.State.DEAD:
		e.take_hit(99999.0, p.global_position.x)
		await wait(0.1)
	await wait(0.6)
	await shot("ac_a_death")
	ok["倒れる"] = e.state == Enemy.State.DEAD
	_report("anchor_captain", ok)


## 第2・第3ワールドのステージ：敵の一覧と、ボス戦の通し。例：world_stage w2_1_beach
func world_stage() -> void:
	Enemy.wits_on = true
	var args := OS.get_cmdline_user_args()
	Game.new_game()
	Game.seen_intro = []
	Game.level_path = "res://scenes/levels/%s.tscn" % args[1]
	get_tree().change_scene_to_file(Game.level_path)
	await wait(1.2)
	var n := {}
	for e in get_tree().get_nodes_in_group("enemies"):
		var key: String = e.display_name
		n[key] = n.get(key, 0) + 1
		if not e.flying and not e.is_on_floor():
			print("FIEND 床の上にいない ", key, " ", e.global_position)
	print("FIEND 敵 ", n)
	var p := player()
	var b := get_tree().get_first_node_in_group("boss") as Boss
	var gate := get_tree().get_first_node_in_group("boss_gates")
	p.global_position = gate.global_position + Vector2(-24 if b.global_position.x > gate.global_position.x else 24, -4)
	p.velocity = Vector2.ZERO
	p.camera.reset_smoothing()
	await wait(0.5)
	gate.interact(p)
	await wait(2.0)
	await shot("ws_0")
	var used := {}
	var took := 0.0
	var most := 0.0
	var inside := signf(b.global_position.x - gate.global_position.x)
	for i in 140:
		p.hp = 1000.0
		await wait(0.1)
		took += 1000.0 - p.hp
		most = maxf(most, 1000.0 - p.hp)
		used[b._move if b._move != "" else (b._attack.anim if b.state == Enemy.State.ATTACK else "-")] = true
	print("FIEND ", "OK" if (p.global_position.x - gate.global_position.x) * inside > 0.0 else "NG", " 主人公が霧の門の外へ出ない")
	print("FIEND 1形態 14秒立っているだけ ダメージ=", took, " 1回の最大=", snappedf(most, 0.1), " わざ=", used.keys(), " 部屋の幅=", b.arena_right - b.arena_left)
	p._invincible = 9999.0
	for next: int in ([2, 3] if b.phase3_ratio > 0.0 else [2]):
		used.clear()
		var goal: float = b.max_hp * ((b.phase2_ratio if next == 2 else b.phase3_ratio) - 0.02)
		while b.phase < next:
			b.take_hit(maxf(1.0, b.hp - goal), b.global_position.x + b.facing * 20.0, 0.0)
			await wait(0.1)
		var in_room := true
		for i in 240:
			await wait(0.1)
			in_room = in_room and b.global_position.x >= b.arena_left - 1.0 and b.global_position.x <= b.arena_right + 1.0
			used[b._move if b._move != "" else (b._attack.anim if b.state == Enemy.State.ATTACK else "-")] = true
		await shot("ws_%d" % next)
		print("FIEND ", next, "形態 わざ=", used.keys(), " phase=", b.phase, " 部屋の中=", in_room)
	while is_instance_valid(b) and b.state != Enemy.State.DEAD:
		b.take_hit(99999.0, p.global_position.x)
		await wait(0.1)
	await wait(6.0)
	print("FIEND 倒したあと 消えた=", not is_instance_valid(b))
	get_tree().quit()


## どくろ宿のうつぼ：骨に化ける・低い／高い かみつき・のびた体が弱点・骨がくだける
func skull_eel() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: SkullEel = load("res://scenes/enemies/w2_eel.tscn").instantiate()
	e.position = p.global_position + Vector2(220, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	var x0 := e.global_position.x
	await wait(0.4)
	ok["骨に化ける"] = e._mode == "hidden"
	await shot("se_0_hidden")
	p.global_position.x = x0 - 100.0
	await wait(0.3)
	ok["顔を出す"] = e._mode == "peek"
	await wait(0.4)
	e._cooldown = 99.0
	await wait(0.3)
	await shot("se_1_idle")
	for n: String in ["high", "low"]:
		p.global_position.x = x0 - 105.0
		p.hp = 100.0
		p._invincible = 0.0
		e._calm(99.0)
		var a: AttackData = null
		for q in e.attacks:
			if q.anim == n:
				a = q
		e._start_attack(a)
		await wait(a.hit_from - 0.08)
		ok[n + "の合図"] = e._tell() > 0.0
		await wait(0.17)
		await shot("se_2_%s" % n)
		await wait(0.08)
		ok[n + "が当たる"] = p.hp < 100.0
		print("FIEND ", n, "=", 100.0 - p.hp)
		p._invincible = 9999.0
	await wait(0.2)
	ok["のびきる"] = e._mode == "loose" and e._part.on
	await shot("se_3_loose")
	var h := e.hp
	e.take_hit(10.0, p.global_position.x)
	ok["骨は かたい"] = is_equal_approx(h - e.hp, 2.5)
	h = e.hp
	p.global_position.x = x0 - 120.0
	p.velocity = Vector2.ZERO
	await wait(0.1)
	press(KEY_A)
	await wait(0.35)
	ok["のびた体を剣で斬れる"] = h - e.hp > 5.0
	print("FIEND 体を斬る=", h - e.hp)
	await wait(1.5)
	ok["もどる"] = e._mode == ""
	e._cooldown = 99.0
	h = e.hp
	e.take_hit((e.hp - e.max_hp * 0.4) * 4.0, p.global_position.x)
	ok["骨がくだける"] = e._mode == "crack"
	await wait(0.45)
	await shot("se_4_crack")
	await wait(0.4)
	ok["外へ出る"] = e._free
	e._cooldown = 99.0
	p.global_position.x = e.global_position.x - 180.0
	await wait(0.5)
	ok["はって追う"] = e.global_position.x < x0 - 15.0
	await shot("se_5_free")
	p.global_position.x = e.global_position.x - 60.0
	p.hp = 100.0
	p._invincible = 0.0
	e._start_attack(e.attacks[2])
	await wait(0.45)
	await shot("se_6_bite")
	await wait(0.1)
	ok["かみつく"] = p.hp < 100.0
	print("FIEND freebite=", 100.0 - p.hp)
	p._invincible = 9999.0
	e.take_hit(500.0, p.global_position.x, 3.0)
	await wait(0.7)
	await shot("se_7_death")
	ok["倒れる"] = e.state == Enemy.State.DEAD
	_report("skull_eel", ok)


## 針ふぐの銛兵：つき・3回斬ると ふくらむ・針でいたい・玉になる・ひっくり返る
func puffer_guard() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: PufferGuard = load("res://scenes/enemies/w2_fishman.tscn").instantiate()
	e.position = p.global_position + Vector2(200, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e.max_hp = 5000.0
	e.hp = 5000.0
	e.move_speed = 0.0
	var x0 := e.global_position.x
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._ball_wait = 99.0
		e._angry = 0
		e._steady = 99.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	calm.call(60.0)
	await wait(0.4)
	await shot("pg_0_idle")
	p._invincible = 0.0
	e._start_attack(e.attacks[0])
	await wait(0.29)
	ok["つく合図"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.15)
	await shot("pg_1_thrust")
	await wait(0.1)
	ok["つきが当たる"] = p.hp < 100.0
	print("FIEND thrust=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.6)
	calm.call(40.0)
	for i in 3:
		e.take_hit(5.0, p.global_position.x)
	ok["3回斬ると ふくらむ"] = e._mode == "puff"
	p._invincible = 0.0
	await wait(0.42)
	ok["合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.15)
	await shot("pg_2_puff")
	ok["針が当たる"] = p.hp < 100.0
	print("FIEND burst=", 100.0 - p.hp)
	p._invincible = 0.0
	await wait(0.35)
	p.global_position.x = x0 - 40.0
	p.velocity = Vector2.ZERO
	var hp1 := p.hp
	p._invincible = 0.0
	press(KEY_A)
	await wait(0.3)
	ok["ふくらんでいる間に斬ると いたい"] = p.hp < hp1 or e._prick > 0.0
	p._invincible = 9999.0
	await wait(0.6)
	await shot("pg_3_leak")
	await wait(0.6)
	ok["ひっくり返る"] = e._mode == "tired"
	await shot("pg_4_tired")
	var h := e.hp
	e.take_hit(20.0, p.global_position.x)
	ok["ひっくり返ると よく効く"] = is_equal_approx(h - e.hp, 30.0)
	await wait(2.0)
	ok["起き上がる"] = e._mode == ""
	calm.call(130.0)
	e._cooldown = 0.0
	e._ball_wait = 0.0
	await wait(0.1)
	ok["はなれると 転がる"] = e._mode == "puff" and e._roll
	p._invincible = 0.0
	await wait(1.0)
	await shot("pg_5_ball")
	await wait(1.0)
	ok["玉が当たる"] = p.hp < 100.0
	print("FIEND ball=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.8)
	e.hp = 1.0
	e.take_hit(500.0, p.global_position.x, 3.0)
	await wait(0.8)
	await shot("pg_6_death")
	ok["倒れる"] = e.state == Enemy.State.DEAD
	_report("puffer_guard", ok)


func pearl_clam() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: PearlClam = load("res://scenes/enemies/w2_clam.tscn").instantiate()
	e.position = p.global_position + Vector2(200, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e.max_hp = 5000.0
	e.hp = 5000.0
	var x0 := e.global_position.x
	var calm := func(gap: float) -> void:
		for b in get_tree().get_nodes_in_group("face_pearls"):
			b.queue_free()
		e._calm(99.0)
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.facing = 1
		p.hp = 100.0
	calm.call(70.0)
	await wait(0.3)
	await shot("pc_0_shut")
	e.hp = 5000.0
	e.take_hit(100.0, p.global_position.x)
	ok["とじた殻は ほとんど斬れない"] = 5000.0 - e.hp < 30.0
	e._enter(Enemy.State.IDLE)
	e._play("lure")
	await wait(0.3)
	await shot("pc_1_lure")
	calm.call(48.0)
	p._invincible = 0.0
	e._start_attack(e.attacks[0])
	await wait(0.28)
	ok["はさむ合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await shot("pc_2_open")
	await wait(0.2)
	await shot("pc_3_snap")
	ok["はさみが当たる"] = p.hp < 100.0
	print("FIEND snap=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.6)
	ok["はさんだあとは 開いたまま"] = e._mode == "gape" and e.is_open()
	await shot("pc_4_gape")
	e.hp = 5000.0
	e.take_hit(100.0, p.global_position.x)
	ok["開いていると よく効く"] = 5000.0 - e.hp > 100.0
	calm.call(120.0)
	p._invincible = 0.0
	e._set_mode("spit")
	await wait(0.4)
	ok["はく合図"] = e._tell() > 0.0
	await wait(0.35)
	await shot("pc_5_pearl")
	await wait(0.9)
	ok["真珠が当たる"] = p.hp < 100.0
	print("FIEND pearl=", 100.0 - p.hp)
	calm.call(120.0)
	await wait(0.4)
	calm.call(120.0)
	p._invincible = 9999.0
	e.hp = 5000.0
	e._set_mode("spit")
	for i in 90:
		await get_tree().physics_frame
		var balls := get_tree().get_nodes_in_group("face_pearls")
		if not balls.is_empty() and absf(balls[0].global_position.x - p.global_position.x) < 62.0:
			break
	press(KEY_A)
	await wait(0.2)
	await shot("pc_6_return")
	await wait(0.4)
	ok["斬ると打ち返せて、気をうしなう"] = e._mode == "stun"
	await shot("pc_7_stun")
	calm.call(240.0)
	e._set_mode("hop")
	await wait(0.4)
	await shot("pc_8_hop")
	await wait(0.6)
	ok["はねて近づく"] = e.global_position.x < x0 - 15.0
	calm.call(150.0)
	e._cooldown = 0.0
	await wait(0.2)
	ok["ひとりでに攻める"] = e._mode in ["spit", "hop"] or e.state == Enemy.State.ATTACK
	calm.call(60.0)
	e._set_mode("gape")
	e.hp = 5.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.6)
	await shot("pc_9_dead")
	ok["たおせる"] = e.state == Enemy.State.DEAD
	_report("pearl_clam", ok)


func drowned_octopus() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: DrownedOctopus = load("res://scenes/enemies/boss_w2_octopus.tscn").instantiate()
	get_tree().current_scene.add_child(e)
	e.global_position = p.global_position + Vector2(260, -4)
	var x0 := e.global_position.x
	e.arena_left = x0 - 250.0
	e.arena_right = x0 + 250.0
	e.start_fight()
	await wait(1.2)
	var calm := func(gap: float) -> void:
		e._cancel_move()
		e._enter(Enemy.State.CHASE)
		e._cooldown = 99.0
		e._special = 99.0
		e.move_speed = 0.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	calm.call(100.0)
	await wait(0.5)
	await shot("oc_0_idle")
	# かみつき
	calm.call(70.0)
	p._invincible = 0.0
	e._begin(e._find_attack("bite"))
	await wait(0.35)
	ok["かみつきの合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.13)
	await shot("oc_1_bite")
	await wait(0.12)
	ok["かみつきが当たる"] = p.hp < 100.0
	print("FIEND bite=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.6)
	# たたきつけ → 足を斬り落とす
	calm.call(130.0)
	p._invincible = 0.0
	e._start_move("slam")
	await wait(0.6)
	ok["たたきつけの合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await shot("oc_2_raise")
	await wait(0.3)
	await shot("oc_3_slam")
	ok["たたきつけが当たる"] = p.hp < 100.0
	print("FIEND slam=", 100.0 - p.hp)
	p._invincible = 9999.0
	ok["のびた足が斬れる"] = e._part.on
	var h := e.hp
	e._part.take_hit(20.0, p.global_position.x)
	ok["足を斬ると よく効く"] = is_equal_approx(h - e.hp, 25.0)
	await wait(0.1)
	e._part.take_hit(110.0, p.global_position.x)
	await wait(0.25)
	await shot("oc_4_cut")
	ok["斬り落とすと 体がくずれる"] = e._gone[0] > 0.0 and e.state == Enemy.State.HURT
	ok["残りの足を使う"] = e._free_arm() == 1
	await wait(1.0)
	await shot("oc_5_stagger")
	# とべば よけられる
	calm.call(130.0)
	p._invincible = 0.0
	e._start_move("slam")
	await wait(0.72)
	p.global_position.y -= 34.0
	p.velocity.y = -60.0
	await wait(0.2)
	ok["とべば よけられる"] = p.hp == 100.0
	p._invincible = 9999.0
	await wait(1.7)
	ok["足が もどる"] = e._move == "" and not e._part.on
	e._gone[0] = 0.05
	await wait(1.2)
	ok["足が はえてくる"] = e._free_arm() == 0
	# 墨
	calm.call(120.0)
	e._start_move("ink")
	await wait(0.75)
	await shot("oc_6_ink")
	await wait(0.9)
	var pools := get_tree().get_nodes_in_group("ink_blobs")
	ok["墨の水たまり"] = pools.size() >= 3
	await shot("oc_7_pool")
	for b in pools:
		b.queue_free()
	# 床から足
	calm.call(120.0)
	p._invincible = 0.0
	e._start_move("under")
	await wait(0.7)
	ok["床の輪が出る"] = get_tree().get_nodes_in_group("octo_bursts").size() > 0 and p.hp == 100.0
	await wait(0.45)
	await shot("oc_8_under")
	ok["床の足が当たる"] = p.hp < 100.0
	print("FIEND under=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(2.0)
	# 水夫なげ
	calm.call(150.0)
	p._invincible = 0.0
	e._start_move("corpse")
	await wait(0.5)
	await shot("oc_9_corpse")
	await wait(0.5)
	await shot("oc_a_throw")
	await wait(0.5)
	ok["水夫が当たる"] = p.hp < 100.0
	print("FIEND corpse=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.6)
	# 第2形態
	calm.call(120.0)
	e.take_hit(e.hp - e.max_hp * 0.49, p.global_position.x, 0.0)
	ok["第2形態"] = e.phase == 2
	await wait(0.4)
	await shot("oc_b_roar2")
	await wait(0.8)
	calm.call(120.0)
	e._start_move("slam")
	await wait(1.9)
	ok["2回つづけて たたきつける"] = e._slams == 1 and e._part.on
	await shot("oc_c_double")
	await wait(1.8)
	calm.call(150.0)
	p._invincible = 0.0
	e._start_move("drop")
	await wait(1.2)
	h = e.hp
	e.take_hit(20.0, p.global_position.x)
	ok["天井にいる間は当たらない"] = e.hp == h
	await shot("oc_d_shadow")
	await wait(0.72)
	await shot("oc_e_land")
	ok["落下が当たる"] = p.hp < 100.0
	print("FIEND drop=", 100.0 - p.hp)
	ok["着地のあとは よく効く"] = e.is_open() and e.collision_layer == 4
	p._invincible = 9999.0
	await wait(1.7)
	ok["もとにもどる"] = e._move == "" and e.visuals.position.y == 0.0
	while e.state != Enemy.State.DEAD:
		e.take_hit(99999.0, p.global_position.x)
		await wait(0.1)
	await wait(0.8)
	await shot("oc_f_death")
	ok["倒れる"] = e.state == Enemy.State.DEAD
	_report("drowned_octopus", ok)


func door_knight() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: DoorKnight = load("res://scenes/enemies/w2_knight.tscn").instantiate()
	e.position = p.global_position + Vector2(200, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e.max_hp = 5000.0
	e.hp = 5000.0
	e.move_speed = 0.0
	var x0 := e.global_position.x
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._rush_wait = 99.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap * e.look
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	calm.call(60.0)
	await wait(0.4)
	await shot("dk_0_idle")
	for i in 2:
		calm.call(65.0)
		p._invincible = 0.0
		var a: AttackData = e.attacks[i]
		e._start_attack(a)
		await wait(a.hit_from - 0.06)
		ok[a.anim + "の合図は黄"] = e._tell() > 0.0 and not e._tell_red()
		await wait(0.22)
		await shot("dk_%d_%s" % [i + 1, a.anim])
		ok[a.anim + "が当たる"] = p.hp < 100.0
		print("FIEND ", a.anim, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(0.8)
	# 正面から斬ると 反撃
	calm.call(45.0)
	await wait(0.1)
	e.hp = 5000.0
	e.take_hit(50.0, p.global_position.x)
	ok["扉で ふせぐ"] = 5000.0 - e.hp < 6.0
	ok["斬られると 扉があく"] = e._mode == "counter"
	p._invincible = 0.0
	await wait(0.22)
	ok["手の合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.15)
	await shot("dk_3_counter")
	ok["手が当たる"] = p.hp < 100.0
	print("FIEND counter=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.6)
	# 強攻撃で はじく
	calm.call(45.0)
	await wait(0.1)
	e.take_hit(50.0, p.global_position.x, 3.0)
	ok["強攻撃で よろめく"] = e._mode == "reel"
	e.hp = 5000.0
	e.take_hit(50.0, p.global_position.x)
	ok["よろめいている間は よく効く"] = 5000.0 - e.hp > 60.0
	await wait(0.4)
	await shot("dk_4_reel")
	# 背中
	calm.call(-45.0)
	await wait(0.05)
	e.hp = 5000.0
	e.take_hit(50.0, p.global_position.x, 0.0)
	ok["背中は守っていない"] = 5000.0 - e.hp >= 50.0
	# 突進
	calm.call(140.0)
	p._invincible = 0.0
	e._set_mode("ready")
	await wait(0.4)
	ok["突進の合図"] = e._tell() > 0.0 and not e._tell_red()
	await shot("dk_5_ready")
	await wait(0.55)
	await shot("dk_6_rush")
	await wait(0.5)
	ok["突進が当たる"] = p.hp < 100.0
	print("FIEND rush=", 100.0 - p.hp)
	p._invincible = 9999.0
	calm.call(130.0)
	e._cooldown = 0.0
	e._rush_wait = 0.0
	await wait(0.1)
	ok["ひとりでに突進する"] = e._mode == "ready"
	calm.call(-45.0)
	e.hp = 5.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.8)
	await shot("dk_7_dead")
	ok["たおせる"] = e.state == Enemy.State.DEAD
	_report("door_knight", ok)


func bride_mermaid() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: BrideMermaid = load("res://scenes/enemies/w2_mermaid.tscn").instantiate()
	e.position = p.global_position + Vector2(220, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e.max_hp = 5000.0
	e.hp = 5000.0
	e.move_speed = 0.0
	var x0 := e.global_position.x
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._song_wait = 99.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	calm.call(70.0)
	await wait(0.4)
	await shot("bm_0_idle")
	for i in 2:
		calm.call(50.0 if i == 0 else 75.0)
		p._invincible = 0.0
		var a: AttackData = e.attacks[i]
		e._start_attack(a)
		await wait(0.33)
		ok[a.anim + "の合図"] = e._tell() > 0.0 and e._tell_red() == a.unblockable
		await wait(0.14)
		await shot("bm_%d_%s" % [i + 1, a.anim])
		await wait(0.08)
		ok[a.anim + "が当たる"] = p.hp < 100.0
		print("FIEND ", a.anim, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(0.7)
	calm.call(75.0)
	p._invincible = 0.0
	e._start_attack(e.attacks[1])
	await wait(0.24)
	press(KEY_UP)
	await wait(0.38)
	ok["尾は とびこえられる"] = p.hp == 100.0
	p._invincible = 9999.0
	await wait(0.6)
	# 歌
	calm.call(150.0)
	e._set_mode("call")
	await wait(1.3)
	await shot("bm_3_sing")
	ok["歌で引きよせられる"] = p.global_position.x > x0 - 150.0 + 25.0
	e.take_hit(10.0, p.global_position.x)
	ok["斬ると むせる"] = e._mode == "choke"
	await wait(0.3)
	await shot("bm_4_choke")
	calm.call(110.0)
	p._invincible = 0.0
	e._set_mode("sing")
	await wait(1.5)
	await shot("bm_5_end")
	ok["引きよせて かみつく"] = p.hp < 100.0
	p._invincible = 9999.0
	await wait(0.6)
	calm.call(120.0)
	e._cooldown = 0.0
	e._song_wait = 0.0
	await wait(0.1)
	ok["ひとりでに歌う"] = e._mode == "call"
	calm.call(60.0)
	e.hp = 5.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.8)
	await shot("bm_6_dead")
	ok["たおせる"] = e.state == Enemy.State.DEAD
	_report("bride_mermaid", ok)


func shadow_gulper() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: ShadowGulper = load("res://scenes/enemies/w2_deepfish.tscn").instantiate()
	e.position = p.global_position + Vector2(120, -44)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e.max_hp = 5000.0
	e.hp = 5000.0
	var at := e.global_position
	var calm := func() -> void:
		e._calm(99.0)
		e._lit = 0.0
		e.global_position = at
		e.velocity = Vector2.ZERO
		e._side = 1.0
		p.global_position.x = at.x - 110.0
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	calm.call()
	await wait(1.0)
	ok["影にとける"] = e.sprite.modulate.a < 0.2
	await shot("sg_0_hidden")
	calm.call()
	p._invincible = 0.0
	e._set_mode("show")
	await wait(0.45)
	ok["のみこみの合図は赤"] = e._tell() > 0.0 and e._tell_red() and e.sprite.modulate.a > 0.9
	await shot("sg_1_show")
	await wait(0.35)
	await shot("sg_2_gulp")
	await wait(0.3)
	ok["のみこみが当たる"] = p.hp < 100.0
	print("FIEND gulp=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.9)
	ok["腹がふくれる"] = e._mode == "full"
	await shot("sg_3_full")
	e.hp = 5000.0
	e.take_hit(50.0, p.global_position.x)
	ok["ふくれていると よく効く"] = 5000.0 - e.hp > 70.0
	ok["剣がとどく高さ"] = e._floor_gap() < 56.0
	print("FIEND 床からの高さ=", e._floor_gap())
	calm.call()
	e._cooldown = 0.0
	await wait(0.3)
	ok["ひとりでに あらわれる"] = e._mode == "show"
	calm.call()
	e.hp = 5.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.7)
	await shot("sg_4_dead")
	ok["たおせる"] = e.state == Enemy.State.DEAD
	_report("shadow_gulper", ok)


func throat_witch() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: ThroatWitch = load("res://scenes/enemies/boss_w2_witch.tscn").instantiate()
	get_tree().current_scene.add_child(e)
	e.global_position = p.global_position + Vector2(260, -4)
	var x0 := e.global_position.x
	e.arena_left = x0 - 250.0
	e.arena_right = x0 + 250.0
	e.start_fight()
	await wait(1.2)
	var calm := func(gap: float) -> void:
		e._cancel_move()
		e._enter(Enemy.State.CHASE)
		e._cooldown = 99.0
		e._special = 99.0
		e.move_speed = 0.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	calm.call(90.0)
	await wait(0.4)
	await shot("tw_0_idle")
	calm.call(85.0)
	p._invincible = 0.0
	e._begin(e._find_attack("claw"))
	await wait(0.31)
	ok["つめの合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.17)
	await shot("tw_1_claw")
	await wait(0.08)
	ok["つめが当たる"] = p.hp < 100.0
	print("FIEND claw=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.7)
	# 音の糸
	calm.call(140.0)
	p._invincible = 0.0
	e._start_move("strings")
	await wait(0.35)
	ok["糸の合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.7)
	await shot("tw_2_strings")
	ok["糸がはられる"] = get_tree().get_nodes_in_group("harp_strings").size() >= 5 and p.hp == 100.0
	await wait(0.3)
	await shot("tw_3_ring")
	ok["糸が当たる"] = p.hp < 100.0
	print("FIEND strings=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.8)
	calm.call(140.0)
	p._invincible = 0.0
	e._start_move("strings")
	await wait(0.5)
	p.global_position.x += 31.0
	await wait(1.1)
	ok["糸の間なら当たらない"] = p.hp == 100.0
	# 声のびん
	calm.call(140.0)
	p._invincible = 0.0
	e._start_move("jar")
	await wait(0.7)
	await shot("tw_4_jar")
	await wait(0.8)
	await shot("tw_5_ring")
	await wait(0.5)
	ok["声の輪が当たる"] = p.hp < 100.0
	print("FIEND jar=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.6)
	# もぐって波
	calm.call(100.0)
	p._invincible = 0.0
	e._start_move("dive")
	await wait(0.5)
	var h := e.hp
	e.take_hit(20.0, p.global_position.x)
	ok["もぐっている間は当たらない"] = e.hp == h
	await wait(0.5)
	await shot("tw_6_rise")
	ok["波がくる"] = get_tree().get_nodes_in_group("tide_waves").size() == 1
	await wait(1.1)
	ok["波が当たる"] = p.hp < 100.0
	print("FIEND wave=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(1.2)
	ok["また姿がある"] = e.visuals.visible and e.collision_layer == 4 and e._move == ""
	# 第2形態
	calm.call(120.0)
	e.take_hit(e.hp - e.max_hp * 0.49, p.global_position.x, 0.0)
	ok["第2形態"] = e.phase == 2
	await wait(0.4)
	await shot("tw_7_roar2")
	await wait(0.8)
	calm.call(150.0)
	e._start_move("strings")
	await wait(1.9)
	await shot("tw_8_fan")
	ok["糸が2回つづく"] = e._count == 2
	await wait(1.4)
	calm.call(150.0)
	p._invincible = 0.0
	e._start_move("chorus")
	await wait(1.8)
	await shot("tw_9_chorus")
	ok["合唱の輪"] = get_tree().get_nodes_in_group("sound_rings").size() >= 2 and p.hp < 100.0
	print("FIEND chorus=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(2.0)
	ok["合唱のあと 声がかれる"] = e._move == "spent"
	h = e.hp
	e.take_hit(20.0, p.global_position.x, 0.0)
	ok["声がかれている間は よく効く"] = is_equal_approx(h - e.hp, 28.0)
	await shot("tw_a_spent")
	calm.call(150.0)
	e._start_move("chorus")
	await wait(0.9)
	e.take_hit(120.0, p.global_position.x, 0.0)
	ok["たくさん斬ると 合唱が止まる"] = e._move == "spent"
	calm.call(120.0)
	e._on_stagger(1.0, 0.0)
	await wait(0.3)
	await shot("tw_b_stagger")
	while e.state != Enemy.State.DEAD:
		e.take_hit(99999.0, p.global_position.x)
		await wait(0.1)
	await wait(0.6)
	await shot("tw_c_death")
	ok["倒れる"] = e.state == Enemy.State.DEAD
	_report("throat_witch", ok)


func twin_serpent() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: TwinSerpent = load("res://scenes/enemies/w2_serpent.tscn").instantiate()
	e.position = p.global_position + Vector2(240, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e.max_hp = 5000.0
	e.hp = 5000.0
	e.move_speed = 0.0
	var x0 := e.global_position.x
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._wheel_wait = 99.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap * e.look
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	calm.call(80.0)
	await wait(0.4)
	await shot("ts_0_idle")
	for side: float in [1.0, -1.0]:
		calm.call(80.0 * side)
		p._invincible = 0.0
		e._cooldown = 0.0
		if side < 0.0:
			p.global_position.x = x0 + 55.0 * e.look      # 近くで うしろへ回られた（ふりむかない）
		await wait(0.33)
		var n := "前" if side > 0.0 else "うしろ"
		ok[n + "の合図"] = e._tell() > 0.0 and not e._tell_red()
		await wait(0.18)
		await shot("ts_1_bite" if side > 0.0 else "ts_2_back")
		await wait(0.1)
		ok[n + "の頭が当たる"] = p.hp < 100.0 and e.facing == -1
		print("FIEND bite=", 100.0 - p.hp)
		p._invincible = 9999.0
		e._cooldown = 99.0
		await wait(0.6)
	# 車輪
	calm.call(150.0)
	p._invincible = 0.0
	e._set_mode("curl")
	await wait(0.45)
	ok["車輪の合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.5)
	await shot("ts_3_wheel")
	e.hp = 5000.0
	e.take_hit(50.0, p.global_position.x)
	ok["車輪は斬れない"] = e.hp == 5000.0
	await wait(0.6)
	ok["車輪が当たる"] = p.hp < 100.0
	print("FIEND wheel=", 100.0 - p.hp)
	p._invincible = 9999.0
	for i in 40:
		await wait(0.1)
		if e._mode == "dizzy":
			break
	ok["目が回る"] = e._mode == "dizzy"
	await wait(0.4)
	await shot("ts_4_dizzy")
	e.hp = 5000.0
	e.take_hit(50.0, p.global_position.x)
	ok["目が回っている間は よく効く"] = 5000.0 - e.hp >= 75.0
	calm.call(150.0)
	p._invincible = 0.0
	e._set_mode("curl")
	for i in 120:
		await get_tree().physics_frame
		if e._mode == "wheel" and absf(e.global_position.x - p.global_position.x) < 78.0:
			break
	press(KEY_UP)
	await wait(0.7)
	ok["車輪は とびこえられる"] = p.hp == 100.0
	p._invincible = 9999.0
	calm.call(130.0)
	e._cooldown = 0.0
	e._wheel_wait = 0.0
	await wait(0.1)
	ok["ひとりでに転がる"] = e._mode == "curl"
	calm.call(70.0)
	e.hp = 5.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.8)
	await shot("ts_5_dead")
	ok["たおせる"] = e.state == Enemy.State.DEAD
	_report("twin_serpent", ok)


func stone_idol() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: StoneIdol = load("res://scenes/enemies/boss_w2_idol.tscn").instantiate()
	get_tree().current_scene.add_child(e)
	e.global_position = p.global_position + Vector2(260, -4)
	var x0 := e.global_position.x
	e.arena_left = x0 - 250.0
	e.arena_right = x0 + 250.0
	e.start_fight()
	await wait(1.2)
	var calm := func(gap: float) -> void:
		e._cancel_move()
		e._enter(Enemy.State.CHASE)
		e._cooldown = 99.0
		e._special = 99.0
		e.move_speed = 0.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		for g in ["idol_rocks", "frost_spikes", "tear_beams"]:
			for n in get_tree().get_nodes_in_group(g):
				n.queue_free()
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	calm.call(100.0)
	await wait(0.4)
	await shot("si_0_idle")
	var h := e.hp
	e.take_hit(100.0, p.global_position.x, 0.0)
	ok["石の体は かたい"] = is_equal_approx(h - e.hp, 55.0)
	calm.call(85.0)
	p._invincible = 0.0
	e._begin(e._find_attack("sweep"))
	await wait(0.31)
	ok["うではらいの合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.17)
	await shot("si_1_sweep")
	await wait(0.08)
	ok["うではらいが当たる"] = p.hp < 100.0
	print("FIEND sweep=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.7)
	# 怒り：近くは こぶし、はなれていると衝撃波
	calm.call(90.0)
	p._invincible = 0.0
	e._start_move("slam")
	await wait(0.4)
	ok["たたきつけの合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await shot("si_2_up")
	await wait(0.25)
	ok["こぶしが当たる"] = p.hp < 100.0
	print("FIEND slam=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.6)
	ok["大技のあと 胸の戸がひらく"] = e._move == "open"
	h = e.hp
	e.take_hit(20.0, p.global_position.x, 0.0)
	ok["ひらいた目には よく効く"] = is_equal_approx(h - e.hp, 30.0)
	await wait(0.3)
	await shot("si_3_open")
	calm.call(190.0)
	p._invincible = 0.0
	e._start_move("slam")
	await wait(0.65)
	await shot("si_4_wave")
	await wait(0.9)
	ok["衝撃波が当たる"] = p.hp < 100.0
	print("FIEND wave=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.6)
	# 悲しみ
	calm.call(150.0)
	p._invincible = 0.0
	e._start_move("tears")
	await wait(0.5)
	ok["涙の合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.42)
	await shot("si_5_tears")
	await wait(0.6)
	ok["涙が当たる"] = p.hp < 100.0
	print("FIEND tears=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.7)
	calm.call(150.0)
	p._invincible = 0.0
	e._start_move("tears")
	for i in 120:
		await get_tree().physics_frame
		var b := get_tree().get_nodes_in_group("tear_beams")
		if not b.is_empty() and absf(b[0].global_position.x + b[0].tip().x - p.global_position.x) < 48.0:
			break
	press(KEY_UP)
	await wait(0.9)
	ok["涙は とびこえられる"] = p.hp == 100.0
	# 笑い
	calm.call(120.0)
	p._invincible = 0.0
	e._start_move("laugh")
	await wait(1.15)
	await shot("si_6_laugh")
	ok["とげが当たる"] = p.hp < 100.0
	print("FIEND thorn=", 100.0 - p.hp)
	p._invincible = 9999.0
	calm.call(120.0)
	p._invincible = 0.0
	e._start_move("laugh")
	for i in 3:
		await wait(0.6 if i == 0 else 0.62)
		p.global_position.x -= 34.0
	await wait(0.9)
	ok["とげは 歩いてよけられる"] = p.hp == 100.0
	p._invincible = 9999.0
	# 第2形態
	calm.call(120.0)
	e._start_move("open")
	e.take_hit((e.hp - e.max_hp * 0.49) / 1.5, p.global_position.x, 0.0)
	ok["第2形態"] = e.phase == 2
	await wait(0.5)
	await shot("si_7_roar2")
	await wait(0.8)
	calm.call(120.0)
	h = e.hp
	e.take_hit(20.0, p.global_position.x, 0.0)
	ok["石がわれたら ふつうに効く"] = is_equal_approx(h - e.hp, 20.0)
	calm.call(170.0)
	p._invincible = 0.0
	e._start_move("rush")
	await wait(0.5)
	ok["突進の合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.4)
	await shot("si_8_rush")
	await wait(0.5)
	ok["突進が当たる"] = p.hp < 100.0
	print("FIEND rush=", 100.0 - p.hp)
	p._invincible = 9999.0
	for i in 30:
		await wait(0.1)
		if e._move == "open":
			break
	ok["ぶつかると よろけて石が落ちる"] = e._move == "open" and get_tree().get_nodes_in_group("idol_rocks").size() == 4
	await wait(0.65)
	await shot("si_9_rocks")
	calm.call(150.0)
	e._start_move("tears")
	await wait(1.9)
	ok["涙が もどってくる"] = get_tree().get_nodes_in_group("tear_beams").size() == 1
	await shot("si_a_back")
	calm.call(60.0)
	e.hp = 5.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.75)
	await shot("si_b_dead")
	ok["たおせる"] = e.state == Enemy.State.DEAD
	_report("stone_idol", ok)


func whale_golem() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: WhaleGolem = load("res://scenes/enemies/w2_golem.tscn").instantiate()
	e.position = p.global_position + Vector2(260, -4)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e.max_hp = 5000.0
	e.hp = 5000.0
	e.move_speed = 0.0
	var x0 := e.global_position.x
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._special = 99.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap * e.look
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	calm.call(150.0)
	await wait(0.4)
	await shot("wg_0_idle")
	calm.call(100.0)
	p._invincible = 0.0
	e._cooldown = 0.0
	await wait(0.4)
	ok["たたきつけの合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.2)
	await shot("wg_1_slam")
	await wait(0.1)
	ok["たたきつけが当たる"] = p.hp < 100.0
	print("FIEND slam=", 100.0 - p.hp)
	p._invincible = 9999.0
	e._cooldown = 99.0
	await wait(0.7)
	calm.call(170.0)
	p._invincible = 0.0
	e._set_mode("cast")
	await wait(0.35)
	ok["のびる頭の合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.2)
	await shot("wg_2_cast")
	await wait(0.1)
	ok["のびる頭が当たる"] = p.hp < 100.0
	print("FIEND cast=", 100.0 - p.hp)
	p._invincible = 9999.0
	calm.call(240.0)
	e._set_mode("cast")
	await wait(1.1)
	ok["外すと ささる"] = e._mode == "stuck"
	await shot("wg_3_stuck")
	e.hp = 5000.0
	e.take_hit(50.0, p.global_position.x)
	ok["ささっている間は よく効く"] = is_equal_approx(5000.0 - e.hp, 80.0)
	calm.call(150.0)
	p._invincible = 0.0
	e._set_mode("ribs")
	await wait(1.0)
	await shot("wg_4_ribs")
	await wait(0.5)
	ok["あばら骨が当たる"] = p.hp < 100.0
	print("FIEND ribs=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(1.0)
	calm.call(150.0)
	e._cooldown = 0.0
	e._special = 0.0
	await wait(0.1)
	ok["ひとりでに使う"] = e._mode in ["cast", "ribs"]
	calm.call(100.0)
	e.hp = 5.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.8)
	await shot("wg_5_dead")
	ok["たおせる"] = e.state == Enemy.State.DEAD
	_report("whale_golem", ok)


func drowned_lamp() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: DrownedLamp = load("res://scenes/enemies/w2_wisp.tscn").instantiate()
	e.position = p.global_position + Vector2(200, -60)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e.max_hp = 5000.0
	e.hp = 5000.0
	e.move_speed = 0.0
	var at := e.global_position
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._bold = 0.0
		e.global_position = at
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = at.x - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	calm.call(110.0)
	await wait(0.4)
	await shot("dl_0_idle")
	calm.call(110.0)
	p._invincible = 0.0
	e._set_mode("spit")
	await wait(0.35)
	await shot("dl_1_spit")
	ok["火のしずくの合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.95)
	await shot("dl_2_fire")
	ok["火のしずくが当たる"] = p.hp < 100.0
	print("FIEND spit=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(1.6)
	calm.call(110.0)
	p._invincible = 0.0
	e._set_mode("gather")
	await wait(0.5)
	ok["突きぬけの合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.32)
	await shot("dl_3_dash")
	await wait(0.4)
	ok["突きぬけが当たる"] = p.hp < 100.0
	print("FIEND dash=", 100.0 - p.hp)
	p._invincible = 9999.0
	ok["そのあと 灯が消える"] = e._mode == "dim"
	await shot("dl_4_dim")
	calm.call(80.0)
	e.hp = 5000.0
	e._set_mode("spit")
	e.take_hit(50.0, p.global_position.x)
	ok["剣では傷つかないが 火が消える"] = e.hp == 5000.0 and e._mode == "dim"
	Game.magic_hit = true
	e.take_hit(50.0, p.global_position.x)
	ok["消えている間は 魔法がよく効く"] = is_equal_approx(5000.0 - e.hp, 80.0)
	Game.magic_hit = false
	await wait(1.7)
	ok["また灯がともる"] = e._mode == ""
	calm.call(110.0)
	e._cooldown = 0.0
	await wait(0.1)
	ok["ひとりでに攻める"] = e._mode != ""
	calm.call(80.0)
	e.hp = 5.0
	Game.magic_hit = true
	e.take_hit(50.0, p.global_position.x)
	Game.magic_hit = false
	await wait(0.5)
	await shot("dl_5_dead")
	ok["たおせる"] = e.state == Enemy.State.DEAD
	_report("drowned_lamp", ok)


func abyss_angler() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: AbyssAngler = load("res://scenes/enemies/boss_w2_lantern.tscn").instantiate()
	get_tree().current_scene.add_child(e)
	e.global_position = p.global_position + Vector2(270, -4)
	var x0 := e.global_position.x
	e.arena_left = x0 - 330.0
	e.arena_right = x0 + 250.0
	e.start_fight()
	await wait(1.2)
	var calm := func(gap: float) -> void:
		e._cancel_move()
		e._enter(Enemy.State.CHASE)
		e._cooldown = 99.0
		e._special = 99.0
		e._dark_wait = 99.0
		e.move_speed = 0.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		for n in get_tree().get_nodes_in_group("lost_souls"):
			n.queue_free()
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	calm.call(150.0)
	await wait(0.4)
	await shot("aa_0_idle")
	calm.call(110.0)
	p._invincible = 0.0
	e._begin(e._find_attack("bite"))
	await wait(0.34)
	ok["かみつきの合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.17)
	await shot("aa_1_bite")
	await wait(0.08)
	ok["かみつきが当たる"] = p.hp < 100.0
	print("FIEND bite=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.7)
	# いのり
	calm.call(180.0)
	p._invincible = 0.0
	e._start_move("lure")
	await wait(1.3)
	await shot("aa_2_lure")
	ok["体が引きよせられる"] = x0 - p.global_position.x < 160.0
	await wait(0.6)
	ok["のみこみの合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.35)
	ok["のみこみが当たる"] = p.hp < 100.0
	print("FIEND swallow=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.6)
	ok["そのあと 灯が落ちる"] = e._move == "open"
	var h := e.hp
	e.take_hit(20.0, p.global_position.x, 0.0)
	ok["攻めどきは よく効く"] = is_equal_approx(h - e.hp, 29.0)
	await shot("aa_3_open")
	# とびこみ
	calm.call(170.0)
	p._invincible = 0.0
	e._start_move("leap")
	await wait(1.0)
	await shot("aa_4_leap")
	await wait(0.55)
	await shot("aa_5_flop")
	ok["とびこみが当たる"] = p.hp < 100.0
	print("FIEND flop=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.6)
	# のみこんだ灯
	calm.call(200.0)
	e._start_move("spit")
	await wait(0.8)
	var souls := get_tree().get_nodes_in_group("lost_souls")
	ok["人の灯が3つ"] = souls.size() == 3
	await shot("aa_6_souls")
	souls[0].take_hit(10.0, p.global_position.x)
	await wait(0.5)
	ok["灯は斬れば消える"] = get_tree().get_nodes_in_group("lost_souls").size() == 2
	p._invincible = 0.0
	await wait(2.6)
	ok["灯が当たる"] = p.hp < 100.0
	print("FIEND soul=", 100.0 - p.hp)
	p._invincible = 9999.0
	# 第2形態
	calm.call(150.0)
	e.take_hit(e.hp - e.max_hp * 0.49, p.global_position.x, 0.0)
	ok["第2形態"] = e.phase == 2
	await wait(0.5)
	await shot("aa_7_roar2")
	await wait(0.8)
	for k in 3:
		calm.call(150.0)
		await wait(0.3)
		p._invincible = 0.0
		e._start_move("dark")
		await wait(0.7)
		e._dark.real = k
		h = e.hp
		e.take_hit(20.0, p.global_position.x)
		var hidden := e.hp == h and not e.visuals.visible
		await wait(0.6)
		if k == 0:
			await shot("aa_8_dark")
			ok["やみの間は姿がない"] = hidden
		await wait(0.65)
		if k == 1:
			await shot("aa_9_rush")
		await wait(0.6)
		ok["やみから %d の灯が当たる" % k] = p.hp < 100.0
		print("FIEND dark", k, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(1.0)
		ok["姿がもどる %d" % k] = e.visuals.visible and e.collision_layer == 4 and e._move == "open" and get_tree().get_nodes_in_group("abyss_dark").is_empty()
	calm.call(130.0)
	e.hp = 5.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.6)
	await shot("aa_a_dead")
	ok["たおせる"] = e.state == Enemy.State.DEAD
	_report("abyss_angler", ok)


func drowned_king() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: DrownedKing = load("res://scenes/enemies/boss_w2_king.tscn").instantiate()
	get_tree().current_scene.add_child(e)
	e.global_position = p.global_position + Vector2(270, -4)
	var x0 := e.global_position.x
	e.arena_left = x0 - 330.0
	e.arena_right = x0 + 250.0
	e.start_fight()
	await wait(1.2)
	var calm := func(gap: float) -> void:
		e._cancel_move()
		e._enter(Enemy.State.CHASE)
		e._cooldown = 99.0
		e._special = 99.0
		e.move_speed = 0.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		for g in ["tide_waves", "sound_rings", "lava_pillars"]:
			for n in get_tree().get_nodes_in_group(g):
				n.queue_free()
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	calm.call(150.0)
	await wait(0.4)
	await shot("dk_0_idle")
	for a: String in ["cut", "up"]:
		calm.call(110.0)
		p._invincible = 0.0
		e._begin(e._find_attack(a))
		await wait(e._find_attack(a).hit_from - 0.08)
		ok[a + "の合図は黄"] = e._tell() > 0.0 and not e._tell_red()
		await wait(0.17)
		await shot("dk_1_cut" if a == "cut" else "dk_2_up")
		await wait(0.08)
		ok[a + "が当たる"] = p.hp < 100.0
		print("FIEND ", a, "=", 100.0 - p.hp)
		p._invincible = 9999.0
		await wait(0.2)
	# 王のかまえ
	calm.call(100.0)
	p._invincible = 0.0
	e._start_move("guard")
	await wait(0.4)
	await shot("dk_3_guard")
	var h := e.hp
	e.take_hit(30.0, p.global_position.x)
	ok["かまえを斬ると はじき返す"] = e.hp == h and e._move == "rip"
	await wait(0.05)
	ok["反撃は赤"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.25)
	await shot("dk_4_rip")
	await wait(0.1)
	ok["反撃が当たる"] = p.hp < 100.0
	print("FIEND rip=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.6)
	calm.call(100.0)
	e._start_move("guard")
	await wait(1.9)
	ok["待つと つかれる"] = e._move == "open"
	await shot("dk_5_open")
	h = e.hp
	e.take_hit(20.0, p.global_position.x, 0.0)
	ok["攻めどきは よく効く"] = is_equal_approx(h - e.hp, 29.0)
	calm.call(100.0)
	e._start_move("guard")
	await wait(0.3)
	h = e.hp
	Game.magic_hit = true
	e.take_hit(20.0, p.global_position.x)
	Game.magic_hit = false
	ok["魔法で かまえがくずれる"] = e.hp < h and e._move == "open"
	calm.call(100.0)
	e._start_move("guard")
	await wait(0.1)
	h = e.hp
	e.take_hit(20.0, x0 + 40.0, 0.0)
	ok["うしろからは斬れる"] = e.hp < h
	# 潮の剣
	calm.call(150.0)
	p._invincible = 0.0
	e._start_move("stab")
	await wait(0.6)
	await shot("dk_6_wave")
	ok["波が左右に"] = get_tree().get_nodes_in_group("tide_waves").size() == 2
	await wait(0.9)
	ok["波が当たる"] = p.hp < 100.0
	print("FIEND wave=", 100.0 - p.hp)
	p._invincible = 9999.0
	# 町の鐘
	calm.call(150.0)
	p._invincible = 0.0
	e._start_move("toll")
	await wait(1.4)
	await shot("dk_7_toll")
	await wait(0.6)
	ok["鐘の輪が当たる"] = p.hp < 100.0
	print("FIEND toll=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.7)
	ok["鐘のあと つかれる"] = e._move == "open"
	# 第2形態
	calm.call(150.0)
	e.take_hit(e.hp - e.max_hp * 0.49, p.global_position.x, 0.0)
	ok["第2形態"] = e.phase == 2
	await wait(0.5)
	await shot("dk_8_roar2")
	await wait(0.8)
	calm.call(150.0)
	p._invincible = 0.0
	e._start_move("geyser")
	await wait(1.15)
	await shot("dk_9_geyser")
	ok["水ばしらが当たる"] = p.hp < 100.0
	print("FIEND geyser=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(2.0)
	calm.call(150.0)
	p._invincible = 0.0
	e._start_move("swirl")
	await wait(1.6)
	await shot("dk_a_swirl")
	ok["うずに引きよせられる"] = x0 - p.global_position.x < 60.0
	await wait(0.7)
	ok["うずがはじける"] = p.hp < 100.0
	print("FIEND swirl=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.4)
	ok["うずのあと つかれる"] = e._move == "open"
	calm.call(130.0)
	e.hp = 5.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.75)
	await shot("dk_b_dead")
	ok["たおせる"] = e.state == Enemy.State.DEAD
	_report("drowned_king", ok)


## 第3ワールド・ステージ1の敵のテストで使う：開発者の部屋に1体出して、[主人公, 敵] を返す
func _w3_spawn(who: String, gap: float, up := 4.0) -> Array:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var e: Enemy = load("res://scenes/enemies/%s.tscn" % who).instantiate()
	e.position = p.global_position + Vector2(gap, -up)
	get_tree().current_scene.add_child(e)
	e.leash = 3000.0
	e.max_hp = 5000.0
	e.hp = 5000.0
	await get_tree().physics_frame
	return [p, e]


func brood_toad() -> void:
	var a: Array = await _w3_spawn("w3_toad", 240.0)
	var p: Player = a[0]
	var e: BroodToad = a[1]
	var ok := {}
	var x0 := e.global_position.x
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap * e.look
		p.velocity = Vector2.ZERO
		p.hp = 100.0
		p._invincible = 0.0
	calm.call(140.0)
	e.move_speed = 0.0
	p._set_facing(1)
	await wait(0.3)
	await shot("bt_0_idle")
	e._cooldown = 0.0
	await wait(0.25)
	ok["舌の合図は赤"] = e._mode == "tongue" and e._tell() > 0.0 and e._tell_red()
	await wait(0.25)
	await shot("bt_1_tongue")
	ok["舌でつかまる"] = e._mode == "reel"
	await wait(0.35)
	await shot("bt_2_reel")
	var g0 := e.global_position.x - p.global_position.x
	ok["引きよせられる"] = g0 < 120.0
	await wait(0.8)
	ok["かみつかれる"] = p.hp < 85.0
	print("FIEND toad 舌＋かみつき=", 100.0 - p.hp)
	calm.call(120.0)
	await wait(0.3)
	e._set_mode("tongue")
	for i in 60:
		await get_tree().physics_frame
		if e._mode == "reel":
			break
	await wait(0.4)
	e._part.take_hit(20.0, p.global_position.x)
	ok["舌を斬ると はなす"] = e.state == Enemy.State.HURT and Enemy.holder == null
	await wait(0.7)
	calm.call(140.0)
	e._set_mode("tongue")
	await wait(0.22)
	await tap("roll", 0.05)
	await wait(0.4)
	ok["舌はローリングでよけられる"] = p.hp == 100.0
	await wait(0.4)
	calm.call(60.0)
	await wait(0.2)
	e._set_mode("crouch")
	await wait(0.3)
	ok["のしかかりの合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await shot("bt_3_crouch")
	await wait(0.4)
	await shot("bt_4_leap")
	await wait(0.6)
	await shot("bt_5_land")
	ok["のしかかりが当たる"] = p.hp < 100.0
	print("FIEND toad のしかかり=", 100.0 - p.hp)
	calm.call(150.0)
	p._invincible = 9999.0
	e.hp = 2000.0
	e._cooldown = 0.0
	await wait(1.0)
	await shot("bt_6_hatch")
	var kids := get_tree().get_nodes_in_group("swamp_brood")
	ok["子ガエルが出る"] = kids.size() == 3
	e._calm(99.0)
	if kids.size() > 0:
		ok["子ガエルは斬れる"] = kids[0].take_hit(5.0, 0.0)
	p._invincible = 0.0
	p.hp = 100.0
	await wait(2.5)
	await shot("bt_7_kids")
	ok["子ガエルが当たる"] = p.hp < 100.0
	p._invincible = 9999.0
	e.hp = 1.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.9)
	await shot("bt_8_death")
	ok["たおれる"] = e.state == Enemy.State.DEAD
	_report("brood_toad", ok)


func arm_serpent() -> void:
	var a: Array = await _w3_spawn("w3_snake", 200.0)
	var p: Player = a[0]
	var e: ArmSerpent = a[1]
	var ok := {}
	await wait(0.5)
	await shot("as_0_bait")
	ok["手のふりで待つ"] = e._mode == "bait"
	e.take_hit(50.0, p.global_position.x)
	ok["ふりの手を斬ると よく効く"] = 5000.0 - e.hp >= 89.0 and e.state == Enemy.State.HURT
	await wait(0.9)
	e._set_mode("bait")
	p.global_position.x = e.global_position.x - 40.0 * e.look
	p._invincible = 0.0
	p.hp = 100.0
	await wait(0.3)
	ok["近づくと 赤い合図"] = e._mode == "warn" and e._tell() > 0.0 and e._tell_red()
	p.global_position.x = e.global_position.x - 10.0 * e.look
	await wait(0.35)
	await shot("as_1_erupt")
	await wait(0.2)
	ok["つき出しが当たる"] = p.hp < 100.0
	print("FIEND snake つき出し=", 100.0 - p.hp)
	await wait(0.6)
	await shot("as_2_flop")
	var h := e.hp
	e.take_hit(50.0, p.global_position.x)
	ok["たおれている間は よく効く"] = e._mode == "flop" and h - e.hp >= 69.0
	e._calm(99.0)
	e._dive_wait = 99.0
	e.move_speed = 0.0
	e._set_facing(-1)
	p.global_position.x = e.global_position.x - 110.0 * e.look
	p.velocity = Vector2.ZERO
	p._invincible = 0.0
	p.hp = 100.0
	await wait(0.3)
	await shot("as_3_idle")
	e._cooldown = 0.0
	await wait(0.32)
	ok["つかみかかりの合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.17)
	await shot("as_4_strike")
	await wait(0.2)
	ok["つかみかかりが当たる"] = p.hp < 100.0
	print("FIEND snake つかみ=", 100.0 - p.hp)
	e._calm(99.0)
	p.global_position.x = e.global_position.x - 170.0 * e.look
	p._invincible = 0.0
	p.hp = 100.0
	e._set_mode("dive")
	await wait(0.8)
	await shot("as_5_under")
	h = e.hp
	e.take_hit(50.0, p.global_position.x)
	ok["もぐっている間は斬れない"] = e.hp == h
	for i in 200:
		await get_tree().physics_frame
		if e._mode == "warn" and e._t > 0.25:
			break
	await press(KEY_LEFT, 0.55)
	ok["横へ走れば よけられる"] = p.hp == 100.0 and e._mode in ["erupt", "flop"]
	p._invincible = 9999.0
	e.hp = 1.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.7)
	await shot("as_6_death")
	ok["たおれる"] = e.state == Enemy.State.DEAD
	_report("arm_serpent", ok)


func spore_soldier() -> void:
	var a: Array = await _w3_spawn("w3_shroom", 90.0)
	var p: Player = a[0]
	var e: SporeSoldier = a[1]
	var ok := {}
	e._puff_wait = 99.0
	e._cooldown = 99.0
	e.move_speed = 0.0
	await wait(0.4)
	await shot("sp_0_idle")
	p.global_position.x = e.global_position.x - 55.0 * e.look
	p._invincible = 0.0
	p.hp = 100.0
	e._cooldown = 0.0
	await wait(0.35)
	ok["こん棒の合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.2)
	await shot("sp_1_club")
	ok["こん棒が当たる"] = p.hp < 100.0
	print("FIEND shroom こん棒=", 100.0 - p.hp)
	await wait(0.7)
	p.global_position.x = e.global_position.x - 60.0 * e.look
	p.velocity = Vector2.ZERO
	p._invincible = 0.0
	p.hp = 100.0
	e._cooldown = 0.0
	e._puff_wait = 0.0
	await wait(0.5)
	e._cooldown = 99.0
	await shot("sp_2_puff")
	await wait(0.9)
	await shot("sp_3_cloud")
	await wait(1.0)
	ok["胞子の雲で けずられる"] = p.hp < 100.0
	print("FIEND shroom 雲（2.4秒 立ちっぱなし）=", 100.0 - p.hp)
	await wait(2.0)
	p.global_position.x = e.global_position.x - 120.0 * e.look
	p._invincible = 0.0
	p.hp = 100.0
	e.hp = 1.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.5)
	await shot("sp_4_cap")
	var caps := get_tree().get_nodes_in_group("spore_caps")
	ok["頭のきのこが走りだす"] = caps.size() == 1 and e.state == Enemy.State.DEAD
	await wait(1.4)
	await shot("sp_5_boom")
	await wait(1.4)
	ok["きのこが はじけて当たる"] = p.hp < 100.0 and get_tree().get_nodes_in_group("spore_caps").is_empty()
	print("FIEND shroom きのこ=", 100.0 - p.hp)
	var c := SporeCap.make(get_tree().current_scene, p.global_position + Vector2(100, -20), 20.0)
	p.hp = 100.0
	await wait(0.5)
	ok["走るきのこは斬れる"] = c.take_hit(5.0, 0.0)
	await wait(1.0)
	ok["斬れば はじけない"] = p.hp == 100.0
	_report("spore_soldier", ok)


func skull_wasp() -> void:
	var a: Array = await _w3_spawn("w3_wasp", 80.0, 98.0)
	var p: Player = a[0]
	var e: SkullWasp = a[1]
	var ok := {}
	e._spit_wait = 99.0
	e._cooldown = 99.0
	e._enter(Enemy.State.CHASE)
	await wait(0.6)
	await shot("sw_0_fly")
	p._invincible = 0.0
	p.hp = 100.0
	SkullWasp._turn = -1000
	e._cooldown = 0.0
	for i in 200:
		await get_tree().physics_frame
		if e._mode == "aim" and e._t > 0.4:
			break
	await shot("sw_1_aim")
	ok["ねらいの合図は黄"] = e._mode == "aim" and e._tell() > 0.0 and not e._tell_red()
	await wait(0.6)
	ok["針が当たる"] = p.hp < 100.0
	print("FIEND wasp 針=", 100.0 - p.hp)
	await wait(1.2)
	p._invincible = 9999.0
	e._cooldown = 0.0
	for i in 400:
		await get_tree().physics_frame
		if e._mode == "stab":
			await shot("sw_2_stab")
		if e._mode == "stuck" and e._t > 0.3:
			break
	await shot("sw_3_stuck")
	ok["外すと ささる"] = e._mode == "stuck"
	var h := e.hp
	p.global_position.x = e.global_position.x - 18.0
	p._set_facing(1)
	await tap("attack", 0.05)
	await wait(0.35)
	ok["ささった はちに 剣がとどく"] = e.hp < h
	await wait(1.8)
	e._cooldown = 0.0
	e._spit_wait = 0.0
	for i in 300:
		await get_tree().physics_frame
		if e._mode == "spit" and e._t > 0.35:
			break
	await wait(0.2)
	await shot("sw_4_spit")
	ok["幼虫をはき出す"] = get_tree().get_nodes_in_group("swamp_brood").size() == 2
	e._cooldown = 99.0
	p._invincible = 0.0
	p.hp = 100.0
	await wait(3.0)
	await shot("sw_5_larva")
	ok["幼虫が当たる"] = p.hp < 100.0
	p._invincible = 9999.0
	e.hp = 1.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.7)
	await shot("sw_6_death")
	ok["たおれる"] = e.state == Enemy.State.DEAD
	_report("skull_wasp", ok)


func swamp_lord() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: SwampLord = load("res://scenes/enemies/boss_w3_toad.tscn").instantiate()
	get_tree().current_scene.add_child(e)
	e.global_position = p.global_position + Vector2(270, -4)
	var x0 := e.global_position.x
	e.arena_left = x0 - 330.0
	e.arena_right = x0 + 250.0
	e.start_fight()
	await wait(1.2)
	var calm := func(gap: float) -> void:
		e._cancel_move()
		e._enter(Enemy.State.CHASE)
		e.sprite.play("idle")
		e._cooldown = 99.0
		e._special = 99.0
		e._sink_wait = 99.0
		e.move_speed = 0.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		for g in ["swamp_brood", "fire_patches"]:
			for n in get_tree().get_nodes_in_group(g):
				n.queue_free()
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	calm.call(150.0)
	await wait(0.4)
	await shot("sl_0_idle")
	calm.call(115.0)
	p._invincible = 0.0
	e._begin(e._find_attack("claw"))
	await wait(0.34)
	ok["前足の合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.17)
	await shot("sl_1_claw")
	await wait(0.1)
	ok["前足が当たる"] = p.hp < 100.0
	print("FIEND claw=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.7)
	calm.call(138.0)
	p._invincible = 0.0
	e._start_move("lash")
	await wait(0.3)
	ok["舌の女の合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.2)
	await shot("sl_2_lash")
	ok["舌の女が当たる"] = p.hp < 100.0
	print("FIEND lash=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.7)
	ok["そのあと 床にのびる"] = e._move == "open" and e._part.on
	await shot("sl_3_open")
	var h := e.hp
	e._part.take_hit(20.0, p.global_position.x, 0.0)
	ok["のびた女の人を斬れる"] = is_equal_approx(h - e.hp, 28.0)
	calm.call(170.0)
	p._invincible = 0.0
	e._start_move("hop")
	await wait(0.95)
	await shot("sl_4_leap")
	await wait(0.6)
	await shot("sl_5_land")
	ok["とびのりが当たる"] = p.hp < 100.0
	print("FIEND hop=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.8)
	calm.call(180.0)
	p._invincible = 0.0
	e._start_move("rain")
	await wait(0.8)
	await shot("sl_6_rain")
	await wait(1.2)
	await shot("sl_7_poison")
	ok["毒の雨が当たる"] = p.hp < 100.0
	print("FIEND rain（2秒 立ちっぱなし）=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.5)
	calm.call(190.0)
	p._invincible = 0.0
	e._start_move("inhale")
	await wait(0.45)
	ok["すいこみの合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.7)
	await shot("sl_8_inhale")
	ok["引きよせられる"] = x0 - p.global_position.x < 170.0
	await wait(1.0)
	ok["のみこみが当たる"] = p.hp < 100.0
	print("FIEND swallow=", 100.0 - p.hp)
	await wait(0.8)
	calm.call(200.0)
	p._invincible = 0.0
	e._start_move("inhale")
	await wait(0.3)
	await press(KEY_LEFT, 2.1)
	ok["走ってにげれば しのげて、むせる"] = p.hp == 100.0 and e._move == "open"
	calm.call(180.0)
	p._invincible = 0.0
	e._start_move("croak")
	await wait(0.75)
	await shot("sl_9_croak")
	await wait(0.6)
	ok["なき声が当たる"] = p.hp < 100.0
	print("FIEND croak=", 100.0 - p.hp)
	p._invincible = 9999.0
	calm.call(150.0)
	e.take_hit(e.hp - e.max_hp * 0.49, p.global_position.x, 0.0)
	ok["第2形態"] = e.phase == 2
	await wait(0.4)
	await shot("sl_a_roar2")
	ok["家から子ガエル"] = get_tree().get_nodes_in_group("swamp_brood").size() == 3
	await wait(0.8)
	calm.call(150.0)
	await wait(0.4)
	await shot("sl_b_idle2")
	calm.call(200.0)
	p._invincible = 0.0
	e._start_move("sink")
	await wait(1.0)
	await shot("sl_c_sink")
	h = e.hp
	e.take_hit(20.0, p.global_position.x)
	ok["もぐっている間は斬れない"] = e.hp == h
	for i in 200:
		await get_tree().physics_frame
		if e._count == 2 and e._t > 0.3:
			break
	ok["とび出しの合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.4)
	await shot("sl_d_rise")
	ok["とび出しが当たる"] = p.hp < 100.0
	print("FIEND rise=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(1.2)
	ok["もとにもどる"] = e._move == "open" and e.collision_layer == 4
	calm.call(130.0)
	e.hp = 5.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.6)
	await shot("sl_e_dead")
	ok["たおせる"] = e.state == Enemy.State.DEAD
	_report("swamp_lord", ok)


func coffin_beetle() -> void:
	var a: Array = await _w3_spawn("w3_beetle", 150.0)
	var p: Player = a[0]
	var e: CoffinBeetle = a[1]
	var ok := {}
	var x0 := e.global_position.x
	e.move_speed = 0.0
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._rush_wait = 99.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap * e.look
		p.velocity = Vector2.ZERO
		p.hp = 100.0
		p._invincible = 0.0
	calm.call(80.0)
	await wait(0.4)
	await shot("cb_0_idle")
	var h := e.hp
	e.take_hit(50.0, p.global_position.x)
	ok["正面の弱い攻撃は はじく"] = h - e.hp < 11.0
	calm.call(80.0)
	e._cooldown = 0.0
	await wait(0.36)
	ok["角の合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.2)
	await shot("cb_1_toss")
	ok["角が当たる"] = p.hp < 100.0
	print("FIEND beetle 角=", 100.0 - p.hp)
	await wait(0.7)
	calm.call(-60.0)
	e._cooldown = 0.0
	await wait(0.33)
	ok["うしろの合図は黄"] = e._mode == "back" and e._tell() > 0.0 and not e._tell_red()
	await wait(0.25)
	await shot("cb_2_back")
	ok["死人の手が当たる"] = p.hp < 100.0
	print("FIEND beetle 死人=", 100.0 - p.hp)
	await wait(0.7)
	calm.call(150.0)
	e._set_mode("scrape")
	await wait(0.5)
	ok["つっこむ合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.55)
	await shot("cb_3_rush")
	await wait(0.2)
	ok["つっこみが当たる"] = p.hp < 100.0
	print("FIEND beetle つっこみ=", 100.0 - p.hp)
	await wait(1.2)
	calm.call(80.0)
	e._set_mode("scrape")
	await wait(0.3)
	e.take_hit(50.0, p.global_position.x, 3.0)
	ok["重い攻撃で ひっくり返る"] = e._mode == "flip"
	await wait(0.5)
	await shot("cb_4_flip")
	h = e.hp
	e.take_hit(50.0, p.global_position.x)
	ok["ひっくり返ると よく効く"] = h - e.hp >= 79.0
	await wait(2.2)
	# かべ
	calm.call(80.0)
	p._invincible = 9999.0
	var wall := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	cs.shape = RectangleShape2D.new()
	cs.shape.size = Vector2(20, 120)
	wall.add_child(cs)
	get_tree().current_scene.add_child(wall)
	wall.global_position = Vector2(x0 - 170.0 * e.look, e.global_position.y - 50.0)
	e._set_mode("scrape")
	await wait(1.6)
	ok["かべに当たると ひっくり返る"] = e._mode == "flip"
	wall.queue_free()
	e.hp = 1.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.8)
	await shot("cb_5_death")
	ok["たおれる"] = e.state == Enemy.State.DEAD
	_report("coffin_beetle", ok)


func bramble_warden() -> void:
	var a: Array = await _w3_spawn("w3_thorn", 150.0)
	var p: Player = a[0]
	var e: BrambleWarden = a[1]
	var ok := {}
	var x0 := e.global_position.x
	e.move_speed = 0.0
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._root_wait = 99.0
		e._close_wait = 99.0
		e.global_position.x = x0
		e._set_facing(-1)
		p.global_position.x = x0 - gap * e.look
		p.velocity = Vector2.ZERO
		p.hp = 100.0
		p._invincible = 0.0
	calm.call(120.0)
	await wait(0.4)
	await shot("bw_0_idle")
	e._cooldown = 0.0
	await wait(0.36)
	ok["むちの合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.15)
	await shot("bw_1_whip")
	await wait(0.1)
	ok["むちが当たる"] = p.hp < 100.0
	print("FIEND thorn むち=", 100.0 - p.hp)
	await wait(0.7)
	calm.call(120.0)
	e._set_mode("root")
	await wait(1.05)
	await shot("bw_2_root")
	ok["とげが当たる"] = p.hp < 100.0
	print("FIEND thorn とげ=", 100.0 - p.hp)
	await wait(1.0)
	calm.call(50.0)
	e._cooldown = 0.0
	e._close_wait = 0.0
	await wait(0.5)
	e._cooldown = 99.0
	await shot("bw_3_close")
	ok["近づくと とじこもる"] = e._mode == "close"
	var h := e.hp
	e.take_hit(50.0, p.global_position.x)
	await wait(0.15)
	await shot("bw_4_burst")
	await wait(0.1)
	ok["斬ると はじける"] = e.hp == h and p.hp < 100.0
	print("FIEND thorn はじける=", 100.0 - p.hp)
	await wait(0.8)
	calm.call(50.0)
	e._set_mode("close")
	await wait(1.6)
	h = e.hp
	e.take_hit(50.0, p.global_position.x)
	ok["待てば しおれて、よく効く"] = e._mode == "wilt" and h - e.hp >= 69.0 and p.hp == 100.0
	await shot("bw_5_wilt")
	e.hp = 1.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.8)
	await shot("bw_6_death")
	ok["たおれる"] = e.state == Enemy.State.DEAD
	_report("bramble_warden", ok)


func weeping_moth() -> void:
	var a: Array = await _w3_spawn("w3_moth", 80.0, 104.0)
	var p: Player = a[0]
	var e: WeepingMoth = a[1]
	var ok := {}
	e._enter(Enemy.State.CHASE)
	e._cooldown = 99.0
	await wait(0.6)
	await shot("wm_0_fly")
	p._invincible = 0.0
	p._set_facing(1)
	e._cooldown = 0.0
	e._last = ""
	await wait(1.2)
	await shot("wm_1_shed")
	ok["りんぷんをまく"] = e._mode == "shed" and e._drops >= 3
	await wait(1.4)
	await shot("wm_2_rest")
	ok["りんぷんが当たる"] = p.hp < 100.0
	print("FIEND moth りんぷん=", 100.0 - p.hp)
	ok["つかれて おりてくる"] = e._mode == "rest" and p.global_position.y - e.global_position.y < 72.0
	p.global_position.x = e.global_position.x - 18.0
	p._set_facing(1)
	var h := e.hp
	await wait(0.25)
	await tap("attack", 0.05)
	await wait(0.35)
	ok["おりた蛾に 剣がとどく"] = e.hp < h
	await wait(3.0)
	for turn in 2:
		e._calm(99.0)
		e.global_position = p.global_position + Vector2(80, -96)
		e.velocity = Vector2.ZERO
		await wait(0.1)
		p._invincible = 0.0
		p.hp = 100.0
		p._set_facing(1 if turn == 0 else -1)
		e._set_mode("stare")
		await wait(0.8)
		if turn == 0:
			ok["目の合図は赤"] = e._tell() > 0.0 and e._tell_red()
			await shot("wm_3_stare")
		await wait(0.4)
		if turn == 0:
			ok["見ていると やられる"] = p.hp < 100.0
			print("FIEND moth 目=", 100.0 - p.hp)
		else:
			ok["背を向ければ平気"] = p.hp == 100.0
		await wait(0.6)
	p._invincible = 9999.0
	e.hp = 1.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.6)
	await shot("wm_4_death")
	ok["たおれる"] = e.state == Enemy.State.DEAD
	_report("weeping_moth", ok)


func root_worm() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: RootWorm = load("res://scenes/enemies/boss_w3_worm.tscn").instantiate()
	get_tree().current_scene.add_child(e)
	e.global_position = p.global_position + Vector2(150, -4)
	var x0 := e.global_position.x
	e.arena_left = x0 - 330.0
	e.arena_right = x0 + 320.0
	await wait(0.8)
	await shot("rw_0_wait")
	e.start_fight()
	await wait(0.5)
	await shot("rw_1_roar")
	await wait(1.0)
	var calm := func(gap: float) -> void:
		e._move = ""
		e._wait = 99.0
		e.body.hide_body()
		if e.twin != null:
			e.twin.hide_body()
		e._enter(Enemy.State.CHASE)
		for n in get_tree().get_nodes_in_group("swamp_brood"):
			n.queue_free()
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
	calm.call(0.0)
	await wait(0.3)
	var h := e.hp
	ok["土の中にいる間は 頭がない"] = e.collision_layer == 0
	p._invincible = 0.0
	e._start_move("arc")
	await wait(0.6)
	await shot("rw_2_mark")
	await wait(0.55)
	await shot("rw_3_arc")
	await wait(0.5)
	await shot("rw_4_land")
	await wait(0.4)
	ok["とびこえが当たる"] = p.hp < 100.0
	print("FIEND arc=", 100.0 - p.hp)
	p._invincible = 9999.0
	for i in 400:
		await get_tree().physics_frame
		if e._move == "":
			break
	ok["とびこえが おわる"] = e._move == ""
	calm.call(0.0)
	await wait(0.2)
	p._invincible = 0.0
	e._start_move("plow")
	await wait(1.3)
	await shot("rw_5_plow")
	await wait(0.6)
	ok["はうのが当たる"] = p.hp < 100.0
	print("FIEND plow=", 100.0 - p.hp)
	p._invincible = 9999.0
	for i in 400:
		await get_tree().physics_frame
		if e._move == "":
			break
	calm.call(0.0)
	await wait(0.2)
	e._start_move("plow")
	p._invincible = 0.0
	for i in 200:
		await get_tree().physics_frame
		if e.body.mode == "plow" and absf(e.body.head.x - p.global_position.x) < 74.0:
			break
	await press(KEY_UP, 0.3)
	await wait(0.9)
	ok["はうのは ジャンプで よけられる"] = p.hp == 100.0
	p._invincible = 9999.0
	for i in 400:
		await get_tree().physics_frame
		if e._move == "":
			break
	calm.call(0.0)
	await wait(0.2)
	p._invincible = 0.0
	e._start_move("stand")
	await wait(1.35)
	await shot("rw_6_wind")
	ok["かみつきの合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.45)
	ok["かみつきが当たる"] = p.hp < 100.0
	print("FIEND bite=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(0.3)
	await shot("rw_7_stuck")
	ok["歯がささる"] = e.is_open()
	h = e.hp
	e.take_hit(20.0, p.global_position.x, 0.0)
	ok["頭は よく効く"] = is_equal_approx(h - e.hp, 29.0)
	await wait(0.3)
	p.global_position.x = e.body.head.x - 40.0
	p._set_facing(1)
	h = e.hp
	await tap("attack", 0.05)
	await wait(0.4)
	ok["剣がとどく"] = e.hp < h
	for i in 300:
		await get_tree().physics_frame
		if e._step == "spit" and e._st > 0.75:
			break
	await shot("rw_8_spit")
	ok["幼虫をはく"] = get_tree().get_nodes_in_group("swamp_brood").size() == 3
	for i in 400:
		await get_tree().physics_frame
		if e._move == "":
			break
	calm.call(0.0)
	p._invincible = 0.0
	e._start_move("quake")
	await wait(1.15)
	await shot("rw_9_quake")
	await wait(1.5)
	ok["根のとげが当たる"] = p.hp < 100.0
	print("FIEND quake=", 100.0 - p.hp)
	p._invincible = 9999.0
	await wait(1.0)
	calm.call(0.0)
	e._start_move("stand")
	await wait(1.2)
	e.take_hit(e.hp - e.max_hp * 0.49, p.global_position.x, 0.0)
	await wait(0.5)
	await shot("rw_a_split")
	ok["第2形態で2匹"] = e.phase == 2 and e.twin != null and e.body._segs.size() == 7
	await wait(2.5)
	calm.call(0.0)
	await wait(0.1)
	e._start_move("arc")
	await wait(1.9)
	await shot("rw_b_twins")
	for i in 900:
		await get_tree().physics_frame
		if e._move == "":
			break
	ok["2匹の とびこえが おわる"] = e._move == ""
	calm.call(0.0)
	e._start_move("stand")
	await wait(2.0)
	e._hit_lock = 0.0
	e.hp = 5.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.9)
	await shot("rw_c_dead")
	ok["たおせる"] = e.state == Enemy.State.DEAD
	_report("root_worm", ok)


func lullaby_flower() -> void:
	var a: Array = await _w3_spawn("w3_flower", 150.0)
	var p: Player = a[0]
	var e: LullabyFlower = a[1]
	var ok := {}
	var x0 := e.global_position.x
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._wide_wait = 99.0
		p.global_position.x = x0 - gap * e.look
		p.velocity = Vector2.ZERO
		p.hp = 100.0
		p._invincible = 0.0
		p._set_facing(1)
	calm.call(100.0)
	await wait(0.4)
	await shot("lf_0_idle")
	e._cooldown = 0.0
	await wait(0.3)
	ok["かみつきの合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.16)
	await shot("lf_1_bite")
	ok["かみつきが当たる"] = p.hp < 100.0
	print("FIEND flower かみつき=", 100.0 - p.hp)
	await wait(0.5)
	await shot("lf_2_flop")
	ok["かんだあと 頭が落ちる"] = e._mode == "flop"
	await wait(1.4)
	calm.call(180.0)
	await wait(0.3)
	e._cooldown = 0.0
	await wait(0.75)
	await shot("lf_3_spit")
	await wait(0.6)
	ok["種が当たる"] = p.hp < 100.0
	print("FIEND flower 種=", 100.0 - p.hp)
	await wait(1.6)
	for mash in [false, true]:
		calm.call(64.0)
		e._set_mode("wide")
		await wait(0.65)
		if not mash:
			ok["すいこみの合図は赤"] = e._tell() > 0.0 and e._tell_red()
			await shot("lf_4_wide")
		await wait(0.5)
		if not mash:
			ok["のみこまれる"] = e._mode == "hold"
			await shot("lf_5_hold")
			await wait(2.0)
			ok["はき出される"] = e._mode != "hold" and p.visible and Enemy.holder == null
			print("FIEND flower のみこみ=", 100.0 - p.hp)
		else:
			for i in 7:
				await tap("attack", 0.03)
				await wait(0.03)
			ok["連打で ぬけ出す"] = e._mode == "choke" and p.visible and p.hp > 60.0
		await wait(1.2)
	calm.call(80.0)
	e._set_mode("wide")
	await wait(0.7)
	await tap("roll", 0.05)
	await wait(0.4)
	ok["ころがれば よけられる"] = p.hp == 100.0
	await wait(1.4)
	calm.call(120.0)
	e._set_mode("wide")
	await wait(0.4)
	Game.magic_hit = true
	e.take_hit(20.0, p.global_position.x)
	Game.magic_hit = false
	await wait(0.2)
	await shot("lf_6_choke")
	ok["ひらいた口に魔法で むせる"] = e._mode == "choke"
	e.hp = 1.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.8)
	await shot("lf_7_death")
	ok["たおれる"] = e.state == Enemy.State.DEAD
	_report("lullaby_flower", ok)


func doll_witch() -> void:
	var a: Array = await _w3_spawn("w3_witch", 150.0)
	var p: Player = a[0]
	var e: DollWitch = a[1]
	var ok := {}
	var x0 := e.global_position.x
	e.move_speed = 0.0
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._curse_wait = 99.0
		e._gone_wait = 99.0
		e.global_position.x = x0
		p.global_position.x = x0 - gap * e.look
		p.velocity = Vector2.ZERO
		p.hp = 100.0
		p._invincible = 0.0
		p._set_facing(1)
	calm.call(54.0)
	await wait(0.4)
	await shot("dw_0_idle")
	e._cooldown = 0.0
	await wait(0.34)
	ok["鎌の合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.16)
	await shot("dw_1_slash")
	await wait(0.1)
	ok["鎌が当たる"] = p.hp < 100.0
	print("FIEND witch 鎌=", 100.0 - p.hp)
	await wait(0.7)
	calm.call(140.0)
	e._cooldown = 0.0
	await wait(0.75)
	e._cooldown = 99.0
	await shot("dw_2_throw")
	await wait(1.0)
	ok["投げた鎌が当たる"] = p.hp < 100.0
	print("FIEND witch 投げ鎌=", 100.0 - p.hp)
	await wait(0.5)
	calm.call(140.0)
	e._set_mode("curse")
	await wait(0.8)
	ok["のろいの合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await shot("dw_3_curse")
	await wait(0.25)
	await shot("dw_4_nail")
	await wait(1.5)
	ok["くぎが当たる"] = p.hp < 100.0
	print("FIEND witch くぎ=", 100.0 - p.hp)
	ok["のろいのあと つかれる"] = e._mode == "tired"
	await wait(1.8)
	calm.call(150.0)
	e._set_mode("curse")
	for i in 3:
		await wait(0.78 if i == 0 else 0.5)
		await tap("roll", 0.05)
		await wait(0.05)
	await wait(0.3)
	ok["ころがれば よけられる"] = p.hp == 100.0
	print("FIEND witch ころがる ", 100.0 - p.hp)
	await wait(1.8)
	calm.call(60.0)
	e._set_mode("curse")
	await wait(0.4)
	e.take_hit(20.0, p.global_position.x)
	await wait(0.2)
	await shot("dw_5_broken")
	await wait(1.0)
	ok["斬れば のろいがとまる"] = p.hp == 100.0
	await wait(0.8)
	calm.call(40.0)
	e._gone_wait = 0.0
	await wait(0.22)
	await shot("dw_6_gone")
	await wait(0.8)
	await shot("dw_7_back")
	ok["うしろへ回る"] = e.global_position.x < p.global_position.x and e.visuals.visible
	e.hp = 1.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.35)
	await shot("dw_8_death")
	ok["たおれる"] = e.state == Enemy.State.DEAD
	_report("doll_witch", ok)


func hut_witch() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: HutWitch = load("res://scenes/enemies/boss_w3_witch.tscn").instantiate()
	get_tree().current_scene.add_child(e)
	e.global_position = p.global_position + Vector2(270, -4)
	var x0 := e.global_position.x
	e.arena_left = x0 - 330.0
	e.arena_right = x0 + 250.0
	e.start_fight()
	await wait(1.2)
	var calm := func(gap: float) -> void:
		e._cancel_move()
		e._enter(Enemy.State.CHASE)
		e.sprite.play("idle")
		e._cooldown = 99.0
		e._special = 99.0
		e._run_wait = 99.0
		e.move_speed = 0.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		for g in ["oven_dolls", "fire_patches", "curse_nails"]:
			for n in get_tree().get_nodes_in_group(g):
				n.queue_free()
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
		p._invincible = 9999.0
		p._set_facing(1)
	calm.call(150.0)
	await wait(0.4)
	await shot("hw_0_idle")
	calm.call(88.0)
	p._invincible = 0.0
	e._begin(e._find_attack("kick"))
	await wait(0.22)
	ok["けりの合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.14)
	await shot("hw_1_kick")
	await wait(0.1)
	ok["けりが当たる"] = p.hp < 100.0
	print("FIEND kick=", 100.0 - p.hp)
	await wait(0.6)
	calm.call(170.0)
	p._invincible = 0.0
	e._start_move("oven")
	await wait(0.6)
	ok["かまどの合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.55)
	await shot("hw_2_oven")
	ok["火が当たる"] = p.hp < 100.0
	print("FIEND oven=", 100.0 - p.hp)
	await wait(0.9)
	ok["そのあと 攻めどき"] = e._move == "open" and e._part.on
	await shot("hw_3_open")
	calm.call(80.0)
	p._invincible = 0.0
	e._start_move("oven")
	await wait(0.4)
	p.global_position.x = x0 + 40.0
	await wait(1.3)
	ok["うしろなら 火は当たらない"] = p.hp == 100.0
	calm.call(200.0)
	p._invincible = 0.0
	e._start_move("dolls")
	await wait(0.95)
	await shot("hw_4_dolls")
	var n := get_tree().get_nodes_in_group("oven_dolls")
	ok["焼き人形が2体"] = n.size() == 2
	ok["人形は 斬れる"] = n[0].take_hit(5.0, p.global_position.x)
	await wait(2.4)
	ok["人形が とびつく"] = p.hp < 100.0
	print("FIEND doll=", 100.0 - p.hp)
	calm.call(170.0)
	p._invincible = 0.0
	e._start_move("curse")
	await wait(0.9)
	await shot("hw_5_curse")
	await wait(2.0)
	ok["くぎが当たる"] = p.hp < 100.0
	print("FIEND nail=", 100.0 - p.hp)
	calm.call(150.0)
	p._invincible = 0.0
	e._start_move("drop")
	await wait(1.4)
	await shot("hw_6_mark")
	await wait(0.41)
	await shot("hw_7_fall")
	await wait(0.4)
	ok["木の葉おとしが当たる"] = p.hp < 100.0 and e.visuals.visible
	print("FIEND drop=", 100.0 - p.hp)
	calm.call(100.0)
	p._invincible = 0.0
	e._start_move("drop")
	await wait(1.3)
	await press(KEY_LEFT, 0.66)
	await press(KEY_UP, 0.3)
	await wait(0.2)
	ok["歩いて にげられる（衝撃波は別）"] = p.hp > 70.0
	await wait(0.5)
	print("FIEND 衝撃波のあと 体力=", p.hp)
	calm.call(150.0)
	e.hp = e.max_hp * 0.5
	e.take_hit(1.0, p.global_position.x)
	await wait(0.6)
	await shot("hw_8_phase2")
	await wait(1.4)
	ok["第2形態"] = e.phase == 2
	calm.call(170.0)
	p._invincible = 0.0
	e._start_move("run")
	await wait(1.0)
	await shot("hw_9_run")
	await wait(1.4)
	ok["かけぬけが当たる"] = p.hp < 100.0
	print("FIEND run=", 100.0 - p.hp)
	ok["かけぬけのあと 攻めどき"] = e._move == "open"
	calm.call(150.0)
	p._invincible = 0.0
	e._start_move("run")
	await wait(0.86)
	await tap("roll", 0.05)
	await wait(0.55)
	print("FIEND 走りを ころがる 体力=", p.hp)
	await wait(1.5)
	calm.call(150.0)
	e._start_move("drop")
	await wait(2.9)
	ok["第2形態は 2回おちる"] = e._move == "drop" and e._hit
	await wait(1.6)
	calm.call(120.0)
	e.hp = 1.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.5)
	await shot("hw_a_dead")
	ok["たおれる"] = e.state == Enemy.State.DEAD
	_report("hut_witch", ok)


func ring_guard() -> void:
	var a: Array = await _w3_spawn("w3_guard", 150.0)
	var p: Player = a[0]
	var e: RingGuard = a[1]
	var ok := {}
	var x0 := e.global_position.x
	e.move_speed = 0.0
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._spin_wait = 99.0
		e.global_position.x = x0
		p.global_position.x = x0 - gap * e.look
		p.velocity = Vector2.ZERO
		p.hp = 100.0
		p._invincible = 0.0
		p._set_facing(1)
	calm.call(84.0)
	await wait(0.4)
	await shot("rg_0_idle")
	e._cooldown = 0.0
	await wait(0.34)
	ok["斧の合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.18)
	await shot("rg_1_chop")
	await wait(0.1)
	ok["斧が当たる"] = p.hp < 100.0
	print("FIEND guard 斧=", 100.0 - p.hp)
	await wait(0.4)
	await shot("rg_2_stuck")
	ok["斧がささる"] = e._mode == "stuck"
	var h := e.hp
	e.take_hit(20.0, p.global_position.x)
	ok["ささっている間は よく効く"] = is_equal_approx(h - e.hp, 27.0)
	await wait(1.2)
	calm.call(40.0)
	e._start_attack(e.attacks[1])
	await wait(0.3)
	await shot("rg_3_bash")
	await wait(0.1)
	ok["盾でおす"] = p.hp < 100.0
	print("FIEND guard 盾=", 100.0 - p.hp)
	await wait(0.6)
	calm.call(60.0)
	await wait(0.1)
	h = e.hp
	for i in 4:
		e.take_hit(20.0, p.global_position.x)
	ok["盾は ほとんど止めて、4回で われる"] = h - e.hp < 12.0 and not e.shield_on and e._mode == "snap"
	await wait(0.12)
	await shot("rg_4_crack")
	await wait(0.7)
	await shot("rg_5_snap")
	await wait(1.2)
	calm.call(66.0)
	await wait(0.2)
	await shot("rg_6_angry")
	e._set_mode("spin")
	await wait(0.4)
	ok["ふりまわしの合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.2)
	await shot("rg_7_spin")
	await wait(1.1)
	ok["ふりまわしが当たる"] = p.hp < 100.0
	print("FIEND guard ふりまわし=", 100.0 - p.hp)
	h = e.hp
	await wait(0.8)
	calm.call(60.0)
	e.take_hit(20.0, p.global_position.x)
	ok["盾なしなら ふつうに効く"] = h - e.hp >= 20.0
	e.hp = 1.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.8)
	await shot("rg_8_death")
	ok["たおれる"] = e.state == Enemy.State.DEAD
	_report("ring_guard", ok)


func cocoon_tree() -> void:
	var a: Array = await _w3_spawn("w3_treant", 170.0)
	var p: Player = a[0]
	var e: CocoonTree = a[1]
	var ok := {}
	var x0 := e.global_position.x
	e.move_speed = 0.0
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._shake_wait = 99.0
		e.global_position.x = x0
		p.global_position.x = x0 - gap * e.look
		p.velocity = Vector2.ZERO
		p.hp = 100.0
		p._invincible = 0.0
		p._set_facing(1)
	await wait(0.5)
	await shot("ct_0_sleep")
	ok["木のふりをして待つ"] = e._asleep
	p.global_position.x = x0 - 80.0 * e.look
	await wait(0.35)
	await shot("ct_1_wake")
	ok["近づくと 目をさます"] = not e._asleep
	await wait(0.6)
	calm.call(110.0)
	await wait(0.1)
	e._cooldown = 0.0
	await wait(0.34)
	ok["枝の合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.17)
	await shot("ct_2_swing")
	await wait(0.1)
	ok["枝が当たる"] = p.hp < 100.0
	print("FIEND tree 枝=", 100.0 - p.hp)
	await wait(0.8)
	calm.call(120.0)
	e._set_mode("shake")
	await wait(0.4)
	ok["ゆする合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.72)
	await shot("ct_3_shake")
	await wait(0.12)
	await shot("ct_4_drop")
	await wait(0.9)
	ok["みのが当たる"] = p.hp < 100.0
	print("FIEND tree みの=", 100.0 - p.hp)
	await wait(0.3)
	await shot("ct_5_tired")
	ok["そのあと つかれる"] = e._mode == "tired"
	var h := e.hp
	e.take_hit(20.0, p.global_position.x)
	ok["つかれている間は よく効く"] = is_equal_approx(h - e.hp, 30.0)
	ok["幼虫が1匹"] = get_tree().get_nodes_in_group("swamp_brood").size() == 1
	await wait(1.5)
	calm.call(120.0)
	for n in get_tree().get_nodes_in_group("swamp_brood"):
		n.queue_free()
	e._set_mode("shake")
	await wait(0.4)
	await press(KEY_LEFT, 1.9)
	ok["走りつづければ よけられる"] = p.hp >= 70.0
	print("FIEND tree 走る 体力=", p.hp)
	p._invincible = 9999.0
	e.hp = 1.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.8)
	p.global_position.x = x0 - 100.0 * e.look
	await wait(0.5)
	await shot("ct_6_death")
	ok["たおれる"] = e.state == Enemy.State.DEAD
	_report("cocoon_tree", ok)


func mist_children() -> void:
	var a: Array = await _w3_spawn("w3_mist", 90.0, 60.0)
	var p: Player = a[0]
	var e: MistChildren = a[1]
	var ok := {}
	var calm := func(gap: float) -> void:
		e._calm(99.0)
		e._ring_wait = 99.0
		e._side = signf(gap)
		e.global_position = p.global_position + Vector2(gap, -44)
		e.velocity = Vector2.ZERO
		p.velocity = Vector2.ZERO
		p.hp = 100.0
		p._invincible = 0.0
		p._set_facing(1)
	calm.call(84.0)
	e._enter(Enemy.State.CHASE)
	await wait(0.4)
	await shot("mc_0_idle")
	calm.call(60.0)
	e._set_facing(-1)
	e._set_mode("clap")
	await wait(0.5)
	ok["はさむ合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await shot("mc_1_open")
	await wait(0.17)
	await shot("mc_2_clap")
	await wait(0.1)
	ok["はさむのが当たる"] = p.hp < 100.0
	print("FIEND mist はさむ=", 100.0 - p.hp)
	await wait(0.6)
	calm.call(84.0)
	e._start_ring()
	await wait(1.0)
	ok["3つに分かれる"] = e._fakes.size() == 2
	await shot("mc_3_ring")
	await wait(0.72)
	await shot("mc_4_dash")
	await wait(1.6)
	ok["つっこみが当たる"] = p.hp < 100.0
	print("FIEND mist つっこみ=", 100.0 - p.hp)
	ok["にせものは消える"] = e._fakes.is_empty()
	await wait(0.4)
	calm.call(84.0)
	e._start_ring()
	await wait(0.9)
	Game.magic_hit = true
	e.take_hit(20.0, p.global_position.x)
	await wait(0.3)
	await shot("mc_5_core")
	ok["本物に魔法で 芯がむき出し"] = e._mode == "core" and e._fakes.is_empty()
	var h := e.hp
	e.take_hit(20.0, p.global_position.x)
	Game.magic_hit = false
	ok["芯には よく効く"] = is_equal_approx(h - e.hp, 34.0)
	await wait(2.2)
	calm.call(50.0)
	h = e.hp
	e.take_hit(20.0, p.global_position.x)
	await wait(0.2)
	await shot("mc_6_scatter")
	await wait(0.75)
	await shot("mc_7_behind")
	ok["剣は効かず、うしろに集まる"] = e.hp == h and e.global_position.x < p.global_position.x
	Game.magic_hit = true
	e.hp = 1.0
	e.take_hit(50.0, p.global_position.x)
	Game.magic_hit = false
	await wait(0.3)
	await shot("mc_8_death")
	ok["たおれる"] = e.state == Enemy.State.DEAD
	_report("mist_children", ok)


func puppet_knight() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: PuppetKnight = load("res://scenes/enemies/boss_w3_knight.tscn").instantiate()
	get_tree().current_scene.add_child(e)
	e.global_position = p.global_position + Vector2(230, -4)
	var x0 := e.global_position.x
	e.arena_left = x0 - 330.0
	e.arena_right = x0 + 250.0
	e.start_fight()
	await wait(1.2)
	var calm := func(gap: float) -> void:
		e._cancel_move()
		e._enter(Enemy.State.CHASE)
		e._cooldown = 99.0
		e._special = 99.0
		e.move_speed = 0.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
		p._invincible = 0.0
		p._set_facing(1)
	calm.call(90.0)
	await wait(0.3)
	await shot("pk_0_idle")
	e._begin(e._find_attack("slash"))
	await wait(0.22)
	ok["斬る合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.16)
	await shot("pk_1_slash")
	await wait(0.1)
	ok["斬るのが当たる"] = p.hp < 100.0
	print("FIEND slash=", 100.0 - p.hp)
	await wait(0.6)
	calm.call(120.0)
	e._start_move("sway")
	await wait(0.6)
	ok["振り子の合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await shot("pk_2_up")
	await wait(0.6)
	await shot("pk_3_sway")
	await wait(0.6)
	ok["振り子が当たる"] = p.hp < 100.0
	print("FIEND sway=", 100.0 - p.hp)
	await wait(1.9)
	ok["振り子のあと 攻めどき"] = e._move == "open" and absf(e.global_position.y - e._floor_y) < 8.0
	await shot("pk_4_open")
	calm.call(60.0)
	e._start_move("limp")
	await wait(0.5)
	await shot("pk_5_limp")
	var h := e.hp
	e.take_hit(20.0, p.global_position.x)
	ok["ぐったりを斬ると わな"] = e.hp == h and e._move == "whirl"
	await wait(0.4)
	await shot("pk_6_whirl")
	await wait(0.4)
	ok["大回りが当たる"] = p.hp < 100.0
	print("FIEND whirl=", 100.0 - p.hp)
	await wait(1.0)
	calm.call(150.0)
	e._start_move("strings")
	await wait(1.1)
	await shot("pk_7_strings")
	await wait(1.2)
	ok["糸の雨が当たる"] = p.hp < 100.0
	print("FIEND strings=", 100.0 - p.hp)
	calm.call(120.0)
	p._invincible = 9999.0
	e.hp = e.max_hp * 0.5
	e.take_hit(1.0, p.global_position.x)
	await wait(0.9)
	await shot("pk_8_cut")
	await wait(1.6)
	ok["第2形態は 糸がない"] = e.phase == 2 and not e._strings
	calm.call(110.0)
	await wait(0.2)
	await shot("pk_9_beast")
	e._start_move("stabs")
	await wait(0.45)
	ok["しっぽ突きの合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.16)
	await shot("pk_a_stab")
	await wait(0.1)
	ok["しっぽ突きが当たる"] = p.hp < 100.0
	await wait(1.6)
	print("FIEND stabs=", 100.0 - p.hp)
	ok["3回目のあと 攻めどき"] = e._move == "open"
	calm.call(150.0)
	e._start_move("pounce")
	await wait(0.85)
	await shot("pk_b_pounce")
	await wait(0.6)
	ok["とびかかりが当たる"] = p.hp < 100.0
	print("FIEND pounce=", 100.0 - p.hp)
	await wait(0.6)
	calm.call(100.0)
	e._start_move("sweep")
	await wait(0.62)
	await shot("pk_c_sweep")
	await wait(0.1)
	ok["足ばらいが当たる"] = p.hp < 100.0
	print("FIEND sweep=", 100.0 - p.hp)
	await wait(0.8)
	calm.call(100.0)
	e._start_move("sweep")
	await wait(0.4)
	await press(KEY_UP, 0.25)
	await wait(0.3)
	ok["とべば 足ばらいは当たらない"] = p.hp == 100.0
	await wait(0.6)
	calm.call(130.0)
	e._start_move("roots")
	await wait(1.4)
	await shot("pk_d_roots")
	await wait(0.4)
	ok["根のとげが当たる"] = p.hp < 100.0
	print("FIEND roots=", 100.0 - p.hp)
	calm.call(110.0)
	p._invincible = 9999.0
	e.hp = 1.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.9)
	await shot("pk_e_dead")
	ok["たおれる"] = e.state == Enemy.State.DEAD
	_report("puppet_knight", ok)


func spore_queen() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: SporeQueen = load("res://scenes/enemies/boss_w3_queen.tscn").instantiate()
	get_tree().current_scene.add_child(e)
	e.global_position = p.global_position + Vector2(230, -4)
	var x0 := e.global_position.x
	e.arena_left = x0 - 330.0
	e.arena_right = x0 + 250.0
	e.start_fight()
	await wait(1.2)
	var calm := func(gap: float) -> void:
		e._cancel_move()
		e._enter(Enemy.State.CHASE)
		e._cooldown = 99.0
		e._special = 99.0
		e.move_speed = 0.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		for n in get_tree().get_nodes_in_group("spore_orbs"):
			n.queue_free()
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
		p._invincible = 0.0
		p._set_facing(1)
	calm.call(100.0)
	await wait(0.3)
	await shot("sq_0_idle")
	e._begin(e._find_attack("fan"))
	await wait(0.24)
	ok["おうぎの合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.16)
	await shot("sq_1_fan")
	await wait(0.1)
	print("FIEND fan=", 100.0 - p.hp)
	await wait(0.6)
	calm.call(150.0)
	p._invincible = 9999.0
	e._start_move("orbs")
	await wait(1.6)
	await shot("sq_2_orbs")
	var h := e.hp
	for n in get_tree().get_nodes_in_group("spore_orbs"):
		n.take_hit(10.0, p.global_position.x)
	await wait(0.15)
	await shot("sq_3_back")
	await wait(0.7)
	ok["玉を返すと 攻めどき"] = e.hp < h - 80.0 and e._move == "open"
	await shot("sq_4_open")
	calm.call(150.0)
	e._start_move("orbs")
	await wait(4.5)
	ok["玉に当たる"] = p.hp < 100.0
	print("FIEND orbs=", 100.0 - p.hp)
	calm.call(100.0)
	e._start_move("hands")
	await wait(0.5)
	ok["おじぎの合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await wait(0.28)
	await shot("sq_5_hands")
	await wait(0.1)
	ok["手が当たる"] = p.hp < 100.0
	print("FIEND hands=", 100.0 - p.hp)
	await wait(0.8)
	calm.call(100.0)
	e._start_move("hands")
	await wait(0.55)
	await press(KEY_UP, 0.25)
	await wait(0.3)
	ok["とべば 手は当たらない"] = p.hp == 100.0
	await wait(0.6)
	calm.call(150.0)
	e._start_move("dance")
	await wait(0.95)
	await shot("sq_6_dance")
	await wait(0.4)
	ok["舞いが当たる"] = p.hp < 100.0
	print("FIEND dance=", 100.0 - p.hp)
	await wait(1.8)
	calm.call(120.0)
	e._start_move("ring")
	await wait(1.2)
	await shot("sq_7_ring")
	await wait(0.6)
	ok["妖精の輪が当たる"] = p.hp < 100.0
	print("FIEND ring=", 100.0 - p.hp)
	calm.call(120.0)
	e._start_move("ring")
	await wait(0.6)
	p.global_position.x += 42.0
	await wait(1.3)
	ok["きのこの間は 安全"] = p.hp == 100.0
	calm.call(120.0)
	p._invincible = 9999.0
	e.hp = e.max_hp * 0.5
	e.take_hit(1.0, p.global_position.x)
	await wait(0.8)
	await shot("sq_8_melt")
	await wait(1.8)
	ok["第2形態は 墨のすがた"] = e.phase == 2 and e._melted
	calm.call(80.0)
	await wait(0.2)
	await shot("sq_9_ink")
	e._start_move("claws")
	await wait(0.53)
	await shot("sq_a_claw")
	await wait(1.1)
	ok["つめが当たる"] = p.hp < 100.0
	print("FIEND claws=", 100.0 - p.hp)
	calm.call(140.0)
	e._start_move("rain")
	await wait(1.45)
	await shot("sq_b_rain")
	await wait(1.4)
	ok["墨の雨が当たる"] = p.hp < 100.0
	print("FIEND rain=", 100.0 - p.hp)
	calm.call(150.0)
	e._start_move("dive")
	await wait(1.5)
	await shot("sq_c_puddle")
	h = e.hp
	e.take_hit(20.0, p.global_position.x)
	ok["もぐっている間は 効かない"] = e.hp == h
	await wait(1.25)
	await shot("sq_d_rise")
	ok["とび出しが当たる"] = p.hp < 100.0
	print("FIEND rise=", 100.0 - p.hp)
	await wait(0.6)
	ok["とび出したあと 攻めどき"] = e._move == "open" and e.collision_layer == 4
	calm.call(150.0)
	e._start_move("dive")
	await wait(2.1)
	await press(KEY_LEFT, 0.5)
	await wait(0.2)
	ok["あわだったら 走ってにげられる"] = p.hp > 70.0
	calm.call(110.0)
	p._invincible = 9999.0
	e.hp = 1.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.7)
	await shot("sq_e_dead")
	ok["たおれる"] = e.state == Enemy.State.DEAD
	_report("spore_queen", ok)


func heart_of_tree() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: HeartOfTree = load("res://scenes/enemies/boss_w3_heart.tscn").instantiate()
	get_tree().current_scene.add_child(e)
	e.global_position = p.global_position + Vector2(230, -4)
	await wait(0.3)
	var x0 := e.global_position.x
	e.arena_left = x0 - 330.0
	e.arena_right = x0 + 250.0
	e.start_fight()
	await wait(1.3)
	var calm := func(gap: float) -> void:
		e._cancel_move()
		e._enter(Enemy.State.CHASE)
		e._cooldown = 99.0
		e._special = 99.0
		e._beat_wait = 99.0
		e.move_speed = 0.0
		e.global_position.x = x0
		e.velocity = Vector2.ZERO
		e._set_facing(-1)
		for n in get_tree().get_nodes_in_group("spore_orbs"):
			n.queue_free()
		p.global_position.x = x0 - gap
		p.velocity = Vector2.ZERO
		p.hp = 100.0
		p._invincible = 0.0
		p._set_facing(1)
	calm.call(80.0)
	await wait(0.3)
	await shot("ht_0_idle")
	var h := e.hp
	e.take_hit(100.0, p.global_position.x)
	ok["あばらがとじていると かたい"] = h - e.hp < 40.0
	e._begin(e._find_attack("swipe"))
	await wait(0.26)
	ok["うでの合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.16)
	await shot("ht_1_swipe")
	await wait(0.1)
	ok["うでが当たる"] = p.hp < 100.0
	print("FIEND swipe=", 100.0 - p.hp)
	await wait(0.6)
	calm.call(110.0)
	e._start_move("beat")
	await wait(0.62)
	await shot("ht_2_beat")
	await wait(0.6)
	ok["どくんの波が当たる"] = p.hp < 100.0
	print("FIEND beat=", 100.0 - p.hp)
	calm.call(110.0)
	e._start_move("roots")
	await wait(1.45)
	await shot("ht_3_roots")
	await wait(0.9)
	ok["根のとげが当たる"] = p.hp < 100.0
	print("FIEND roots=", 100.0 - p.hp)
	calm.call(140.0)
	e._start_move("rain")
	await wait(1.4)
	await shot("ht_4_rain")
	await wait(1.4)
	print("FIEND rain=", 100.0 - p.hp)
	calm.call(170.0)
	p._invincible = 9999.0
	for i in 3:
		await tap("attack", 0.05)
		await wait(0.55)
	ok["剣で こぶが つぶれる"] = not e._knots[0].alive
	ok["片方では ひらかない"] = e._move != "open"
	await shot("ht_5_knot")
	for i in 3:
		e._knots[1].take_hit(10.0, 0.0)
		await wait(0.2)
	await wait(0.4)
	ok["両方つぶすと あばらがひらく"] = e._move == "open"
	await shot("ht_6_open")
	h = e.hp
	e.take_hit(50.0, p.global_position.x)
	ok["ひらくと よく効く"] = h - e.hp > 65.0
	await wait(4.2)
	ok["やがて とじる"] = e._move != "open"
	await wait(5.4)
	ok["こぶが また生える"] = e._knots[0].alive and e._knots[1].alive
	calm.call(120.0)
	p._invincible = 9999.0
	e.hp = e.max_hp * 0.55 + 1.0
	e.take_hit(20.0, p.global_position.x)
	await wait(1.0)
	await shot("ht_7_tear")
	await wait(1.4)
	ok["第2形態は 歩きだす"] = e.phase == 2 and e._torn and get_tree().get_nodes_in_group("heart_husk").size() == 1
	calm.call(150.0)
	e.global_position.x = x0 - 60.0
	await wait(0.2)
	await shot("ht_8_walk")
	calm.call(150.0)
	e._start_move("dash")
	await wait(0.45)
	ok["ダッシュの合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.22)
	await shot("ht_9_dash")
	await wait(1.9)
	ok["ダッシュが当たる"] = p.hp < 100.0
	print("FIEND dash=", 100.0 - p.hp)
	calm.call(80.0)
	e._start_move("clamp")
	await wait(0.6)
	ok["はさむ合図は赤"] = e._tell() > 0.0 and e._tell_red()
	await shot("ht_a_wide")
	await wait(0.25)
	await shot("ht_b_clamp")
	ok["はさむのが当たる"] = p.hp < 100.0
	print("FIEND clamp=", 100.0 - p.hp)
	await wait(0.8)
	calm.call(230.0)
	e._start_move("clamp")
	await wait(1.4)
	ok["外すと ささって攻めどき"] = e._move == "stuck"
	await shot("ht_c_stuck")
	calm.call(120.0)
	e._start_move("spray")
	await wait(1.1)
	await shot("ht_d_spray")
	await wait(1.4)
	print("FIEND spray=", 100.0 - p.hp)
	calm.call(110.0)
	p._invincible = 9999.0
	e.hp = 1.0
	e.take_hit(50.0, p.global_position.x)
	await wait(1.7)
	await shot("ht_e_dead")
	ok["たおれる"] = e.state == Enemy.State.DEAD
	_report("heart_of_tree", ok)


## かけひき（とびのく・うしろへ回る・ためる・うそ・魔法をとびこえる・見切り）が 起きるか
func wits() -> void:
	Enemy.wits_on = true
	var ok := {}
	for who: String in ["soldier", "spearman", "skeleton_fiend", "w2_pirate", "w2_fishman", "w3_witch", "orc"]:
		var a: Array = await _w3_spawn(who, 50.0)
		var p: Player = a[0]
		var e: Enemy = a[1]
		e.wits = 1.0
		p._invincible = 0.0
		var n := {"とびのく": 0, "うしろへ": 0, "ためる": 0, "うそ": 0, "とびこえる": 0}
		var was := {"h": false, "s": false}
		var hits := 0
		var seen := {}
		for k in 1500:
			seen[e.state] = seen.get(e.state, 0) + 1
			p.hp = 100.0
			p.stamina = 100.0
			if k % 260 == 20:
				p._set_facing(1 if e.global_position.x > p.global_position.x else -1)
				p._start_attack("use") if absf(e.global_position.x - p.global_position.x) > 60.0 else p._start_attack("attack1")
			var x := e._dodge_inv
			await get_tree().physics_frame
			if e._slip > 0.0 and not was.s: n["うしろへ"] += 1
			if e._delay > 0.0 and not was.h: n["うそ" if e._fake else "ためる"] += 1
			if e._dodge_inv > x and e._slip <= 0.0: n["とびこえる" if e._dodge_inv > 0.2 else "とびのく"] += 1
			was = {"h": e._delay > 0.0, "s": e._slip > 0.0}
			if e.global_position.y > p.global_position.y + 60.0: hits += 1
		print("FIEND ", who, " ", n, " 状態 ", seen)
		ok[who + " かけひきをする"] = n["とびのく"] + n["うしろへ"] + n["ためる"] >= 2 and hits == 0 and e.visuals.modulate.a > 0.4
	# 遠くからの連発は 見切られる
	var b: Array = await _w3_spawn("soldier", 150.0)
	var foe: Enemy = b[1]
	foe.wits = 1.0
	foe.move_speed = 0.0
	foe.attacks.clear()
	var dmg := []
	for k in 5:
		var h := foe.hp
		foe._dodge_inv = 0.0
		foe.take_hit(20.0, foe.global_position.x - 10.0, 0.0, 0.0)
		dmg.append(h - foe.hp)
		await wait(0.4)
	print("FIEND 遠くから5回 ", dmg)
	ok["だんだん効かなくなる"] = dmg[4] < dmg[0] * 0.65 and dmg[4] > dmg[0] * 0.3
	Enemy.wits_on = false
	_report("wits", ok)


## 黒羽の刺客
func feather_assassin() -> void:
	var a: Array = await _w3_spawn("assassin", 120.0)
	var p: Player = a[0]
	var e: FeatherAssassin = a[1]
	var ok := {}
	var x0 := p.global_position.x
	e._enter(Enemy.State.CHASE)
	e._cooldown = 99.0
	await wait(0.3)
	await shot("fa_0_run")
	var reset := func(gap: float) -> void:
		e._calm(99.0)
		e.global_position = p.global_position + Vector2(gap, -1)
		e.velocity = Vector2.ZERO
		e._face()
		p.hp = 100.0
		p._invincible = 0.0
	reset.call(110.0)
	e._n = 1
	e._dash(0.42)
	await wait(0.3)
	ok["かけぬけの合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await shot("fa_1_crouch")
	await wait(0.24)
	await shot("fa_2_dash")
	await wait(0.3)
	ok["かけぬけが当たる"] = p.hp < 100.0
	ok["通りこす"] = e.global_position.x < p.global_position.x
	print("FIEND かけぬけ=", 100.0 - p.hp)
	reset.call(34.0)
	e._slash()
	await wait(0.25)
	await shot("fa_3_slash")
	await wait(0.8)
	print("FIEND 連続斬り=", 100.0 - p.hp)
	ok["連続斬りが当たる"] = p.hp < 85.0
	reset.call(60.0)
	e._hop()
	await wait(0.36)
	await shot("fa_4_knives")
	await wait(0.5)
	ok["羽のナイフが当たる"] = p.hp < 100.0
	print("FIEND ナイフ=", 100.0 - p.hp)
	reset.call(90.0)
	e._set_mode("vanish")
	await wait(0.4)
	ok["消える"] = not e.visuals.visible
	await wait(0.2)
	await shot("fa_5_vanish")
	await wait(0.35)
	ok["うしろに出る"] = e.visuals.visible and e.global_position.x < p.global_position.x and e._mode == "back"
	await wait(0.2)
	await shot("fa_6_back")
	await wait(0.2)
	ok["うしろから刺す"] = p.hp < 100.0
	print("FIEND 刺す=", 100.0 - p.hp)
	# 20秒 放っておく（技が4つ出そろわなければ 60秒まで）：技がまざる、下に落ちない
	p._invincible = 9999.0
	e._calm(0.2)
	e.leash = 500.0
	var seen := {}
	for k in 3600:
		if k > 1200 and seen.size() >= 4:
			break
		await get_tree().physics_frame
		if e._mode != "": seen[e._mode] = seen.get(e._mode, 0) + 1
	print("FIEND 刺客の技 ", seen, " y=", e.global_position.y - p.global_position.y)
	ok["技が まざる"] = seen.size() >= 4 and absf(e.global_position.y - p.global_position.y) < 80.0
	for k in 300:      # 消えている間は斬れない
		if e.visuals.visible and e._mode != "vanish":
			break
		await get_tree().physics_frame
	e.take_hit(9999.0, x0)
	await wait(0.6)
	await shot("fa_7_dead")
	ok["たおれる"] = e.state == Enemy.State.DEAD
	_report("feather_assassin", ok)


## すばやい敵のテストで使う：主人公のとなりに もどす
func _swift_reset(p: Player, e: SwiftFoe, gap: float) -> void:
	e._calm(99.0)
	e.global_position = p.global_position + Vector2(gap, -1)
	e.velocity = Vector2.ZERO
	e._face()
	p._enter(Player.State.FREE) if p.has_method("_enter") else null
	p.hp = 100.0
	p._invincible = 0.0


## 波乗りの双剣士
func surf_duelist() -> void:
	var a: Array = await _w3_spawn("w2_duelist", 120.0)
	var p: Player = a[0]
	var e: SurfDuelist = a[1]
	var ok := {}
	e._enter(Enemy.State.CHASE)
	e._cooldown = 99.0
	await wait(0.4)
	await shot("sd_0_walk")
	_swift_reset(p, e, 50.0)
	e._combo()
	await wait(0.2)
	await shot("sd_1_cut")
	await wait(1.2)
	print("FIEND 連続斬り=", 100.0 - p.hp)
	ok["連続斬りが当たる"] = p.hp < 100.0
	_swift_reset(p, e, 34.0)
	p._set_facing(1)
	e._set_mode("parry")
	await wait(0.2)
	await shot("sd_2_parry")
	var h := e.hp
	await tap("attack", 0.05)
	await wait(0.2)
	ok["受け流す"] = e._mode == "riposte" and e.hp == h
	await wait(0.12)
	await shot("sd_3_riposte")
	await wait(0.2)
	ok["突きかえしが当たる"] = p.hp < 100.0
	print("FIEND 突きかえし=", 100.0 - p.hp)
	_swift_reset(p, e, 40.0)
	e._set_mode("parry")
	await wait(0.1)
	Game.magic_hit = true
	e.take_hit(10.0, p.global_position.x)
	Game.magic_hit = false
	ok["魔法で くずれる"] = e.state == Enemy.State.HURT
	_swift_reset(p, e, 130.0)
	e._surf()
	await wait(0.62)
	await shot("sd_4_surf")
	await wait(0.6)
	ok["波のりが当たる"] = p.hp < 100.0
	print("FIEND 波のり=", 100.0 - p.hp)
	_swift_reset(p, e, 110.0)
	e._leap()
	await wait(0.72)
	await shot("sd_5_leap")
	await wait(0.4)
	await shot("sd_6_land")
	ok["たたきつけが当たる"] = p.hp < 100.0
	print("FIEND たたきつけ=", 100.0 - p.hp)
	p._invincible = 9999.0
	_swift_reset(p, e, 90.0)
	p._invincible = 9999.0
	e._cooldown = 0.2
	e.leash = 500.0
	var seen := {}
	for k in 1500:
		await get_tree().physics_frame
		if e._mode != "": seen[e._mode] = seen.get(e._mode, 0) + 1
	print("FIEND 双剣士の技 ", seen)
	ok["技が まざる"] = seen.size() >= 3 and absf(e.global_position.y - p.global_position.y) < 80.0
	e.take_hit(9999.0, p.global_position.x) if e._mode != "parry" else e.take_hit(9999.0, e.global_position.x - e.facing * 5.0)
	await wait(0.6)
	await shot("sd_7_dead")
	ok["たおれる"] = e.state == Enemy.State.DEAD
	_report("surf_duelist", ok)


## 木の葉の狩人
func leaf_hunter() -> void:
	var a: Array = await _w3_spawn("w3_hunter", 140.0)
	var p: Player = a[0]
	var e: LeafHunter = a[1]
	var ok := {}
	e._enter(Enemy.State.CHASE)
	e._cooldown = 99.0
	e._gone_wait = 99.0
	await wait(0.3)
	await shot("lh_0_run")
	_swift_reset(p, e, 130.0)
	e._aim_at(3)
	await wait(0.46)
	ok["矢の合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await shot("lh_1_draw")
	await wait(0.3)
	await shot("lh_2_arrow")
	await wait(1.2)
	ok["矢が当たる"] = p.hp < 100.0
	print("FIEND 矢=", 100.0 - p.hp)
	_swift_reset(p, e, 40.0)
	e._blades()
	await wait(0.29)
	await shot("lh_3_blade")
	await wait(0.6)
	ok["弓の刃が当たる"] = p.hp < 90.0
	print("FIEND 刃=", 100.0 - p.hp)
	_swift_reset(p, e, 110.0)
	e._leap()
	await wait(0.58)
	await shot("lh_4_air")
	await wait(0.7)
	ok["空からの矢が当たる"] = p.hp < 100.0
	print("FIEND 空の矢=", 100.0 - p.hp)
	_swift_reset(p, e, 70.0)
	e._vanish("split")
	await wait(0.55)
	ok["消える"] = not e.visuals.visible
	await shot("lh_5_gone")
	await wait(0.6)
	await shot("lh_6_split")
	var copies := get_tree().get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return n is LeafHunter and n.is_copy)
	ok["分身が出る"] = copies.size() == 1
	if copies.size() == 1:
		copies[0].take_hit(5.0, p.global_position.x)
		await wait(0.1)
		ok["にせものは 斬ると ちる"] = not is_instance_valid(copies[0])
	p._invincible = 9999.0
	await wait(1.5)
	_swift_reset(p, e, 100.0)
	p._invincible = 9999.0
	e._gone_wait = 0.0
	e._cooldown = 0.2
	e.leash = 500.0
	var seen := {}
	for k in 1500:
		await get_tree().physics_frame
		if e._mode != "": seen[e._mode] = seen.get(e._mode, 0) + 1
	print("FIEND 狩人の技 ", seen)
	ok["技が まざる"] = seen.size() >= 3 and absf(e.global_position.y - p.global_position.y) < 90.0
	e._show_self(true)
	e._calm(9.0)
	e.take_hit(9999.0, p.global_position.x)
	await wait(0.6)
	await shot("lh_7_dead")
	ok["たおれる"] = e.state == Enemy.State.DEAD
	_report("leaf_hunter", ok)


## 海鳴りの剣聖（沈んだ町の中ボス）
func tide_saint() -> void:
	var a: Array = await _w3_spawn("w2_den_boss", 120.0)
	var p: Player = a[0]
	var e: TideSaint = a[1]
	var ok := {}
	await wait(0.3)
	await shot("ts2_0_idle")
	e._storm_wait = 99.0
	_swift_reset(p, e, 100.0)
	e._iai(1, 0.3)
	await wait(0.25)
	await shot("ts2_1_ready")
	await wait(0.3)
	await shot("ts2_2_line")
	await wait(0.25)
	await shot("ts2_3_cut")
	ok["居合が当たる"] = p.hp < 100.0
	ok["居合で 通りぬける"] = e.global_position.x < p.global_position.x
	print("FIEND 居合=", 100.0 - p.hp)
	await wait(0.4)
	_swift_reset(p, e, 100.0)
	e._iai(1, 0.1)
	await wait(0.4)
	p.global_position.y -= 70.0
	p.velocity.y = -60.0
	await wait(0.25)
	ok["とべば 居合は当たらない"] = p.hp == 100.0
	await wait(1.0)
	_swift_reset(p, e, 50.0)
	e._combo()
	await wait(0.26)
	await shot("ts2_4_combo")
	await wait(0.92 + e._side_t)
	ok["最後は赤"] = e._hits[3][5]
	await wait(0.5)
	print("FIEND 四連=", 100.0 - p.hp)
	ok["四連が当たる"] = p.hp < 70.0
	_swift_reset(p, e, 38.0)
	p._set_facing(1)
	e._set_mode("parry")
	await wait(0.2)
	await shot("ts2_5_parry")
	var h := e.hp
	await tap("attack", 0.05)
	await wait(0.22)
	ok["受け流す"] = e._mode == "riposte" and e.hp == h
	await wait(0.3)
	ok["突きかえしが当たる"] = p.hp < 100.0
	print("FIEND 突きかえし=", 100.0 - p.hp)
	_swift_reset(p, e, 120.0)
	e._set_mode("wave")
	await wait(0.6)
	await shot("ts2_6_wave")
	await wait(1.0)
	ok["波の刃が当たる"] = p.hp < 100.0
	print("FIEND 波の刃=", 100.0 - p.hp)
	_swift_reset(p, e, 90.0)
	e._n = 0
	e._set_mode("leap")
	e._n = 0
	await wait(1.0)
	await shot("ts2_7_leap")
	await wait(0.75)
	await shot("ts2_8_land")
	ok["落月が当たる"] = p.hp < 100.0
	print("FIEND 落月=", 100.0 - p.hp)
	await wait(1.0)
	_swift_reset(p, e, 90.0)
	e.phase = 2
	e._n = 0
	e._set_mode("storm", "ready")
	await wait(2.3)
	ok["千本で 消える"] = not e.visuals.visible
	await shot("ts2_9_storm")
	await wait(3.1)
	await shot("ts2_a_kneel")
	ok["ひざをつく"] = e._mode == "kneel" and e._bonus > 1.5
	print("FIEND 千本（立ちっぱなし）=", 100.0 - p.hp)
	# 40秒：技がまざる・部屋から消えない
	p._invincible = 9999.0
	_swift_reset(p, e, 90.0)
	p._invincible = 9999.0
	e._cooldown = 0.2
	e._storm_wait = 4.0
	var seen := {}
	for k in 2400:
		await get_tree().physics_frame
		if e._mode != "": seen[e._mode] = seen.get(e._mode, 0) + 1
	print("FIEND 剣聖の技 ", seen)
	ok["技が まざる"] = seen.size() >= 5 and absf(e.global_position.y - p.global_position.y) < 140.0
	e._calm(9.0)
	await wait(0.6)
	e.take_hit(99999.0, p.global_position.x)
	await wait(0.9)
	await shot("ts2_b_dead")
	ok["たおれる"] = e.state == Enemy.State.DEAD
	_report("tide_saint", ok)


## 沈んだ町の わき道の部屋で、剣聖と40秒（部屋の外へ出ない・床から落ちない）
func den_fight() -> void:
	Enemy.wits_on = true
	Game.new_game()
	Game.seen_intro = []
	Game.level_path = "res://scenes/levels/w2_3_town.tscn"
	get_tree().change_scene_to_file(Game.level_path)
	await wait(1.5)
	var e := get_tree().current_scene.find_children("*", "TideSaint", true, false)
	if e.is_empty():
		print("FIEND 部屋がまだ無い")
		get_tree().quit()
		return
	var b: TideSaint = e[0]
	var p := player()
	p._invincible = 9999.0
	p.global_position = b.global_position + Vector2(-120, 0)
	await wait(0.5)
	b.hp = b.max_hp * 0.5
	var lo := 9e9
	var hi := -9e9
	var top := 9e9
	var y0 := b.global_position.y
	var seen := {}
	for k in 2400:
		await get_tree().physics_frame
		p.hp = 100.0
		lo = minf(lo, b.global_position.x - b.home.x)
		hi = maxf(hi, b.global_position.x - b.home.x)
		top = minf(top, b.global_position.y - y0)
		if k % 500 == 100: p.velocity = Vector2(200.0, -200.0)
		if k % 300 == 200: p._start_attack("use")
		if b._mode != "": seen[b._mode] = seen.get(b._mode, 0) + 1
		if k == 700: await shot("df_0")
		if k == 1300: await shot("df_1")
	print("FIEND 部屋で ", seen, " 横=", lo, "〜", hi, " 上=", top, " 下=", b.global_position.y - y0, " HP=", b.max_hp)
	_report("den_fight", {"床にいる": absf(b.global_position.y - y0) < 130.0, "部屋の中": lo > -420.0 and hi < 220.0, "技が まざる": seen.size() >= 5})


## 見本の動画用：ステージの中で 敵1体と戦うところを、5コマごとに画像にする。使い方：reel シーン名 敵のファイル名 秒数 残すHP（0〜1）
## 主人公は 合図の光で ころがり、すきを見て斬る（かんたんな自動操作）。画像は /tmp/shots/reel_番号.png
func reel() -> void:
	Enemy.wits_on = true
	var args := OS.get_cmdline_user_args()
	Game.new_game()
	Game.seen_intro = []
	Game.level_path = "res://scenes/levels/%s.tscn" % args[1]
	get_tree().change_scene_to_file(Game.level_path)
	await wait(1.5)
	var p := player()
	var b: Enemy = null
	var spot: Enemy = null
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e.scene_file_path.get_file() == args[2] + ".tscn" and b == null:
			b = e
		elif spot == null and not e is Boss and not e.flying and e.is_on_floor() and e._ground_ahead(-1.0, 150.0) and e._ground_ahead(1.0, 150.0) and e._ground_ahead(-1.0, 75.0) and e._ground_ahead(1.0, 75.0):
			spot = e
	if b == null:
		b = (load("res://scenes/enemies/%s.tscn" % args[2]) as PackedScene).instantiate()
		b.position = spot.position
		spot.get_parent().add_child(b)
	for n in get_tree().get_nodes_in_group("enemies"):
		if n != b:
			n.queue_free()
	await wait(0.2)
	p.global_position = b.global_position + Vector2(-110, -2)
	b._enter(Enemy.State.CHASE)
	b._cooldown = 0.5
	b.max_hp = 700.0
	b.hp = 700.0 * float(args[4]) if args.size() > 4 else 700.0
	await wait(3.2 if args[2] == "w2_den_boss" else 0.4)
	var told := false
	for k in int(float(args[3]) * 12.0):
		for j in 5:
			var hot := b._tell() > 0.05
			var gap := b.global_position.x - p.global_position.x
			if hot and not told and absf(gap) < 190.0 and randf() < 0.75:
				p._set_facing(1 if gap > 0.0 else -1)
				tap("roll", 0.05)
			elif p.state == Player.State.FREE and not hot and absf(gap) < 52.0 and randf() < 0.1 and not (b as SwiftFoe)._mode == "parry":
				p._set_facing(1 if gap > 0.0 else -1)
				tap("attack", 0.05)
			elif p.state == Player.State.FREE and not hot and absf(gap) > 48.0 and absf(gap) < 110.0:
				p.global_position.x += signf(gap) * 1.4
			told = hot
			p.stamina = 100.0
			p.hp = maxf(p.hp, 45.0)
			await get_tree().physics_frame
		RenderingServer.render_loop_enabled = true
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		get_viewport().get_texture().get_image().save_png(out + "reel_%s_%03d.png" % [args[2], k])
	get_tree().quit()


## 頭の上の「技の名前」の札（案C）：よけ方は はじめてだけ・画面の中におさまる・敵が消えると消える
func skill_tag() -> void:
	Game.new_game()
	Game.seen_intro = []
	SkillTag.told.clear()
	var ok := {}
	await load_stage(5, 5)
	var p := player()
	var b := get_tree().get_first_node_in_group("boss") as FirstKing
	var gate := get_tree().get_first_node_in_group("boss_gates")
	await tele(31, 116.8)
	await wait(0.4)
	gate.interact(p)
	await wait(1.6)
	p._invincible = 9999.0
	b.phase = 3
	b.global_position.x = p.global_position.x + 60.0
	b._start_move("float")
	await wait(0.5)
	var tag := SkillTag._now
	await shot("st_1_first")
	ok["名前が出る"] = tag._tags.size() == 1
	ok["はじめては よけ方も"] = tag._hint_t < 1.0 and tag._hint.size() >= 1
	await wait(5.0)
	ok["あとで消える"] = tag._hint_t > SkillTag.HINT_TIME
	b.global_position.x = (b.arena_left + b.arena_right) * 0.5
	p.global_position.x = b.global_position.x - 90.0
	await wait(0.3)
	tag._last.clear()
	b._cooldown = 9.0
	b.call_out("つららの雨", "床の輪が出ない すきまへ", Color(0.7, 0.9, 1.0))
	await wait(0.4)
	await shot("st_2_second")
	ok["2回目は 名前だけ"] = tag._tags.size() == 1 and tag._hint_t > SkillTag.HINT_TIME
	await wait(2.0)
	b.call_out("見切られている", "遠くからの攻撃を つづけると効きにくい。近づいて 変化をつけよう", Color(1.0, 0.8, 0.5))
	await wait(0.6)
	await shot("st_3_long")
	b.hp = 1.0
	b.take_hit(99999.0, p.global_position.x)
	while b.state != Enemy.State.DEAD:
		b.take_hit(99999.0, p.global_position.x)
		await wait(0.05)
	await wait(2.0)
	ok["たおすと 引っこむ"] = tag._tags.is_empty() and tag._hint_t >= SkillTag.HINT_TIME
	# 全部の説明が 3行・14文字いないに おさまる
	var bad: Array = []
	var rule := RegEx.create_from_string('call_out\\("([^"]*)", "([^"]*)"')
	for f in DirAccess.get_files_at("res://scripts/enemies"):
		if f.ends_with(".gd") and f != "skill_tag.gd":
			for m in rule.search_all(FileAccess.get_file_as_string("res://scripts/enemies/" + f)):
				var lines := tag._wrap(m.get_string(2))
				if lines.size() > 3 or lines.any(func(l: String) -> bool: return l.length() > SkillTag.HINT_CHARS) or m.get_string(1).length() > 13:
					bad.append([f, m.get_string(1), lines])
	print("FIEND 長すぎる=", bad)
	ok["文字の長さ"] = bad.is_empty()
	_report("skill_tag", ok)


## 「技の名前」の札の写真：ステージの中のふつうの敵で。例：skill_tag_look stage1_forest crawler 技の名前 よけ方
func skill_tag_look() -> void:
	var args := OS.get_cmdline_user_args()
	Game.new_game()
	Game.seen_intro = []
	Game.level_path = "res://scenes/levels/%s.tscn" % args[1]
	get_tree().change_scene_to_file(Game.level_path)
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e.scene_file_path.get_file() == args[2] + ".tscn":
			p.global_position = e.global_position + Vector2(-60, -4)
			p.camera.reset_smoothing()
			await wait(3.6)
			e.call_out(args[3], args[4], Color(1.0, 0.75, 0.6))
			await wait(0.6)
			break
	await shot("sl_" + args[2])
	get_tree().quit()


## 敵の名前とHPバーの写真：例 name_look stage2_castle soldier
func name_look() -> void:
	var args := OS.get_cmdline_user_args()
	Game.new_game()
	Game.seen_intro = []
	Game.level_path = "res://scenes/levels/%s.tscn" % args[1]
	get_tree().change_scene_to_file(Game.level_path)
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e.scene_file_path.get_file() == args[2] + ".tscn":
			p.global_position = e.global_position + Vector2(-70, -4)
			p.camera.reset_smoothing()
			break
	await wait(3.4)
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if absf(e.global_position.x - p.global_position.x) < 300.0:
			e.hp = e.max_hp * 0.6
			e._bar_time = 4.0
	await wait(0.1)
	await shot("nl_%s_%s" % [args[1], args[2]])
	get_tree().quit()


## 敵の名前の小さな字：全部の敵の名前の字がそろっているか（足りなければ python3 tools/art/small_font.py）
func enemy_names() -> void:
	var lost := {}
	var n := 0
	var dirs := ["res://scenes/enemies/", "res://scenes/levels/"]
	var rule := RegEx.create_from_string('display_name = "([^"]*)"')
	for dir: String in dirs:
		for f in DirAccess.get_files_at(dir):
			for m in rule.search_all(FileAccess.get_file_as_string(dir + f)):
				n += 1
				for ch in "古強者の" + m.get_string(1):
					if ch != " " and not Enemy.SMALL.has_char(ch.unicode_at(0)):
						lost[ch] = f
	print("FIEND 名前=", n, " 足りない字=", lost)
	_report("enemy_names", {"字がそろっている": n > 50 and lost.is_empty()})


## 階段と坂：敵を上（下）に、主人公を下（上）に置いて、歩いて来られるか。例：foe_slopes stage2_castle
func foe_slopes() -> void:
	var args := OS.get_cmdline_user_args()
	Game.new_game()
	Game.seen_intro = []
	Game.level_path = "res://scenes/levels/%s.tscn" % args[1]
	get_tree().change_scene_to_file(Game.level_path)
	await wait(1.0)
	var p := player()
	p._invincible = 99999.0
	var kinds := {}
	var spots: Array = []
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e is Boss or e.flying or e.souls == 0:
			continue
		if not kinds.has(e.scene_file_path):
			kinds[e.scene_file_path] = e.scene_file_path
		if e.is_on_floor() and spots.size() < 40:
			for dir: float in [-1.0, 1.0]:
				var a := _slope_find(e, dir)
				if not a.is_empty(): spots.append(a)
	for n in get_tree().get_nodes_in_group("enemies"):
		n.queue_free()
	await wait(0.1)
	if args.size() > 2:          # 1種類だけ（名前を指定）
		kinds = {"res://scenes/enemies/%s.tscn" % args[2]: ""}
	var good := 0
	var bad := []
	seed(7)
	spots.shuffle()
	var holder: Node = get_tree().current_scene
	seed(7)
	for path: String in kinds:
		for k in mini(2, spots.size()):
			for flip in 2:
				var s: Array = spots[(k + good) % spots.size()]
				var from: Vector2 = s[flip]
				var to: Vector2 = s[1 - flip]
				var e: Enemy = (load(path) as PackedScene).instantiate()
				e.position = from + Vector2(0, -3)
				p.global_position = to + Vector2(0, -3)
				p.velocity = Vector2.ZERO
				holder.add_child(e)
				await wait(0.3)
				var start := absf(e.global_position.x - p.global_position.x)
				var best := start
				for i in 60:
					await wait(0.1)
					if args.size() > 3 and k == 0 and from.y < to.y:      # 動画用に 1コマずつ残す
						RenderingServer.render_loop_enabled = true
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png(out + "film_%02d.png" % i)
						RenderingServer.render_loop_enabled = false
					p._invincible = 99999.0
					p.global_position = to + Vector2(0, -3)
					p.velocity = Vector2.ZERO
					p.hp = 5000.0
					if not is_instance_valid(e) or best < 60.0: break
					best = minf(best, absf(e.global_position.x - p.global_position.x))
				if best < maxf(70.0, e._shortest_range() if is_instance_valid(e) and not e.attacks.is_empty() else 0.0) or (is_instance_valid(e) and e.keep_distance > 0.0):
					good += 1
				else:
					bad.append("%s %s 高さ%d 近づいた%d→%d 状態%s" % [path.get_file(), "下り" if from.y < to.y else "上り", absf(from.y - to.y), start, best, e.state if is_instance_valid(e) else -1])
				if best < 70.0 and is_instance_valid(e):
					# 坂のとちゅうで立っていても、攻撃がとどくか
					p._invincible = 0.0
					if k == 0 and flip == 0: await shot("slope_" + path.get_file().get_basename())
					var hurt := false
					for i in 80:
						await wait(0.1)
						if p.hp < 5000.0 or Enemy.holder != null: hurt = true
						if OS.has_environment("TRACE") and i % 4 == 0: print("FIEND t ", i, " ", (e.global_position - p.global_position).round(), " ", e.sprite.animation, " st=", e.state, " cd=%.1f" % e._cooldown, " inv=%.1f" % p._invincible, " p=", p.state)
						if hurt or not is_instance_valid(e): break
					if not hurt: print("FIEND 位置 ", path.get_file(), " 敵−主人公=", (e.global_position - p.global_position).round(), " ", e.sprite.animation, " to=", to, " mode=", e.get("_mode"), " slope=", from)
					if not hurt: bad.append("%s 攻撃が あたらない %s" % [path.get_file(), "下り" if from.y < to.y else "上り"])
					Enemy.holder = null
					p.hp = 5000.0
					p._invincible = 99999.0
				if is_instance_valid(e): e.queue_free()
				await wait(0.05)
	print("FIEND foe_slopes ", args[1], " 坂=", spots.size(), " できた=", good, " だめ=", bad.size())
	for b: String in bad:
		print("FIEND 止まった ", b)
	get_tree().quit()


## 敵の近くの、高さが28〜100ちがう地続きの2か所（上、下）
func _slope_find(e: Enemy, dir: float) -> Array:
	var space := e.get_world_2d().direct_space_state
	var at := e.global_position
	var line: Array = [at]
	for i in 60:
		var q := PhysicsRayQueryParameters2D.create(at + Vector2(dir * 6.0, -12), at + Vector2(dir * 6.0, 14), 1)
		q.hit_from_inside = true
		var h := space.intersect_ray(q)
		if h.is_empty() or h.normal == Vector2.ZERO: break
		at = h.position
		line.append(at)
	for i in line.size():
		for j in range(i + 16, mini(i + 25, line.size())):
			if absf(line[i].y - line[j].y) > 28.0:
				return [line[i], line[j]]
	return []


# ---------- 魔法を使う敵3種 ----------
func _caster_room(who: String, gap: float, level := "") -> Array:
	var a: Array = await _w3_spawn(who, gap)
	if level != "":
		Game.level_path = "res://scenes/levels/%s.tscn" % level      # 技の強さだけ そのステージにする
	return a


## 血糸の看護尼
func blood_nurse() -> void:
	var a: Array = await _caster_room("nurse", 150.0)
	var p: Player = a[0]
	var e: BloodNurse = a[1]
	var ok := {}
	var s: Enemy = load("res://scenes/enemies/soldier.tscn").instantiate()
	s.position = p.global_position + Vector2(85, -2)
	get_tree().current_scene.add_child(s)
	await wait(0.2)
	s.max_hp = 1000.0
	s.hp = 400.0
	s._cooldown = 99.0
	s.set_physics_process(false)
	e._heal_wait = 0.0
	e._enter(Enemy.State.CHASE)
	await wait(1.0)
	ok["糸をつなぐ"] = get_tree().get_nodes_in_group("blood_threads").size() == 1
	await shot("bn_0_heal")
	await wait(1.0)
	ok["狂い血"] = s.has_meta("frenzy") and s.power > 1.3
	ok["仲間のHPがもどる"] = s.hp > 440.0
	print("FIEND 回復=", s.hp - 400.0)
	var t: BloodThread = get_tree().get_first_node_in_group("blood_threads")
	ok["糸は斬れる当たり判定"] = t != null and t.collision_layer == 4
	if t != null:
		t.take_hit(20.0, p.global_position.x)
	await wait(0.1)
	ok["糸を斬ると止まる"] = e.state == Enemy.State.HURT and get_tree().get_nodes_in_group("blood_threads").is_empty() and e._heal_wait > 4.0
	await shot("bn_1_cut")
	s.queue_free()
	await wait(0.2)
	_swift_reset(p, e, 45.0)
	e._thrust()
	await wait(0.2)
	ok["突きの合図は黄"] = e._tell() > 0.0 and not e._tell_red()
	await wait(0.23)
	await shot("bn_2_thrust")
	ok["突きが当たる"] = p.hp < 100.0
	await wait(1.6)
	_swift_reset(p, e, 130.0)
	e._throw()
	await wait(0.75)
	await shot("bn_3_throw")
	await wait(0.7)
	ok["針が当たる"] = p.hp < 100.0
	_swift_reset(p, e, 60.0)
	e.hp = 5.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.7)
	await shot("bn_4_dead")
	ok["たおせる"] = e.state == Enemy.State.DEAD
	_report("blood_nurse", ok)


## 門を背おう召喚士
func gate_summoner() -> void:
	var a: Array = await _caster_room("summoner", 150.0, "stage4_cathedral")
	var p: Player = a[0]
	var e: GateSummoner = a[1]
	var ok := {}
	_swift_reset(p, e, 150.0)
	p._invincible = 9999.0
	e._ring()
	await wait(0.6)
	await shot("gs_0_ring")
	e.take_hit(10.0, p.global_position.x)
	ok["鳴らしている間に斬ると しまる"] = e.state == Enemy.State.HURT and e._call_wait > 3.0
	await wait(1.5)
	ok["とめたら 影は出ない"] = get_tree().get_nodes_in_group("gate_shades").is_empty()
	_swift_reset(p, e, 150.0)
	p._invincible = 9999.0
	e._ring()
	await wait(1.6)
	await shot("gs_1_open")
	var list := get_tree().get_nodes_in_group("gate_shades")
	ok["影が2体"] = list.size() == 2
	await wait(1.0)
	await shot("gs_2_shades")
	e._cooldown = 0.0
	e._call_wait = 0.0
	await wait(0.3)
	ok["2体いる間は 呼ばない"] = e._mode != "ring"
	var was := e.hp
	e.take_hit(10.0, p.global_position.x)
	ok["影の守り"] = was - e.hp < 4.0 and e.state != Enemy.State.HURT
	_swift_reset(p, e, 40.0)
	e._bash()
	p.hp = 100.0
	await wait(0.95)
	ok["鈴でなぐる"] = p.hp < 100.0
	for s in list:
		if is_instance_valid(s): s.set_physics_process(false)
	_swift_reset(p, e, 140.0)
	e._set_mode("souls_", "ring")
	e._hits = [[0.6, 1.0, 0.0, 0.0, 0.0, false]]
	await wait(1.1)
	await shot("gs_3_souls")
	ok["魂がとぶ"] = not get_tree().get_nodes_in_group("magic_orbs").is_empty()
	await wait(2.0)
	ok["魂が当たる"] = p.hp < 100.0
	e.hp = 5.0
	p._invincible = 9999.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.3)
	await shot("gs_4_dead")
	ok["本人を倒すと 影も消える"] = list.all(func(s) -> bool: return not is_instance_valid(s) or s.state == Enemy.State.DEAD)
	_report("gate_summoner", ok)


## 三つ火の魔導師。rank ごとに 全部の魔法を1回ずつ
func fire_mage() -> void:
	var rank := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 1
	var a: Array = await _caster_room(["mage", "w2_mage", "w3_mage"][rank - 1], 140.0)
	var p: Player = a[0]
	var e: ThreeFireMage = a[1]
	var ok := {}
	for step: int in [0, 5]:
		e._step = step
		var book := {}
		for s in e._book():
			book[s] = true
		for s: String in book:
			_swift_reset(p, e, 140.0)
			await wait(0.05)
			p.hp = 400.0
			e._combo = 0
			e._cast(s)
			await wait(0.55)
			if step == 5:
				await shot("fm%d_%s_a" % [rank, s])
				ok[s + " の合図"] = e._tell() > 0.0 and e._tell_red() == bool(ThreeFireMage.SPELLS[s][3])
			await wait(0.55 if s in ["ball", "fan", "spikes"] else 0.95)
			if step == 5:
				await shot("fm%d_%s_b" % [rank, s])
			await wait(2.4)
			ok["%s が当たる（%d）" % [s, step]] = p.hp < 400.0
			print("FIEND ", rank, "-", step, " ", s, "=", 400.0 - p.hp)
	_swift_reset(p, e, 140.0)
	p._invincible = 9999.0
	e._ward = 3
	e._combo = 1
	e._cast("ball")
	await wait(0.2)
	e.take_hit(4.0, p.global_position.x)
	ok["守りの火で ひるまない"] = e._ward == 2 and e.state == Enemy.State.SPECIAL
	await shot("fm%d_ward" % rank)
	await wait(2.0)
	ok["つづけて唱える"] = e._combo == 0 and e._last != "ball"
	e.take_hit(4.0, p.global_position.x)
	e.take_hit(4.0, p.global_position.x)
	ok["守りを消すと よろける"] = e._ward == 0 and e.state == Enemy.State.HURT
	await wait(1.6)
	ok["そのあと消える"] = e._mode == "gone"
	await wait(3.0)
	_swift_reset(p, e, 140.0)
	p._invincible = 9999.0
	e._ward = 0
	e._ward_t = 99.0
	e._cast("ball")
	await wait(0.3)
	e._steady = 0.0
	e.take_hit(20.0, p.global_position.x, 9.0)
	for o in get_tree().get_nodes_in_group("magic_orbs"): o.free()
	await wait(1.0)
	ok["唱えている間に斬ると 魔法は出ない"] = get_tree().get_nodes_in_group("magic_orbs").is_empty()
	_swift_reset(p, e, 30.0)
	e._fled = false
	e._gone_wait = 0.0
	e._cooldown = 1.0
	await wait(0.4)
	ok["近づくと消える"] = not e.visuals.visible
	await wait(0.7)
	ok["はなれた所に出る"] = e.visuals.visible and absf(e.global_position.x - p.global_position.x) > 55.0
	_swift_reset(p, e, 45.0)
	e._swing()
	await wait(0.5)
	await shot("fm%d_slash" % rank)
	await wait(0.3)
	ok["杖が当たる"] = p.hp < 100.0
	e.hp = 5.0
	e.take_hit(50.0, p.global_position.x)
	await wait(0.7)
	await shot("fm%d_dead" % rank)
	ok["たおせる"] = e.state == Enemy.State.DEAD
	_report("fire_mage", ok)


# ---------- 骸骨・オーク・トロールの なかま（第2・第3ワールド） ----------
## 「fiend_moves w2_fiend」のように 名前をつけると、その なかまで同じテストをする
func _kin(first: String) -> String:
	var a := OS.get_cmdline_user_args()
	return a[1] if a.size() > 1 else first


## なかまだけの技：とげ走り・波の刃・百の叫び・ゆりもどし
func kin_moves() -> void:
	var w := int(_kin("2"))
	var ok := {}
	var a: Array = await _w3_spawn("w%d_orc" % w, 150.0)
	var p: Player = a[0]
	var o: ButcherOrc = a[1]
	o._calm(99.0)
	o._hook_cool = 99.0
	await wait(0.1)
	o.set("move_speed", 0.0)
	p.global_position.x = o.global_position.x - 125.0
	o._set_facing(-1)
	p.hp = 100.0
	p._invincible = 0.0
	o._start_attack(o.attacks[0])
	await wait(0.85)
	await shot("kin%d_orc" % w)
	await wait(0.6)
	ok["たたき切りの先まで とどく"] = p.hp < 100.0
	print("FIEND オークの波=", 100.0 - p.hp)
	p._invincible = 9999.0
	o.queue_free()
	await wait(0.8)
	var t: GraveTroll = load("res://scenes/enemies/w%d_troll.tscn" % w).instantiate()
	t.position = p.global_position + Vector2(230, -4)
	get_tree().current_scene.add_child(t)
	await wait(0.2)
	t.move_speed = 0.0
	t._calm(99.0)
	t._throw_cool = 99.0
	t._set_facing(-1)
	await wait(0.3)
	await shot("kin%d_troll_idle" % w)
	t._start_attack(t.attacks[0])
	await wait(0.7)
	var n := get_tree().get_nodes_in_group("enemy_shots").size()
	await wait(0.55)
	await shot("kin%d_troll_slam" % w)
	ok["衝撃波が2回"] = n == 2 and get_tree().get_nodes_in_group("enemy_shots").size() >= 3
	await wait(1.6)
	await shot("kin%d_troll_spike" % w)
	t._calm(99.0)
	t._set_mode("take")
	await wait(0.95)
	ok["まとめて投げる"] = get_tree().get_nodes_in_group("enemy_shots").size() == w
	await shot("kin%d_troll_throw" % w)
	t.queue_free()
	await wait(0.8)
	var e: SkeletonFiend = load("res://scenes/enemies/w%d_fiend.tscn" % w).instantiate()
	e.position = p.global_position + Vector2(130, -4)
	get_tree().current_scene.add_child(e)
	await wait(0.3)
	e._wake()
	e.max_hp = 5000.0
	e.hp = 5000.0
	await wait(0.2)
	await shot("kin%d_fiend_idle" % w)
	for at in e.attacks:
		if at.anim == "pounce":
			e._start_attack(at)
	var jumps := 0
	var was := ""
	for i in 260:
		await get_tree().physics_frame
		if e._mode == "air" and was != "air":
			jumps += 1
		was = e._mode
		if e._mode == "stuck":
			break
	ok["とびかかりの回数"] = jumps == w - 1
	await wait(0.55)
	await shot("kin%d_fiend_spikes" % w)
	ok["とげが走る"] = get_tree().get_nodes_in_group("frost_spikes").size() >= 2
	_report("kin_moves", ok)


## 敵の絵を ならべて見る：foe_row 場面 敵1 敵2 …（動きは止める。名前のうしろに :動き:コマ をつけると、その姿）
func foe_row() -> void:
	var args := OS.get_cmdline_user_args()
	Game.new_game()
	Game.seen_intro = []
	Game.level_path = "res://scenes/levels/%s.tscn" % args[1]
	get_tree().change_scene_to_file(Game.level_path)
	await wait(4.6)
	var p := player()
	p.global_position.x += 190.0
	p._invincible = 9999.0
	for n in get_tree().get_nodes_in_group("enemies"):
		n.queue_free()
	var x := -150.0
	for a in args.slice(2):
		var w := a.split(":")
		var e: Enemy = load("res://scenes/enemies/%s.tscn" % w[0]).instantiate()
		var wide: float = {"troll": 62.0, "boss_grave_wolf": 90.0, "boss_red_wolf": 90.0, "crow": 26.0}.get(w[0], 40.0)
		x += wide * 0.6
		e.position = p.global_position + Vector2(x, -60 if e.flying else -1)
		x += wide * 0.6
		get_tree().current_scene.add_child(e)
		await wait(0.02)
		e.set_physics_process(false)
		if w.size() > 1:
			e.sprite.play(w[1])
			e.sprite.frame = int(w[2])
		e.sprite.pause()
	await wait(0.3)
	await shot("row_" + args[2].get_slice(":", 0))
	get_tree().quit()


## 立つ・歩く絵の足の底が、体の当たりの四角の下の線（＝地面）に来ているか。＋＝地面より下、−＝浮いている（ゲームの1ドットの単位）
func feet_line() -> void:
	for n: String in ["skeleton", "skeleton_fiend", "orc", "archer", "troll", "crawler", "hand", "wolf", "spider", "boss_grave_wolf", "boss_red_wolf"]:
		var e: Enemy = load("res://scenes/enemies/%s.tscn" % n).instantiate()
		get_tree().current_scene.add_child(e)
		await get_tree().process_frame
		var line := GroundShadows.foot_box(e).position.y
		var out := "FIEND 足 %s " % n
		for a: String in ["idle", "walk", "attack", "turn", "death"]:
			if not e.sprite.sprite_frames.has_animation(a):
				continue
			var lo := 99.0
			var hi := -99.0
			for i in e.sprite.sprite_frames.get_frame_count(a):
				var tex := e.sprite.sprite_frames.get_frame_texture(a, i) as AtlasTexture
				var y := tex.margin.position.y + tex.region.size.y + e.sprite.offset.y - (tex.get_size().y * 0.5 if e.sprite.centered else 0.0)
				var g := (e.sprite.global_transform * Vector2(0.0, y)).y - line
				lo = minf(lo, g)
				hi = maxf(hi, g)
			out += " %s %.1f〜%.1f" % [a, lo, hi]
		print(out)
		e.queue_free()
	get_tree().quit()


## 敵の動きを、ゲームの中で記録する（右に立つ → 左へ回る。ふり向きと左右の攻撃）：foe_film <ステージ> <敵のシーン> [秒]
## 画面なし：20分の1秒ごとの絵の名前と場所を /tmp/shots/film_<敵>.json に書く。画面あり：だれもいない背景を1枚だけ写す（film_bg.png）
## 2つを合わせて動く絵にするのは tools/art/monsters3d/film.py
func foe_film() -> void:
	var args := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	Game.new_game()
	Game.seen_intro = []
	Game.level_path = "res://scenes/levels/%s.tscn" % args[1]
	get_tree().change_scene_to_file(Game.level_path)
	await wait(4.6)
	var p := player()
	p.global_position.x += 190.0
	p._invincible = 9999.0
	for n in get_tree().get_nodes_in_group("enemies"):
		n.queue_free()
	await wait(1.2)
	var at := p.global_position
	var cam := get_viewport().get_canvas_transform()
	if DisplayServer.get_name() != "headless":
		p.visible = false
		await shot("film_bg")
		get_tree().quit()
		return
	var e: Enemy = load("res://scenes/enemies/%s.tscn" % args[2]).instantiate()
	e.position = at + Vector2(-70.0, -60.0 if e.flying else -1.0)
	get_tree().current_scene.add_child(e)
	if e is Boss:
		e.arena_left = at.x - 260.0
		e.arena_right = at.x + 260.0
		e.start_fight()
	var time := float(args[3]) if args.size() > 3 else 7.0
	var rows := []
	var side := 1.0
	for i in int(time * 60.0):
		if i == int(time * 30.0):
			side = -1.0
		var go := e.global_position.x + side * 50.0 - p.global_position.x
		p.global_position.x += clampf(go, -3.0, 3.0) if absf(go) > 6.0 else 0.0
		p._invincible = 9999.0
		await get_tree().physics_frame
		if i % 3 == 0:
			var row := []
			for s: AnimatedSprite2D in [e.sprite] + e.sprite.get_children().filter(func(c: Node) -> bool: return c is AnimatedSprite2D):
				if not s.is_visible_in_tree() or not s.sprite_frames.get_frame_texture(s.animation, s.frame) is AtlasTexture:
					continue
				var tex := s.sprite_frames.get_frame_texture(s.animation, s.frame) as AtlasTexture
				var g := cam * s.global_transform
				var o := s.offset - (tex.get_size() * 0.5 if s.centered else Vector2.ZERO)
				row.append([tex.atlas.resource_path, [tex.region.position.x, tex.region.position.y, tex.region.size.x, tex.region.size.y], [tex.margin.position.x + o.x, tex.margin.position.y + o.y], [g.x.x, g.x.y, g.y.x, g.y.y, g.origin.x, g.origin.y], s.animation])
			rows.append(row)
	FileAccess.open("/tmp/shots/film_%s.json" % args[2], FileAccess.WRITE).store_string(JSON.stringify({"rows": rows, "view": [get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y]}))
	print("FIEND film ", rows.size())
	get_tree().quit()


## 体そのものの危なさ：技の間だけ touch_damage が入り、終わると 0 にもどる。つかむ手は すり抜けられる
func body_danger() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.level_path = "res://scenes/levels/dev_room.tscn"
	get_tree().change_scene_to_file(Game.level_path)
	await wait(4.6)
	var p := player()
	for n in get_tree().get_nodes_in_group("enemies"):
		n.queue_free()
	var ok := 0
	var all := 0
	for row in [["wolf", "leap"], ["w2_fishman", "hold"], ["w3_thorn", "close"], ["w3_toad", "leap"]]:
		p._invincible = 9999.0
		var e: Enemy = load("res://scenes/enemies/%s.tscn" % row[0]).instantiate()
		e.position = p.global_position + Vector2(70, -4)
		get_tree().current_scene.add_child(e)
		await wait(0.3)
		var before := e.touch_damage
		if row[0] == "wolf":
			e._set_mode("leap", "leap")
		else:
			e._set_mode(row[1])
		if row[1] == "leap":
			e.velocity = Vector2(-60, -240)
		await wait(0.2)
		var during := e.touch_damage
		p._invincible = 0.0
		p.velocity = Vector2.ZERO
		var hp0 := p.hp
		p.global_position = e.global_position
		await wait(0.1)
		var hurt := p.hp < hp0
		p.hp = Game.max_hp()
		p._invincible = 9999.0
		e._calm(3.0)
		await wait(0.1)
		all += 1
		if before == 0.0 and during > 0.0 and hurt and e.touch_damage == 0.0:
			ok += 1
		else:
			print("FIEND NG %s 前=%.1f 間=%.1f 当たり=%s 後=%.1f" % [row[0], before, during, hurt, e.touch_damage])
		e.queue_free()
		await wait(0.1)
	var h: Enemy = load("res://scenes/enemies/hand.tscn").instantiate()
	h.position = p.global_position + Vector2(90, -4)
	get_tree().current_scene.add_child(h)
	await wait(0.2)
	all += 1
	ok += 1 if not h.solid_body else 0
	Enemy.holder = h
	h._update_body()
	Enemy.holder = null
	h._update_body()
	all += 1
	ok += 1 if not h.solid_body else 0
	print("FIEND body_danger %d/%d" % [ok, all])
	get_tree().quit()


## 強い敵のごほうび：はじめては経験値2倍と宝、2回目は1.5倍。騎士は回復びん、魔法使いは魔力、獣は体力。ふつうの敵には出ない
## 鍵を持つ敵：見た目・倒すと鍵が入る・2回目は出ない・穴に落ちても帰る
func key_foe() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.level_path = "res://scenes/levels/dev_room.tscn"
	get_tree().change_scene_to_file(Game.level_path)
	await wait(4.6)
	var p := player()
	for n in get_tree().get_nodes_in_group("enemies"):
		n.queue_free()
	Game.collected = []
	var ok := 0
	var all := 0
	for row in [["troll", "key_stage1_forest", false], ["jailer", "key_stage3_dungeon", true], ["ice_dragon", "key_stage6_tomb", false], ["w2_serpent", "key_w2_4_temple", true], ["w3_toad", "key_w3_1_swamp", true]]:
		if OS.get_environment("SHOTS").begins_with("ky_") and not OS.get_environment("SHOTS").contains(row[0]):      # 写真は1体だけ
			continue
		p._invincible = 9999.0
		var e: Enemy = load("res://scenes/enemies/%s.tscn" % row[0]).instantiate()
		e.elite = row[2]
		e.key_id = row[1]
		e.position = Vector2(p.global_position.x + 80.0, p.global_position.y - 4.0)
		get_tree().current_scene.add_child(e)
		await wait(0.5)
		e._bar_time = 3.0
		await wait(0.3)
		await shot("ky_%s_a" % row[0])
		var good := KeyKeeper.holder_name(row[1]) == e.display_name and not KeyKeeper.has(row[1])
		e._finish_death(1.0)
		good = good and KeyKeeper.has(row[1]) and KeyKeeper.holder_name(row[1]) == ""
		await wait(0.7)
		await shot("ky_%s_b" % row[0])
		var shown := false
		for i in 40:
			await get_tree().create_timer(0.1, true).timeout
			if GetShow.active:
				shown = true
				break
		if shown:
			await get_tree().create_timer(0.7, true).timeout
			await shot("ky_%s_c" % row[0])
		while GetShow.active:
			await get_tree().process_frame
		all += 1
		ok += 1 if good and shown else 0
		if not (good and shown):
			print("FIEND NG %s 鍵=%s 演出=%s" % [row[0], good, shown])
		if is_instance_valid(e):
			e.queue_free()
		for d in get_tree().get_nodes_in_group("loot"):
			d.queue_free()
	# もう鍵を取ったあと：ふつうの敵
	var again: Enemy = load("res://scenes/enemies/troll.tscn").instantiate()
	again.key_id = "key_stage1_forest"
	get_tree().current_scene.add_child(again)
	all += 1
	ok += 1 if not again.get_children().any(func(c: Node) -> bool: return c is KeyKeeper) else 0
	again.queue_free()
	# 穴に落ちても 持ち場へ帰る
	var fall: Enemy = load("res://scenes/enemies/orc.tscn").instantiate()
	fall.key_id = "key_x"
	fall.position = p.global_position + Vector2(60, -4)
	get_tree().current_scene.add_child(fall)
	await wait(0.3)
	fall.global_position.y += 800.0
	await wait(0.2)
	all += 1
	ok += 1 if absf(fall.global_position.y - fall.home.y) < 60.0 else 0
	print("FIEND key_foe %d/%d" % [ok, all])
	get_tree().quit()


## 18ステージの鍵を持つ敵と、置いてある場所で戦う：向かってくる・技が当たる・扉と持ち場の間にいる・倒せる。key_fights 0 6 のように はじめの番号と数
func key_fights() -> void:
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	var files: Array = KeyKeeper.NAMES.keys().slice(int(a[1]), int(a[1]) + int(a[2]))
	for id: String in files:
		Game.new_game()
		Game.seen_intro = []
		Game.level_path = "res://scenes/levels/%s.tscn" % id.trim_prefix("key_")
		get_tree().change_scene_to_file(Game.level_path)
		await wait(4.0)
		var p := player()
		var foe: Enemy = null
		for e in get_tree().get_nodes_in_group("enemies"):
			if e is Enemy and e.key_id == id:
				foe = e
			else:
				e.queue_free()
		if foe == null:
			print("FIEND NG %s 鍵の敵がいない" % id)
			continue
		var door := get_tree().get_first_node_in_group("key_doors") as Node2D
		var home := foe.global_position
		p.global_position = home + Vector2(-float(a[3] if a.size() > 3 else "60") * signf(door.global_position.x - home.x), -6.0)
		p.velocity = Vector2.ZERO
		p._invincible = 0.0
		var hits := 0
		var used := {}
		var far := 0.0
		var close := 9999.0
		p.hp = 5000.0
		var last := p.hp
		for i in 900:      # 15秒、立っている主人公と戦わせる
			await get_tree().physics_frame
			if not is_instance_valid(foe):
				break
			if p.hp < last:
				hits += 1
			p.hp = 5000.0
			last = p.hp
			used[str(foe.sprite.animation)] = 1
			far = maxf(far, absf(foe.global_position.y - home.y))
			close = minf(close, absf(foe.global_position.x - p.global_position.x))
		var beat := false
		var lived := 0
		for k in 60:
			if KeyKeeper.has(id) or not is_instance_valid(foe):
				break
			foe.take_hit(foe.max_hp * 0.34, foe.global_position.x + (30.0 if k % 2 else -30.0))
			lived += 1
			await wait(0.4)
		beat = KeyKeeper.has(id)
		var ok := beat and hits > 0 and close < 90.0 and far < 120.0
		print("FIEND %s %s %s 当たった=%d 近づいた=%d たてのずれ=%d 扉まで=%d 斬った数=%d 動き=%s" % ["OK" if ok else "NG", id, foe.display_name if is_instance_valid(foe) else "?", hits, close, far, absf(door.global_position.x - home.x), lived, used.keys()])
		await wait(0.2)
		get_tree().paused = false
		GetShow.active = false
	get_tree().quit()


## せまい足場の敵：spot_fight ステージ 列 行 で、いちばん近い敵と 左右それぞれ 20秒戦わせる（落ちないか・技が当たるか）
func spot_fight() -> void:
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	for side in [-1.0, 1.0]:
		Game.new_game()
		Game.seen_intro = []
		Game.level_path = "res://scenes/levels/%s.tscn" % a[1]
		get_tree().change_scene_to_file(Game.level_path)
		await wait(2.0)
		var p := player()
		var want := Vector2(float(a[2]), float(a[3])) * 16.0
		var foe: Enemy = null
		for e in get_tree().get_nodes_in_group("enemies"):
			if e is Enemy and not e is Boss and (foe == null or e.global_position.distance_to(want) < foe.global_position.distance_to(want)):
				foe = e
		for e in get_tree().get_nodes_in_group("enemies"):
			if e != foe:
				e.queue_free()
		var home := foe.global_position
		p._invincible = 0.0
		var from := foe._path_end(side, 60.0, 9)
		if from == Vector2.INF:
			from = foe._path_end(side, 28.0, 9)
		if from == Vector2.INF:      # 飛ぶ敵・天井の敵：ななめ下の床
			var ray := foe.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(home + Vector2(side * 44.0, 8.0), home + Vector2(side * 44.0, 300.0), 9))
			if not ray.is_empty():
				from = ray.position
		if from == Vector2.INF:
			print("FIEND %s 右左=%d 立つ所がない" % [foe.name, side])
			continue
		var hits := 0
		var used := {}
		var low := 0.0
		p.hp = 5000.0
		for i in 1200:
			await get_tree().physics_frame
			if not is_instance_valid(foe): break
			hits += 1 if p.hp < 5000.0 else 0
			p.hp = 5000.0
			p.global_position.x = from.x      # 主人公は その場に立っている
			if absf(p.global_position.y - from.y) > 40.0 or i == 0:
				p.global_position = from + Vector2(0, -3)
				p.velocity = Vector2.ZERO
			used[str(foe.sprite.animation)] = 1
			low = maxf(low, foe.global_position.y - home.y)
		print("FIEND %s %s %s 右左=%d 当たった=%d 落ちた=%d 場所=%s 動き=%s" % ["OK" if hits > 0 and low < maxf(60.0, from.y - home.y + 40.0) else "NG", a[1], foe.display_name, side, hits, low, (foe.global_position / 16.0).round(), used.keys()])
	get_tree().quit()


## 鍵を持つ敵と扉の写真。key_look 番号
func key_look() -> void:
	var id: String = KeyKeeper.NAMES.keys()[int(OS.get_cmdline_user_args()[1])]
	Game.new_game()
	Game.seen_intro = []
	Game.level_path = "res://scenes/levels/%s.tscn" % id.trim_prefix("key_")
	get_tree().change_scene_to_file(Game.level_path)
	await wait(1.0)
	var p := player()
	p._invincible = 9999.0
	var door := get_tree().get_first_node_in_group("key_doors") as Node2D
	var foe := get_tree().get_first_node_in_group("key_foe") as Enemy
	p.global_position = door.global_position + Vector2(45.0 * signf(foe.global_position.x - door.global_position.x), -6.0)
	if absf(foe.global_position.x - door.global_position.x) > 180.0:
		foe.global_position = door.global_position + Vector2(130.0 * signf(foe.global_position.x - door.global_position.x), -12.0)
	if OS.get_cmdline_user_args().size() > 2:      # 遠くから見る（かくれている敵）
		p.global_position = foe.global_position + Vector2(-170.0, -30.0)
	await wait(3.6)
	await shot("kl_%s" % id)
	get_tree().quit()


func foe_reward() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.level_path = "res://scenes/levels/dev_room.tscn"
	get_tree().change_scene_to_file(Game.level_path)
	await wait(4.6)
	var p := player()
	for n in get_tree().get_nodes_in_group("enemies"):
		n.queue_free()
	Game.level_path = "res://scenes/levels/stage3_dungeon.tscn"      # 宝の表を見るためだけ
	Game.collected = []
	var ok := 0
	var all := 0
	for row in [["paladin", 2.5, "alloy", 2], ["paladin", 1.75, "", 0], ["mage", 2.0, "crystal", 1], ["troll", 2.5, "leather", 2], ["soldier", 1.0, "-", 0]]:
		p._invincible = 9999.0
		p.hp = 20.0
		Game.flasks = 1
		Game.mp = 0.0
		var e: Enemy = load("res://scenes/enemies/%s.tscn" % row[0]).instantiate()
		e.position = Vector2(p.global_position.x + 75.0, p.global_position.y - 4.0)
		get_tree().current_scene.add_child(e)
		await wait(0.3)
		e.home = Vector2(400, 0)
		var was := Game.souls
		var base := e.souls
		var had := int(Game.materials.get(row[2], 0))
		FoeReward.luck = 9.0 if row[3] > 0 else 0.0
		var kinds := Game.materials.duplicate()
		e._finish_death(1.0)
		await wait(0.35)
		await shot("fr_%s_%d_a" % [row[0], all])
		await wait(0.35)
		await shot("fr_%s_%d_b" % [row[0], all])
		await wait(0.5)
		await shot("fr_%s_%d_c" % [row[0], all])
		await wait(2.0)
		var got := Game.souls - was
		var good := absi(got - roundi(base * row[1])) <= 1
		if str(row[2]).length() > 1:
			good = good and int(Game.materials.get(row[2], 0)) == had + row[3]
		elif row[2] == "":      # 宝が出ない回は、素材が増えない
			good = good and Game.materials == kinds
		match row[0]:
			"paladin": good = good and Game.flasks == 2
			"mage": good = good and Game.mp >= 59.0
			"troll": good = good and p.hp > 21.0
			"soldier": good = good and Game.flasks == 1 and p.hp < 21.0 and Game.mp < 20.0
		all += 1
		ok += 1 if good else 0
		if not good:
			print("FIEND NG %s 経験値 %d/%d びん%d 魔力%.0f 体力%.0f %s" % [row[0], got, base, Game.flasks, Game.mp, p.hp, Game.materials])
		if is_instance_valid(e):
			e.queue_free()
		for d in get_tree().get_nodes_in_group("loot"):
			d.queue_free()
	FoeReward.luck = 1.0
	# 宝が出る確率（はじめて倒した敵 400体ずつ）
	for row in [["mage", 1], ["troll", 2]]:
		var hits := 0
		for i in 400:
			var e: Enemy = load("res://scenes/enemies/%s.tscn" % row[0]).instantiate()
			get_tree().current_scene.add_child(e)
			e.home = Vector2(16.0 * (i + 100), 0)
			e.player = p
			var r := FoeReward.give(e)
			hits += 1 if r.treasure != "" else 0
			r.free()
			e.free()
		all += 1
		var near := absf(hits / 400.0 - FoeReward.CHANCE[row[1]]) < 0.09
		ok += 1 if near else 0
		print("FIEND 宝の確率 %s %d%%%s" % [row[0], hits / 4, "" if near else " NG"])
	print("FIEND foe_reward %d/%d" % [ok, all])
	get_tree().quit()


## いる場所の写真：spot_look ステージ 列 行（主人公を 少しはなして置く）
func spot_look() -> void:
	var a := OS.get_cmdline_user_args()
	Game.new_game()
	Game.seen_intro = []
	Game.level_path = "res://scenes/levels/%s.tscn" % a[1]
	get_tree().change_scene_to_file(Game.level_path)
	await wait(1.0)
	var p := player()
	p._invincible = 9999.0
	p.global_position = Vector2(float(a[2]), float(a[3])) * 16.0 + Vector2(-130, -10)
	await wait(2.0)
	await shot("cr_%s" % a[2])
	get_tree().quit()


## 斬られるたびに、ひるまない敵の体も小さくゆれて、もとの場所へもどる。敵の位置と攻撃は変わらない
func hit_jolt() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.level_path = "res://scenes/levels/dev_room.tscn"
	get_tree().change_scene_to_file(Game.level_path)
	await wait(4.6)
	var p := player()
	for n in get_tree().get_nodes_in_group("enemies"):
		n.queue_free()
	p._invincible = 9999.0
	var ok := 0
	var all := 0
	for f in ["wolf", "crow", "spider", "skeleton", "archer", "orc", "troll", "crawler", "skeleton_fiend", "hand", "soldier", "mage", "w2_serpent", "boss_grave_wolf", "boss_red_wolf", "boss_bishop", "boss_first_king"]:
		var e: Enemy = load("res://scenes/enemies/%s.tscn" % f).instantiate()
		e.position = Vector2(p.global_position.x + 90.0, p.global_position.y - 4.0)
		get_tree().current_scene.add_child(e)
		await wait(0.5)
		if e is Boss:
			e.active = true
		if f == "skeleton_fiend":      # 地面から出てくるのを待つ
			e.global_position.x = p.global_position.x + 50.0
			await wait(2.5)
		e._steady = 99.0      # ひるまない時
		e.poise_max = 9999.0
		var x0 := e.sprite.position.x
		var most := 0.0
		var right := true
		for k in 3:
			e._down = false
			e.take_hit(e.max_hp * 0.0125, e.global_position.x - 30.0, 1.0)
			for i in 14:
				await get_tree().physics_frame
				var gap := (e.sprite.position.x - x0) * e.visuals.scale.x
				most = maxf(most, absf(gap))
				right = right and gap > -0.1
		await wait(0.3)
		var back := absf(e.sprite.position.x - x0) < 0.01
		all += 1
		var good := most > 0.8 and most < 6.0 and right and back      # 守りで ほとんど効かない時は 小さくゆれる（魔術師）
		ok += 1 if good else 0
		if not good:
			print("FIEND NG %s ゆれ=%.2f 向き=%s もどる=%s" % [f, most, right, back])
		e.queue_free()
	print("FIEND hit_jolt %d/%d" % [ok, all])
	get_tree().quit()


## 新しい森の、その場所の敵と戦う（かんたんな自動操作）：forest_fight <敵のシーン名> <何番め 0〜> [撮る秒…]。落ちないか・どの技が出るか・何発当たるかを見る
func forest_fight() -> void:
	RenderingServer.render_loop_enabled = false      # 写真の時だけ描く（--fixed-fps が要る）
	seed(7)
	var a := OS.get_cmdline_user_args()
	await load_stage(0, 6)
	var p := player()
	var all := get_tree().get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return n is Enemy and n.scene_file_path.get_file() == a[1] + ".tscn")
	all.sort_custom(func(m: Node2D, n: Node2D) -> bool: return m.global_position.x < n.global_position.x)
	var b: Enemy = all[int(a[2])]
	var x0 := b.global_position.x
	var y0 := b.global_position.y
	var g := get_viewport().get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x0 - 260, y0 - 60), Vector2(x0 - 260, y0 + 300), 9))
	p.global_position = (g.position if not g.is_empty() else b.global_position) + Vector2(0, -24)
	p._invincible = 0.0
	var seen := {}
	var lo := 0.0
	var hi := 0.0
	var fall := 0.0
	var hits := 0
	var lost := 0.0
	var far := 0.0          # いちばん遠くで矢が生まれた時の、主人公とのへだたり
	var old := p.hp
	var told := false
	var took := -1.0
	var shots := Array(a.slice(3))
	for k in 60 * 60:
		await get_tree().physics_frame
		if not is_instance_valid(b) or b.state == Enemy.State.DEAD:
			took = k / 60.0
			break
		var gap := b.global_position.x - p.global_position.x
		if p.hp < old - 0.5:
			hits += 1
			lost += old - p.hp
			p.hp = 100.0
		old = p.hp
		p.stamina = 100.0
		lo = minf(lo, b.global_position.x - x0)
		hi = maxf(hi, b.global_position.x - x0)
		fall = maxf(fall, b.global_position.y - y0)
		var m: String = str(b.get("_mode")) if str(b.get("_mode")) != "" else str(b.sprite.animation).split("_")[0]
		if not seen.has(m):
			seen[m] = absf(gap)
		far = maxf(far, absf(gap)) if m == "aim" else far
		var hot := b._tell() > 0.05
		if hot and not told and absf(gap) < 130.0 and randf() < 0.7:
			tap("roll", 0.05)
		elif p.state == Player.State.FREE and absf(gap) < 46.0 and randf() < 0.12:
			p._set_facing(1 if gap > 0.0 else -1)
			tap("attack", 0.05)
		if p.state == Player.State.FREE and absf(gap) > 40.0 and k > 90:
			Input.action_press("move_right" if gap > 0.0 else "move_left")
			Input.action_release("move_left" if gap > 0.0 else "move_right")
		else:
			Input.action_release("move_right")
			Input.action_release("move_left")
		if b.global_position.y < p.global_position.y - 30.0 and absf(gap) < 60.0 and k % 40 == 0:      # 塔の上などにいる
			tap("jump", 0.3)
		told = hot
		if not shots.is_empty() and k >= int(float(shots[0]) * 60.0):
			RenderingServer.render_loop_enabled = true
			await shot("ff_%s%s_%s" % [a[1], a[2], shots.pop_front()])
			RenderingServer.render_loop_enabled = false
			if shots.is_empty():
				get_tree().quit()
				return
	print("FIEND ", a[1], a[2], " 倒すまで=", took, " 残り=", b.hp if is_instance_valid(b) else 0.0, " 当たった=", hits, " 合計=", lost, " 動いた横=", lo, "〜", hi, " 下=", fall, " 主人公の下=", p.global_position.y - y0, " ねらい最大=", far)
	print("FIEND   はじめて出た時の へだたり ", seen)
	_report("forest_fight", {"落ちない": fall < 60.0, "倒せる": took > 0.0})


## 道を通しで歩いて戦う（かんたんな自動操作）：path_run <はじめの列> <おわりの列> <乱数の種> [norock か、岩の間の秒]。体力をどれだけ失うか・だれに何回当たるか
func path_run() -> void:
	RenderingServer.render_loop_enabled = false      # 写真の時だけ描く（--fixed-fps が要る）
	var a := OS.get_cmdline_user_args()
	seed(int(a[3]))
	var castle := a.size() > 4 and a[4].begins_with("castle:")      # 第2ステージ：castle:<はじめの行>。列を 大→小 にすると 左へ歩く
	await load_stage(1 if castle else 0, 6)
	var way := 1.0 if float(a[2]) > float(a[1]) else -1.0
	var p := player()
	var space := get_viewport().get_world_2d().direct_space_state
	for b in get_tree().get_nodes_in_group("drop_bridges"): b._set_down(true)
	for w in get_tree().get_nodes_in_group("thorn_walls"): w.queue_free()
	var rocks := get_tree().get_nodes_in_group("snowballs")
	if a.size() > 4 and a[4] == "norock":
		for r in rocks: r.queue_free()
		rocks = []
	elif a.size() > 4 and not castle:
		for r in rocks: r.every = float(a[4])
	var near0 := get_tree().get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return n is Enemy and absf(n.global_position.x - float(a[1]) * 16.0) < 400.0)
	var gy: float = near0[0].global_position.y if not near0.is_empty() else p.global_position.y
	var top := space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(float(a[1]) * 16.0, gy - 130), Vector2(float(a[1]) * 16.0, gy + 400), 1))
	p.global_position = top.position + Vector2(0, -20)
	if castle:
		p.global_position = Vector2(float(a[1]), float(a[4].get_slice(":", 1))) * 16.0
		for z in get_tree().get_nodes_in_group("dark_zones"): z.queue_free()
		for z in get_tree().get_nodes_in_group("lamp_doors"): z._open()
	p._invincible = 0.0
	var old := p.hp
	var full := p.hp
	var lost := 0.0
	var by := {}
	var kills := {}
	var alive := {}
	var told := false
	var jumped := 0
	var k := 0
	var tired := {}
	while (float(a[2]) * 16.0 - p.global_position.x) * way > 0.0 and k < 60 * 150:
		k += 1
		await get_tree().physics_frame
		var best: Enemy = null
		var bd := 170.0
		for n in get_tree().get_nodes_in_group("enemies"):
			var e := n as Enemy
			if e == null:
				continue
			if e.state == Enemy.State.DEAD:
				if alive.has(e): kills[e.scene_file_path.get_file().get_basename()] = kills.get(e.scene_file_path.get_file().get_basename(), 0) + 1; alive.erase(e)
				continue
			var d := e.global_position.distance_to(p.global_position)
			if d < 170.0: alive[e] = true
			if d < bd and tired.get(e, 0) < 60 * (9 if e.flying else 20) and absf(e.global_position.y - p.global_position.y) < 120.0:
				bd = d
				best = e
		if p.hp < old - 0.5:
			var rock := false
			for r: Snowball in rocks:
				for b in r._balls:
					rock = rock or (absf(b.global_position.x - p.global_position.x) < 30.0 and absf(b.global_position.y - p.global_position.y) < 40.0)
			var w := "岩" if rock else (best.scene_file_path.get_file().get_basename() if best != null else "なぞ%d,%d" % [int(p.global_position.x / 16.0), int(p.global_position.y / 16.0)])
			by[w] = by.get(w, 0) + 1
			lost += old - p.hp
			p.hp = full
		old = p.hp
		if best != null: tired[best] = tired.get(best, 0) + 1
		var free := p.state == Player.State.FREE
		for r: Snowball in rocks:                       # 岩はとびこえる
			for b in r._balls:
				var gx: float = b.global_position.x - p.global_position.x
				if b.gone <= 0.0 and gx > 0.0 and gx < 52.0 and p.is_on_floor() and free and randf() < 0.25:
					tap("jump", 0.25)
					jumped += 1
		var hot := best != null and best._tell() > 0.05
		if hot and not told and bd < 110.0 and randf() < 0.65:
			tap("roll", 0.05)
		told = hot
		var gap := best.global_position.x - p.global_position.x if best != null else 999.0
		if free and absf(gap) < 44.0 and randf() < 0.12:
			p._set_facing(1 if gap > 0.0 else -1)
			tap("attack", 0.05)
		if best != null and best.global_position.y < p.global_position.y - 34.0 and absf(gap) < 50.0 and k % 45 == 0:
			tap("jump", 0.25)
		if castle and best == null and p.is_on_floor() and k % 40 == 0 and absf(p.velocity.x) < 5.0:      # 岩山：とんで よじ登る
			tap("jump", 0.35)
		if castle and p.state == Player.State.LEDGE and k % 30 == 0:
			tap("jump", 0.1)
		var go := (signf(gap) if absf(gap) > 36.0 else 0.0) if best != null else way
		if not free: go = 0.0
		for d in [["move_right", go > 0.0], ["move_left", go < 0.0]]:
			if d[1]: Input.action_press(d[0])
			else: Input.action_release(d[0])
	print("FIEND 列", a[1], "〜", a[2], " 種", a[3], " 岩", a[4] if a.size() > 4 else "あり", " 秒=", k / 60, " 着いた所=", Vector2i(p.global_position / 16.0), " 失った体力=", roundi(lost), "/", roundi(full), " 当たった=", by, " 倒した=", kills, " 岩をとんだ=", jumped)
	_report("path_run", {"通れる": (float(a[2]) * 16.0 - p.global_position.x) * way <= 0.0})


## 攻撃のすきを測る：foe_gap <敵のシーン名> <種>。50秒の間に「剣が届いて、しかも敵が攻撃していない」時間がどれだけあるか。主人公は歩いて近づくだけ。倒れないように敵の体力は多くする
func foe_gap() -> void:
	var a := OS.get_cmdline_user_args()
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	seed(int(a[2]))
	var p := player()
	p._invincible = 0.0
	var e: Enemy = load("res://scenes/enemies/%s.tscn" % a[1]).instantiate()
	e.position = p.global_position + Vector2(100, -4 if not e.flying else -60)
	get_tree().current_scene.add_child(e)
	e.leash = 9000.0
	e.wits = 0.25
	Enemy.wits_on = true
	var open := 0
	var runs := []          # つづけて斬れる時間（秒）
	var now := 0
	var hits := 0
	var old := p.hp
	for k in 60 * 50:
		await get_tree().physics_frame
		p.stamina = 100.0
		if p.hp < old - 0.5:
			hits += 1
			p.hp = 100.0
		old = p.hp
		e.hp = e.max_hp
		var gap := e.global_position.x - p.global_position.x
		var up := p.global_position.y - e.global_position.y
		var busy: bool = str(e.get("_mode")) in ["crouch", "leap", "caw", "dive", "perch"] or e.state == Enemy.State.ATTACK or e._dodge_inv > 0.0
		if absf(gap) < 50.0 and up > -10.0 and up < 48.0 and not busy and p.state == Player.State.FREE:
			open += 1
			now += 1
		else:
			if now > 15: runs.append(snappedf(now / 60.0, 0.1))
			now = 0
		for d in [["move_right", gap > 34.0], ["move_left", gap < -34.0]]:
			if d[1]: Input.action_press(d[0])
			else: Input.action_release(d[0])
	print("FIEND ", a[1], " 種", a[2], " 斬れる時間=", snappedf(open / 60.0, 0.1), "秒/50秒 すきの回数=", runs.size(), " ", runs, " 当たった=", hits)
	get_tree().quit()


## カラスの急降下が、とちゅうの枝で止まらないか（枝は 層8の足場と、止まり木＝層1の足場の2種類）。枝の上の主人公をねらって よけられたら、その枝にささる
func crow_branch() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	var ok := {}
	var foot := p.global_position
	for layer in [8, 1]:
		var b := StaticBody2D.new()
		b.collision_layer = layer
		b.collision_mask = 0
		var c := CollisionShape2D.new()
		c.shape = RectangleShape2D.new()
		c.shape.size = Vector2(260, 6)
		c.one_way_collision = true
		b.add_child(c)
		b.position = foot + Vector2(0, -70)
		get_tree().current_scene.add_child(b)
		for dx in [0.0, 70.0]:
			p.global_position = foot
			p.velocity = Vector2.ZERO
			p._invincible = 0.0
			p.hp = 100.0
			var e: FaceCrow = load("res://scenes/enemies/crow.tscn").instantiate()
			e.position = foot + Vector2(dx, -112)
			get_tree().current_scene.add_child(e)
			await wait(0.1)
			e.global_position = foot + Vector2(dx, -112)
			e._set_mode("caw", "caw")
			await wait(1.1)
			ok["層%d 横%d 枝の下まで届く" % [layer, dx]] = p.hp < 100.0 or e.global_position.y > foot.y - 40.0
			e.queue_free()
			await wait(0.1)
		# 枝の上の主人公をねらって、よけられた
		p._invincible = 9999.0
		p.global_position = b.position + Vector2(0, -6)
		var d: FaceCrow = load("res://scenes/enemies/crow.tscn").instantiate()
		d.position = p.global_position + Vector2(60, -80)
		get_tree().current_scene.add_child(d)
		await wait(0.1)
		d.global_position = p.global_position + Vector2(60, -80)
		d._set_mode("caw", "caw")
		for k in 30:
			await wait(0.05)
			if d._mode == "stuck": break
		ok["層%d 枝の上では 枝にささる" % layer] = d._mode == "stuck" and absf(d.global_position.y + FaceCrow.BEAK - b.position.y) < 6.0
		d.queue_free()
		b.queue_free()
		await wait(0.1)
	_report("crow_branch", ok)


## 待っている敵の自然な動き：森の敵が、持ち場のまわりを歩く・止まる・向きを変えるか。落ちたり、離れすぎたり、動きっぱなしになったりしないか（60秒）
func roam() -> void:
	await load_stage(0, 6)
	player()._invincible = 9999.0
	Enemy.roam_far = 99999.0
	var es: Array = get_tree().get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return n is Enemy and n.roam > 0.0 and n.state == Enemy.State.IDLE and not n.get("_hidden"))
	var d := {}
	for e in es:
		e.sight_range = 0.0
		await get_tree().physics_frame
		d[e] = {"lo": 0.0, "hi": 0.0, "go": 0, "turn": 0, "f": e.facing, "seen": {}, "y": e.global_position.y, "air": 0, "slip": 0}
	for k in 60 * 60:
		await get_tree().physics_frame
		for e in es:
			var q: Dictionary = d[e]
			var x: float = e.global_position.x - e.home.x
			q.lo = minf(q.lo, x)
			q.hi = maxf(q.hi, x)
			q.seen[e._act()] = true
			if absf(e.velocity.x) > 2.0: q.go += 1
			if e.facing != q.f: q.turn += 1
			q.f = e.facing
			if not e.is_on_floor(): q.air += 1
			if e._act() == "walk" and absf(e.velocity.x) > 2.0 and e.velocity.x * e.facing < 0.0: q.slip += 1
	var ok := {}
	for e in es:
		var q: Dictionary = d[e]
		print("FIEND ", e.name, " 列", int(e.home.x / 16.0), " 横=", roundi(q.lo), "〜", roundi(q.hi), " 歩く割合=", snappedf(q.go / 3600.0, 0.01), " 向きを変えた=", q.turn, " 空中=", q.air, " 絵=", q.seen.keys())
		ok[e.name + " 歩く・止まる"] = q.go > 250 and q.go < 2900
		ok[e.name + " 持ち場を離れない"] = q.lo > -e.roam - 14.0 and q.hi < e.roam + 14.0 and q.air < 30
		ok[e.name + " 後ろ歩きしない"] = q.slip < 30
	_report("roam", ok)


## 待っている狼の動く絵：roam_film <種> <何枚めから> <何枚めまで>（4コマに1枚、/tmp/shots/rf_000.png …）。狼は気づかない
func roam_film() -> void:
	RenderingServer.render_loop_enabled = false      # 写真の時だけ描く（--fixed-fps が要る）
	var a := OS.get_cmdline_user_args()
	await load_stage(0, 6)
	var p := player()
	p._invincible = 9999.0
	var w: Enemy = get_tree().get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return n is HungryWolf)[1]
	w.sight_range = 0.0
	p.global_position = w.global_position + Vector2(-150, -10)
	for h in get_tree().root.find_children("*", "CanvasLayer", true, false): h.hide()
	await wait(1.0)
	p.global_position.x = w.home.x - 130.0
	seed(int(a[1]))
	var cam := Camera2D.new()        # 狼を大きく写す
	cam.zoom = Vector2(2, 2)
	cam.position = Vector2(w.home.x, w.home.y - 34.0)
	p.get_parent().add_child(cam)
	cam.make_current()
	w._rm = ""
	w._rm_t = 0.0
	w._roam_stand()
	w._rm_t = 0.6
	await wait(0.3)
	var log_ := ""
	for i in int(a[3]):
		for j in 4:
			await get_tree().physics_frame
		log_ += w._act().left(1)
		if i < int(a[2]):
			continue
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/shots/rf_%03d.png" % i)
		RenderingServer.render_loop_enabled = false
	print("FIEND ", a[1], " ", log_)
	get_tree().quit()


## 赤眼の人喰い狼（第1ステージのボス）：3つの技・合図・息切れのすき・第2形態の2回続き・後ろへ とびのかない・倒す
func red_wolf() -> void:
	RenderingServer.render_loop_enabled = DisplayServer.get_name() != "headless"
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._invincible = 9999.0
	var ok := {}
	var e: RedWolf = load("res://scenes/enemies/boss_red_wolf.tscn").instantiate()
	e.position = p.global_position + Vector2(170, -4)
	get_tree().current_scene.add_child(e)
	var x0 := e.global_position.x
	e.arena_left = x0 - 260.0
	e.arena_right = x0 + 260.0
	await wait(0.2)
	e._set_facing(-1)
	e.start_fight()
	await wait(0.6)
	ok["はじめに ほえる"] = e.sprite.animation == "roar"
	await wait(1.0)
	var calm := func(px: float) -> void:
		e._cancel_move()
		e._leaping = false
		e._cooldown = 999.0
		e._enter(Enemy.State.CHASE)
		e.global_position.x = x0
		e._set_facing(-1)
		p.global_position.x = x0 + px
		p.velocity = Vector2.ZERO
		await wait(0.1)
		p._invincible = 0.0
		p.hp = 100.0
	for m in ["slash", "rush", "pounce"]:
		for dodge in [false, true]:
			await calm.call(-86.0 if m == "slash" else -150.0)
			e._last = ""
			if m == "slash": e._begin(e._find_attack("slash"))
			else: e._start_move(m)
			var told := false
			var open := 0
			var back := 0.0
			for k in 60 * 4:
				await get_tree().physics_frame
				told = told or e._tell() > 0.05
				if dodge and m == "pounce" and e._leaping:      # 走りぬける
					Input.action_press("move_right")
				if e.is_open() or (m == "slash" and e.state == Enemy.State.ATTACK and e._t > 0.68): open += 1
				back = maxf(back, e.velocity.x * -e.facing)
				if k > 30 and e._move == "" and e.state == Enemy.State.RECOVER: break
				if dodge and m != "pounce" and e._tell() > 0.5: p._invincible = 0.5
			Input.action_release("move_right")
			ok["%s 合図" % m] = told and not e._tell_red()
			if dodge: ok["%s よけられる" % m] = p.hp == 100.0
			else: ok["%s 当たる" % m] = p.hp < 100.0
			ok["%s とびのかない" % m] = back < 60.0
			ok["%s すき" % m] = open >= (36 if m == "slash" else 85)
			print("FIEND ", m, " よける=", dodge, " 失った体力=", 100.0 - p.hp, " すき=%.2f秒" % (open / 60.0))
			p._invincible = 9999.0
	# 第2形態：ほえる → 2回続ける → 長く息を切らす
	await calm.call(-150.0)
	p._invincible = 9999.0
	e.take_hit(e.hp - e.max_hp * 0.49, p.global_position.x, 0.0)
	await wait(0.5)
	ok["半分で ほえる"] = e.phase == 2 and e.sprite.animation == "roar"
	var pack := get_tree().get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return n is HungryWolf)
	ok["ふつうの狼を2体呼ぶ"] = pack.size() == 2
	for n in pack: n.global_position.x = x0 + 9000.0      # 技をためす間は、遠くへ
	await wait(1.5)
	for m in ["rush", "pounce"]:
		await calm.call(-150.0)
		p._invincible = 9999.0
		e._again = 1
		e._start_move(m)
		var starts := 1
		var was := "ready"
		var open := 0
		for k in 60 * 8:
			await get_tree().physics_frame
			if e._move != "" and e._step == "ready" and was != "ready": starts += 1
			was = e._step
			if e.is_open(): open += 1
			if k > 30 and e._move == "" and e.state == Enemy.State.RECOVER: break
		ok["第2形態 %s は2回" % m] = starts == 2
		ok["第2形態 %s のすき" % m] = open > 115
		print("FIEND 第2形態 ", m, " 回数=", starts, " すき=%.2f秒" % (open / 60.0))
	var h := e.hp
	e._move = "rest"; e._step = "tired"; e._step_t = 0.0; e._again = 0
	e.take_hit(10.0, e.global_position.x, 0.0)
	ok["すきは1.3倍"] = absf(h - e.hp - 13.0) < 0.1
	e._on_stagger(0.0, 0.0)
	await wait(0.4)
	ok["体勢をくずす"] = e.state == Enemy.State.HURT and e._move == ""
	e.take_hit(99999.0, p.global_position.x)
	await wait(1.0)
	ok["倒せる"] = e.state == Enemy.State.DEAD
	ok["ボスを倒すと 狼も倒れる"] = pack.all(func(n: Variant) -> bool: return not is_instance_valid(n) or n.state == Enemy.State.DEAD)
	_report("red_wolf", ok)


## ボスと自動操作で戦う：boss_duel <敵のシーン名> <種> <斬る回数>。森のボス部屋で、主人公は合図を見て 65％の確かさで転がる。ボスの体力は「斬った回数 ÷ 斬る回数」で減らす（強さの表に たよらない）
func boss_duel() -> void:
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	seed(int(a[2]))
	await load_stage(0, 1)
	var p := player()
	var b: Boss = get_tree().get_first_node_in_group("boss")
	if b.scene_file_path.get_file().get_basename() != a[1]:
		var n: Boss = load("res://scenes/enemies/%s.tscn" % a[1]).instantiate()
		n.position = b.position
		b.get_parent().add_child(n)
		b.queue_free()
		b = n
	for n in get_tree().get_nodes_in_group("enemies"):
		if n != b: n.queue_free()
	p.global_position = b.global_position + Vector2(-220, -4)
	b.arena_left = b.global_position.x - 540.0
	b.arena_right = b.global_position.x + 180.0
	b.start_fight()
	p._invincible = 0.0
	var need := float(a[3])
	var full := p.hp
	var old := p.hp
	var seen := b.hp
	var landed := 0
	var hurt := 0
	var told := false
	var used := {}
	var k := 0
	while landed < need and k < 60 * 240:
		k += 1
		await get_tree().physics_frame
		p.stamina = maxf(p.stamina, 30.0)
		if p.hp < old - 0.5:
			hurt += 1
			p.hp = full
		old = p.hp
		if b.hp < seen - 0.5:
			landed += 1
			b.hp = b.max_hp * maxf(0.02, 1.0 - landed / need)
			if b.phase == 1 and landed >= need * b.phase2_ratio: b._start_phase(2)
		seen = b.hp
		used[b._move if b._move != "" else (b._attack.anim if b.state == Enemy.State.ATTACK else "歩き")] = true
		var mark: Enemy = b            # いちばん近い敵と戦う（呼ばれた狼も）
		var hot := b._tell() > 0.05
		for n in get_tree().get_nodes_in_group("enemies"):
			if n is HungryWolf and n.state != Enemy.State.DEAD and absf(n.global_position.x - p.global_position.x) < 300.0 and n.global_position.y > b.global_position.y - 200.0:
				hot = hot or n._tell() > 0.05
				if absf(n.global_position.x - p.global_position.x) < absf(mark.global_position.x - p.global_position.x): mark = n
		if hot and not told and randf() < 0.65: tap("roll", 0.05)
		told = hot
		var gap := mark.global_position.x - p.global_position.x
		var free := p.state == Player.State.FREE
		if free and absf(gap) < 62.0 and not hot and randf() < 0.12:
			p._set_facing(1 if gap > 0.0 else -1)
			tap("attack", 0.05)
		var go := signf(gap) if absf(gap) > 50.0 and free else 0.0
		for d in [["move_right", go > 0.0], ["move_left", go < 0.0]]:
			if d[1]: Input.action_press(d[0])
			else: Input.action_release(d[0])
	print("FIEND ", a[1], " 種", a[2], " 斬った=", landed, "/", int(need), " 秒=", k / 60, " くらった回数=", hurt, " 技=", used.keys())
	get_tree().quit()


## 人喰い狼の動く絵のもと：red_wolf_film <howl|slash|rush|pounce|pack> <はじめの番号> <おわりの番号>（12コマ/秒）。主人公は転がってよけ、息を切らしたら斬る
func red_wolf_film() -> void:
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	await load_stage(0, 1)
	seed(3)
	var p := player()
	var b: RedWolf = get_tree().get_first_node_in_group("boss")
	p._invincible = 0.0
	var mid := b.global_position.x - 120.0
	p.global_position = Vector2(mid - 90.0, b.global_position.y - 4.0)
	for h in get_tree().root.find_children("*", "CanvasLayer", true, false): h.hide()
	await wait(1.0)
	b.arena_left = mid - 400.0
	b.arena_right = mid + 260.0
	b.global_position.x = mid + (20.0 if a[1] == "slash" else 100.0)
	b._set_facing(-1)
	b.active = true
	b._cooldown = 99.0
	p._set_facing(1)
	var cam := Camera2D.new()
	cam.zoom = Vector2(1.35, 1.35)
	cam.position = Vector2(mid, b.global_position.y - 60.0)
	p.get_parent().add_child(cam)
	cam.make_current()
	await wait(0.1)
	b._play("idle")
	if a[1] == "howl": b.start_fight()
	elif a[1] == "pack": b._start_phase(2)      # 遠ぼえで 狼を2体呼ぶ
	elif a[1] == "slash": b._begin(b._find_attack("slash"))
	else: b._start_move(a[1])
	b._cooldown = 99.0
	var rolled := false
	for i in int(a[3]):
		for j in 5:
			await get_tree().physics_frame
			p.hp = 100.0
			p.stamina = 100.0
			var gap := b.global_position.x - p.global_position.x
			var go := 0.0
			if not rolled and (b._tell() > 0.5 if a[1] == "slash" else b._leaping and b._t > 0.25 if a[1] == "pounce" else b._step == "run" and gap < 105.0):
				rolled = true
				p._set_facing(1)
				tap("roll", 0.05)
			elif b.is_open() or (a[1] == "slash" and b.state == Enemy.State.ATTACK and b._t > 0.7):
				if absf(gap) > 48.0: go = signf(gap)
				elif p.state == Player.State.FREE and j == 0:
					p._set_facing(1 if gap > 0.0 else -1)
					tap("attack", 0.05)
			for d in [["move_right", go > 0.0], ["move_left", go < 0.0]]:
				if d[1]: Input.action_press(d[0])
				else: Input.action_release(d[0])
		if i < int(a[2]):
			continue
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/shots/rw_%s_%03d.png" % [a[1], i])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()


## 森のボスが 墓守の大狼だったころのセーブでも、第1ステージの門と次の道が 開いたままか
func red_wolf_save() -> void:
	Game.new_game()
	Game.save_slot = 3
	Game.level_path = "res://scenes/levels/stage1_forest.tscn"
	Game.defeated_bosses = ["grave_wolf"]
	Game.save_game()
	Game.defeated_bosses = []
	var ok := {"読める": Game.load_game(3)}
	ok["新しいボスを倒したことになる"] = Game.defeated_bosses == ["red_wolf"]
	get_tree().change_scene_to_file(Game.level_path)
	await wait(1.0)
	ok["ボスがいない"] = get_tree().get_nodes_in_group("boss").filter(func(n: Node) -> bool: return n is Boss and not n.is_queued_for_deletion()).is_empty()
	for d in get_tree().current_scene.find_children("ExitDoor*", "", true, false): ok["出口が開いている"] = Game.defeated_bosses.has(d.boss_id)
	Game.delete_save(3)
	_report("red_wolf_save", ok)


## 洞窟の敵3種（ムカデ・甲虫・コウモリ）：天井のある狭い道で、合図・当たり・すき・ひっくり返りを確かめる。cave_foes [天井の高さ 112]
func _cave_room(high: float) -> Vector2:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var foot := player().global_position
	for r: Rect2 in [Rect2(-420, -high - 40.0, 840, 40), Rect2(200, -high, 30, high)]:
		var b := StaticBody2D.new()
		b.collision_layer = 1
		b.collision_mask = 0
		var c := CollisionShape2D.new()
		c.shape = RectangleShape2D.new()
		c.shape.size = r.size
		b.add_child(c)
		b.position = foot + r.position + r.size * 0.5
		get_tree().current_scene.add_child(b)
	return foot


func _foe_at(n: String, at: Vector2) -> Enemy:
	var e: Enemy = load("res://scenes/enemies/%s.tscn" % n).instantiate()
	e.position = at
	get_tree().current_scene.add_child(e)
	return e


func _until(f: Callable, limit: float) -> float:
	var t := 0.0
	while t < limit and not f.call():
		await get_tree().physics_frame
		t += 1.0 / 60.0
	return t


func cave_foes() -> void:
	var args := OS.get_cmdline_user_args()
	var high := float(args[args.size() - 1]) if args[args.size() - 1].is_valid_float() else 112.0
	var foot := await _cave_room(high)
	var p := player()
	var ok := {}
	p.hp = 9999.0
	# ---- ムカデ：はりつく → 真上へ → かみつく → ぶら下がる → もどる
	var e: Enemy = _foe_at("centipede", foot + Vector2(-120, -4))
	await wait(0.2)
	ok["ムカデ 天井にはりつく"] = e._mode == "cling" and absf(e.global_position.y - (foot.y - high + 13.0)) < 2.0
	var t := await _until(func() -> bool: return e._mode == "warn", 6.0)
	ok["ムカデ 真上まで来る"] = t < 6.0 and absf(e.global_position.x - p.global_position.x) < 20.0
	var h0 := p.hp
	t = await _until(func() -> bool: return p.hp < h0, 2.5)
	print("FIEND ムカデ 合図から当たりまで %.2f秒 ダメージ%.1f mode=%s gap=%.0f" % [t, h0 - p.hp, e._mode, e._gap])
	ok["ムカデ 当たる・合図0.5秒以上"] = p.hp < h0 and t > 0.5
	if high <= 130.0:
		t = await _until(func() -> bool: return e._mode == "pull", 4.0)
		print("FIEND ムカデ 当たってから もどるまで %.2f秒" % t)
		ok["ムカデ すき1秒以上"] = t >= 1.0 and t < 4.0
		await _until(func() -> bool: return e._mode == "dangle", 8.0)
		e.take_hit(1.0, p.global_position.x, 3.0)
	t = await _until(func() -> bool: return e._mode == "flip", 3.0)
	ok["ムカデ 落ちて ひっくり返る"] = t < 3.0 and e.is_on_floor() and e.visuals.position == Vector2.ZERO
	t = await _until(func() -> bool: return e._mode == "", 5.0)
	print("FIEND ムカデ ひっくり返っている %.2f秒" % t)
	h0 = p.hp
	p._invincible = 0.0
	t = await _until(func() -> bool: return e.state == Enemy.State.ATTACK, 6.0)
	t = await _until(func() -> bool: return p.hp < h0, 2.0)
	ok["ムカデ 床の かみつき"] = p.hp < h0 and t > 0.45
	t = await _until(func() -> bool: return e.state == Enemy.State.ATTACK and e._t < 0.1, 6.0)
	print("FIEND ムカデ 床：当たってから次の攻撃まで %.2f秒" % t)
	ok["ムカデ 床のすき"] = t > 1.5
	e.take_hit(99999.0, p.global_position.x)
	ok["ムカデ 倒れる"] = e.state == Enemy.State.DEAD
	e.queue_free()
	# ---- 甲虫：岩 → 起きる → 突進 → 当たる／かべで ひっくり返る
	p.global_position = foot + Vector2(-150, 0)
	e = _foe_at("rock_beetle", foot + Vector2(0, -4))
	await wait(1.5)
	ok["甲虫 離れていれば岩のまま・目も光らない"] = e._mode == "rock" and e.eyes_shut
	h0 = e.hp
	e.take_hit(10.0, p.global_position.x)
	ok["甲虫 岩を斬ると起きる"] = e._mode == "wake" and h0 - e.hp < 5.0 and not e.eyes_shut
	t = await _until(func() -> bool: return e._mode == "ready", 6.0)
	h0 = p.hp
	p._invincible = 0.0
	t = await _until(func() -> bool: return p.hp < h0, 3.0)
	print("FIEND 甲虫 合図から当たりまで %.2f秒 ダメージ%.1f" % [t, h0 - p.hp])
	ok["甲虫 突進が当たる"] = p.hp < h0 and t > 0.7
	t = await _until(func() -> bool: return e._mode == "", 3.0)
	print("FIEND 甲虫 突進のあとの すき %.2f秒" % t)
	ok["甲虫 突進のすき"] = t >= 1.0
	# 正面は かたい・うしろは通る
	e._charge_wait = 99.0
	e._cooldown = 9.0
	await wait(0.3)
	h0 = e.hp
	e.take_hit(10.0, e.global_position.x + e.facing * 30.0)
	var front := h0 - e.hp
	await wait(0.5)
	h0 = e.hp
	e.take_hit(10.0, e.global_position.x - e.facing * 30.0)
	print("FIEND 甲虫 正面 %.1f うしろ %.1f" % [front, h0 - e.hp])
	ok["甲虫 正面はかたい"] = front <= (h0 - e.hp) * 0.55
	e.queue_free()
	# かべに ぶつかる
	e = _foe_at("rock_beetle", foot + Vector2(60, -4))
	await wait(0.3)
	p.global_position = foot + Vector2(160, 0)
	p._invincible = 9999.0
	e._wake()
	t = await _until(func() -> bool: return e._mode == "ready", 6.0)
	p.global_position = foot + Vector2(-200, 0)
	t = await _until(func() -> bool: return e._mode == "tip", 3.0)
	ok["甲虫 かべで ひっくり返る"] = t < 3.0
	t = await _until(func() -> bool: return e._mode == "", 5.0)
	print("FIEND 甲虫 ひっくり返っている %.2f秒" % t)
	ok["甲虫 ひっくり返り2秒以上"] = t >= 2.0
	e.take_hit(1.0, p.global_position.x, 9.0)
	ok["甲虫 強攻撃で ひっくり返る"] = e._mode == "tip"
	e.queue_free()
	# ---- コウモリ：ぶら下がる → 下を通ると落ちて飛ぶ
	p._invincible = 0.0
	p.global_position = foot + Vector2(-200, 0)
	e = _foe_at("bat", foot + Vector2(0, -60))
	await wait(0.5)
	ok["コウモリ ぶら下がる"] = e._mode == "hang" and absf(e.global_position.y - (foot.y - high + 15.0)) < 1.0
	p.global_position = foot
	p.velocity.x = 60.0
	e.wake()
	h0 = p.hp
	t = await _until(func() -> bool:
		p.velocity.x = 60.0
		return p.hp < h0, 12.0)
	print("FIEND コウモリ 起きてから かみつくまで %.2f秒 mode=%s" % [t, e._mode])
	ok["コウモリ かみつく"] = p.hp < h0
	_report("cave_foes", ok)


## 洞窟の敵の動く絵：cave_film <centi・beetle・bat・dark> <はじめのコマ> <終わりのコマ>（1秒12コマ、/tmp/shots/cv_◯_000.png）
func cave_film() -> void:
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	seed(5)
	var foot := await _cave_room(112.0)
	var p := player()
	var room := p.get_parent()
	for h in get_tree().root.find_children("*", "CanvasLayer", true, false): h.hide()
	for n in room.find_children("*", "", true, false):      # 開発の部屋の かがり火と宝箱は どける
		if n.is_in_group("bonfires") or n is Chest:
			n.queue_free()
	var lamp := PointLight2D.new()      # 洞窟のランプ1つくらいの明るさ
	lamp.texture = GradientTexture2D.new()
	lamp.texture.gradient = Gradient.new()
	lamp.texture.gradient.colors = PackedColorArray([Color.WHITE, Color.BLACK])
	lamp.texture.fill = GradientTexture2D.FILL_RADIAL
	lamp.texture.fill_from = Vector2(0.5, 0.5)
	lamp.texture.fill_to = Vector2(1.0, 0.5)
	lamp.texture.width = 420
	lamp.texture.height = 420
	lamp.color = Color(1.0, 0.72, 0.42)
	lamp.energy = 0.55
	lamp.position = foot + Vector2(20, -60)
	room.add_child(lamp)
	for r: Array in [[Rect2(-420, -112, 840, 116), Color(0.10, 0.095, 0.11), -4], [Rect2(-420, -200, 840, 88), Color(0.035, 0.032, 0.04), 1], [Rect2(200, -112, 220, 116), Color(0.035, 0.032, 0.04), 1]]:
		var c := ColorRect.new()
		c.position = foot + r[0].position
		c.size = r[0].size
		c.color = r[1]
		c.z_index = r[2]
		room.add_child(c)
	var es: Array = []
	if a[1] in ["centi", "dark"]: es.append(_foe_at("centipede", foot + Vector2(-70, -4)))
	if a[1] in ["beetle", "dark"]: es.append(_foe_at("rock_beetle", foot + Vector2(40, -4)))
	if a[1] in ["bat", "dark"]: es.append(_foe_at("bat", foot + Vector2(90 if a[1] == "dark" else 0, -60)))
	p.global_position = foot + Vector2({"centi": 60, "beetle": 96, "bat": -110, "dark": -120}[a[1]], 0)
	if a[1] == "dark":
		var z := DarkZone.new()
		z.position = foot + Vector2(-420, -200)
		z.size = Vector2(840, 260)
		room.add_child(z)
	var cam := Camera2D.new()
	cam.zoom = Vector2(1.6, 1.6)
	cam.position = foot + Vector2(75 if a[1] == "beetle" else 20, -56)
	room.add_child(cam)
	cam.make_current()
	var e: Enemy = es[0]
	var rolled := false
	if a[1] == "beetle":      # 起きる → 突進 → かべで ひっくり返る
		p.global_position = foot + Vector2(150, 0)
		await wait(0.5)
		e._wake()
		e.attacks = [] as Array[AttackData]
	for i in int(a[3]):
		for j in 5:
			await get_tree().physics_frame
			p.hp = 100.0
			p.stamina = 100.0
			var gap := e.global_position.x - p.global_position.x
			var go := 0.0
			var open: bool = e.get("_mode") in ["dangle", "flip", "tired", "daze"]
			if a[1] == "bat" and e.get("_mode") != "latch": go = 1.0 if p.global_position.x < foot.x + 60.0 else 0.0
			if not rolled and (e.get("_mode") == "warn" and e._t > 0.3 or e.get("_mode") == "charge" and absf(gap) < 75.0 or e.get("_mode") == "latch" and e._t > 0.9):
				rolled = true
				p._set_facing(-1)
				tap("roll", 0.05)
			elif open:
				if absf(gap) > 34.0: go = signf(gap)
				elif p.state == Player.State.FREE and j == 0:
					p._set_facing(1 if gap > 0.0 else -1)
					tap("attack", 0.05)
			for d in [["move_right", go > 0.0], ["move_left", go < 0.0]]:
				if d[1]: Input.action_press(d[0])
				else: Input.action_release(d[0])
		if i < int(a[2]):
			continue
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/shots/cv_%s_%03d.png" % [a[1], i])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()


## 本物の洞窟（第2ステージ）で、松明を持って敵を見る：cave_look <主人公の列> <行> <秒> <名前> → /tmp/shots/cv_look_<名前>.png
func cave_look() -> void:
	var a := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false
	await load_stage(1, 6)
	var p := player()
	p._invincible = 9999.0
	p.global_position = Vector2(float(a[1]), float(a[2])) * 16.0
	await wait(0.3)
	p.tools.torch_lit = a.size() <= 5
	await wait(float(a[3]))
	RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/cv_look_%s.png" % a[4])
	get_tree().quit()
