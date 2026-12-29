extends "res://tools/test_runner.gd"
## 装備・錬成のテスト。【装備・錬成担当のファイル】
## 使い方は本体と同じ：godot --path . res://tools/test.tscn -- <シナリオ名>
## test_runner.gd の道具（wait・shot・tap・hold・press・player など）がそのまま使える。
## 錬成メニュー全体のテストは test_runner.gd の forge（`-- forge inv` で持ち物の画面）。
## ここに func ◯◯() -> void: を足すと、その名前がシナリオになる。最後に get_tree().quit() を呼ぶ。


## 見本：データのそろい方を調べる（名前・星・アイコン・材料がそろっているか）
func items_check() -> void:
	var bad := []
	for id in Game.EQUIPMENT:
		var it: Dictionary = Game.EQUIPMENT[id]
		if not ResourceLoader.exists("res://assets/icons/%s.png" % id) or String(it["name"]).length() > 8 or it["mats"].size() > 5:
			bad.append(id)
		if it.has("form") and not ResourceLoader.exists("res://assets/sprites/hero/%s.png" % it["form"]):
			bad.append(id + ":form " + it["form"])
		for m in it["mats"]:
			if not Game.MATERIALS.has(m):
				bad.append(id + ":" + m)
	for id in Game.REFINED:
		if not Game.MATERIALS.has(id) or not Game.RARITY.has(id) or not ResourceLoader.exists("res://assets/icons/%s.png" % id):
			bad.append(id)
	print("ITEMS CHECK equipment=", Game.EQUIPMENT.size(), " refined=", Game.REFINED.size(), " bad=", bad)
	get_tree().quit()


## 第2・第3ワールドの武器を1本ずつ持って、突くところを写真にとる。
## `-- weapon_shapes coral_sword,sea_trident` のように武器を選べる（写真は1枚10秒ほどかかるので、分けて同時に回すと早い）
func weapon_shapes() -> void:
	var args := OS.get_cmdline_user_args()
	var only := args[1].split(",") if args.size() > 1 else PackedStringArray()
	await start_level()
	var p := player()
	p.set_physics_process(false)
	for id in Game.EQUIPMENT:
		var it: Dictionary = Game.EQUIPMENT[id]
		if it["slot"] != "weapon" or it.get("form", "") != id or (not only.is_empty() and id not in only):
			continue
		Game.equipped = {"weapon": id}
		Game.equipment_changed.emit()
		p.sprite.play("attack3")
		p.sprite.pause()
		p.sprite.frame = 3
		await shot("w_" + id)
	get_tree().quit()


## 武器の個性：24本それぞれで、弱3連・強攻撃を敵に当て、数字で効果を確かめる（画面は出さない）。
## `-- traits coral_sword` のように武器を選べる。おかしい所は NG と出る。
func traits() -> void:
	var args := OS.get_cmdline_user_args()
	var ng := []
	var kinds := {}
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	get_tree().node_added.connect(func(n):
		if n is WeaponFx:
			(func(): kinds[n.kind] = int(kinds.get(n.kind, 0)) + 1).call_deferred())
	for id in WeaponTraits.TRAITS:
		if args.size() > 1 and id not in args[1].split(","):
			continue
		var p := player()
		Game.equipped = {"weapon": id}
		Game.equipment_changed.emit()
		p.set_physics_process(true)
		for a in ["swing", "hit"]:
			if not ResourceLoader.exists("res://assets/audio/weapon_%s_%s.wav" % [id, a]):
				ng.append(id + ": 音が無い")
		var x0 := p.global_position
		var line: String = id
		for combo in [["attack", "attack", "attack"], ["heavy"]]:
			p.global_position = x0
			p.velocity = Vector2.ZERO
			p._set_facing(1)
			p._invincible = 0.0
			p.hp = 40.0
			Game.mp = 10.0
			var e: Enemy = load("res://scenes/enemies/soldier.tscn").instantiate()
			e.max_hp = 100000.0
			e.attack_cooldown = 999.0
			e.attacks = []
			e.facing = 1 if id == "fang_dagger" else -1
			get_tree().current_scene.add_child(e)
			e.global_position = x0 + Vector2(30, -1)
			e.poise_max = 999.0
			var speed0 := e.move_speed
			await wait(0.15)
			p.stamina = 60.0
			kinds.clear()
			var slowest := speed0
			var froze := false
			var ghost := 0.0
			for act in combo:
				await tap(act, 0.05)
				for k in (roundi(10.0 / WeaponTraits.speed(act)) if combo.size() > 1 else 16):     # 次の攻撃につながる間合いで押す
					await wait(0.02)
					e.global_position.x = x0.x + 30 if id != "abyss_blade" else e.global_position.x
					slowest = minf(slowest, e.move_speed)
					froze = froze or not e.is_physics_processing()
					ghost = maxf(ghost, p._invincible)
			for k in 30:
				await wait(0.02)
				froze = froze or not e.is_physics_processing()
				ghost = maxf(ghost, p._invincible)
			var direct := 100000.0 - e.hp
			await wait(2.0)
			var after := 100000.0 - e.hp - direct
			var heavy: bool = combo.size() == 1
			line += " | %s dmg=%.0f later=%.0f hp=%.1f mp=%.1f st=%.0f slow=%.2f freeze=%s inv=%.2f fx=%s" % ["heavy" if heavy else "combo", direct, after, p.hp, Game.mp, p.stamina, slowest / speed0, froze, ghost, kinds]
			var want := true
			match id:
				"bone_sword": want = not heavy or kinds.has("bone")
				"silk_rapier": want = slowest < speed0 * 0.6 and is_equal_approx(e.move_speed, speed0) or e.has_node("WeaponStatus")
				"magic_sword": want = Game.mp > 14.0
				"spirit_blade": want = p.hp > 40.5
				"knight_sword": want = not heavy or kinds.has("crack")
				"ember_sword", "venom_dagger": want = after > 0.0
				"dragon_sword": want = not heavy or kinds.has("dragon")
				"coral_sword": want = heavy or kinds.has("bubble")
				"anchor_blade": want = not heavy or kinds.has("wave")
				"abyss_blade": want = e.global_position.x < x0.x + 31
				"sea_trident": want = heavy or kinds.has("spear")
				"mist_dagger": want = heavy or ghost > 0.3
				"petal_rapier": want = kinds.has("petals")
				"amber_sword": want = (froze and e.is_physics_processing()) or heavy
				"beetle_greatsword": want = not heavy or int(kinds.get("beetle_greatsword", 0)) >= 2
				"heartwood_sword": want = not heavy or (kinds.has("root") and p.hp > 42.0)
			if not want or direct <= 0.0 or not kinds.has(id) or p.sprite.speed_scale != 1.0:
				ng.append("%s %s" % [id, "強" if heavy else "3連"])
			e.queue_free()
			await wait(0.1)
		print(line)
	print("TRAITS NG=", ng)
	get_tree().quit()


## テスト用の動かない兵を、主人公の前に置く
func dummy(dx := 30.0, hp := 100000.0, scene := "soldier") -> Enemy:
	var e: Enemy = load("res://scenes/enemies/%s.tscn" % scene).instantiate()
	e.max_hp = hp
	e.poise_max = 999.0
	e.sight_range = 0.0
	get_tree().current_scene.add_child(e)
	e.global_position = player().global_position + Vector2(dx, -1)
	return e


## 武器の個性：こまかい場面（いばら5回・盾・固まったまま倒す・落下斬り・ボス・お金）
func traits_extra() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	p._set_facing(1)
	p.set_physics_process(false)
	var ok := {}
	Game.equipped = {"weapon": "thorn_rapier"}
	var e := dummy()
	await wait(0.1)
	for i in 5:
		WeaponTraits.strike(p, e, 10.0, 1.0, "attack1")
	ok["いばら"] = 100000.0 - e.hp > 46.0 + WeaponTraits._base(p) * 1.9
	e.free()
	for w in ["iron_sword", "steel_sword"]:
		Game.equipped = {"weapon": w}
		e = dummy()
		await wait(0.1)
		e.facing = -1
		e.front_guard = 0.8
		WeaponTraits.strike(p, e, 100.0, 1.0, "attack1")
		ok["盾 " + w] = [roundf(100000.0 - e.hp), e.front_guard]
		e.free()
	Game.equipped = {"weapon": "amber_sword"}
	e = dummy(30.0, 50.0)
	await wait(0.1)
	WeaponTraits.strike(p, e, 5.0, 1.0, "attack3")
	var froze := not e.is_physics_processing()
	WeaponTraits.strike(p, e, 500.0, 1.0, "attack1")
	await wait(0.2)
	ok["固めて倒す"] = froze and e.state == Enemy.State.DEAD and e.is_physics_processing() and e.sprite.speed_scale == 1.0
	await wait(3.0)
	ok["倒したあと消える"] = not is_instance_valid(e)
	for w in ["venom_dagger", "silk_rapier", "ember_sword"]:      # 効果が残ったまま倒れても エラーにならないか
		Game.equipped = {"weapon": w}
		e = dummy(30.0, 60.0, "skeleton")
		await wait(0.1)
		for i in 5:
			WeaponTraits.strike(p, e, 9.0, 1.0, "attack1")
		await wait(5.0)
		ok["骸骨 " + w] = "倒れた" if not is_instance_valid(e) or e.state == Enemy.State.DEAD or e._down else "生きている hp=%.0f 速さ=%.0f" % [e.hp, e.move_speed]
		if is_instance_valid(e):
			e.free()
	var b := load("res://scenes/enemies/boss_ash_king.tscn").instantiate() as Boss
	get_tree().current_scene.add_child(b)
	b.global_position = p.global_position + Vector2(34, -1)
	b.active = true
	p._invincible = 9999.0
	var speed0 := b.move_speed
	for w in WeaponTraits.TRAITS:
		Game.equipped = {"weapon": w}
		for a in ["attack1", "attack3", "heavy"]:
			b.hp = b.max_hp
			b._enter(Enemy.State.CHASE)
			WeaponTraits.on_swing(p, a, "")
			WeaponTraits.strike(p, b, 10.0, 0.1, a)
			await wait(0.05)
		ok["ボス"] = ok.get("ボス", true) and b.is_physics_processing()
	b.active = true
	await wait(6.0)
	ok["ボスの速さが戻る"] = is_equal_approx(b.move_speed, speed0)
	b.free()
	Game.equipped = {"weapon": "pirate_cutlass"}
	Game.gold = 0
	e = dummy()
	await wait(0.1)
	for i in 80:
		WeaponTraits.strike(p, e, 1.0, 0.0, "attack1")
	await wait(0.3)
	var coins := 0
	for n in get_tree().current_scene.get_children():
		coins += 1 if n is LootDrop else 0
	ok["お金"] = [coins, Game.gold]
	e.free()
	Game.equipped = {"weapon": "anchor_blade"}
	Game.skills.append("plunge")
	p.set_physics_process(true)
	p.global_position.y -= 40
	await wait(0.05)
	await tap("heavy")
	var waves := 0
	for i in 60:
		await wait(0.02)
		for n in p.get_parent().get_children():
			waves = maxi(waves, 1 if n is WeaponFx and n.kind == "wave" else 0)
	ok["落下斬りで波"] = waves > 0
	print("EXTRA ", ok)
	get_tree().quit()


## 武器の光の写真。`-- trait_shots coral_sword,bone_sword`。光が出て少したった所をとる
func trait_shots() -> void:
	var args := OS.get_cmdline_user_args()
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.0)
	var p := player()
	var x0 := p.global_position - Vector2(45, 0)
	for id in WeaponTraits.TRAITS:
		if args.size() > 1 and id not in args[1].split(","):
			continue
		Game.equipped = {"weapon": id}
		Game.equipment_changed.emit()
		p.global_position = x0
		p._set_facing(1)
		p.stamina = 100.0
		var e := dummy(34.0)
		await wait(0.3)
		var third: bool = "3発目" in WeaponTraits.TRAITS[id][1]
		p._start_attack("attack3" if third else "heavy")
		for i in 90:
			await wait(0.016)
			if p._t > (0.21 if third else 0.35):
				break
		await wait(0.04 if not id in ["knight_sword", "heartwood_sword", "anchor_blade"] else 0.12)
		# 写真は1コマだけ描いて、主人公のまわりを切りとる（描くのが遅いので）
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		var at := Vector2i(p.get_global_transform_with_canvas().origin)
		get_viewport().get_texture().get_image().get_region(Rect2i(at - Vector2i(50, 64), Vector2i(150, 74))).save_png(out + "t_" + id + ".png")
		await wait(1.0)
		e.free()
	get_tree().quit()


## 錬成所の武器タブの写真（個性の説明が、はみ出していないか）
func smith_traits() -> void:
	Game.new_game()
	Game.gold = 99999
	Game.souls = 99999
	Game.go_dev_room()
	await wait(1.0)
	var menu := CanvasLayer.new()
	menu.set_script(load("res://scripts/ui/smith_menu.gd"))
	menu.set("last_tab", 0)
	get_tree().current_scene.add_child(menu)
	var font: Font = menu._bag.get_theme_font("font")
	for i in menu._ids.size():
		menu._index = i
		menu._refresh()
		for line in String(menu._bag.text).split("\n"):
			var w := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, menu._bag.get_theme_font_size("font_size")).x
			if w > 464.0:
				print("はみ出し ", menu._ids[i], " ", w, " ", line)
	menu._index = menu._ids.find("thorn_rapier")
	menu._refresh()
	await shot("smith_traits")
	get_tree().quit()
