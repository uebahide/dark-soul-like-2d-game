extends Node
## 【最初に一度だけ使った、組み立て用スクリプト】
## 画像からアニメーション・タイルセット・各シーン・第1ステージを作る。
## もう一度動かすと、エディタで直したシーンが上書きされるので注意。
## 使い方：godot --headless --path . res://tools/builder.tscn -- [what]
##   what = all / assets / scenes / level / input（省略すると all）
##   input だけは安全：キーの割り当て（project.godot）だけを書き直す

const T := 16
const THEMES := ["castle", "forest", "dungeon", "cathedral", "forge", "tomb"]
## ステージの順番（この順に出口がつながる）
const STAGES := ["forest", "castle", "dungeon", "cathedral", "forge", "tomb"]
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
		for theme in THEMES:
			build_tileset(theme)
	if what in ["all", "scenes"]:
		build_effects()
		build_props()
		build_props2()
		build_player()
		build_enemies()
		build_enemies2()
		build_ui()
	if what in ["all", "level"]:
		# 「level forest」のように名前をつけると、そのステージだけ作り直す
		var only: String = args[1] if args.size() > 1 else ""
		for stage in STAGES:
			if only == "" or only == stage:
				call("build_level_" + stage)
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
		"skill": [key(KEY_F), pad(JOY_BUTTON_LEFT_STICK)],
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
	strip_frames("flame", 16, 48, {"default": [0, 4, 12.0, true]}, "flame")


# ---------------------------------------------------------------- タイルセット
func build_tileset(theme: String) -> void:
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
	src.texture = load("res://assets/tiles/%s_tiles.png" % theme)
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
	ResourceSaver.save(ts, "res://resources/%s_tileset.tres" % theme)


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
	p.set("light_blade", load("res://scenes/props/light_blade.tscn"))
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
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "reward_skill": "plunge", "shockwave": load("res://scenes/props/shockwave.tscn")},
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
	for item in [["castle_sky", 1.0], ["castle_far", 1.0], ["castle_near", 1.0]]:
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


# ================================================================ 追加の小物・仕掛け・弾
func shot(file: String, node_name: String, tex: String, size: Vector2, props: Dictionary, light_color: Color, tint := Color.WHITE) -> void:
	var a := Area2D.new()
	a.name = node_name
	a.collision_layer = 0
	a.collision_mask = 3
	a.set_script(load("res://scripts/enemies/projectile.gd"))
	for k in props:
		a.set(k, props[k])
	col(a, rect_shape(size))
	var sp := Sprite2D.new()
	sp.name = "Sprite"
	sp.texture = load("res://assets/props/%s.png" % tex)
	sp.modulate = tint
	a.add_child(sp)
	light(a, Vector2.ZERO, light_color, 0.8, 0.5, false)
	save_scene(a, "res://scenes/props/%s.tscn" % file)


func build_props2() -> void:
	simple_prop("gravestone", Vector2(0, -13), "gravestone", -3)
	simple_prop("cross", Vector2(0, -15), "cross", -3)
	simple_prop("dead_tree", Vector2(0, -32), "dead_tree", -6)
	simple_prop("cage", Vector2(0, 24), "cage")
	simple_prop("bell", Vector2(0, 22), "bell")
	simple_prop("anvil", Vector2(0, -9), "anvil", -3)
	simple_prop("sarcophagus", Vector2(0, -11), "sarcophagus", -3)
	var cr := Node2D.new()
	cr.name = "Crystal"
	cr.z_index = -3
	var crs := Sprite2D.new()
	crs.name = "Sprite"
	crs.texture = load("res://assets/props/crystal.png")
	crs.offset = Vector2(0, -14)
	cr.add_child(crs)
	light(cr, Vector2(0, -14), Color(0.5, 0.85, 1.0), 0.9, 1.3, false)
	save_scene(cr, "res://scenes/props/crystal.tscn")

	# 弾
	shot("orb", "Orb", "orb", Vector2(8, 8), {"speed": 95.0, "life_time": 4.0, "homing": 1.1, "rotate_to_aim": false, "knockback": 90.0}, Color(0.75, 0.5, 1.0))
	shot("fireball", "Fireball", "fireball", Vector2(9, 9), {"speed": 175.0, "life_time": 3.0, "rotate_to_aim": false, "knockback": 130.0}, Color(1.0, 0.55, 0.2))
	shot("ice_shard", "IceShard", "ice_shard", Vector2(12, 4), {"speed": 215.0, "life_time": 3.0, "knockback": 110.0}, Color(0.5, 0.85, 1.0))
	# 衝撃波の色ちがい（水・氷）
	for v in [["water_wave", Color(0.4, 0.9, 1.3)], ["ice_wave", Color(0.7, 1.1, 1.5)]]:
		var w: Node2D = inst("res://scenes/props/shockwave.tscn")
		w.modulate = v[1]
		(w.get_node("Light") as PointLight2D).color = Color(0.4, 0.8, 1.0)
		var ps := PackedScene.new()
		ps.pack(w)
		ResourceSaver.save(ps, "res://scenes/props/%s.tscn" % v[0])
		w.free()

	# 技「光の刃」
	var lb := Area2D.new()
	lb.name = "LightBlade"
	lb.collision_layer = 0
	lb.collision_mask = 5
	lb.set_script(load("res://scripts/player/light_blade.gd"))
	col(lb, rect_shape(Vector2(12, 22)))
	var ls := Sprite2D.new()
	ls.name = "Sprite"
	ls.texture = load("res://assets/props/light_blade.png")
	lb.add_child(ls)
	light(lb, Vector2.ZERO, Color(0.5, 0.9, 1.0), 1.0, 0.7, false)
	save_scene(lb, "res://scenes/props/light_blade.tscn")

	# 炎の吹き出し口
	var fj := Area2D.new()
	fj.name = "FlameJet"
	fj.collision_layer = 0
	fj.collision_mask = 2
	fj.z_index = -2
	fj.set_script(load("res://scripts/world/flame_jet.gd"))
	col(fj, rect_shape(Vector2(10, 42)), Vector2(0, -23))
	var fl := Node2D.new()
	fl.name = "Flame"
	fj.add_child(fl)
	var fs := anim_sprite("flame", "default")
	fs.offset = Vector2(0, -24)
	fl.add_child(fs)
	var nz := Sprite2D.new()
	nz.name = "Nozzle"
	nz.texture = load("res://assets/props/nozzle.png")
	nz.offset = Vector2(0, -4)
	fj.add_child(nz)
	light(fj, Vector2(0, -20), Color(1.0, 0.55, 0.2), 1.0, 1.2, false)
	save_scene(fj, "res://scenes/props/flame_jet.tscn")

	# 動く足場（3マスぶん）
	var mp := AnimatableBody2D.new()
	mp.name = "MovingPlatform"
	mp.collision_layer = 1
	mp.collision_mask = 0
	mp.set_script(load("res://scripts/world/moving_platform.gd"))
	var mshape := col(mp, rect_shape(Vector2(48, 8)), Vector2(0, 4))
	mshape.one_way_collision = true   # 下からはすり抜ける（下にいても、はさまれない）
	var ms := Sprite2D.new()
	ms.name = "Sprite"
	ms.texture = load("res://assets/props/platform.png")
	ms.offset = Vector2(0, 6)
	mp.add_child(ms)
	save_scene(mp, "res://scenes/props/moving_platform.tscn")

	# くずれる床（2マスぶん）
	var ff := StaticBody2D.new()
	ff.name = "FallingFloor"
	ff.collision_layer = 1
	ff.collision_mask = 0
	ff.set_script(load("res://scripts/world/falling_floor.gd"))
	col(ff, rect_shape(Vector2(32, 8)), Vector2(0, 4))
	var fsp := Sprite2D.new()
	fsp.name = "Sprite"
	fsp.texture = load("res://assets/props/falling_floor.png")
	fsp.offset = Vector2(0, 6)
	ff.add_child(fsp)
	var sen := Area2D.new()
	sen.name = "Sensor"
	sen.collision_layer = 0
	sen.collision_mask = 2
	ff.add_child(sen)
	col(sen, rect_shape(Vector2(30, 6)), Vector2(0, -3))
	save_scene(ff, "res://scenes/props/falling_floor.tscn")

	# 石碑（技を覚える）
	var st := Area2D.new()
	st.name = "SkillStone"
	st.collision_layer = 0
	st.collision_mask = 2
	st.z_index = -2
	st.set_script(load("res://scripts/world/skill_stone.gd"))
	col(st, rect_shape(Vector2(36, 40)), Vector2(0, -20))
	var ss := Sprite2D.new()
	ss.name = "Sprite"
	ss.texture = load("res://assets/props/skill_stone.png")
	ss.offset = Vector2(0, -18)
	st.add_child(ss)
	light(st, Vector2(0, -18), Color(0.45, 0.9, 1.0), 0.9, 1.0, false)
	save_scene(st, "res://scenes/props/skill_stone.tscn")


# ================================================================ 追加の敵とボス
func build_enemies2() -> void:
	var enemy := "res://scripts/enemies/enemy.gd"
	var boss := "res://scripts/enemies/boss.gd"
	var sword1 := {"anim": "attack", "damage": 15.0, "use_range": 36.0, "total": 0.82, "hit_from": 0.36, "hit_to": 0.52, "hit_offset": Vector2(22, -17), "hit_size": Vector2(38, 34), "lunge": 60.0}
	var sword2 := {"anim": "attack2", "damage": 12.0, "use_range": 30.0, "total": 0.64, "hit_from": 0.27, "hit_to": 0.42, "hit_offset": Vector2(20, -20), "hit_size": Vector2(36, 38), "lunge": 40.0}
	var heavy1 := {"anim": "attack", "damage": 34.0, "use_range": 52.0, "total": 1.0, "hit_from": 0.5, "hit_to": 0.68, "hit_offset": Vector2(34, -26), "hit_size": Vector2(56, 52), "lunge": 50.0, "knockback": 220.0, "sfx": "swing_heavy"}
	var heavy2 := {"anim": "attack2", "damage": 14.0, "use_range": 34.0, "total": 0.7, "hit_from": 0.3, "hit_to": 0.45, "hit_offset": Vector2(20, -22), "hit_size": Vector2(30, 38), "lunge": 120.0, "knockback": 260.0}
	var swoop := {"anim": "attack", "damage": 9.0, "use_range": 90.0, "total": 0.8, "hit_from": 0.3, "hit_to": 0.65, "hit_offset": Vector2(0, 0), "hit_size": Vector2(18, 16), "lunge": 190.0, "knockback": 90.0, "sfx": ""}
	var fly := {"poise_max": 1.0, "flying": true, "sight_range": 130.0, "sight_height": 120.0, "attack_cooldown": 1.3, "leash": 400.0}

	# ---- 第1ステージ：枯れ森と墓地 ----
	make_enemy("skeleton", "skeleton", enemy, Vector2(0, -30), Vector2(10, 26),
		{"display_name": "墓場の骸骨", "max_hp": 38.0, "souls": 35, "move_speed": 42.0, "poise_max": 1.0, "revives": 1},
		[sword1.merged({"damage": 13.0}), sword2.merged({"damage": 11.0})])
	make_enemy("crow", "crow", enemy, Vector2.ZERO, Vector2(12, 10),
		fly.merged({"display_name": "墓場のカラス", "max_hp": 14.0, "souls": 15, "move_speed": 80.0}), [swoop.merged({"damage": 8.0})])
	make_enemy("wolf", "wolf", enemy, Vector2(0, -18), Vector2(20, 14),
		{"display_name": "飢えた狼", "max_hp": 36.0, "souls": 45, "move_speed": 92.0, "poise_max": 1.0, "sight_range": 170.0, "attack_cooldown": 1.2},
		[{"anim": "attack", "damage": 14.0, "use_range": 62.0, "min_range": 0.0, "total": 0.66, "hit_from": 0.3, "hit_to": 0.48, "hit_offset": Vector2(14, -10), "hit_size": Vector2(26, 20), "lunge": 250.0, "knockback": 150.0, "sfx": "swing"}])
	make_enemy("boss_grave_wolf", "boss_wolf", boss, Vector2(0, -65), Vector2(64, 44),
		{"display_name": "墓守の大狼", "boss_id": "grave_wolf", "max_hp": 520.0, "souls": 900, "move_speed": 64.0, "poise_max": 11.0, "attack_cooldown": 1.15,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "大狼は土に還った", "reward_skill": "double_jump",
		 "summon": load("res://scenes/enemies/wolf.tscn"), "summon_count": 2},
		[{"anim": "slash", "damage": 22.0, "use_range": 84.0, "total": 0.83, "hit_from": 0.42, "hit_to": 0.58, "hit_offset": Vector2(56, -30), "hit_size": Vector2(64, 50), "lunge": 150.0, "knockback": 200.0, "sfx": "swing_heavy"},
		 {"anim": "sweep", "damage": 18.0, "use_range": 70.0, "total": 0.67, "hit_from": 0.33, "hit_to": 0.5, "hit_offset": Vector2(40, -30), "hit_size": Vector2(90, 60), "lunge": 40.0, "knockback": 180.0, "sfx": "swing_heavy"},
		 {"anim": "thrust", "damage": 24.0, "use_range": 220.0, "min_range": 90.0, "total": 0.83, "hit_from": 0.42, "hit_to": 0.66, "hit_offset": Vector2(40, -26), "hit_size": Vector2(80, 44), "lunge": 520.0, "knockback": 240.0, "sfx": "roar"},
		 {"anim": "leap", "damage": 0.0, "use_range": 420.0, "min_range": 130.0, "total": 3.0, "hit_from": 9.0, "hit_to": 9.0, "sfx": ""},
		 {"anim": "slam", "damage": 26.0, "use_range": 0.0, "total": 0.6, "hit_from": 0.0, "hit_to": 0.14, "hit_offset": Vector2(20, -22), "hit_size": Vector2(110, 44), "knockback": 240.0, "unblockable": true, "sfx": "slam"}])

	# ---- 第3ステージ：地下牢と水路 ----
	make_enemy("fishman", "fishman", enemy, Vector2(0, -30), Vector2(10, 26),
		{"display_name": "水路の魚人", "max_hp": 70.0, "souls": 70, "move_speed": 50.0, "poise_max": 1.5},
		[sword1.merged({"damage": 19.0, "use_range": 44.0, "hit_size": Vector2(48, 34), "hit_offset": Vector2(26, -17)}), sword2.merged({"damage": 15.0, "use_range": 38.0})])
	make_enemy("jailer", "jailer", enemy, Vector2(0, -44), Vector2(16, 40),
		{"display_name": "鎖の獄卒", "max_hp": 210.0, "souls": 220, "move_speed": 30.0, "poise_max": 4.0, "attack_cooldown": 1.1, "sight_range": 170.0},
		[heavy1.merged({"damage": 38.0}), heavy2.merged({"damage": 16.0})])
	make_enemy("boss_warden", "boss_warden", boss, Vector2(0, -85), Vector2(28, 62),
		{"display_name": "溺れた獄長", "boss_id": "drowned_warden", "max_hp": 820.0, "souls": 2200, "move_speed": 38.0, "poise_max": 16.0, "attack_cooldown": 1.05,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "獄長は水底に沈んだ", "reward_skill": "air_dash",
		 "shockwave": load("res://scenes/props/water_wave.tscn"), "shockwave_from_phase": 1, "summon": load("res://scenes/enemies/fishman.tscn"), "summon_count": 2},
		[{"anim": "slash", "damage": 34.0, "use_range": 80.0, "total": 0.83, "hit_from": 0.42, "hit_to": 0.58, "hit_offset": Vector2(48, -46), "hit_size": Vector2(88, 92), "lunge": 50.0, "knockback": 230.0, "sfx": "swing_heavy"},
		 {"anim": "sweep", "damage": 27.0, "use_range": 90.0, "total": 0.67, "hit_from": 0.33, "hit_to": 0.5, "hit_offset": Vector2(28, -38), "hit_size": Vector2(128, 76), "lunge": 40.0, "knockback": 210.0, "sfx": "swing_heavy"},
		 {"anim": "leap", "damage": 0.0, "use_range": 420.0, "min_range": 110.0, "total": 3.0, "hit_from": 9.0, "hit_to": 9.0, "sfx": ""},
		 {"anim": "slam", "damage": 38.0, "use_range": 0.0, "total": 0.7, "hit_from": 0.0, "hit_to": 0.14, "hit_offset": Vector2(26, -24), "hit_size": Vector2(120, 48), "knockback": 260.0, "unblockable": true, "sfx": "slam"}])

	# ---- 第4ステージ：灰の大聖堂 ----
	make_enemy("priest", "priest", enemy, Vector2(0, -30), Vector2(10, 26),
		{"display_name": "灰の司祭", "max_hp": 46.0, "souls": 90, "move_speed": 36.0, "poise_max": 1.0, "sight_range": 220.0, "sight_height": 100.0,
		 "keep_distance": 110.0, "attack_cooldown": 2.0, "projectile": load("res://scenes/props/orb.tscn")},
		[{"anim": "attack", "damage": 18.0, "use_range": 220.0, "total": 1.0, "hit_from": 0.6, "hit_to": 0.63, "ranged": true, "sfx": "magic"}])
	make_enemy("paladin", "paladin", enemy, Vector2(0, -44), Vector2(16, 40),
		{"display_name": "白銀の聖騎士", "max_hp": 200.0, "souls": 260, "move_speed": 32.0, "poise_max": 4.0, "attack_cooldown": 1.0, "sight_range": 170.0, "front_guard": 0.8},
		[heavy1.merged({"damage": 36.0}), heavy2.merged({"damage": 18.0})])
	make_enemy("boss_bishop", "boss_bishop", boss, Vector2(0, -85), Vector2(24, 60),
		{"display_name": "鐘の司教", "boss_id": "bell_bishop", "max_hp": 860.0, "souls": 3000, "move_speed": 40.0, "poise_max": 13.0, "attack_cooldown": 1.0,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "鐘の音が止んだ", "reward_skill": "light_blade",
		 "projectile": load("res://scenes/props/orb.tscn"), "volley": 2, "teleports": true, "shockwave": load("res://scenes/props/shockwave.tscn")},
		[{"anim": "slash", "damage": 32.0, "use_range": 84.0, "total": 0.83, "hit_from": 0.42, "hit_to": 0.58, "hit_offset": Vector2(48, -44), "hit_size": Vector2(92, 88), "lunge": 60.0, "knockback": 220.0, "sfx": "swing_heavy"},
		 {"anim": "sweep", "damage": 26.0, "use_range": 92.0, "total": 0.67, "hit_from": 0.33, "hit_to": 0.5, "hit_offset": Vector2(30, -36), "hit_size": Vector2(130, 72), "lunge": 40.0, "knockback": 200.0, "sfx": "swing_heavy"},
		 {"anim": "cast", "damage": 20.0, "use_range": 420.0, "min_range": 96.0, "total": 0.9, "hit_from": 0.5, "hit_to": 0.53, "ranged": true, "sfx": "magic"},
		 {"anim": "leap", "damage": 0.0, "use_range": 300.0, "min_range": 150.0, "total": 3.0, "hit_from": 9.0, "hit_to": 9.0, "sfx": ""},
		 {"anim": "slam", "damage": 34.0, "use_range": 0.0, "total": 0.7, "hit_from": 0.0, "hit_to": 0.14, "hit_offset": Vector2(26, -24), "hit_size": Vector2(110, 48), "knockback": 260.0, "unblockable": true, "sfx": "slam"}])

	# ---- 第5ステージ：溶鉱の鍛冶場 ----
	make_enemy("smith", "smith", enemy, Vector2(0, -30), Vector2(10, 26),
		{"display_name": "煤の鍛冶兵", "max_hp": 85.0, "souls": 110, "move_speed": 48.0, "poise_max": 2.0},
		[sword1.merged({"damage": 23.0}), sword2.merged({"damage": 18.0})])
	make_enemy("ember_bat", "bat", enemy, Vector2.ZERO, Vector2(12, 10),
		fly.merged({"display_name": "火の粉コウモリ", "max_hp": 24.0, "souls": 40, "move_speed": 84.0, "tint": Color(1.7, 0.85, 0.45)}), [swoop.merged({"damage": 14.0})])
	make_enemy("forge_guard", "heavy", enemy, Vector2(0, -44), Vector2(16, 40),
		{"display_name": "溶鉄の番人", "max_hp": 250.0, "souls": 320, "move_speed": 30.0, "poise_max": 5.0, "attack_cooldown": 1.0, "sight_range": 170.0, "tint": Color(1.35, 0.78, 0.62)},
		[heavy1.merged({"damage": 42.0}), heavy2.merged({"damage": 20.0})])
	make_enemy("boss_giant", "boss_giant", boss, Vector2(0, -105), Vector2(34, 78),
		{"display_name": "火床の巨人", "boss_id": "forge_giant", "max_hp": 1050.0, "souls": 4000, "move_speed": 36.0, "poise_max": 18.0, "attack_cooldown": 1.1,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "巨人の火は消えた", "reward_skill": "flame_sword",
		 "projectile": load("res://scenes/props/fireball.tscn"), "rain": load("res://scenes/props/fireball.tscn"), "rain_count": 4,
		 "shockwave": load("res://scenes/props/shockwave.tscn"), "shockwave_from_phase": 1},
		[{"anim": "slash", "damage": 40.0, "use_range": 96.0, "total": 0.83, "hit_from": 0.42, "hit_to": 0.58, "hit_offset": Vector2(58, -54), "hit_size": Vector2(104, 108), "lunge": 50.0, "knockback": 250.0, "sfx": "swing_heavy"},
		 {"anim": "sweep", "damage": 32.0, "use_range": 106.0, "total": 0.67, "hit_from": 0.33, "hit_to": 0.5, "hit_offset": Vector2(34, -44), "hit_size": Vector2(150, 88), "lunge": 40.0, "knockback": 230.0, "sfx": "swing_heavy"},
		 {"anim": "cast", "damage": 22.0, "use_range": 420.0, "min_range": 130.0, "total": 0.9, "hit_from": 0.5, "hit_to": 0.53, "ranged": true, "sfx": "arrow"},
		 {"anim": "leap", "damage": 0.0, "use_range": 420.0, "min_range": 120.0, "total": 3.0, "hit_from": 9.0, "hit_to": 9.0, "sfx": ""},
		 {"anim": "slam", "damage": 42.0, "use_range": 0.0, "total": 0.7, "hit_from": 0.0, "hit_to": 0.14, "hit_offset": Vector2(30, -26), "hit_size": Vector2(136, 52), "knockback": 280.0, "unblockable": true, "sfx": "slam"}])

	# ---- 第6ステージ：凍った王墓 ----
	make_enemy("spearman", "spearman", enemy, Vector2(0, -30), Vector2(10, 26),
		{"display_name": "氷の槍兵", "max_hp": 95.0, "souls": 140, "move_speed": 50.0, "poise_max": 2.0},
		[sword1.merged({"damage": 25.0, "use_range": 46.0, "hit_size": Vector2(50, 34), "hit_offset": Vector2(27, -17)}), sword2.merged({"damage": 20.0, "use_range": 40.0})])
	make_enemy("ghost", "ghost", enemy, Vector2.ZERO, Vector2(12, 16),
		fly.merged({"display_name": "王墓の亡霊", "max_hp": 34.0, "souls": 60, "move_speed": 58.0, "ghost": true, "sight_range": 160.0}), [swoop.merged({"damage": 17.0, "lunge": 150.0})])
	make_enemy("ice_knight", "heavy", enemy, Vector2(0, -44), Vector2(16, 40),
		{"display_name": "凍てつく近衛", "max_hp": 280.0, "souls": 380, "move_speed": 30.0, "poise_max": 5.0, "attack_cooldown": 1.0, "sight_range": 170.0, "tint": Color(0.72, 1.0, 1.5)},
		[heavy1.merged({"damage": 46.0}), heavy2.merged({"damage": 22.0})])
	make_enemy("boss_first_king", "boss_first_king", boss, Vector2(0, -90), Vector2(26, 64),
		{"display_name": "最初の王", "boss_id": "first_king", "max_hp": 1250.0, "souls": 6000, "move_speed": 46.0, "poise_max": 16.0, "attack_cooldown": 0.95,
		 "sight_range": 600.0, "sight_height": 300.0, "leash": 2000.0, "death_text": "最初の王は眠りについた", "phase3_ratio": 0.28,
		 "projectile": load("res://scenes/props/ice_shard.tscn"), "volley": 3, "rain": load("res://scenes/props/ice_shard.tscn"), "rain_count": 5,
		 "shockwave": load("res://scenes/props/ice_wave.tscn"), "summon": load("res://scenes/enemies/ghost.tscn"), "summon_count": 2},
		[{"anim": "slash", "damage": 40.0, "use_range": 82.0, "total": 0.83, "hit_from": 0.42, "hit_to": 0.58, "hit_offset": Vector2(48, -48), "hit_size": Vector2(88, 96), "lunge": 60.0, "knockback": 230.0, "sfx": "swing_heavy"},
		 {"anim": "sweep", "damage": 32.0, "use_range": 92.0, "total": 0.67, "hit_from": 0.33, "hit_to": 0.5, "hit_offset": Vector2(30, -40), "hit_size": Vector2(130, 80), "lunge": 40.0, "knockback": 210.0, "sfx": "swing_heavy"},
		 {"anim": "thrust", "damage": 36.0, "use_range": 185.0, "min_range": 70.0, "total": 0.83, "hit_from": 0.42, "hit_to": 0.58, "hit_offset": Vector2(66, -54), "hit_size": Vector2(104, 26), "lunge": 540.0, "knockback": 250.0, "sfx": "swing_heavy"},
		 {"anim": "cast", "damage": 22.0, "use_range": 420.0, "min_range": 110.0, "total": 0.9, "hit_from": 0.5, "hit_to": 0.53, "ranged": true, "sfx": "arrow"},
		 {"anim": "leap", "damage": 0.0, "use_range": 420.0, "min_range": 120.0, "total": 3.0, "hit_from": 9.0, "hit_to": 9.0, "sfx": ""},
		 {"anim": "slam", "damage": 42.0, "use_range": 0.0, "total": 0.7, "hit_from": 0.0, "hit_to": 0.14, "hit_offset": Vector2(26, -24), "hit_size": Vector2(120, 48), "knockback": 270.0, "unblockable": true, "sfx": "slam"}])


# ================================================================ ステージを作る共通の道具
var floor_y := {}          # x（マス）→ その列の床の行
var props_group: Node2D
var points_group: Node2D
var enemies_group: Node2D
var hints_group: Node2D
var hazards_group: Node2D
var level_theme := "castle"
var level_stage := ""


func begin_level(node_name: String, stage: String, theme: String, title: String, subtitle: String, music: String, darkness: Color, slippery := false) -> void:
	rng.seed = hash(stage)
	solid.clear()
	floor_y.clear()
	level_theme = theme
	level_stage = stage
	level_root = Node2D.new()
	level_root.name = node_name
	level_root.set_script(load("res://scripts/world/level.gd"))
	level_root.set("stage_id", stage)
	level_root.set("stage_title", title)
	level_root.set("stage_subtitle", subtitle)
	level_root.set("music", music)
	level_root.set("darkness", darkness)
	level_root.set("slippery", slippery)

	# 遠景（3枚重ね。奥ほどゆっくり動く）
	var bg_group := group("Background")
	bg_group.z_index = -100
	for b in [["Sky", "sky", 0.02, 0.0], ["Far", "far", 0.12, 14.0], ["Near", "near", 0.3, 34.0]]:
		var px := Parallax2D.new()
		px.name = b[0]
		px.scroll_scale = Vector2(b[2], 0.0)
		px.repeat_size = Vector2(480, 0)
		px.repeat_times = 3
		px.follow_viewport = true
		var sp := Sprite2D.new()
		sp.name = "Sprite"
		sp.texture = load("res://assets/background/%s_%s.png" % [theme, b[1]])
		sp.centered = false
		sp.position = Vector2(0, b[3] if theme == "castle" else 0.0)
		px.add_child(sp)
		bg_group.add_child(px)

	var dark := CanvasModulate.new()
	dark.name = "Darkness"
	dark.color = darkness
	level_root.add_child(dark)

	var ts: TileSet = load("res://resources/%s_tileset.tres" % theme)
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


## 地形を決めおわったら呼ぶ。石のつながりを自動で選び、飾りなどの入れ物を用意する
func finish_terrain() -> void:
	var cells: Array[Vector2i] = []
	for c in solid:
		cells.append(c)
	ground_layer.set_cells_terrain_connect(cells, 0, 0, false)
	props_group = group("Props")
	hazards_group = group("Hazards")
	points_group = group("Checkpoints")
	enemies_group = group("Enemies")
	hints_group = group("Hints")
	hints_group.z_index = -6


func end_level(file: String, start_x: int) -> void:
	var player := put(level_root, "player", start_x, fy(start_x), "Player")
	player.z_index = 2
	var hud := inst("res://scenes/ui/hud.tscn")
	hud.name = "Hud"
	level_root.add_child(hud)
	save_scene(level_root, "res://scenes/levels/%s.tscn" % file)


## 床の高さを左から順に決める。[[ここまでのx, 床の行], …]。行が 0 なら穴
func profile(segments: Array) -> void:
	var x0 := 0
	for seg in segments:
		var x1: int = seg[0]
		var y: int = seg[1]
		if y > 0:
			fill(x0, y, x1 - 1, 40)
			for x in range(x0, x1):
				floor_y[x] = y
		x0 = x1


func fy(x: float) -> int:
	return floor_y.get(int(x), 30)


## 床の上（x の列）にものを置く
func deco(scene: String, xs: Array, dy := 0.0) -> void:
	for x in xs:
		put(props_group, "props/" + scene, x, fy(x) + dy)


func foes(scene: String, xs: Array) -> void:
	for x in xs:
		put(enemies_group, "enemies/" + scene, x, fy(x))


## 空中の敵（コウモリなど）。[[x, 行], …]
func fliers(scene: String, cells: Array) -> void:
	for c in cells:
		put(enemies_group, "enemies/" + scene, c[0], c[1])


func bonfire(x: int, id: String, lit := false) -> void:
	var b := put(points_group, "props/bonfire", x, fy(x))
	b.set("bonfire_id", id)
	if lit:
		b.set("start_lit", true)


func hint(x: float, y: float, text: String) -> void:
	var l := Label.new()
	l.name = "Hint"
	l.text = text
	l.position = Vector2(x * T, y * T)
	l.add_theme_color_override("font_color", Color(0.85, 0.85, 0.95))
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.05))
	l.add_theme_constant_override("outline_size", 4)
	hints_group.add_child(l, true)


## 水や溶岩の四角（マス単位）。top は上の行、rows は深さ
func pool(kind: String, x0: int, x1: int, top: float, rows: float) -> void:
	var a := Area2D.new()
	a.name = "Water" if kind == "water" else "Lava"
	a.collision_layer = 0
	a.collision_mask = 2
	a.z_index = 3
	a.position = Vector2(x0 * T, top * T)
	a.set_script(load("res://scripts/world/%s.gd" % kind))
	var size := Vector2((x1 - x0 + 1) * T, rows * T)
	col(a, rect_shape(size, true), size / 2.0)
	var body := ColorRect.new()
	body.name = "Body"
	body.size = size
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.color = Color(0.2, 0.5, 0.6, 0.45) if kind == "water" else Color(1.0, 0.42, 0.1, 0.95)
	a.add_child(body)
	var top_line := ColorRect.new()
	top_line.name = "Surface"
	top_line.size = Vector2(size.x, 2)
	top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_line.color = Color(0.6, 0.9, 0.95, 0.7) if kind == "water" else Color(1.0, 0.85, 0.4)
	a.add_child(top_line)
	if kind == "lava":
		var n := int(size.x / 48.0) + 1
		for i in n:
			var l := light(a, Vector2(size.x * (i + 0.5) / n, 0), Color(1.0, 0.5, 0.15), 0.9, 1.4)
			l.name = "Light%d" % i
	hazards_group.add_child(a, true)


## 溶岩の穴：x0〜x1 の床を2マス下げて、溶岩で満たす
func lava_pit(x0: int, x1: int, y: int) -> void:
	carve(x0, y, x1, y + 1)
	fill(x0, y + 2, x1, 40)


func lava_fill(x0: int, x1: int, y: int) -> void:
	pool("lava", x0, x1, y + 0.5, 1.5)


func jet(x: float, delay := 0.0) -> void:
	var j := put(hazards_group, "props/flame_jet", x, fy(x))
	j.set("start_delay", delay)


func mover(x: float, y: float, move: Vector2, period := 4.0, phase := 0.0) -> void:
	var m := put(hazards_group, "props/moving_platform", x, y)
	m.set("move", move)
	m.set("period", period)
	m.set("phase", phase)


func crumble(x: float, y: float) -> void:
	var c := put(hazards_group, "props/falling_floor", x, y)
	if level_theme == "tomb":
		c.modulate = Color(0.7, 0.95, 1.4)


func spikes(x: int, y: int) -> void:
	var sp: Node2D = inst("res://scenes/props/spikes.tscn")
	sp.position = Vector2(x * T, y * T)
	hazards_group.add_child(sp, true)


## ボス部屋（幅52マス）。gx=霧の門の列、fl=床の行。roof=false なら屋根なし（外）
func boss_room(gx: int, fl: int, boss_scene: String, boss_id: String, stage: String, next: String, roof := true) -> void:
	for x in range(gx, gx + 52):
		floor_y[x] = fl
	var b := put(points_group, "props/bonfire", gx + 24, fl, "BonfireBoss")
	b.set("bonfire_id", stage + "_boss")
	b.set("hidden_until_boss", true)
	var gate := put(points_group, "props/fog_gate", gx + 0.5, fl, "FogGate")
	gate.add_to_group("boss_gates", true)
	var door := put(points_group, "props/exit_door", gx + 46.5, fl, "ExitDoor")
	door.set("boss_id", boss_id)
	door.set("next_level", next)
	for x in [gx + 46, gx + 47]:
		for y in range(fl - 4, fl):
			decor_layer.set_cell(Vector2i(x, y), 0, Vector2i(7, 3))
	var boss := put(enemies_group, "enemies/" + boss_scene, gx + 36, fl, "Boss")
	boss.add_to_group("boss", true)


## ボス部屋の地形（finish_terrain の前に呼ぶ）
func boss_room_terrain(gx: int, fl: int, roof := true) -> void:
	fill(gx, fl, gx + 51, 40)
	fill(gx + 50, 0, gx + 51, fl - 1)
	if roof:
		fill(gx, 0, gx + 51, fl - 17)
		fill(gx, fl - 16, gx + 1, fl - 6)


func stage_path(stage: String) -> String:
	var i := STAGES.find(stage)
	return "res://scenes/levels/stage%d_%s.tscn" % [i + 1, stage]


func next_path(stage: String) -> String:
	var i := STAGES.find(stage)
	return stage_path(STAGES[i + 1]) if i + 1 < STAGES.size() else ""


func stage_title(stage: String) -> String:
	return "第%dステージ" % (STAGES.find(stage) + 1)


# ================================================================ 第1ステージ：枯れ森と墓地
func build_level_forest() -> void:
	begin_level("Stage1Forest", "forest", "forest", stage_title("forest"), "枯れ森と墓地", "music_forest", Color(0.8, 0.84, 0.98))
	fill(0, 0, 1, 40)
	profile([[40, 30], [43, 0], [70, 30], [92, 28], [95, 0], [120, 28], [142, 26], [146, 0], [172, 27], [250, 30], [253, 0], [300, 29]])
	boss_room_terrain(300, 29, false)
	finish_terrain()
	plat(190, 196, 27)
	plat(200, 207, 24)
	plat(212, 218, 27)
	plat(106, 111, 25)
	deco("dead_tree", [6, 24, 47, 60, 75, 88, 108, 123, 134, 150, 160, 258, 270, 283, 296, 310, 330, 346])
	deco("gravestone", [176, 180, 186, 193, 199, 205, 210, 216, 222, 228, 236, 243, 320, 338])
	deco("cross", [183, 196, 208, 220, 232, 240, 247, 326])
	deco("candle", [174, 189, 203, 214, 226, 245, 20, 36, 98, 156, 266])
	deco("skulls", [201, 234, 280])
	deco("candle", [304, 312, 334, 348])

	bonfire(11, "forest_1", true)
	bonfire(168, "forest_2")
	bonfire(292, "forest_3")
	boss_room(300, 29, "boss_grave_wolf", "grave_wolf", "forest", next_path("forest"), false)

	foes("wolf", [54, 66, 84, 100, 112, 126, 138, 154, 262, 274])
	foes("skeleton", [30, 78, 118, 178, 184, 198, 204, 212, 224, 230, 238, 244, 268, 284])
	fliers("crow", [[60, 22], [90, 19], [132, 17], [160, 18], [194, 20], [220, 20], [246, 21], [278, 20]])

	hint(6.5, 25, "←→：移動\n↑：ジャンプ")
	hint(18.0, 25, "A：攻撃（3回まで連続）\nS：強攻撃")
	hint(33.0, 25, "D：回避　W：防御\nQ：回復")
	hint(171.0, 21, "骸骨は 倒れても起き上がる\n倒れている間に もう一度 攻撃")
	end_level("stage1_forest", 8)


# ================================================================ 第2ステージ：暗いお城
func build_level_castle() -> void:
	begin_level("Stage2Castle", "castle", "castle", stage_title("castle"), "暗いお城", "music_castle", Color(0.7, 0.7, 0.86))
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
	for x in range(0, 402):
		floor_y[x] = 30 if x < 164 else 22
	finish_terrain()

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

	# ======== 飾り ========
	var props := props_group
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
	spikes(284, 24)

	# ======== かがり火・門 ========
	var points := points_group
	var b1 := put(points, "props/bonfire", 12, 30, "Bonfire1")
	b1.set("bonfire_id", "castle_gate")
	b1.set("start_lit", true)
	var b2 := put(points, "props/bonfire", 192, 22, "Bonfire2")
	b2.set("bonfire_id", "castle_stairs")
	var b3 := put(points, "props/bonfire", 338, 22, "Bonfire3")
	b3.set("bonfire_id", "castle_throne_door")
	boss_room(350, 22, "boss_ash_king", "ash_king", "castle", next_path("castle"))
	(points.get_node("BonfireBoss") as Node2D).set("bonfire_id", "castle_throne")

	# ======== 敵 ========
	var enemies := enemies_group
	for p in [[28, 30], [42, 30], [70, 30], [84, 30], [94, 30], [112, 30], [134, 30], [146, 30], [189, 22], [244, 22], [256, 22], [278, 22], [312, 22], [320, 22]]:
		put(enemies, "enemies/soldier", p[0], p[1])
	for p in [[75, 27], [133, 21], [228, 22], [264, 22], [301, 19], [328, 22]]:
		put(enemies, "enemies/archer", p[0], p[1])
	for p in [[120, 12], [144, 12], [208, 15], [224, 14], [248, 14]]:
		put(enemies, "enemies/bat", p[0], p[1])
	put(enemies, "enemies/heavy_knight", 158, 30)
	put(enemies, "enemies/heavy_knight", 302, 22)
	floor_y[8] = 30
	end_level("stage2_castle", 8)


# ================================================================ 第3ステージ：地下牢と水路
func build_level_dungeon() -> void:
	begin_level("Stage3Dungeon", "dungeon", "dungeon", stage_title("dungeon"), "地下牢と水路", "music_dungeon", Color(0.62, 0.74, 0.76))
	fill(0, 0, 1, 40)
	fill(0, 0, 299, 12)
	profile([[50, 30], [70, 31], [92, 30], [99, 0], [130, 28], [160, 29], [200, 28], [207, 0], [250, 30], [276, 31], [300, 30]])
	boss_room_terrain(300, 30)
	# 低い天井の通路
	fill(100, 13, 128, 18)
	fill(210, 13, 248, 19)
	finish_terrain()
	back(2, 13, 299, 31)
	back(302, 14, 349, 29)
	for x in range(8, 96, 11):
		pillar(x, 13, fy(x) - 1)
	for x in range(134, 200, 11):
		pillar(x, 13, fy(x) - 1)
	for x in range(254, 298, 11):
		pillar(x, 13, fy(x) - 1)
	for x in range(308, 348, 9):
		pillar(x, 14, 29)
	plat(58, 63, 27)
	plat(140, 146, 25)
	plat(150, 156, 22)
	plat(260, 266, 27)

	pool("water", 50, 69, 30, 1)
	pool("water", 130, 159, 28, 1)
	pool("water", 250, 275, 30, 1)
	pool("water", 302, 349, 29.5, 0.5)
	crumble(93.5, 30)
	crumble(96.5, 30)
	crumble(201.5, 28)
	crumble(204.5, 28)

	for x in range(6, 96, 11):
		put(props_group, "props/torch", x + 4, fy(x) - 4)
	for x in range(104, 128, 8):
		put(props_group, "props/torch", x, 24)
	for x in range(136, 200, 11):
		put(props_group, "props/torch", x + 4, fy(x) - 5)
	for x in range(212, 250, 9):
		put(props_group, "props/torch", x, 26)
	for x in range(256, 298, 11):
		put(props_group, "props/torch", x + 4, 26)
	for x in [306, 316, 326, 336, 346]:
		put(props_group, "props/torch", x, 25)
	for x in [14, 30, 44, 80, 168, 184, 284]:
		put(props_group, "props/cage", x, 13)
	for x in [22, 38, 112, 176, 222, 240, 292]:
		put(props_group, "props/chain", x, 13 if x < 100 or (x > 130 and x < 210) or x > 250 else 20)
	deco("skulls", [18, 86, 120, 190, 230, 294])

	bonfire(10, "dungeon_1", true)
	bonfire(124, "dungeon_2")
	bonfire(292, "dungeon_3")
	boss_room(300, 30, "boss_warden", "drowned_warden", "dungeon", next_path("dungeon"))

	foes("soldier", [24, 40, 78, 104, 114, 170, 216, 236])
	foes("fishman", [56, 64, 136, 144, 152, 158, 256, 264, 272])
	foes("archer", [61, 143, 153, 194, 263])
	foes("jailer", [88, 182, 242, 286])
	fliers("bat", [[34, 17], [72, 18], [164, 17], [188, 17], [280, 18]])
	hint(89.0, 23, "ひびの入った床は\n乗ると くずれる")
	end_level("stage3_dungeon", 6)


# ================================================================ 第4ステージ：灰の大聖堂
func build_level_cathedral() -> void:
	begin_level("Stage4Cathedral", "cathedral", "cathedral", stage_title("cathedral"), "灰の大聖堂", "music_cathedral", Color(0.74, 0.7, 0.84))
	fill(0, 0, 1, 40)
	fill(0, 0, 299, 4)
	var segs := [[60, 30]]
	for i in 6:   # のぼり階段
		segs.append([63 + i * 3, 29 - i])
	segs.append_array([[130, 24], [136, 0], [180, 24], [200, 30], [262, 20]])
	for i in 4:   # くだり階段
		segs.append([265 + i * 3, 21 + i])
	segs.append([300, 24])
	profile(segs)
	boss_room_terrain(300, 24)
	finish_terrain()
	back(2, 5, 299, 30)
	back(302, 8, 349, 23)
	for x in range(8, 60, 10):
		pillar(x, 5, 29)
	for x in range(86, 130, 11):
		pillar(x, 5, 23)
	for x in range(140, 180, 10):
		pillar(x, 5, 23)
	for x in range(206, 260, 9):
		pillar(x, 5, 19)
	for x in range(308, 348, 9):
		pillar(x, 8, 23)
	plat(14, 20, 26)
	plat(26, 34, 23)
	plat(40, 46, 26)
	plat(96, 102, 20)
	plat(108, 116, 17)
	plat(150, 158, 20)
	plat(184, 190, 26)
	plat(226, 232, 16)
	plat(240, 248, 16)
	# 動く床：穴をわたる横の床と、上の回廊へのぼる昇降機
	mover(131.5, 24, Vector2(48, 0), 3.6)
	mover(196.5, 30, Vector2(0, -160), 6.0)

	for x in range(12, 60, 10):
		put(props_group, "props/window", x + 0.5, 22)
	for x in range(90, 130, 11):
		put(props_group, "props/window", x + 1.5, 17)
	for x in range(210, 260, 9):
		put(props_group, "props/window", x + 0.5, 13)
	for x in [313, 322, 331, 340]:
		put(props_group, "props/window", x + 0.5, 17)
	for x in [24, 44, 100, 120, 160, 216, 236, 256, 320, 338]:
		put(props_group, "props/bell" if x % 3 != 0 else "props/chain", x, 5 if x < 300 else 8)
	for x in [18, 38, 58, 84, 106, 126, 146, 166, 204, 222, 250, 280, 296, 306, 326, 346]:
		put(props_group, "props/candle", x, fy(x))
	for x in [10, 30, 50, 74, 92, 114, 142, 170, 188, 214, 232, 268, 290]:
		put(props_group, "props/torch", x, fy(x) - 4)
	deco("statue", [54, 128, 178, 258])
	deco("throne", [341])

	bonfire(8, "cathedral_1", true)
	bonfire(124, "cathedral_2")
	bonfire(292, "cathedral_3")
	boss_room(300, 24, "boss_bishop", "bell_bishop", "cathedral", next_path("cathedral"))

	foes("skeleton", [22, 36, 48, 90, 104, 144, 162, 210, 228])
	foes("soldier", [56, 118, 172, 246, 278])
	put(enemies_group, "enemies/priest", 30, 23)
	put(enemies_group, "enemies/priest", 112, 17)
	put(enemies_group, "enemies/priest", 154, 20)
	put(enemies_group, "enemies/priest", 244, 16)
	foes("priest", [78, 220, 284])
	foes("paladin", [52, 126, 176, 254])
	fliers("bat", [[42, 12], [110, 10], [166, 12], [234, 9]])
	hint(190.0, 23, "動く床に乗って\n上の回廊へ")
	hint(46.0, 23, "盾の騎士は 正面に強い\n強攻撃（S）か 背後から")
	end_level("stage4_cathedral", 5)


# ================================================================ 第5ステージ：溶鉱の鍛冶場
func build_level_forge() -> void:
	begin_level("Stage5Forge", "forge", "forge", stage_title("forge"), "溶鉱の鍛冶場", "music_forge", Color(0.84, 0.7, 0.66))
	fill(0, 0, 1, 40)
	fill(0, 0, 299, 8)
	var segs := [[140, 30]]
	for i in 4:
		segs.append([143 + i * 3, 29 - i])
	segs.append_array([[236, 26], [300, 28]])
	profile(segs)
	boss_room_terrain(300, 28)
	lava_pit(40, 43, 30)
	lava_pit(68, 77, 30)
	lava_pit(110, 113, 30)
	lava_pit(118, 121, 30)
	lava_pit(170, 181, 26)
	lava_pit(204, 207, 26)
	lava_pit(230, 235, 26)
	lava_pit(262, 266, 28)
	finish_terrain()
	back(2, 9, 299, 31)
	back(302, 12, 349, 27)
	for x in range(10, 140, 12):
		pillar(x, 9, fy(x) - 1)
	for x in range(158, 300, 12):
		if solid.has(Vector2i(x, fy(x))):
			pillar(x, 9, fy(x) - 1)
	for x in range(308, 348, 9):
		pillar(x, 12, 27)
	lava_fill(40, 43, 30)
	lava_fill(68, 77, 30)
	lava_fill(110, 113, 30)
	lava_fill(118, 121, 30)
	lava_fill(170, 181, 26)
	lava_fill(204, 207, 26)
	lava_fill(230, 235, 26)
	lava_fill(262, 266, 28)
	mover(69.5, 29, Vector2(80, 0), 4.4)
	mover(171.5, 25, Vector2(56, 0), 3.6)
	mover(179.5, 25, Vector2(-40, 0), 3.6, 0.5)
	plat(84, 90, 27)
	plat(96, 104, 24)
	plat(190, 196, 23)
	plat(214, 220, 23)
	plat(274, 280, 25)
	jet(52, 0.0)
	jet(56, 0.9)
	jet(60, 1.8)
	jet(128, 0.0)
	jet(132, 1.4)
	jet(186, 0.0)
	jet(198, 1.4)
	jet(222, 0.5)
	jet(226, 1.9)
	jet(286, 0.0)
	jet(290, 1.4)

	for x in [8, 22, 34, 48, 64, 82, 94, 106, 126, 136, 156, 166, 188, 200, 212, 224, 242, 256, 272, 284, 296, 306, 318, 330, 342]:
		put(props_group, "props/torch", x, fy(x) - 4)
	deco("anvil", [16, 30, 100, 162, 216, 246, 278, 324])
	for x in [26, 58, 92, 150, 194, 248, 288]:
		put(props_group, "props/chain", x, 9)
	deco("statue", [338])

	bonfire(9, "forge_1", true)
	bonfire(160, "forge_2")
	bonfire(294, "forge_3")
	boss_room(300, 28, "boss_giant", "forge_giant", "forge", next_path("forge"))

	foes("smith", [20, 32, 50, 62, 82, 98, 124, 136, 164, 192, 212, 242, 254, 272, 282])
	put(enemies_group, "enemies/archer", 87, 27)
	put(enemies_group, "enemies/archer", 100, 24)
	put(enemies_group, "enemies/archer", 193, 23)
	put(enemies_group, "enemies/archer", 217, 23)
	put(enemies_group, "enemies/archer", 277, 25)
	foes("forge_guard", [104, 166, 250, 284])
	fliers("ember_bat", [[44, 18], [72, 17], [114, 18], [174, 15], [206, 16], [232, 15], [264, 17]])
	hint(36.0, 24, "溶岩に落ちると 大けが\nとびこえよう")
	hint(63.0, 23, "動く床を待って 乗る")
	end_level("stage5_forge", 5)


# ================================================================ 第6ステージ：凍った王墓
func build_level_tomb() -> void:
	begin_level("Stage6Tomb", "tomb", "tomb", stage_title("tomb"), "凍った王墓", "music_tomb", Color(0.7, 0.8, 0.94), true)
	fill(0, 0, 1, 40)
	fill(96, 0, 299, 9)
	profile([[50, 30], [54, 0], [104, 30], [150, 28], [159, 0], [210, 28], [213, 27], [250, 26], [254, 0], [300, 27]])
	boss_room_terrain(300, 27)
	carve(84, 30, 87, 31)
	carve(124, 28, 127, 29)
	carve(190, 28, 193, 29)
	carve(232, 26, 235, 27)
	carve(274, 27, 277, 28)
	finish_terrain()
	back(98, 10, 299, 30)
	back(302, 11, 349, 26)
	for x in range(104, 150, 10):
		pillar(x, 10, fy(x) - 1)
	for x in range(164, 250, 10):
		if solid.has(Vector2i(x, fy(x))):
			pillar(x, 10, fy(x) - 1)
	for x in range(258, 298, 10):
		pillar(x, 10, 26)
	for x in range(308, 348, 9):
		pillar(x, 11, 26)
	spikes(84, 32)
	spikes(124, 30)
	spikes(190, 30)
	spikes(232, 28)
	spikes(274, 29)
	crumble(152.0, 28)
	crumble(155.0, 28)
	crumble(158.0, 28)
	plat(64, 70, 27)
	plat(110, 116, 24)
	plat(170, 176, 24)
	plat(180, 186, 21)
	plat(220, 226, 22)
	plat(262, 268, 23)

	deco("crystal", [14, 30, 44, 60, 76, 92, 108, 120, 134, 146, 166, 180, 198, 216, 228, 242, 260, 270, 284, 296, 306, 318, 330, 344])
	deco("sarcophagus", [114, 140, 172, 204, 222, 246, 288, 322, 336])
	for x in [112, 136, 168, 196, 224, 264, 286, 312, 326, 340]:
		put(props_group, "props/chain", x, 10 if x < 300 else 11)
	deco("statue", [102, 162, 256, 298])
	deco("throne", [341])
	var stone := put(points_group, "props/skill_stone", 46, 30, "SkillStone")
	stone.set("skill", "frost_step")

	bonfire(8, "tomb_1", true)
	bonfire(100, "tomb_2")
	bonfire(206, "tomb_3")
	bonfire(294, "tomb_4")
	boss_room(300, 27, "boss_first_king", "first_king", "tomb", "")

	foes("spearman", [22, 36, 62, 74, 94, 110, 132, 144, 168, 184, 200, 218, 240, 260, 282])
	put(enemies_group, "enemies/archer", 67, 27)
	put(enemies_group, "enemies/archer", 113, 24)
	put(enemies_group, "enemies/archer", 183, 21)
	put(enemies_group, "enemies/priest", 223, 22)
	put(enemies_group, "enemies/priest", 265, 23)
	foes("ice_knight", [98, 146, 208, 246, 290])
	fliers("ghost", [[28, 22], [58, 21], [80, 20], [118, 18], [138, 19], [176, 16], [196, 20], [228, 18], [270, 18]])
	hint(12.0, 24, "氷の床は すべる\n止まりにくいので注意")
	hint(40.0, 23, "石碑を調べると\n技を覚える")
	end_level("stage6_tomb", 5)
