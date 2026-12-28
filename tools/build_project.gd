extends Node
## 【最初に一度だけ使った、組み立て用スクリプト】
## 画像からアニメーション・タイルセット・各シーン・第1ステージを作る。
## もう一度動かすと、エディタで直したシーンが上書きされるので注意。
## 使い方：godot --headless --path . res://tools/builder.tscn -- [what]
##   what = all / assets / scenes / level / input（省略すると all）
##   input だけは安全：キーの割り当て（project.godot）だけを書き直す

const T := 16
var meta := {}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var what: String = args[0] if args.size() > 0 else "all"
	meta = JSON.parse_string(FileAccess.get_file_as_string("res://tools/sprite_meta.json"))
	if what in ["all", "assets", "input"]:
		build_input()
	if what in ["all", "assets"]:
		build_font()
		for n in meta.keys():
			build_frames(n)
		build_prop_frames()
		build_tileset()
	if what in ["all", "scenes"]:
		build_effects()
		build_props()
		build_player()
		build_enemies()
		build_ui()
	if what in ["all", "level"]:
		build_level()
	print("BUILD OK: ", what)
	get_tree().quit()


# ---------------------------------------------------------------- 共通
func own(node: Node, root: Node) -> void:
	for c in node.get_children():
		c.owner = root
		if c.scene_file_path == "":
			own(c, root)


func save_scene(root: Node, path: String) -> void:
	own(root, root)
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err != OK:
		push_error("pack failed: " + path)
	err = ResourceSaver.save(ps, path)
	if err != OK:
		push_error("save failed: " + path)
	root.free()


func inst(path: String) -> Node:
	return (load(path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)


func rect_shape(size: Vector2, local := false) -> RectangleShape2D:
	var s := RectangleShape2D.new()
	s.size = size
	s.resource_local_to_scene = local
	return s


func col(parent: Node, shape: Shape2D, pos := Vector2.ZERO, node_name := "Shape") -> CollisionShape2D:
	var c := CollisionShape2D.new()
	c.name = node_name
	c.shape = shape
	c.position = pos
	parent.add_child(c)
	return c


func flash_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/flash.gdshader")
	m.resource_local_to_scene = true
	return m


func light(parent: Node, pos: Vector2, color: Color, energy: float, tex_scale: float, flicker := true) -> PointLight2D:
	var l := PointLight2D.new()
	l.name = "Light"
	l.texture = load("res://assets/props/light.png")
	l.texture_scale = tex_scale
	l.color = color
	l.energy = energy
	l.position = pos
	if flicker:
		l.set_script(load("res://scripts/world/flicker_light.gd"))
		l.set("base_energy", energy)
	parent.add_child(l)
	return l


# ---------------------------------------------------------------- 入力
func key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


func pad(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e


func axis(a: JoyAxis, v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	return e


func build_input() -> void:
	# 右手：矢印キーで移動とジャンプ　左手：A・S・D・W・Q・E で行動
	var map := {
		"move_left": [key(KEY_LEFT), pad(JOY_BUTTON_DPAD_LEFT), axis(JOY_AXIS_LEFT_X, -1.0)],
		"move_right": [key(KEY_RIGHT), pad(JOY_BUTTON_DPAD_RIGHT), axis(JOY_AXIS_LEFT_X, 1.0)],
		"menu_up": [pad(JOY_BUTTON_DPAD_UP)],
		"menu_down": [pad(JOY_BUTTON_DPAD_DOWN)],
		"jump": [key(KEY_UP), key(KEY_SPACE), pad(JOY_BUTTON_A)],
		"attack": [key(KEY_A), pad(JOY_BUTTON_X)],
		"heavy": [key(KEY_S), pad(JOY_BUTTON_RIGHT_SHOULDER)],
		"roll": [key(KEY_D), key(KEY_SHIFT), pad(JOY_BUTTON_B)],
		"guard": [key(KEY_W), pad(JOY_BUTTON_LEFT_SHOULDER)],
		"heal": [key(KEY_Q), pad(JOY_BUTTON_Y)],
		"interact": [key(KEY_E), pad(JOY_BUTTON_DPAD_UP)],
		"pause": [key(KEY_ESCAPE), key(KEY_P), pad(JOY_BUTTON_START)],
	}
	for action in map:
		ProjectSettings.set_setting("input/" + action, {"deadzone": 0.4, "events": map[action]})
	ProjectSettings.save()


func build_font() -> void:
	var f := FontVariation.new()
	f.base_font = load("res://assets/fonts/DotGothic16-Latin.ttf")
	f.fallbacks = [load("res://assets/fonts/DotGothic16-Japanese.ttf")]
	ResourceSaver.save(f, "res://assets/fonts/game_font.tres")


# ---------------------------------------------------------------- アニメーション
func build_frames(n: String) -> void:
	var m: Dictionary = meta[n]
	var tex: Texture2D = load("res://assets/sprites/%s.png" % n)
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for anim in m["anims"]:
		var a: Dictionary = m["anims"][anim]
		sf.add_animation(anim)
		sf.set_animation_speed(anim, a["fps"])
		sf.set_animation_loop(anim, bool(a["loop"]))
		for i in int(a["n"]):
			var idx := int(a["start"]) + i
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(idx % int(m["cols"]) * m["w"], idx / int(m["cols"]) * m["h"], m["w"], m["h"])
			sf.add_frame(anim, at)
	ResourceSaver.save(sf, "res://resources/%s_frames.tres" % n)


func strip_frames(file: String, w: int, h: int, anims: Dictionary, out: String) -> void:
	var tex: Texture2D = load("res://assets/props/%s.png" % file)
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for anim in anims:
		var a: Array = anims[anim]   # [最初のコマ, コマ数, 速さ, くり返すか]
		sf.add_animation(anim)
		sf.set_animation_speed(anim, a[2])
		sf.set_animation_loop(anim, a[3])
		for i in int(a[1]):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2((a[0] + i) * w, 0, w, h)
			sf.add_frame(anim, at)
	ResourceSaver.save(sf, "res://resources/%s_frames.tres" % out)


func build_prop_frames() -> void:
	strip_frames("torch", 16, 32, {"burn": [0, 4, 9.0, true]}, "torch")
	strip_frames("bonfire", 48, 48, {"unlit": [0, 1, 1.0, false], "lit": [1, 4, 9.0, true]}, "bonfire")
	strip_frames("fog_gate", 24, 80, {"default": [0, 4, 7.0, true]}, "fog_gate")
	strip_frames("soul", 16, 16, {"default": [0, 4, 8.0, true]}, "soul")
	strip_frames("shockwave", 24, 32, {"default": [0, 3, 12.0, true]}, "shockwave")


# ---------------------------------------------------------------- タイルセット
func build_tileset() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(1, 8)
	ts.add_terrain_set()
	ts.set_terrain_set_mode(0, TileSet.TERRAIN_MODE_MATCH_SIDES)
	ts.add_terrain(0)
	ts.set_terrain_name(0, 0, "石の床と壁")
	ts.set_terrain_color(0, 0, Color(0.45, 0.5, 0.65))
	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/tiles/castle_tiles.png")
	src.texture_region_size = Vector2i(T, T)
	ts.add_source(src, 0)
	var full := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	# 石（16種類：上下左右のつながり方で自動で選ばれる）
	for mask in 16:
		var c := Vector2i(mask % 4, mask / 4)
		src.create_tile(c)
		var td := src.get_tile_data(c, 0)
		td.terrain_set = 0
		td.terrain = 0
		if mask & 1: td.set_terrain_peering_bit(TileSet.CELL_NEIGHBOR_TOP_SIDE, 0)
		if mask & 2: td.set_terrain_peering_bit(TileSet.CELL_NEIGHBOR_RIGHT_SIDE, 0)
		if mask & 4: td.set_terrain_peering_bit(TileSet.CELL_NEIGHBOR_BOTTOM_SIDE, 0)
		if mask & 8: td.set_terrain_peering_bit(TileSet.CELL_NEIGHBOR_LEFT_SIDE, 0)
		td.add_collision_polygon(0)
		td.set_collision_polygon_points(0, 0, full)
	# 木の足場（下からすり抜けられる）
	for i in 3:
		var c := Vector2i(4 + i, 0)
		src.create_tile(c)
		var td := src.get_tile_data(c, 0)
		td.add_collision_polygon(1)
		td.set_collision_polygon_points(1, 0, PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, -3), Vector2(-8, -3)]))
		td.set_collision_polygon_one_way(1, 0, true)
	# とげ・奥の壁・柱・暗い穴（当たり判定なし）
	src.create_tile(Vector2i(7, 0))
	for y in [1, 2]:
		for x in range(4, 8):
			src.create_tile(Vector2i(x, y))
	for x in range(4, 8):
		src.create_tile(Vector2i(x, 3))
	ResourceSaver.save(ts, "res://resources/castle_tileset.tres")


# ---------------------------------------------------------------- エフェクト
func build_effects() -> void:
	var p := CPUParticles2D.new()
	p.name = "HitSpark"
	p.emitting = false
	p.one_shot = true
	p.amount = 12
	p.lifetime = 0.35
	p.explosiveness = 1.0
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.gravity = Vector2(0, 300)
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 120.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = Color(1.0, 0.85, 0.6)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 0.3, 0.2, 0))
	p.color_ramp = g
	p.z_index = 20
	p.set_script(load("res://scripts/world/one_shot.gd"))
	save_scene(p, "res://scenes/effects/hit_spark.tscn")


# ---------------------------------------------------------------- 小物
func anim_sprite(frames: String, anim: String, node_name := "Sprite") -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.name = node_name
	s.sprite_frames = load("res://resources/%s_frames.tres" % frames)
	s.animation = anim
	s.autoplay = anim
	return s


func simple_prop(file: String, offset: Vector2, out: String, z := -5) -> void:
	var s := Sprite2D.new()
	s.name = out.capitalize().replace(" ", "")
	s.texture = load("res://assets/props/%s.png" % file)
	s.offset = offset
	s.z_index = z
	save_scene(s, "res://scenes/props/%s.tscn" % out)


func build_props() -> void:
	# たいまつ
	var torch := Node2D.new()
	torch.name = "Torch"
	torch.z_index = -4
	var ts := anim_sprite("torch", "burn")
	ts.offset = Vector2(0, -8)
	torch.add_child(ts)
	light(torch, Vector2(0, -14), Color(1.0, 0.66, 0.36), 1.0, 2.0)
	save_scene(torch, "res://scenes/props/torch.tscn")

	# 置くだけの飾り（下の中央が原点）
	simple_prop("banner", Vector2(0, 28), "banner")
	simple_prop("window", Vector2(0, -28), "window", -8)
	simple_prop("chain", Vector2(0, 32), "chain")
	simple_prop("statue", Vector2(0, -36), "statue")
	simple_prop("throne", Vector2(0, -40), "throne")
	simple_prop("skulls", Vector2(0, -8), "skulls", -3)
	simple_prop("portcullis", Vector2(0, -40), "portcullis")
	var candle := Node2D.new()
	candle.name = "Candle"
	candle.z_index = -3
	var cs := Sprite2D.new()
	cs.name = "Sprite"
	cs.texture = load("res://assets/props/candle.png")
	cs.offset = Vector2(0, -10)
	candle.add_child(cs)
	light(candle, Vector2(0, -16), Color(1.0, 0.7, 0.4), 0.6, 0.5)
	save_scene(candle, "res://scenes/props/candle.tscn")

	# かがり火
	var b := Area2D.new()
	b.name = "Bonfire"
	b.collision_layer = 0
	b.collision_mask = 2
	b.z_index = -2
	b.set_script(load("res://scripts/world/bonfire.gd"))
	col(b, rect_shape(Vector2(44, 40)), Vector2(0, -20))
	var bs := anim_sprite("bonfire", "unlit")
	bs.offset = Vector2(0, -24)
	b.add_child(bs)
	var bl := light(b, Vector2(0, -16), Color(1.0, 0.6, 0.28), 1.0, 1.7, false)
	bl.visible = false
	var em := CPUParticles2D.new()
	em.name = "Embers"
	em.position = Vector2(0, -12)
	em.amount = 10
	em.lifetime = 1.6
	em.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	em.emission_sphere_radius = 5.0
	em.direction = Vector2(0, -1)
	em.spread = 25.0
	em.gravity = Vector2(0, -30)
	em.initial_velocity_min = 8.0
	em.initial_velocity_max = 24.0
	em.color = Color(1.0, 0.7, 0.3)
	em.emitting = false
	b.add_child(em)
	save_scene(b, "res://scenes/props/bonfire.tscn")

	# 霧の門
	var fg := Area2D.new()
	fg.name = "FogGate"
	fg.collision_layer = 0
	fg.collision_mask = 2
	fg.set_script(load("res://scripts/world/fog_gate.gd"))
	col(fg, rect_shape(Vector2(56, 80)), Vector2(-16, -40))
	var fs := anim_sprite("fog_gate", "default")
	fs.offset = Vector2(0, -40)
	fs.z_index = 5
	fg.add_child(fs)
	var wall := StaticBody2D.new()
	wall.name = "Wall"
	wall.collision_layer = 1
	wall.collision_mask = 0
	fg.add_child(wall)
	col(wall, rect_shape(Vector2(10, 80)), Vector2(0, -40))
	var arena := Node2D.new()
	arena.name = "Arena"
	fg.add_child(arena)
	var ac := col(arena, rect_shape(Vector2(768, 270)), Vector2(400, -83))
	ac.disabled = true
	ac.debug_color = Color(0.2, 0.5, 1.0, 0.12)
	light(fg, Vector2(0, -40), Color(0.7, 0.8, 1.0), 0.6, 1.0, false)
	save_scene(fg, "res://scenes/props/fog_gate.tscn")

	# 落とした残り火
	var sd := Area2D.new()
	sd.name = "SoulDrop"
	sd.collision_layer = 0
	sd.collision_mask = 2
	sd.set_script(load("res://scripts/world/soul_drop.gd"))
	col(sd, rect_shape(Vector2(20, 28)))
	sd.add_child(anim_sprite("soul", "default"))
	light(sd, Vector2.ZERO, Color(0.5, 1.0, 0.85), 0.9, 0.7, false)
	save_scene(sd, "res://scenes/props/soul_drop.tscn")

	# 矢
	var ar := Area2D.new()
	ar.name = "Arrow"
	ar.collision_layer = 0
	ar.collision_mask = 3
	ar.set_script(load("res://scripts/enemies/projectile.gd"))
	col(ar, rect_shape(Vector2(10, 3)), Vector2(4, 0))
	var asp := Sprite2D.new()
	asp.name = "Sprite"
	asp.texture = load("res://assets/props/arrow.png")
	ar.add_child(asp)
	save_scene(ar, "res://scenes/props/arrow.tscn")

	# 衝撃波
	var sw := Area2D.new()
	sw.name = "Shockwave"
	sw.collision_layer = 0
	sw.collision_mask = 2
	sw.set_script(load("res://scripts/enemies/projectile.gd"))
	sw.set("speed", 150.0)
	sw.set("life_time", 1.5)
	sw.set("stop_on_wall", false)
	sw.set("rotate_to_aim", false)
	sw.set("knockback", 180.0)
	col(sw, rect_shape(Vector2(14, 20)), Vector2(0, -10))
	var ss := anim_sprite("shockwave", "default")
	ss.offset = Vector2(0, -16)
	sw.add_child(ss)
	light(sw, Vector2(0, -10), Color(1.0, 0.55, 0.25), 0.8, 0.6, false)
	save_scene(sw, "res://scenes/props/shockwave.tscn")

	# とげ（4マスぶん）
	var sp := Area2D.new()
	sp.name = "Spikes"
	sp.collision_layer = 0
	sp.collision_mask = 2
	sp.set_script(load("res://scripts/world/spikes.gd"))
	col(sp, rect_shape(Vector2(60, 8)), Vector2(32, -4))
	var st := Sprite2D.new()
	st.name = "Sprite"
	var at := AtlasTexture.new()
	at.atlas = load("res://assets/tiles/castle_tiles.png")
	at.region = Rect2(7 * T, 0, T, T)
	st.texture = at
	st.centered = false
	st.position = Vector2(0, -16)
	st.region_enabled = false
	st.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sp.add_child(st)
	for i in range(1, 4):
		var s2 := st.duplicate()
		s2.name = "Sprite%d" % (i + 1)
		s2.position = Vector2(i * 16, -16)
		sp.add_child(s2)
	save_scene(sp, "res://scenes/props/spikes.tscn")

	# 出口
	var ex := Area2D.new()
	ex.name = "ExitDoor"
	ex.collision_layer = 0
	ex.collision_mask = 2
	ex.set_script(load("res://scripts/world/exit_door.gd"))
	col(ex, rect_shape(Vector2(32, 48)), Vector2(0, -24))
	save_scene(ex, "res://scenes/props/exit_door.tscn")


# ---------------------------------------------------------------- プレイヤー
func build_player() -> void:
	var p := CharacterBody2D.new()
	p.name = "Player"
	p.collision_layer = 2
	p.collision_mask = 9
	p.floor_snap_length = 4.0
	p.set_script(load("res://scripts/player/player.gd"))
	col(p, rect_shape(Vector2(10, 26)), Vector2(0, -13))
	var v := Node2D.new()
	v.name = "Visuals"
	p.add_child(v)
	var s := anim_sprite("player", "idle")
	s.offset = Vector2(0, -30)
	s.material = flash_material()
	v.add_child(s)
	var hb := Area2D.new()
	hb.name = "Hitbox"
	hb.collision_layer = 0
	hb.collision_mask = 4
	v.add_child(hb)
	col(hb, rect_shape(Vector2(38, 36)), Vector2(22, -18))
	light(p, Vector2(0, -16), Color(0.8, 0.84, 1.0), 0.5, 1.9, false)
	var cam := Camera2D.new()
	cam.name = "Camera"
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 7.0
	cam.offset = Vector2(0, -28)
	cam.set_script(load("res://scripts/player/camera.gd"))
	p.add_child(cam)
	save_scene(p, "res://scenes/player.tscn")


# ---------------------------------------------------------------- 敵
func attack(d: Dictionary) -> AttackData:
	var a := AttackData.new()
	for k in d:
		a.set(k, d[k])
	return a


func make_enemy(file: String, frames: String, script: String, sprite_offset: Vector2, body: Vector2, props: Dictionary, attacks: Array) -> void:
	var e := CharacterBody2D.new()
	e.name = file.capitalize().replace(" ", "")
	e.collision_layer = 4
	e.collision_mask = 9
	e.floor_snap_length = 4.0
	e.set_script(load(script))
	var flying: bool = props.get("flying", false)
	col(e, rect_shape(body), Vector2(0, 0.0 if flying else -body.y / 2.0))
	var v := Node2D.new()
	v.name = "Visuals"
	e.add_child(v)
	var s := anim_sprite(frames, "idle")
	s.offset = sprite_offset
	s.material = flash_material()
	v.add_child(s)
	var hb := Area2D.new()
	hb.name = "Hitbox"
	hb.collision_layer = 0
	hb.collision_mask = 2
	v.add_child(hb)
	col(hb, rect_shape(Vector2(34, 30), true), Vector2(22, -16))
	var fc := RayCast2D.new()
	fc.name = "FloorCheck"
	fc.position = Vector2(body.x / 2.0 + 8.0, -4)
	fc.target_position = Vector2(0, 16)
	fc.collision_mask = 9
	v.add_child(fc)
	var wc := RayCast2D.new()
	wc.name = "WallCheck"
	wc.position = Vector2(0, -10)
	wc.target_position = Vector2(body.x / 2.0 + 8.0, 0)
	wc.collision_mask = 1
	v.add_child(wc)
	for k in props:
		e.set(k, props[k])
	var list: Array[AttackData] = []
	for a in attacks:
		list.append(attack(a))
	e.set("attacks", list)
	save_scene(e, "res://scenes/enemies/%s.tscn" % file)


func build_enemies() -> void:
	var enemy := "res://scripts/enemies/enemy.gd"
	make_enemy("soldier", "soldier", enemy, Vector2(0, -30), Vector2(10, 26),
		{"display_name": "亡者の兵", "max_hp": 55.0, "souls": 40, "move_speed": 46.0, "poise_max": 1.0},
		[{"anim": "attack", "damage": 16.0, "use_range": 36.0, "total": 0.82, "hit_from": 0.36, "hit_to": 0.52, "hit_offset": Vector2(22, -17), "hit_size": Vector2(38, 34), "lunge": 60.0},
		 {"anim": "attack2", "damage": 13.0, "use_range": 30.0, "total": 0.64, "hit_from": 0.27, "hit_to": 0.42, "hit_offset": Vector2(20, -20), "hit_size": Vector2(36, 38), "lunge": 40.0}])
	make_enemy("archer", "archer", enemy, Vector2(0, -30), Vector2(10, 26),
		{"display_name": "亡者の弓兵", "max_hp": 34.0, "souls": 50, "move_speed": 40.0, "poise_max": 1.0, "sight_range": 210.0, "sight_height": 90.0,
		 "keep_distance": 120.0, "attack_cooldown": 1.5, "projectile": load("res://scenes/props/arrow.tscn")},
		[{"anim": "attack", "damage": 14.0, "use_range": 210.0, "total": 1.0, "hit_from": 0.67, "hit_to": 0.7, "ranged": true, "sfx": "arrow"}])
	make_enemy("heavy_knight", "heavy", enemy, Vector2(0, -44), Vector2(16, 40),
		{"display_name": "黒鉄の重騎士", "max_hp": 190.0, "souls": 180, "move_speed": 30.0, "poise_max": 4.0, "attack_cooldown": 1.1, "sight_range": 170.0},
		[{"anim": "attack", "damage": 34.0, "use_range": 52.0, "total": 1.0, "hit_from": 0.5, "hit_to": 0.68, "hit_offset": Vector2(34, -26), "hit_size": Vector2(56, 52), "lunge": 50.0, "knockback": 220.0, "sfx": "swing_heavy"},
		 {"anim": "attack2", "damage": 14.0, "use_range": 34.0, "total": 0.7, "hit_from": 0.3, "hit_to": 0.45, "hit_offset": Vector2(20, -22), "hit_size": Vector2(30, 38), "lunge": 120.0, "knockback": 260.0}])
	make_enemy("bat", "bat", enemy, Vector2.ZERO, Vector2(12, 10),
		{"display_name": "城のコウモリ", "max_hp": 18.0, "souls": 15, "move_speed": 72.0, "poise_max": 1.0, "flying": true, "sight_range": 130.0, "sight_height": 120.0, "attack_cooldown": 1.3, "leash": 400.0},
		[{"anim": "attack", "damage": 9.0, "use_range": 90.0, "total": 0.8, "hit_from": 0.3, "hit_to": 0.65, "hit_offset": Vector2(0, 0), "hit_size": Vector2(18, 16), "lunge": 190.0, "knockback": 90.0, "sfx": ""}])
	make_enemy("boss_ash_king", "boss", "res://scripts/enemies/boss.gd", Vector2(0, -85), Vector2(26, 62),
		{"display_name": "灰冠の王", "max_hp": 700.0, "souls": 1500, "move_speed": 42.0, "poise_max": 14.0, "attack_cooldown": 1.0,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "shockwave": load("res://scenes/props/shockwave.tscn")},
		[{"anim": "slash", "damage": 30.0, "use_range": 78.0, "total": 0.83, "hit_from": 0.42, "hit_to": 0.58, "hit_offset": Vector2(46, -46), "hit_size": Vector2(84, 92), "lunge": 60.0, "knockback": 220.0, "sfx": "swing_heavy"},
		 {"anim": "sweep", "damage": 24.0, "use_range": 88.0, "total": 0.67, "hit_from": 0.33, "hit_to": 0.5, "hit_offset": Vector2(28, -38), "hit_size": Vector2(124, 76), "lunge": 40.0, "knockback": 200.0, "sfx": "swing_heavy"},
		 {"anim": "thrust", "damage": 28.0, "use_range": 175.0, "min_range": 70.0, "total": 0.83, "hit_from": 0.42, "hit_to": 0.58, "hit_offset": Vector2(64, -52), "hit_size": Vector2(100, 24), "lunge": 520.0, "knockback": 240.0, "sfx": "swing_heavy"},
		 {"anim": "leap", "damage": 0.0, "use_range": 420.0, "min_range": 120.0, "total": 3.0, "hit_from": 9.0, "hit_to": 9.0, "sfx": ""},
		 {"anim": "slam", "damage": 34.0, "use_range": 0.0, "total": 0.7, "hit_from": 0.0, "hit_to": 0.14, "hit_offset": Vector2(26, -24), "hit_size": Vector2(116, 48), "knockback": 260.0, "unblockable": true, "sfx": "slam"}])


# ---------------------------------------------------------------- 画面
func build_ui() -> void:
	var hud := CanvasLayer.new()
	hud.name = "Hud"
	hud.set_script(load("res://scripts/ui/hud.gd"))
	save_scene(hud, "res://scenes/ui/hud.tscn")

	var main := Control.new()
	main.name = "Title"
	main.set_anchors_preset(Control.PRESET_FULL_RECT)
	main.set_script(load("res://scripts/ui/title.gd"))
	for item in [["sky", 1.0], ["far_castle", 1.0], ["near_castle", 1.0]]:
		var tr := TextureRect.new()
		tr.name = String(item[0]).capitalize().replace(" ", "")
		tr.texture = load("res://assets/background/%s.png" % item[0])
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		main.add_child(tr)
	var shade := ColorRect.new()
	shade.name = "Shade"
	shade.color = Color(0.02, 0.02, 0.06, 0.45)
	shade.size = Vector2(480, 270)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.add_child(shade)
	save_scene(main, "res://scenes/main.tscn")


# ---------------------------------------------------------------- 第1ステージ
var solid := {}
var ground_layer: TileMapLayer
var back_layer: TileMapLayer
var decor_layer: TileMapLayer
var level_root: Node2D
var rng := RandomNumberGenerator.new()


func fill(x0: int, y0: int, x1: int, y1: int) -> void:
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			solid[Vector2i(x, y)] = true


func carve(x0: int, y0: int, x1: int, y1: int) -> void:
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			solid.erase(Vector2i(x, y))


func plat(x0: int, x1: int, y: int) -> void:
	for x in range(x0, x1 + 1):
		var t := 5
		if x == x0: t = 4
		elif x == x1: t = 6
		ground_layer.set_cell(Vector2i(x, y), 0, Vector2i(t, 0))


func back(x0: int, y0: int, x1: int, y1: int) -> void:
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			if solid.has(Vector2i(x, y)):
				continue
			var r := rng.randf()
			var c := Vector2i(4 + rng.randi() % 4, 1)
			if r > 0.86:
				c = Vector2i(4 + rng.randi() % 4, 2)
			back_layer.set_cell(Vector2i(x, y), 0, c)


func pillar(x: int, y0: int, y1: int) -> void:
	for y in range(y0, y1 + 1):
		var t := 5
		if y == y0: t = 4
		elif y == y1: t = 6
		decor_layer.set_cell(Vector2i(x, y), 0, Vector2i(t, 3))


func group(node_name: String) -> Node2D:
	var n := Node2D.new()
	n.name = node_name
	level_root.add_child(n)
	return n


## マス目の位置（x, 地面の行）に、シーンを置く。足元が地面の上にくる
func put(parent: Node, scene: String, tx: float, ty: float, node_name := "") -> Node2D:
	var n: Node2D = inst("res://scenes/%s.tscn" % scene)
	n.position = Vector2(tx * T + 8.0, ty * T)
	if node_name != "":
		n.name = node_name
	parent.add_child(n, true)
	return n


func build_level() -> void:
	rng.seed = 12345
	solid.clear()
	level_root = Node2D.new()
	level_root.name = "Stage1Castle"
	level_root.set_script(load("res://scripts/world/level.gd"))

	# --- 遠景 ---
	var bgs := [["Sky", "sky", 0.02, 0.0], ["FarCastle", "far_castle", 0.12, 14.0], ["NearCastle", "near_castle", 0.3, 34.0]]
	var bg_group := group("Background")
	bg_group.z_index = -100
	for b in bgs:
		var px := Parallax2D.new()
		px.name = b[0]
		px.scroll_scale = Vector2(b[2], 0.0)
		px.repeat_size = Vector2(480, 0)
		px.repeat_times = 3
		px.follow_viewport = true
		var sp := Sprite2D.new()
		sp.name = "Sprite"
		sp.texture = load("res://assets/background/%s.png" % b[1])
		sp.centered = false
		sp.position = Vector2(0, b[3])
		px.add_child(sp)
		bg_group.add_child(px)

	var dark := CanvasModulate.new()
	dark.name = "Darkness"
	dark.color = Color(0.7, 0.7, 0.86)
	level_root.add_child(dark)

	var ts: TileSet = load("res://resources/castle_tileset.tres")
	back_layer = TileMapLayer.new()
	back_layer.name = "BackWall"
	back_layer.tile_set = ts
	back_layer.z_index = -20
	back_layer.collision_enabled = false
	level_root.add_child(back_layer)
	decor_layer = TileMapLayer.new()
	decor_layer.name = "Decor"
	decor_layer.tile_set = ts
	decor_layer.z_index = -15
	decor_layer.collision_enabled = false
	level_root.add_child(decor_layer)
	ground_layer = TileMapLayer.new()
	ground_layer.name = "Ground"
	ground_layer.tile_set = ts
	level_root.add_child(ground_layer)

	# ======== 地形（1マス=16ピクセル。x=横、y=縦） ========
	# A：城門の前（外）
	fill(0, 0, 1, 40)
	fill(0, 30, 51, 40)
	# B：入口の広間（穴をとびこえて中へ）
	fill(56, 30, 170, 40)
	fill(60, 0, 99, 16)
	fill(60, 17, 62, 24)
	# C：大広間（天井が高い・足場あり）
	fill(100, 0, 199, 9)
	# D：階段をのぼる
	for i in 8:
		fill(164 + i * 3, 29 - i, 199, 40)
	fill(198, 10, 199, 16)
	# E：城壁の上（外・穴あり）
	fill(200, 22, 213, 40)
	fill(218, 22, 231, 40)
	fill(234, 24, 235, 40)
	fill(238, 22, 269, 40)
	# F：塔の通路
	fill(270, 22, 351, 40)
	fill(270, 0, 349, 12)
	fill(270, 13, 271, 16)
	carve(284, 22, 287, 23)
	# G・H：王の間
	fill(350, 0, 401, 5)
	fill(350, 6, 351, 16)
	fill(352, 22, 401, 40)
	fill(400, 6, 401, 21)

	var cells: Array[Vector2i] = []
	for c in solid:
		cells.append(c)
	ground_layer.set_cells_terrain_connect(cells, 0, 0, false)

	# 木の足場
	plat(106, 112, 27)
	plat(116, 124, 24)
	plat(128, 138, 21)
	plat(142, 148, 24)
	plat(151, 156, 27)
	plat(72, 78, 27)
	plat(298, 304, 19)

	# 奥の壁
	back(63, 17, 99, 29)
	back(100, 10, 199, 29)
	back(270, 13, 349, 21)
	back(350, 6, 399, 21)
	back(284, 22, 287, 23)
	for x in range(200, 270):   # 城壁のぎざぎざ
		if not solid.has(Vector2i(x, 21)) and solid.has(Vector2i(x, 22)):
			back_layer.set_cell(Vector2i(x, 21), 0, Vector2i(4 + x % 4, 1))
			if x % 4 < 2:
				back_layer.set_cell(Vector2i(x, 20), 0, Vector2i(4 + x % 4, 1))
	for x in range(104, 160, 10):
		pillar(x, 10, 29)
	for x in range(358, 396, 9):
		pillar(x, 6, 21)
	for x in [276, 292, 308, 324, 340]:
		pillar(x, 13, 21)
	# 出口の暗い穴
	for x in [396, 397]:
		for y in range(18, 22):
			decor_layer.set_cell(Vector2i(x, y), 0, Vector2i(7, 3))

	# ======== 飾り ========
	var props := group("Props")
	put(props, "props/portcullis", 4, 30)
	for x in [20, 36, 48]:
		put(props, "props/candle", x, 30)
	for x in range(66, 100, 9):
		put(props, "props/torch", x, 26)
	for x in range(109, 160, 10):
		put(props, "props/torch", x, 25)
	for x in [112, 132, 152]:
		put(props, "props/window", x - 3.5, 20)
	for x in [117, 127, 137, 147]:
		put(props, "props/banner", x - 0.5, 10)
	for i in 8:
		if i % 2 == 0:
			put(props, "props/torch", 165 + i * 3, 25 - i)
	put(props, "props/torch", 190, 18)
	for x in [204, 222, 242, 258]:
		put(props, "props/candle", x, 22)
	for x in range(274, 348, 8):
		put(props, "props/torch", x + 4, 18)
	put(props, "props/chain", 280, 13)
	put(props, "props/chain", 296, 13)
	put(props, "props/chain", 314, 13)
	put(props, "props/skulls", 290, 22)
	put(props, "props/skulls", 322, 22)
	put(props, "props/skulls", 86, 30)
	put(props, "props/statue", 332, 22)
	put(props, "props/statue", 345, 22)
	put(props, "props/throne", 391, 22)
	for x in [362, 371, 380]:
		put(props, "props/window", x + 0.5, 15)
	for x in [357, 366, 375, 384, 393]:
		put(props, "props/banner", x + 0.5, 6)
	for x in [354, 363, 372, 381, 399]:
		put(props, "props/torch", x, 18)
	put(props, "props/candle", 387, 22)
	put(props, "props/candle", 395, 22)

	var sp: Node2D = inst("res://scenes/props/spikes.tscn")
	sp.position = Vector2(284 * T, 24 * T)
	props.add_child(sp)

	# ======== かがり火・門 ========
	var points := group("Checkpoints")
	var b1 := put(points, "props/bonfire", 12, 30, "Bonfire1")
	b1.set("bonfire_id", "castle_gate")
	b1.set("start_lit", true)
	var b2 := put(points, "props/bonfire", 192, 22, "Bonfire2")
	b2.set("bonfire_id", "castle_stairs")
	var b3 := put(points, "props/bonfire", 338, 22, "Bonfire3")
	b3.set("bonfire_id", "castle_throne_door")
	var b4 := put(points, "props/bonfire", 374, 22, "Bonfire4")
	b4.set("bonfire_id", "castle_throne")
	b4.set("hidden_until_boss", true)
	var gate := put(points, "props/fog_gate", 350.5, 22, "FogGate")
	gate.add_to_group("boss_gates", true)
	put(points, "props/exit_door", 396.5, 22, "ExitDoor")

	# ======== 敵 ========
	var enemies := group("Enemies")
	for p in [[28, 30], [42, 30], [70, 30], [84, 30], [94, 30], [112, 30], [134, 30], [146, 30], [189, 22], [244, 22], [256, 22], [278, 22], [312, 22], [320, 22]]:
		put(enemies, "enemies/soldier", p[0], p[1])
	for p in [[75, 27], [133, 21], [228, 22], [264, 22], [301, 19], [328, 22]]:
		put(enemies, "enemies/archer", p[0], p[1])
	for p in [[120, 12], [144, 12], [208, 15], [224, 14], [248, 14]]:
		put(enemies, "enemies/bat", p[0], p[1])
	put(enemies, "enemies/heavy_knight", 158, 30)
	put(enemies, "enemies/heavy_knight", 302, 22)
	var boss := put(enemies, "enemies/boss_ash_king", 386, 22, "Boss")
	boss.add_to_group("boss", true)

	# ======== 操作の案内 ========
	var hints := group("Hints")
	hints.z_index = -6
	for h in [[6.5, "←→：移動\n↑：ジャンプ"], [19.0, "A：攻撃（3回まで連続）\nS：強攻撃"], [35.0, "D：回避　W：防御\nQ：回復"]]:
		var l := Label.new()
		l.name = "Hint"
		l.text = h[1]
		l.position = Vector2(h[0] * T, 25 * T)
		l.add_theme_color_override("font_color", Color(0.85, 0.85, 0.95))
		l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.05))
		l.add_theme_constant_override("outline_size", 4)
		hints.add_child(l, true)

	# ======== プレイヤーと画面表示 ========
	var player := put(level_root, "player", 8, 30, "Player")
	player.z_index = 2
	var hud := inst("res://scenes/ui/hud.tscn")
	hud.name = "Hud"
	level_root.add_child(hud)

	save_scene(level_root, "res://scenes/levels/stage1_castle.tscn")
