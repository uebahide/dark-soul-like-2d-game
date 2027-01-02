extends "res://tools/test_runner.gd"
## 開発室と開発パネルのテスト。【開発室担当のファイル】
##   dev_pages … 全部のページ：名前・説明・絵がそろっているか、字がはみ出さないか、数字や「する／しない」が動くか
##   dev_news  … 「新しい物」と 場所が、1つ残らず 本当に使えるか。新しい物を main に入れたら、これを回す
##   dev_tools … 時間を止める・1コマずつ・もう一度出す・敵を止める・記録をまもる
##   dev_foes  … 全部の敵を出して、動くか（dev_foes w1／w2／boss で しぼれる）
##   dev_look  … 写真

var ng := []


func panel() -> Node:
	return Game.dev_panel


func ok(what: bool, text: String) -> void:
	if not what:
		ng.append(text)


func done(n: String) -> void:
	print(n, " NG=", ng)
	get_tree().quit()


func enter() -> void:
	Game.open_stages = Game.OPEN_STAGES       # 本当の遊びと同じ、開いているステージだけで ためす
	for n in [1]:
		if FileAccess.file_exists("user://dev_before_1.json"):
			DirAccess.remove_absolute("user://dev_before_1.json")
	Game.new_game(1)
	Game.go_dev_room()
	await wait(1.0)


func dev_pages() -> void:
	await enter()
	var d := panel()
	d.wear("iron_sword")
	var weak := Game.attack_power()
	d.turn_forge(3)
	ok(Game.forge_level("iron_sword") == 3 and Game.attack_power() > weak, "武器の段が変わらない")
	d.turn_forge(-3)
	ok(Game.attack_power() == weak, "武器の段が もどらない")
	d.open()
	for i in DevItems.PAGES.size():
		d.show_page(i)
		for it in d._items:
			if it.has("h"):
				ok(UiSkin.width(it["h"], UiSkin.FS) < 400.0, "見出しが長い：" + it["h"])
				continue
			ok(it["d"] != "", "説明がない：" + it["t"])
			ok(d._pic(it["i"]) != null if it.has("i") else true, "絵がない：%s %s" % [it["t"], it.get("i", "")])
			var all := ""
			for l in d._wrap(it["d"], 452.0):
				all += l
			ok(all == it["d"], "説明が2行に入らない：%s" % it["t"])
			var room := 200.0 if it["two"] else (295.0 if it.has("s") else 440.0 - (UiSkin.width(it["v"].call(), UiSkin.FS_S) if it.has("v") else 0.0))
			ok(UiSkin.width(it["t"], UiSkin.FS_S) + (20.0 if it.has("i") else 0.0) + 12.0 < room, "名前が長い：" + it["t"])
			if it.has("s"):
				ok(UiSkin.width(it["v"].call(), UiSkin.FS_S) < 100.0, "右の言葉が長い：%s %s" % [it["t"], it["v"].call()])
				var was: String = it["v"].call()
				it["s"].call(1)
				var now: String = it["v"].call()
				it["s"].call(-1)
				ok(now != was or it["t"] == "アクセサリーを着けられる数", "左右で変わらない：%s %s" % [it["t"], was])
		print(DevItems.PAGES[i][0], " ", d._items.size())
	# 装備・技・魔法は、ゲームの表にある物が 全部ならぶ
	var n := {}
	for i in DevItems.PAGES.size():
		n[DevItems.PAGES[i][2]] = DevItems.build(DevItems.PAGES[i][2], d).map(func(it: Dictionary) -> String: return it.get("t", ""))
	for id in Game.EQUIPMENT:
		ok(n["gear"].has(Game.EQUIPMENT[id]["name"]), "装備がない " + id)
	for p in d._enemy_paths():
		ok(n["foes"].has(DevItems.foe_name(p)), "敵がない " + p)
	# 装備は、着ける → はずす
	d.wear("bone_sword")
	ok(Game.is_equipped("bone_sword"), "装備できない")
	d.wear("bone_sword")
	ok(not Game.is_equipped("bone_sword"), "はずせない")
	# キーで動かす
	d.show_page(1)
	d._sel = -1
	await press(KEY_RIGHT, 0.05)
	ok(d._page == 2, "右で次のページへ行かない %d" % d._page)
	await press(KEY_DOWN, 0.05)
	ok(d._sel > 0, "下で中に入らない")
	await press(KEY_2, 0.05)
	ok(not d.is_open() and not get_tree().paused, "2 で閉じない")
	# ボスと戦う強さ
	for st in ["stage1_forest", "stage2_castle"]:
		d.fit_power(st)
		var g: Dictionary = Game.power()["stages"][st]["goal"]
		print(st, " 目安 ", g, " → Lv", Game.player_level(), " HP ", Game.max_hp(), " 攻撃 ", Game.attack_power())
		ok(Game.max_hp() >= g["hp"] and Game.attack_power() >= g["attack"], "目安の強さに とどかない " + st)
	done("DEV_PAGES")


func _settle(limit := 5.0) -> void:
	var d := panel()
	var t0 := 0.0
	await wait(0.1)
	while t0 < limit and (d._then.is_valid() or d._level() == null or player() == null or d._seen_scene != get_tree().current_scene):
		await wait(0.1)
		t0 += 0.1
	await wait(0.5)


func dev_news() -> void:
	await enter()
	var d := panel()
	for n in DevNews.LIST:
		for k in n:
			ok(k in ["day", "name", "text", "at", "give", "forget", "foe", "do"], "知らない項目 %s：%s" % [k, n["name"]])
		for f in n.get("foe", []):
			ok(ResourceLoader.exists(f), "敵のシーンがない " + f)
		if not n.has("at"):
			continue
		d.calm()
		d.run_news(n)
		await _settle()
		var p := player()
		var w: PackedStringArray = n["at"].split(":")
		var want: String = {"spot": Game.DEV_ROOM, "smith": Game.SMITH_ROOM, "col": "res://scenes/levels/%s.tscn" % (w[1] if w.size() > 1 else "")}.get(w[0], Game.level_path)
		ok(Game.level_path == want, "着いた所がちがう：%s %s" % [n["name"], Game.level_path])
		if w[0] == "fire":
			ok(Game.checkpoint_id == w[1], "かがり火がちがう " + n["name"])
		ok(p.is_on_floor() or p.state == Player.State.REST, "地面に立っていない：%s %s %s %s" % [n["name"], p.global_position / 16.0, p.state, p.velocity])
		if n.has("foe"):
			ok(d._mine.size() == n["foe"].size() and d._mine.all(func(e: Variant) -> bool: return is_instance_valid(e)), "敵が出ない " + n["name"])
			if d._mine.size() > 0 and d._mine[0] is Boss:
				ok(d._mine[0].active, "ボスが戦い始めない")
		for g in n.get("give", []):
			if g.begins_with("equip:"):
				ok(Game.is_equipped(g.substr(6)), "装備していない " + g)
			if g.begins_with("sub:"):
				ok(Game.sub_equipped == g.substr(4), "サブ武器を持っていない " + g)
		print("OK ", n["name"], "  ", (p.global_position / 16.0).round())
	# 場所：開発室の しるし・かがり火・ボスの前
	for s in DevNews.SPOTS:
		d.go("spot:" + s[0])
		await _settle()
		var m := get_tree().current_scene.find_child("Spot_" + s[0], true, false) as Node2D
		ok(m != null and player().global_position.distance_to(m.global_position) < 24.0 and player().is_on_floor(), "しるしへ行けない " + s[0])
	for lv in Game.travel_levels():
		if Game.stage_open(lv["path"]):
			for b in lv["bonfires"]:
				d.go("fire:" + b["id"])
				await _settle()
				var at := (get_tree().get_nodes_in_group("bonfires") as Array).filter(func(x: Node) -> bool: return x.bonfire_id == b["id"])
				ok(Game.level_path == lv["path"] and at.size() == 1 and player().global_position.distance_to(at[0].global_position) < 60.0, "かがり火へ行けない " + b["id"])
			if str(lv.get("boss", "")) != "":
				d.go("gate:%s:%s" % [lv["path"].get_file().get_basename(), lv["boss"]])
				await _settle()
				var gate := get_tree().get_first_node_in_group("boss_gates") as Node2D
				ok(gate != null and player().global_position.distance_to(gate.global_position) < 90.0 and not gate.is_opened, "ボスの前へ行けない " + lv["boss"])
	# やられてみる
	d.run_news(DevNews.LIST.filter(func(n: Dictionary) -> bool: return n.get("do", "") == "die")[0])
	await wait(0.3)
	ok(player().state == Player.State.DEAD, "やられない")
	done("DEV_NEWS")


func dev_tools() -> void:
	await enter()
	var d := panel()
	var p := player()
	# 時間を止めて、1コマずつ
	Input.action_press("move_right")
	await wait(0.3)
	await press(KEY_9)
	ok(d.frozen and get_tree().paused, "9 で止まらない")
	var x := p.global_position.x
	await wait(0.3)
	ok(is_equal_approx(p.global_position.x, x), "止まっていない")
	for i in 5:
		await d.step_frame()
	Input.action_release("move_right")
	var one := (p.global_position.x - x) / 5.0
	print("1コマで進む長さ ", one, "（走る速さなら ", p.run_speed / 60.0, "）")
	ok(absf(one - p.run_speed / 60.0) < 0.4, "1コマずつ進まない %.2f" % one)
	await press(KEY_2)
	ok(d.is_open(), "止めたまま パネルが開かない")
	await press(KEY_2)
	ok(get_tree().paused, "パネルを閉じたら 動き出した")
	await press(KEY_0)
	ok(not get_tree().paused and not d.frozen, "0 で動かない")
	# 敵：3体出す → もう一度 → 止める → 体力
	d.go("spot:hall")
	await wait(0.3)
	Game.dev_invincible = true
	d.count = 3
	d.summon(["res://scenes/enemies/orc.tscn"])
	await wait(0.4)
	ok(d._mine.size() == 3, "3体 出ない")
	var old: Array = d._mine.duplicate()
	await press(KEY_0)
	await wait(0.2)
	ok(d._mine.size() == 3 and not old.any(func(e: Variant) -> bool: return is_instance_valid(e)), "0 で出し直さない")
	d.set_still(true)
	await wait(0.2)
	var e: Enemy = d._mine[0]
	x = e.global_position.x
	await wait(0.6)
	ok(is_equal_approx(e.global_position.x, x), "敵が止まらない")
	var hp := e.hp
	e.take_hit(10.0, p.global_position.x)
	ok(e.hp < hp, "止めた敵に 攻撃が当たらない")
	d.undying = true
	await wait(0.1)
	ok(is_equal_approx(e.hp, e.max_hp), "倒れなくならない")
	d.half_hp()
	ok(e.hp < e.max_hp * 0.5, "体力が半分にならない")
	d.set_still(false)
	await wait(0.8)
	ok(not is_equal_approx(e.global_position.x, x) or e.state != Enemy.State.IDLE, "敵が また動き出さない")
	d._clear_enemies()
	# 強さ：城の強さにすると 体力が増える
	d.count = 1
	d.summon(["res://scenes/enemies/wolf.tscn"])
	var a: float = d._mine[0].max_hp
	Game.dev_power = "stage2_castle"
	d.again()
	var b: float = d._mine[0].max_hp
	ok(is_equal_approx(b / a, Game.power()["stages"]["stage2_castle"]["hp"]), "敵の強さが変わらない %s %s" % [a, b])
	# 速さは、場所を移っても そのまま
	d.turn_speed(1)
	ok(is_equal_approx(Engine.time_scale, 0.5), "ゆっくりにならない")
	d.go("fire:forest_2")
	await _settle()
	ok(is_equal_approx(Engine.time_scale, 0.5), "場所を移ると 速さが もどる")
	d.boxes = true
	d.clean = true
	await wait(0.2)
	ok(is_instance_valid(d._box_node) and not get_tree().current_scene.hud.visible, "当たる所・案内を消す が効かない")
	d.calm()
	await wait(0.2)
	ok(Game.dev_power == "" and Engine.time_scale == 1.0 and get_tree().current_scene.hud.visible and not is_instance_valid(d._box_node) and not Game.dev_invincible, "もとにもどらない")
	# 記録をまもる：ステージで遊ぶ → 開発の道具 → もとにもどす
	Game.new_game(1)
	Game.reload_level()
	await wait(1.0)
	Game.gold = 77
	d.open()
	d.show_page(4)
	d._act({}, d._rich)
	ok(Game.gold == 3077, "お金が増えない")
	d.close()
	Game.go_dev_room()
	await wait(1.0)
	Game.save_game()
	d.open()
	d.show_page(5)
	print("もどる先：", d.kept_when())
	for i in d._items.size():
		if d._items[i].get("t", "") == "開発の前の冒険に もどる":
			d._sel = i
	d._use()
	ok(Game.gold == 3077, "1回押しただけで もどった")
	d._use()
	await wait(1.0)
	ok(Game.gold == 77 and Game.level_path == Game.FIRST_LEVEL and not Game.collected.has(d.DEV_MARK), "もとの冒険に もどらない %d %s" % [Game.gold, Game.level_path])
	done("DEV_TOOLS")


func dev_foes() -> void:
	await enter()
	var d := panel()
	var only: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	d._all_skills(true)
	for path: String in d._enemy_paths():
		var id := path.get_file().get_basename()
		var kind := "boss" if id.begins_with("boss") else ("w2" if id.begins_with("w2_") or id.begins_with("w3_") else "w1")
		if only != "" and only != kind and only != id:
			continue
		d.go("spot:low" if id in ["bat", "centipede", "rock_beetle"] else "spot:hall")
		Game.dev_invincible = true
		player()._set_facing(1)
		await wait(0.1)
		d.summon([path])
		await wait(0.3)
		var e: Variant = d._mine[-1]
		if not is_instance_valid(e):
			ng.append("すぐ消えた " + id)
			continue
		var moved := 0.0
		var x: Vector2 = e.global_position
		var acted := false
		for i in 50:
			await wait(0.1)
			if not is_instance_valid(e):
				break
			moved = maxf(moved, e.global_position.distance_to(x))
			acted = acted or e.state != Enemy.State.IDLE
			if i == 25 and not acted:          # 眠っている敵は、そばまで行くと 目をさます
				player().global_position.x = e.global_position.x - 40.0
		ok(acted or moved > 6.0, "動かない " + id)
		if is_instance_valid(e):
			ok(Rect2(0, 0, 447 * 16, 40 * 16).has_point(e.global_position), "部屋の外へ出た " + id)
		d._clear_enemies()
		await wait(0.1)
	done("DEV_FOES " + only)


func dev_look() -> void:
	await enter()
	await wait(3.0)
	var d := panel()
	d._all_tools()
	for g in ["iron_sword", "iron_armor"]:
		d.wear(g)
	var only: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""      # dev_look pages / climb / freeze … で しぼれる
	for i in DevItems.PAGES.size():
		if only not in ["", "pages"]:
			break
		d.open()
		d._page = i
		d._sel = -1
		d._load_page()
		if i > 0:
			for k in [0, 9, 12, 5, 5, 0, 2][i]:
				d._step(1)
		await shot("dev_page%d" % i)
		d.close()
	for s in ["climb", "low", "bow", "floor", "dark", "thorn"]:
		if only not in ["", s]:
			continue
		d.go("spot:" + s)
		await wait(0.5)
		await shot("dev_spot_" + s)
	if only not in ["", "freeze"]:
		done("DEV_LOOK")
		return
	d.run_news(DevNews.LIST.filter(func(n: Dictionary) -> bool: return n["name"].contains("ムカデ"))[0])
	Game.dev_invincible = true
	d.boxes = true
	d.numbers = true
	await wait(3.4)
	d.freeze()
	await shot("dev_freeze")
	d.thaw()
	done("DEV_LOOK")


## かがり火の前に立った時、地面に うまっていないか・歩けるか（dev_fire castle_2 など）
func dev_fire() -> void:
	await enter()
	for id in OS.get_cmdline_user_args().slice(1):
		panel().go("fire:" + id)
		await _settle()
		var p := player()
		for k in 3:
			print(id, " ", p.global_position, " 床 ", p.is_on_floor(), " ", p.velocity, " 動ける ", p.controllable, " ", Player.State.keys()[p.state])
			await wait(0.5)
		for a in ["move_left", "move_right"]:
			var x := p.global_position.x
			Input.action_press(a)
			await wait(0.6)
			Input.action_release(a)
			print(id, " ", a, " ", p.global_position.x - x, " ", p.global_position.y)
	done("DEV_FIRE")


## 第2ステージの洞窟の仕かけ：「新しい物」から行って 右へ歩くと、本当に動くか
func dev_traps() -> void:
	await enter()
	var d := panel()
	for c in [["追ってくる大岩", "res://scripts/world/chase_boulder.gd"], ["落ちてくる つらら石", "res://scripts/world/stone_spike.gd"], ["三つの照明の扉", "res://scripts/world/lamp_door.gd"]]:
		d.run_news(DevNews.LIST.filter(func(n: Dictionary) -> bool: return n["name"] == c[0])[0])
		await _settle()
		Game.dev_invincible = true
		for e in get_tree().get_nodes_in_group("enemies"):
			e.queue_free()
		var things := get_tree().current_scene.find_children("*", "Node2D", true, false).filter(func(n: Node) -> bool: return n.get_script() != null and n.get_script().resource_path == c[1])
		ok(things.size() > 0, "仕かけがない " + c[0])
		var moved := false
		Input.action_press("move_right")
		for i in 40:
			await wait(0.1)
			moved = moved or things.any(func(n: Variant) -> bool: return not is_instance_valid(n) or (not n.get("is_open") and absf(n.global_position.x - player().global_position.x) < 40.0 if n is LampDoor else n.state > 0))
		Input.action_release("move_right")
		ok(moved, "動かない " + c[0])
	done("DEV_TRAPS")
