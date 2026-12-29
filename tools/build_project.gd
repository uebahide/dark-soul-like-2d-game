extends Node
## 【最初に一度だけ使った、組み立て用スクリプト】
## 画像からアニメーション・タイルセット・各シーン・第1ステージを作る。
## もう一度動かすと、エディタで直したシーンが上書きされるので注意。
## 使い方：godot --headless --path . res://tools/builder.tscn -- [what]
##   what = all / assets / scenes / level / input（省略すると all）
##   input だけは安全：キーの割り当て（project.godot）だけを書き直す

const T := 16
const THEMES := ["castle", "forest", "dungeon", "cathedral", "forge", "tomb",
	"beach", "coral", "town", "temple", "abyss", "seathrone",      # 第2ワールド（絵は tools/art/worlds_art.py が色を変えて作る）
	"swamp", "roots", "canopy", "hollow", "mush", "crown"]         # 第3ワールド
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
		build_enemies3()
		build_world_enemies()
		build_ui()
	if what in ["all", "level"]:
		# 「level forest」のように名前をつけると、そのステージだけ作り直す
		var only: String = args[1] if args.size() > 1 else ""
		for stage in STAGES:
			if only == "" or only == stage:
				call("build_level_" + stage)
		for sp in world_specs():
			if only == "" or only == sp["file"] or only == "worlds":
				world_level(sp)
		if only == "" or only == "dev":
			build_level_dev()
			build_level_smith()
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
	# 錬成所への扉（かがり火の右どなり。火がともると現れる）
	var smd := Area2D.new()
	smd.name = "SmithDoor"
	smd.collision_layer = 0
	smd.collision_mask = 2
	smd.position = Vector2(40, 0)
	smd.z_index = -4
	smd.set_script(load("res://scripts/world/smith_door.gd"))
	b.add_child(smd)
	col(smd, rect_shape(Vector2(20, 40)), Vector2(0, -20))
	var smd_sprite := Sprite2D.new()
	smd_sprite.name = "Sprite"
	smd_sprite.texture = load("res://assets/props/passage.png")
	smd_sprite.offset = Vector2(0, -25)
	smd_sprite.self_modulate = Color(1.0, 0.6, 0.25)
	smd.add_child(smd_sprite)
	var smd_anvil := Sprite2D.new()
	smd_anvil.name = "Anvil"
	smd_anvil.texture = load("res://assets/props/anvil.png")
	smd_anvil.position = Vector2(0, -52)
	smd_anvil.scale = Vector2(0.6, 0.6)
	smd.add_child(smd_anvil)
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
	# ふつうの敵は、全体に少し強くしてある（倍率はここで変えられる）
	var strong := not script.ends_with("boss.gd")
	if strong:
		e.set("max_hp", float(e.get("max_hp")) * 1.3)
		e.set("attack_cooldown", float(e.get("attack_cooldown")) * 0.8)
		if not flying and float(props.get("keep_distance", 0.0)) == 0.0:
			e.set("combo_chance", 0.3)
	var list: Array[AttackData] = []
	for a in attacks:
		if strong:
			a = a.merged({"damage": float(a["damage"]) * 1.25})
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


var plat_cells := {}


func plat(x0: int, x1: int, y: int) -> void:
	for x in range(x0, x1 + 1):
		plat_cells[Vector2i(x, y)] = true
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

	# 宝物（回復びん・残り火のかたまり）
	for v in [["flask", "flask_item"], ["souls", "soul"]]:
		var pk := Area2D.new()
		pk.name = "Pickup"
		pk.collision_layer = 0
		pk.collision_mask = 2
		pk.set_script(load("res://scripts/world/pickup.gd"))
		pk.set("kind", v[0])
		col(pk, rect_shape(Vector2(18, 26)), Vector2(0, -13))
		if v[0] == "flask":
			var ps := Sprite2D.new()
			ps.name = "Sprite"
			ps.texture = load("res://assets/props/flask_item.png")
			ps.position = Vector2(0, -10)
			pk.add_child(ps)
		else:
			var ps2 := anim_sprite("soul", "default")
			ps2.position = Vector2(0, -10)
			ps2.modulate = Color(1.0, 0.9, 0.5)
			pk.add_child(ps2)
		light(pk, Vector2(0, -10), Color(1.0, 0.8, 0.4), 0.9, 0.8, false)
		save_scene(pk, "res://scenes/props/pickup_%s.tscn" % v[0])

	# 近道のとびら
	var sg := Area2D.new()
	sg.name = "ShortcutGate"
	sg.collision_layer = 0
	sg.collision_mask = 2
	sg.set_script(load("res://scripts/world/shortcut_gate.gd"))
	col(sg, rect_shape(Vector2(56, 48)), Vector2(0, -24))
	var sgs := Sprite2D.new()
	sgs.name = "Sprite"
	sgs.texture = load("res://assets/props/gate.png")
	sgs.offset = Vector2(0, -24)
	sg.add_child(sgs)
	var sgw := StaticBody2D.new()
	sgw.name = "Wall"
	sgw.collision_layer = 1
	sgw.collision_mask = 0
	sg.add_child(sgw)
	col(sgw, rect_shape(Vector2(12, 48)), Vector2(0, -24))
	save_scene(sg, "res://scenes/props/shortcut_gate.tscn")

	# ---- 技で開く仕掛け ----
	# 別のステージへの通り道
	var pa := Area2D.new()
	pa.name = "Passage"
	pa.collision_layer = 0
	pa.collision_mask = 2
	pa.z_index = -4
	pa.set_script(load("res://scripts/world/passage.gd"))
	col(pa, rect_shape(Vector2(28, 44)), Vector2(0, -22))
	var pas := Sprite2D.new()
	pas.name = "Sprite"
	pas.texture = load("res://assets/props/passage.png")
	pas.offset = Vector2(0, -25)
	pa.add_child(pas)
	light(pa, Vector2(0, -22), Color(0.6, 0.8, 1.0), 1.0, 0.9, false)
	save_scene(pa, "res://scenes/props/passage.tscn")

	# ひびの床（3マスぶん。落下斬りでくだける）
	var cf := StaticBody2D.new()
	cf.name = "CrackedFloor"
	cf.collision_layer = 1
	cf.collision_mask = 0
	cf.set_script(load("res://scripts/world/cracked_floor.gd"))
	col(cf, rect_shape(Vector2(48, 16)), Vector2(24, 8))
	var cfs := Sprite2D.new()
	cfs.name = "Sprite"
	cfs.texture = load("res://assets/props/cracked_floor.png")
	cfs.centered = false
	cf.add_child(cfs)
	var cfa := Area2D.new()
	cfa.name = "Sensor"
	cfa.collision_layer = 0
	cfa.collision_mask = 2
	cf.add_child(cfa)
	col(cfa, rect_shape(Vector2(44, 22)), Vector2(24, -11))
	save_scene(cf, "res://scenes/props/cracked_floor.tscn")

	# 氷の壁（炎の剣でとける）
	var iw := StaticBody2D.new()
	iw.name = "IceWall"
	iw.collision_layer = 5
	iw.collision_mask = 0
	iw.set_script(load("res://scripts/world/ice_wall.gd"))
	col(iw, rect_shape(Vector2(16, 48)), Vector2(0, -24))
	var iws := Sprite2D.new()
	iws.name = "Sprite"
	iws.texture = load("res://assets/props/ice_wall.png")
	iws.offset = Vector2(0, -24)
	iw.add_child(iws)
	light(iw, Vector2(0, -24), Color(0.5, 0.8, 1.0), 0.6, 0.7, false)
	save_scene(iw, "res://scenes/props/ice_wall.tscn")

	# 光の水晶（光の刃で光る）と、それで開くとびら
	var cs := StaticBody2D.new()
	cs.name = "CrystalSwitch"
	cs.collision_layer = 4
	cs.collision_mask = 0
	cs.set_script(load("res://scripts/world/crystal_switch.gd"))
	col(cs, rect_shape(Vector2(14, 26)), Vector2(0, -13))
	var css := Sprite2D.new()
	css.name = "Sprite"
	css.texture = load("res://assets/props/crystal.png")
	css.offset = Vector2(0, -14)
	css.modulate = Color(0.7, 0.6, 1.0)
	cs.add_child(css)
	light(cs, Vector2(0, -14), Color(0.7, 0.8, 1.0), 0.5, 0.7, false)
	save_scene(cs, "res://scenes/props/crystal_switch.tscn")
	var wg := StaticBody2D.new()
	wg.name = "SwitchGate"
	wg.collision_layer = 8   # 層4：プレイヤーと敵は止まるが、光の刃は通りぬける
	wg.collision_mask = 0
	wg.set_script(load("res://scripts/world/switch_gate.gd"))
	col(wg, rect_shape(Vector2(12, 48)), Vector2(0, -24))
	var wgs := Sprite2D.new()
	wgs.name = "Sprite"
	wgs.texture = load("res://assets/props/gate.png")
	wgs.offset = Vector2(0, -24)
	wgs.modulate = Color(0.75, 0.8, 1.3)
	wg.add_child(wgs)
	save_scene(wg, "res://scenes/props/switch_gate.tscn")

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



# ---------------------------------------------------------------- 追加の敵（禍々しい敵・オーク・トロール・竜・死神）
func build_enemies3() -> void:
	var enemy := "res://scripts/enemies/enemy.gd"
	var fly := {"poise_max": 1.0, "flying": true, "sight_range": 150.0, "sight_height": 120.0, "attack_cooldown": 1.3, "leash": 400.0}
	var bite := {"anim": "attack", "damage": 14.0, "use_range": 58.0, "total": 0.64, "hit_from": 0.3, "hit_to": 0.46, "hit_offset": Vector2(16, -8), "hit_size": Vector2(28, 18), "lunge": 240.0, "knockback": 140.0, "sfx": "swing"}
	var club1 := {"anim": "attack", "damage": 34.0, "use_range": 52.0, "total": 1.0, "hit_from": 0.5, "hit_to": 0.68, "hit_offset": Vector2(34, -26), "hit_size": Vector2(56, 52), "lunge": 50.0, "knockback": 220.0, "sfx": "swing_heavy"}
	var club2 := {"anim": "attack2", "damage": 14.0, "use_range": 34.0, "total": 0.7, "hit_from": 0.3, "hit_to": 0.45, "hit_offset": Vector2(20, -22), "hit_size": Vector2(30, 38), "lunge": 120.0, "knockback": 260.0}
	# 見つめる肉塊：ふわふわ飛び、追いかけてくる呪いの弾をうつ
	make_enemy("gazer", "gazer", enemy, Vector2(0, 4), Vector2(18, 16),
		fly.merged({"display_name": "見つめる肉塊", "max_hp": 46.0, "souls": 90, "move_speed": 34.0, "attack_cooldown": 2.0, "sight_range": 190.0,
		 "projectile": load("res://scenes/props/orb.tscn"), "shot_offset": Vector2(4, 2)}),
		[{"anim": "attack", "damage": 15.0, "use_range": 150.0, "total": 0.9, "hit_from": 0.38, "hit_to": 0.4, "ranged": true, "sfx": "magic"}])
	# 這いずる屍：低い姿勢で、とびかかってくる
	make_enemy("crawler", "crawler", enemy, Vector2(2, -18), Vector2(24, 14),
		{"display_name": "這いずる屍", "max_hp": 44.0, "souls": 60, "move_speed": 66.0, "poise_max": 1.5, "sight_range": 160.0, "attack_cooldown": 1.0},
		[bite.merged({"damage": 17.0, "total": 0.64, "hit_from": 0.3, "hit_to": 0.48, "hit_size": Vector2(34, 20)})])
	# 墓蜘蛛：すばやい。むれで来る
	make_enemy("spider", "spider", enemy, Vector2(2, -18), Vector2(22, 14),
		{"display_name": "墓蜘蛛", "max_hp": 26.0, "souls": 40, "move_speed": 96.0, "poise_max": 1.0, "sight_range": 170.0, "attack_cooldown": 0.9},
		[bite.merged({"damage": 12.0, "lunge": 270.0, "use_range": 66.0})])
	# つかむ手：地面から生えて動かない。近づくと つかみかかる
	make_enemy("hand", "hand", enemy, Vector2(0, -28), Vector2(10, 22),
		{"display_name": "つかむ手", "bar_height": 46.0, "max_hp": 50.0, "souls": 55, "move_speed": 0.0, "poise_max": 6.0, "sight_range": 70.0, "attack_cooldown": 0.8, "leash": 10.0},
		[{"anim": "attack", "damage": 22.0, "use_range": 40.0, "total": 0.9, "hit_from": 0.4, "hit_to": 0.62, "hit_offset": Vector2(14, -22), "hit_size": Vector2(40, 46), "lunge": 0.0, "knockback": 200.0, "sfx": "swing"}])
	# 溶けた者：鍛冶場のどろどろ。おそいが、しぶとい
	make_enemy("ooze", "ooze", enemy, Vector2(2, -22), Vector2(30, 18),
		{"display_name": "溶けた者", "max_hp": 150.0, "souls": 170, "move_speed": 22.0, "poise_max": 6.0, "sight_range": 150.0, "attack_cooldown": 1.2},
		[{"anim": "attack", "damage": 28.0, "use_range": 46.0, "total": 0.9, "hit_from": 0.42, "hit_to": 0.66, "hit_offset": Vector2(30, -12), "hit_size": Vector2(44, 22), "lunge": 30.0, "knockback": 180.0, "sfx": "splash"}])
	# 首なしの騎士：盾で正面をふせぐ
	make_enemy("headless", "headless", enemy, Vector2(0, -44), Vector2(16, 38),
		{"display_name": "首なしの騎士", "max_hp": 230.0, "souls": 300, "move_speed": 36.0, "poise_max": 5.0, "attack_cooldown": 1.0, "sight_range": 180.0, "front_guard": 0.6},
		[club1.merged({"damage": 40.0}), club2.merged({"damage": 20.0})])
	# 膨れ屍
	make_enemy("bloated", "bloated", enemy, Vector2(0, -30), Vector2(16, 26),
		{"display_name": "膨れ屍", "max_hp": 120.0, "souls": 110, "move_speed": 30.0, "poise_max": 3.0, "attack_cooldown": 1.2},
		[{"anim": "attack", "damage": 26.0, "use_range": 38.0, "total": 0.82, "hit_from": 0.36, "hit_to": 0.52, "hit_offset": Vector2(24, -18), "hit_size": Vector2(42, 36), "lunge": 50.0, "knockback": 200.0, "sfx": "swing_heavy"},
		 {"anim": "attack2", "damage": 18.0, "use_range": 30.0, "total": 0.64, "hit_from": 0.27, "hit_to": 0.42, "hit_offset": Vector2(20, -20), "hit_size": Vector2(36, 38), "lunge": 40.0}])
	# 死神：壁をすりぬけて追ってくる。大鎌は広くて痛い
	make_enemy("reaper", "reaper", enemy, Vector2(4, 0), Vector2(16, 34),
		fly.merged({"display_name": "死神", "bar_height": 36.0, "max_hp": 170.0, "souls": 480, "move_speed": 46.0, "poise_max": 4.0, "ghost": true, "sight_range": 210.0, "sight_height": 150.0, "attack_cooldown": 1.5, "leash": 520.0}),
		[{"anim": "attack", "damage": 34.0, "use_range": 70.0, "total": 0.8, "hit_from": 0.4, "hit_to": 0.6, "hit_offset": Vector2(16, 4), "hit_size": Vector2(64, 60), "lunge": 150.0, "knockback": 220.0, "sfx": "swing_heavy"}])
	# オーク：力まかせに連続で なぐってくる
	make_enemy("orc", "orc", enemy, Vector2(0, -39), Vector2(14, 32),
		{"display_name": "オークの戦士", "bar_height": 52.0, "max_hp": 105.0, "souls": 120, "move_speed": 54.0, "poise_max": 2.5, "attack_cooldown": 0.9, "sight_range": 170.0},
		[{"anim": "attack", "damage": 24.0, "use_range": 42.0, "total": 0.82, "hit_from": 0.36, "hit_to": 0.52, "hit_offset": Vector2(26, -20), "hit_size": Vector2(46, 40), "lunge": 80.0, "knockback": 200.0, "sfx": "swing_heavy"},
		 {"anim": "attack2", "damage": 18.0, "use_range": 34.0, "total": 0.64, "hit_from": 0.27, "hit_to": 0.42, "hit_offset": Vector2(22, -22), "hit_size": Vector2(40, 42), "lunge": 60.0}])
	# トロール：大きくて、とても しぶとい。こん棒は防御できない
	make_enemy("troll", "troll", enemy, Vector2(0, -65), Vector2(30, 56),
		{"display_name": "洞窟トロール", "bar_height": 78.0, "max_hp": 360.0, "souls": 600, "move_speed": 30.0, "poise_max": 9.0, "attack_cooldown": 1.2, "sight_range": 200.0, "sight_height": 80.0},
		[{"anim": "attack", "damage": 46.0, "use_range": 70.0, "total": 1.0, "hit_from": 0.5, "hit_to": 0.66, "hit_offset": Vector2(48, -30), "hit_size": Vector2(72, 64), "lunge": 60.0, "knockback": 280.0, "unblockable": true, "sfx": "slam"},
		 {"anim": "attack2", "damage": 30.0, "use_range": 60.0, "total": 0.8, "hit_from": 0.4, "hit_to": 0.56, "hit_offset": Vector2(40, -34), "hit_size": Vector2(70, 60), "lunge": 40.0, "knockback": 240.0, "sfx": "swing_heavy"}])
	# 火竜：かみつきと、火の息
	make_enemy("dragon", "dragon", enemy, Vector2(12, -52), Vector2(56, 34),
		{"display_name": "火竜", "max_hp": 520.0, "souls": 1200, "move_speed": 36.0, "poise_max": 10.0, "attack_cooldown": 1.1, "sight_range": 260.0, "sight_height": 90.0,
		 "projectile": load("res://scenes/props/fireball.tscn"), "shot_offset": Vector2(64, -44), "bar_height": 104.0},
		[{"anim": "attack", "damage": 38.0, "use_range": 84.0, "total": 0.8, "hit_from": 0.4, "hit_to": 0.56, "hit_offset": Vector2(60, -30), "hit_size": Vector2(60, 50), "lunge": 90.0, "knockback": 240.0, "sfx": "swing_heavy"},
		 {"anim": "attack2", "damage": 24.0, "use_range": 230.0, "min_range": 70.0, "total": 1.25, "hit_from": 0.5, "hit_to": 0.52, "ranged": true, "sfx": "roar"}])
	# 氷の竜：王墓の番人
	make_enemy("ice_dragon", "dragon_ice", enemy, Vector2(12, -52), Vector2(56, 34),
		{"display_name": "氷の竜", "max_hp": 600.0, "souls": 1200, "move_speed": 36.0, "poise_max": 10.0, "attack_cooldown": 1.1, "sight_range": 260.0, "sight_height": 90.0,
		 "projectile": load("res://scenes/props/ice_shard.tscn"), "shot_offset": Vector2(64, -44), "bar_height": 104.0},
		[{"anim": "attack", "damage": 38.0, "use_range": 84.0, "total": 0.8, "hit_from": 0.4, "hit_to": 0.56, "hit_offset": Vector2(60, -30), "hit_size": Vector2(60, 50), "lunge": 90.0, "knockback": 240.0, "sfx": "swing_heavy"},
		 {"anim": "attack2", "damage": 24.0, "use_range": 230.0, "min_range": 70.0, "total": 1.25, "hit_from": 0.5, "hit_to": 0.52, "ranged": true, "sfx": "roar"}])


# ================================================================ ステージを作る共通の道具
var floor_y := {}          # x（マス）→ その列の床の行
var props_group: Node2D
var points_group: Node2D
var enemies_group: Node2D
var hints_group: Node2D
var hazards_group: Node2D
var level_theme := "castle"
var level_stage := ""
var level_bottom := 40      # 地面をどの行まで埋めるか
var stand_extra := {}       # 道の確認用：動く床など、立てる場所


func begin_level(node_name: String, stage: String, theme: String, title: String, subtitle: String, music: String, darkness: Color, slippery := false) -> void:
	rng.seed = hash(stage)
	solid.clear()
	floor_y.clear()
	stand_extra.clear()
	plat_cells.clear()
	level_bottom = 40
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


func end_level(file: String, start_x: int, start_y := -1) -> void:
	var player := put(level_root, "player", start_x, fy(start_x) if start_y < 0 else floor_at(start_x, start_y), "Player")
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
			fill(x0, y, x1 - 1, level_bottom)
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
	a.name = {"water": "Water", "lava": "Lava", "deep_water": "DeepWater", "poison": "Poison"}[kind]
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
	body.color = {"water": Color(0.2, 0.5, 0.6, 0.45), "lava": Color(1.0, 0.42, 0.1, 0.95), "deep_water": Color(0.1, 0.32, 0.55, 0.5), "poison": Color(0.42, 0.16, 0.55, 0.72)}[kind]
	a.add_child(body)
	var top_line := ColorRect.new()
	top_line.name = "Surface"
	top_line.size = Vector2(size.x, 2)
	top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_line.color = {"water": Color(0.6, 0.9, 0.95, 0.7), "lava": Color(1.0, 0.85, 0.4), "deep_water": Color(0.6, 0.9, 1.0, 0.8), "poison": Color(0.8, 1.0, 0.4, 0.8)}[kind]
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


func jet_at(x: float, y: int, delay := 0.0) -> void:
	var j := put(hazards_group, "props/flame_jet", x, floor_at(x, y))
	j.set("start_delay", delay)


## せまい通り口を作って、仕掛けのとびら（高さ3マス）でふさげるようにする。x=とびらの列、top=部屋の天井の行、fl=床の行
func doorway(x: int, top: int, fl: int) -> void:
	fill(x - 1, top, x + 1, fl - 4)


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
	fill(gx, fl, gx + 51, level_bottom)
	fill(gx + 50, 0, gx + 51, fl - 1)
	if roof:
		fill(gx, 0, gx + 51, fl - 17)
		fill(gx, fl - 16, gx + 1, fl - 6)


# ---------------------------------------------------------------- 縦にも広いステージ用の道具
## 部屋をくりぬく（奥の壁もはる）
func room(x0: int, y0: int, x1: int, y1: int, wall := true) -> void:
	carve(x0, y0, x1, y1)
	if wall:
		back(x0, y0, x1, y1)


## (x, y) から下へ探して、最初の床の行を返す
func floor_at(x: float, y: int) -> int:
	for yy in range(y, y + 60):
		if solid.has(Vector2i(int(x), yy)) or plat_cells.has(Vector2i(int(x), yy)):
			return yy
	return y


## 床の上に置く。cells は [[x, 部屋の中の行], …]
func drop(parent: Node, scene: String, cells: Array) -> Array:
	var made := []
	for c in cells:
		made.append(put(parent, scene, c[0], floor_at(c[0], c[1])))
	return made


func foes_at(scene: String, cells: Array, elite := false) -> void:
	for n in drop(enemies_group, "enemies/" + scene, cells):
		if elite:
			n.set("elite", true)


func deco_at(scene: String, cells: Array) -> void:
	drop(props_group, "props/" + scene, cells)


func bonfire_at(x: int, y: int, id: String, lit := false) -> void:
	var b := put(points_group, "props/bonfire", x, floor_at(x, y))
	b.set("bonfire_id", id)
	if lit:
		b.set("start_lit", true)


## 宝物。kind は "flask"（回復びん＋1）か "souls"（残り火）
func treasure(kind: String, x: float, y: int, amount := 300) -> void:
	var t := put(points_group, "props/pickup_" + kind, x, floor_at(x, y))
	t.set("pickup_id", "%s_%s_%d_%d" % [level_stage, kind, int(x), y])
	t.set("amount", amount)


## 宝箱（content が "sub:◯◯"）と 魔法の本（"spell:◯◯"）。中身は scripts/world/chest.gd
func chest(x: float, y: int, content: String) -> void:
	var c := Area2D.new()
	c.name = "Chest_" + content.get_slice(":", 1)
	c.collision_layer = 0
	c.collision_mask = 2
	c.set_script(load("res://scripts/world/chest.gd"))
	c.set("chest_id", "%s_chest_%s" % [level_stage, content.get_slice(":", 1)])
	c.set("content", content)
	col(c, rect_shape(Vector2(22, 26)), Vector2(0, -13))
	c.position = Vector2(x * T + 8.0, floor_at(x, y) * T)
	points_group.add_child(c, true)


func shortcut(x: float, y: int, open_from: int) -> void:
	var g := put(points_group, "props/shortcut_gate", x, floor_at(x, y))
	g.set("gate_id", "%s_gate_%d_%d" % [level_stage, int(x), y])
	g.set("open_from", open_from)



## 別のステージへの通り道。glow は光の色（空＝水色、地下＝むらさき など）
func passage(x: float, y: int, door_id: String, to_stage: String, to_door: String, label: String, glow: Color, need_skill := "") -> void:
	var d := put(points_group, "props/passage", x, floor_at(x, y))
	d.set("door_id", door_id)
	d.set("target_level", stage_path(to_stage))
	d.set("target_door", to_door)
	d.set("label", label)
	d.set("glow", glow)
	d.set("need_skill", need_skill)


## ひびの床（x0 から3マス、行 y）。先にその3マスをくりぬいておく
func cracked(x0: int, y: int) -> void:
	var c: Node2D = inst("res://scenes/props/cracked_floor.tscn")
	c.position = Vector2(x0 * T, y * T)
	c.set("barrier_id", "%s_crack_%d_%d" % [level_stage, x0, y])
	hazards_group.add_child(c, true)


func ice_wall(x: int, y: int) -> void:
	var w := put(hazards_group, "props/ice_wall", x, floor_at(x, y))
	w.set("barrier_id", "%s_ice_%d_%d" % [level_stage, x, y])


## 光の水晶と、それで開くとびら（同じ link でつながる）
func crystal(x: float, y: int, link: String) -> void:
	put(hazards_group, "props/crystal_switch", x, floor_at(x, y)).set("link", level_stage + "_" + link)


func switch_gate(x: float, y: int, link: String) -> void:
	put(hazards_group, "props/switch_gate", x, floor_at(x, y)).set("link", level_stage + "_" + link)


## たて穴に、左右たがいちがいの足場をかける（のぼりおり両方できる）
func zigzag(x0: int, x1: int, y_top: int, y_bottom: int, step := 3) -> void:
	var w := int((x1 - x0 + 1) / 2.0)
	var left := true
	var y := y_bottom - step
	while y > y_top:
		if left:
			plat(x0, x0 + w - 1, y)
		else:
			plat(x1 - w + 1, x1, y)
		left = not left
		y -= step


func torches(cells: Array) -> void:
	for c in cells:
		put(props_group, "props/torch", c[0], c[1])


## くりぬき式のボス部屋（まわりが全部かべのステージ用）
func boss_room_carve(gx: int, fl: int) -> void:
	room(gx + 2, fl - 16, gx + 49, fl - 1)
	room(gx, fl - 5, gx + 1, fl - 1)
	for x in range(gx + 8, gx + 48, 9):
		pillar(x, fl - 16, fl - 1)


## 道の確認：start から goals の各地点へ、歩き・ジャンプ・落下で行けるかを調べる。
## up=登れる高さ、across=とびこえられる幅（マス）。行けない地点があれば知らせる
func check_route(start: Vector2i, goals: Dictionary, up := 3, across := 5) -> void:
	var stand := func(c: Vector2i) -> bool:
		if solid.has(c) or solid.has(c + Vector2i(0, -1)):
			return false
		var below := c + Vector2i(0, 1)
		return solid.has(below) or plat_cells.has(below) or stand_extra.has(below)
	var s := start
	while not stand.call(s) and s.y < level_bottom + 100:
		s.y += 1
	var seen := {s: true}
	var queue := [s]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for dx in range(-across, across + 1):
			# 上へ・横へとぶ
			for dy in range(-up, 1):
				var t := c + Vector2i(dx, dy)
				if seen.has(t) or not stand.call(t):
					continue
				# 頭の上と、とんだ先の通り道があいているか（おおまか）
				var ok := true
				for k in range(1, -dy + 2):
					if solid.has(c + Vector2i(0, -k)) or solid.has(t + Vector2i(0, -1)):
						ok = false
				var sx := signi(dx)
				for k in range(1, absi(dx)):
					if solid.has(Vector2i(c.x + sx * k, mini(c.y, t.y) - 1)):
						ok = false
				if ok:
					seen[t] = true
					queue.append(t)
			# 落ちる
			if dx != 0 and absi(dx) <= across:
				var x := c.x + dx
				var blocked := false
				for k in range(1, absi(dx) + 1):
					if solid.has(Vector2i(c.x + signi(dx) * k, c.y)) or solid.has(Vector2i(c.x + signi(dx) * k, c.y - 1)):
						blocked = true
				if blocked:
					continue
				for y in range(c.y + 1, c.y + 70):
					var t2 := Vector2i(x, y)
					if solid.has(t2):
						break
					if stand.call(t2):
						if not seen.has(t2):
							seen[t2] = true
							queue.append(t2)
						break
	for g in goals:
		var gc: Vector2i = goals[g]
		var found := false
		for yy in range(gc.y - 1, gc.y + 3):
			if seen.has(Vector2i(gc.x, yy)):
				found = true
		if str(g).begins_with("!"):
			print("  GATE %s %s: %s" % [level_stage, g, "NG ★技なしで行けてしまう" if found else "ok（技がないと行けない）"])
		else:
			print("  ROUTE %s %s: %s" % [level_stage, g, "ok" if found else "NG ★行けない"])


func stage_path(stage: String) -> String:
	var i := STAGES.find(stage)
	return "res://scenes/levels/stage%d_%s.tscn" % [i + 1, stage]


func next_path(stage: String) -> String:
	var i := STAGES.find(stage)
	return stage_path(STAGES[i + 1]) if i + 1 < STAGES.size() else ""


func stage_title(stage: String) -> String:
	return "第%dステージ" % (STAGES.find(stage) + 1)


# ================================================================ 第1ステージ：枯れ森と墓地
## 横に長い森。途中で「木の上の道」と「墓の地下道」に分かれる
func build_level_forest() -> void:
	begin_level("Stage1Forest", "forest", "forest", stage_title("forest"), "枯れ森と墓地", "music_forest", Color(0.8, 0.84, 0.98))
	level_bottom = 78
	var S := 40   # 地面の高さ（行）
	fill(0, 0, 1, level_bottom)
	profile([[40, S], [43, 0], [70, S], [92, S - 2], [95, 0], [120, S - 2], [142, S - 4], [146, 0], [172, S - 3], [300, S],
		[303, 0], [330, S - 1], [350, S - 4], [354, 0], [376, S - 4], [392, S - 7], [420, S - 7], [424, 0], [446, S - 5], [470, S - 2]])
	boss_room_terrain(470, S - 2, false)
	# 墓の地下道（墓地の下）。穴から落ちて入り、東のはしごで地上へもどる
	carve(228, S, 231, S + 7)
	room(204, S + 8, 296, S + 14)
	carve(291, S, 295, S + 7)
	back(228, S, 231, S + 7)
	back(291, S, 295, S + 7)
	finish_terrain()
	plat(291, 295, S)   # 出口のふた（下からは通りぬけられる）
	zigzag(291, 295, S, S + 15)
	# 木の上の道
	plat(100, 104, 35)
	plat(108, 113, 32)
	plat(118, 124, 29)
	plat(128, 136, 27)
	plat(140, 148, 26)
	plat(152, 160, 27)
	plat(162, 168, 25)
	# 後半の足場
	plat(334, 340, 35)
	plat(344, 349, 32)
	plat(358, 364, 32)
	plat(400, 408, 30)
	plat(430, 436, 32)
	# 空への道（二段ジャンプがないと登れない高さ）
	plat(440, 446, 27)
	plat(450, 457, 22)

	deco("dead_tree", [6, 24, 47, 60, 75, 88, 108, 123, 134, 150, 160, 180, 308, 322, 338, 362, 372, 384, 398, 414, 432, 444, 458, 480, 500, 516])
	deco("gravestone", [200, 206, 212, 218, 224, 236, 242, 248, 254, 262, 268, 276, 284, 490, 508])
	deco("cross", [203, 215, 221, 239, 251, 258, 272, 280, 288, 496])
	deco("candle", [198, 209, 226, 233, 245, 265, 298, 20, 36, 98, 156, 316, 368, 410, 452, 474, 482, 504, 518])
	deco("skulls", [216, 256, 286, 404])
	deco_at("skulls", [[210, 50], [236, 50], [262, 50], [284, 50]])
	deco_at("gravestone", [[214, 50], [222, 50], [244, 50], [252, 50], [270, 50], [278, 50]])
	torches([[208, 51], [220, 51], [232, 51], [246, 51], [260, 51], [274, 51], [288, 51]])

	bonfire(11, "forest_1", true)
	bonfire(192, "forest_2")
	bonfire(312, "forest_3")
	bonfire(462, "forest_4")
	boss_room(470, S - 2, "boss_grave_wolf", "grave_wolf", "forest", next_path("forest"), false)
	treasure("flask", 165, 23)
	chest(165, 23, "sub:bow")
	treasure("souls", 214, 50, 400)
	treasure("souls", 404, 28, 300)
	# もう二つの出口：地下（墓の奥）と、空（大木の上）
	passage(206, 50, "forest_under", "dungeon", "dungeon_from_forest", "地下牢へ降りる（難しい道）", Color(0.8, 0.5, 1.0))
	passage(454, 20, "forest_sky", "cathedral", "cathedral_from_forest", "大聖堂の屋根へ渡る（とても難しい道）", Color(0.5, 0.9, 1.0))

	# 前半：森
	foes("wolf", [54, 58, 84, 104, 126, 154, 158])
	foes("skeleton", [30, 66, 78, 114, 176])
	foes("spider", [100, 102, 138, 140, 166])
	foes_at("spider", [[130, 25], [144, 24]])
	foes_at("archer", [[132, 25], [156, 25]])
	fliers("crow", [[60, 32], [90, 29], [122, 24], [146, 21], [164, 20]])
	# 墓地（地上）
	foes("skeleton", [202, 210, 238, 256, 274, 282])
	foes("hand", [207, 219, 243, 249, 263, 269])
	fliers("crow", [[214, 31], [240, 30], [270, 31]])
	# 墓の地下道：強敵がいる
	foes_at("skeleton", [[240, 50], [258, 50], [282, 50]])
	foes_at("crawler", [[236, 50], [246, 50], [252, 50], [276, 50], [222, 50]])
	foes_at("hand", [[226, 50], [264, 50]])
	foes_at("skeleton", [[268, 50]], true)
	foes_at("crawler", [[212, 50]], true)   # 地下牢への出口の番人
	# 後半：深い森
	foes("wolf", [320, 324, 360, 366, 436, 442])
	foes("skeleton", [316, 346, 456])
	foes("orc", [328, 372, 388, 432])
	foes("spider", [380, 382, 384, 448, 450])
	foes_at("archer", [[337, 33], [361, 30], [433, 30]])
	fliers("crow", [[330, 29], [350, 26], [380, 27], [412, 24], [440, 26]])
	foes("troll", [412])   # 宝物の番人
	foes_at("spider", [[443, 25], [452, 20]])

	hint(6.5, S - 5, "左右キー：移動\n↑：ジャンプ")
	hint(18.0, S - 5, "A：攻撃（3回まで連続）\nS：強攻撃")
	hint(33.0, S - 5, "D：回避　W：防御\nQ：回復")
	hint(97.0, S - 9, "木の上にも 道がある")
	hint(193.0, S - 7, "骸骨は 倒れても起き上がる\n倒れている間に もう一度 攻撃")
	hint(224.0, S - 5, "穴の下は 墓の地下道")
	hint(209.0, S + 9, "紫の門：地下牢へ（難しい道）")
	hint(438.0, 29, "高い枝へは\n二段ジャンプで")
	print("forest:")
	check_route(Vector2i(8, S - 1), {"bonfire2": Vector2i(192, S - 1), "flask": Vector2i(165, 24), "crypt cache": Vector2i(207, S + 14), "crypt exit": Vector2i(298, S - 1),
		"bonfire3": Vector2i(312, S - 2), "cache2": Vector2i(404, 29), "bonfire4": Vector2i(462, S - 3), "gate": Vector2i(469, S - 3),
		"under door": Vector2i(206, S + 14), "!sky door": Vector2i(454, 21)})
	check_route(Vector2i(8, S - 1), {"sky door (double jump)": Vector2i(454, 21)}, 6, 7)
	end_level("stage1_forest", 8)


# ================================================================ 第2ステージ：暗いお城
func build_level_castle() -> void:
	begin_level("Stage2Castle", "castle", "castle", stage_title("castle"), "暗いお城", "music_castle", Color(0.7, 0.7, 0.86))
	level_bottom = 134   # いちばん下の部屋より6マス深く（カメラが床まで映るように）
	fill(0, 0, 125, level_bottom)
	# 1階：大広間（左 → 右）
	room(2, 112, 100, 120)
	# 地下の酒蔵（ひびの床の下）：地下牢への出口
	room(40, 124, 60, 127)
	carve(50, 121, 52, 123)
	# 東の塔（上へ）
	room(92, 84, 100, 111)
	# 2階：回廊（右 → 左）。とげの大穴
	room(21, 84, 91, 92)
	carve(50, 93, 56, 96)
	# 西の塔（上へ）。3階をこえて、さらに上の尖塔までつづく
	room(12, 30, 20, 92)
	# 3階：王の間の前（左 → 右）
	room(21, 56, 69, 64)
	boss_room_carve(70, 65)
	finish_terrain()
	zigzag(92, 100, 84, 121, 5)
	zigzag(12, 20, 30, 93, 5)
	plat(64, 68, 115)
	plat(54, 57, 125)
	cracked(50, 121)
	spikes(50, 97)
	spikes(53, 97)
	for x in range(10, 92, 10):
		pillar(x, 112, 120)
	for x in range(28, 90, 10):
		pillar(x, 84, 92)
	for x in range(26, 68, 10):
		pillar(x, 56, 64)

	put(props_group, "props/portcullis", 3, 121)
	for x in range(6, 92, 10):
		torches([[x, 117]])
		put(props_group, "props/banner", x + 4.5, 112)
	for x in range(24, 90, 10):
		torches([[x, 89]])
		put(props_group, "props/window", x + 4.5, 90)
	for x in range(24, 68, 10):
		torches([[x, 61]])
		put(props_group, "props/banner", x + 4.5, 56)
	torches([[96, 106], [96, 96], [96, 88], [16, 86], [16, 76], [16, 66], [16, 54], [16, 44], [16, 34], [44, 126], [58, 126]])
	for x in [78, 88, 98, 108]:
		put(props_group, "props/window", x + 0.5, 58)
		torches([[x + 4, 61]])
	put(props_group, "props/throne", 111, 65)
	deco_at("statue", [[20, 118], [48, 118], [74, 118], [60, 62], [66, 62]])
	deco_at("skulls", [[34, 118], [86, 90], [30, 62], [46, 126]])
	deco_at("candle", [[109, 63], [113, 63], [42, 126]])
	for x in [36, 60, 82]:
		put(props_group, "props/chain", x, 84)

	bonfire_at(8, 118, "castle_gate", true)
	bonfire_at(88, 90, "castle_stairs")
	bonfire_at(62, 62, "castle_throne_door")
	boss_room(70, 65, "boss_ash_king", "ash_king", "castle", next_path("castle"))
	(points_group.get_node("BonfireBoss") as Node2D).set("bonfire_id", "castle_throne")
	treasure("flask", 66, 113)
	chest(66, 113, "sub:knife")
	treasure("souls", 24, 62, 500)
	treasure("souls", 47, 126, 500)
	# もう二つの出口：空（尖塔の上）と、地下（酒蔵。落下斬りで床をくだく）
	passage(18, 31, "castle_sky", "cathedral", "cathedral_from_castle", "大聖堂の鐘楼へ渡る（難しい道）", Color(0.5, 0.9, 1.0))
	passage(42, 126, "castle_under", "dungeon", "dungeon_from_castle", "地下牢の水路へ降りる（近道）", Color(0.8, 0.5, 1.0))

	# 1階
	foes_at("soldier", [[16, 118], [24, 118], [38, 118], [46, 118], [72, 118], [82, 118]])
	foes_at("archer", [[30, 118], [58, 118], [66, 113], [88, 118]])
	foes_at("heavy_knight", [[62, 118]])
	fliers("bat", [[26, 114], [52, 114], [78, 114], [96, 102], [96, 92]])
	# 2階
	foes_at("soldier", [[82, 90], [74, 90], [62, 90], [40, 90], [30, 90]])
	foes_at("archer", [[46, 90], [34, 90]])
	foes_at("headless", [[68, 90]])
	foes_at("heavy_knight", [[26, 90]])
	fliers("bat", [[53, 86], [16, 80], [16, 70]])
	# 3階
	foes_at("soldier", [[30, 62], [36, 62], [54, 62]])
	foes_at("archer", [[58, 62]])
	foes_at("headless", [[40, 62]])
	foes_at("heavy_knight", [[48, 62]], true)
	# 尖塔：死神が待つ
	fliers("reaper", [[16, 44]])
	fliers("bat", [[16, 52], [16, 37]])
	# 酒蔵
	foes_at("crawler", [[44, 126], [48, 126], [57, 126]])

	hint(13.0, 115, "この城は 上へ登る\n二段ジャンプ：空中で もう一度 ↑")
	hint(84.0, 87, "大穴は 二段ジャンプで こえる")
	hint(27.0, 59, "塔は さらに上へ つづいている")
	print("castle:")
	check_route(Vector2i(5, 120), {"bonfire2": Vector2i(88, 92), "flask": Vector2i(66, 114), "bonfire3": Vector2i(62, 64), "gate": Vector2i(70, 64),
		"sky door": Vector2i(18, 32), "cellar door": Vector2i(42, 127), "back up from cellar": Vector2i(48, 120)}, 6, 7)
	check_route(Vector2i(5, 120), {"!bonfire2": Vector2i(88, 92)})
	passage(3, 118, "back", "forest", "boss_exit", "枯れ森へ戻る", Color(0.6, 1.0, 0.6))
	end_level("stage2_castle", 5, 118)


# ================================================================ 第3ステージ：地下牢と水路
## 下へ下へと降りていくステージ。5つの階を、たて穴でつなぐ
func build_level_dungeon() -> void:
	begin_level("Stage3Dungeon", "dungeon", "dungeon", stage_title("dungeon"), "地下牢と水路", "music_dungeon", Color(0.66, 0.78, 0.8))
	level_bottom = 123
	fill(0, 0, 149, level_bottom)
	# 1階：入口の牢（左 → 右）
	room(2, 6, 92, 14)
	fill(26, 10, 40, 14)          # 高い段（二段ジャンプがないと登れない）
	# たて穴A
	room(84, 15, 92, 40)
	# 2階：牢の通路（右 → 左）。とげ・くずれる床・強敵
	room(4, 34, 83, 40)
	room(14, 26, 22, 33)          # 宝物のある高い天井
	carve(60, 41, 63, 42)
	carve(40, 41, 47, 42)
	# たて穴B
	room(4, 42, 12, 66)           # 入口は ひびの床でふさがっている（落下斬りでくだく）
	carve(7, 41, 9, 41)
	# 3階：水路（左 → 右）
	room(13, 60, 120, 66)
	carve(30, 67, 50, 67)
	carve(70, 67, 95, 67)
	# たて穴C
	room(112, 67, 120, 92)
	# 4階：水びたしの広間（右 → 左）
	room(6, 86, 111, 92)
	carve(40, 93, 100, 93)
	carve(26, 93, 33, 94)
	# たて穴D → ボスの前
	room(6, 93, 14, 118)
	room(4, 113, 23, 118)
	# かくし部屋（4階の床の下）：鍛冶場への出口
	room(98, 95, 110, 100)
	carve(104, 93, 106, 94)
	boss_room_carve(24, 119)
	finish_terrain()
	zigzag(84, 92, 15, 41)
	zigzag(14, 22, 27, 41)
	zigzag(4, 12, 41, 67)
	zigzag(112, 120, 67, 93)
	zigzag(6, 14, 93, 119)
	plat(107, 110, 98)
	cracked(7, 41)
	cracked(104, 93)
	plat(36, 42, 63)
	plat(78, 86, 63)
	plat(58, 64, 89)
	plat(74, 80, 89)
	for x in range(10, 84, 12):
		pillar(x, 6, 14)
	for x in range(28, 82, 12):
		pillar(x, 34, 40)
	for x in range(24, 110, 12):
		pillar(x, 60, 66)
	for x in range(38, 108, 12):
		pillar(x, 86, 92)

	pool("water", 30, 50, 67, 1)
	pool("water", 70, 95, 67, 1)
	pool("water", 40, 100, 93, 1)
	pool("water", 26, 73, 118.5, 0.5)
	spikes(60, 43)
	spikes(40, 43)
	spikes(44, 43)
	spikes(26, 95)
	spikes(30, 95)
	crumble(41.5, 41)
	crumble(45.5, 41)
	crumble(27.5, 93)
	crumble(31.5, 93)
	for c in [[41, 41], [42, 41], [45, 41], [46, 41], [27, 93], [28, 93], [31, 93], [32, 93]]:
		stand_extra[Vector2i(c[0], c[1])] = true

	for x in range(8, 84, 12):
		torches([[x, 11]])
	for x in range(26, 84, 12):
		torches([[x, 37]])
	for x in range(20, 112, 12):
		torches([[x, 63]])
	for x in range(18, 110, 12):
		torches([[x, 89]])
	torches([[88, 22], [88, 31], [8, 48], [8, 57], [116, 74], [116, 84], [10, 100], [10, 110], [18, 115], [32, 114], [42, 114], [52, 114], [62, 114]])
	for x in [16, 34, 52, 70]:
		put(props_group, "props/cage", x, 6)
	for x in [26, 44, 62, 78]:
		put(props_group, "props/chain", x, 6)
	for x in [36, 54, 72]:
		put(props_group, "props/cage", x, 34)
	for x in [30, 50, 66, 90, 104]:
		put(props_group, "props/chain", x, 60)
	for x in [20, 48, 70, 96]:
		put(props_group, "props/chain", x, 86)
	deco_at("skulls", [[22, 10], [58, 10], [74, 38], [30, 38], [56, 64], [106, 64], [104, 90], [20, 90]])

	bonfire_at(8, 10, "dungeon_1", true)
	bonfire_at(17, 64, "dungeon_2")
	bonfire_at(19, 116, "dungeon_3")
	boss_room(24, 119, "boss_warden", "drowned_warden", "dungeon", next_path("dungeon"))
	treasure("flask", 20, 27)
	chest(20, 27, "sub:bomb")
	treasure("souls", 82, 61, 500)
	chest(82, 61, "spell:fire_ball")
	treasure("souls", 77, 87, 400)
	treasure("souls", 33, 8, 300)
	treasure("souls", 108, 99, 600)
	passage(3, 12, "back", "castle", "boss_exit", "お城へ戻る", Color(0.6, 1.0, 0.6))
	passage(15, 12, "dungeon_from_forest", "forest", "forest_under", "森の墓へ戻る", Color(0.6, 1.0, 0.6))
	passage(15, 64, "dungeon_from_castle", "castle", "castle_under", "お城の酒蔵へ戻る", Color(0.6, 1.0, 0.6))
	passage(100, 99, "dungeon_under", "forge", "forge_from_dungeon", "鍛冶場の底へ降りる（とても難しい道）", Color(1.0, 0.55, 0.3))

	# 1階
	foes_at("soldier", [[20, 12], [50, 12], [66, 12]])
	foes_at("orc", [[30, 8], [46, 12]])
	foes_at("crawler", [[36, 8], [54, 12], [70, 12]])
	foes_at("archer", [[39, 8], [74, 12]])
	foes_at("jailer", [[60, 12]])
	fliers("bat", [[22, 8], [56, 8], [88, 30]])
	fliers("gazer", [[88, 21]])
	# 2階
	foes_at("soldier", [[76, 38], [54, 38]])
	foes_at("bloated", [[68, 38], [34, 38]])
	foes_at("crawler", [[50, 38], [22, 38]])
	fliers("gazer", [[64, 36], [8, 52]])
	foes_at("archer", [[56, 38], [36, 38]])
	foes_at("jailer", [[28, 38]], true)
	fliers("bat", [[50, 35], [18, 30], [8, 58]])
	# 3階
	foes_at("fishman", [[34, 64], [56, 64], [74, 64], [92, 64]])
	foes_at("hand", [[40, 66], [46, 66], [80, 66], [88, 66]])
	fliers("gazer", [[66, 62], [100, 62]])
	foes_at("archer", [[39, 61], [82, 61]])
	foes_at("troll", [[106, 64]])
	fliers("bat", [[62, 61], [116, 76], [116, 86]])
	# 4階
	foes_at("fishman", [[88, 90], [70, 90], [46, 90]])
	foes_at("hand", [[94, 92], [66, 92], [50, 92]])
	foes_at("bloated", [[98, 90], [36, 90]])
	fliers("reaper", [[104, 88]])   # かくし部屋の番人
	foes_at("fishman", [[54, 90]], true)
	foes_at("archer", [[61, 87], [77, 87]])
	foes_at("jailer", [[22, 90]])
	fliers("bat", [[36, 88], [10, 102], [10, 110]])

	hint(78.0, 8, "たて穴を 下へ降りる")
	hint(48.0, 35, "うすい床は\n乗ると くずれる")
	hint(17.0, 8, "高い段は\n二段ジャンプ（空中で↑）")
	hint(10.0, 36, "ひびの床は\n落下斬り（空中でS）で くだく")
	print("dungeon:")
	check_route(Vector2i(5, 13), {"shaft A bottom": Vector2i(80, 40), "flask": Vector2i(20, 28), "bonfire2": Vector2i(17, 66), "cache": Vector2i(82, 62),
		"floor4": Vector2i(100, 92), "bonfire3": Vector2i(19, 118), "gate": Vector2i(23, 118),
		"high step": Vector2i(33, 9), "forge door": Vector2i(100, 100), "back up from secret room": Vector2i(102, 92)}, 6, 7)
	check_route(Vector2i(5, 13), {"!high step": Vector2i(33, 9), "!shaft A": Vector2i(80, 40)})
	end_level("stage3_dungeon", 5, 10)


# ================================================================ 第4ステージ：灰の大聖堂
func build_level_cathedral() -> void:
	begin_level("Stage4Cathedral", "cathedral", "cathedral", stage_title("cathedral"), "灰の大聖堂", "music_cathedral", Color(0.74, 0.7, 0.84))
	level_bottom = 125
	fill(0, 0, 125, level_bottom)
	# 1階：身廊（左 → 右）。空中ダッシュでしか こえられない大穴
	room(2, 104, 100, 112)
	carve(44, 113, 53, 125)       # 底なしの穴（落ちると やられる）
	# 地下墓所（ひびの床の下）：王墓への出口
	room(60, 116, 84, 118)
	carve(70, 113, 72, 115)
	# 東の鐘楼（上へ）
	room(92, 76, 100, 103)
	# 2階：回廊（右 → 左）。壁でふさがれていて、ひびの床から床下をくぐる
	room(21, 76, 91, 84)
	fill(40, 76, 42, 84)
	room(30, 87, 47, 90)
	carve(44, 85, 46, 86)
	carve(32, 85, 35, 86)
	# 西の鐘楼（上へ）
	room(12, 48, 20, 84)
	# 3階：高い回廊（左 → 右）。二つ目の大穴
	room(21, 48, 61, 56)
	carve(40, 57, 49, 60)
	# 屋根への塔
	room(62, 17, 69, 56)
	room(70, 17, 71, 21)
	carve(72, 1, 119, 21)        # 屋根の上（空が見える）
	finish_terrain()
	zigzag(92, 100, 76, 113, 5)
	zigzag(12, 20, 48, 85, 5)
	zigzag(62, 69, 17, 57, 5)
	plat(36, 38, 88)
	plat(73, 76, 117)
	plat(20, 24, 107)
	cracked(44, 85)
	cracked(70, 113)
	for x in [40, 44, 46]:
		spikes(x, 61)
	for x in range(10, 92, 10):
		pillar(x, 104, 112)
	for x in range(28, 90, 10):
		pillar(x, 76, 84)
	for x in range(26, 60, 10):
		pillar(x, 48, 56)

	for x in range(6, 92, 10):
		torches([[x, 109]])
		put(props_group, "props/window", x + 4.5, 110)
	for x in range(24, 90, 10):
		torches([[x, 81]])
		put(props_group, "props/window", x + 4.5, 82)
	for x in range(24, 60, 10):
		torches([[x, 53]])
		put(props_group, "props/window", x + 4.5, 54)
	torches([[96, 98], [96, 88], [96, 80], [16, 78], [16, 68], [16, 58], [16, 52], [66, 50], [66, 40], [66, 30], [66, 20], [64, 117], [80, 117], [34, 89], [44, 89]])
	put(props_group, "props/bell", 96, 76)
	put(props_group, "props/bell", 16, 48)
	put(props_group, "props/bell", 65, 17)
	for x in [80, 92, 104, 114]:
		put(props_group, "props/bell" if x % 8 == 0 else "props/chain", x, 6)
	deco_at("statue", [[26, 110], [60, 110], [84, 110], [28, 54], [78, 20], [112, 20]])
	deco_at("candle", [[8, 110], [38, 110], [58, 110], [86, 82], [24, 82], [54, 54], [74, 20], [96, 20], [108, 20], [62, 117], [82, 117]])
	deco_at("skulls", [[66, 117], [78, 117], [40, 89]])
	put(props_group, "props/throne", 111, 22)

	bonfire_at(10, 110, "cathedral_1", true)
	bonfire_at(88, 82, "cathedral_2")
	bonfire_at(56, 54, "cathedral_3")
	boss_room(70, 22, "boss_bishop", "bell_bishop", "cathedral", next_path("cathedral"), false)
	treasure("flask", 22, 105)
	chest(22, 105, "sub:torch")
	treasure("souls", 80, 117, 700)
	treasure("souls", 24, 54, 600)
	passage(3, 110, "cathedral_from_forest", "forest", "forest_sky", "森の大木へ戻る", Color(0.6, 1.0, 0.6))
	passage(7, 110, "cathedral_from_castle", "castle", "castle_sky", "お城の尖塔へ戻る", Color(0.6, 1.0, 0.6))
	passage(62, 117, "cathedral_under", "tomb", "tomb_from_cathedral", "王墓の深みへ降りる（とても難しい道）", Color(0.8, 0.5, 1.0))

	# 1階
	foes_at("skeleton", [[16, 110], [22, 110], [30, 110], [36, 110], [64, 110], [78, 110]])
	foes_at("priest", [[58, 110], [86, 110]])
	foes_at("paladin", [[68, 110]])
	foes_at("soldier", [[90, 110]])
	fliers("bat", [[30, 106], [49, 106], [74, 106], [96, 94], [96, 84]])
	# 2階
	foes_at("paladin", [[80, 82]])
	foes_at("priest", [[70, 82], [26, 82]])
	foes_at("skeleton", [[62, 82], [54, 82]])
	foes_at("headless", [[58, 82]])
	foes_at("crawler", [[34, 89], [40, 89]])
	fliers("gazer", [[50, 79], [28, 79], [16, 70]])
	# 3階
	foes_at("soldier", [[26, 54], [30, 54]])
	foes_at("paladin", [[34, 54]], true)
	foes_at("priest", [[54, 54]])
	foes_at("headless", [[52, 54]])
	fliers("gazer", [[65, 42], [45, 51]])
	fliers("bat", [[65, 30]])
	# 地下墓所
	foes_at("bloated", [[66, 117], [82, 117]])
	fliers("reaper", [[76, 116]])

	hint(36.0, 107, "大穴は 二段ジャンプのあと\n空中でD（空中ダッシュ）")
	hint(50.0, 79, "ひびの床をくだいて\n床下をくぐる")
	hint(20.0, 108, "盾の騎士は 正面に強い\n強攻撃（S）か 背後から")
	print("cathedral:")
	check_route(Vector2i(5, 112), {"bonfire2": Vector2i(88, 84), "past wall": Vector2i(30, 84), "bonfire3": Vector2i(56, 56), "roof gate": Vector2i(71, 21),
		"flask": Vector2i(22, 106), "crypt door": Vector2i(62, 118), "back up from crypt": Vector2i(74, 112)}, 6, 11)
	check_route(Vector2i(5, 112), {"!bonfire2": Vector2i(88, 84)}, 6, 8)
	passage(17, 110, "back", "dungeon", "boss_exit", "地下牢へ戻る", Color(0.6, 1.0, 0.6))
	end_level("stage4_cathedral", 5, 110)


# ================================================================ 第5ステージ：溶鉱の鍛冶場
## 降りて、溶岩の湖をわたり、また登る
func build_level_forge() -> void:
	begin_level("Stage5Forge", "forge", "forge", stage_title("forge"), "溶鉱の鍛冶場", "music_forge", Color(0.84, 0.7, 0.66))
	level_bottom = 79
	fill(0, 0, 125, level_bottom)
	# 1階：入口（左 → 右）。光の水晶でひらく とびら
	room(2, 12, 50, 20)
	doorway(30, 12, 21)
	# たて穴A（下へ）
	room(42, 21, 50, 42)
	# 2階：炉の通路（右 → 左）。溶岩の大穴
	room(4, 36, 41, 42)
	carve(18, 43, 27, 45)
	# たて穴B（下へ）
	room(4, 43, 12, 70)
	# 3階：溶岩の湖（左 → 右）
	room(13, 62, 110, 70)
	carve(26, 71, 92, 73)
	fill(38, 71, 40, 73)
	fill(54, 71, 56, 73)
	fill(72, 71, 75, 73)
	# たて穴C（上へ）
	room(102, 32, 110, 61)
	# 4階：竜のねぐら（右 → 左）
	room(61, 32, 101, 40)
	doorway(64, 32, 41)
	# たて穴D（上へ）→ 巨人の炉の前
	room(52, 11, 60, 40)
	room(61, 11, 69, 19)
	boss_room_carve(70, 20)
	finish_terrain()
	zigzag(42, 50, 21, 43)
	zigzag(4, 12, 43, 71)
	zigzag(102, 110, 32, 71, 5)
	zigzag(52, 60, 11, 41, 5)
	plat(54, 56, 66)
	pool("lava", 18, 27, 43.5, 2.5)
	pool("lava", 26, 37, 71.5, 2.5)
	pool("lava", 41, 53, 71.5, 2.5)
	pool("lava", 57, 71, 71.5, 2.5)
	pool("lava", 76, 92, 71.5, 2.5)
	mover(27.5, 70, Vector2(128, 0), 5.0)
	mover(42.5, 70, Vector2(144, 0), 5.2, 0.5)
	mover(58.5, 70, Vector2(80, 0), 4.2)
	mover(65.5, 70, Vector2(80, 0), 4.2, 0.5)
	mover(77.5, 70, Vector2(96, 0), 4.4)
	mover(85.5, 70, Vector2(96, 0), 4.4, 0.5)
	for x in range(26, 93):
		stand_extra[Vector2i(x, 71)] = true
	switch_gate(30, 19, "door1")
	crystal(33.5, 19, "door1")
	switch_gate(64, 39, "door2")
	crystal(61.5, 39, "door2")
	jet_at(36, 19, 0.0)
	jet_at(39, 19, 1.2)
	jet_at(34, 41, 0.0)
	jet_at(31, 41, 1.0)
	jet_at(14, 41, 0.4)
	jet_at(96, 39, 0.0)
	jet_at(92, 39, 1.3)
	jet_at(74, 39, 0.6)
	for x in range(8, 50, 10):
		pillar(x, 12, 20)
	for x in range(20, 108, 12):
		pillar(x, 62, 70)

	for x in range(6, 48, 8):
		torches([[x, 17]])
	for x in range(8, 40, 8):
		torches([[x, 39]])
	for x in range(16, 108, 10):
		torches([[x, 66]])
	for x in range(66, 100, 8):
		torches([[x, 37]])
	torches([[46, 26], [46, 34], [8, 48], [8, 58], [8, 66], [106, 38], [106, 48], [106, 58], [56, 16], [56, 26], [56, 34], [65, 16]])
	deco_at("anvil", [[12, 18], [24, 18], [46, 18], [36, 40], [10, 40], [16, 68], [100, 68], [88, 38], [68, 38], [66, 18]])
	for x in [16, 34, 70, 86]:
		put(props_group, "props/chain", x, 62)
	for x in [78, 94]:
		put(props_group, "props/chain", x, 32)

	bonfire_at(8, 18, "forge_1", true)
	bonfire_at(16, 68, "forge_2")
	bonfire_at(98, 38, "forge_3")
	bonfire_at(66, 18, "forge_4")
	boss_room(70, 20, "boss_giant", "forge_giant", "forge", next_path("forge"))
	treasure("flask", 55, 64)
	chest(55, 64, "spell:heal")
	treasure("souls", 6, 40, 700)
	treasure("souls", 96, 68, 700)
	passage(22, 68, "forge_from_dungeon", "dungeon", "dungeon_under", "地下牢のかくし部屋へ戻る", Color(0.6, 1.0, 0.6))

	# 1階
	foes_at("smith", [[14, 18], [20, 18], [38, 18]])
	foes_at("ooze", [[45, 18]])
	fliers("ember_bat", [[24, 14], [46, 28], [46, 36]])
	# 2階
	foes_at("smith", [[36, 40], [30, 40]])
	foes_at("ooze", [[33, 40]])
	foes_at("forge_guard", [[13, 40]])
	foes_at("archer", [[9, 40]])
	fliers("ember_bat", [[22, 38], [8, 52], [8, 62]])
	# 3階：溶岩の湖
	foes_at("smith", [[20, 68], [39, 68], [73, 68], [96, 68]])
	foes_at("archer", [[55, 68], [74, 68]])
	foes_at("ooze", [[98, 68]])
	foes_at("orc", [[104, 68]])
	fliers("ember_bat", [[32, 65], [46, 64], [62, 65], [68, 64], [82, 65], [88, 64], [106, 50], [106, 42]])
	# 4階：火竜
	foes_at("dragon", [[82, 38]])
	foes_at("smith", [[94, 38]])
	foes_at("forge_guard", [[70, 38]], true)
	fliers("ember_bat", [[56, 30], [56, 20]])

	hint(22.0, 14, "光の水晶は\nF（光の刃）で うつ")
	hint(32.0, 37, "溶岩の大穴は\n二段ジャンプ ＋ 空中ダッシュ")
	hint(20.0, 64, "動く床を わたって 湖をこえる")
	print("forge:")
	check_route(Vector2i(5, 20), {"shaft A": Vector2i(46, 42), "bonfire2": Vector2i(16, 70), "far shore": Vector2i(98, 70), "bonfire3": Vector2i(98, 40),
		"bonfire4": Vector2i(66, 19), "gate": Vector2i(71, 19), "flask": Vector2i(55, 65), "dungeon door": Vector2i(22, 70)}, 6, 11)
	passage(3, 18, "back", "cathedral", "boss_exit", "大聖堂へ戻る", Color(0.6, 1.0, 0.6))
	end_level("stage5_forge", 5, 18)


# ================================================================ 第6ステージ：凍った王墓
## 氷の墓を、底へ底へと降りていく
func build_level_tomb() -> void:
	begin_level("Stage6Tomb", "tomb", "tomb", stage_title("tomb"), "凍った王墓", "music_tomb", Color(0.7, 0.8, 0.94), true)
	level_bottom = 124
	fill(0, 0, 125, level_bottom)
	# 1階（左 → 右）。氷の壁
	room(2, 6, 80, 14)
	doorway(22, 6, 15)
	# たて穴A
	room(72, 15, 80, 42)
	# 2階（右 → 左）。石碑、くずれる氷の橋
	room(10, 34, 71, 42)
	carve(30, 43, 41, 46)
	# たて穴B
	room(10, 43, 18, 70)
	# 3階（左 → 右）。水晶のとびら、大穴
	room(19, 62, 118, 70)
	doorway(70, 62, 71)
	carve(86, 71, 95, 74)
	# たて穴C
	room(110, 71, 118, 98)
	# 4階（右 → 左）。氷の竜、二つ目の氷の壁
	room(19, 90, 109, 98)
	doorway(24, 90, 99)
	# たて穴D → 王の間の前
	room(10, 90, 18, 116)
	room(19, 108, 29, 116)
	boss_room_carve(30, 117)
	finish_terrain()
	zigzag(72, 80, 15, 43)
	zigzag(10, 18, 43, 71)
	zigzag(110, 118, 71, 99)
	zigzag(10, 18, 99, 117)
	for x in [30, 34, 38]:
		spikes(x, 47)
	for x in [86, 90, 92]:
		spikes(x, 75)
	crumble(32.5, 43)
	crumble(36.5, 43)
	crumble(40.0, 43)
	for c in [32, 33, 36, 37, 40, 41]:
		stand_extra[Vector2i(c, 43)] = true
	ice_wall(22, 13)
	ice_wall(24, 97)
	switch_gate(70, 69, "door1")
	crystal(73.5, 69, "door1")
	for x in range(10, 72, 10):
		pillar(x, 6, 14)
	for x in range(26, 110, 12):
		pillar(x, 62, 70)
	for x in range(34, 106, 12):
		pillar(x, 90, 98)

	deco_at("crystal", [[6, 12], [16, 12], [28, 12], [40, 12], [52, 12], [64, 12], [66, 40], [50, 40], [24, 40], [14, 40], [24, 68], [44, 68], [62, 68], [80, 68], [104, 68],
		[104, 96], [86, 96], [66, 96], [46, 96], [30, 96], [14, 114], [24, 114]])
	deco_at("sarcophagus", [[34, 12], [58, 12], [56, 40], [20, 40], [36, 68], [54, 68], [100, 68], [94, 96], [56, 96], [36, 96]])
	deco_at("statue", [[46, 12], [78, 68], [72, 96], [26, 114]])
	for x in [12, 30, 48, 66]:
		put(props_group, "props/chain", x, 6)
	for x in [30, 50, 82, 100]:
		put(props_group, "props/chain", x, 62)
	torches([[76, 22], [76, 32], [14, 50], [14, 60], [114, 78], [114, 88], [14, 104], [22, 112]])
	put(props_group, "props/throne", 71, 117)
	var stone := put(points_group, "props/skill_stone", 62, 43, "SkillStone")
	stone.set("skill", "frost_step")

	bonfire_at(8, 12, "tomb_1", true)
	bonfire_at(66, 40, "tomb_2")
	bonfire_at(22, 68, "tomb_3")
	bonfire_at(104, 96, "tomb_4")
	bonfire_at(22, 114, "tomb_5")
	boss_room(30, 117, "boss_first_king", "first_king", "tomb", "")
	treasure("flask", 12, 40)
	treasure("souls", 116, 68, 900)
	treasure("souls", 21, 96, 900)
	passage(26, 68, "tomb_from_cathedral", "cathedral", "cathedral_under", "大聖堂の地下墓所へ戻る", Color(0.6, 1.0, 0.6))

	# 1階
	foes_at("spearman", [[14, 12], [30, 12], [38, 12], [50, 12], [62, 12]])
	foes_at("archer", [[44, 12], [68, 12]])
	foes_at("ice_knight", [[56, 12]])
	fliers("ghost", [[26, 9], [48, 9], [76, 24], [76, 34]])
	# 2階
	foes_at("spearman", [[54, 40], [48, 40], [24, 40]])
	foes_at("headless", [[44, 40]])
	foes_at("priest", [[20, 40]])
	fliers("ghost", [[36, 37], [14, 52], [14, 62]])
	fliers("gazer", [[28, 37]])
	# 3階
	foes_at("spearman", [[34, 68], [42, 68], [58, 68], [82, 68], [100, 68]])
	foes_at("ice_knight", [[50, 68], [104, 68]])
	foes_at("priest", [[64, 68], [98, 68]])
	foes_at("headless", [[78, 68]])
	fliers("reaper", [[90, 65]])
	fliers("ghost", [[46, 65], [114, 80], [114, 90]])
	# 4階：氷の竜
	foes_at("ice_dragon", [[70, 96]])
	foes_at("spearman", [[100, 96], [92, 96], [50, 96], [40, 96]])
	foes_at("ice_knight", [[32, 96]], true)
	fliers("reaper", [[14, 106]])
	fliers("ghost", [[84, 93], [56, 93]])

	hint(12.0, 8, "氷の床は すべる\n氷の壁は 強攻撃（S）の炎で とかす")
	hint(58.0, 37, "石碑を調べると\n技を覚える")
	hint(64.0, 64, "水晶は F（光の刃）で うつ")
	print("tomb:")
	check_route(Vector2i(5, 14), {"bonfire2": Vector2i(66, 42), "bonfire3": Vector2i(22, 70), "past pit": Vector2i(100, 70), "bonfire4": Vector2i(104, 98),
		"bonfire5": Vector2i(22, 116), "gate": Vector2i(31, 116), "flask": Vector2i(12, 42)}, 6, 11)
	passage(3, 12, "back", "forge", "boss_exit", "鍛冶場へ戻る", Color(0.6, 1.0, 0.6))
	end_level("stage6_tomb", 5, 12)


# ================================================================ 開発者の部屋（チート用）
## F1 で来られる。全ステージへの扉・広い闘技場・とぶ練習の足場がある。F2 で開発パネル
func build_level_dev() -> void:
	begin_level("DevRoom", "dev", "castle", "開発者の部屋", "なんでも試せる場所", "music_castle", Color(0.95, 0.95, 1.0))
	level_bottom = 39
	fill(0, 0, 129, level_bottom)
	room(2, 8, 127, 27)
	# とぶ練習：幅5・8・12マスの穴（落ちても もどれる）
	carve(88, 28, 92, 30)
	carve(98, 28, 105, 30)
	carve(111, 28, 122, 30)
	finish_terrain()
	# 高さ3・6マスの足場
	plat(72, 76, 25)
	plat(78, 82, 22)
	plat(84, 86, 16)
	for x in range(8, 126, 10):
		torches([[x, 23]])
		pillar(x + 3, 8, 27)
	var names := ["枯れ森と墓地", "暗いお城", "地下牢と水路", "灰の大聖堂", "溶鉱の鍛冶場", "凍った王墓"]
	for i in STAGES.size():
		passage(6 + i * 6, 26, "dev_%d" % (i + 1), STAGES[i], "", "第%dステージ「%s」へ" % [i + 1, names[i]], Color.from_hsv(i / 6.0, 0.5, 1.0))
		hint(6.0 + i * 6, 21, "%d" % (i + 1))
	var w := 0
	for sp in world_specs():
		passage(96 + w * 2.5, 26, "dev_w%d" % w, "", "", "%s「%s」へ" % [sp["title"], sp["sub"]], Color.from_hsv(0.5 if w < 6 else 0.3, 0.6, 1.0))
		(points_group.get_child(points_group.get_child_count() - 1) as Node2D).set("target_level", "res://scenes/levels/%s.tscn" % sp["file"])
		w += 1
	hint(103.0, 19, "↓ 第2ワールド（左の6つ）と 第3ワールド（右の6つ）")
	bonfire_at(46, 26, "dev_room", true)
	var all_items := []
	for id in ["bow", "boomerang", "whip", "gun", "hookshot", "bomb", "knife", "torch", "hammer", "mirror"]:
		all_items.append("sub:" + id)
	for id in ["fire_ball", "ice_spear", "thunder", "heal", "barrier", "wind_blade"]:
		all_items.append("spell:" + id)
	for i in all_items.size():
		chest(50.0 + i * 1.5, 26, all_items[i])
	hint(61.0, 18, "宝箱と魔法の本（E）")
	hint(61.0, 16, "R：魔法の切りかえ　T：サブ武器の切りかえ（長押しで輪）")
	hint(46.0, 15, "2：開発パネル\n3：マップワープ\n1：この部屋にもどる")
	hint(20.0, 18, "↓ 各ステージへの扉（E）")
	hint(60.0, 21, "» ここで敵と戦う")
	hint(79.0, 12, "高さ 3マス・6マス")
	hint(90.0, 22, "幅5")
	hint(101.5, 22, "幅8")
	hint(116.5, 22, "幅12")
	end_level("dev_room", 42, 26)


# ================================================================ 錬成所（かがり火の横の扉から入る）
func build_level_smith() -> void:
	begin_level("SmithRoom", "smith", "forge", "錬成所", "素材とお金で 装備を作る", "music_forge", Color(0.95, 0.85, 0.8))
	level_bottom = 30
	fill(0, 0, 39, level_bottom)
	room(4, 12, 35, 21)
	finish_terrain()
	for x in [8, 16, 24, 32]:
		torches([[x, 18]])
	pillar(12, 12, 21)
	pillar(28, 12, 21)
	deco_at("anvil", [[20, 20], [26, 20]])
	for x in [14, 30]:
		put(props_group, "props/chain", x, 12)
	# 出口
	var ex := Area2D.new()
	ex.name = "SmithExit"
	ex.collision_layer = 0
	ex.collision_mask = 2
	ex.z_index = -4
	ex.position = Vector2(7 * T + 8, 22 * T)
	ex.set_script(load("res://scripts/world/smith_exit.gd"))
	col(ex, rect_shape(Vector2(28, 44)), Vector2(0, -22))
	var exs := Sprite2D.new()
	exs.name = "Sprite"
	exs.texture = load("res://assets/props/passage.png")
	exs.offset = Vector2(0, -25)
	exs.self_modulate = Color(0.6, 1.0, 0.6)
	ex.add_child(exs)
	points_group.add_child(ex)
	# 鍛冶屋
	var sm := Area2D.new()
	sm.name = "Blacksmith"
	sm.collision_layer = 0
	sm.collision_mask = 2
	sm.position = Vector2(23 * T + 8, 22 * T)
	sm.set_script(load("res://scripts/world/blacksmith.gd"))
	col(sm, rect_shape(Vector2(40, 40)), Vector2(0, -20))
	var sms := anim_sprite("smith", "idle")
	sms.offset = Vector2(0, -30)
	sms.flip_h = true
	sms.scale = Vector2(1.25, 1.25)
	sms.modulate = Color(1.3, 1.2, 1.1)
	sm.add_child(sms)
	light(sm, Vector2(0, -20), Color(1.0, 0.7, 0.4), 0.9, 1.0)
	points_group.add_child(sm)
	hint(23.5, 14, "鍛冶屋")
	hint(13.0, 14, "敵を倒して 素材とお金を集めよう")
	end_level("smith_room", 10, 20)


# ================================================================ 第2・第3ワールド
## 新しいワールドの敵は、いまいる敵の「色ちがい・強さちがい」で作る。
## hp・souls はもとの敵にかける倍率。props は enemy.gd の数字（tint＝色、power＝攻撃の倍率、
## counter＝反撃する確率、magic_only＝魔法しか効かない、front_guard＝正面の守り）
func variant(src: String, dst: String, hp: float, souls: float, props: Dictionary, extra_attacks: Array = []) -> void:
	var e: Node = inst("res://scenes/enemies/%s.tscn" % src)
	e.scene_file_path = ""
	e.name = dst.capitalize().replace(" ", "")
	e.set("max_hp", float(e.get("max_hp")) * hp)
	e.set("souls", int(float(e.get("souls")) * souls))
	# 専用の絵（tools/art/worlds_chars.py が描いた assets/sprites/◯◯.png）に差しかえる
	if ResourceLoader.exists("res://resources/%s_frames.tres" % dst):
		(e.get_node("Visuals/Sprite") as AnimatedSprite2D).sprite_frames = load("res://resources/%s_frames.tres" % dst)
	for k in props:
		e.set(k, props[k])
	if not extra_attacks.is_empty():
		var list: Array[AttackData] = []
		for a in e.get("attacks"):
			list.append(a)
		for a in extra_attacks:
			list.append(attack(a))
		e.set("attacks", list)
	save_scene(e, "res://scenes/enemies/%s.tscn" % dst)


func build_world_enemies() -> void:
	var orb: PackedScene = load("res://scenes/props/orb.tscn")
	var spit := {"anim": "attack2", "damage": 16.0, "use_range": 170.0, "min_range": 50.0, "total": 0.9, "hit_from": 0.45, "hit_to": 0.5, "ranged": true, "sfx": "magic"}
	# ---- 第2ワールド：沈んだ海の都（難易度2）。体力1.8倍・攻撃1.5倍。
	# [もとの敵, ファイル名, 名前, 特別な力（enemy.gd の数字）, 足す攻撃]
	var w2 := [
		["crawler", "w2_crab", "岩がに", {"front_guard": 0.7}],
		["skeleton", "w2_pirate", "海ぞくの亡霊", {"dodge": 0.45}],
		["bat", "w2_jelly", "電気くらげ", {"move_speed": 30.0, "aura": 12.0, "death_cloud": Color(0.7, 0.9, 1.0, 1.0)}],
		["spider", "w2_eel", "うつぼ", {}],
		["fishman", "w2_fishman", "魚人の槍兵", {}],
		["priest", "w2_mermaid", "人魚の歌い手", {}],
		["bloated", "w2_clam", "大貝", {"front_guard": 0.8, "projectile": orb, "shot_offset": Vector2(12, -14)}, [spit]],
		["wolf", "w2_shark", "陸ざめ", {"leap": 150.0}],
		["gazer", "w2_deepfish", "深海の目", {}],
		["heavy_knight", "w2_knight", "おぼれた騎士", {"counter": 0.45}],
		["spearman", "w2_serpent", "海へびの衛兵", {"counter": 0.3, "dodge": 0.3}],
		["troll", "w2_golem", "さんごのゴーレム", {"spike_attack": true}, [spit.merged({"damage": 26.0, "use_range": 190.0, "min_range": 80.0, "total": 1.1, "sfx": "slam"})]],
		["ghost", "w2_wisp", "海の鬼火", {"magic_only": true, "aura": 10.0}],
	]
	for v in w2:
		variant(v[0], v[1], 1.8, 2.2, {"display_name": v[2], "power": 1.5}.merged(v[3], true), v[4] if v.size() > 4 else [])
	# ---- 第3ワールド：毒の沼と大樹の森（難易度3）。体力2.6倍・攻撃2倍。
	var w3 := [
		["bloated", "w3_toad", "毒ガエル", {"leap": 210.0, "move_speed": 44.0, "death_cloud": Color(0.6, 0.3, 0.8, 1.0)}],
		["crawler", "w3_snake", "沼へび", {"dodge": 0.5, "leap": 120.0}],
		["skeleton", "w3_shroom", "きのこの兵", {"revives": 2, "death_cloud": Color(1.0, 0.5, 0.85, 1.0)}],
		["heavy_knight", "w3_beetle", "よろい虫", {"front_guard": 0.9}],
		["orc", "w3_flower", "食人花", {"counter": 0.55}],
		["priest", "w3_witch", "森の魔女", {"dodge": 0.5}],
		["bat", "w3_wasp", "毒ばち", {"move_speed": 62.0}],
		["spearman", "w3_thorn", "いばらの番人", {"counter": 0.5}],
		["ghost", "w3_mist", "霧の精霊", {"magic_only": true, "aura": 14.0}],
		["troll", "w3_treant", "動く古木", {"spike_attack": true}, [spit.merged({"damage": 30.0, "use_range": 200.0, "min_range": 80.0, "total": 1.1, "sfx": "slam"})]],
		["paladin", "w3_guard", "森の守り手", {"counter": 0.5}],
		["gazer", "w3_moth", "りんぷんの蛾", {}],
	]
	for v in w3:
		variant(v[0], v[1], 2.6, 3.5, {"display_name": v[2], "power": 2.0}.merged(v[3], true), v[4] if v.size() > 4 else [])
	# ---- ボス。[もとのボス, ファイル名, 名前, boss_id, 体力の倍率, 攻撃の倍率, 倒したときの言葉, 特別な力]
	# moves＝新しい動き（boss.gd）、reward_skill＝倒すと覚える技、summon＝形態が変わるときに呼ぶ手下
	var bosses := [
		["boss_ash_king", "boss_w2_captain", "海ぞく船長の亡霊", "ghost_captain", 1.9, 1.4, "船長は 波に消えた",
			{"moves": PackedStringArray(["charge", "ring"]), "hazard_color": Color(0.5, 1.0, 0.95), "summon": load("res://scenes/enemies/w2_pirate.tscn"), "summon_count": 2}],
		["boss_giant", "boss_w2_octopus", "大ダコ", "great_octopus", 1.5, 1.4, "大ダコは 海の底へ沈んだ",
			{"moves": PackedStringArray(["spikes", "clouds"]), "hazard_color": Color(0.85, 0.4, 0.5)}],
		["boss_bishop", "boss_w2_witch", "人魚の魔女", "mermaid_witch", 1.7, 1.5, "魔女の歌が やんだ",
			{"moves": PackedStringArray(["ring", "pull"]), "hazard_color": Color(0.5, 0.9, 1.0), "reward_skill": "mermaid_breath"}],
		["boss_warden", "boss_w2_idol", "石の海神像", "sea_idol", 1.8, 1.5, "海神像は くずれおちた",
			{"moves": PackedStringArray(["spikes", "ward"]), "hazard_color": Color(0.4, 0.85, 0.9), "front_guard": 0.5}],
		["boss_grave_wolf", "boss_w2_lantern", "ちょうちんの大魚", "lantern_fish", 3.0, 1.7, "深海の光が 消えた",
			{"moves": PackedStringArray(["dive", "charge"]), "hazard_color": Color(1.0, 0.95, 0.6)}],
		["boss_first_king", "boss_w2_king", "沈んだ都の王", "sea_king", 1.6, 1.5, "海の王は 泡になった",
			{"moves": PackedStringArray(["pull", "spikes", "ward"]), "hazard_color": Color(0.4, 0.8, 1.0), "counter": 0.25, "reward_skill": "parry"}],
		["boss_grave_wolf", "boss_w3_toad", "沼の主の大ガエル", "swamp_toad", 4.2, 2.1, "沼の主は 泥に沈んだ",
			{"moves": PackedStringArray(["charge", "clouds"]), "hazard_color": Color(0.6, 0.3, 0.8)}],
		["boss_warden", "boss_w3_worm", "根をはむ大虫", "root_worm", 2.7, 1.9, "大虫は 動かなくなった",
			{"moves": PackedStringArray(["dive", "spikes"]), "hazard_color": Color(0.7, 0.5, 0.3), "reward_skill": "wall_kick"}],
		["boss_bishop", "boss_w3_witch", "森の大魔女", "forest_witch", 2.6, 2.0, "魔女は 木の葉になって散った",
			{"moves": PackedStringArray(["ring", "clouds"]), "hazard_color": Color(0.6, 1.0, 0.4), "reward_skill": "poison_ward"}],
		["boss_ash_king", "boss_w3_knight", "うろの騎士", "hollow_knight", 3.2, 2.0, "騎士は うろへ還った",
			{"moves": PackedStringArray(["charge", "ward"]), "hazard_color": Color(1.0, 0.8, 0.4), "counter": 0.35}],
		["boss_giant", "boss_w3_queen", "胞子の女王", "spore_queen", 2.4, 2.0, "女王は 胞子になって散った",
			{"moves": PackedStringArray(["clouds", "ring"]), "hazard_color": Color(1.0, 0.5, 0.85), "summon": load("res://scenes/enemies/w3_shroom.tscn"), "summon_count": 3}],
		["boss_first_king", "boss_w3_heart", "大樹の心臓", "heart_of_tree", 2.4, 2.1, "大樹は 静かに眠りについた",
			{"moves": PackedStringArray(["spikes", "ring", "ward"]), "hazard_color": Color(0.5, 0.9, 0.4), "counter": 0.3, "summon": load("res://scenes/enemies/w3_thorn.tscn"), "summon_count": 2, "reward_skill": "tree_blessing"}],
	]
	for b in bosses:
		variant(b[0], b[1], b[4], b[4] * 1.5, {"display_name": b[2], "boss_id": b[3], "power": b[5], "death_text": b[6], "reward_skill": "", "tint": Color.WHITE,
			"move_damage": 16.0}.merged(b[7], true))


## 新しいワールドのステージの一覧。1行が1ステージ。
## plan＝ステージの形。階ごとに「場面」の名前を進む順にならべる（場面の中身は world_seg()。"siphon:40" のように幅を付けられる物もある）
## shafts＝階と階をつなぐ たて穴の種類。{番号: "kick"} と書いた穴は足場がなく、壁けりで登る
## dir＝"down"（下へ降りる）か "up"（上へ登る）、open＝屋根のない外
## foes＝地上の敵、air＝飛ぶ敵、elite＝強敵にする敵、item＝かくし部屋の中身（"sub:◯◯" "spell:◯◯" か "flask"）
## barrier＝かくし部屋をふさぐ物（"vines"＝つた、"crack"＝ひびのかべ、"gate"＝的で開く格子）
func world_specs() -> Array:
	var D := Color(0.72, 0.8, 0.9)
	return [
		{"file": "w2_1_beach", "stage": "w2_beach", "theme": "beach", "title": "第2ワールド 1", "sub": "難破船の浜", "music": "music_forest", "dark": Color(0.86, 0.9, 1.0),
			"plan": [["run","tide","deck","pit","swim","pair","steps","tide","deck","fire","gap","dive","arena","columns","pair","deck","swim","run"]],
			"shafts": {}, "dir": "down", "open": true, "foes": ["w2_crab", "w2_pirate", "w2_shark"], "air": ["w2_jelly"], "elite": "w2_pirate",
			"boss": "boss_w2_captain", "boss_id": "ghost_captain", "item": "sub:whip", "barrier": "vines", "hint": "盾で守る敵は 強攻撃か 背後から"},
		{"file": "w2_2_coral", "stage": "w2_coral", "theme": "coral", "title": "第2ワールド 2", "sub": "さんごの洞くつ", "music": "music_dungeon", "dark": D,
			"plan": [["run","swim","tunnel","pit","pair"],["dive","steps","run","swim"],["tunnel","columns","swim","pair"],["pair","dive","arena","pit"]],
			"shafts": {}, "dir": "down", "foes": ["w2_crab", "w2_eel", "w2_fishman", "w2_clam"], "air": ["w2_jelly"], "elite": "w2_fishman",
			"boss": "boss_w2_octopus", "boss_id": "great_octopus", "item": "spell:ice_spear", "barrier": "crack"},
		{"file": "w2_3_town", "stage": "w2_town", "theme": "town", "title": "第2ワールド 3", "sub": "沈んだ町", "music": "music_castle", "dark": D,
			"plan": [["pair","steps","swim","arena","gap"],["columns","pair","dive","ledges","run"],["run","bridge","tide","arena","steps"]],
			"shafts": {}, "dir": "down", "foes": ["w2_pirate", "w2_fishman", "w2_knight", "w2_mermaid"], "air": ["w2_jelly", "w2_deepfish"], "elite": "w2_knight",
			"boss": "boss_w2_witch", "boss_id": "mermaid_witch", "item": "sub:boomerang", "barrier": "gate", "hint": "騎士は 正面から斬ると 反撃する"},
		{"file": "w2_4_temple", "stage": "w2_temple", "theme": "temple", "title": "第2ワールド 4", "sub": "海底の神殿", "music": "music_cathedral", "dark": D,
			"plan": [["run","columns","pair","swim"],["steps","tunnel","dive"],["siphon:40","pair"],["ledges","bridge","pit","run"],["columns","arena","swim"]],
			"shafts": {}, "dir": "up", "foes": ["w2_serpent", "w2_knight", "w2_mermaid", "w2_clam"], "air": ["w2_deepfish"], "elite": "w2_serpent",
			"boss": "boss_w2_idol", "boss_id": "sea_idol", "item": "sub:hookshot", "barrier": "vines"},
		{"file": "w2_5_abyss", "stage": "w2_abyss", "theme": "abyss", "title": "第2ワールド 5", "sub": "深海のさけ目", "music": "music_tomb", "dark": Color(0.5, 0.56, 0.74),
			"plan": [["pair","gap","dive","tunnel"],["siphon:64"],["bridge","columns","pair","pit"],["swim","arena","tunnel","gap"]],
			"shafts": {}, "dir": "down", "foes": ["w2_shark", "w2_eel", "w2_golem", "w2_serpent"], "air": ["w2_deepfish", "w2_wisp"], "elite": "w2_golem",
			"boss": "boss_w2_lantern", "boss_id": "lantern_fish", "item": "spell:thunder", "barrier": "crack", "hint": "海の鬼火は 魔法（F）でしか 倒せない"},
		{"file": "w2_6_seathrone", "stage": "w2_seathrone", "theme": "seathrone", "title": "第2ワールド 6", "sub": "海の王の玉座", "music": "music_cathedral", "dark": D,
			"plan": [["pair","columns","dive","steps"],["siphon:44","arena"],["ledges","bridge","pair","columns","run"]],
			"shafts": {}, "dir": "up", "foes": ["w2_knight", "w2_serpent", "w2_golem", "w2_mermaid"], "air": ["w2_wisp", "w2_deepfish"], "elite": "w2_knight",
			"boss": "boss_w2_king", "boss_id": "sea_king", "item": "flask", "barrier": "gate"},
		{"file": "w3_1_swamp", "stage": "w3_swamp", "theme": "swamp", "title": "第3ワールド 1", "sub": "毒の沼", "music": "music_forest", "dark": Color(0.8, 0.9, 0.8),
			"plan": [["run","poison","pair","steps","bog","tide","caps","pit","fire","poison","arena","bog","deck","gap","poison","pair","bog","columns","run"]],
			"shafts": {}, "dir": "down", "open": true, "foes": ["w3_toad", "w3_snake", "w3_shroom"], "air": ["w3_wasp"], "elite": "w3_toad",
			"boss": "boss_w3_toad", "boss_id": "swamp_toad", "item": "sub:hammer", "barrier": "crack", "hint": "守る敵・反撃する敵に 気をつけて"},
		{"file": "w3_2_roots", "stage": "w3_roots", "theme": "roots", "title": "第3ワールド 2", "sub": "大樹の根の国", "music": "music_dungeon", "dark": Color(0.74, 0.76, 0.7),
			"plan": [["run","tunnel","poison","pair","pit"],["bog","steps","tunnel","run"],["columns","poison","ledges","pair"],["tunnel","bog","arena"]],
			"shafts": {}, "dir": "down", "foes": ["w3_snake", "w3_shroom", "w3_beetle", "w3_thorn"], "air": ["w3_moth"], "elite": "w3_beetle",
			"boss": "boss_w3_worm", "boss_id": "root_worm", "item": "spell:barrier", "barrier": "vines"},
		{"file": "w3_3_canopy", "stage": "w3_canopy", "theme": "canopy", "title": "第3ワールド 3", "sub": "こずえの道", "music": "music_forest", "dark": Color(0.84, 0.94, 0.84),
			"plan": [["run","caps","pair","gap"],["bridge","steps","poison"],["caps","bridge","run"],["columns","pair","ledges","pit"],["bridge","arena","gap"]],
			"shafts": {1: "kick", 3: "kick"}, "dir": "up", "foes": ["w3_flower", "w3_beetle", "w3_witch", "w3_thorn"], "air": ["w3_wasp", "w3_moth"], "elite": "w3_flower",
			"boss": "boss_w3_witch", "boss_id": "forest_witch", "item": "sub:gun", "barrier": "gate", "hint": "食人花には 魔法や飛び道具を"},
		{"file": "w3_4_hollow", "stage": "w3_hollow", "theme": "hollow", "title": "第3ワールド 4", "sub": "大樹のうろ", "music": "music_castle", "dark": Color(0.8, 0.74, 0.66),
			"plan": [["pair","tunnel","ledges","poison"],["mire:30","steps","run"],["columns","tunnel","arena","pit"],["caps","bog","pair"]],
			"shafts": {0: "kick", 2: "kick"}, "dir": "up", "foes": ["w3_guard", "w3_flower", "w3_treant", "w3_witch"], "air": ["w3_mist"], "elite": "w3_guard",
			"boss": "boss_w3_knight", "boss_id": "hollow_knight", "item": "sub:mirror", "barrier": "crack", "hint": "霧の精霊は 魔法（F）でしか 倒せない"},
		{"file": "w3_5_mush", "stage": "w3_mush", "theme": "mush", "title": "第3ワールド 5", "sub": "光るきのこの谷", "music": "music_tomb", "dark": Color(0.62, 0.56, 0.78),
			"plan": [["run","caps","poison","pair"],["caps","bog","pit","run"],["mire:36","arena"],["columns","caps","tunnel"],["poison","pair","caps","gap"]],
			"shafts": {}, "dir": "down", "foes": ["w3_shroom", "w3_treant", "w3_guard", "w3_beetle"], "air": ["w3_mist", "w3_moth"], "elite": "w3_treant",
			"boss": "boss_w3_queen", "boss_id": "spore_queen", "item": "spell:wind_blade", "barrier": "vines"},
		{"file": "w3_6_crown", "stage": "w3_crown", "theme": "crown", "title": "第3ワールド 6", "sub": "大樹のいただき", "music": "music_cathedral", "dark": Color(0.84, 0.92, 0.8),
			"plan": [["pair","bridge","columns","poison","run"],["mire:26","caps","arena","pit"],["bridge","ledges","pair","columns","gap"]],
			"shafts": {1: "kick"}, "dir": "up", "foes": ["w3_guard", "w3_flower", "w3_treant", "w3_witch", "w3_thorn"], "air": ["w3_mist", "w3_wasp"], "elite": "w3_guard",
			"boss": "boss_w3_heart", "boss_id": "heart_of_tree", "item": "flask", "barrier": "gate"},
	]


## かくし部屋をふさぐ かべ・的を置く（scripts/world/barrier.gd、shot_target.gd）
func barrier(kind: String, x: float, y: int, id: String) -> void:
	var b := StaticBody2D.new()
	b.name = "Barrier"
	b.collision_layer = 1
	b.collision_mask = 0
	b.set_script(load("res://scripts/world/barrier.gd"))
	b.set("kind", kind)
	b.set("barrier_id", id)
	b.set("link", id)
	col(b, rect_shape(Vector2(32, 48)), Vector2(0, -24))
	b.position = Vector2(x * T, y * T)
	hazards_group.add_child(b, true)


func target(x: float, y: float, link: String) -> void:
	var t := StaticBody2D.new()
	t.name = "Target"
	t.collision_layer = 16      # 主人公はすり抜ける。飛び道具だけが当たる
	t.collision_mask = 0
	t.set_script(load("res://scripts/world/shot_target.gd"))
	t.set("link", link)
	var shape := CircleShape2D.new()
	shape.radius = 9.0
	col(t, shape)
	t.position = Vector2(x * T, y * T)
	hazards_group.add_child(t, true)


# ---------------------------------------------------------------- 場面（ステージの部品）
## 場面の幅（マス）。"siphon:40" のように書いた物は、その数字が幅になる
const SEG_W := {"run": 8, "pair": 10, "fire": 6, "pit": 7, "gap": 11, "steps": 13, "columns": 16, "deck": 18, "tide": 12, "swim": 16, "dive": 24,
	"poison": 14, "bog": 20, "tunnel": 14, "bridge": 20, "caps": 18, "ledges": 14, "arena": 16}
var _sa := 0          # いま作っている場面の入口の列
var _sd := 1          # 進む向き（1＝右、-1＝左）
var _si := 0          # 敵を順番に選ぶための数
var _sfire := 0


func seg_width(token: String) -> int:
	var parts := token.split(":")
	return int(parts[1]) if parts.size() > 1 else int(SEG_W[parts[0]])


## 場面の中の位置 u（入口が0）を、マップの列になおす
func sx(u: float) -> float:
	return _sa + _sd * u
func sfill(u0: int, y0: int, u1: int, y1: int) -> void:
	fill(mini(int(sx(u0)), int(sx(u1))), y0, maxi(int(sx(u0)), int(sx(u1))), y1)
func scarve(u0: int, y0: int, u1: int, y1: int) -> void:
	carve(mini(int(sx(u0)), int(sx(u1))), y0, maxi(int(sx(u0)), int(sx(u1))), y1)
func splat(u0: int, u1: int, y: int) -> void:
	plat(mini(int(sx(u0)), int(sx(u1))), maxi(int(sx(u0)), int(sx(u1))), y)
func spool(kind: String, u0: int, u1: int, top: float, rows: float) -> Node:
	pool(kind, mini(int(sx(u0)), int(sx(u1))), maxi(int(sx(u0)), int(sx(u1))), top, rows)
	return hazards_group.get_child(hazards_group.get_child_count() - 1)
func sspikes(u0: int, u1: int, y: int) -> void:
	for u in range(u0, u1 + 1):
		spikes(int(sx(u)), y)
func sfoe(sp: Dictionary, u: float, y: int, elite := false) -> void:
	var foes: Array = sp["foes"]
	foes_at(sp["elite"] if elite else foes[_si % foes.size()], [[int(sx(u)), y]], elite)
	_si += 1
func sflier(sp: Dictionary, u: float, y: int) -> void:
	var air: Array = sp["air"]
	if not air.is_empty():
		fliers(air[_si % air.size()], [[sx(u), y]])
		_si += 1
func ssouls(u: float, y: int, amount := 500) -> void:
	treasure("souls", sx(u), y, amount)


## 場面を1つ作る。token＝場面の名前、a＝入口の列、d＝進む向き、top＝天井の行、fl＝床の行。
## phase 0 は地形（かべ・穴）、phase 1 は物（足場・水・敵・宝）。新しい場面は ここに足す。
func world_seg(token: String, a: int, d: int, top: int, fl: int, phase: int, sp: Dictionary) -> void:
	_sa = a
	_sd = d
	var kind := token.split(":")[0]
	var w := seg_width(token)
	var wtop := maxi(top, fl - 9)      # ぶら下がるかべの上のはし（外のステージでは高さ9まで）
	var terrain := phase == 0
	match kind:
		"run":      # 平らな道に敵1体
			if not terrain:
				sfoe(sp, 4, fl - 3)
		"pair":     # 敵2体と飛ぶ敵
			if not terrain:
				sfoe(sp, 3, fl - 3)
				sfoe(sp, 7, fl - 3)
				sflier(sp, 5, fl - 5)
		"fire":     # 途中のかがり火
			if not terrain:
				_sfire += 1
				bonfire_at(int(sx(3)), fl - 2, "%s_mid%d" % [level_stage, _sfire])
		"pit":      # とげの穴
			if terrain:
				scarve(2, fl, 4, fl + 2)
			else:
				sspikes(2, 4, fl + 3)
				sfoe(sp, 6, fl - 3)
		"gap":      # 広い穴（二段ジャンプ）
			if terrain:
				scarve(2, fl, 7, fl + 3)
			else:
				sspikes(2, 7, fl + 4)
				sfoe(sp, 9, fl - 3)
		"steps":    # 石の段と、その先の足場
			if terrain:
				sfill(2, fl - 2, 4, fl - 1)
				sfill(5, fl - 4, 8, fl - 1)
			else:
				splat(9, 11, fl - 6)
				ssouls(10, fl - 8)
				sfoe(sp, 6.5, fl - 7)
		"columns":  # とげの上に立つ柱をわたる
			if terrain:
				scarve(1, fl, 14, fl + 2)
				sfill(2, fl - 2, 3, fl + 2)
				sfill(6, fl - 4, 7, fl + 2)
				sfill(10, fl - 3, 11, fl + 2)
			else:
				sspikes(1, 1, fl + 3)
				sspikes(4, 5, fl + 3)
				sspikes(8, 9, fl + 3)
				sspikes(12, 14, fl + 3)
				sflier(sp, 8.5, fl - 7)
		"deck":     # 2段の木の足場（船の甲板・やぐら）
			if not terrain:
				splat(1, 16, fl - 4)
				splat(4, 13, fl - 8)
				sfoe(sp, 5, fl - 6)
				sfoe(sp, 11, fl - 10)
				sfoe(sp, 9, fl - 2)
				ssouls(8, fl - 10, 700)
		"tide":     # 浅い水たまり
			if terrain:
				scarve(1, fl, 10, fl + 1)
			else:
				spool("water", 1, 10, fl, 2)
				sfoe(sp, 5, fl)
		"swim":     # 深い水。かべの下をもぐってくぐる
			if terrain:
				scarve(2, fl, 13, fl + 5)
				sfill(7, wtop, 8, fl + 2)
			else:
				spool("deep_water", 2, 13, fl, 6)
				if level_stage == "w2_beach":
					hint(sx(1 if d > 0 else 12), fl - 5, "深い水：↑で泳ぐ。息に注意")
				sflier(sp, 4.5, fl + 3)
				ssouls(11, fl + 4, 400)
		"dive":     # もっと深い水。かべが2まい
			if terrain:
				scarve(2, fl, 21, fl + 7)
				sfill(6, wtop, 8, fl + 3)
				sfill(13, wtop, 15, fl + 4)
				sfill(19, fl + 4, 21, fl + 7)
			else:
				spool("deep_water", 2, 21, fl, 8)
				sflier(sp, 10.5, fl + 5)
				sflier(sp, 17, fl + 2)
				ssouls(11, fl + 6, 800)
		"siphon":   # 長い水中の道。息がもたない（技「人魚の息」が要る）
			if terrain:
				scarve(2, fl, w - 3, fl + 6)
				sfill(5, wtop, w - 6, fl + 2)
				sfill(w - 4, fl + 4, w - 3, fl + 6)
				for u in range(12, w - 10, 11):
					sfill(u, fl + 6, u + 2, fl + 6)
			else:
				spool("deep_water", 2, w - 3, fl, 7)
				for u in range(10, w - 8, 9):
					sflier(sp, u, fl + 4)
				ssouls(w / 2.0, fl + 5, 1200)
				hint(sx(0 if d > 0 else 9), fl - 5, "長い水の道。人魚の息が いる")
		"poison":   # 毒の池。足場をとんでわたる
			if terrain:
				scarve(2, fl, 11, fl + 1)
			else:
				spool("poison", 2, 11, fl + 0.4, 1.6)
				if level_stage == "w3_swamp":
					hint(sx(1 if d > 0 else 12), fl - 7, "毒の沼：入ると HPが減る")
				splat(3, 4, fl - 2)
				splat(8, 9, fl - 3)
				sflier(sp, 6, fl - 6)
				sfoe(sp, 12.5, fl - 3)
		"bog":      # 広い毒の沼。小さな石が2つあるだけ
			if terrain:
				scarve(1, fl, 18, fl)
				sfill(6, fl - 1, 6, fl)
				sfill(12, fl - 1, 12, fl)
			else:
				spool("poison", 1, 18, fl + 0.3, 0.7)
				sfoe(sp, 9, fl - 2)
				sflier(sp, 14, fl - 5)
		"mire":     # 天井の低い 長い毒の道（技「毒よけ」が要る）
			if terrain:
				scarve(1, fl, w - 2, fl)
				sfill(3, top, w - 4, fl - 4)
			else:
				spool("poison", 1, w - 2, fl + 0.3, 0.7).set("damage", 20.0)
				for u in range(8, w - 6, 9):
					sfoe(sp, u, fl - 2)
				hint(sx(0 if d > 0 else 9), fl - 5, "毒の ぬま道。毒よけが いる")
		"tunnel":   # 天井の低い道で戦う
			if terrain:
				sfill(1, top, 12, fl - 4)
			else:
				sfoe(sp, 4, fl - 2)
				sfoe(sp, 9, fl - 2)
		"bridge":   # とげの谷にかかる とぎれた橋
			if terrain:
				scarve(1, fl, 18, fl + 5)
			else:
				sspikes(1, 18, fl + 6)
				splat(3, 5, fl)
				splat(9, 11, fl - 1)
				splat(15, 16, fl)
				sflier(sp, 7, fl - 4)
				sflier(sp, 13, fl - 5)
		"caps":     # きのこ・枝の足場が3つ
			if not terrain:
				splat(2, 5, fl - 3)
				splat(8, 11, fl - 5)
				splat(13, 16, fl - 3)
				for u in [3, 9, 15]:
					pillar(int(sx(u)), fl - (4 if u == 9 else 2), fl - 1)
				ssouls(9.5, fl - 7)
				sfoe(sp, 6, fl - 2)
				sfoe(sp, 12, fl - 2)
				sflier(sp, 14, fl - 6)
		"ledges":   # 足場を登ると、天井のくぼみに宝
			if terrain:
				scarve(9, top - 4, 12, top - 1)
			else:
				splat(1, 3, fl - 3)
				splat(5, 7, fl - 5)
				splat(9, 12, top)
				ssouls(10.5, top - 2, 900)
				sfoe(sp, 10, fl - 3)
		"arena":    # 広場。強敵と手下
			if not terrain:
				sfoe(sp, 8, fl - 3, true)
				sfoe(sp, 4, fl - 3)
				sfoe(sp, 12, fl - 3)


## 新しいワールドのステージを1つ作る。sp は world_specs() の1行。
## 形は sp["plan"]（階ごとの場面のならび）で決まる。階は右へ・左へと折り返して進む。
func world_level(sp: Dictionary) -> void:
	var plan: Array = sp["plan"]
	var kicks: Dictionary = sp.get("shafts", {})
	var n := plan.size()
	var open: bool = sp.get("open", false)
	var stage: String = sp["stage"]
	var X0 := 14
	var H := 14 if open else 10      # 部屋の高さ
	var gap := 26                    # 階と階の間（行）
	var base := 24
	var usable := 0                  # 場面をならべる長さ（いちばん長い階に合わせる）
	for fl_plan in plan:
		var sum := 0
		for token in fl_plan:
			sum += seg_width(token)
		usable = maxi(usable, sum)
	var W := X0 + 24 + usable
	_si = 0
	_sfire = 0
	begin_level(str(sp["file"]).capitalize().replace(" ", ""), stage, sp["theme"], sp["title"], sp["sub"], sp["music"], sp["dark"])
	level_bottom = base + (n - 1) * gap + H + 14
	var total_w := W + 55
	fill(0, 0, total_w, level_bottom)
	var tops := []                   # 進む順に、各階の天井の行
	var right := []                  # その階を右へ進むか
	for k in n:
		tops.append(base + (k if sp["dir"] == "down" else n - 1 - k) * gap)
		right.append((n - 1 - k) % 2 == 0)
	for k in n:
		room(X0, tops[k], W, tops[k] + H - 1, not open)
		if open:
			carve(X0, 2, W, tops[k] - 1)     # 外：空まで開ける
	var shafts := []                 # [左の列, 上の階の天井, 下の階の天井, 種類]
	for k in n - 1:
		var sx0: int = W - 8 if right[k] else X0
		var upper: int = mini(tops[k], tops[k + 1])
		var lower: int = maxi(tops[k], tops[k + 1])
		var kind: String = kicks.get(k, "zig")
		if kind == "kick":
			room(sx0 + 3, upper + H, sx0 + 5, lower - 1)      # はば3マスの せまい穴
		else:
			room(sx0, upper + H, sx0 + 8, lower - 1)
		shafts.append([sx0, upper, lower, kind])
	# ---- 場面の地形
	var segs := []                   # [場面, 入口の列, 向き, 天井, 床]
	for k in n:
		var d := 1 if right[k] else -1
		var a: int = X0 + 14 if right[k] else W - 14
		for token in plan[k]:
			segs.append([token, a, d, tops[k], tops[k] + H])
			a += d * seg_width(token)
	for sg in segs:
		world_seg(sg[0], sg[1], sg[2], sg[3], sg[4], 0, sp)
	if not open:
		for k in n:
			back(X0, tops[k] - 5, W, tops[k] + H + 9)     # くりぬいた穴・水の底にも 奥のかべをはる
	# かくし部屋（左のはし）。右へ進む階のうち、まん中あたりの階に作る
	var a_floor := 0
	for k in n:
		if right[k] and k >= (n - 1) / 2:
			a_floor = k
			break
	if not right[a_floor]:
		for k in n:
			if right[k]:
				a_floor = k
	var afl: int = tops[a_floor] + H
	room(4, afl - 6, 11, afl - 1)
	carve(12, afl - 3, 13, afl - 1)
	var gx := W + 1
	var bfl: int = tops[n - 1] + H
	boss_room_carve(gx, bfl)
	finish_terrain()

	# ---- たて穴
	for sh in shafts:
		var sx0: int = sh[0]
		if sh[3] == "kick":
			var lfl: int = sh[2] + H         # 下の階の床
			plat(sx0, sx0 + 2, lfl - 3)      # 穴の入口まで登る足場
			plat(sx0 + 5, sx0 + 8, lfl - 6)
			for y in range(sh[1] + H + 1, sh[2] + 1, 3):
				stand_extra[Vector2i(sx0 + 3, y)] = true      # 道の確認用：壁けりで登れる
				stand_extra[Vector2i(sx0 + 5, y)] = true
			hint(sx0 - 1.0, lfl - 12, "壁けり：かべで ジャンプ")
		else:
			zigzag(sx0, sx0 + 8, sh[1] + H - 1, sh[2] + H, 4)
	if sp["dir"] == "up" and a_floor > 0 and kicks.get(a_floor - 1, "zig") != "kick":
		plat(X0, X0 + 3, afl)        # 登ってきた穴の上に、かくし部屋へ渡る足場
	# ---- 場面の物（足場・水・敵・宝）
	for sg in segs:
		world_seg(sg[0], sg[1], sg[2], sg[3], sg[4], 1, sp)
	# かざり
	for k in n:
		var fl: int = tops[k] + H
		for x in range(X0 + 6, W - 2, 10):
			if solid.has(Vector2i(x, fl - 3)) or not solid.has(Vector2i(x, fl)):
				continue
			torches([[x, fl - 3]])
			var clear := not open and solid.has(Vector2i(x + 3, fl))
			for y in range(tops[k], fl):
				if solid.has(Vector2i(x + 3, y)) or plat_cells.has(Vector2i(x + 3, y)):
					clear = false
			if clear:
				pillar(x + 3, tops[k], fl - 1)
	# ---- かがり火
	var start_x: int = X0 + 3 if right[0] else W - 3
	bonfire_at(start_x + (3 if right[0] else -3), tops[0] + H - 2, stage + "_0", true)
	for k in range(1, n):
		bonfire_at(X0 + 11 if right[k] else W - 11, tops[k] + H - 2, "%s_%d" % [stage, k])
	bonfire_at(W - 4, bfl - 2, stage + "_door")
	var all := world_specs()
	var i_spec := 0
	for i in all.size():
		if all[i]["file"] == sp["file"]:
			i_spec = i
	var next: String = "res://scenes/levels/%s.tscn" % all[i_spec + 1]["file"] if i_spec % 6 < 5 else ""
	boss_room(gx, bfl, sp["boss"], sp["boss_id"], stage, next)
	(points_group.get_node("BonfireBoss") as Node2D).set("bonfire_id", stage + "_boss")
	# ---- 戻る門（前のステージのボス部屋の出口へ）。ワールドの最初のステージには無い
	if i_spec % 6 > 0:
		var prev: Dictionary = all[i_spec - 1]
		var bx: float = start_x - 2 if right[0] else start_x + 2
		var door := put(points_group, "props/passage", bx, floor_at(bx, tops[0] + H - 2))
		door.set("door_id", "back")
		door.set("target_level", "res://scenes/levels/%s.tscn" % prev["file"])
		door.set("target_door", "boss_exit")
		door.set("label", "「%s」へ戻る" % prev["sub"])
		door.set("glow", Color(0.6, 1.0, 0.6))
	# ---- かくし部屋の中身と、ふさぐ物
	var item: String = sp["item"]
	if item == "flask":
		treasure("flask", 7, afl - 2)
	else:
		chest(7, afl - 2, item)
	var bid := stage + "_secret"
	barrier(sp["barrier"], 13, afl, bid)
	if sp["barrier"] == "gate":
		target(X0 + 5.5, afl - 4.5, bid)
		hint(X0 + 2.0, afl - 8, "的を 弓などで撃つと 格子が開く")
	if sp.has("hint"):
		hint(start_x + 4.0 if right[0] else start_x - 18.0, tops[0] + H - 7, sp["hint"])
	print(sp["file"], ":  width ", W, "  enemies ", enemies_group.get_child_count())
	var goals := {"gate": Vector2i(gx - 1, bfl - 1), "secret door": Vector2i(X0, afl - 1)}
	for k in range(1, n):
		goals["bonfire%d" % k] = Vector2i(X0 + 11 if right[k] else W - 11, tops[k] + H - 1)
	check_route(Vector2i(start_x, tops[0] + H - 1), goals, 6, 7)
	if OS.has_environment("DUMP_MAP"):       # 形の確認用：DUMP_MAP=1 を付けると /tmp/maps に文字の地図を書く
		dump_map(sp["file"], total_w)
	end_level(sp["file"], start_x, tops[0] + H - 2)


func dump_map(file: String, width: int) -> void:
	DirAccess.make_dir_recursive_absolute("/tmp/maps")
	var f := FileAccess.open("/tmp/maps/%s.txt" % file, FileAccess.WRITE)
	var marks := {}
	for g in [[enemies_group, "e"], [points_group, "o"], [hazards_group, "~"]]:
		for c in (g[0] as Node).get_children():
			var p := (c as Node2D).position
			var size := Vector2(16, 16)
			var body := c.get_node_or_null("Body") as ColorRect
			if body:
				size = body.size
			for xx in range(int(p.x / T), int((p.x + size.x - 1) / T) + 1):
				for yy in range(int((p.y - (0 if body else 8)) / T), int((p.y - (0 if body else 8) + size.y - 1) / T) + 1):
					marks[Vector2i(xx, yy)] = ("p" if c.name.begins_with("Poison") else "w") if body else g[1]
	for y in level_bottom:
		var line := ""
		for x in width:
			var c := Vector2i(x, y)
			line += "#" if solid.has(c) else ("=" if plat_cells.has(c) else marks.get(c, "."))
		f.store_line(line)
