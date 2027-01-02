extends "res://tools/test_runner.gd"
## 操作の説明（scripts/ui/lessons.gd）の動画の場面。本当のゲームを動かして、コマを /tmp/film/<id>/ に写す。
## tools/film.sh <id> が これを動かし、assets/lessons/<id>.ogv にまとめる

const FPS := 20
const STEP := 60 / FPS
var KEYS := {"move": ["move_left", "move_right"], "dash": ["dash"], "jump": ["jump"], "attack": ["attack"], "heavy": ["heavy"], "roll": ["roll"], "guard": ["guard"],
	"heal": ["heal"], "interact": ["interact"], "sub": ["sub"], "ud": ["ui_down"]}
var NAMES := {"move": "移動", "dash": "走る", "jump": "ジャンプ", "attack": "攻撃", "heavy": "強攻撃", "roll": "回避", "guard": "防御", "heal": "回復", "interact": "調べる", "sub": "サブ武器", "ud": "かがむ"}

var _dir := ""
var _on := false
var _n := 0
var _shot := 0
var _crop := Rect2i(240, 150, 480, 270)     # 960×540 の画面から切り取る所
var _mark: Control
var _lit := {}


func film() -> void:
	var id: String = OS.get_cmdline_user_args()[1]
	_dir = "/tmp/film/%s" % id
	DirAccess.make_dir_recursive_absolute(_dir)
	RenderingServer.render_loop_enabled = false
	await start_level()
	await wait(2.5)
	var layer := CanvasLayer.new()
	layer.layer = 50
	_mark = Control.new()
	_mark.draw.connect(_draw_mark)
	layer.add_child(_mark)
	get_tree().root.add_child(layer)
	Game.materials["arrow_bone"] = 30
	player().hp = Game.max_hp()
	hud(false)
	get_tree().process_frame.connect(_tick)
	await call("f_" + id)
	print("FILM ", id, " ", _shot)
	get_tree().quit()


## 1コマおきに描いて、絵を取っておく
func _tick() -> void:
	for k in KEYS:
		var hit: bool = KEYS[k].any(func(a): return Input.is_action_pressed(a))
		_lit[k] = 1.0 if hit else maxf(0.0, _lit.get(k, 0.0) - 0.07)
	_mark.queue_redraw()
	if not _on:
		RenderingServer.render_loop_enabled = false
		return
	_n += 1
	if _n % STEP == 1 and _n > 1:
		var img := get_viewport().get_texture().get_image()
		var k := img.get_width() / 960       # 画面は 1920×1080 で写す（字も絵も くっきり。ユーザー 2027-01-02「画質が良くない」）
		var part := img.get_region(Rect2i(_crop.position * k, _crop.size * k))
		if part.get_width() != 960:
			part.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		part.save_png("%s/%03d.png" % [_dir, _shot])
		_shot += 1
	RenderingServer.render_loop_enabled = _n % STEP == 0


## 押しているボタン（動画の左下に光る）
func _draw_mark() -> void:
	var x := _crop.position.x * 0.5 + 6.0
	var y := _crop.end.y * 0.5 - 23.0
	for k in KEYS:
		if _lit.get(k, 0.0) > 0.0:
			x = UiSkin.button(_mark, Vector2(x, y), "", NAMES[k], true, 11, {"move": "lr", "ud": "ud"}.get(k, k if k != "heavy" else "heavy"), 0.0, minf(1.0, _lit[k] * 1.5))


func hud(on: bool) -> void:
	get_tree().current_scene.hud.visible = on


func rec(on := true) -> void:
	_on = on


func push(a: String, t: float) -> void:
	Input.action_press(a)
	await wait(t)
	Input.action_release(a)


func clear_foes() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()


func at(x: float, row := -1.0) -> void:
	if row < 0.0:
		var hit := player().get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x * 16, 20 * 16), Vector2(x * 16, 77 * 16), 1))
		row = hit["position"].y / 16.0 - 0.1
	tele(x, row)
	await wait(0.6)


func foe(name_: String, dx: float) -> Enemy:
	var e: Enemy = load("res://scenes/enemies/%s.tscn" % name_).instantiate()
	get_tree().current_scene.get_node("Enemies").add_child(e)
	e.global_position = player().global_position + Vector2(dx, -2)
	return e


## 弓の場面：上下キーは「ねらい」、G は「弓」
func _aim_keys() -> void:
	KEYS.ud = ["ui_up", "ui_down"]
	NAMES.ud = "ねらい"
	NAMES.sub = "弓をためる"


## たおれない敵（HPバーが のびないように、いちばん上の数も一緒に変える）
func _tough(e: Enemy) -> void:
	e.max_hp = 900.0
	e.hp = 900.0


func whole() -> void:
	_crop = Rect2i(0, 0, 960, 540)


func wide() -> void:
	_crop = Rect2i(120, 90, 720, 405)


# ---------- 場面（名前は lessons.gd の id） ----------
func f_move() -> void:
	clear_foes()
	await at(52)
	rec()
	await wait(0.3)
	await push("move_right", 1.3)
	await wait(0.3)
	await push("move_left", 1.3)
	await wait(0.3)


func f_dash() -> void:
	clear_foes()
	await at(40)
	rec()
	Input.action_press("move_right")
	await wait(0.8)
	await push("dash", 1.9)
	await wait(0.4)
	Input.action_release("move_right")
	await wait(0.3)


func f_jump() -> void:
	clear_foes()
	await at(50)
	rec()
	await wait(0.2)
	await push("jump", 0.15)
	await wait(0.9)
	Input.action_press("move_right")
	await wait(0.4)
	await push("jump", 0.15)
	await wait(0.9)
	await push("jump", 0.15)
	await wait(0.6)
	Input.action_release("move_right")
	await wait(0.4)


func f_bough() -> void:
	clear_foes()
	wide()
	await at(230.3)      # 枝の足場は 229〜233列（地面から3マス）
	rec()
	await wait(0.3)
	await push("jump", 0.25)
	await wait(0.9)
	await push("move_right", 0.25)
	await wait(0.5)
	await push("ui_down", 0.8)
	await wait(0.6)


func f_drop() -> void:
	clear_foes()
	wide()
	await at(345.0, 51.9)      # はじめの木の橋（342〜359列。下の谷に 経験値）
	await wait(0.4)
	rec()
	await wait(0.3)
	await push("move_right", 0.75)
	await wait(0.4)
	await push("ui_down", 0.8)
	await wait(1.2)


func f_ledge() -> void:
	clear_foes()
	wide()
	# 岩だなのある所：ほら穴の入口の段
	var p := player()
	await tele(651, 48.9)
	await wait(0.8)
	rec()
	await wait(0.2)
	await push("jump", 0.2)
	await wait(0.9)
	Input.action_press("move_right")
	await push("jump", 0.22)
	await wait(1.9)
	Input.action_release("move_right")
	await wait(0.5)
	print("崖 ", p.global_position / 16.0)


func f_sneak() -> void:
	clear_foes()
	await at(50)
	var e := foe("skeleton", 130)
	e._set_facing(1)
	await wait(0.3)
	e.facing = 1
	rec()
	await wait(0.2)
	Input.action_press("ui_down")
	await wait(0.4)
	await push("move_right", 2.1)
	await wait(0.2)
	Input.action_release("ui_down")
	await tap("heavy")
	await wait(1.1)


func f_attack() -> void:
	clear_foes()
	await at(50)
	var e := foe("skeleton", 44)
	_tough(e)
	e.set_physics_process(false)
	await wait(0.3)
	rec()
	await wait(0.2)
	e.set_physics_process(true)
	e._cooldown = 9.0
	for i in 3:
		await tap("attack", 0.12)
		await wait(0.26)
	await wait(0.9)


func f_heavy() -> void:
	clear_foes()
	await at(50)
	var e := foe("skeleton", 42)
	e.hp = 20.0
	await wait(0.3)
	e._cooldown = 9.0
	rec()
	await wait(0.3)
	await tap("heavy", 0.15)
	await wait(1.9)


func _duel(act: String) -> void:
	clear_foes()
	await at(50)
	player()._invincible = 0.0
	Game.vitality = 30
	player().hp = 999.0
	var e := foe("skeleton", 60)
	_tough(e)
	rec()
	for k in 400:
		await get_tree().physics_frame
		_tough(e)
		if e.state == Enemy.State.ATTACK:
			break
	if act == "guard":
		await wait(0.1)
		await push("guard", 1.5)
		await tap("attack", 0.12)
		await wait(0.7)
	else:
		await wait(maxf(0.0, _windup(e) - 0.12))
		Input.action_press("move_right")
		await tap("roll", 0.15)
		await wait(0.35)
		Input.action_release("move_right")
		await tap("move_left", 0.06)
		await wait(0.1)
		await tap("attack", 0.12)
		await wait(0.8)


func _windup(e: Enemy) -> float:
	return e._windup_left() if e.has_method("_windup_left") else 0.35


func f_roll() -> void:
	await _duel("roll")


func f_guard() -> void:
	await _duel("guard")


func f_heal() -> void:
	clear_foes()
	hud(true)
	_crop = Rect2i(0, 0, 800, 450)
	await at(50)
	player().hp = 30.0
	player().hp_changed.emit()
	rec()
	await wait(0.5)
	await tap("heal", 0.15)
	await wait(2.2)


func f_look() -> void:
	clear_foes()
	hud(true)
	_crop = Rect2i(240, 180, 640, 360)
	await at(50)
	LootDrop.spawn(get_tree().current_scene, player().global_position + Vector2(50, -24), "bone", 3)
	LootDrop.spawn(get_tree().current_scene, player().global_position + Vector2(50, -24), "gold", 24)
	rec()
	await wait(0.9)
	await push("move_right", 0.45)
	await wait(0.7)
	await tap("interact", 0.15)
	await wait(1.2)


func f_bag() -> void:
	clear_foes()
	hud(true)
	whole()
	await at(50)
	Game.materials.merge({"bone": 8, "fang": 3, "iron": 2, "hide": 4})
	rec()
	await wait(0.5)
	await tap("inventory", 0.1)
	await wait(0.9)
	for i in 4:
		await tap("ui_right", 0.08)
		await wait(0.6)
	await tap("pause", 0.08)
	await wait(0.4)


func f_hp() -> void:
	clear_foes()
	hud(true)
	_crop = Rect2i(0, 0, 720, 405)
	await at(50)
	player()._invincible = 0.0
	var e := foe("skeleton", 50)
	rec()
	for k in 300:
		await get_tree().physics_frame
		_tough(e)
		if player().hp < Game.max_hp():
			break
	await wait(1.6)


func f_stamina() -> void:
	clear_foes()
	hud(true)
	_crop = Rect2i(0, 0, 720, 405)
	await at(40)
	rec()
	await wait(0.3)
	for i in 3:
		await tap("attack", 0.12)
		await wait(0.26)
	Input.action_press("move_right")
	await push("dash", 1.0)
	Input.action_release("move_right")
	await wait(2.2)


func f_fire() -> void:
	clear_foes()
	hud(true)
	whole()
	var fire: Node2D = null
	for b in get_tree().get_nodes_in_group("bonfires"):
		if b.bonfire_id == "forest_1":
			fire = b
	player().global_position = fire.global_position + Vector2(-60, -2)
	player().camera.reset_smoothing()
	Game.souls = 400
	await wait(0.6)
	rec()
	await wait(0.2)
	await push("move_right", 0.35)
	await wait(0.3)
	await tap("interact", 0.15)
	await wait(2.0)
	await tap("interact", 0.12)
	await wait(1.4)


func f_smith() -> void:
	clear_foes()
	hud(true)
	whole()
	Game.owned = ["bone_sword"]
	Game.collected.append_array([Game.FORGE_OPEN, ThornWall.ID])
	var fire: Node2D = null
	for b in get_tree().get_nodes_in_group("bonfires"):
		if b.bonfire_id == "forest_3":
			fire = b
	player().global_position = fire.global_position + Vector2(-10, -2)
	player().camera.reset_smoothing()
	fire._set_lit(true)
	await wait(2.0)
	rec()
	await wait(0.3)
	await push("move_right", 0.55)
	await wait(0.5)
	await tap("interact", 0.15)
	await wait(4.0)


func f_side() -> void:
	clear_foes()
	hud(true)
	whole()
	Game.collected.append(ThornWall.ID)
	await at(319)
	rec()
	await push("move_right", 0.55)
	await wait(0.5)
	await tap("interact", 0.15)
	await wait(2.6)
	await push("move_right", 0.9)


func f_sub() -> void:
	clear_foes()
	hud(true)
	whole()
	Game.subs = {"bow": 1, "knife": 1, "bomb": 1}
	Game.sub_equipped = "knife"
	await at(50)
	var e := foe("skeleton", 110)
	_tough(e)
	e._cooldown = 9.0
	rec()
	await wait(0.3)
	await tap("sub", 0.12)
	await wait(0.8)
	hold("ring_sub", true)
	await wait(0.5)
	await tap("move_right", 0.1)
	await wait(0.5)
	hold("ring_sub", false)
	await wait(0.4)
	await tap("sub", 0.12)
	await wait(1.1)


func f_bow() -> void:
	clear_foes()
	_crop = Rect2i(300, 105, 660, 371)
	_aim_keys()
	Game.subs = {"bow": 1}
	Game.sub_equipped = "bow"
	await at(44)
	rec()
	await wait(0.2)
	Input.action_press("sub")
	await wait(1.1)
	await push("ui_up", 0.42)
	await wait(0.35)
	await push("ui_down", 0.62)
	await wait(0.5)
	Input.action_release("sub")
	await wait(1.5)


func f_torch() -> void:
	get_tree().change_scene_to_file("res://scenes/levels/stage2_castle.tscn")
	await wait(2.5)
	clear_foes()
	hud(false)
	_crop = Rect2i(180, 105, 660, 371)
	NAMES.sub = "火をつける"
	NAMES.guard = "松明をふる"
	NAMES.interact = "火を灯す"
	Game.subs = {"torch": 1}
	Game.sub_equipped = "torch"
	var lamp: FireStand = null      # まだ火のついていない 壁の照明のうち、いちばん左
	for s: FireStand in get_tree().get_nodes_in_group("fire_stands"):
		if not s.lit and s.look == "wall" and (lamp == null or s.global_position.x < lamp.global_position.x):
			lamp = s
	await tele(lamp.global_position.x / 16.0 - 6.0, lamp.global_position.y / 16.0 - 0.6)
	Game.mp = Game.max_mp()
	player()._set_facing(1)
	await wait(1.2)
	rec()
	await wait(0.6)
	await tap("sub", 0.12)
	await wait(1.0)
	await tap("guard", 0.12)
	await wait(1.1)
	await push("move_right", 1.0)
	await wait(0.5)
	await tap("interact", 0.12)
	await wait(1.8)


func f_switch() -> void:
	clear_foes()
	_crop = Rect2i(300, 105, 660, 371)
	_aim_keys()
	Game.subs = {"bow": 1}
	Game.sub_equipped = "bow"
	await tele(908.6, 33.9)
	player().facing = 1
	await wait(1.0)
	rec()
	await wait(0.3)
	Input.action_press("sub")
	await wait(1.0)
	await push("ui_up", 0.3)
	await wait(0.3)
	await push("ui_down", 0.32)
	await wait(0.5)
	Input.action_release("sub")
	await wait(2.6)
	await push("move_right", 1.5)
	await wait(0.2)


func f_spikes() -> void:
	clear_foes()
	wide()
	await tele(478.5, 49.9)
	await wait(0.6)
	rec()
	Input.action_press("move_right")
	for x in [482.2, 492.2]:      # 板が割れる所の手前で とぶ
		for i in 300:
			await get_tree().physics_frame
			if player().global_position.x > x * 16.0 and player().is_on_floor():
				break
		await push("jump", 0.3)
	await wait(1.1)
	Input.action_release("move_right")
	await wait(0.3)
	# 下の棘も見せる：橋の下へ
	print("橋 ", player().global_position / 16.0)


func f_rock() -> void:
	clear_foes()
	wide()
	player()._invincible = 0.0
	await at(552)
	var rock: Node2D = null
	for i in 900:
		await get_tree().physics_frame
		for b in get_tree().current_scene.find_children("*", "Node2D", true, false):
			if b.has_method("take_hit") and not b is Enemy and b.get_script() != null and str(b.get_script().resource_path) == "" and b.global_position.x - player().global_position.x < 190.0 and b.global_position.x > player().global_position.x:
				rock = b
		if rock != null:
			break
	rec()
	for i in 300:
		await get_tree().physics_frame
		if not is_instance_valid(rock) or rock.global_position.x - player().global_position.x < 62.0:
			break
	Input.action_press("move_right")
	await push("jump", 0.25)
	await wait(0.8)
	Input.action_release("move_right")
	await wait(0.6)


func f_grab() -> void:
	clear_foes()
	hud(true)
	_crop = Rect2i(200, 110, 560, 315)
	await at(50)
	var e := foe("hand", 40)
	await wait(1.0)
	rec()
	player()._invincible = 0.0
	e._set_facing(-1)
	e._mode = ""
	e._start_attack(e.attacks.filter(func(a): return a.anim == "grab")[0])
	for i in 200:
		await get_tree().physics_frame
		if Enemy.holder == e:
			break
	await wait(0.7)
	for i in 8:
		if Enemy.holder != e:
			break
		await tap("attack", 0.06)
		await wait(0.1)
	await wait(1.0)


func f_forge() -> void:
	whole()
	var h := ForgeHammer.new()
	h.icon = load("res://assets/icons/bone_sword.png")
	h.title = "骨の剣を 錬成する"
	var l := CanvasLayer.new()
	l.layer = 45
	get_tree().root.add_child(l)
	var back := ColorRect.new()
	back.color = Color(0.05, 0.04, 0.06)
	back.size = Vector2(480, 270)
	l.add_child(back)
	l.add_child(h)
	rec()
	for i in 620:
		await get_tree().physics_frame
		if h._n < ForgeHammer.HITS and h._t > 0.0 and absf(h.radius() - ForgeHammer.RING) < 1.2:
			h.strike()
		if h._n >= ForgeHammer.HITS:
			break
	await wait(1.3)


# ---------- ゲームオーバーのあとの「旅のヒント」（scripts/ui/death_hints.gd）。1つ 5秒より長く ----------
func f_hint_kill() -> void:
	clear_foes()
	hud(true)
	Game.key_guide = false
	_crop = Rect2i(260, 170, 560, 315)
	await at(41)
	var e := foe("skeleton", 76)
	e.hp = 30.0
	e.revives = 0
	e.drop_chance = 9.0      # 素材が かならず落ちるように
	e.set_physics_process(false)
	await wait(0.3)
	rec()
	await wait(0.5)
	e.set_physics_process(true)
	e._cooldown = 9.0
	await push("move_right", 0.36)
	for i in 8:
		if not is_instance_valid(e) or e.state == Enemy.State.DEAD:
			break
		await tap("attack", 0.12)
		await wait(0.30)
		if i % 3 == 2:
			await push("move_right", 0.2)
	await wait(3.0)


func f_hint_loot() -> void:
	clear_foes()
	hud(true)
	Game.key_guide = false
	_crop = Rect2i(200, 190, 560, 315)
	await at(41)
	var o := player().global_position + Vector2(60, -24)
	LootDrop.spawn(get_tree().current_scene, o, "bone", 4)
	LootDrop.spawn(get_tree().current_scene, o + Vector2(8, 0), "fang", 2)
	LootDrop.spawn(get_tree().current_scene, o, "souls", 40)
	rec()
	await wait(1.1)
	await push("move_right", 0.5)
	await wait(0.8)
	await tap("interact", 0.15)
	await wait(2.9)


func f_hint_forge() -> void:
	clear_foes()
	whole()
	Game.owned = ["bone_sword"]
	Game.equipped["weapon"] = "bone_sword"
	Game.materials = {"iron": 12, "bone": 9, "hide": 5}
	Game.gold = 480
	var M: GDScript = load("res://scripts/ui/smith_menu.gd")
	M.last_tab = 0
	var menu := CanvasLayer.new()
	menu.set_script(M)
	get_tree().current_scene.add_child(menu)
	await wait(0.3)
	menu._pos[0] = "iron_sword"
	menu._index = menu._ids.find("iron_sword")
	menu._on_tabs = false
	menu._refresh()
	await wait(0.4)
	rec()
	await wait(1.3)
	await tap("interact", 0.1)
	var h: ForgeHammer = null
	for i in 900:
		await get_tree().physics_frame
		if h == null:
			var f := menu.find_children("*", "ForgeHammer", true, false)
			h = f[0] if not f.is_empty() else null
			continue
		if not is_instance_valid(h) or h._n >= ForgeHammer.HITS:
			break
		if h._t > 0.0 and absf(h.radius() - ForgeHammer.RING) < 1.2:
			h.strike()
	await wait(3.0)


func f_hint_level() -> void:
	clear_foes()
	hud(true)
	whole()
	await at(12)
	Game.souls = 900
	var h: Hud = get_tree().current_scene.hud
	player().state = Player.State.REST
	h.open_rest_menu()
	await wait(0.6)
	rec()
	await wait(1.0)
	for i in 2:
		await tap("interact", 0.1)
		await wait(1.1)
	await tap("ui_right", 0.1)
	await wait(0.5)
	await tap("ui_right", 0.1)
	await wait(0.6)
	await tap("interact", 0.1)
	await wait(1.6)
