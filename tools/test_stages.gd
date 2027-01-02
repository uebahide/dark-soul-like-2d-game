extends "res://tools/test_runner.gd"
## ステージのテスト【ステージ担当】。共通の道具（wait・shot・tap・tele）は test_runner.gd にある。
##   castle_look [番号]  … お城の場面の写真（4つずつ。番号 0〜3）
##   castle_play  … 仕かけ（シャンデリア・レバー・昇降機・歯車）が動くか

const CASTLE_SPOTS := [["field", 25, 155], ["tower", 41, 141], ["wall", 92, 141], ["stairs", 122, 132], ["hall", 165, 123], ["dais", 178, 118], ["cellar", 178, 136], ["lib1", 217, 123], ["lib2", 220, 97], ["lib3", 226, 72], ["roof", 170, 59], ["gears", 130, 47], ["ante", 156, 29], ["boss", 200, 29]]


const DUNGEON_SPOTS := [["gate", 12, 20], ["ledge", 36, 20], ["bridge", 63, 20], ["bridge2", 88, 20], ["east", 112, 20], ["wheel", 116, 44], ["lever", 104, 29], ["canal", 118, 68],
	["lake", 72, 69], ["island", 77, 35], ["westcell", 20, 44], ["shore", 30, 68], ["hall1", 90, 92], ["hall2", 66, 92], ["hall3", 37, 92], ["boss", 44, 118]]


func dungeon_look() -> void:
	await _look("res://scenes/levels/stage3_dungeon.tscn", "dungeon", DUNGEON_SPOTS)


## 場面の写真を4つずつとる。番号（0〜3）は、名前のあとに付ける
func _look(path: String, id: String, spots: Array) -> void:
	await open_stage(path, id)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	var args := OS.get_cmdline_user_args()
	var k := int(args[1]) if args.size() > 1 else 0
	for s in spots.slice(k * 4, k * 4 + 4):
		await tele(s[1], s[2])
		await wait(1.0)
		await shot(id + "_" + s[0])
	get_tree().quit()


func open_stage(path: String, id: String) -> Player:
	Game.new_game()
	Game.skills = ["double_jump", "plunge"]
	Game.seen_intro.append(id)
	Game.level_path = path      # 敵の強さや 呼ぶ影が ステージで変わるので
	get_tree().change_scene_to_file(path)
	await wait(0.6)
	var p := player()
	p._invincible = 9999.0
	return p


func dungeon_play() -> void:
	await _gate_play("res://scenes/levels/stage3_dungeon.tscn", "dungeon", [[10.6, 58.9]], ["back", ""])


func open_castle() -> Player:
	Game.new_game()
	Game.skills = ["double_jump"]
	Game.seen_intro.append("castle")
	get_tree().change_scene_to_file("res://scenes/levels/stage2_castle_old.tscn")
	await wait(0.6)
	var p := player()
	p._invincible = 9999.0
	return p


func castle_look() -> void:
	await open_castle()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	var args := OS.get_cmdline_user_args()
	var k := int(args[1]) if args.size() > 1 else 0
	for s in CASTLE_SPOTS.slice(k * 4, k * 4 + 4):
		await tele(s[1], s[2])
		await wait(1.2)
		await shot("castle_" + s[0])
	get_tree().quit()


func castle_play() -> void:
	var p := await open_castle()
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(Vector2(164 * 16, 123 * 16)) > 80.0:
			e.queue_free()
		else:
			e.process_mode = Node.PROCESS_MODE_DISABLED
	await wait(0.2)
	var n0 := get_tree().get_nodes_in_group("enemies").size()
	await tele(151, 123.9)
	await tap("move_right", 0.08)
	await tap("attack")
	await wait(2.5)
	var dead := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.state == Enemy.State.DEAD:
			dead += 1
	print("CHANDELIER ", "OK" if get_tree().get_nodes_in_group("enemies").size() < n0 or dead > 0 else "NG", " before=", n0, " dead=", dead, " ", p.global_position / 16.0)
	await _gate_play("res://scenes/levels/stage2_castle_old.tscn", "castle", [], ["back", "", "boss_exit"])


## お城の仕かけ：siege [volley|tower|ballista|barrel]
func siege() -> void:
	RenderingServer.render_loop_enabled = false
	var only: String = OS.get_cmdline_user_args()[1]
	var p := await open_castle()
	Game.vitality = 80
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	p.hp = Game.max_hp()
	var full: float = p.hp
	p._invincible = 0.0
	if only == "volley":
		await tele(25, 155.9)
		for i in 90:
			await wait(0.1)
			if p.hp < full:
				await _one_shot("siege_volley")
				break
		print("SIEGE 矢の雨に当たる ", "OK" if p.hp < full else "NG", " ", full - p.hp)
		await tele(20.5, 155.9)
		p.hp = full
		await wait(11.0)
		print("SIEGE 屋根の下は安全 ", "OK" if p.hp >= full else "NG", " ", full - p.hp)
	if only == "tower":
		p._invincible = 9999.0
		var w := get_tree().get_first_node_in_group("siege_tower") as Node2D
		await tele(38, 155.9)
		for i in 5:      # 地面から てっぺんまで、ジャンプで登る
			await tap("jump", 0.3)
			await wait(0.9)
		print("SIEGE やぐらを登る ", "OK" if p.global_position.y / 16.0 < 142.4 else "NG", " ", p.global_position / 16.0)
		await wait(6.0)
		await _one_shot("siege_tower")
		var t := 6.0
		while t < 20.0 and w.global_position.x / 16.0 < 68.2:
			await wait(0.1)
			t += 0.1
		print("SIEGE 城壁へ着く ", "OK" if absf(p.global_position.x - w.global_position.x) < 30.0 and p.is_on_floor() else "NG", " 秒=%.1f %s" % [t, p.global_position / 16.0])
		await hold("move_right", true)
		await wait(1.2)
		await hold("move_right", false)
		print("SIEGE 城壁に降りる ", "OK" if p.is_on_floor() and p.global_position.y / 16.0 < 142.6 and p.global_position.x / 16.0 > 73.0 else "NG", " ", p.global_position / 16.0)
		await tele(20.5, 155.9)
		await wait(13.0)
		print("SIEGE むかえに来る ", "OK" if absf(w.global_position.x / 16.0 - 38.0) < 0.3 else "NG", " ", w.global_position.x / 16.0)
	if only == "ballista":
		await tele(90, 141.9)
		for i in 60:
			await wait(0.1)
			if p.hp < full:
				break
		print("SIEGE 大弓に当たる ", "OK" if p.hp < full else "NG", " ", full - p.hp)
		p.hp = full
		await tele(78.6, 141.9)
		full = p.hp
		await wait(5.0)
		print("SIEGE 石のかげは安全 ", "OK" if p.hp >= full else "NG")
		p._invincible = 9999.0
		await tele(97.6, 141.9)
		await tap("move_right", 0.05)
		for i in 6:
			await tap("attack", 0.1)
			await wait(0.6)
		print("SIEGE 大弓をこわす ", "OK" if Game.collected.has("castle_ballista") else "NG")
	if only == "barrel":
		await tele(120, 132.9)
		for i in 90:
			await wait(0.1)
			if p.hp < full:
				break
		print("SIEGE 樽に当たる ", "OK" if p.hp < full else "NG", " ", full - p.hp)
		p._invincible = 9999.0
		await wait(5.0)
		await _one_shot("siege_barrel")
	get_tree().quit()


## ボス戦が始まり、倒すと出口とかがり火が出るか
func castle_boss() -> void:
	var p := await open_castle()
	await tele(170.5, 29.9)
	for g in get_tree().get_nodes_in_group("boss_gates"):
		g.interact(p)
		break
	await wait(1.0)
	var lv := get_tree().current_scene as Level
	print("BOSS start ", "OK" if lv.boss_fight else "NG", " x=", p.global_position.x / 16.0)
	var b := get_tree().get_first_node_in_group("boss") as Boss
	for k in 40:
		if is_instance_valid(b) and b.hp > 0.0:
			b.take_hit(400.0, p.global_position.x, 0.0, 0.0)
		await wait(0.3)
	await wait(3.0)
	print("BOSS dead ", "OK" if Game.defeated_bosses.has("ash_king") else "NG", " skills=", Game.skills)
	get_tree().quit()


## ほかのステージの見た目（共通の飾りを変えたとき用）
func other_look() -> void:
	Game.new_game()
	for s in [["stage1_forest", 20, 63]]:
		get_tree().change_scene_to_file("res://scenes/levels/%s.tscn" % s[0])
		await wait(1.0)
		await tele(s[1], s[2])
		await shot("castle_" + s[0])
	get_tree().quit()


## ほかのステージから来たときの出口の位置と、敵が床に立っているか
func castle_doors() -> void:
	for d in ["boss_exit", "back", ""]:
		Game.new_game()
		Game.arrive_door = d
		get_tree().change_scene_to_file("res://scenes/levels/stage2_castle_old.tscn")
		await wait(1.2)
		var p := get_tree().get_first_node_in_group("player") as Player
		print("DOOR '%s' -> %s floor=%s %s" % [d, p.global_position / 16.0, p.is_on_floor(), "OK" if p.is_on_floor() else "NG"])
	await wait(3.0)
	var bad := 0
	var all := get_tree().get_nodes_in_group("enemies")
	for e in all:
		if e is Enemy and not e.is_on_floor():
			bad += 1
			print("  浮いている：", e.name, " ", e.global_position / 16.0)
	print("ENEMIES ", all.size(), " not on floor ", bad)
	get_tree().quit()


## 開発者の部屋からお城へ入ったとき、物理のエラーが出ないか
func castle_from_dev() -> void:
	Game.new_game()
	get_tree().change_scene_to_file("res://scenes/levels/dev_room.tscn")
	await wait(1.0)
	print("-- castle")
	get_tree().change_scene_to_file("res://scenes/levels/stage2_castle_old.tscn")
	await wait(2.0)
	get_tree().quit()


## わき道の番人の宝箱（第2ワールド・沈んだ町）：番人が生きている間は開かず、たおすと開くか
func den_chest() -> void:
	await open_stage("res://scenes/levels/w2_3_town.tscn", "w2_town")
	var c := get_tree().current_scene.find_child("Chest_accessory", true, false) as Chest
	if c == null:
		print("DEN まだ部屋が無い")
		get_tree().quit()
		return
	var foe := get_tree().get_first_node_in_group(c.guard_group) as Enemy
	await tele(c.global_position.x / 16.0, c.global_position.y / 16.0 - 0.1)
	c.interact(player())
	print("DEN locked ", "OK" if not Game.collected.has(c.chest_id) else "NG", " foe floor=", foe.is_on_floor())
	await shot("den")
	foe.take_hit(99999.0, foe.global_position.x, 0.0, 0.0)
	await wait(0.3)
	if is_instance_valid(foe) and foe.hp > 0.0:
		foe.hp = 0.0
	c.interact(player())
	print("DEN open ", "OK" if Game.collected.has(c.chest_id) else "NG", " slots=", Game.get("accessory_slots"))
	get_tree().quit()


const CATHEDRAL_SPOTS := [["court", 20, 111], ["nave", 72, 111], ["altar", 100, 109], ["crypt", 80, 119], ["clock", 40, 75], ["westbell", 40, 49], ["wall", 175, 90], ["eastbell", 157, 51], ["roof", 112, 25], ["boss", 170, 25]]


func cathedral_look() -> void:
	await _look("res://scenes/levels/stage4_cathedral.tscn", "cathedral", CATHEDRAL_SPOTS)


## 大聖堂：出口の位置と敵の立つ場所
func cathedral_play() -> void:
	await _gate_play("res://scenes/levels/stage4_cathedral.tscn", "cathedral", [], ["back", ""])


## 大聖堂の仕かけ：belfry [blade|bolt|bell|lift]
func belfry() -> void:
	RenderingServer.render_loop_enabled = false
	var only: String = OS.get_cmdline_user_args()[1]
	Game.new_game()
	var p := await open_stage("res://scenes/levels/stage4_cathedral.tscn", "cathedral")
	Game.collected = Game.collected.filter(func(c): return not str(c).begins_with("cathedral_bell"))
	Game.vitality = 80
	p.hp = Game.max_hp()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	if only != "bell":
		p._invincible = 0.0
	if only == "blade":
		await tele(52, 87.9)
		var full: float = p.hp
		for i in 60:
			await wait(0.1)
			if p.hp < full:
				break
		print("BELFRY 刃に当たる ", "OK" if p.hp < full else "NG", " ", full - p.hp)
		await tele(48.2, 87.9)
		full = p.hp
		await wait(5.0)
		print("BELFRY 段のはしは安全 ", "OK" if p.hp >= full else "NG")
	if only == "bolt":
		await tele(174, 111.9)
		var full: float = p.hp
		await wait(9.0)
		print("BELFRY 立ち止まると雷 ", "OK" if p.hp < full else "NG", " ", full - p.hp)
		p.hp = Game.max_hp()
		full = p.hp
		await tele(156, 111.9)
		await wait(8.0)
		print("BELFRY 塔の中は安全 ", "OK" if p.hp >= full else "NG")
	if only == "bell":
		var lift := get_tree().get_first_node_in_group("altar_lift")
		await tele(100, 109.9)
		await wait(2.0)
		print("BELFRY 鐘の前は動かない ", "OK" if p.global_position.y / 16.0 > 109.0 else "NG")
		for b in [[38.6, 49.9, -1], [159.0, 51.9, 1]]:
			var n := GreatBell.count("cathedral_bell_")
			await tele(b[0], b[1])
			await wait(0.4)
			await tap("move_left" if b[2] < 0 else "move_right", 0.05)
			await tap("attack", 0.1)
			await wait(0.8)
			print("BELFRY 鐘 ", "OK" if GreatBell.count("cathedral_bell_") == n + 1 else "NG", " ", p.global_position / 16.0)
			await _one_shot("belfry_bell%d" % n)
		await tele(100, 109.9)
		var t := 0.0
		while t < 20.0 and p.global_position.y / 16.0 > 26.2:
			await wait(0.1)
			t += 0.1
			if t > 5.0 and t < 5.1:
				await _one_shot("belfry_lift")
		print("BELFRY 祭壇で屋根へ ", "OK" if p.global_position.y / 16.0 < 26.4 else "NG", " 秒=%.1f %s" % [t, p.global_position / 16.0])
		Input.action_press("move_right")
		await wait(1.0)
		Input.action_release("move_right")
		print("BELFRY 屋根に降りる ", "OK" if p.is_on_floor() and p.global_position.y / 16.0 < 26.4 and p.global_position.x / 16.0 > 103.5 else "NG", " ", p.global_position / 16.0)
		await tele(108, 109.9)
		await wait(12.0)
		print("BELFRY 祭壇が むかえに来る ", "OK" if absf(lift.global_position.y / 16.0 - 110.0) < 0.2 else "NG", " ", lift.global_position.y / 16.0)
	get_tree().quit()


## 稲妻が光った瞬間の写真
func cathedral_bolt() -> void:
	await open_stage("res://scenes/levels/stage4_cathedral.tscn", "cathedral")
	await tele(28, 84)
	await wait(1.2)
	var w := get_tree().current_scene.get_node("Weather") if get_tree().current_scene.has_node("Weather") else get_tree().current_scene.find_child("Weather", true, false)
	w.set("_next", 0.0)
	await wait(0.06)
	await shot("cathedral_bolt")
	get_tree().quit()


const FORGE_SPOTS := [["road", 14, 27], ["hall", 33, 27], ["hall2", 45, 27], ["furnace", 34, 55], ["pit", 15, 55], ["lake1", 20, 83], ["lake2", 39, 83], ["lake3", 73, 83],
	["shaft", 105, 70], ["crater", 90, 46], ["crater2", 72, 46], ["short", 58, 27], ["prebs", 67, 21], ["boss", 88, 21], ["boss2", 106, 21], ["gears", 105, 47]]


func forge_look() -> void:
	await _look("res://scenes/levels/stage5_forge.tscn", "forge", FORGE_SPOTS)


func forge_play() -> void:
	await _gate_play("res://scenes/levels/stage5_forge.tscn", "forge", [[153.8, 27.9]], ["back", ""])


## レバーをたたくと とびらが減るか・出口の位置・敵の立つ場所
func _gate_play(path: String, id: String, levers: Array, doors: Array) -> void:
	await open_stage(path, id)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	for l in levers:
		var n := get_tree().get_nodes_in_group("switch_gates").size()
		await tele(l[0], l[1])
		await tap("attack", 0.1)
		await wait(1.0)
		print("LEVER ", l, " ", "OK" if get_tree().get_nodes_in_group("switch_gates").size() < n else "NG")
	for d in doors:
		Game.new_game()
		Game.arrive_door = d
		get_tree().change_scene_to_file(path)
		await wait(1.0)
		var p := player()
		print("DOOR '%s' -> %s %s" % [d, p.global_position / 16.0, "OK" if p.is_on_floor() else "NG"])
	await wait(2.0)
	var left := []
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and not e.is_on_floor():
			left.append("%s%s" % [e.name, Vector2i(e.global_position / 16.0)])
	print("ENEMIES ", get_tree().get_nodes_in_group("enemies").size(), " not on floor: ", left)
	get_tree().quit()


const TOMB_SPOTS := [["pass", 10, 27], ["pass2", 34, 24], ["hall", 60, 21], ["hall2", 76, 24], ["cave", 70, 54], ["cave2", 50, 54], ["stone", 34, 51], ["cave3", 20, 54],
	["fire3", 17, 75], ["corr", 42, 73], ["chasm", 64, 75], ["cliff", 86, 72], ["dragon", 80, 96], ["ice", 30, 96], ["prebs", 23, 116], ["boss", 56, 116]]


func tomb_look() -> void:
	await _look("res://scenes/levels/stage6_tomb.tscn", "tomb", TOMB_SPOTS)


func tomb_play() -> void:
	await open_stage("res://scenes/levels/stage6_tomb.tscn", "tomb")
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await tele(67.5, 137.9)
	player()._invincible = 0.0      # つららが当たるかを見る
	var hp := player().hp
	await wait(1.6)
	print("ICICLE ", "OK" if player().hp < hp else "NG")
	await _gate_play("res://scenes/levels/stage6_tomb.tscn", "tomb", [], ["back", ""])


const FOREST_SPOTS := [["start", 12, 63], ["wolf", 45, 63], ["wood", 128, 59], ["fire2", 184, 57], ["stone_bridge", 220, 51], ["bridge", 255, 49], ["slide", 297, 45], ["fire3", 324, 39],
	["grave", 352, 39], ["grave2", 385, 39], ["crypt", 370, 53], ["crypt2", 398, 53], ["ruin", 446, 37], ["tower", 474, 36], ["fire4", 491, 35], ["boss", 530, 35]]


func forest_look() -> void:
	await _look("res://scenes/levels/stage1_forest.tscn", "forest", FOREST_SPOTS)


func forest_play() -> void:
	await _gate_play("res://scenes/levels/stage1_forest.tscn", "forest", [], [""])


## 第2・第3ワールド：番号（0〜11）のステージを、敵のいる所とボスの部屋で4枚とる
const WORLD_FILES := ["w2_1_beach", "w2_2_coral", "w2_3_town", "w2_4_temple", "w2_5_abyss", "w2_6_seathrone", "w3_1_swamp", "w3_2_roots", "w3_3_canopy", "w3_4_hollow", "w3_5_mush", "w3_6_crown"]


func world_look() -> void:
	var f: String = WORLD_FILES[int(OS.get_cmdline_user_args()[1])]
	await open_stage("res://scenes/levels/%s.tscn" % f, f)
	var spots := []
	for e in get_tree().get_nodes_in_group("enemies"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
		if e is Enemy and not e.is_in_group("boss") and not e.is_in_group("flying"):
			spots.append(e.global_position)
	var boss := get_tree().get_first_node_in_group("boss") as Node2D
	var pick := [spots[2], spots[int(spots.size() * 0.45)], spots[int(spots.size() * 0.75)], boss.global_position - Vector2(90, 0)]
	for i in 4:
		await tele(pick[i].x / 16.0 - 2.0, pick[i].y / 16.0 - 0.2)
		await wait(0.8)
		await shot("%s_%d" % [f, i])
	get_tree().quit()


## 入口・出口の位置、敵が地面に立つか、「戻る門」
func world_play() -> void:
	var f: String = WORLD_FILES[int(OS.get_cmdline_user_args()[1])]
	print("== ", f)
	await _gate_play("res://scenes/levels/%s.tscn" % f, f, [], ["", "boss_exit"] if f.contains("_1_") else ["", "back", "boss_exit"])


## かがり火のそばに10秒立っていて、敵におそわれないか（番号 0〜5：3ステージずつ）
func bonfire_safe() -> void:
	var files := ["stage1_forest", "stage2_castle", "stage3_dungeon", "stage4_cathedral", "stage5_forge", "stage6_tomb"] + Array(WORLD_FILES)
	var k := int(OS.get_cmdline_user_args()[1])
	for f in files.slice(k * 3, k * 3 + 3):
		var path := "res://scenes/levels/%s.tscn" % f
		var p := await open_stage(path, f)
		var spots := []
		for b in get_tree().get_nodes_in_group("bonfires"):
			if not b.hidden_until_boss:
				spots.append([b.bonfire_id, b.global_position])
		for s in spots:
			p = await open_stage(path, f)
			Game.vitality = 60
			p.hp = Game.max_hp()
			await tele(s[1].x / 16.0, s[1].y / 16.0 - 0.1)
			p._invincible = 0.0
			await wait(10.0)
			if not is_instance_valid(p):
				print("SAFE NG ", f, " ", s[0], " たおれた")
				continue
			var near := []
			for e in get_tree().get_nodes_in_group("enemies"):
				if e.global_position.distance_to(s[1]) < 150.0:
					near.append(e.name)
			print("SAFE ", "OK" if p.hp >= Game.max_hp() - 0.5 else "NG", " ", f, " ", s[0], " へった=", roundi(Game.max_hp() - p.hp), " そば=", near)
	get_tree().quit()


## 坂：ジャンプせずに歩いて、登り下りできるか。敵も坂を歩けるか
func slope_walk() -> void:
	var p := await open_stage("res://scenes/levels/stage1_forest.tscn", "forest")
	var wolf: Enemy = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if wolf == null and e.name.begins_with("Wolf"):
			wolf = e
		else:
			e.queue_free()
	wolf.process_mode = Node.PROCESS_MODE_DISABLED
	for leg in [["move_right", 104, 38, 140], ["move_left", 140, 36, 104], ["move_right", 322, 38, 348], ["move_left", 348, 36, 304]]:
		await tele(leg[1], leg[2])
		await wait(0.5)
		Input.action_press(leg[0])
		var air := 0
		var t := 0.0
		while t < 8.0 and absf(p.global_position.x / 16.0 - leg[3]) > 1.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if not p.is_on_floor():
				air += 1
		Input.action_release(leg[0])
		print("SLOPE ", "OK" if t < 8.0 and air < 6 else "NG", " ", leg, " 秒=%.1f 空中=%d x=%.1f" % [t, air, p.global_position.x / 16.0])
	wolf.process_mode = Node.PROCESS_MODE_INHERIT
	for q in [[123, 113], [111, 121], [333, 323], [321, 331]]:
		wolf.global_position = Vector2(q[0], 34) * 16.0
		wolf._home_set = false
		wolf.hp = wolf.max_hp
		await tele(q[1], 34)
		var near := 999.0
		var from: float = wolf.global_position.x
		for i in 60:
			await wait(0.1)
			near = minf(near, absf(wolf.global_position.x - p.global_position.x))
		print("ENEMY ", "OK" if near < 90.0 else "NG", " ", q, " いちばん近づいた=", roundi(near), " うごいた=", roundi(wolf.global_position.x - from))
	get_tree().quit()


## 石の階段と石だたみ：ジャンプせずに歩けるか
func stone_walk() -> void:
	for st in [["stage2_castle", [["move_right", 104, 141, 139], ["move_left", 138, 123, 105], ["move_right", 149, 123, 172], ["move_left", 200, 123, 184]]]]:
		var p := await open_stage("res://scenes/levels/%s.tscn" % st[0], st[0])
		p._invincible = 9999.0
		for e in get_tree().get_nodes_in_group("enemies"):
			e.queue_free()
		for leg in st[1]:
			await tele(leg[1], leg[2])
			await wait(0.6)
			Input.action_press(leg[0])
			var air := 0
			var t := 0.0
			while t < 8.0 and absf(p.global_position.x / 16.0 - leg[3]) > 1.0:
				await get_tree().physics_frame
				t += 1.0 / 60.0
				if not p.is_on_floor():
					air += 1
			Input.action_release(leg[0])
			print("STONE ", "OK" if t < 8.0 and air < 6 else "NG", " ", st[0], " ", leg, " 秒=%.1f 空中=%d x=%.1f y=%.1f" % [t, air, p.global_position.x / 16.0, p.global_position.y / 16.0])
	get_tree().quit()


func smith_look() -> void:
	# 待つ間は描かない（撮影を早くするため。--fixed-fps が必要。GPUParticles を使い始めたら、この行は消すこと）
	RenderingServer.render_loop_enabled = false
	await open_stage("res://scenes/levels/smith_room.tscn", "smith")
	await wait(2.5)
	for x in [10, 21, 33]:
		await tele(x, 21.9)
		await wait(0.6)
		RenderingServer.render_loop_enabled = true
		for i in 5:
			await get_tree().process_frame
		await shot("smith_%d" % x)
		RenderingServer.render_loop_enabled = false
	get_tree().quit()


## 看板：全部のステージの看板を読んで、閉じられるか。わき道の宝箱も開ける（番号 0〜3：5ステージずつ）
func sign_read() -> void:
	Game.dev_invincible = true
	var files := ["stage1_forest", "stage2_castle", "stage3_dungeon", "stage4_cathedral", "stage5_forge", "stage6_tomb"] + Array(WORLD_FILES) + ["smith_room"]
	var k := int(OS.get_cmdline_user_args()[1])
	for f in files.slice(k * 5, k * 5 + 5):
		var p := await open_stage("res://scenes/levels/%s.tscn" % f, f)
		p._invincible = 9999.0
		for e in get_tree().get_nodes_in_group("enemies"):
			e.queue_free()
		for s in get_tree().get_nodes_in_group("signs"):
			await tele(s.global_position.x / 16.0, s.global_position.y / 16.0 - 0.1)
			await wait(0.6)
			var first := p.interact_target == s
			await tap("interact", 0.1)
			await wait(0.2)
			var opened: bool = s.is_open()
			if opened:                  # 文が板からはみ出していないか
				var l: Label = s._board.find_children("*", "Label", true, false)[0]
				if l.get_minimum_size().y > l.get_parent().size.y - 12.0:
					print("SIGN NG はみ出し ", l.get_minimum_size().y, " / ", l.get_parent().size.y)
			await tap("interact", 0.1)
			await wait(0.2)
			print("SIGN ", "OK" if first and opened and not s.is_open() and p.is_on_floor() else "NG", " ", f, " ", Vector2i(s.global_position / 16.0), " ", s.text.replace("\n", "/"))
		for c in get_tree().root.find_children("Chest_*", "", true, false):
			if c.content.begins_with("loot:"):
				await tele(c.global_position.x / 16.0, c.global_position.y / 16.0 - 0.1)
				await wait(0.6)
				var g := Game.gold
				await tap("interact", 0.1)
				await wait(0.3)
				print("CHEST ", "OK" if Game.gold > g and not c.can_interact() else "NG", " ", f, " ", c.content)
	get_tree().quit()


## 門と看板の写真（番号 0〜7）
func gate_look() -> void:
	var k := int(OS.get_cmdline_user_args()[1])
	RenderingServer.render_loop_enabled = false      # 待つ間は描かない（--fixed-fps が要る）
	var list: Array = [["stage2_castle", "back"], ["stage2_castle", "sign"], ["stage2_castle", "fog"], ["stage2_castle", "exit"],
		["stage1_forest", "sign"], ["stage1_forest", "exit"], ["stage4_cathedral", "sign"], ["stage3_dungeon", "sign"],
		["stage4_cathedral", "back"], ["stage3_dungeon", "exit"], ["w3_1_swamp", "sign"], ["w2_3_town", "back"],
		["smith_room", "sign"], ["w3_6_crown", "fog"], ["stage6_tomb", "fog"], ["stage1_forest", "chest"]].slice(k * 2, k * 2 + 2)
	for s in list:
		var p := await open_stage("res://scenes/levels/%s.tscn" % s[0], s[0])
		p._invincible = 9999.0
		for e in get_tree().get_nodes_in_group("enemies"):
			e.process_mode = Node.PROCESS_MODE_DISABLED
		var at := Vector2.ZERO
		if s[1] == "sign":
			at = get_tree().get_first_node_in_group("signs").global_position + Vector2(-6, 0)
		elif s[1] == "fog":
			at = get_tree().get_first_node_in_group("boss_gates").global_position - Vector2(60, 0)
		elif s[1] == "chest":
			at = get_tree().root.find_children("Chest_300", "", true, false)[0].global_position + Vector2(-14, 0)
		else:
			for d in get_tree().get_nodes_in_group("passages"):
				if d.door_id == {"back": "back", "exit": "boss_exit"}[s[1]]:
					at = d.global_position + Vector2(-44 if s[1] == "exit" else 40, 0)
			if s[1] == "exit":
				Game.defeated_bosses.append(get_tree().get_nodes_in_group("boss")[0].boss_id)
				get_tree().get_nodes_in_group("boss")[0].queue_free()
		await tele(at.x / 16.0, at.y / 16.0 - 0.1)
		await wait(1.0)
		if s[1] == "sign":
			await tap("interact", 0.1)
			await wait(0.4)
		RenderingServer.render_loop_enabled = true
		for i in 5:
			await get_tree().process_frame
		await shot("gate_%s_%s" % [s[0], s[1]])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()


## 古いセーブ：なくした門の前から始まるはずだったとき、ステージの入口に立てるか
func lost_door() -> void:
	for d in [["stage3_dungeon", "dungeon_from_forest"], ["stage4_cathedral", "cathedral_from_castle"], ["stage5_forge", "forge_from_dungeon"], ["stage6_tomb", "tomb_from_cathedral"]]:
		await open_stage("res://scenes/levels/%s.tscn" % d[0], d[0])
		var start := player().global_position
		Game.arrive_door = d[1]
		get_tree().change_scene_to_file("res://scenes/levels/%s.tscn" % d[0])
		await wait(1.0)
		var p := player()
		print("LOST ", "OK" if p.is_on_floor() and p.global_position.distance_to(start) < 24.0 else "NG", " ", d, " ", p.global_position / 16.0)
	get_tree().quit()


## 手に入る物の表（travel.json の finds）がステージと合っているか。ワールドの画面の写真も撮る（古ければ python3 tools/list_travel.py）
func finds_look() -> void:
	RenderingServer.render_loop_enabled = false      # 待つ間は描かない（--fixed-fps 60 で動かす）
	var ng := []
	for lv in Game.travel_levels() if not "look" in OS.get_cmdline_user_args() else []:      # look＝写真だけ
		var root := (load(lv["path"]) as PackedScene).instantiate()
		var real := []
		for n in root.find_children("*", "Area2D", true, false):
			if n is Chest:
				real.append([n.chest_id, n.content])
			elif "pickup_id" in n:
				real.append([n.pickup_id, n.kind])
		var table: Array = lv["finds"].filter(func(f): return f["id"] != "")
		if real.size() != table.size():
			ng.append("%s 数 %d と %d" % [lv["name"], real.size(), table.size()])
		for r in real:
			var hit := table.filter(func(f): return f["id"] == r[0])
			if hit.size() != 1 or not (hit[0]["kind"] == r[1].get_slice(":", 0) or hit[0]["kind"] == "chest" and r[1].get_slice(":", 0) in ["loot", "slot"]):
				ng.append("%s %s" % [lv["name"], r])
			elif hit[0]["kind"] in ["sub", "spell"] and hit[0]["what"] != r[1].get_slice(":", 1):
				ng.append("%s 中身 %s" % [lv["name"], r])
		root.free()
	Game.new_game()
	Game.seen_intro = ["forest"]
	Game.reload_level()
	await wait(1.0)
	await _finds_shot("new", 0)
	Game.lit_bonfires.append_array(["cathedral_1"])
	Game.open_travel_menu()
	await wait(0.2)
	await tap("menu_down")
	await wait(0.4)
	await _quick_shot("finds_boss")
	get_tree().get_first_node_in_group("travel_menu").free()
	get_tree().paused = false
	Game.lit_bonfires.append_array(["castle_gate", "dungeon_2", "cathedral_1", "w2_beach_0"])
	Game.collected.append_array(["forest_chest_bow", "forest_chest_300", "castle_chest_knife", "castle_flask_148_66", "dungeon_chest_fire_ball"])
	Game.collected.append_array(["w2_beach_chest_whip"])
	Game.skills.append("light_blade")
	Game.defeated_bosses.append("first_king")
	await _finds_shot("some", 0)
	await _finds_shot("locked", 1)
	Game.open_travel_menu()
	await wait(0.4)
	await _quick_shot("finds_travel")
	await tap("menu_down")
	await wait(0.4)
	await _quick_shot("finds_travel2")
	await tap("menu_down")
	await wait(0.4)
	await _quick_shot("finds_travel3")
	get_tree().get_first_node_in_group("travel_menu").free()
	get_tree().paused = false
	Game.dev_all_worlds = true
	await _finds_shot("w2", 1)
	await _finds_shot("w3", 2)
	print("finds_look NG=", ng)
	get_tree().quit()


func _finds_shot(name: String, world: int) -> void:
	Game.open_world_map()
	await wait(0.2)
	var wm = get_tree().get_first_node_in_group("world_map")
	wm._index = world
	wm._refresh()
	await wait(0.2)
	await _quick_shot("finds_" + name)
	wm.free()
	get_tree().paused = false


## 癒やし手・召喚士・魔術師の置き場所：床に立てるか、役目（手当て・影を呼ぶ・魔法）が出るか、部屋の外へ落ちないか。
## 番号＝travel.json のステージの順（0〜17）。うしろに shot を付けると写真も撮る。beast なら 骸骨・オーク・トロールの仲間だけ
func caster_spots() -> void:
	var args := OS.get_cmdline_user_args()
	var shots := "shot" in args
	var lv: Dictionary = Game.travel_levels()[int(args[1])]
	var tag: String = str(lv["path"]).get_file().get_basename()
	RenderingServer.render_loop_enabled = false      # --fixed-fps 60 で動かすこと
	await open_stage(lv["path"], str(lv["name"]))
	Game.dev_invincible = true
	var names := []
	for e in get_tree().get_nodes_in_group("enemies"):
		var beast: bool = str(e.name).begins_with("W") and (str(e.name).contains("Fiend") or str(e.name).contains("Orc") or str(e.name).contains("Troll"))
		if beast or (e is BloodNurse or e is GateSummoner or e is ThreeFireMage) and not "beast" in args:
			names.append(e.name)
	for n in names:
		await open_stage(lv["path"], str(lv["name"]))
		Game.dev_invincible = true
		Game.skills.append("poison_ward")      # 毒の沼に立っても 主人公がたおれないように
		var e: Enemy = get_tree().current_scene.find_child(n, true, false)
		var home := e.global_position
		var friends := []
		for o in get_tree().get_nodes_in_group("enemies"):
			if o != e and not o is Boss and not o.flying and o.global_position.distance_to(home) < 260.0:
				friends.append(o)
		var side := -1.0
		if not friends.is_empty():
			side = signf(friends[0].global_position.x - home.x)
		var space := get_viewport().get_world_2d().direct_space_state
		for s in [side, -side]:      # 主人公が立てる側をえらぶ
			var at := home + Vector2(s * 125.0, -20.0)
			var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(at, at + Vector2(0, 60), 1))
			if not hit.is_empty() and hit["position"].y > at.y + 4.0:
				side = s
				break
		await tele((home.x + side * 125.0) / 16.0, home.y / 16.0 - 0.3)
		for o in friends:
			o.hp = o.max_hp * 0.5
		var last := ""
		var work := 0
		var far := 0.0
		var drop := 0.0
		for i in 56:
			await wait(0.25)
			if not is_instance_valid(e):
				break
			last = "%s 状態=%d hp=%d" % [e.global_position / 16.0, e.state, e.hp]
			far = maxf(far, absf(e.global_position.x - home.x))
			drop = maxf(drop, absf(e.global_position.y - home.y) if e.is_on_floor() else 0.0)
			var now := false
			if e is BloodNurse:
				now = not get_tree().get_nodes_in_group("blood_threads").is_empty()
			elif e is GateSummoner:
				now = e._shades.size() > 0
			elif e is ThreeFireMage:
				now = e._spell != ""
			else:      # 骸骨・オーク・トロールの仲間：近づいて攻める
				now = not e.state in [Enemy.State.IDLE, Enemy.State.CHASE]
			if now:
				work += 1
				if shots and (work == 3 or work == 8):
					RenderingServer.render_loop_enabled = true
					for k in 5:
						await get_tree().process_frame
					await shot("caster_%s_%s_%d" % [tag, n, work])
					RenderingServer.render_loop_enabled = false
		if not is_instance_valid(e):
			print("CASTER NG ", tag, " ", n, " 消えた ", last, " 主人公=", player().global_position / 16.0 if player() != null else Vector2.ZERO, " ", player().state if player() != null else -1)
			continue
		var good := work > 0 and drop < 70.0 and (not e is BloodNurse or friends.size() >= 2)
		print("CASTER ", "OK" if good else "NG", " ", tag, " ", n, " 役目=", work, " 横=", int(far), " 縦=", int(drop), " 仲間=", friends.map(func(o): return o.name if is_instance_valid(o) else "-"))
	get_tree().quit()


## 写真の前だけ描く（パソコンの画面が無い所でも速く終わる）
func _quick_shot(name: String) -> void:
	if get_tree().paused:                       # 画面を開いているとき：後ろのステージは描かない
		get_tree().current_scene.visible = false
	await shot(name)
	get_tree().current_scene.visible = true
	RenderingServer.render_loop_enabled = false


## 天井のくぼみの宝：となりの足場から、二段ジャンプで本当に取れるか
func niche_items() -> void:
	for c in [["w2_3_town", "Pickup4"], ["w2_4_temple", "Pickup5"], ["w2_6_seathrone", "Pickup4"], ["w3_2_roots", "Pickup2"], ["w3_3_canopy", "Pickup4"], ["w3_4_hollow", "Pickup"], ["w3_6_crown", "Pickup2"], ["stage4_cathedral", "Pickup2"]]:
		var p := await open_stage("res://scenes/levels/%s.tscn" % c[0], str(c[0]))
		for e in get_tree().get_nodes_in_group("enemies"):
			e.queue_free()
		if not Game.skills.has("double_jump"):
			Game.skills.append("double_jump")
		var it: Node2D = p.get_parent().get_node("Checkpoints/" + str(c[1]))
		var at := it.global_position
		var won := ""
		for side in [-1, 1]:
			for lead in [0.45, 0.55, 0.65]:      # 2回目のジャンプまでの秒数
				if won != "":
					break
				var from := at + (Vector2(side * 64.0, 78.0) if c[0] != "stage4_cathedral" else Vector2(-80.0, 62.0))
				p.global_position = from
				p.velocity = Vector2.ZERO
				await wait(0.4)
				if absf(p.global_position.y - from.y) > 12.0:       # 足場が無い側
					print("  足場なし ", side, " ", p.global_position.y - from.y)
					break
				var go := "move_right" if at.x > from.x else "move_left"
				tap("jump", 0.3)
				hold(go, true)
				await wait(lead)
				tap("jump", 0.3)
				var top := 0.0
				var nx := 999.0
				for i in 24:
					await wait(0.05)
					if is_instance_valid(it):
						top = maxf(top, from.y - p.global_position.y)
						nx = minf(nx, absf(p.global_position.x - at.x))
					if not is_instance_valid(it) or it.is_queued_for_deletion():
						won = "向き%d 間%.1f" % [side, lead]
						break
					if absf(p.global_position.x - at.x) < 8.0:
						hold(go, false)
				hold(go, false)
				await wait(0.3)
				if won == "":
					print("  とんだ高さ ", int(top), " 横の残り ", int(nx), " 向き", side, " 間", lead)
		print("NICHE ", c[0], " ", "OK " + won if won != "" else "NG 取れない")
	get_tree().quit()


const DARKS := [["stage4_cathedral", 75, 119, 91], ["w2_2_coral", 104, 85, 117], ["w2_5_abyss", 107, 85, 120], ["w3_2_roots", 98, 85, 111], ["w3_4_hollow", 96, 85, 109]]      # [ステージ, 燃えている火台の列, 行, 燃えていない火台の列]


func _dark_stage(i: int) -> Player:
	var c: Array = DARKS[i]
	var p := await open_stage("res://scenes/levels/%s.tscn" % c[0], str(c[0]))
	Game.subs = {"torch": 1}
	Game.sub_equipped = "torch"
	return p


## 松明と暗がり：灯す・消す、MP、火台へ火を移す、松明が無くても歩いて通れるか。`-- dark_play 0`（DARKS の番号）
func dark_play() -> void:
	var i := int(OS.get_cmdline_user_args()[1])
	var c: Array = DARKS[i]
	var p := await _dark_stage(i)
	var ng := []
	var z: DarkZone = null
	var goal: FireStand = null
	for d: DarkZone in get_tree().get_nodes_in_group("dark_zones"):
		if d.rect().has_point(Vector2(c[3] * 16 + 8, c[2] * 16)):
			z = d
	for s: FireStand in get_tree().get_nodes_in_group("fire_stands"):
		if int(s.position.x / 16.0) == c[3]:
			goal = s
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await tele(c[1] + 0.5, c[2] + 0.5)
	if z == null or goal == null or goal.lit:
		ng.append("場所か火台が無い")
	await wait(0.8)
	if z.dark_at(Vector2((c[1] + c[3]) * 8.0, c[2] * 16.0 - 20.0)) < 0.7:
		ng.append("まん中が暗くない")
	# 歩いて（段は とんで）おくの火台の少し手前まで
	var dir := signi(c[3] - c[1])
	var go := "move_right" if dir > 0 else "move_left"
	hold(go, true)
	var last := p.global_position.x
	for k in 60:
		if OS.has_environment("DBG"): print("CL ", k, " ", p.global_position / 16.0, " ", p.state, " ", p.is_on_floor())
		await wait(0.12)
		if absf(p.global_position.x - goal.global_position.x) < 44.0:
			break
		if absf(p.global_position.x - last) < 4.0 and k % 4 == 1:
			tap("jump", 0.3)
		last = p.global_position.x
	hold(go, false)
	if absf(p.global_position.x - goal.global_position.x) > 60.0 or absf(p.global_position.y - goal.global_position.y) > 60.0:
		ng.append("松明なしで歩けない %s" % [p.global_position / 16.0])
	if goal.lit:
		ng.append("松明なしで火台がついた")
	# 灯す：MPがへり、明るくなる
	await wait(0.3)
	p.global_position.x = goal.global_position.x - dir * 62.0
	p.velocity = Vector2.ZERO
	await wait(0.2)
	Game.mp = 40.0
	var side := p.global_position + Vector2(-dir * 40.0, -20.0)
	var before := z.dark_at(side)
	await tap("sub")
	await wait(1.0)
	if not p.tools.torch_lit:
		ng.append("灯らない")
	var lost := 40.0 - Game.mp
	if lost < 1.5 or lost > 3.0:
		ng.append("MPのへり %.2f" % lost)
	if (before < 0.6 and i != 0) or z.dark_at(side) > 0.35:      # 0 は せまくて、火台の明かりが とどく
		ng.append("明るくならない %.2f %.2f" % [before, z.dark_at(side)])
	# 火台へ
	p.global_position.x = goal.global_position.x - dir * 20.0
	await wait(0.4)
	if goal.lit:
		ng.append("E を押す前に 火台がついた")
	await tap("interact")
	await wait(1.0)
	if not goal.lit or not Game.collected.has(goal.stand_id):
		ng.append("火台がつかない")
	var m := Game.mp
	await wait(0.6)
	if Game.mp < m:
		ng.append("火台のそばで MPがへる")
	# 消す・MP切れ・持ちかえ
	await tap("sub")
	await wait(0.2)
	if p.tools.torch_lit:
		ng.append("消えない")
	p.global_position.x = (c[1] + c[3]) * 8.0
	Game.mp = 4.5
	await tap("sub")
	await wait(2.8)
	if p.tools.torch_lit:
		ng.append("MPが0でも消えない")
	Game.mp = 2.0
	await tap("sub")
	await wait(0.2)
	if p.tools.torch_lit:
		ng.append("MPが足りないのに灯る")
	Game.mp = 50.0
	await tap("sub")
	Game.subs["bow"] = 1
	Game.materials["arrow_bone"] = 30
	Game.sub_equipped = "bow"
	await wait(0.2)
	if p.tools.torch_lit:
		ng.append("持ちかえても消えない")
	print("DARK ", i, " ", c[0], " ", "OK" if ng.is_empty() else "NG " + str(ng))
	get_tree().quit()


## 暗がりの写真：松明なし・あり・火台がついた所。`-- dark_look 0`
func dark_look() -> void:
	RenderingServer.render_loop_enabled = false
	var i := int(OS.get_cmdline_user_args()[1])
	var c: Array = DARKS[i]
	var p := await _dark_stage(i)
	var dir := signi(c[3] - c[1])
	for e in get_tree().get_nodes_in_group("enemies"):
		e.set_physics_process(false)
	await tele(c[1] + 0.5 - dir * 4, c[2] + 0.5)
	await wait(0.6)
	await _one_shot("dark_%d_a" % i)
	await tele((c[1] + c[3]) * 0.5 + 0.5, c[2] - (2.0 if i > 6 else 0.0) + 0.4)
	p._set_facing(dir)
	await wait(1.0)
	await _one_shot("dark_%d_b" % i)
	await tap("sub")
	await wait(0.8)
	await _one_shot("dark_%d_c" % i)
	get_tree().quit()


## 1コマだけ描いて写真にする（いちばん速い）
func _one_shot(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	get_viewport().get_texture().get_image().save_png(out + n + ".png")
	print("shot ", n)


## 2倍の絵と、光と空気の写真：hd_look <ステージのファイル名> <列> <行> [<列> <行> …]。画面は 960x540 で見る
func hd_look() -> void:
	RenderingServer.render_loop_enabled = false
	var a := OS.get_cmdline_user_args()
	Air.enabled = OS.get_environment("NO_AIR") == ""
	await open_stage("res://scenes/levels/%s.tscn" % a[1], "x")
	for e in get_tree().get_nodes_in_group("enemies"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	if OS.get_environment("DOOR_OPEN") != "":      # 鍵の扉が開いたところを写す
		get_tree().get_first_node_in_group("key_doors")._set_open()
	await wait(4.0)      # ステージ名の札が消えるまで
	var i := 2
	while i + 1 < a.size():
		await tele(float(a[i]) + 0.5, float(a[i + 1]) + 0.5)
		await wait(0.8)
		get_tree().get_first_node_in_group("player")._invincible = 0.0      # 無敵の点滅で すけないように
		await wait(0.05)
		await _one_shot("hd_%s%s_%d" % [a[1], OS.get_environment("TAG"), (i - 2) / 2])
		i += 2
	get_tree().quit()


## いまは第1・第2ステージだけ（Game.OPEN_STAGES）：移動の一覧・ワールドの画面・大狼の後の門・別のステージで終わったセーブ
func only_first() -> void:
	RenderingServer.render_loop_enabled = false
	Game.open_stages = Game.OPEN_STAGES
	Game._travel_levels = []
	var say := func(n: String, ok: bool, more = "") -> void: print("FIRST ", n, " ", "OK" if ok else "NG", " ", more)
	say.call("一覧は森と城だけ", Game.travel_levels().map(func(lv): return lv["path"].get_file()) == ["stage1_forest.tscn", "stage2_castle.tscn"])
	Game.defeated_bosses = Game.WORLDS[0]["bosses"] + Game.WORLDS[1]["bosses"]
	Game.dev_all_worlds = true
	say.call("ほかのワールドは しまっている", not Game.world_unlocked(1) and not Game.world_unlocked(2))
	say.call("錬成所は開いている", Game.stage_open(Game.SMITH_ROOM))
	Game.level_path = "res://scenes/levels/w2_3_town.tscn"
	Game.checkpoint_id = "w2_town_1"
	Game.smith_return_level = "res://scenes/levels/stage3_dungeon.tscn"
	Game.has_drop = true
	Game.drop_amount = 70
	Game.drop_level = "res://scenes/levels/stage3_dungeon.tscn"
	Game.souls = 5
	Game.lit_bonfires = ["forest_1", "forest_2", "castle_1"]
	Game.save_slot = 3
	Game.save_game()
	Game.load_game(3)
	say.call("別のステージのセーブは森から", Game.level_path == Game.FIRST_LEVEL and Game.checkpoint_id == "" and Game.smith_return_level == Game.FIRST_LEVEL, Game.level_path)
	say.call("落とした経験値は返る", Game.souls == 75 and not Game.has_drop, Game.souls)
	say.call("移動できるのは森と城だけ", Game.travel_spots()[0].size() == 3 and not Game.travel_to("dungeon_1"), Game.travel_spots()[0].size())
	Game.travel_world(1)
	await wait(1.0)
	say.call("無いワールドへは行かない", get_tree().current_scene.scene_file_path == Game.FIRST_LEVEL)
	Game.defeated_bosses = ["grave_wolf"]
	var p := await open_stage(Game.FIRST_LEVEL, "forest")
	var d := get_tree().current_scene.get_node("Checkpoints/ExitDoor")
	await tele(d.global_position.x / 16.0, d.global_position.y / 16.0 - 0.1)
	d.interact(p)
	await wait(5.0)
	say.call("ボスの後の橋から 第2ステージへ", get_tree().current_scene.scene_file_path.ends_with("stage2_castle.tscn") and not get_tree().paused, player().global_position / 16.0)
	await _one_shot("first_door")
	Game.open_world_map()
	await wait(0.3)
	var m := get_tree().get_first_node_in_group("world_map")
	if m != null:
		m._index = 1
		m._refresh()
		say.call("ワールドの画面", m._info.text == "ただいま作り直し中", m._info.text)
	await _one_shot("first_map")
	Game.delete_save(3)
	get_tree().quit()


## ステージ全体の地図の材料：level_map <ステージ> → /tmp/shots/map_<番号>.png（1マス16ドット、よこ1920ずつ）と map.json（敵・宝・かがり火の位置）
func level_map() -> void:
	RenderingServer.render_loop_enabled = false      # 待つ間は描かない（--fixed-fps が要る）
	var a := OS.get_cmdline_user_args()
	Air.enabled = false
	var p := await open_stage("res://scenes/levels/%s.tscn" % a[1], "x")
	var level := get_tree().current_scene
	var rows := []
	for g in ["Enemies", "Checkpoints", "Hazards"]:
		for n in level.get_node(g).get_children():
			if n is Node2D:
				var d := {"group": g, "node": str(n.name), "x": n.global_position.x / 16.0, "y": n.global_position.y / 16.0, "file": n.scene_file_path.get_file().get_basename(), "groups": n.get_groups().map(func(q): return str(q))}
				for k in ["display_name", "enemy_name", "boss_name", "content", "amount", "bonfire_id", "elite", "key_id", "text"]:
					if n.get(k) != null:
						d[k] = str(n.get(k))
				rows.append(d)
	FileAccess.open("/tmp/shots/map.json", FileAccess.WRITE).store_string(JSON.stringify(rows, " "))
	for e in get_tree().get_nodes_in_group("enemies"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
	p.process_mode = Node.PROCESS_MODE_DISABLED
	p.visible = false
	level.get_node("Hud").visible = false
	level.get_node("Background").visible = false
	RenderingServer.set_default_clear_color(Color(0.62, 0.56, 0.62))
	get_window().content_scale_size = Vector2i(1920, 1080)
	var cam := Camera2D.new()
	level.add_child(cam)
	cam.make_current()
	var ground: TileMapLayer = level.get_node("Ground")
	var used := ground.get_used_rect()
	for i in ceili(used.size.x * 16.0 / 1920.0):
		cam.global_position = Vector2(960 + 1920 * i, used.end.y * 16.0 - 540.0)
		await wait(0.2)
		await _one_shot("map_%d" % i)
	get_tree().quit()


# 鍵のかかった扉：かぎなしでは通れない → 鍵の敵をたおす → 開いて通れる。key_door <はじめ> <数>（NG=[] なら合格）
func key_door() -> void:
	var a := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false      # 待つ間は描かない（--fixed-fps が要る）
	var files: Array = []
	for k in KeyKeeper.NAMES:
		files.append(str(k).trim_prefix("key_"))
	var ng := []
	for f in files.slice(int(a[1]), int(a[1]) + int(a[2])):
		var p := await open_stage("res://scenes/levels/%s.tscn" % f, f)
		p._invincible = 9999.0
		var d: KeyDoor = get_tree().get_first_node_in_group("key_doors")
		var foe: Enemy = get_tree().get_first_node_in_group("key_foe")
		var side := d.from_side
		for e in get_tree().get_nodes_in_group("enemies"):
			if e != foe:
				e.queue_free()
		foe.process_mode = Node.PROCESS_MODE_DISABLED
		var walk := "move_right" if side < 0 else "move_left"
		var go := func(hop: bool) -> float:      # 手前から歩いて、とびながら進む。扉からの ずれ（先へ＋）
			await tele(d.global_position.x / 16.0 + side * 2.5, d.global_position.y / 16.0 - 0.1)
			await wait(0.3)
			Input.action_press(walk)
			for i in 3:
				if hop:
					await tap("jump", 0.15)
				await wait(0.35)
			await wait(0.4)
			Input.action_release(walk)
			return (p.global_position.x - d.global_position.x) * -side
		var got: float = await go.call(true)
		if got > -8.0:
			ng.append([f, "とじた扉を通れた", got])
		await tele(d.global_position.x / 16.0 + side * 1.6, d.global_position.y / 16.0 - 0.1)
		await wait(0.3)
		if p.interact_target != d:
			ng.append([f, "扉を調べられない"])
		var said := [""]
		var hear := func(_t: String, s: String, _c: Color) -> void: said[0] = s
		Game.banner.connect(hear)
		await tap("interact", 0.1)
		await wait(0.3)
		Game.banner.disconnect(hear)
		if d.opened or not said[0].contains(foe.display_name):
			ng.append([f, "鍵なしの知らせ", said[0]])
		print("KEYDOOR ", f, " ", d.get_prompt(), " / ", said[0])
		foe.process_mode = Node.PROCESS_MODE_INHERIT
		foe.hp = 1.0
		foe.take_hit(9999.0, foe.global_position.x - 20.0)
		await wait(0.5)
		for k in 40:      # よみがえる敵・かたい敵は、くり返したたく
			if d.has_key() or not is_instance_valid(foe):
				break
			foe.take_hit(9999.0, foe.global_position.x + (20.0 if k % 2 else -20.0))
			await wait(0.5)
		if not d.has_key():
			ng.append([f, "たおしても鍵が出ない"])
			continue
		await wait(7.0)
		get_tree().paused = false
		await tele(d.global_position.x / 16.0 + side * 1.6, d.global_position.y / 16.0 - 0.1)
		await wait(0.3)
		for k in 3:
			print("KD ", f, " tap", k, " paused=", get_tree().paused, " floor=", p.is_on_floor(), " ts=", Engine.time_scale, " key=", d.has_key())
			await tap("interact", 0.1)
			await wait(2.0)
			if d.opened:
				break
		if not d.opened:
			ng.append([f, "鍵があるのに開かない", str(p.interact_target), p.state, get_tree().paused, p.global_position - d.global_position])
		got = await go.call(false)
		if got < 20.0:
			ng.append([f, "開いた扉を通れない", got])
		# 開けたあと・ボスをもう倒したセーブ・先のほうから
		var again := func() -> KeyDoor:
			d.name = "Old"
			var n: KeyDoor = load("res://scenes/props/key_door.tscn").instantiate()
			for v in ["key_id", "holder", "boss_id", "from_side"]:
				n.set(v, d.get(v))
			n.position = d.position
			d.get_parent().add_child(n)
			return n
		var n1: KeyDoor = again.call()
		if not n1.opened:
			ng.append([f, "開けたことを おぼえていない"])
		n1.free()
		Game.collected.erase(d.open_id())
		Game.collected.erase(d.key_id)
		Game.defeated_bosses.append(d.boss_id)
		n1 = again.call()
		if not n1.opened or d.boss_id == "":
			ng.append([f, "ボスを倒したセーブで とじている"])
		n1.free()
		Game.defeated_bosses.erase(d.boss_id)
		await tele(d.global_position.x / 16.0 - side * 1.8, d.global_position.y / 16.0 - 0.1)
		n1 = again.call()
		await wait(0.3)
		await tap("interact", 0.1)
		await wait(1.6)
		if not n1.opened:
			ng.append([f, "先のほうから開かない", p.interact_target])
	print("KEYDOOR NG=", ng)
	get_tree().quit()


# とびらのレバー：かべや とじた扉ごしの 剣・サブ武器・魔法では動かない。レバーの側からなら動く。lever_wall（NG=[] なら合格）
func lever_wall() -> void:
	RenderingServer.render_loop_enabled = false
	var ng := []
	# [ステージ, 反対側に立つ所, 向き, レバーの側に立つ所, 向き]
	for s in [["stage5_forge", Vector2(141.4, 28), 1, Vector2(153.4, 28), 1], ["stage5_forge", Vector2(138, 28), 1, Vector2(157.5, 28), -1]]:
		var p := await open_stage("res://scenes/levels/%s.tscn" % s[0], s[0])
		p._invincible = 9999.0
		for e in get_tree().get_nodes_in_group("enemies"):
			e.queue_free()
		var lever: Node = null
		for n in get_tree().current_scene.find_children("Lever*", "StaticBody2D", true, false):
			lever = n
		var stand := func(at: Vector2, side: int) -> void:
			p.global_position = at * 16.0 - Vector2(0, 0.1)
			p.velocity = Vector2.ZERO
			p.stamina = 999.0
			p._set_facing(side)
			await wait(0.12)
		var tried := []
		for id in Game.SUBWEAPONS:
			if id in ["torch", "mirror", "hookshot"]:
				continue
			await stand.call(s[1], s[2])
			Subs.use(p, id, 3, 20.0)
			await wait(1.0)
			tried.append(id)
			if lever._on:
				ng.append([s[0], id])
				lever._on = false
		for id in Game.SPELLS:
			await stand.call(s[1], s[2])
			Spells.cast(p, id, 20.0, 5)
			await wait(1.6)
			tried.append(id)
			if lever._on:
				ng.append([s[0], id])
				lever._on = false
		for k in 2:
			await stand.call(s[1], s[2])
			await tap(["attack", "heavy"][k] if InputMap.has_action(["attack", "heavy"][k]) else "attack", 0.1)
			await wait(1.0)
			if lever._on:
				ng.append([s[0], "剣"])
				lever._on = false
		if Game.collected.has(lever.gate_link):
			ng.append([s[0], "扉が開いた"])
		await stand.call(s[3], s[4])
		await tap("attack", 0.1)
		await wait(0.8)
		var sword: bool = lever._on
		if not sword:
			await stand.call(s[3], s[4])
			Subs.use(p, "bow", 1, 20.0)
			await wait(1.0)
		if not lever._on:
			ng.append([s[0], "レバーの側からも動かない"])
		print("LEVER ", s[0], " ためした=", tried.size(), " 剣で動く=", sword)
	print("LEVER NG=", ng)
	get_tree().quit()


## 第5ステージの仕かけ：動く床・つぶす機械・とけた鉄・水門・つり台・せり上がる溶岩・火山弾。引数で場面を1つだけ
func foundry() -> void:
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args()
	var only: String = args[1] if args.size() > 1 else ""
	var path := "res://scenes/levels/stage5_forge.tscn"
	var p := await open_stage(path, "forge")
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await wait(0.2)
	Game.vitality = 80
	p.hp = Game.max_hp()
	var hurt := func(x: float, y: float, secs: float) -> float:
		await tele(x, y)
		p.hp = Game.max_hp()
		var lost := 0.0
		for i in int(secs * 10.0):
			p._invincible = 0.0
			p.global_position.x = x * 16.0
			await wait(0.1)
			lost += Game.max_hp() - p.hp
			p.hp = Game.max_hp()
		p._invincible = 9999.0
		return lost
	if only in ["", "rain"]:
		await tele(8, 35.9)
		print("RAIN 開始地点 ", "OK" if await hurt.call(8.0, 35.9, 4.0) == 0.0 else "NG")
		print("RAIN 道 ", "OK" if await hurt.call(26.0, 30.9, 12.0) > 0.0 else "NG")
	if only in ["", "belt"]:
		await tele(83, 27.9)
		await wait(1.0)
		print("BELT ", "OK" if absf(p.global_position.x / 16.0 - 80.1) < 1.2 else "NG", " x=", p.global_position.x / 16.0)
		await tele(87.4, 27.9)
		Input.action_press("move_left")
		await wait(0.2)
		Input.action_release("move_left")
		await tele(77, 27.9)
		Input.action_press("move_right")
		await wait(1.0)
		Input.action_release("move_right")
		print("BELT さからって歩ける ", "OK" if p.global_position.x / 16.0 > 79.5 else "NG", " x=", p.global_position.x / 16.0)
	if only in ["", "press"]:
		print("PRESS 下 ", "OK" if await hurt.call(85.0, 27.9, 5.0) > 0.0 else "NG")
		print("PRESS となり ", "OK" if await hurt.call(82.2, 27.9, 5.0) == 0.0 else "NG")
	if only in ["", "pour"]:
		print("POUR 下 ", "OK" if await hurt.call(114.0, 69.9, 4.0) > 0.0 else "NG")
		print("POUR となり ", "OK" if await hurt.call(116.0, 69.9, 4.0) == 0.0 else "NG")
	if only in ["", "lake"]:
		print("LAKE 前は溶岩 ", "OK" if await hurt.call(35.0, 69.0, 2.0) > 0.0 else "NG")
		await tele(51.4, 61.9)
		p.facing = 1
		await tap("attack", 0.1)
		await wait(1.6)
		await _one_shot("foundry_lake1")
		await wait(4.0)
		await tele(35, 69.5)
		await wait(0.6)
		print("LAKE 固まる ", "OK" if p.is_on_floor() and absf(p.global_position.y / 16.0 - 70.0) < 0.2 and await hurt.call(35.0, 69.9, 2.0) == 0.0 else "NG", " y=", p.global_position.y / 16.0)
		await _one_shot("foundry_lake2")
		get_tree().change_scene_to_file(path)
		await wait(0.8)
		p = player()
		p._invincible = 9999.0
		await tele(35, 69.5)
		await wait(0.6)
		print("LAKE 読み直しても 固まったまま ", "OK" if absf(p.global_position.y / 16.0 - 70.0) < 0.2 else "NG")
	if only in ["", "ride"]:
		await tele(23, 107.9)
		var secs := 0.0
		while p.global_position.x / 16.0 < 115.5 and secs < 40.0:
			await wait(0.5)
			secs += 0.5
			if secs in [6.0, 12.0]:
				await _one_shot("foundry_ride%d" % int(secs))
		print("RIDE ", "OK" if p.global_position.x / 16.0 > 115.0 and absf(p.global_position.y / 16.0 - 108.0) < 0.3 else "NG", " x=", p.global_position.x / 16.0, " 秒=", secs)
		await tele(12, 107.9)
		await wait(12.0)
		var ride := get_tree().get_first_node_in_group("chain_ride") as Node2D
		print("RIDE もどってくる ", "OK" if ride.global_position.x / 16.0 < 24.0 else "NG")
	if only in ["", "rise"]:
		var lava: RisingLava
		for n in get_tree().root.find_children("*", "Area2D", true, false):
			if n is RisingLava:
				lava = n
		await tele(138, 107.9)
		await wait(1.0)
		print("RISE まだ しずか ", "OK" if lava.state == 0 else "NG")
		await tele(146.2, 107.9)
		await wait(0.3)
		var low := 9999.0
		var secs := 0.0
		p.hp = Game.max_hp()
		p._invincible = 0.0
		var shots := 0
		while secs < 60.0 and not (p.is_on_floor() and p.global_position.x / 16.0 > 157.5 and p.global_position.y / 16.0 < 36.5):
			var row := p.global_position.y / 16.0          # 次の足場へ とぶ（二段ジャンプ）
			var right: bool = p.global_position.x / 16.0 < 150.5 or row < 40.5
			var dir := "move_right" if right else "move_left"
			Input.action_press(dir)
			await tap("jump", 0.2)
			await wait(0.12)
			await tap("jump", 0.25)
			var t := 0.0
			while t < 0.6:
				await wait(0.05)
				t += 0.05
				var x := p.global_position.x / 16.0
				if row > 40.5 and ((right and x > 153.0) or (not right and x < 147.4)):
					Input.action_release(dir)
				if t > 0.1 and p.is_on_floor():
					break
			Input.action_release(dir)
			await wait(0.08)
			secs += 0.6 + t
			low = minf(low, lava.global_position.y - lava.level - p.global_position.y)
			if secs > 6.0 and shots == 0 or secs > 14.0 and shots == 1:
				shots += 1
				await _one_shot("foundry_rise%d" % shots)
		print("RISE 登りきる ", "OK" if p.global_position.y / 16.0 < 36.5 else "NG", " 秒=%.1f 溶岩との はなれ（最小）=%d 受けたダメージ=%d 状態=%d" % [secs, low, Game.max_hp() - p.hp, lava.state])
		await wait(0.5)
		print("RISE 終わる ", "OK" if lava.state == 2 else "NG")
	if only in ["", "still"]:
		await tele(146.2, 107.9)
		p._invincible = 0.0
		await wait(6.0)
		print("RISE 立っていると やられる ", "OK" if p.hp < Game.max_hp() else "NG")
	get_tree().quit()


## 第6ステージの仕かけ：雪玉・うすい氷と冷たい水・吹き上げる風・横風。引数で場面を1つだけ
func snowmount() -> void:
	RenderingServer.render_loop_enabled = false
	var only: String = OS.get_cmdline_user_args()[1]
	var p := await open_stage("res://scenes/levels/stage6_tomb.tscn", "tomb")
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	Game.vitality = 80
	p.hp = Game.max_hp()
	if only == "ball":
		await tele(30, 143.9)
		p._invincible = 0.0
		for i in 90:
			await wait(0.1)
			var near := false
			for b in (get_tree().get_first_node_in_group("snowballs") as Snowball)._balls:
				near = near or b.global_position.x - p.global_position.x < 60.0
			if near:
				break
		await _one_shot("snow_ball")
		await wait(5.0)
		print("BALL 当たる ", "OK" if p.hp < Game.max_hp() else "NG")
		p._invincible = 9999.0
		await tele(9, 149.9)
		await wait(4.0)
		var ball := get_tree().get_first_node_in_group("snowballs") as Snowball
		var far := 9999.0
		for i in 100:
			await wait(0.1)
			for b in ball._balls:
				far = minf(far, b.global_position.x / 16.0)
				if b.gone <= 0.0 and i == 60:
					b.take_hit(1.0, 0.0)
		print("BALL ころがる ", "OK" if far < 25.0 and far > 14.5 else "NG", " いちばん左=", far)
	if only == "ice":
		await tele(78, 137.5)
		p._invincible = 0.0
		await wait(1.0)
		await _one_shot("snow_ice")
		await wait(4.0)
		print("ICE われて 冷たい ", "OK" if p.hp < Game.max_hp() and p.is_swimming() else "NG")
	if only == "wind":
		var way := [[124, 137.9, "move_right", 130.0, 118.0], [131, 117.9, "move_left", 125.0, 102.0], [123, 101.9, "move_left", 117.0, 84.0], [63, 83.9, "move_right", 70.0, 58.0]]
		for w in way:
			await tele(w[0], w[1])
			p._invincible = 9999.0
			await wait(3.6)
			await _one_shot("snow_wind%d" % way.find(w))
			Input.action_press(w[2])
			for i in 40:
				await wait(0.05)
				if absf(p.global_position.x / 16.0 - w[3]) < 0.6:
					break
			Input.action_release(w[2])
			await wait(1.0)
			print("WIND ", w[0], " ", "OK" if p.global_position.y / 16.0 < w[4] + 0.6 else "NG", " ", p.global_position / 16.0)
	if only == "gust":
		for c in [[107.4, true], [113.6, false]]:
			await tele(c[0], 83.9)
			await wait(0.3)
			var x := p.global_position.x
			var far := 0.0
			for i in 70:
				await wait(0.1)
				far = maxf(far, p.global_position.x - x)
				if i == 35 and c[1]:
					await _one_shot("snow_gust")
			print("GUST ", "岩の手前" if c[1] else "岩のかげ", " ", "OK" if (far > 20.0) == c[1] else "NG", " 動いた=", far)
	get_tree().quit()


## 第3ステージの水の仕かけ：水がへる・水門が開く・いかだで てっぺんへ・セーブに残る。引数 swim／drain／raft
func waterworks() -> void:
	RenderingServer.render_loop_enabled = false
	var only: String = OS.get_cmdline_user_args()[1]
	var path := "res://scenes/levels/stage3_dungeon.tscn"
	if only == "raft":
		Game.new_game()
	var p := await open_stage(path, "dungeon")
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var w := get_tree().get_first_node_in_group("water_level") as WaterLevel
	if only == "swim":
		await tele(57, 50.9)
		Input.action_press("move_right")
		var t := 0.0
		var low := 0.0
		while t < 40.0 and p.global_position.x / 16.0 < 121.0:
			await tap("jump", 0.1)
			await wait(0.25)
			t += 0.35
			low = maxf(low, p.global_position.y / 16.0)
			if t > 9.0 and t < 9.4:
				await _one_shot("water_swim")
		Input.action_release("move_right")
		await wait(0.5)
		print("WATER 泳いで東へ ", "OK" if p.global_position.x / 16.0 > 120.5 and absf(p.global_position.y / 16.0 - 51.0) < 0.6 else "NG", " 秒=%.1f 深さ=%.1f %s" % [t, low, p.global_position / 16.0])
		await tele(30, 84.0)
		await wait(0.3)
		await tele(61.5, 85.0)
		Input.action_press("move_left")
		await wait(1.5)
		Input.action_release("move_left")
		print("WATER 水の下の門は とじている ", "OK" if p.global_position.x / 16.0 > 59.9 else "NG")
	if only == "drain":
		await tele(155.2, 50.9)
		p.facing = 1
		await tap("attack", 0.1)
		await wait(6.0)
		print("WATER レバー1 ", "OK" if absf(w.level / 16.0 - 88.0) < 0.1 else "NG", " ", w.level / 16.0)
		await tele(64, 88.6)
		await _one_shot("water_low")
		Input.action_press("move_left")
		for i in 12:
			await tap("jump", 0.1)
			await wait(0.25)
		Input.action_release("move_left")
		await wait(0.5)
		print("WATER 西の広間へ ", "OK" if p.global_position.x / 16.0 < 59.0 and absf(p.global_position.y / 16.0 - 86.0) < 0.6 else "NG", " ", p.global_position / 16.0)
		await tele(8.9, 85.9)
		p.facing = -1
		await tap("attack", 0.1)
		await wait(5.0)
		print("WATER レバー2 ", "OK" if absf(w.level / 16.0 - 116.0) < 0.1 else "NG", " ", w.level / 16.0)
		await tele(13.5, 50.9)
		await wait(0.5)
		print("WATER 近道は まだ ", "OK" if p.global_position.y / 16.0 < 51.5 else "NG")
		await tele(10.6, 58.9)
		p.facing = 1
		await tap("attack", 0.1)
		await wait(1.0)
		await tele(13.5, 50.5)
		await wait(1.0)
		print("WATER 近道が開く ", "OK" if p.global_position.y / 16.0 > 52.0 else "NG")
		get_tree().change_scene_to_file(path)
		await wait(0.8)
		w = get_tree().get_first_node_in_group("water_level") as WaterLevel
		print("WATER セーブに残る ", "OK" if absf(w.level / 16.0 - 116.0) < 0.1 else "NG")
	if only == "raft":
		Game.collected.append_array(["dungeon_water_1", "dungeon_water_2"])
		get_tree().change_scene_to_file(path)
		await wait(0.8)
		p = player()
		p._invincible = 9999.0
		for e in get_tree().get_nodes_in_group("enemies"):
			e.queue_free()
		w = get_tree().get_first_node_in_group("water_level") as WaterLevel
		await tele(80.8, 113.9)
		p.facing = -1
		await _one_shot("water_raft0")
		await tap("attack", 0.1)
		await wait(0.4)
		Input.action_press("move_right")
		await tap("jump", 0.3)
		await wait(0.5)
		Input.action_release("move_right")
		var t := 0.0
		while w.level > w.raised + 1.0 and t < 60.0:
			await wait(0.5)
			t += 0.5
			if t in [6.0, 14.0]:
				await _one_shot("water_raft%d" % int(t))
		print("WATER いかだ ", "OK" if absf(p.global_position.y - (w.level - 5.0)) < 3.0 and p.is_on_floor() else "NG", " 秒=", t, " ", p.global_position / 16.0)
		Input.action_press("move_right")
		for i in 40:
			await tap("jump", 0.1)
			await wait(0.25)
			if p.global_position.x / 16.0 > 121.0:
				break
		Input.action_release("move_right")
		await wait(0.5)
		print("WATER てっぺんへ ", "OK" if p.global_position.x / 16.0 > 120.5 and absf(p.global_position.y / 16.0 - 24.0) < 0.6 else "NG", " ", p.global_position / 16.0)
		await wait(20.0)
		print("WATER もとへもどる ", "OK" if absf(w.level / 16.0 - 116.0) < 0.1 else "NG", " ", w.level / 16.0)
	get_tree().quit()


## 森の こわれた橋：走って 穴をとびこえれば渡れるか、割れた板で止まると落ちるか、カラスが枝に止まっているか
## 坂の岩：ころがり出す所が画面に映っている間は 出ない。坂の下では ちゃんと ころがってくる
func boulder_play() -> void:
	RenderingServer.render_loop_enabled = false
	var p := await open_stage("res://scenes/levels/stage1_forest.tscn", "forest")
	p._invincible = 9999.0
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var s: Snowball = get_tree().get_first_node_in_group("snowballs")
	for q in [[524, 50, true], [559, 40, true], [568, 38, true], [574, 34.5, false], [581, 33, false], [594, 33, false]]:
		for b in s._balls:          # 前の場所の岩に 押されて 立つ所がずれないように
			b.queue_free()
		await tele(q[0], q[1])
		var n := 0
		var low := 0.0
		for i in 60 * 14:
			await get_tree().physics_frame
			for b in s._balls:
				if is_instance_valid(b) and not b.has_meta("seen"):
					b.set_meta("seen", true)
					n += 1 if i > 60 else 0
				if is_instance_valid(b):
					low = minf(low, b.position.x)
		print("BOULDER 列", q[0], " ", "OK" if (n > 0) == q[2] else "NG", " 出た数=", n, " ころがった遠さ=", snappedf(low / 16.0, 0.1))
	get_tree().quit()

## くずれた穴（地下の坑道の出入り口）：岩だなを つたって、下から地上へ登れるか。3か所
func cave_play() -> void:
	RenderingServer.render_loop_enabled = false
	var p := await open_stage("res://scenes/levels/stage1_forest.tscn", "forest")
	p._invincible = 9999.0
	Game.skills = []
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	for q in [["入り口", 648, false, 652.0]]:
		var at := func(x: float) -> float: return q[1] + (9.0 - x if q[2] else x)
		await tele(at.call(3.0), 48.9)
		await wait(0.5)
		var rows := [46.0, 43.0, 40.0]
		var to := [4.7, 2.4, 5.9]
		var n := 0
		var tries := 0
		for i in 1500:
			await get_tree().physics_frame
			var x := p.global_position.x / 16.0
			var y := p.global_position.y / 16.0
			if p.is_on_floor():
				var on := 0
				for k in rows.size():
					if y < rows[k] + 0.6:
						on = k + 1
				n = on
				if n == 3:
					break
			var goal: float = at.call(to[n] if n < 3 else 7.0)
			for d in [["move_right", goal > x + 0.25], ["move_left", goal < x - 0.25]]:
				if d[1]:
					Input.action_press(d[0])
				else:
					Input.action_release(d[0])
			if p.is_on_floor() and i % 50 == 20:
				tries += 1
				Input.action_press("jump")
			elif i % 50 == 45:
				Input.action_release("jump")
		for d in ["move_right", "move_left", "jump"]:
			Input.action_release(d)
		var side := 0                       # 上のたなの出口から 外へ、また中へ
		if n == 3:
			await _walk_to(p, at.call(7.5))
			tap("interact", 0.1)
			await wait(2.2)
			side += 1 if absf(p.global_position.x / 16.0 - q[3]) < 1.5 and p.global_position.y / 16.0 < 34.6 else 0
			tap("interact", 0.1)
			await wait(2.2)
			side += 1 if absf(p.global_position.x / 16.0 - at.call(7.5)) < 2.0 and p.global_position.y / 16.0 > 38.0 else 0
		print("CAVE ", q[0], " ", "OK" if n == 3 and side == 2 else "NG", " のぼった段=", n, " 出入り=", side, " とんだ回数=", tries, " ", p.global_position / 16.0)
	var caves := get_tree().get_nodes_in_group("side_ways").filter(func(w): return String(w.way_id).begins_with("cave"))
	print("CAVE 入口は1つ ", "OK" if caves.size() == 2 else "NG", " ", caves.size())
	for q in [["西のはし", 603.5, 600.0], ["東のはし", 756.5, 760.0]]:      # 両はしの宝箱。その先は 行き止まり
		await tele(q[1], 48.9)
		await wait(0.5)
		var had := Game.collected.size()
		tap("interact", 0.1)
		await wait(2.5)
		get_tree().paused = false
		await wait(2.5)
		print("CAVE ", q[0], " 宝箱 ", "OK" if Game.collected.size() > had else "NG", " ", Game.collected.slice(had))
		Input.action_press("move_right" if q[2] > q[1] else "move_left")
		await wait(2.0)
		Input.action_release("move_right")
		Input.action_release("move_left")
		print("CAVE ", q[0], " 行き止まり ", "OK" if absf(p.global_position.x / 16.0 - q[1]) < 3.5 else "NG", " ", p.global_position / 16.0)
	get_tree().quit()

func _walk_to(p: Player, x: float) -> void:
	for i in 3000:
		var d := x - p.global_position.x / 16.0
		if absf(d) < 0.3:
			break
		Input.action_press("move_right" if d > 0 else "move_left")
		Input.action_release("move_left" if d > 0 else "move_right")
		await get_tree().physics_frame
	Input.action_release("move_right")
	Input.action_release("move_left")
	await wait(0.2)

## _walk_to と同じ。壁に当たったら とんで、崖の端につかまって よじ登る
func _climb_to(p: Player, x: float) -> void:
	var way := "move_right" if x > p.global_position.x / 16.0 else "move_left"
	var at := p.global_position.x
	for k in 60:
		if OS.has_environment("DBG"): print("CL ", k, " ", p.global_position / 16.0, " ", p.state, " ", p.is_on_floor())
		if absf(x - p.global_position.x / 16.0) < 0.5 or (x > p.global_position.x / 16.0) != (way == "move_right"):
			break
		hold(way, true)
		for w in 30:
			await get_tree().physics_frame
			if absf(x - p.global_position.x / 16.0) < 0.3: break
		if absf(p.global_position.x - at) < 6.0 and p.is_on_floor():      # 進めない：少しさがって とぶ
			hold(way, false)
			tap("move_left" if way == "move_right" else "move_right", 0.15)
			await wait(0.3)
			hold(way, true)
			await tap("jump", 0.35)
			await wait(0.3)
			if p.state == Player.State.LEDGE:
				await tap("jump", 0.1)
			await wait(1.0)
		at = p.global_position.x
	hold(way, false)
	await _walk_to(p, x)

## 丘へのびる小道：入口から入り、丘の向こうの谷を歩いて、先の出口から出る。もどりも
func hill_play() -> void:
	RenderingServer.render_loop_enabled = false
	var p := await open_stage("res://scenes/levels/stage1_forest.tscn", "forest")
	p._invincible = 9999.0
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await tele(322, 55.9)
	for q in [["入る", 322.5, 1233.0], ["もどる", 1233.0, 322.5]]:
		await _walk_to(p, q[1])
		p._invincible = 0.0
		tap("interact", 0.1)
		await wait(2.2)
		var x := p.global_position.x / 16.0
		print("HILL ", q[0], " ", "OK" if absf(x - q[2]) < 1.5 and p.is_on_floor() and p.controllable and p._invincible == 0.0 else "NG", " ", p.global_position / 16.0, " カメラ=", p.camera.limit_left / 16, "〜", p.camera.limit_right / 16)
		if q[0] == "入る":                       # いちばん奥の宝箱
			p._invincible = 9999.0
			var had := Game.collected.size()
			await _walk_to(p, 1302.5)
			tap("interact", 0.1)
			await wait(1.5)
			print("HILL 奥の宝箱 ", "OK" if Game.collected.size() > had else "NG", " ", Game.collected.slice(had))
			get_tree().paused = false
			await wait(3.0)
			await _walk_to(p, 1306.0)
			print("HILL 奥は行き止まり ", "OK" if p.interact_target == null or not p.interact_target is SideWay else "NG")
	var out := get_tree().get_nodes_in_group("side_ways").filter(func(w): return w.view.has_area() or w.target.begins_with("hill"))
	print("HILL 橋は飛ばせない ", "OK" if out.size() == 2 and out.all(func(w): return w.global_position.x < 342 * 16 or w.global_position.x > 1228 * 16) else "NG")
	get_tree().quit()

func bridge_play() -> void:
	RenderingServer.render_loop_enabled = false
	var p := await open_stage("res://scenes/levels/stage1_forest.tscn", "forest")
	p._invincible = 9999.0
	Game.skills = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is FaceCrow and absf(e.global_position.x / 16.0 - 501.0) < 2.0:
			print("BRIDGE カラスは枝の上 ", "OK" if absf(e.global_position.y + 27.0 - 50.0 * 16.0) > 60.0 else "NG", " ", e.global_position / 16.0)
	await tele(478, 49.9)
	Input.action_press("move_right")
	var jumped := 0
	for i in 400:
		await get_tree().physics_frame
		var x := p.global_position.x / 16.0
		if p.is_on_floor() and (jumped == 0 and x > 482.2 or jumped == 1 and x > 492.2):
			jumped += 1
			tap("jump", 0.12)
		if x > 499.0 or p.global_position.y / 16.0 > 53.0:
			break
	Input.action_release("move_right")
	print("BRIDGE 走って渡る ", "OK" if p.global_position.x / 16.0 > 498.0 and p.global_position.y / 16.0 < 51.0 else "NG", " ", p.global_position / 16.0)
	await tele(482, 49.9)
	await wait(2.0)
	print("BRIDGE 止まると落ちる ", "OK" if p.global_position.y / 16.0 > 58.0 else "NG", " ", p.global_position / 16.0)
	get_tree().quit()


func shot_now(n: String) -> void:
	RenderingServer.render_loop_enabled = true      # 写真の時だけ描く（--fixed-fps が要る）
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % n)
	RenderingServer.render_loop_enabled = false


## 石の橋の おわりの「下ろす木の橋」：とんでも渡れない・落ちたら手前に戻る・矢立て・的を弓でうつと下りる・下りたままになる
func drop_bridge() -> void:
	var shot := OS.get_cmdline_user_args().has("photo")
	RenderingServer.render_loop_enabled = false
	var p := await open_stage("res://scenes/levels/stage1_forest.tscn", "forest")
	Game.skills = []
	Game.collected.erase("forest_drop_bridge")
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var b: Node2D = get_tree().get_first_node_in_group("drop_bridges")
	b._set_down(false)
	var sw: Node2D = get_tree().get_first_node_in_group("bow_switches")
	sw._on = false
	sw._look()
	var far := 0.0
	for way in (0 if shot else 3):      # 走ってジャンプ・ダッシュしてジャンプ・ダッシュ→ジャンプ→回避
		await tele(899, 33.9)
		p.hp = Game.max_hp()
		p.stamina = 100.0
		Input.action_press("move_right")
		if way > 0:
			Input.action_press("dash")
		var x0 := 0.0
		for i in 200:
			await get_tree().physics_frame
			if x0 == 0.0 and p.global_position.x > 909.7 * 16.0:
				x0 = 1.0
				tap("jump", 0.3)
			if way == 2 and x0 == 1.0 and p.global_position.x > 915.0 * 16.0:
				x0 = 2.0
				tap("roll", 0.1)
			if x0 > 0.0:
				far = maxf(far, p.global_position.x / 16.0)
				if b._back: break
		Input.action_release("move_right")
		Input.action_release("dash")
		await wait(1.2)
		print("DROP とんでも渡れない ", way, " ", "OK" if p.global_position.x < 910 * 16.0 and p.is_on_floor() else "NG", " とどいた列=", far, " 今=", p.global_position / 16.0, " 体力=", p.hp)
	Game.materials["arrow_bone"] = 0
	var st: Node = null
	for n in get_tree().get_nodes_in_group("drop_bridges")[0].get_parent().get_children():
		if n.name.begins_with("ArrowStand"): st = n
	Game.subs.erase("bow")
	st.interact(p)
	print("DROP 弓なし ", "OK" if Game.material_count("arrow_bone") == 0 else "NG")
	Game.subs["bow"] = 1
	Game.sub_equipped = "bow"
	st.interact(p)
	print("DROP 矢立て ", "OK" if Game.material_count("arrow_bone") == 10 else "NG")
	for x in ([909.4] if shot else [908.0, 908.8, 909.4]):
		sw._on = false
		sw._look()
		b._set_down(false)
		Game.collected.erase("forest_drop_bridge")
		await tele(x, 33.9)
		p.facing = 1
		if shot and x > 909.0:
			await wait(0.8)
			await shot_now("drop_up")
		tap("sub", 0.05)
		await wait(1.9)
		if shot and x > 909.0:
			await shot_now("drop_mid")
		print("DROP 矢が当たる 列", x, " ", "OK" if sw.is_on() else "NG", " 的まで=", sw.global_position.x - x * 16.0)
		await wait(2.0)
		if b.is_down() and shot: await shot_now("drop_down")
	Input.action_press("move_right")
	await wait(3.2)
	Input.action_release("move_right")
	print("DROP 渡る ", "OK" if p.global_position.x > 922 * 16.0 and absf(p.global_position.y / 16.0 - 34.0) < 1.5 else "NG", " ", p.global_position / 16.0, " セーブ=", Game.collected.has("forest_drop_bridge"))
	get_tree().quit()


## 森の道：はじまりから 霧の門まで、右を押したまま（つまったらジャンプ）で歩いて行けるか。鍵の扉がしまっていれば止まるか
func road_walk() -> void:
	RenderingServer.render_loop_enabled = false
	var p := await open_stage("res://scenes/levels/stage1_forest.tscn", "forest")
	p._invincible = 9999.0
	for b in get_tree().get_nodes_in_group("drop_bridges"):     # 的を弓でうったあと
		b._set_down(true)
	for w in get_tree().get_nodes_in_group("thorn_walls"):      # 骨の剣で切ったあと
		w.queue_free()
	Game.skills = []
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await tele(8, 63.9)
	Input.action_press("move_right")
	var best := 0.0
	var still := 0
	var jumps := []
	for i in 14000:
		await get_tree().physics_frame
		var x := p.global_position.x / 16.0
		if x > best + 0.02:
			best = x
			still = 0
		else:
			still += 1
		if p.is_on_floor() and (still > 12 and still % 40 == 13 or absf(x - 482.4) < 0.4 or absf(x - 492.4) < 0.4):
			if still > 12:
				jumps.append(snappedf(x, 0.1))
			tap("jump", 0.3)
		if still > 400 or x > 1163.0:
			break
	print("ROAD 鍵の扉まで ", "OK" if absf(best - 1157.5) < 1.6 else "NG", " ", p.global_position / 16.0, " つまってジャンプした所=", jumps)
	await tele(1154, 14)
	for i in 200:
		await get_tree().physics_frame
	print("ROAD 外門の上は こえられない ", "OK" if p.global_position.x / 16.0 < 1159.0 else "NG", " ", p.global_position / 16.0)
	Input.action_release("move_right")
	get_tree().quit()


## 森の枝：木の上の道を 枝から枝へ とんで行けるか（二段ジャンプなし）。↓ で枝から降りられるか
func bough_play() -> void:
	RenderingServer.render_loop_enabled = false
	var p := await open_stage("res://scenes/levels/stage1_forest.tscn", "forest")
	p._invincible = 9999.0
	Game.skills = []
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	for b in [[230.6, 59.9, 236, 241, 58], [238.6, 57.9, 244, 249, 56], [246.6, 55.9, 252, 257, 54], [254.6, 53.9, 260, 265, 53], [262.6, 52.9, 268, 273, 51], [270.6, 50.9, 276, 281, 52], [278.6, 51.9, 284, 289, 51], [286.6, 50.9, 291, 297, 50]]:
		await tele(b[0], b[1])
		var on := p.is_on_floor()
		Input.action_press("move_right")
		var up := false
		for i in 160:
			await get_tree().physics_frame
			if not up and p.global_position.x / 16.0 > b[0] + 1.6:
				up = true
				tap("jump", 0.35)
			if up and p.is_on_floor() and p.global_position.x / 16.0 > b[2]:
				break
		Input.action_release("move_right")
		await wait(0.2)
		print("BOUGH ", b, " ", "OK" if on and absf(p.global_position.y / 16.0 - b[4]) < 0.6 else "NG", " ", p.global_position / 16.0)
	await tele(282, 51.9)
	Input.action_press("ui_down")
	await wait(1.4)
	Input.action_release("ui_down")
	print("BOUGH 下に降りる ", "OK" if p.global_position.y / 16.0 > 58.0 else "NG", " ", p.global_position / 16.0)
	get_tree().quit()


# 立体の絵の道具（tools/art3d）へわたす、ステージの形と飾りの場所。dump3d <ステージ> → /tmp/shots/d3_<ステージ>.json
func dump3d() -> void:
	var f: String = OS.get_cmdline_user_args()[1]
	var level: Node = load("res://scenes/levels/%s.tscn" % f).instantiate()
	var cells := func(n: String) -> Array: return Array(level.get_node(n).get_used_cells()).map(func(c): return [c.x, c.y])
	var out := {"ground": cells.call("Ground"), "back": cells.call("BackWall"), "shapes": [], "roads": [], "props": []}
	for n in level.get_node("NaturalGround").get_children() if level.has_node("NaturalGround") else []:
		if n is CollisionPolygon2D:
			out.shapes.append(Array(n.polygon).map(func(v): return [v.x, v.y]))
		elif str(n.name).begins_with("Road") and n is Polygon2D:
			out.roads.append(Array(n.polygon).map(func(v): return [v.x, v.y]))
	for g in ["Props", "Checkpoints", "Hazards"]:
		for n in level.get_node(g).get_children():
			if n is Node2D:
				var t: String = n.texture.resource_path.get_file().get_basename() if n is Sprite2D else n.scene_file_path.get_file().get_basename()
				out.props.append({"g": g, "n": str(n.name), "t": t, "x": n.position.x, "y": n.position.y, "sx": n.scale.x, "sy": n.scale.y, "f": n is Sprite2D and n.flip_h, "z": n.z_index, "h": n.texture.get_height() if n is Sprite2D else 0})
	FileAccess.open("/tmp/shots/d3_%s.json" % f, FileAccess.WRITE).store_string(JSON.stringify(out))
	level.free()
	get_tree().quit()


## 新しい第2ステージを、橋から 城門の巻き上げ機まで 通しで歩く（敵は消す）。gate_play [どこから 0〜4]
func gate_play() -> void:
	RenderingServer.render_loop_enabled = false
	var p := await open_stage("res://scenes/levels/stage2_castle.tscn", "castle")
	Game.skills = []
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var from := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 0
	var say := func(what: String, ok: bool) -> void: print("GATE2 ", what, " ", "OK" if ok else "NG", " ", (p.global_position / 16.0).snappedf(0.1), " カメラ=", p.camera.limit_left / 16, "〜", p.camera.limit_right / 16)
	var near := func(x: float, y: float) -> bool: return absf(p.global_position.x / 16.0 - x) < 1.6 and absf(p.global_position.y / 16.0 - y) < 1.6
	if from == 0:
		say.call("橋のかがり火から始まる", near.call(8, 30))
		await _walk_to(p, 84)
		tap("interact", 0.1)
		await wait(1.0)
		say.call("門は開かない", near.call(84, 30) and not Game.collected.has("castle_gate_open"))
		await _walk_to(p, 117.5)
		tap("interact", 0.1)
		await wait(2.2)
		say.call("横の小道へ", near.call(132.5, 30))
		await _walk_to(p, 247.5)
		say.call("草むらを ぬける", near.call(247.5, 30))
		tap("interact", 0.1)
		await wait(2.2)
		say.call("洞窟へ", near.call(261.5, 30))
		await _walk_to(p, 270.5)
		tap("interact", 0.1)
		await wait(1.5)
		get_tree().paused = false
		say.call("松明の宝箱", Game.sub_level("torch") > 0)
	elif from == 1:
		for z: LampDoor in get_tree().get_nodes_in_group("lamp_doors"):        # 扉は gate_play 7 で確かめる
			z._open()
		await tele(262, 29.9)
		for x in [330]:
			await _walk_to(p, x)
		await _climb_to(p, 378)
		say.call("大きな ほらの岩山", near.call(378, 44))
		for x in [400, 430, 450]:
			await _walk_to(p, x)
		say.call("2つめの かがり火まで", near.call(450, 62))
		await _walk_to(p, 508)
		await wait(1.0)
		say.call("1つめの たて穴", near.call(508, 78))
		await _walk_to(p, 449)
		await wait(1.0)
		await _walk_to(p, 444)
		await wait(1.0)
		say.call("2つめの たて穴", absf(p.global_position.y / 16.0 - 92.0) < 1.0)
		await _walk_to(p, 432)
		say.call("西のはしの宝", near.call(432, 92))
		await _climb_to(p, 516)
		say.call("扉の手前の岩山", near.call(516, 91))
		await _walk_to(p, 560)
		say.call("秘密の地下道", near.call(560, 100))
		await _climb_to(p, 455)
		say.call("もどれる（扉の向こうから たて穴の下まで）", p.global_position.x / 16.0 < 456.0)
		await tele(390, 51.9)
		await _climb_to(p, 360)
		say.call("岩山を もどれる", p.global_position.x / 16.0 < 361.0)
	elif from == 7:        # 洞窟の仕かけ：追ってくる大岩・つらら石・三つの照明の扉
		p._invincible = 0.0
		await tele(466, 61.9)
		Game.subs = {"torch": 1}
		Game.sub_equipped = "torch"
		Game.mp = Game.max_mp()
		await tap("sub")
		await wait(0.6)
		var snapped_ := false
		var rock: ChaseBoulder = null
		for n in get_tree().current_scene.get_node("Hazards").get_children():
			if n is ChaseBoulder: rock = n
		var hp := p.hp
		hold("move_right", true)
		while p.global_position.x < 501.5 * 16.0 and rock.state < 3:
			await get_tree().physics_frame
			if not snapped_ and p.global_position.x > 491.0 * 16.0:
				snapped_ = true
				await _one_shot("cave_boulder")
		hold("move_right", false)
		say.call("走れば 大岩から逃げきれる（岩まで %d）" % int(p.global_position.x - rock._pic.global_position.x), p.hp == hp and rock.state == 2)
		for k in 300:
			await get_tree().physics_frame
			if rock.state == 3: break
		say.call("大岩は たて穴で くだける %.0f,%.0f" % [rock._pic.global_position.x / 16.0, rock._pic.global_position.y / 16.0], rock.state == 3 and rock._pic.global_position.y > 74.0 * 16.0)
		p.hp = Game.max_hp()
		Game.reload_level()
		await wait(1.5)
		p = player()
		p._invincible = 0.0
		for n in get_tree().get_nodes_in_group("enemies"): n.queue_free()
		for n in get_tree().current_scene.get_node("Hazards").get_children():
			if n is ChaseBoulder: rock = n
		p.global_position = Vector2(470, 61.9) * 16.0
		await wait(0.5)
		await _walk_to(p, 474.5)
		await wait(3.0)
		print("GATE2 止まっていると 大岩に当たる ", "OK" if p.hp < Game.max_hp() else "NG", " ", p.hp)
		p.hp = Game.max_hp()
		p.global_position = Vector2(385.5, 51.9) * 16.0
		await wait(1.0)
		await _walk_to(p, 388.3)
		await wait(2.0)
		print("GATE2 つらら石が落ちる ", "OK" if p.hp < Game.max_hp() else "NG", " ", p.hp)
		p.hp = Game.max_hp()
		p._invincible = 9999.0
		Game.mp = Game.max_mp()
		if not p.tools.torch_lit: await tap("sub")
		p.global_position = Vector2(374.3, 48.9) * 16.0
		p.camera.reset_smoothing()
		await wait(0.6)
		await _one_shot("cave_rock")
		p.global_position = Vector2(526, 97.9) * 16.0
		p.camera.reset_smoothing()
		await wait(0.4)
		tap("move_right", 1.0)
		await wait(1.2)
		print("GATE2 扉は しまっている ", "OK" if p.global_position.x / 16.0 < 530.5 else "NG", " ", p.global_position / 16.0)
		for l: FireStand in get_tree().get_nodes_in_group("fire_stands"):
			if l.stand_id in ["castle_lamp_502_95", "castle_lamp_516_90", "castle_lamp_526_97"]:
				l.light_up()
				await wait(0.3)
		await _one_shot("cave_door")
		await wait(3.0)
		await _walk_to(p, 536)
		print("GATE2 三つ灯すと 扉が開く ", "OK" if absf(p.global_position.x / 16.0 - 536.0) < 1.0 and Game.collected.has("castle_lamp_door") else "NG")
	elif from == 2:
		await tele(560, 99.9)
		for q in [[645, 91], [700, 82], [790, 70], [821, 70]]:
			await _walk_to(p, q[0])
			say.call("城の中 %d" % q[0], near.call(q[0], q[1]))
	elif from == 3:
		await tele(821.5, 69.9)
		for i in 9:
			var to := 825.5 if i % 2 == 0 else 817.5
			for k in 5:
				if absf(p.global_position.y / 16.0 - (67 - i * 3)) < 0.4:
					break
				await _walk_to(p, 820.5 if i == 0 else 820.7 if i % 2 == 0 else 823.3)
				hold("move_right" if to > 821 else "move_left", true)
				await tap("jump", 0.35)
				for w in 16:                     # ふちに つかまったら そのまま よじ登る
					await wait(0.1)
					if p.is_on_floor() and absf(p.global_position.y / 16.0 - (67 - i * 3)) < 0.4:
						break
				hold("move_right", false)
				hold("move_left", false)
				await wait(0.3)
		say.call("塔を のぼる", absf(p.global_position.y / 16.0 - 43.0) < 1.0)
		await _walk_to(p, 874)
		say.call("巻き上げ機", near.call(874, 30))
		tap("interact", 0.1)
		await wait(5.5)
		say.call("門が上がる", Game.collected.has("castle_gate_open"))
		await _walk_to(p, 885)
		tap("interact", 0.1)
		await wait(2.2)
		say.call("門から 橋へ", near.call(84, 30))
		tap("interact", 0.1)
		await wait(2.2)
		say.call("橋から 城へ", near.call(885, 30))
	elif from == 6:        # たて穴を 崖つかまりで登り返す（岩だな1つずつ）。とちゅうで説明も出る
		for q in [["1の下→岩だな", 508, 77.9, 507.6, 502, 72], ["1の岩だな→上", 503, 71.9, 502, 498, 66], ["2の下→岩だな", 443, 91.9, 445.4, 450, 86], ["2の岩だな→上", 448.5, 85.9, 450, 454, 80]]:
			await tele(q[1], q[2])
			await wait(0.4)
			for k in 4:
				if absf(p.global_position.y / 16.0 - q[5]) < 0.4:
					break
				await _walk_to(p, q[3])
				var go := "move_right" if q[4] > q[3] else "move_left"
				hold(go, true)
				await tap("jump", 0.35)
				for w in 20:
					await wait(0.1)
					if p.is_on_floor() and absf(p.global_position.y / 16.0 - q[5]) < 0.4:
						break
				hold(go, false)
				await wait(0.3)
				say.call("　%d回め" % (k + 1), true)
			await _walk_to(p, q[4])
			say.call("たて穴 " + q[0], absf(p.global_position.y / 16.0 - q[5]) < 0.6)
		Tutor.quiet = false
		Game.collected.erase("tip_ledge")
		await tele(503, 71.9)
		await wait(4.0)
		say.call("崖つかまりの説明が出る", Game.collected.has("tip_ledge"))
		get_tree().paused = false
	elif from == 5:        # 全部の かがり火：休んだ後に出る所で、立てて 左右に歩けて 火を調べられる
		var told := func(n: String, ok: bool) -> void: print("GATE2 ", n, " ", "OK" if ok else "NG")
		for id in ["castle_1", "castle_2", "castle_3"]:
			Game.checkpoint_id = id
			Game.reload_level()
			await wait(1.5)
			p = player()
			for n in get_tree().get_nodes_in_group("enemies"): n.queue_free()
			var fires := get_tree().get_nodes_in_group("bonfires").filter(func(b): return b.bonfire_id == id)
			var x0 := p.global_position.x
			told.call(id + " 地面に立つ", p.is_on_floor() and p.global_position.distance_to(fires[0].global_position) < 40.0)
			await _walk_to(p, x0 / 16.0 + 4.0)
			told.call(id + " 右へ歩ける", p.global_position.x > x0 + 50.0)
			await _walk_to(p, x0 / 16.0)
			told.call(id + " 左へ歩ける", absf(p.global_position.x - x0) < 12.0)
	elif from == 4:        # 松明で 壁の照明に 火を移す
		await tele(290, 33.9)
		await wait(0.6)
		var z: DarkZone = get_tree().get_first_node_in_group("dark_zones")
		var lamp: FireStand = null
		for l: FireStand in get_tree().get_nodes_in_group("fire_stands"):
			if int(l.position.x / 16.0) == 303:
				lamp = l
		var spot := lamp.global_position + Vector2(20, -30)
		say.call("まっ暗 %.2f" % z.dark_at(spot), z.dark_at(spot) > 0.9 and not lamp.lit)
		await _walk_to(p, 303.5)
		await tap("interact")
		say.call("松明なしでは つかない", not lamp.lit and p.interact_target == null)
		await _walk_to(p, 297)
		Game.subs = {"torch": 1}
		Game.sub_equipped = "torch"
		Game.mp = Game.max_mp()
		await tap("sub")
		await wait(0.6)
		say.call("松明が灯る", p.tools.torch_lit)
		await _walk_to(p, 303.5)
		await wait(0.3)
		say.call("そばに行くだけでは つかない", not lamp.lit)
		say.call("E の案内が出る", p.interact_target is LampSpot)
		await tap("interact")
		await wait(1.5)
		await _one_shot("cave_lamp")
		say.call("火が移る %.2f" % z.dark_at(spot), lamp.lit and z.dark_at(spot) < 0.3)
		await _walk_to(p, 325)
		await _one_shot("cave_torch")
		await _walk_to(p, 312)
		await wait(0.3)
		say.call("照明は 燃えつづける", lamp.lit and z.dark_at(spot) < 0.3)
	get_tree().quit()

