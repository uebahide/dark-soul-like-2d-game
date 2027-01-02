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
		if it.has("from") and not Game.EQUIPMENT.has(it["from"]):
			bad.append(id + ":from")
		for m in it["mats"]:
			if not Game.MATERIALS.has(m):
				bad.append(id + ":" + m)
	for id in Game.REFINED:
		if not Game.MATERIALS.has(id) or not Game.RARITY.has(id) or not ResourceLoader.exists("res://assets/icons/%s.png" % id):
			bad.append(id)
	print("ITEMS CHECK equipment=", Game.EQUIPMENT.size(), " refined=", Game.REFINED.size(), " bad=", bad)
	get_tree().quit()


## アクセサリーを最大3個：付ける・はずす・あふれる・同じ物は2つ付かない・指輪を育てる・セーブ・宝箱
func accessories() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.0)
	var ng := []
	var must := func(name: String, now, want) -> void:
		if str(now) != str(want):
			ng.append("%s：%s（正しくは %s）" % [name, now, want])
	Game.owned = ["fang_necklace", "bone_charm", "gold_ring", "ash_cape", "finder_ring"]
	Game.toggle_equip("fang_necklace")
	Game.toggle_equip("bone_charm")
	must.call("1個", Game.equipped, {"accessory": "bone_charm"})
	var chest: Chest = load("res://scripts/world/chest.gd").new()
	chest.chest_id = "test_slot"
	chest.content = "slot:accessory"
	get_tree().current_scene.add_child(chest)
	chest.interact(player())
	must.call("宝箱", Game.accessory_slots, 2)
	must.call("3まで", [Game.add_accessory_slot(), Game.add_accessory_slot(), Game.accessory_slots], [true, false, 3])
	Game.toggle_equip("finder_ring")
	Game.toggle_equip("ash_cape")
	must.call("3個", Game.equipped, {"accessory": "bone_charm", "accessory2": "finder_ring", "accessory3": "ash_cape"})
	must.call("効果の合計", [Game.equip("hp"), Game.equip("drop_up"), Game.equip("regen")], [25.0, 0.25, 0.35])
	must.call("マントの形", Game.hero_texture() != null and "ash_cape" in str(Game._hero_cache.keys()), true)
	Game.toggle_equip("gold_ring")
	must.call("あふれる", Game.equipped, {"accessory": "finder_ring", "accessory2": "ash_cape", "accessory3": "gold_ring"})
	Game.toggle_equip("ash_cape")
	must.call("はずす", Game.equipped, {"accessory": "finder_ring", "accessory3": "gold_ring"})
	Game.gold = 9999
	Game.souls = 9999
	for m in Game.MATERIALS:
		Game.materials[m] = 99
	Game.craft("grave_ring")
	must.call("育てる", Game.equipped, {"accessory": "grave_ring", "accessory3": "gold_ring"})
	Game.craft("bone_sword")
	Game.toggle_equip("fang_necklace")
	must.call("空いた所", Game.equipped, {"accessory": "grave_ring", "accessory3": "gold_ring", "weapon": "bone_sword", "accessory2": "fang_necklace"})
	Game.save_game()
	Game.accessory_slots = 1
	Game.load_game()
	must.call("セーブ", [Game.accessory_slots, Game.equipped.size()], [3, 4])
	Game.new_game()
	must.call("はじめから", Game.accessory_slots, 1)
	print("CHECK accessories NG=", ng)
	get_tree().quit()


## 錬成所の魔導士：話しかける → 覚えた魔法だけ出る → 育てる → お金と素材がへる → とじる。写真は `-- mage room` など（room empty lv1 secret max all）
func mage() -> void:
	RenderingServer.render_loop_enabled = false     # 待つ間は描かない（--fixed-fps 60 が要る。GPUの粒を使うようになったら消す）
	Game.new_game()
	Game.seen_intro = []
	Game.level_path = Game.SMITH_ROOM
	Game.reload_level()
	await wait(1.2)
	var ng := []
	var p := player()
	var m: Node2D = get_tree().current_scene.find_child("Mage", true, false)
	p.global_position = m.global_position + Vector2(-22, -2)
	await wait(0.5)
	if OS.get_cmdline_user_args()[-1] == "room": await wait(4.0)      # ステージ名の文字が消えるまで
	await snap("mage_room")
	if p.interact_target != m:
		ng.append("話しかけられない")
	await tap("interact")
	await wait(0.3)
	var find := func(): return get_tree().current_scene.get_children().filter(func(n): return n.get_script() == load("res://scripts/ui/mage_menu.gd"))
	var menu: CanvasLayer = find.call()[0]
	if not menu._ids.is_empty(): ng.append("覚えていない魔法が出る")
	await snap("mage_empty")
	await tap("roll")
	await wait(0.2)
	if not find.call().is_empty() or get_tree().paused: ng.append("とじない")
	if absf(p.global_position.x - m.global_position.x) > 26.0 or p.state == Player.State.ROLL: ng.append("とじたとき、かってに回避する")
	await wait(0.8)
	p.global_position = m.global_position + Vector2(-22, -2)
	await wait(0.3)
	Game.spells = ["fire_ball", "thunder"]
	await tap("interact")
	await wait(0.3)
	menu = find.call()[0]
	if menu._ids != ["fire_ball", "thunder"]: ng.append(["ならび", menu._ids])
	await tap("interact")
	if Game.spell_level("fire_ball") != 1: ng.append("足りないのに育った")
	Game.gold = 99999
	Game.souls = 99999
	for x in ["fang", "magic", "ember", "crystal"]:
		Game.materials[x] = 20
	await snap("mage_lv1")
	var gold := Game.gold
	await tap("interact")
	await wait(0.6)
	if Game.spell_level("fire_ball") != 2 or Game.gold != gold - 300 or Game.material_count("fang") != 10 or Game.material_count("magic") != 18: ng.append(["Lv2の代金", Game.gold, Game.materials])
	await tap("interact")
	await wait(0.3)
	if Game.spell_level("fire_ball") != 3: ng.append("Lv3にならない")
	if "？？？" not in menu._cost_rows[2].text: ng.append(["第2ワールドの素材が見える", menu._cost_rows[2].text])
	await snap("mage_secret")
	await tap("interact")
	if Game.spell_level("fire_ball") != 3: ng.append("素材がないのに育った")
	for x in Game.MATERIALS:
		Game.materials[x] = 50
	for i in 3:
		await tap("interact")
		await wait(0.1)
	if Game.spell_level("fire_ball") != 5: ng.append("Lv5にならない")
	await snap("mage_max")
	# 7つ全部：文が枠からはみ出さないか、どの段階も育てられるか
	Game.spells = Game.SPELLS.keys()
	Game.skills.append("light_blade")
	menu._ids = Game.known_spells()
	for i in menu._ids.size():
		menu._index = i
		for lv in range(1, 6):
			Game.spell_levels[menu._ids[i]] = lv
			menu._refresh()
			for l in [menu._name, menu._desc, menu._nums, menu._state] + menu._cost_rows + menu._rows:
				var w: float = l.get_theme_font("font").get_string_size(l.text, 0, -1, l.get_theme_font_size("font_size")).x
				if w > l.size.x: ng.append(["はみ出す", l.text, w])
			if lv < 5 and not Spells.can_grow(menu._ids[i]): ng.append(["育てられない", menu._ids[i], lv])
	menu._index = 1
	Game.spell_levels = {"fire_ball": 2, "thunder": 4, "heal": 3}
	menu._refresh()
	await snap("mage_all")
	for i in menu._ids:
		Game.spell_levels[i] = 5
	Game.save_game()
	Game.spell_levels = {}
	Game.load_game()
	if Game.spell_level("wind_blade") != 5: ng.append("セーブ")
	await tap("roll")
	await wait(0.2)
	if get_tree().paused: ng.append("とじない2")
	print("CHECK mage NG=", ng)
	get_tree().quit()


func snap(name_: String) -> void:      # `-- mage lv1` のように書いた名前の写真だけ撮る（1枚20秒くらいかかる）
	if ("mage_" + str(OS.get_cmdline_user_args()[-1])) == name_:
		await shot(name_)


## 素材の数が増える指輪：錬成所で1段階目から5段階目まで育て、落とす数を数える。写真は `-- loot_rings 5`（何段階目か）
func loot_rings() -> void:
	var args := OS.get_cmdline_user_args()
	const CHAIN := ["finder_ring", "grave_ring", "pirate_ring", "treasure_ring", "greed_ring"]
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.0)
	var ng := []
	if Game.loot_count(1) != 1 or Game.loot_count(3, true) != 3 or Game.can_craft("grave_ring"):
		ng.append("なし")
	Game.gold = 99999
	Game.dev_all_worlds = true      # 第2・第3ワールドの素材を使う指輪も見えるように
	Game.souls = 99999
	for m in Game.MATERIALS:
		Game.materials[m] = 99
	var Menu: GDScript = smith_screen()
	Menu.last_tab = 5
	var menu := CanvasLayer.new()
	menu.set_script(Menu)
	get_tree().current_scene.add_child(menu)
	await wait(0.2)
	for i in CHAIN.size():
		var id: String = CHAIN[i]
		var seen: Array = menu._ids.filter(func(x): return x in CHAIN and not Game.craft_secret(x) and not Game._grown(x))
		if seen != ([id] if i == 0 else [CHAIN[i - 1], id]):
			ng.append("一覧 %s %s" % [id, seen])
		menu._index = menu._ids.find(id)
		menu._refresh()
		if args.size() > 1 and args[1] == str(i + 1):
			await shot("ring%d" % (i + 1))
		var e := InputEventAction.new()
		e.action = "interact"
		e.pressed = true
		menu._input(e)
		if menu._hammer != null:
			menu._hammer_done(0)
		if Game.owned != [id] or Game.equipped.get("accessory", "") != id or menu._ids[menu._index] != id:
			ng.append("育てる %s %s" % [id, Game.owned])
		var sum := 0
		for k in 20000:
			sum += Game.loot_count(1)
		var want: float = [1.25, 1.5, 2.0, 2.5, 3.0][i]
		var boss := Game.loot_count(3, true)
		print("LOOT ", Game.EQUIPMENT[id]["name"], " 1体あたり ", sum / 20000.0, " 強敵 ", Game.loot_count(2), " ボス ", boss)
		if absf(sum / 20000.0 - want) > 0.02 or boss != 3 + (1 if i < 2 else 2) or Game.loot_count(0) != 0:
			ng.append("数 " + id)
	if menu._ids.filter(func(x): return x in CHAIN and not Game.craft_secret(x) and not Game._grown(x)) != ["greed_ring"]:
		ng.append("最後の一覧")
	menu.queue_free()
	get_tree().paused = false
	await wait(0.2)
	# ほんとうに敵を倒して、落ちた素材を数える（強敵は必ず2つ → 3倍で6つ）
	Game.materials = {}
	var enemy := dummy(60.0)
	enemy.elite = true
	enemy.souls = 10
	enemy.scene_file_path = "res://scenes/enemies/soldier.tscn"
	enemy.take_hit(9999999.0, player().global_position.x, 1.0, 10.0)
	await wait(0.6)
	var fell := 0
	for d in get_tree().current_scene.find_children("*", "", true, false):
		if d is LootDrop and d.kind not in ["gold", "souls"]:
			fell += d.amount
	print("LOOT 強敵を倒して落ちた数 ", fell)
	if fell != 6:
		ng.append("実戦")
	print("LOOT NG=", ng)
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
	menu.set_script(smith_screen())
	menu.set("last_tab", 0)
	get_tree().current_scene.add_child(menu)
	Game.owned = Game.EQUIPMENT.keys()        # 全部の種類で、名前・説明・右の言葉が はみ出さないか
	var font: Font = menu._font()
	for t in 6:
		menu._set_tab(t)
		for i in menu._ids.size():
			menu._index = i
			for own in [true, false]:
				Game.owned = Game.EQUIPMENT.keys() if own else []
				menu._refresh()
				var right := "会心の出来 ＋5％" if own else ("素材とお金 30％引き" if GearTree.parent(menu._ids[i]) != "" else "")
				if menu._wide(menu._name.text + right) > menu.INFO.size.x - 20.0: print("CHECK 名前の行 ", menu._name.text, own)
				var rects: Array = menu._cost_rects()
				if not rects.is_empty() and rects[-1][1].y > menu.MATS.position.y + 34.0: print("CHECK 値段が4行 ", menu._ids[i], own)
				if menu._desc.get_line_count() > 2:
					print("CHECK 3行 ", menu._ids[i], " ", menu._desc.text)
	Game.owned = []
	for m in Game.MATERIALS:            # もとの素材だけ持っている＝錬成素材が全部「一緒に作る」になる。いちばん長い値段の行
		Game.materials[m] = 0 if Game.REFINED.has(m) else 999
	var together := 0
	Game.dev_all_worlds = true         # 全部のワールドの装備を見る
	for t in 6:
		menu._set_tab(t)
		for i in menu._ids.size():
			menu._index = i
			menu._refresh()
			var rects: Array = menu._cost_rects()
			together += menu._costs.filter(func(c): return c[3]).size()
			if not rects.is_empty() and rects[-1][1].y > menu.MATS.position.y + 34.0: print("CHECK 値段が4行（一緒に作る） ", menu._ids[i])
	print("SMITH 一緒に作る札 ", together)
	for id in Game.SUBWEAPONS:          # サブ武器と素材の説明
		for lv in [1, 2, 3]:
			Game.subs[id] = lv
			menu._refresh_upgrade(id)
			if menu._desc.get_line_count() > 2: print("CHECK 3行 ", id, " ", menu._desc.text)
	menu._set_tab(7)
	for id in Game.REFINED:
		menu._refresh_refine(id)
		if menu._desc.get_line_count() > 2: print("CHECK 3行 ", id)
	Game.owned = []
	menu._set_tab(0)
	menu._index = menu._ids.find("thorn_rapier")
	menu._refresh()
	await shot("smith_traits")
	get_tree().quit()


func use_spell(id: String, sec: float, stage := 4) -> void:
	var p := player()
	Game.mp = 60.0
	Game.spell_equipped = id
	p.stamina = 100.0
	if id == "flame_sword":            # 剣をふる魔法は、動きごと本当に出す
		Game.spell_levels[id] = stage
		p._cast_stage = stage
		p._start_spell()
		await wait(0.12 + sec)
		return
	await tap("skill")                 # 腕をふる動きだけ。魔法は、下で段階を決めて出す
	Game.mp = 0.0
	await wait(0.12)
	Game.mp = 60.0 - Spells.mp(id, stage)
	Spells.cast(p, id, p.tools._atk(1.0), stage)
	await wait(sec)


## 魔法の段階：7種 × Lv1〜5。威力・まわりの敵・MP・しるし・氷づけ・燃える・回復・防ぐ回数が、段階どおりに強くなるか
## 使い方：-- spell_stages 1 ／ -- spell_stages -1（左向き）。そのあとに魔法の名前を書くと、それだけ調べる（分けて同時に回すと早い）
func spell_stages() -> void:
	var args := OS.get_cmdline_user_args()
	var side := int(args[1]) if args.size() > 1 else 1
	var only: Array = Array(args[2].split(",")) if args.size() > 2 else Game.SPELLS.keys()
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.0)
	var p := player()
	var x0 := p.global_position + Vector2(-75 if side == 1 else 75, 0)
	var ng := []
	Game.dev_invincible = true      # 的は なぐられると なぐり返してくる
	for id in only:
		var rows := []
		for lv in range(1, 6):
			p.global_position = x0
			p._set_facing(side)
			p.hp = 20.0
			await wait(0.2)
			var foes := []
			if id not in ["heal", "barrier"]:
				for k in 5:
					foes.append(dummy((60.0 + 32.0 * k) * side, 100000.0, "orc"))
			else:
				foes.append(dummy(34.0 * side, 100000.0, "orc"))
			await wait(0.1)
			Spells.cast(p, id, 20.0, lv)
			var frozen := false
			var burn := 0.0
			var mark := 0.0
			var blocks := 0
			var first := 0.0
			for i in 90:
				await wait(0.05)
				if not is_instance_valid(foes[0]):
					ng.append([id, lv, "敵が消えた", i])
					break
				if id == "barrier" and i > 4 and i % 4 == 0 and p.tools.barrier > 0.0:
					p._invincible = 0.0
					p.take_hit(10.0, p.global_position.x + 20.0)
					blocks += 1
				frozen = frozen or not foes[0].is_physics_processing()
				var st := foes[0].get_node_or_null("WeaponStatus") as WeaponStatus
				if st != null:
					burn = maxf(burn, st._burn)
					mark = st.mark_power if st._mark > 0.0 else mark
				if i == 12:
					first = (100000.0 - foes[0].hp) / 20.0
			if not is_instance_valid(foes[0]):
				continue
			var hurt: Array = foes.map(func(e): return snappedf((100000.0 - e.hp) / 20.0, 0.1))
			var hits := hurt.filter(func(h): return h > 0.3).size()
			var row := {"MP": Spells.mp(id, lv), "はじめ": snappedf(first, 0.01), "全部": hurt}
			if id == "heal":
				row["回復"] = snappedf((p.hp - 20.0) / Game.max_hp(), 0.01)
				if absf(row["回復"] - Spells.of(id, "total", lv)) > 0.03: ng.append([id, lv, row])
			elif id == "barrier":
				row["防いだ回数"] = blocks
				if blocks != int(Spells.of(id, "blocks", lv)) or absf(hurt[0] - Spells.of(id, "power", lv)) > 0.11: ng.append([id, lv, row])
			elif id == "light_blade":
				row["しるし"] = mark
				if mark != Spells.of(id, "mark", lv): ng.append([id, lv, row])
			elif id == "ice_spear":
				row["氷づけ"] = frozen
				if frozen != (lv >= 4): ng.append([id, lv, row])
			elif id == "fire_ball":
				row["燃える秒"] = snappedf(burn, 0.1)
				if absf(burn - Spells.of(id, "burn", lv)) > 0.15: ng.append([id, lv, row])
			elif id == "thunder" and hits != lv:
				ng.append([id, lv, row])
			elif id == "flame_sword":
				row["燃える秒"] = snappedf(burn, 0.1)
				if absf(burn - Spells.of(id, "burn", lv)) > 0.15 or first < Spells.of(id, "power", lv) - 0.05 or first > Spells.of(id, "power", lv) + 0.5: ng.append([id, lv, row])
			if id not in ["heal", "barrier", "fire_ball", "flame_sword"] and absf(hurt[0] - Spells.of(id, "power", lv)) > 0.11:
				ng.append(["威力", id, lv, hurt])
			row["当たった数"] = hits
			rows.append(row)
			for e in foes:
				e.free()
		for i in rows.size():
			print("SPELL ", id, " Lv", i + 1, " ", rows[i])
	for id in Game.SPELLS:
		for list in [Spells.NOTES[id], [Game.SPELLS[id]["desc"]]]:
			for t in list:
				if t.length() > (14 if list.size() == 1 else 20): ng.append(["文が長い", t])
		for lv in range(1, 5):
			var c := Spells.grow_cost(id, lv)
			var world := 1 if lv <= 2 else lv - 1
			for m in c["mats"]:
				if not Game.MATERIALS.has(m): ng.append(["素材がない", id, m])
			if c["mats"].size() > 4 or world > 3: ng.append(["素材が多い", id, lv])
	print("SPELL stages NG=", ng)
	get_tree().quit()


## 魔法7種：威力・残る効果・仕かけ・音の重なりを確かめる
func spells() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	Game.spells = Game.SPELLS.keys()
	Game.skills.append("light_blade")
	var p := player()
	var x0 := p.global_position - Vector2(75, 0)
	var r := {}
	var most := 0
	for side in [1, -1]:
		for id in ["light_blade", "fire_ball", "flame_sword", "ice_spear", "thunder", "wind_blade"]:
			p.global_position = x0 + Vector2(0 if side == 1 else 110, 0)
			p._set_facing(side)
			await wait(0.3)
			var e := dummy(70.0 * side)
			var e2 := dummy(110.0 * side)
			await wait(0.1)
			await use_spell(id, 0.9)
			most = maxi(most, Game._players.filter(func(a): return a.playing).size())
			await wait(3.4)
			var st := e.get_node_or_null("WeaponStatus") as WeaponStatus
			r["%s %d" % [id, side]] = [snappedf((100000.0 - e.hp) / 20.0, 0.01), snappedf((100000.0 - e2.hp) / 20.0, 0.01), "しるし" if st != null and st._mark > 0.0 else ""]
			e.free()
			e2.free()
	p.global_position = x0
	p._set_facing(1)
	await wait(0.3)
	# 光のしるし → 剣で1.6倍、MPが戻る
	var a := dummy(30.0)
	WeaponStatus.on(a).mark(6.0)
	Game.mp = 10.0
	WeaponTraits.strike(p, a, 20.0, 1.0, "attack1")
	var first := 100000.0 - a.hp
	WeaponTraits.strike(p, a, 20.0, 1.0, "attack1")
	r["しるしの剣"] = [first, 100000.0 - a.hp - first, Game.mp]
	a.free()
	# 氷づけ → 元にもどる
	a = dummy(60.0)
	await use_spell("ice_spear", 0.5)
	r["氷づけ"] = not a.is_physics_processing()
	await wait(2.0)
	r["氷がとける"] = a.is_physics_processing()
	a.free()
	# 竜巻：軽い敵は浮く
	a = dummy(50.0)
	a.poise_max = 30.0
	await wait(0.2)
	var y := a.global_position.y
	var top := y
	use_spell("wind_blade", 0.1)
	for i in 60:
		await wait(0.02)
		top = minf(top, a.global_position.y)
	r["巻き上げ px"] = snappedf(y - top, 0.1)
	a.free()
	# 魔法しか効かない敵：全部の攻撃魔法と、火の続きが効く。燃えている剣の火は効かない
	for id in ["light_blade", "fire_ball", "flame_sword", "ice_spear", "thunder", "wind_blade"]:
		p.global_position = x0
		a = dummy(60.0)
		a.magic_only = true
		await use_spell(id, 2.5)
		r["魔法だけの敵 " + id] = snappedf((100000.0 - a.hp) / 20.0, 0.01)
		a.free()
	# いやしの光・バリア
	p.global_position = x0
	p.hp = 20.0
	await use_spell("heal", 4.6)
	r["回復"] = snappedf((p.hp - 20.0) / Game.max_hp(), 0.01)
	a = dummy(40.0)
	await use_spell("barrier", 0.3, 1)
	var hp0 := p.hp
	p._invincible = 0.0
	p.take_hit(30.0, p.global_position.x + 20.0)
	await wait(0.1)
	r["バリア"] = [p.hp == hp0, (100000.0 - a.hp) / 20.0, p.tools.barrier, p.has_node("BarrierShell")]
	a.free()
	# 弱い敵を倒しても、こわれない
	for id in ["light_blade", "fire_ball", "flame_sword", "ice_spear", "thunder", "wind_blade"]:
		p.global_position = x0
		a = dummy(60.0, 5.0)
		await use_spell(id, 1.5)
		r["倒す " + id] = not is_instance_valid(a) or a.state == Enemy.State.DEAD
	for k in r:
		print("SPELL ", k, " ", r[k])
	print("SPELL 同時に鳴っている音（最大） ", most, " / ", Game._players.size())
	get_tree().quit()


## 魔法の仕かけ：光の水晶・つたのかべ・ボス
func spells_world() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	Game.spells = Game.SPELLS.keys()
	Game.skills.append("light_blade")
	var p := player()
	var x0 := p.global_position - Vector2(75, 0)
	p.global_position = x0
	p._set_facing(1)
	await wait(0.3)
	var n: Node2D = load("res://scenes/props/crystal_switch.tscn").instantiate()
	n.set("link", "test_crystal")
	get_tree().current_scene.add_child(n)
	n.global_position = x0 + Vector2(70, 0)
	await wait(0.2)
	await use_spell("light_blade", 1.2)
	print("WORLD 光の水晶 ", n._on)
	n.free()
	var wall := Barrier.new()          # つたのかべ
	wall.kind = "vines"
	wall.barrier_id = "test_vines"
	wall.position = x0 + Vector2(70, 0)
	var cs := CollisionShape2D.new()
	cs.shape = RectangleShape2D.new()
	cs.shape.size = Vector2(32, 48)
	cs.position = Vector2(0, -24)
	wall.add_child(cs)
	get_tree().current_scene.add_child(wall)
	var behind := dummy(100.0)
	await wait(0.2)
	await use_spell("ice_spear", 1.2)
	print("WORLD つた：氷では開かず、奥の敵にも当たらない ", is_instance_valid(wall) and behind.hp == 100000.0)
	await use_spell("thunder", 1.2)
	print("WORLD つた：かべの向こうに雷は落ちない ", behind.hp == 100000.0)
	await use_spell("fire_ball", 1.2)
	print("WORLD つた：火で開く ", not is_instance_valid(wall))
	behind.free()
	var b: Boss = load("res://scenes/enemies/boss_bishop.tscn").instantiate()
	get_tree().current_scene.add_child(b)
	b.global_position = x0 + Vector2(70, -1)
	await wait(0.3)
	b.hp = 99999.0
	b.max_hp = 99999.0
	b.active = true
	b.poise_max = 99999.0
	Game.dev_invincible = true
	var v := b.move_speed
	for id in Game.SPELLS:
		p.global_position = x0
		var h := b.hp
		await use_spell(id, 1.6)
		print("WORLD ボス ", id, " ", snappedf((h - b.hp) / 20.0, 0.01), " 動ける=", b.is_physics_processing())
	await wait(4.0)
	print("WORLD ボスの速さが戻る ", b.move_speed == v)
	get_tree().quit()


## 魔法を本当に使って、1コマずつ写真にする（15コマ／秒）。`-- spell_movie thunder,heal` のように選ぶ
func spell_movie() -> void:
	RenderingServer.render_loop_enabled = false     # 待つ間は描かない（--fixed-fps 60 が要る。GPUの粒を使うようになったら消す）
	var args := OS.get_cmdline_user_args()
	var only := args[1].split(",")
	var only_frames := Array(args[2].split(",")) if args.size() > 2 else []
	var stage := int(args[3]) if args.size() > 3 else 4      # 段階（写真の名前は m_魔法_コマ、段階を書くと m段階_魔法_コマ）
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.0)
	for l in get_tree().current_scene.find_children("*", "Label", true, false):
		l.visible = false
	var p := player()
	# 小さい画面だけを描く（全体を描くと1コマ4秒かかる）
	var sv := SubViewport.new()
	sv.size = Vector2i(220, 130)
	sv.world_2d = get_viewport().world_2d
	sv.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	get_viewport().canvas_cull_mask = 0
	var x0 := p.global_position - Vector2(75, 0)
	for id in only:
		p.global_position = x0
		p._set_facing(1)
		await wait(0.3)
		var ground: Vector2 = p.global_position
		sv.canvas_transform = Transform2D(0.0, Vector2(56, 112) - ground.round())
		var par := p.get_parent()
		var e := dummy(92.0)
		var e2 := dummy(128.0)
		await wait(0.2)
		Game.spells = Game.SPELLS.keys()
		if not Game.skills.has("light_blade"):
			Game.skills.append("light_blade")
		e2.poise_max = 40.0
		if id == "heal":
			p.hp = 20.0
		for i in 36:
			if i == 2:
				use_spell(id, 0.0, stage)
			if id == "barrier" and i == 18:
				p._invincible = 0.0
				p.take_hit(10.0, p.global_position.x + 20.0)
			for k in 3:
				await get_tree().physics_frame
			if not only_frames.is_empty() and str(i) not in only_frames:
				continue
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			RenderingServer.render_loop_enabled = false
			sv.get_texture().get_image().save_png(out + "m%s_%s_%02d.png" % [str(stage) if args.size() > 3 else "", id, i])
		await wait(0.6)
		e.free()
		e2.free()
	get_tree().quit()


## 魔法の説明が、えらぶ輪と持ち物メニューで はみ出さないか（写真2枚。`-- spell_menu ring` か inv）
func spell_menu() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.0)
	Game.spells = Game.SPELLS.keys()
	Game.skills.append("light_blade")
	Game.spell_equipped = "barrier"
	for id in Game.SUBWEAPONS:
		Game.subs[id] = 1
		Game.materials["arrow_bone"] = 30
	Game.sub_equipped = "hookshot"
	if "sub" in OS.get_cmdline_user_args():      # サブ武器のほう
		hold("ring_sub", true)
		await wait(0.6)
		await shot("sub_ring")
		hold("ring_sub", false)
		await wait(0.3)
		await tap("inventory")
		await wait(0.2)
		var menu: Node = get_tree().get_first_node_in_group("inventory_menu")
		menu.switch_tab(-2)
		menu._index = menu._ids.find("hookshot")
		menu._refresh()
		await wait(0.1)
		await shot("sub_inv")
	elif "ring" in OS.get_cmdline_user_args():
		hold("ring_spell", true)
		await wait(0.6)
		await shot("spell_ring")
	else:
		await tap("inventory")
		await wait(0.2)
		get_tree().get_first_node_in_group("inventory_menu").switch_tab(-1)
		await wait(0.1)
		await shot("spell_inv")
	get_tree().quit()


## サブ武器を本当に使って、1コマずつ写真にする（15コマ／秒）。`-- sub_movie bow,whip 1 n 6,8,10`＝武器・Lv・名前の頭・写すコマ（省くと全部）
func sub_movie() -> void:
	RenderingServer.render_loop_enabled = false     # 待つ間は描かない（--fixed-fps 60 が要る。GPUの粒を使うようになったら消す）
	var args := OS.get_cmdline_user_args()
	var lv := int(args[2]) if args.size() > 2 else 1
	var head: String = args[3] if args.size() > 3 else "n"
	var only := Array(args[4].split(",")) if args.size() > 4 else []
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.0)
	for l in get_tree().current_scene.find_children("*", "Label", true, false):
		l.visible = false
	var p := player()
	var sv := SubViewport.new()
	sv.size = Vector2i(220, 130)
	sv.world_2d = get_viewport().world_2d
	sv.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	get_viewport().canvas_cull_mask = 0
	var x0 := p.global_position - Vector2(75, 0)
	for id: String in args[1].split(","):
		p.global_position = x0
		p._set_facing(1)
		await wait(0.3)
		var ground: Vector2 = p.global_position
		sv.canvas_transform = Transform2D(0.0, Vector2(56, 112) - ground.round())
		var near: bool = id in ["torch", "hammer", "mirror"]
		var e := dummy(44.0 if near else (78.0 if id == "whip" else 100.0))
		var e2 := dummy(e.global_position.x - ground.x + 34.0)
		for d in [e, e2]:
			d.poise_max = 40.0
		await wait(0.2)
		Game.subs = {id: lv}
		Game.materials["arrow_bone"] = 30
		Game.sub_equipped = id
		for i in 36:
			if i == 2 or (id == "knife" and i in [9, 16]):
				p.stamina = 100.0
				p.tools._cool = 0.0
				tap("sub", 0.05)
			if id == "mirror" and i == 1:
				var shot: Node2D = load("res://scenes/props/arrow.tscn").instantiate()
				p.get_parent().add_child(shot)
				shot.global_position = ground + Vector2(110, -16)
				shot.launch(Vector2(-1, 0), 10.0)
			for k in 4:
				await get_tree().physics_frame
			if not only.is_empty() and str(i) not in only:
				continue
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			RenderingServer.render_loop_enabled = false
			sv.get_texture().get_image().save_png(out + "%s_%s_%02d.png" % [head, id, i])
		await wait(0.8)
		for d in [e, e2]:
			if is_instance_valid(d):
				d.free()
	get_tree().quit()


func use_sub(id: String, lv: int, sec: float) -> void:
	var p := player()
	Game.subs[id] = lv
	Game.materials["arrow_bone"] = 30
	Game.sub_equipped = id
	p.stamina = 100.0
	p.tools._cool = 0.0
	await tap("sub", 0.05)
	await wait(sec)


## サブ武器10種：Lv1〜3の威力（弱攻撃1発＝1.0）と効果。`-- subs 1` で右向き、-1 で左向き
func subs() -> void:
	var side := int(OS.get_cmdline_user_args()[1])
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	var x0 := p.global_position - Vector2(75, 0) + Vector2(0 if side == 1 else 130, 0)
	for id: String in Game.SUBWEAPONS:
		if id == "torch":          # 攻撃しない道具。test_stages.gd の dark_play で調べる
			continue
		var row := []
		for lv in [1, 2, 3]:
			p.global_position = x0
			p.velocity = Vector2.ZERO
			p._set_facing(side)
			p.hp = Game.max_hp()        # 長いテストの間に、的の敵にやられないように
			await wait(0.25)
			var gap: float = {"torch": 30.0, "hammer": 34.0, "mirror": 36.0, "whip": 82.0 if lv == 1 else 104.0}.get(id, 80.0)
			var e := dummy(gap * side)
			var e2 := dummy((gap + (30.0 if id != "whip" else -45.0)) * side)
			await wait(0.1)
			await use_sub(id, lv, 1.2)
			var st := e.get_node_or_null("WeaponStatus") as WeaponStatus
			var tag := ""
			if st != null:
				tag = "火" if st._burn > 0.0 else ("毒" if st._poison > 0.0 else "") + ("遅" if st._slow > 0.0 else "") + ("ナイフ%d" % st._knives if st._knives > 0 else "")
			await wait(2.6)
			row.append([snappedf((100000.0 - e.hp) / 20.0, 0.01), snappedf((100000.0 - e2.hp) / 20.0, 0.01), tag])
			e.free()
			e2.free()
		print("SUB ", side, " ", id, " ", row, " ポーズ=", p.sprite.animation)
	get_tree().quit()


## サブ武器の仕かけ・動き：的・つた・ひび・フック・ナイフと剣・鏡・ブーメランの落とし物・倒したとき
func subs_world() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var p := player()
	var x0 := p.global_position - Vector2(75, 0)
	var home := func() -> void:
		p.global_position = x0
		p.velocity = Vector2.ZERO
		p._set_facing(1)
		await wait(0.25)
	await home.call()
	# 仕かけ
	for c in [["vines", "torch", true], ["vines", "knife", true], ["vines", "boomerang", true], ["vines", "whip", true], ["vines", "gun", false], ["crack", "bomb", true], ["crack", "hammer", true], ["crack", "bow", false]]:
		await home.call()
		Game.collected.clear()
		var wall := Barrier.new()
		wall.kind = c[0]
		wall.barrier_id = "t"
		var cs := CollisionShape2D.new()
		cs.shape = RectangleShape2D.new()
		cs.shape.size = Vector2(32, 48)
		cs.position = Vector2(0, -24)
		wall.add_child(cs)
		wall.position = x0 + Vector2(52, 0)
		get_tree().current_scene.add_child(wall)
		var behind := dummy(92.0)
		await wait(0.1)
		if c[1] == "torch":        # 灯して、つたのすぐ前へ
			p.global_position.x = wall.global_position.x - 26.0
		await use_sub(c[1], 1, 1.3)
		p.tools.put_out()
		print("SUBW ", c[0], " に ", c[1], " ", "OK" if (not is_instance_valid(wall)) == c[2] else "NG", " 奥の敵=", (100000.0 - behind.hp) / 20.0)
		if is_instance_valid(wall):
			wall.free()
		behind.free()
	for id in ["bow", "boomerang", "gun", "knife"]:
		await home.call()
		Game.collected.clear()
		var t := ShotTarget.new()
		t.collision_layer = 16
		t.collision_mask = 0
		t.link = "tt"
		var cs := CollisionShape2D.new()
		cs.shape = CircleShape2D.new()
		cs.shape.radius = 9.0
		t.add_child(cs)
		t.position = x0 + Vector2(90, -17)
		get_tree().current_scene.add_child(t)
		await wait(0.1)
		await use_sub(id, 1, 0.9)
		print("SUBW 的に ", id, " ", "OK" if t._on else "NG")
		t.free()
	# フック：軽い敵は手前に来る、重い敵には飛びこむ
	await home.call()
	var a := dummy(100.0)
	a.poise_max = 2.0
	await wait(0.1)
	await use_sub("hookshot", 1, 0.7)
	print("SUBW フック：軽い敵との間 ", snappedf(a.global_position.x - p.global_position.x, 0.1), "（はじめ100）")
	a.free()
	await home.call()
	a = dummy(100.0)
	await wait(0.1)
	await use_sub("hookshot", 1, 0.7)
	print("SUBW フック：重い敵へ飛んだ ", snappedf(p.global_position.x - x0.x, 0.1))
	a.free()
	# フック：かべへ飛ぶ（まっすぐと、ななめ上）
	for up in [false, true]:
		await home.call()
		var block := StaticBody2D.new()
		var bs := CollisionShape2D.new()
		bs.shape = RectangleShape2D.new()
		bs.shape.size = Vector2(16, 200)
		block.add_child(bs)
		block.position = x0 + Vector2(90, -60)
		get_tree().current_scene.add_child(block)
		await wait(0.1)
		var y0 := p.global_position.y
		hold("jump", up)
		await use_sub("hookshot", 1, 0.0)
		var far := 0.0
		var high := 0.0
		for i in 40:
			await wait(0.02)
			far = maxf(far, p.global_position.x - x0.x)
			high = maxf(high, y0 - p.global_position.y)
		hold("jump", false)
		print("SUBW フックで かべへ ", "ななめ " if up else "まっすぐ ", snappedf(far, 0.1), " 高さ ", snappedf(high, 0.1))
		block.free()
		await wait(0.5)
	# ナイフ5本 → 剣
	await home.call()
	a = dummy(40.0)
	for i in 6:
		await use_sub("knife", 1, 0.25)
	var n: int = WeaponStatus.on(a)._knives
	var h := a.hp
	WeaponTraits.strike(p, a, 20.0, 1.0, "attack1")
	print("SUBW 刺さったナイフ ", n, " 剣の威力 ", (h - a.hp) / 20.0, " のこり ", WeaponStatus.on(a)._knives)
	a.free()
	# 鏡：矢を返す（Lv1 と Lv3）
	for lv in [1, 3]:
		await home.call()
		a = dummy(100.0)
		await use_sub("mirror", lv, 0.0)
		await wait(0.2)
		var s: Node2D = load("res://scenes/props/arrow.tscn").instantiate()
		p.get_parent().add_child(s)
		s.global_position = x0 + Vector2(70, -16)
		s.launch(Vector2(-1, 0), 10.0)
		p.hp = 100.0
		await wait(0.9)
		print("SUBW 鏡 Lv", lv, " 主人公HP=", p.hp, " 敵へ=", (100000.0 - a.hp) / 20.0)
		a.free()
	# ブーメランが落とし物を持ち帰る
	await home.call()
	Game.drop_loot(x0 + Vector2(80, -4), "", 0, 5)
	await wait(0.6)
	await use_sub("boomerang", 1, 1.4)
	for l in get_tree().get_nodes_in_group("loot"):
		print("SUBW 落とし物までの距離 ", snappedf(absf(l.global_position.x - p.global_position.x), 0.1), "（はじめ80）")
	# 弱い敵を倒してもこわれない
	for id: String in Game.SUBWEAPONS:
		if id == "torch":
			continue
		await home.call()
		a = dummy(34.0 if id in ["torch", "hammer", "mirror"] else 60.0, 1.0)
		await use_sub(id, 3, 1.3)
		if is_instance_valid(a) and a.state != Enemy.State.DEAD:
			print("SUBW 倒せていない ", id, " hp=", a.hp)
	# ボスを打ち上げない
	var b: Boss = load("res://scenes/enemies/boss_bishop.tscn").instantiate()
	get_tree().current_scene.add_child(b)
	b.global_position = x0 + Vector2(40, -1)
	await wait(0.3)
	b.hp = 99999.0
	b.max_hp = 99999.0
	b.active = true
	Game.dev_invincible = true
	for id: String in Game.SUBWEAPONS:
		await home.call()
		b.global_position = x0 + Vector2(40, -1)
		var top := 0.0
		h = b.hp
		use_sub(id, 3, 1.0)
		for i in 50:
			await wait(0.02)
			top = maxf(top, x0.y - b.global_position.y)
		print("SUBW ボス ", id, " ", snappedf((h - b.hp) / 20.0, 0.01), " 浮いた高さ=", snappedf(top, 0.1))
	get_tree().quit()


## 落とし物：いろいろなステージのいろいろな場所で落として、壁の中・空中・がけの外で止まらないか、数が合うか、拾えるか
func loot_real() -> void:
	var ng := []
	var kinds: Array = LootDrop.STUFF.keys()
	for m in Game.MATERIALS:
		if (Game.REFINED.has(m) == LootDrop.STUFF.has(m) and not Items.ARROWS.has(m)) or (not Game.REFINED.has(m) and not LootTable.ROWS.has(m)):
			ng.append("表にない " + m)
	for f in LootDrop.FEEL:
		for s in (["coin1", "coin2", "coin3"] if f == "coin" else [f]):
			if not ResourceLoader.exists("res://assets/audio/loot_%s.wav" % s):
				ng.append("音 " + s)
	var args := OS.get_cmdline_user_args()
	Game.new_game()
	Game.dev_invincible = true
	get_tree().change_scene_to_file("res://scenes/levels/%s.tscn" % args[1])
	await wait(1.0)
	var scene: Node2D = get_tree().current_scene
	var space := scene.get_world_2d().direct_space_state
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var p := player()
	p.set_physics_process(false)
	var all := []
	var tight := 0
	seed(5)
	for i in 160:
		var pos := p.global_position + Vector2(40 + i * 23, -12)
		var free := false
		for up in 40:
			var q := PhysicsPointQueryParameters2D.new()
			q.position = pos
			q.collision_mask = 1
			if space.intersect_point(q).is_empty():
				free = true
				break
			pos.y -= 16.0
		if not free:
			continue
		var n := get_tree().get_nodes_in_group("loot").size()
		if LootDrop.spawn(scene, pos, kinds[i % kinds.size()], 1 + i % 9):
			all.append(get_tree().get_nodes_in_group("loot")[n])
	await wait(3.5)
	var count := 0
	for d: LootDrop in all:
		if not d._landed:
			ng.append("拾えない %s" % d.kind)
		tight += 1 if d._right - d._left < 16.0 else 0
		for q: Dictionary in d._pieces:
			count += 1
			var at: Vector2 = d.global_position + q.at
			var inside := PhysicsPointQueryParameters2D.new()
			inside.position = at + Vector2(0, -1)
			inside.collision_mask = 1
			if not space.intersect_point(inside).is_empty():
				ng.append("壁の中 %s %s" % [d.kind, at])
			if d._stuff() == "air":
				continue
			if not q.still:
				ng.append("止まらない %s %s" % [d.kind, q.vel])
			var foot := at.y + d._foot(q)
			var hit := LootDrop._down(space, Vector2(at.x, foot - 8.0), 14.0)
			if hit.is_empty() or absf(hit["position"].y - foot) > 4.0:
				ng.append("浮いている %s %s" % [d.kind, at])
	print("LOOT ", args[1], " 落とした数 ", all.size(), " 絵 ", count, " せまい所 ", tight)
	# 拾う
	Game.gold = 0
	Game.materials = {}
	var d0: LootDrop = null
	for d: LootDrop in all:
		if d.kind == "gold":
			d0 = d
	var money := d0.amount
	d0.interact(p)
	if Game.gold != money or d0.is_in_group("loot"):
		ng.append("拾った数 %s" % Game.gold)
	await wait(0.6)
	if is_instance_valid(d0):
		ng.append("消えない")
	print("LOOT NG=", ng.size(), " ", ng.slice(0, 12))
	get_tree().quit()


## 落とし物の写真： -- loot_shots <ステージ> <x> <素材> <数> <お金> <秒,秒…>
func loot_shots() -> void:
	var a := OS.get_cmdline_user_args()
	Game.new_game()
	Game.dev_invincible = true
	get_tree().change_scene_to_file("res://scenes/levels/%s.tscn" % a[1])
	await wait(1.2)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	seed(3)
	var p := player()
	for i in a[3].split(",").size():
		Game.drop_loot(p.global_position + Vector2(int(a[2]) + i * 62, -4), a[3].split(",")[i], int(a[4]), int(a[5]))
	var now := 0.0
	for s in a[6].split(","):
		await wait(float(s) - now)
		now = float(s)
		await shot("loot_%s_%s" % [a[1], s])
	get_tree().quit()


## ブーメランで落とし物を持ち帰る（手の高さから、地面の物に届くか）。拾えて数も合うか
func loot_carry() -> void:
	Game.new_game()
	Game.go_dev_room()
	await wait(1.0)
	var p := player()
	var ng := []
	Game.gold = 0
	Game.materials = {}
	p._set_facing(1)
	Game.drop_loot(p.global_position + Vector2(70, -4), "bone", 3, 50)
	await wait(1.5)
	await use_sub("boomerang", 1, 2.4)
	for l in get_tree().get_nodes_in_group("loot"):
		if absf(l.global_position.x - p.global_position.x) > 20.0 or not l._landed or absf(l.global_position.y - p.global_position.y) > 6.0:
			ng.append([l.kind, l.global_position - p.global_position, l._landed])
	await tap("interact")
	await wait(0.6)
	if Game.gold != 50 or Game.materials.get("bone", 0) != 3 or not get_tree().get_nodes_in_group("loot").is_empty():
		ng.append([Game.gold, Game.materials])
	print("LOOT carry NG=", ng)
	get_tree().quit()


## 落とし物の動画（音つき）： godot --write-movie x.avi --fixed-fps 30 … -- loot_movie
func loot_movie() -> void:
	seed(11)
	Game.new_game()
	Game.dev_invincible = true
	get_tree().change_scene_to_file("res://scenes/levels/stage1_forest.tscn")
	await wait(0.6)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var p := player()
	p.global_position.x += 130
	p._set_facing(1)
	Game.gold = 0
	RenderingServer.render_loop_enabled = true
	var i := 0
	for n in ["skeleton", "soldier"]:
		var e: Enemy = load("res://scenes/enemies/%s.tscn" % n).instantiate()
		get_tree().current_scene.get_node("Enemies").add_child(e)
		e.global_position = p.global_position + Vector2(52, -4)
		e.set_physics_process(false)
		e.souls = 0
		e.set("revives", 0)
		await wait(0.35)
		await tap("attack")
		await wait(0.12)
		e.take_hit(9999.0, p.global_position.x, 1.0, 0.0)
		Game.drop_loot(e.global_position, ["bone", "steel"][i], [3, 2][i], [60, 320][i])
		await wait(1.5)
		await tap("move_right", 0.3)
		await tap("interact")
		await wait(0.7)
		i += 1
	get_tree().quit()


## 前のステージ・前のワールドの素材：どのステージで何が出るか、出る数は決めた確率どおりか、実際に敵を倒して落ちるか
func carry_drops() -> void:
	Game.new_game()
	var ng := []
	var levels := Game.travel_levels()
	for i in levels.size():
		var lv: Dictionary = levels[i]
		var pools := Game.carry_pools(lv)
		var world := Game.world_of(lv["path"])
		var first := i == 0 or Game.world_of(levels[i - 1]["path"]) != world
		if pools["stage"].is_empty() != first or pools["world"].is_empty() != (world < 1) or pools["older"].is_empty() != (world < 2):
			ng.append([lv["name"], "空のはず・あるはず", pools])
		for j in i:      # 1つ前のステージと、1つ前のワールドの素材は ぜんぶ出る
			var ago := world - Game.world_of(levels[j]["path"])
			if j == i - 1 or ago == 1:
				for m in Game.stage_materials(levels[j]) + [Game.stage_boss_material(levels[j])]:
					if m != "" and Game.RARITY[m] < 5 and not pools["stage" if ago == 0 else "world"].has(m):
						ng.append([lv["name"], m])
		var later := []
		for j in range(i, levels.size()):
			if Game.world_of(levels[j]["path"]) > world:
				later.append_array(Game.stage_materials(levels[j]))
		for m in later:
			for key in pools:
				if pools[key].has(m):
					ng.append([lv["name"], "先の素材", m])
		for key in ["stage", "world", "older"]:
			for m in pools[key]:
				if Game.RARITY[m] >= 5:
					ng.append([lv["name"], "ふつうの敵から★5", m])
		Game.level_path = lv["path"]
		var n := 0
		for k in 4000:
			for m in Game.carry_loot(1):
				n += 1
				if Game.RARITY[m] >= 5:
					ng.append([lv["name"], "★5", m])
		var rare := 0
		for m in Game.carry_loot(2):
			rare += 1 if Game.RARITY[m] >= 5 else 0
		if rare != (1 if world > 0 else 0):
			ng.append([lv["name"], "強敵の★5", rare])
		var want := 0.0
		for key in Game.CARRY:
			want += 0.0 if pools[key].is_empty() else Game.CARRY[key]
		if absf(n / 4000.0 - want) > 0.12:
			ng.append([lv["name"], "1体あたり", n / 4000.0, want])
		print("LOOT ", lv["name"], " 1体あたり ", snappedf(n / 4000.0, 0.01))
	# 実際に倒す（第2ワールドのさんごの洞くつ）
	Game.level_path = "res://scenes/levels/w2_2_coral.tscn"
	get_tree().change_scene_to_file(Game.level_path)
	Game.dev_invincible = true
	await wait(1.0)
	var got := {}
	for i in 24:
		var e := dummy(60.0, 10.0, "w2_crab")
		e.souls = 5
		e.take_hit(99999.0, player().global_position.x, 0.0, 0.0)
	await wait(1.0)
	for l in get_tree().get_nodes_in_group("loot"):
		got[l.kind] = int(got.get(l.kind, 0)) + l.amount
	print("LOOT 24体 ", got)
	if not (got.has("iron") or got.has("steel")) or not (got.has("shell") or got.has("doubloon") or got.has("jelly")):
		ng.append("落ちない")
	var fps0 := Time.get_ticks_usec()
	for k in 60:
		await get_tree().process_frame
	print("LOOT 落とし物 ", get_tree().get_nodes_in_group("loot").size(), " 個で 60コマ ", (Time.get_ticks_usec() - fps0) / 1000, "ms")
	print("LOOT NG=", ng)
	get_tree().quit()


## 素材の説明と、かがり火の移動の画面の写真（前の場所の素材の1行）
func carry_shots() -> void:
	RenderingServer.render_loop_enabled = false
	Game.new_game()
	Game.go_dev_room()
	await wait(1.0)
	for m in ["bone", "coral", "petal"]:
		Game.materials[m] = 3
	for lv in Game.travel_levels():
		for b in lv["bonfires"]:
			Game.lit_bonfires.append(b["id"])
	Game.level_path = "res://scenes/levels/stage4_cathedral.tscn"
	for path in ["res://scripts/ui/travel_menu.gd", "res://scripts/ui/inventory_menu.gd"]:
		var menu := CanvasLayer.new()
		menu.set_script(load(path))
		get_tree().current_scene.add_child(menu)
		await get_tree().process_frame
		if path.contains("inventory"):
			menu._tab = menu.TABS.size() - 1
			for i in menu.TABS.size():
				if menu.TABS[i]["name"] == "素材":
					menu._tab = i
			menu._refresh()
		else:
			for k in 11:
				menu._index += 1 if k > 0 else 0
			menu._refresh()
		await shot("carry_" + path.get_file().get_basename())
		menu.queue_free()
		await get_tree().process_frame
	get_tree().quit()


## レア度ごとの落ちやすさ：同じ敵のもとの確率で、★1〜4 をそれぞれ倒して数える（めずらしいほど少ないはず）。前の場所の素材も数える
func rarity_drops() -> void:
	Game.new_game()
	Game.go_dev_room()
	await wait(1.0)
	Game.dev_invincible = true
	var ng := []
	var rate := {}
	for pair in [[1, "wolf"], [2, "orc"], [3, "gazer"], [4, "reaper"], ["火の石", "smith"]]:
		var got := 0
		for i in 120:
			var e := dummy(60.0, 10.0, pair[1])
			e.souls = 1
			e.elite = false
			e.set("revives", 0)
			e.take_hit(99999.0, player().global_position.x, 0.0, 0.0)
			if i % 30 == 29:
				await wait(0.6)
				for l in get_tree().get_nodes_in_group("loot"):
					got += l.amount if l.kind != "gold" else 0
					l.remove_from_group("loot")
					l.queue_free()
		rate[pair[0]] = got / 120.0
		if absf(rate[pair[0]] - 0.6 * Game.RARITY_DROP.get(pair[0], 0.65 * 1.9)) > 0.17:
			ng.append(pair)
	print("LOOT レア度ごとの確率 ", rate)
	Game.level_path = "res://scenes/levels/w2_3_town.tscn"
	var stars := {}
	for i in 6000:
		var c := Game.carry_loot(1)
		for m in c:
			stars[m] = int(stars.get(m, 0)) + 1
	for a in stars:
		for b in stars:
			if a not in ["iron", "steel"] and b not in ["iron", "steel"] and Game.RARITY[a] == 1 and Game.RARITY[b] == 4 and stars[a] <= stars[b]:
				ng.append([a, b])
	print("LOOT 沈んだ町 ", stars)
	print("LOOT NG=", ng)
	get_tree().quit()


## 錬成所の一覧で「作れる物」が見分けられるか： -- smith_marks <タブの番号>
func smith_marks() -> void:
	RenderingServer.render_loop_enabled = false
	Game.new_game()
	Game.go_dev_room()
	await wait(1.0)
	Game.gold = 2600
	Game.souls = 900
	Game.owned = ["bone_sword", "bone_helm"]
	Game.equipped = {"weapon": "bone_sword"}
	Game.subs = {"bow": 1, "bomb": 3, "knife": 1}
	for m in {"bone": 30, "fang": 12, "iron": 30, "hide": 12, "silk": 5, "ingot": 3, "leather": 2, "steel": 6, "hardbone": 2}:
		Game.materials[m] = {"bone": 30, "fang": 12, "iron": 30, "hide": 12, "silk": 5, "ingot": 3, "leather": 2, "steel": 6, "hardbone": 2}[m]
	var menu := CanvasLayer.new()
	menu.set_script(smith_screen())
	get_tree().current_scene.add_child(menu)
	await get_tree().process_frame
	var ng := []
	for t in menu.TABS.size():
		menu._set_tab(t)
		var any := false
		for id in menu._lists[t]:
			any = any or menu._can_make(id, menu.TABS[t][1])
		if menu._tab_can[t] != any:
			ng.append(menu.TABS[t][0])
		print("LOOT ", menu.TABS[t][0], " ", menu._ids.filter(func(x): return menu._can_make(x, menu.TABS[t][1])))
	menu._set_tab(int(OS.get_cmdline_user_args()[1]))
	await shot("marks_" + OS.get_cmdline_user_args()[1])
	print("LOOT NG=", ng)
	get_tree().quit()


## 装備の見た目の写真。まとめて着けた姿と、持ち物の画面。 gear_look <組の番号>
func gear_look() -> void:
	var sets := [["bone_sword", "bone_armor", "bone_shield", "bone_helm", "wolf_shoes", "ash_cape"], ["steel_sword", "steel_armor", "steel_shield", "steel_helm", "iron_boots", "ash_cape"],
		["dragon_sword", "dragon_armor", "dragon_shield", "dragon_helm", "dragon_boots", "ash_cape"], ["pirate_cutlass", "pirate_coat", "shell_shield", "pirate_hat", "wave_boots", "ash_cape"],
		["sea_trident", "mermaid_mail", "deep_shield", "deep_helm", "deep_boots", "silk_cape"], ["thorn_rapier", "leaf_robe", "amber_shield", "amber_crown", "leaf_shoes", "petal_cape"],
		["beetle_greatsword", "beetle_armor", "beetle_shield", "beetle_helm", "toad_boots", "ash_cape"], ["ember_sword", "ember_armor", "ember_shield", "magic_crown", "ember_boots", "ash_cape"]]
	var n := int(OS.get_cmdline_user_args()[1])
	RenderingServer.render_loop_enabled = false
	var ng := []
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.0)
	for id in Game.EQUIPMENT:
		var it: Dictionary = Game.EQUIPMENT[id]
		if not (ResourceLoader.exists("res://assets/icons/%s.png" % id)):
			ng.append("アイコンがない " + id)
		if not (Game.TINTS.has(it["tint"])):
			ng.append("色がない " + id)
		if it.has("form"):
			if not ResourceLoader.exists("res://assets/sprites/hero/%s.png" % it["form"]):      # 重ね絵は1枚になった（_m.png は無くなった。本体 2026-12-31）
				ng.append("形の絵がない " + id)
		else:
			if not (it["slot"] == "accessory"):
				ng.append("形がない " + id)
		Game.owned.append(id)
	Game.equipped = {}
	for id in sets[n]:
		Game.equipped[Game.EQUIPMENT[id]["slot"]] = id
	Game.equipment_changed.emit()
	await wait(0.6)
	print("LOOT NG=", ng)
	if n == 0:
		print("LOOT 装備 ", Game.EQUIPMENT.size())
	await shot("gear_%d" % n)
	RenderingServer.render_loop_enabled = false
	var menu := CanvasLayer.new()
	menu.set_script(load("res://scripts/ui/inventory_menu.gd"))
	get_tree().current_scene.add_child(menu)
	await get_tree().process_frame
	await shot("gearmenu_%d" % n)
	get_tree().quit()


## 錬成の樹：割引・まとめて作る・目標・ハンマー・打ち直し・行く場所
func forge_tree() -> void:
	RenderingServer.render_loop_enabled = false
	Game.new_game()
	Game.go_dev_room()
	await wait(1.0)
	var ng := []
	for id in Game.EQUIPMENT:
		if not GearTree.TREE.has(id): ng.append("樹に無い " + id)
	for id in GearTree.TREE:
		if not Game.EQUIPMENT.has(id): ng.append("装備に無い " + id)
	# 割引
	var full := Game.craft_cost("iron_sword")
	Game.owned = ["bone_sword"]
	var low := Game.craft_cost("iron_sword")
	if low["gold"] != ceili(full["gold"] * 0.7 - 0.001): ng.append(["割引", full, low])
	# まとめて作る：もとの素材だけで、錬成素材のいる装備を作る。へった数を手で数えた数とくらべる
	Game.owned = []
	Game.gold = 999999
	Game.souls = 999999
	for id in ["steel_sword", "dragon_sword", "heartwood_sword", "steel_armor"]:
		Game.materials = {}
		if Game.can_craft(id): ng.append(["素材なしで作れる", id])
		var plan := Game.craft_plan(Game.craft_cost(id))
		Game.materials = plan["short"].duplicate()
		var g := Game.gold
		var one: String = plan["short"].keys()[0]
		Game.materials[one] -= 1
		if Game.can_craft(id): ng.append(["1つ足りないのに作れる", id])
		Game.materials[one] += 1
		if not Game.can_craft(id) or not Game.craft(id): ng.append(["作れない", id])
		if Game.materials.values().any(func(v): return v != 0): ng.append(["あまり", id, Game.materials])
		if g - Game.gold != plan["gold"]: ng.append(["お金", id])
		print("LOOT ", id, " もとの素材 ", plan["short"], " 一緒に作る ", plan["make"], " お金 ", plan["gold"])
	# 目標
	Game.owned = []
	Game.materials = {}
	Game.set_goal("iron_sword")
	var tag: GoalTag = get_tree().current_scene.find_children("*", "GoalTag", true, false)[0] if not get_tree().current_scene.find_children("*", "GoalTag", true, false).is_empty() else null
	if tag == null: ng.append("目標の札がない")
	elif tag._name == "" or tag._rows.is_empty() or tag._ready_to_make: ng.append(["目標の札", tag._name, tag._rows])
	for m in Game.EQUIPMENT["iron_sword"]["mats"]:
		Game.materials[m] = 99
	Game.stats_changed.emit()
	if tag != null and not tag._ready_to_make: ng.append("作れる！が出ない")
	# セーブしても残る
	Game.quality = {"bone_sword": 2}
	Game.save_game()
	Game.goal_item = ""
	Game.quality = {}
	Game.load_game()
	if Game.goal_item != "iron_sword" or int(Game.quality.get("bone_sword", 0)) != 2: ng.append(["セーブ", Game.goal_item, Game.quality])
	Game.go_dev_room()
	await wait(1.0)
	# 画面でハンマー：ぴったり3回で会心。Dで やめられる
	Game.gold = 9999
	Game.quality = {}
	var menu := CanvasLayer.new()
	menu.set_script(smith_screen())
	menu.set("last_tab", 0)
	get_tree().current_scene.add_child(menu)
	await get_tree().process_frame
	menu._index = menu._ids.find("iron_sword")
	menu._refresh()
	var push := func(action: String):
		var e := InputEventAction.new()
		e.action = action
		e.pressed = true
		menu._input(e)
	push.call("interact")
	if menu._hammer == null: ng.append("ハンマーが始まらない")
	push.call("roll")
	if menu._hammer != null or Game.owned.has("iron_sword"): ng.append("やめられない")
	push.call("interact")
	while menu._hammer != null:
		if menu._hammer._end < 0.0 and menu._hammer._t > 0.0 and absf(menu._hammer.radius() - ForgeHammer.RING) < 1.5:
			push.call("interact")
		await get_tree().process_frame
	if not Game.owned.has("iron_sword") or int(Game.quality.get("iron_sword", 0)) != 2 or Game.goal_item != "": ng.append(["会心", Game.owned, Game.quality, Game.goal_item])
	# 何も押さなくても作れて、出来ばえは ふつう。打ち直しても下がらない
	menu._index = menu._ids.find("bone_sword")
	Game.materials["bone"] = 99
	menu._refresh()
	push.call("interact")
	var sec := 0.0
	while menu._hammer != null:
		sec += 1.0 / 60.0
		await get_tree().process_frame
	if not Game.owned.has("bone_sword") or int(Game.quality.get("bone_sword", 0)) != 0: ng.append(["ふつう", Game.quality])
	# 打ち直し：いまの出来ばえ・打った結果 → 新しい出来ばえ。お金と素材もへる
	for c in [[0, 2, 2], [0, 1, -1], [0, 0, -1], [2, 2, 2], [1, 1, 0], [1, 0, 0], [-1, 0, -1], [-1, 1, 0], [-1, 2, 2]].filter(func(x): return x[0] < 2):
		Game.quality["bone_sword"] = c[0]
		var gold: int = Game.gold
		var bones := Game.material_count("bone")
		menu._start_hammer("bone_sword")
		menu._hammer_done(c[1])
		if Game.grade_of("bone_sword") != c[2] or Game.gold >= gold or Game.material_count("bone") >= bones: ng.append(["打ち直し", c, Game.quality, gold - Game.gold])
	if Game.can_reforge("bone_sword"): ng.append("会心は打ち直せないはず")
	# 3打とも外すと壊れる：装備から消えて、素材の半分がもどる
	Game.quality["bone_sword"] = 1
	Game.equipped = {"weapon": "bone_sword"}
	var had := Game.material_count("bone")
	menu._start_hammer("bone_sword")
	if menu._hammer.results != {-1: Game.BROKEN, 0: 0, 1: 0, 2: 2}: ng.append(["予告", menu._hammer.results])
	await wait(4.0)
	if menu._hammer == null or menu._hammer._n > 0: ng.append("打つ前に始まってしまう")
	menu._hammer_done(-1)
	var full_bone: int = Game.EQUIPMENT["bone_sword"]["mats"]["bone"]
	if Game.owned.has("bone_sword") or Game.equipped.has("weapon") or Game.quality.has("bone_sword") or Game.material_count("bone") != had - Game.reforge_cost("bone_sword")["mats"]["bone"] + full_bone / 2: ng.append(["壊れる", Game.owned, Game.equipped, had, Game.material_count("bone")])
	Game.owned.append("bone_sword")
	Game.quality["bone_sword"] = 2
	# 輪：いつも緑の輪を通る。ぴったりの時間の長さ。外した打があれば0
	var h := ForgeHammer.new()
	var times := []
	for k in 300:
		h._n = k % 3
		h._make_path()
		var hot := 0.0
		h._t = 0.0
		while h.radius() > 0.0 and h._t < 5.0:
			h._t += 0.001
			hot += 0.001 if absf(h.radius() - ForgeHammer.RING) <= ForgeHammer.PERFECT else 0.0
		if hot < 0.07 or hot > 0.11 or h._t >= 5.0: ng.append(["輪", h._n, hot, h._t])
		times.append(h._t)
	print("LOOT 1打の秒 ", times.min(), "〜", times.max())
	h.free()
	# 出来ばえで効果がふえる
	Game.equipped = {"armor": "steel_armor"}
	var d0 := Game.equip("def")
	Game.quality["steel_armor"] = 2
	if not is_equal_approx(Game.equip("def"), d0 * 1.05): ng.append("出来ばえの効果")
	# どの物にも、矢印で行けるか
	for t in 6:
		menu._set_tab(t)
		var seen := {0: true}
		var todo := [0]
		while not todo.is_empty():
			var at: int = todo.pop_back()
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				menu._index = at
				menu._move(d)
				if not seen.has(menu._index):
					seen[menu._index] = true
					todo.append(menu._index)
		for i in menu._ids.size():
			if not seen.has(i): ng.append(["行けない", menu._ids[i]])
	# 素材が出る所
	Game.lit_bonfires = []
	for b in Game.travel_levels()[0]["bonfires"]:
		Game.lit_bonfires.append(b["id"])
	Game.owned = []
	Game.materials = {}
	menu._set_tab(0)
	menu._index = menu._ids.find("bone_sword")
	menu._refresh()
	print("LOOT 行く所 ", menu._state.text, menu._place, " 何も押さない時間 ", sec)
	if menu._place.is_empty(): ng.append("行く所がない")
	else:
		await menu._go_look()
		await wait(0.2)
		var tm := get_tree().get_first_node_in_group("travel_menu")
		if tm == null or tm._spots[tm._worlds[tm._w]][tm._index]["id"] != Game.travel_levels()[0]["bonfires"][0]["id"]: ng.append("移動の画面")
	print("LOOT NG=", ng)
	get_tree().quit()


## 錬成所の写真。 kaji_look <タブ> <選ぶ物> [hammer]
func kaji_look() -> void:
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args()
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.0)
	for lv in Game.travel_levels().slice(0, 9):
		for b in lv["bonfires"]:
			Game.lit_bonfires.append(b["id"])
	Game.gold = 2600
	Game.souls = 900
	Game.owned = ["bone_sword", "iron_sword", "steel_sword", "leather_armor", "bone_armor", "iron_armor", "bone_shield", "iron_shield", "bone_helm", "iron_helm", "hide_shoes", "fang_necklace", "finder_ring"]
	Game.equipped = {"weapon": "steel_sword", "armor": "iron_armor", "shield": "iron_shield", "helmet": "iron_helm", "shoes": "hide_shoes"}
	Game.quality = {"steel_sword": 2, "iron_armor": 1, "bone_armor": -1}
	Game.subs = {"bow": 1, "bomb": 3, "knife": 1, "torch": 1}
	Game.materials = {"bone": 30, "fang": 12, "iron": 40, "hide": 12, "silk": 9, "ingot": 3, "leather": 2, "steel": 14, "hardbone": 2, "crystal": 6, "ember": 3}
	Game.set_goal("magic_sword")
	Game.set_goal("dragon_sword")
	await wait(0.2)
	RenderingServer.render_loop_enabled = true
	await shot("smith_goal")
	var menu := CanvasLayer.new()
	menu.set_script(smith_screen())
	menu.set("last_tab", ["weapon", "armor", "shield", "helmet", "shoes", "accessory", "sub", "refine"].find(args[1]) if not args[1].is_valid_int() else int(args[1]))
	get_tree().current_scene.add_child(menu)
	await get_tree().process_frame
	if args.size() > 2:
		menu._index = maxi(0, menu._ids.find(args[2]))
		menu._refresh()
	if args.size() > 3 and args[3] == "broken":
		menu._start_hammer(args[2])
		menu._hammer._marks = [0, 0, 0] as Array[int]
		menu._hammer._n = 3
		menu._hammer._end = 0.0
		await wait(1.0)
		await shot("hammer_broken")
	elif args.size() > 3:
		menu._start_hammer(args[2])
		var h: ForgeHammer = menu._hammer
		var n := 0
		while h._n < 3:
			if h._t > 0.0 and absf(h.radius() - ForgeHammer.RING) < 1.5:
				if n == 1:
					await shot("hammer_1")
				h.strike()
				n += 1
				await wait(0.05)
				if n == 1:
					await shot("hammer_2")
			await get_tree().process_frame
		await wait(1.0)
		await shot("hammer_3")
	else:
		await wait(0.5)
		await shot("smith_%s" % args[1])
		menu.queue_free()
		Game.owned.append("spirit_shield")      # いちばん長い説明が、持ち物の画面に入るか
		Game.quality["spirit_shield"] = 2
		var inv := CanvasLayer.new()
		inv.set_script(load("res://scripts/ui/inventory_menu.gd"))
		get_tree().current_scene.add_child(inv)
		for k in 6:
			if inv._ids.has("spirit_shield"):
				break
			inv.switch_tab(1)
		inv._index = maxi(0, inv._ids.find("spirit_shield"))
		inv._refresh()
		await shot("smith_inv")
	get_tree().quit()


## 錬成所の小窓「素材を錬成する」：足りない錬成素材だけ出て、作ると素材とお金がへり、とじると装備の画面にもどる
func smith_parts() -> void:
	RenderingServer.render_loop_enabled = false
	var ng := []
	Game.new_game()
	Game.go_dev_room()
	await wait(1.0)
	for lv in Game.travel_levels().slice(0, 9):
		for b in lv["bonfires"]:
			Game.lit_bonfires.append(b["id"])
	Game.gold = 21124
	Game.souls = 3867
	Game.owned = ["silk_shoes"]
	Game.equipped = {"shoes": "silk_shoes"}
	Game.materials = {"magic": 10, "silk": 28, "hide": 12}      # ユーザーの画面と同じ：魔石 10・魔力の結晶 0
	var menu := CanvasLayer.new()
	menu.set_script(smith_screen())
	menu.set("last_tab", 4)
	get_tree().current_scene.add_child(menu)
	await get_tree().process_frame
	menu._index = menu._ids.find("wind_shoes")
	menu._refresh()
	var push := func(action: String):
		var e := InputEventAction.new()
		e.action = action
		e.pressed = true
		menu._input(e)
	print("LOOT ボタン ", menu._state.text)
	if not menu._state.text.begins_with("E：素材を錬成する") or not menu._state.text.contains("F：素材を探しに行く"): ng.append("ボタンが無い")
	await wait(0.3)
	await shot("parts_1")
	push.call("interact")
	if menu._box == null: ng.append("小窓が開かない")
	print("LOOT ならび ", menu._box._left)
	await wait(0.3)
	await shot("parts_2")
	menu._box._index = menu._box._ids.find("crystal")
	push.call("interact")
	if Game.materials.get("crystal", 0) != 1 or Game.materials["magic"] != 6 or Game.gold != 21124 - 250: ng.append(["1つ作る", Game.materials, Game.gold])
	push.call("interact")
	if Game.materials["crystal"] != 2 or Game.materials["magic"] != 2: ng.append(["2つ目", Game.materials])
	push.call("interact")
	if Game.materials["crystal"] != 2: ng.append("要る数より多く作れる")
	await wait(0.3)
	await shot("parts_3")
	push.call("ui_down")
	push.call("interact")
	if Game.materials.get("leather", 0) != 1: ng.append(["なめし革", Game.materials])
	push.call("roll")
	if menu._box != null or not is_instance_valid(menu) or menu.is_queued_for_deletion(): ng.append("もどれない")
	if menu._state.text.contains("素材を錬成する"): ng.append("もう作る物が無いのに出ている")
	print("LOOT とじた後 ", menu._state.text)
	await wait(0.3)
	await shot("parts_4")
	Game.materials["magic"] = 5      # そろえば、そのまま装備を作れる
	menu._refresh()
	push.call("interact")
	if menu._hammer == null: ng.append("ハンマーが始まらない")
	menu._end_hammer()
	# 何重にも要る物（合金 ← のべ棒 ← 鉄くず）と、サブ武器・素材のタブ
	Game.materials = {"iron": 6}
	menu._set_tab(7)
	menu._index = menu._ids.find("alloy")
	menu._refresh()
	push.call("interact")
	if menu._box == null or not menu._box.can_make("ingot"): ng.append("合金の のべ棒が作れない")
	push.call("interact")
	push.call("roll")
	if Game.materials.get("ingot", 0) != 1: ng.append(["のべ棒", Game.materials])
	print("LOOT NG=", ng)
	get_tree().quit()


## 強い装備ほど、後のステージで作れるようになるか（作れる時期＝いちばん新しい素材が初めて取れるステージ）
func craft_order() -> void:
	Game.new_game()
	var ng := []
	var levels := Game.travel_levels()
	var first := {}
	for i in levels.size():
		for m in Game.stage_materials(levels[i]):
			first.get_or_add(m, i + 1.0)
		first.get_or_add(Game.stage_boss_material(levels[i]), i + 1.5)
	var when := {}
	for id in Game.EQUIPMENT:
		var plan := Game.craft_plan(Game.craft_cost(id))
		when[id] = 0.0
		for m in plan["short"]:
			if not first.has(m):
				ng.append(["どこにも出ない素材", id, m])
			when[id] = maxf(when[id], first.get(m, 99.0))
	for a in when:
		if GearTree.parent(a) != "" and when[GearTree.parent(a)] > when[a]:
			ng.append(["前の装備のほうが後", GearTree.parent(a), a])
		for b in when:
			if Game.EQUIPMENT[a]["slot"] == "weapon" and Game.EQUIPMENT[b]["slot"] == "weapon" and when[a] < when[b] and Game.EQUIPMENT[a]["atk"] > Game.EQUIPMENT[b]["atk"]:
				ng.append(["強いのに先に作れる", a, b])
	if when["dragon_sword"] <= when["ember_sword"]:
		ng.append("竜牙の剣が火石の大剣と同じ時期")
	# 森と城の装備：どんな素材の持ち方でも、前の装備より先に「作」が出ない（蜘蛛糸のくつが 狼皮のくつより先に作れた。2027-01-02）
	var bags := 0
	for n in 3000:
		Game.gold = randi_range(0, 1500)
		Game.materials = {}
		for m in ["bone", "fang", "hide", "silk", "iron", "steel", "leather", "ingot", "hardbone"]:
			Game.materials[m] = randi_range(0, 14 if m.length() < 6 and m != "ingot" else 4)
		for a in when:
			var before := GearTree.parent(a)
			if before != "" and when[a] < 3.0 and not Game.EQUIPMENT[a].has("from") and Game.can_craft(a):
				bags += 1
				if not Game.can_craft(before): ng.append(["前より先に作れる", before, a, Game.materials])
		if ng.size() > 5: break
	print("CHECK 前の装備と順番をくらべた数 ", bags)
	# 実際に倒して、ステージごとの落とし物になるか
	for row in [["stage2_castle", "reaper", "steel"], ["stage4_cathedral", "reaper", "spirit"], ["stage5_forge", "dragon", "ember"], ["stage6_tomb", "ice_dragon", "scale"], ["w2_5_abyss", "w2_golem", "abyssiron"], ["w3_5_mush", "w3_shroom", "glowstone"]]:
		if Items.drop_of(row[1], row[0]) != row[2]:
			ng.append(row)
	print("CHECK 竜牙の剣 ", when["dragon_sword"], " 火石の大剣 ", when["ember_sword"], " NG=", ng)
	get_tree().quit()


## 魔法「炎の剣」：氷の壁・前のセーブ・ボスのごほうび・構えの間に攻撃を受けたとき・えらんで本当に F で出す
func flame_world() -> void:
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.2)
	var ng := []
	var p := player()
	var x0 := p.global_position - Vector2(75, 0)
	p.global_position = x0
	p._set_facing(1)
	Game.dev_invincible = true
	# ボスのごほうび（技と同じ道を通って、魔法になる）
	Game.learn_skill("flame_sword", 0.3, false)
	if "flame_sword" not in Game.spells or Game.skills.has("flame_sword"): ng.append("ごほうび")
	await wait(0.6)
	# 氷の壁：火の玉ではとけず、炎の剣でとける
	var wall: Node2D = load("res://scenes/props/ice_wall.tscn").instantiate()
	wall.barrier_id = "test_ice"
	get_tree().current_scene.add_child(wall)
	wall.global_position = x0 + Vector2(36, 0)
	await wait(0.3)
	Game.spells.append("fire_ball")
	await use_spell("fire_ball", 1.0)
	if not is_instance_valid(wall): ng.append("火の玉で とけた")
	for a in ["attack1", "heavy"]:
		p._start_attack(a)
		await wait(0.9)
	if not is_instance_valid(wall): ng.append("剣で とけた")
	# Lv1 を F キーで出す
	Game.spell_equipped = "flame_sword"
	Game.mp = 60.0
	await tap("skill")
	await wait(0.8)
	if is_instance_valid(wall) or not Game.collected.has("test_ice"): ng.append("炎の剣で とけない")
	if absf(Game.mp - 51.0) > 2.0: ng.append(["MP", Game.mp])
	# 長押しで Lv3
	Game.spell_levels["flame_sword"] = 3
	Game.mp = 60.0
	hold("skill", true)
	await wait(1.1)
	hold("skill", false)
	await wait(0.8)
	if p._cast_stage != 3 or absf(Game.mp - 44.0) > 3.0: ng.append(["長押し", p._cast_stage, Game.mp])
	# 構えの間に攻撃を受けると、火は消えて MP も へらない
	Game.dev_invincible = false
	Game.mp = 60.0
	p._cast_stage = 1
	p._start_spell()
	await wait(0.15)
	var fire := p.get_children().filter(func(c): return c is SpellFx).size()
	p._invincible = 0.0
	p.hp = Game.max_hp()
	p.take_hit(5.0, p.global_position.x + 20.0)
	await wait(0.4)
	if fire != 1 or not p.get_children().filter(func(c): return c is SpellFx).is_empty() or Game.mp < 59.0: ng.append(["中断", fire, Game.mp])
	# 前のセーブ：技で覚えていた人
	Game.save_slot = 3
	Game.spells = ["heal"]
	Game.skills = ["double_jump", "flame_sword"]
	Game.save_game()
	Game.spells = []
	Game.skills = []
	Game.load_game(3)
	if Game.spells != ["heal", "flame_sword"] or Game.skills != ["double_jump"]: ng.append(["セーブ", Game.spells, Game.skills])
	print("SPELL flame NG=", ng)
	get_tree().quit()


## 炎の剣を1コマずつ写真にする（2倍の細かさ）。`-- flame_movie <段階> [コマ,コマ]`
func flame_movie() -> void:
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args()
	var stage := int(args[1])
	var only := Array(args[2].split(",")) if args.size() > 2 else []
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(1.0)
	for l in get_tree().current_scene.find_children("*", "Label", true, false):
		l.visible = false
	Game.spells = Game.SPELLS.keys()
	Game.dev_invincible = true
	var p := player()
	p.global_position -= Vector2(75, 0)
	p._set_facing(1)
	await wait(0.3)
	var sv := SubViewport.new()
	sv.size = Vector2i(640, 340)
	sv.world_2d = get_viewport().world_2d
	sv.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	get_viewport().canvas_cull_mask = 0
	sv.canvas_transform = Transform2D(0.0, Vector2(2, 2), 0.0, Vector2(190, 300) - p.global_position.round() * 2.0)
	for d in [48.0, 120.0]:
		dummy(d, 100000.0, "orc").poise_max = 40.0
	await wait(0.2)
	for i in 40:
		if i == 2:
			use_spell("flame_sword", 0.0, stage)
		for k in 2:
			await get_tree().physics_frame
		if not only.is_empty() and str(i) not in only:
			continue
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		sv.get_texture().get_image().save_png(out + "fl%d_%02d.png" % [stage, i])
	get_tree().quit()


## 炎の剣の動画（音つき）。Lv1・Lv3・Lv5 を順に（--write-movie で使う）
func flame_show() -> void:
	RenderingServer.render_loop_enabled = true
	Game.new_game()
	Game.seen_intro = []
	Game.go_dev_room()
	await wait(4.4)
	for l in get_tree().current_scene.find_children("*", "Label", true, false):
		l.visible = false
	Game.spells = Game.SPELLS.keys()
	Game.dev_invincible = true
	var p := player()
	var x0 := p.global_position
	for lv in [1, 3, 5]:
		p.global_position = x0
		p._set_facing(1)
		var foes := [dummy(46.0, 100000.0, "orc"), dummy(118.0, 100000.0, "orc")]
		for e in foes:
			e.poise_max = 40.0
		await wait(0.5)
		p.pop_text("Lv%d" % lv, Color(1.0, 0.8, 0.4))
		use_spell("flame_sword", 0.0, lv)
		await wait(1.9)
		for e in foes:
			e.free()
	get_tree().quit()


## 森を1周したときに入る素材とお金（本物の敵を全部たおす。20周ぶんの平均と、いちばん少ない周）。宝箱とボスは入れない
func forest_lap() -> void:
	Game.new_game()
	Game.seen_intro = []
	get_tree().change_scene_to_file("res://scenes/levels/stage1_forest.tscn")
	await wait(1.0)
	Game.dev_invincible = true
	var foes := []
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and not e is Boss:
			foes.append([e.scene_file_path, e.elite, e.souls])
	Game.go_dev_room()
	await wait(1.0)
	Game.level_path = "res://scenes/levels/stage1_forest.tscn"
	Game.subs = {"bow": 1}      # 矢は、弓を持っている間だけ落ちる
	var laps := []
	for lap in 20:
		var got := {}
		for f in foes:
			var e: Enemy = load(f[0]).instantiate()
			get_tree().current_scene.add_child(e)
			e.global_position = player().global_position + Vector2(60, -1)
			e.elite = f[1]
			e.souls = f[2]
			e.set("revives", 0)
			e.hp = 0.0
			e._finish_death(1.0)      # 土の中にかくれている敵もいるので、なぐらずに直に倒す
		await wait(0.5)
		for l in get_tree().get_nodes_in_group("loot"):
			got[l.kind] = int(got.get(l.kind, 0)) + l.amount
			l.remove_from_group("loot")
			l.queue_free()
		laps.append(got)
	for m in ["gold", "bone", "fang", "hide", "silk", "iron", "arrow_bone", "arrow_iron"]:
		var n := laps.map(func(g): return int(g.get(m, 0)))
		n.sort()
		print("LOOT 森1周 ", m, " 平均 ", n.reduce(func(a, b): return a + b) / 20.0, " 少ない周 ", n[0], " 多い周 ", n[19])
	print("LOOT 敵の数 ", foes.size())
	get_tree().quit()


## 矢：うつとへる・0本ではうてない・落とす敵・作る・上限・セーブ・前のセーブ・画面
func arrows_test() -> void:
	var ng := []
	Game.new_game()
	Game.go_dev_room()
	await wait(1.0)
	if Game.arrow_drop("archer")[1] != 0: ng.append("弓がないのに落とす")
	Game.materials = {"bone": 9, "fang": 9}
	Game.gold = 500
	if Game.can_refine("arrow_bone"): ng.append("弓がないのに作れる")
	Game.give_sub("bow")
	if Game.arrows() != 10: ng.append("弓についてくる矢 %d" % Game.arrows())
	Game.sub_equipped = "bow"
	var p := player()
	for want in [9, 8]:
		p.stamina = 100.0
		await tap("sub")
		await wait(0.9)
		if Game.arrows() != want: ng.append("うったあと %d" % Game.arrows())
	Game.subs["bow"] = 2
	await tap("sub")
	await wait(0.9)
	if Game.arrows() != 7: ng.append("Lv2 %d" % Game.arrows())
	Game.materials["arrow_bone"] = 17
	await wait(0.1)
	await shot("arrow_hud")
	Game.materials["arrow_bone"] = 0
	var said := []
	Game.loot.connect(func(t): said.append(t))
	p.stamina = 100.0
	await tap("sub")
	await wait(0.3)
	if said.size() != 1 or p.state == Player.State.ATTACK or p.stamina < 99.0: ng.append("0本 %s" % [said])
	await shot("arrow_none")
	# 種類：威力・糸の矢の足どめ・なくなったら次の矢・えらぶ
	var hurt := {}
	for a in Items.ARROWS:
		Game.materials = {a: 3}
		Game.subs["bow"] = 1
		var e := dummy(90.0, 100000.0, "orc")
		await wait(0.2)
		var speed := e.move_speed
		p.stamina = 100.0
		p.facing = 1
		await tap("sub")
		await wait(0.8)
		hurt[a] = [snappedf(100000.0 - e.hp, 0.1), snappedf(e.move_speed / speed, 0.01)]
		if Game.material_count(a) != 2: ng.append("へらない " + a)
		e.queue_free()
		await wait(0.2)
	print("LOOT 矢の威力と足の速さ ", hurt)
	if absf(hurt["arrow_iron"][0] / hurt["arrow_bone"][0] - 1.5) > 0.1 or hurt["arrow_silk"][1] > 0.8 or hurt["arrow_iron"][1] < 1.0: ng.append("種類の効果")
	Game.materials = {"arrow_bone": 5, "arrow_iron": 1, "bone": 9, "fang": 9, "silk": 4, "iron": 4}
	Game.arrow_equipped = "arrow_iron"
	Game.use_arrow()
	if Game.arrow_shot != "arrow_iron" or Game.current_arrow() != "arrow_bone": ng.append("次の矢にならない")
	Game.materials["arrow_iron"] = 4
	Game.materials["arrow_silk"] = 12
	Game.next_arrow()
	if Game.current_arrow() != "arrow_silk": ng.append("えらべない " + Game.current_arrow())
	hold("ring_sub", true)
	await wait(0.5)
	await tap("ui_down", 0.03)
	await wait(0.1)
	if Game.current_arrow() != "arrow_bone": ng.append("輪でえらべない " + Game.current_arrow())
	await tap("ui_down", 0.03)
	await wait(0.1)
	await shot("arrow_ring")
	hold("ring_sub", false)
	await wait(0.3)
	if Game.sub_equipped != "bow" or Game.ring_open: ng.append("輪がとじない")
	Game.arrow_equipped = "arrow_bone"
	# 落とす敵
	for file in ["archer", "skeleton", "wolf", "orc", "soldier", "skeleton_fiend", "spider"]:
		var hit := 0
		var all := 0
		var iron := 0
		for i in 2000:
			var n: int = Game.arrow_drop(file)[1]
			iron += int(Game.arrow_drop(file)[0] == "arrow_iron")
			hit += int(n > 0)
			all += n
		print("LOOT 矢 ", file, " ", hit / 20.0, "％ 1体に平均 ", all / 2000.0, " 鉄 ", iron / 20.0, "％")
		if (hit > 0) != (file in ["archer", "skeleton"]): ng.append("落とす敵 " + file)
	Game.materials["arrow_bone"] = 2
	LootDrop.spawn(get_tree().current_scene, p.global_position + Vector2(34, -20), "arrow_bone", 4)
	LootDrop.spawn(get_tree().current_scene, p.global_position + Vector2(74, -20), "arrow_iron", 3)
	LootDrop.spawn(get_tree().current_scene, p.global_position + Vector2(114, -20), "arrow_silk", 3)
	await wait(1.4)
	await shot("arrow_drop")
	for l in get_tree().get_nodes_in_group("loot"):
		p.global_position.x = l.global_position.x
		await wait(0.2)
		if is_instance_valid(l) and l.can_interact(): l.interact(p)
		break
	if Game.arrows() != 6: ng.append("拾った %d" % Game.arrows())
	# 作る
	var menu := CanvasLayer.new()
	menu.set_script(smith_screen())
	menu.set("last_tab", 8)
	get_tree().current_scene.add_child(menu)
	await get_tree().process_frame
	menu._index = menu._ids.find("arrow_bone")
	menu._refresh()
	if menu._ids[0] != "arrow_bone" or menu._desc.get_line_count() > 2: ng.append("画面")
	await wait(0.3)
	await shot("arrow_smith")
	var gold: int = Game.gold
	var bone := Game.material_count("bone")
	menu._decide("arrow_bone")
	if Game.arrows() != 16 or Game.gold != gold - 20 or Game.material_count("bone") != bone - 2: ng.append("作った %d" % Game.arrows())
	menu._decide("arrow_bone")
	menu._decide("arrow_bone")
	menu._decide("arrow_bone")
	menu._refresh()
	if Game.arrows() != 30 or menu._state.text != "もう持てない": ng.append("上限 %d %s" % [Game.arrows(), menu._state.text])
	menu._set_tab(7)
	if menu._ids.has("arrow_bone"): ng.append("素材のタブに矢がある")
	menu._close()
	await wait(0.2)
	# 持ち物
	var inv := CanvasLayer.new()
	inv.set_script(load("res://scripts/ui/inventory_menu.gd"))
	get_tree().current_scene.add_child(inv)
	for i in inv.TABS.size():
		inv._tab = i
		inv._on_tabs = false
		inv._refresh()
		if inv._ids.has("arrow_bone") != (inv.TABS[i]["name"] == "消耗品"): ng.append("持ち物のタブ " + inv.TABS[i]["name"])
		if inv.TABS[i]["name"] == "消耗品":
			inv._index = 1
			inv._refresh()
			await wait(0.2)
			await shot("arrow_inv")
			inv._index = 0
			inv._refresh()
			await wait(0.1)
			await shot("arrow_inv2")
	inv.queue_free()
	get_tree().paused = false
	Game.give_loot({"arrow_bone": 5}, 0)
	if Game.arrows() != 30: ng.append("上限をこえた")
	Game.arrow_equipped = "arrow_iron"
	# セーブ
	Game.materials["arrow_bone"] = 13
	Game.save_game()
	Game.materials = {}
	Game.load_game()
	if Game.arrows("arrow_bone") != 13 or Game.arrow_equipped != "arrow_iron": ng.append("セーブ %d" % Game.arrows())
	Game.materials.erase("arrow_bone")
	Game.save_game()
	Game.load_game()
	if Game.arrows("arrow_bone") != 10: ng.append("前のセーブ %d" % Game.arrows())
	Game.materials = {"arrow": 21}
	Game.save_game()
	Game.load_game()
	if Game.arrows("arrow_bone") != 21 or Game.materials.has("arrow"): ng.append("1種類のころのセーブ")
	Game.subs = {}
	Game.materials.erase("arrow_bone")
	Game.save_game()
	Game.load_game()
	if Game.arrows() != 0: ng.append("弓なしのセーブ %d" % Game.arrows())
	print("LOOT 矢のテスト NG=", ng)
	get_tree().quit()


## 錬成所の画面のスクリプト。はじめての案内（骨の剣）は出さない
func smith_screen() -> GDScript:
	var s: GDScript = load("res://scripts/ui/smith_menu.gd")
	s.no_tour = true
	return s


## 武器を鍛える（＋1〜＋5）と、装備・レベルの強さ：値段・上限・セーブ・前のセーブが弱くならないか。引数 look で写真も
func forge_up() -> void:
	var look: bool = OS.get_cmdline_user_args()[-1] == "look"
	RenderingServer.render_loop_enabled = look
	var ng := []
	for id in WeaponTraits.TRAITS:
		if not WeaponTraits.GROWS.has(id): ng.append("伸びの説明が無い " + id)
	Game.new_game()
	Game.go_dev_room()
	await wait(1.0)
	# 1. 前のセーブ：上げてある分と装備で、前の式より弱くならない
	var old_atk := {"": 0.0, "bone_sword": 0.15, "fang_dagger": 0.12, "iron_sword": 0.25, "steel_sword": 0.35, "silk_rapier": 0.3}
	for w in old_atk:
		for n in [0, 5, 20]:
			Game.new_game()
			Game.strength = n; Game.vitality = n; Game.defense = n; Game.magic = n
			Game.owned = ["leather_armor", "bone_helm"] + ([w] if w != "" else [])
			Game.equipped = {"armor": "leather_armor", "helmet": "bone_helm"}
			if w != "": Game.equipped["weapon"] = w
			Game.save_game()
			var data: Dictionary = Game._read_save(Game.save_slot)
			data.erase("old_ups")
			data.erase("forged")
			var f := FileAccess.open(Game.save_path(), FileAccess.WRITE)
			f.store_string(JSON.stringify(data))
			f.close()
			Game.load_game(Game.save_slot)
			if Game.damage_mult() < (1.0 + n * 0.08) * (1.0 + old_atk[w]) - 0.0001: ng.append("前より攻撃が弱い %s %d" % [w, n])
			if Game.max_hp() < 100.0 + n * 15.0 + 20.0 - 0.01: ng.append("前よりHPが少ない %d" % n)
			if Game.damage_taken_mult() > 0.9 * (1.0 - minf((n + 2) * 0.015, 0.45)) + 0.0001: ng.append("前より受けるダメージが大きい %d" % n)
			if Game.magic_mult() < (1.0 + n * 0.08) * (1.0 + old_atk[w]) - 0.0001: ng.append("前より魔法が弱い %d" % n)
			var was := Game.damage_mult()
			Game.strength += 1                   # これから上げる分は 新しい強さ
			if not is_equal_approx(Game.damage_mult() - was, 0.05 * Game.weapon_mult()): ng.append("新しく上げた分")
			Game.save_game()
			Game.load_game(Game.save_slot)
			if not is_equal_approx(Game.damage_mult() - was, 0.05 * Game.weapon_mult()): ng.append("もう一度読んだあと")
	# 2. 鍛える：値段・上限・セーブ
	Game.new_game()
	if Game.forged.size() + Game.old_ups.size() > 0: ng.append("はじめからで もどらない")
	Game.owned = ["bone_sword", "iron_sword", "leather_armor"]
	Game.equipped = {"weapon": "bone_sword"}
	if Game.can_forge("bone_sword") or Game.forge("bone_sword"): ng.append("素材なしで鍛えられる")
	if Game.can_forge("leather_armor") or not Game.forge_cost("leather_armor").is_empty(): ng.append("よろいが鍛えられる")
	var base := Game.damage_mult()
	for n in 5:
		var cost := Game.forge_cost("bone_sword")
		print("LOOT 鍛える 骨の剣 ＋%d %s" % [n + 1, cost])
		Game.gold = cost["gold"]
		Game.materials = cost["mats"].duplicate()
		if not Game.forge("bone_sword"): ng.append("鍛えられない %d" % n)
		if Game.gold != 0 or Game.material_count("bone") != 0: ng.append("値段 %d" % n)
		if not is_equal_approx(Game.damage_mult(), base * (1.1 + 0.1 * n)): ng.append("強さ %d" % n)
	Game.gold = 99999
	Game.materials = {"bone": 999, "iron": 999}
	if Game.forge("bone_sword") or Game.forge_level("bone_sword") != 5 or Game.forge_tier("bone_sword") != 2: ng.append("上限")
	if Game.gear_name("bone_sword") != "骨の剣＋5" or Game.gear_name("iron_sword") != "鉄の剣": ng.append("名前")
	if WeaponTraits.up(1, 2, 3) != 3.0: ng.append("個性の段")
	Game.save_game()
	Game.forged = {}
	Game.load_game(Game.save_slot)
	if Game.forge_level("bone_sword") != 5: ng.append("セーブ")
	# 3. 画面：R で鍛えて、演出が出て、E でとじる
	Game.forged = {"bone_sword": 1, "iron_sword": 2}
	var menu := CanvasLayer.new()
	menu.set_script(smith_screen())
	menu.set("last_tab", 0)
	get_tree().current_scene.add_child(menu)
	await get_tree().process_frame
	for id in WeaponTraits.TRAITS:      # 名前と値段の行が はみ出さないか
		Game.owned = Game.EQUIPMENT.keys()
		for n in 5:
			Game.forged[id] = n
			menu._index = menu._ids.find(id)
			menu._refresh()
			if not menu._cost_rects().is_empty() and menu._cost_rects()[-1][1].y > menu.MATS.position.y + 18.0: ng.append("値段が3行 %s %d" % [id, n])
			if menu._desc.get_line_count() > 2 or menu._wide(menu._gain) > 436.0: ng.append("説明が長い %s %d" % [id, n])
			if menu._wide(menu._name.text + "会心の出来 ＋5％") > menu.INFO.size.x - 20.0: ng.append("名前が長い " + id)
		if menu._wide("個性が強くなった！　%s %s » %s" % [WeaponTraits.GROWS[id][0], WeaponTraits.GROWS[id][2], WeaponTraits.GROWS[id][3]]) > 470.0: ng.append("個性の字が長い " + id)
	Game.owned = ["bone_sword", "iron_sword", "leather_armor"]
	Game.quality = {"bone_sword": 2}
	Game.forged = {"bone_sword": 1, "iron_sword": 2}
	Game.materials = {"bone": 80, "iron": 30, "fang": 9}
	Game.gold = 3000
	for id in ["bone_sword", "iron_sword"]:
		menu._on_tabs = false
		menu._index = menu._ids.find(id)
		menu._refresh()
		await wait(0.3)
		if look: await shot("forge_menu_" + id)
		var n := Game.forge_level(id)
		var e := InputEventKey.new()
		e.physical_keycode = KEY_R
		e.pressed = true
		menu._input(e)
		if menu._hammer == null or Game.forge_level(id) != n + 1: ng.append("Rで鍛えられない " + id)
		if look:
			await wait(0.8)
			await shot("forge_hit_" + id)
		await wait(2.0)
		if look: await shot("forge_done_" + id)
		await tap("interact")
		await wait(0.2)
		if menu._hammer != null: ng.append("とじない " + id)
	if look: await shot("forge_after")
	print("LOOT NG=", ng)
	get_tree().quit()


## 左手の松明：盾が消える、W は防御でなく 松明をふる（1回だけ）、威力、火傷、消すと盾にもどる。写真 torch_*
func torch_look() -> void:
	var ng := []
	await start_level()
	await wait(1.2)
	var p := player()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	Game.subs = {"torch": 1}
	Game.sub_equipped = "torch"
	Game.mp = Game.max_mp()
	var photo := DisplayServer.get_name() != "headless"
	p.global_position.x += 190.0       # かがり火の そばでは MPが へらない
	p.camera.reset_smoothing()
	await wait(1.0)
	for side in [1, -1]:
		p._set_facing(side)
		await wait(0.5)
		var n := "r" if side > 0 else "l"
		await tap("sub")
		await wait(0.4)
		if not p.tools.torch_lit or not p._sheet_torch:
			ng.append("松明を持った絵に ならない")
		await still("torch_%s_idle" % n)
		if side > 0:
			await shot("torch_keys")       # 左下の W の札が「松明をふる」になっているか
		await tap("guard", 0.02)
		var seen := []
		for k in 40:
			if p.state == Player.State.GUARD:
				ng.append("松明を持っているのに 防御した")
			if p._attack == "torch" and p.state == Player.State.ATTACK and not p.sprite.frame in seen:
				seen.append(p.sprite.frame)
				if photo and p.sprite.frame in [2, 4, 5, 6, 7, 9]:
					await still("torch_%s_%d" % [n, p.sprite.frame])
			await get_tree().physics_frame
		if seen.size() < 10:
			ng.append("松明をふる動きが 出ない %s" % [seen])
		hold("move_right" if side > 0 else "move_left", true)
		await wait(0.5)
		await still("torch_%s_run" % n)
		await tap("jump", 0.1)
		await wait(0.2)
		await still("torch_%s_jump" % n)
		hold("move_right" if side > 0 else "move_left", false)
		await wait(0.8)
		# 続けて押しても 1回ずつ（剣の連続攻撃には つながらない）
		await tap("sub")
		await wait(0.3)
		if p.tools.torch_lit or p._sheet_torch:
			ng.append("消しても 盾にもどらない")
		hold("guard", true)
		await wait(0.3)
		if p.state != Player.State.GUARD:
			ng.append("消した後に 防御できない")
		await still("torch_%s_guard" % n)
		hold("guard", false)
		await wait(0.3)
	# 威力と火傷
	p._set_facing(1)
	await tap("sub")
	await wait(0.3)
	var d := dummy(32.0)
	await wait(0.4)
	var got := {}
	for a in ["attack", "guard"]:
		d.hp = d.max_hp
		p.stamina = 100.0
		await tap(a)
		await wait(0.3)
		got[a] = d.max_hp - d.hp
		await wait(0.5)
	print("torch_look 威力 剣 %.1f 松明 %.1f" % [got["attack"], got["guard"]])
	if got["guard"] <= 0.0 or got["guard"] > got["attack"] * 0.75:
		ng.append("松明の威力 %s" % got)
	var burns := 0
	var total := 400
	for k in total:
		var s := d.get_node_or_null("WeaponStatus")
		if s != null:
			s.free()
		d.hp = d.max_hp
		TorchHand.strike(p, d, 1.0, 0.0)
		s = d.get_node_or_null("WeaponStatus")
		if s != null and s._burn > 0.0:
			burns += 1
	if absf(burns / float(total) - TorchHand.BURN_CHANCE) > 0.09:
		ng.append("火傷の確率 %d/%d" % [burns, total])
	# 火傷の合計のダメージ
	if d.get_node_or_null("WeaponStatus") != null:
		d.get_node("WeaponStatus").free()
	d.hp = d.max_hp
	WeaponStatus.on(d).burn(p.base_damage * Game.damage_mult() * TorchHand.BURN_POWER, false, TorchHand.BURN_TIME)
	var lost := 0.0
	var h := d.hp
	for k in 240:
		await get_tree().physics_frame
		lost += maxf(0.0, h - d.hp)
		h = d.hp
		if k == 60:
			await still("torch_burn")
	print("torch_look 火傷の合計 %.1f（弱攻撃 %.1f） 確率 %d/%d" % [lost, got["attack"], burns, total])
	if lost <= 0.0 or lost > got["attack"] * 0.6:
		ng.append("火傷の合計 %.1f" % lost)
	# MPが切れたら 盾にもどる
	Game.mp = 0.5
	await wait(1.0)
	if p.tools.torch_lit or p._sheet_torch:
		ng.append("MPが切れても 松明のまま")
	print("torch_look NG=", ng)
	get_tree().quit()
