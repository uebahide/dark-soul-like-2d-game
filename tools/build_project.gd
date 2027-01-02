extends "res://tools/build_enemies.gd"
## 【最初に一度だけ使った、組み立て用スクリプト】
## 画像からアニメーション・タイルセット・各シーン・第1ステージを作る。
## もう一度動かすと、エディタで直したシーンが上書きされるので注意。
## 使い方：godot --headless --path . res://tools/builder.tscn -- [what]
##   what = all / assets / scenes / enemies / level / input（省略すると all）
##   env は飾りと仕掛けのシーン（scenes/props/）だけを作り直す
##   enemies は敵とボスのシーン（scenes/enemies/）だけを作り直す
## ファイルは3つに分かれている（下のファイルが上のファイルを受けつぐ）：
##   tools/build_base.gd    … 共通の道具（シーンの保存、当たり判定の形 など）
##   tools/build_enemies.gd … 敵とボス【モンスター担当】
##   tools/build_project.gd … このファイル。小物・主人公・ステージ【本体】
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
	if what == "env":          # 飾りと仕掛けのシーンだけ（ステージ担当）
		build_prop_frames()
		build_props()
		build_props2()
	if what in ["all", "scenes"]:
		build_effects()
		build_props()
		build_props2()
		build_player()
	if what in ["all", "scenes", "enemies"]:
		build_all_enemies()
	if what in ["all", "scenes"]:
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
		if only in ["", "dev", "smith"]:
			build_level_smith()
	print("BUILD OK: ", what)
	get_tree().quit()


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
	f.base_font = load("res://assets/fonts/ShipporiMincho-SemiBold.ttf")      # なめらかな明朝。足りない字は下の DotGothic16 から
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
			if m.has("rects"):      # まわりの空きを切りつめた絵（realistic.py の _pack）。[x, y, 幅, 高さ, もとの左の空き, もとの上の空き]
				var r: Array = m["rects"][idx]
				at.region = Rect2(r[0], r[1], r[2], r[3])
				at.margin = Rect2(r[4], r[5], m["w"] - r[2], m["h"] - r[3])
			else:
				at.region = Rect2(idx % int(m["cols"]) * m["w"], idx / int(m["cols"]) * m["h"], m["w"], m["h"])
			sf.add_frame(anim, at)
	ResourceSaver.save(sf, "res://resources/%s_frames.tres" % n)


## 1枚の絵。下から up ドットの所が、足もとになる
func _art(node_name: String, file: String, up: int, z := 0) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = node_name
	s.texture = Art.tex("props/%s" % file)
	s.centered = false
	s.offset = Vector2(-s.texture.get_width() / 2.0, -up)
	s.z_index = z
	return s


func strip_frames(file: String, w: int, h: int, anims: Dictionary, out: String) -> void:
	var tex: Texture2D = Art.tex("props/%s" % file)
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
	strip_frames("torch", 24, 40, {"burn": [0, 8, 13.0, true]}, "torch")
	strip_frames("chandelier", 88, 48, {"lit": [0, 4, 9.0, true], "out": [4, 1, 1.0, false]}, "chandelier")
	strip_frames("crucible", 88, 48, {"lit": [0, 4, 9.0, true], "out": [4, 1, 1.0, false]}, "crucible")
	strip_frames("bonfire", 64, 64, {"unlit": [0, 1, 1.0, false], "lit": [1, 8, 11.0, true]}, "bonfire")     # 絵は tools/art/bonfire.py
	strip_frames("fog_gate", 92, 104, {"default": [0, 4, 7.0, true]}, "fog_gate")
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
	src.texture = Art.tex("tiles/%s_tiles" % theme)
	src.texture_region_size = Vector2i(T, T)
	src.use_texture_padding = false      # 2倍の絵（.tres）だと、あいだを空けた絵を作りなおすときに ずれるので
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
func simple_prop(file: String, offset: Vector2, out: String, z := -5) -> void:
	var s := Sprite2D.new()
	s.name = out.capitalize().replace(" ", "")
	s.texture = Art.tex("props/%s" % file)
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
	for n in ["armor", "barrel", "crate", "rubble", "merlon"]:
		simple_prop(n, Vector2(0, -(Art.tex("props/%s" % n) as Texture2D).get_height() / 2.0), n, -4)
	simple_prop("banner", Vector2(0, 36), "banner")
	simple_prop("window", Vector2(0, -28), "window", -8)
	simple_prop("chain", Vector2(0, 32), "chain")
	simple_prop("statue", Vector2(0, -44), "statue")
	simple_prop("throne", Vector2(0, -48), "throne")
	simple_prop("skulls", Vector2(0, -9), "skulls", -3)
	simple_prop("portcullis", Vector2(0, -40), "portcullis")
	var candle := Node2D.new()
	candle.name = "Candle"
	candle.z_index = -3
	var cs := Sprite2D.new()
	cs.name = "Sprite"
	cs.texture = Art.tex("props/candle")
	cs.offset = Vector2(0, -12)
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
	bs.offset = Vector2(0, -30)      # 絵の地面は下から2ドット目
	b.add_child(bs)
	var bl := light(b, Vector2(0, -22), Color(1.0, 0.6, 0.28), 1.0, 2.0, false)
	bl.visible = false
	var em := CPUParticles2D.new()
	em.name = "Embers"
	em.position = Vector2(0, -26)
	em.amount = 16
	em.lifetime = 1.8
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
	# 転移の石（火がともると光り、鍛冶場へ飛べる。中身は warp_zone.gd が自分で作る）
	var camp := Node2D.new()
	camp.name = "Warp"
	camp.z_index = -2
	camp.set_script(load("res://scripts/world/warp_zone.gd"))
	b.add_child(camp)
	save_scene(b, "res://scenes/props/bonfire.tscn")

	# 霧の門
	var fg := Area2D.new()
	fg.name = "FogGate"
	fg.collision_layer = 0
	fg.collision_mask = 2
	fg.set_script(load("res://scripts/world/fog_gate.gd"))
	col(fg, rect_shape(Vector2(56, 80)), Vector2(-16, -40))
	var fs := anim_sprite("fog_gate", "default")
	fs.offset = Vector2(0, -52)
	fs.z_index = 5
	fg.add_child(fs)
	fg.add_child(_art("Frame", "fog_frame", 104, 1))      # 石のアーチ。ボスを倒しても残る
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

	# 落とした経験値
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
	asp.texture = Art.tex("props/arrow")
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
	at.atlas = Art.tex("tiles/castle_tiles")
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
	ex.z_index = -4
	col(ex, rect_shape(Vector2(32, 48)), Vector2(0, -24))
	ex.add_child(_art("Sprite", "gate_exit", 120))
	var exg := _art("Glow", "gate_exit_glow", 120)
	exg.modulate = Color(1.0, 0.84, 0.52, 0.85)
	exg.visible = false
	ex.add_child(exg)
	light(ex, Vector2(0, -44), Color(1.0, 0.88, 0.6), 0.9, 1.5, false)
	ex.get_node("Light").visible = false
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
	s.offset = Vector2(0, -39)       # 1コマ 128×96、足もとが上から88。96÷2−88＝−40 から 1ドット下げて、くつの底を地面の線に しずめる（浮いて見えないように）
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
		tr.texture = Art.tex("background/%s" % item[0])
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


## うすい足場。plat_look が "root" の間は、板のかわりに 土のかべから はえた根になる（森）
var plat_look := ""
func plat(x0: int, x1: int, y: int) -> void:
	if plat_look != "":
		thin_floor(x0, x1, y)
		if plat_look == "root":
			var n := x1 - x0 + 1
			var l := solid.has(Vector2i(x0 - 1, y))
			var w := solid.has(Vector2i(x1 + 1, y)) or solid.has(Vector2i(x1 + 2, y))
			var s := sprite(props_group, "root_lid%d" % n if n > 3 else "root_step%d" % n, Vector2((x0 + x1 + 1) * T / 2.0, y * T + 11), 0, "Root")
			s.flip_h = w and not l
		return
	for x in range(x0, x1 + 1):
		plat_cells[Vector2i(x, y)] = true
		var t := 5
		if x == x0: t = 4
		elif x == x1: t = 6
		ground_layer.set_cell(Vector2i(x, y), 0, Vector2i(t, 0))


## 絵のない うすい足場（下からは通りぬけ、↓ で降りられる）。上に枝や橋げたの絵を重ねる
func thin_floor(x0: int, x1: int, y: int) -> void:
	for x in range(x0, x1 + 1):
		plat_cells[Vector2i(x, y)] = true
	var b := StaticBody2D.new()
	b.name = "ThinFloor"
	b.position = Vector2((x0 + x1 + 1) * T / 2.0, y * T)
	b.collision_layer = 8
	b.collision_mask = 0
	col(b, rect_shape(Vector2((x1 - x0 + 1) * T, 6)), Vector2(0, 3)).one_way_collision = true
	props_group.add_child(b, true)


## 乗れる枝のある木（幹と枝で1枚の絵）。k → 枝 [幹から足場の左はし, 右はし, 地面からの高さ]（マス）。形は tools/art3d/more3.py の BT と同じにする
## 枝は長くしない：足場は5マスまで。遠くへは、木を足して つなぐ
const BOUGH_TREES := {1: [[-5.5, -1.5, 3], [1.5, 6.5, 5]], 2: [[-6.5, -1.5, 6], [1.5, 6.5, 8]], 3: [[-6.5, -1.5, 8], [1.5, 6.5, 10]], 4: [[-6.5, -1.5, 8], [1.5, 6.5, 9]], 5: [[-6.5, -0.5, 9]]}
func climb_tree(k: int, x: float) -> void:
	var fl := fy(x)
	for b in BOUGH_TREES[k]:
		thin_floor(int(x + b[0]), int(x + b[1]) - 1, fl - b[2])
	var h: int = Art.tex("props/bough_tree%d" % k).get_height()
	sprite(props_group, "bough_tree%d" % k, Vector2(x * T, fl * T + 4 - h / 2.0), -2, "BoughTree")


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
	sp.texture = Art.tex("props/%s" % tex)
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
	crs.texture = Art.tex("props/crystal")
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
	ls.texture = Art.tex("props/light_blade")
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
	nz.texture = Art.tex("props/nozzle")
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
	ms.texture = Art.tex("props/platform")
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
	fsp.texture = Art.tex("props/falling_floor")
	fsp.offset = Vector2(0, 6)
	ff.add_child(fsp)
	var sen := Area2D.new()
	sen.name = "Sensor"
	sen.collision_layer = 0
	sen.collision_mask = 2
	ff.add_child(sen)
	col(sen, rect_shape(Vector2(30, 6)), Vector2(0, -3))
	save_scene(ff, "res://scenes/props/falling_floor.tscn")

	# 宝物（回復びん・経験値のかたまり）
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
			ps.texture = Art.tex("props/flask_item")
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
	sgs.texture = Art.tex("props/gate")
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
	pas.texture = Art.tex("props/gate_back")
	pas.offset = Vector2(0, -36)
	pa.add_child(pas)
	pa.add_child(_art("Glow", "gate_back_glow", 73))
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
	cfs.texture = Art.tex("props/cracked_floor")
	cfs.centered = false
	cf.add_child(cfs)
	var cfa := Area2D.new()
	cfa.name = "Sensor"
	cfa.collision_layer = 0
	cfa.collision_mask = 2
	cf.add_child(cfa)
	col(cfa, rect_shape(Vector2(44, 22)), Vector2(24, -11))
	save_scene(cf, "res://scenes/props/cracked_floor.tscn")

	# 氷の壁（魔法「炎の剣」でとける）
	var iw := StaticBody2D.new()
	iw.name = "IceWall"
	iw.collision_layer = 5
	iw.collision_mask = 0
	iw.set_script(load("res://scripts/world/ice_wall.gd"))
	col(iw, rect_shape(Vector2(16, 48)), Vector2(0, -24))
	var iws := Sprite2D.new()
	iws.name = "Sprite"
	iws.texture = Art.tex("props/ice_wall")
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
	css.texture = Art.tex("props/crystal")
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
	wgs.texture = Art.tex("props/gate")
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
	ss.texture = Art.tex("props/skill_stone")
	ss.offset = Vector2(0, -18)
	st.add_child(ss)
	light(st, Vector2(0, -18), Color(0.45, 0.9, 1.0), 0.9, 1.0, false)
	save_scene(st, "res://scenes/props/skill_stone.tscn")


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
var sign_list := []         # 説明の文 [x, y, 文]。end_level で看板にする
var stand_extra := {}       # 道の確認用：動く床など、立てる場所
var air_walls := {}         # 道の確認用：絵だけの建物に置いた、見えない かべのマス
var road := []              # 人の歩く道の絵をしく範囲 [[左の列, 右の列], …]（地面の高さは floor_y）


func begin_level(node_name: String, stage: String, theme: String, title: String, subtitle: String, music: String, darkness: Color, slippery := false) -> void:
	rng.seed = hash(stage)
	solid.clear()
	floor_y.clear()
	stand_extra.clear()
	air_walls.clear()
	road.clear()
	sign_list.clear()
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
		px.repeat_times = 3
		px.follow_viewport = true
		var sp := Sprite2D.new()
		sp.name = "Sprite"
		sp.texture = Art.tex("background/%s_%s" % [theme, b[1]])
		sp.centered = false
		px.repeat_size = Vector2(sp.texture.get_width(), 0)
		if theme in REAL_THEMES:       # 空は、部屋の暗さの影響をうけない
			var um := CanvasItemMaterial.new()
			um.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
			sp.material = um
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
	if theme in REAL_THEMES:
		ground_layer.material = real_mat(0)
		back_layer.material = real_mat(1)


## 地形を決めおわったら呼ぶ。石のつながりを自動で選び、飾りなどの入れ物を用意する
var _late_columns := []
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
	for c in _late_columns:
		column(c[0], c[1], c[2])
	_late_columns.clear()


func end_level(file: String, start_x: int, start_y := -1) -> void:
	if OS.has_environment("LOW_CHECK"):      # 調べる用：天井が低い（あき2マスだけ）の立てる場所を数える
		var low := 0
		var first := Vector2i.ZERO
		for c in solid:
			var up1: Vector2i = c + Vector2i(0, -1)
			if not solid.has(up1) and not solid.has(c + Vector2i(0, -2)) and solid.has(c + Vector2i(0, -3)):
				low += 1
				if first == Vector2i.ZERO:
					first = up1
		print("LOW ", file, " ", low, " first=", first)
	if OS.has_environment("DUMP_ALL"):       # 調べる用：どのステージでも /tmp/maps に文字の地図を書く
		dump_map(file, ground_layer.get_used_rect().end.x)
	check_items(file, Vector2i(start_x, (fy(start_x) if start_y < 0 else floor_at(start_x, start_y)) - 1))
	check_gate_tops(file)
	if points_group.has_node("FogGate"):
		check_key(file, Vector2i(start_x, (fy(start_x) if start_y < 0 else floor_at(start_x, start_y)) - 1))
	place_signs(file)
	calm_bonfires(file)
	if level_theme in NATURE or (level_theme in STONE_THEMES and file.begins_with("stage") or file.begins_with("w")):
		natural_slopes(file)
	ground3d(file)
	var player := put(level_root, "player", start_x, fy(start_x) if start_y < 0 else floor_at(start_x, start_y), "Player")
	player.z_index = 2
	var hud := inst("res://scenes/ui/hud.tscn")
	hud.name = "Hud"
	level_root.add_child(hud)
	save_scene(level_root, "res://scenes/levels/%s.tscn" % file)


## 立体（Blender）で作って写した地面（tools/art3d/ground3.py → assets/ground3d）があれば、タイルの絵のかわりに ならべる。当たりは そのまま。
## b＝歩く線より上（奥の草地）、g＝線より下（土の断面）、f＝手前の草。飾りは、道の奥に立って見えるように 少し上へ ずらす
const LIFT := {"big_tree": 10, "big_tree2": 10, "rubble": 4, "skulls": 4, "dead_tree": 5, "gravestone": 5, "cross": 5, "road_fence": 5, "road_lantern": 5, "road_sign": 5, "candle": 4, "rockslide": 4}
# 地面の絵の中に いっしょに描いてある飾り（tools/art3d/nature3.py の BAKE と同じ）。灯ろうは あかりだけ残す
const BAKED := ["gravestone", "cross", "dead_tree", "big_tree", "big_tree2", "road_fence", "road_lantern", "road_sign", "rockslide", "rubble"]
func ground3d(file: String) -> void:
	var dir := "res://assets/ground3d/%s_" % file
	if not FileAccess.file_exists(dir + "0.json") or OS.has_environment("FLAT"):
		return
	var box := group("Ground3D")
	var i := 0
	while FileAccess.file_exists(dir + "%d.json" % i):
		var at: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "%d.json" % i))
		for k in [["b", -16], ["g", 0], ["f", 3]]:
			if at.has(k[0]):
				var s := Sprite2D.new()
				s.name = "%s%d" % [k[0], i]
				s.centered = false
				s.texture = load(dir + "%s%d.tres" % [k[0], i])
				s.position = Vector2(at[k[0]][0], at[k[0]][1])
				s.z_index = k[1]
				box.add_child(s)
		var deep := Polygon2D.new()          # 絵より下は まっ暗な土
		deep.name = "deep%d" % i
		var x: float = i * 512.0
		deep.polygon = PackedVector2Array([Vector2(x, at.end - 1), Vector2(x + 512, at.end - 1), Vector2(x + 512, at.end + 900), Vector2(x, at.end + 900)])
		deep.color = Color8(9, 7, 10)
		box.add_child(deep)
		i += 1
	level_root.move_child(box, ground_layer.get_index())
	ground_layer.visible = false
	back_layer.visible = false
	var natural: Array = level_root.get_node("NaturalGround").get_children() if level_root.has_node("NaturalGround") else []      # 開発室は 床がタイルのまま（平ら）
	for n in natural:
		if not n is CollisionPolygon2D and not n.name.begins_with("Road"):
			n.free()
		elif n.name.begins_with("Road"):
			n.visible = false              # 道の範囲（ground3.py が読む）
	for n in props_group.get_children():
		var t: String = n.texture.resource_path.get_file().get_basename() if n is Sprite2D else n.scene_file_path.get_file().get_basename()
		n.position.y -= LIFT.get(t, 0)
		if t in BAKED and not ceiling_over(n.position):
			var lights := n.get_children()
			if points_group.get_children().any(func(q): return q.get("bonfire_id") != null and n.position.x > q.position.x - 40.0 and n.position.x < q.position.x + 172.0):
				lights = []                 # かがり火の野営の場所は あけてある（nature3.py の layout と同じ）
			for l in lights:
				n.remove_child(l)
				l.owner = null
				l.position += n.position
				box.add_child(l, true)
			props_group.remove_child(n)
			n.free()
	for n in points_group.get_children():
		if n.name.begins_with("Sign") and n.has_node("Sprite"):
			n.get_node("Sprite").position.y -= 5


## 上に岩がある所（地下）か
func ceiling_over(p: Vector2) -> bool:
	var c := Vector2i(floori(p.x / T), floori(p.y / T))
	for k in range(4, 40):
		if solid.has(c - Vector2i(0, k)):
			return true
	return false


## 宝物・宝箱・石碑・敵が、石の中にうまっていないか。宝へ歩いて行けるか（だめなら ITEM NG と出る）
func check_items(file: String, start: Vector2i) -> void:
	var goals := {}
	for g in [points_group, enemies_group]:
		for n in g.get_children():
			if not n is Node2D or not (g == enemies_group or String(n.name).begins_with("Pickup") or String(n.name).begins_with("Chest") or String(n.name).begins_with("SkillStone")):
				continue
			var c := Vector2i(floori(n.position.x / T), floori((n.position.y - 2.0) / T))
			if solid.has(c) or (g == points_group and solid.has(c + Vector2i(0, -1))):
				print("ITEM NG ", file, " 石の中 ", n.name, " ", c)
			elif g == points_group:
				goals["%s %s" % [n.name, c]] = c
	if OS.has_environment("ITEM_ROUTE"):
		check_route(start, goals, 6, 11)


## 土や岩のステージ。段差は坂になり、かべは ごつごつした崖になる
const NATURE := ["forest", "beach", "coral", "abyss", "swamp", "roots", "canopy", "hollow", "mush", "crown"]


## 坂の高さ（0〜1）。u＝ふもとから上までの割合。ふもとと上がゆるく、まん中が少し急
func slope_curve(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * 0.45 + u * u * (3.0 - 2.0 * u) * 0.55


## 自然の地面。平らな床1つごとに「高さの線」を決めて、タイルの上に土を盛る。
##  ・3マスまでの段差は坂になる　・長い道は ゆるく上がったり下がったりする
##  ・かべと天井には、ごつごつした岩をはる（絵だけ。当たりはタイルのまま）
## とげ・とびら・かがり火などのまわりと、ボスの広場は平らなまま。飾りと敵は、地面の高さに合わせて上げる
## 石の建物（STONE_THEMES）では、土のかわりに、かたむいた石だたみ・石の階段・くずれた石積みになる
## 森に あとから足した道（足す前の列, 足した列数）。tools/art3d/ground3.py の ADDS と そろえる
const FOREST_ADD := [[64, 64], [308, 96], [576, 96], [704, 96]]
## いまの列 → 足す前の列。足した道の中なら −1
func forest_old(x: int) -> int:
	var all := 0
	for a in FOREST_ADD:
		if x < a[0] + all:
			break
		if x < a[0] + all + a[1]:
			return -1
		all += a[1]
	return x - all
const BUMP := 13.0        # 起伏の高さ（ドット）
const STONE_BUMP := 7.0   # 石の床の、しずんだり もち上がったりする高さ
func natural_slopes(file: String) -> void:
	var body := StaticBody2D.new()
	body.name = "NaturalGround"
	body.collision_layer = 1
	body.collision_mask = 0
	level_root.add_child(body)
	level_root.move_child(body, ground_layer.get_index() + 1)
	var all_stone := not level_theme in NATURE
	var flat := {}                     # 平らにしておくマス
	for c in plat_cells.keys() + stand_extra.keys():
		for k in 3:
			flat[c + Vector2i(0, k)] = true
	for g in [hazards_group, points_group, props_group]:
		for n in g.get_children():
			if n is Node2D and (g != props_group or n is CollisionObject2D) and not (String(n.name).begins_with("Pickup") or String(n.name).begins_with("Sign") or String(n.name).begins_with("LedgeTip") or String(n.name) == "ThornWall"):      # いばらは 坂の上に そのまま生える
				var at := Vector2i(floori(n.position.x / T), floori((n.position.y - 2.0) / T))
				var wide: int = 1 if String(n.name).begins_with("Cleat") or String(n.name).begins_with("SideWay") else 2
				for x in range(-wide, wide + 1):
					for y in range(-1, 3):
						flat[at + Vector2i(x, y)] = true
			if String(n.name).begins_with("FogGate"):         # ボスの広場
				var gx := int(n.position.x / T)
				for x in range(gx - 3, gx + 53):
					for y in range(-4, 5):
						flat[Vector2i(x, int(n.position.y / T) + y)] = true
	add_cliffs(body, 5 if all_stone else 4)
	var keys := solid.keys()
	keys.sort_custom(func(a, b): return a.y < b.y or a.y == b.y and a.x < b.x)
	var runs := []                     # [左の列, 右の列, 行]
	for c in keys:
		if not surface(c.x, c.y):
			continue
		if not runs.is_empty() and runs[-1][2] == c.y and runs[-1][1] == c.x - 1:
			runs[-1][1] = c.x
		else:
			runs.append([c.x, c.x, c.y])
	var slopes := 0
	var waves: Array = []              # 森のうねりの種（左の列, 右の列, 行, 種, ずれ）。列は FOREST_ADD で足す前のもの
	if file == "stage1_forest":
		waves = JSON.parse_string(FileAccess.get_file_as_string("res://tools/forest_wave.json"))
		for w in waves:
			if w[0] < 98 or w[0] >= 160:
				rng.randf()                 # 乱数の進み方も 前と同じに
	for r in runs:
		var x0: int = r[0]
		var x1: int = r[1]
		var y: int = r[2]
		if x1 - x0 < 2:
			continue
		var stone: bool = all_stone or file == "stage2_castle" and (x0 < KEEP_IN or x0 >= KEEP_OUT)
		var free := func(x: int, up: int) -> bool: return room_above(x, y, up + 3) and not flat.has(Vector2i(x, y)) and not flat.has(Vector2i(x, y - 1))
		var ramp := [0, 0]             # 左と右の坂の長さ（マス）
		var rise := [0, 0]
		for side in 2:
			var d: int = -1 if side == 0 else 1
			var e: int = x0 if side == 0 else x1
			var n := 0
			while n < 4 and solid.has(Vector2i(e + d, y - n - 1)):
				n += 1
			if n == 0 or n > 3 or not surface(e + d * 2, y - n) or not room_above(e + d, y - n, 3):
				continue
			var run := 0
			while run < n * 3 + 1 and run <= x1 - x0 and free.call(e - d * run, n):
				run += 1
			run = mini(run - 1, n * 2 if stone else n * 3)
			var least: int = n + 1 if stone else n * 2          # 石の階段は まっすぐなので、少し急でも のぼれる
			if run >= least and run + ramp[0] < x1 - x0 + (1 if stone else 0):
				ramp[side] = run
				rise[side] = n
				slopes += 1
		# 起伏をつけてよい度合い（0〜1）。がけのふち・坂・平らにする所に近いほど 0
		var a: int = x0 + ramp[0]
		var b: int = x1 + 1 - ramp[1]
		var stops := []
		if ramp[0] > 0 or not solid.has(Vector2i(x0 - 1, y - 1)):
			stops.append(a)
		if ramp[1] > 0 or not solid.has(Vector2i(x1 + 1, y - 1)):
			stops.append(b)
		for x in range(x0, x1 + 1):
			if not free.call(x, 1):
				stops.append(x)
				stops.append(x + 1)
		var line := PackedVector2Array()
		var seed_x := 0.0
		var back := 0.0
		if file == "stage1_forest":          # 道を足しても、前からある所の うねりは変えない（写してある地面の絵を そのまま使う）
			seed_x = x0 * 7.3
			for w in waves:
				for q in range(x0, x1 + 1):
					var was := forest_old(q)
					if was >= w[0] and was <= w[1] and y == int(w[2]):
						seed_x = w[3]
						back = q - was + w[4]
						break
				if back > 0.0 or seed_x == w[3]:
					break
		else:
			seed_x = x0 * 7.3 if file == "stage2_castle" else rng.randf() * 100.0
		for i in (x1 + 1 - x0) * 2 + 1:
			var x := x0 + i / 2.0
			var h := 0.0
			if x < a:
				h = rise[0] * T * ((a - x) / ramp[0] if stone else slope_curve((a - x) / ramp[0]))
			elif x > b:
				h = rise[1] * T * ((x - b) / ramp[1] if stone else slope_curve((x - b) / ramp[1]))
			else:
				var near := 99.0
				for q in stops:
					near = minf(near, absf(x - q))
				var wave: float = 0.5 + 0.3 * sin(x * 0.47 + seed_x) + 0.2 * sin(x * 1.13 + seed_x * 2.0)
				h = ((STONE_BUMP if stone else BUMP) * wave + 1.4 * sin(x * 2.9 + seed_x)) * smoothstep(0.0, 4.5, near)
				if stone and not all_stone:
					h = 0.0                    # 城の床は 平ら
				elif level_theme == "forest":          # 人が歩いて ならした道：細かい でこぼこは無く、ゆるく長く うねるだけ
					h = 5.0 * (0.5 + 0.5 * sin((x - back) * 0.17 + seed_x)) * smoothstep(0.0, 11.0, near)
			line.append(Vector2(x * T, y * T - maxf(0.0, h)))
		if level_theme == "forest":          # うすすぎる盛り上がりは まっ平らに（当たりのつぎ目に 足が引っかかるため）
			var from := 0
			var top := 0.0
			for i in line.size():
				var up := y * T - line[i].y
				top = maxf(top, up)
				if up < 0.3 or i == line.size() - 1:
					if top < 1.5:
						for k in range(from, i + 1):
							line[k].y = y * T
					from = i
					top = 0.0
		add_ground(body, line, y * T, rise, not stone)
		add_road(body, line, y)
		if stone:
			add_slabs(body, line, y * T, a * T, b * T)
		lift_things(line, y * T)
		fit_pool(line, y * T)
	print("SLOPES ", file, " ", slopes)


func surface(x: int, y: int) -> bool:
	return solid.has(Vector2i(x, y)) and not solid.has(Vector2i(x, y - 1))


func room_above(x: int, y: int, h: int) -> bool:
	for k in range(1, h + 1):
		if solid.has(Vector2i(x, y - k)):
			return false
	return true


func nature_art(body: Node2D, node_name: String, pts: PackedVector2Array, uv: PackedVector2Array, quads: Array, mode: int) -> void:
	var art := Polygon2D.new()
	art.name = node_name
	art.polygon = pts
	art.uv = uv
	art.polygons = quads
	art.texture = Art.tex("tiles/real/%s_wall" % level_theme)      # UV の大きさ（512）を決めるためだけの絵
	art.material = real_mat(mode)
	body.add_child(art, true)


## 高さの線 line（床の左から右）から、当たりと絵を作る。low＝もとの床の高さ
func add_ground(body: Node2D, line: PackedVector2Array, low: float, rise: Array, draw := true) -> void:
	var i := 0
	while i < line.size() - 1:
		if line[i].y >= low - 0.3 and line[i + 1].y >= low - 0.3:
			i += 1
			continue
		var part := PackedVector2Array([line[i]])
		while i < line.size() - 1 and part.size() < 40 and (line[i].y < low - 0.3 or line[i + 1].y < low - 0.3):
			i += 1
			part.append(line[i])
		var hit := CollisionPolygon2D.new()
		hit.name = "Shape"
		hit.polygon = part + PackedVector2Array([part[-1] + Vector2(6.0, 4.0), Vector2(part[-1].x + 6.0, low + 5.0), Vector2(part[0].x - 6.0, low + 5.0), part[0] + Vector2(-6.0, 4.0)])      # はしは ななめに うめて、つまずかないように
		body.add_child(hit, true)
		if not draw:
			continue
		if rise[0] > 0 and part[0] == line[0]:           # 坂の上のタイルの かどを かくす
			part.insert(0, part[0] - Vector2(14.0, 0.0))
		if rise[1] > 0 and part[-1] == line[-1]:
			part.append(part[-1] + Vector2(14.0, 0.0))
		var pts := PackedVector2Array()
		var uv := PackedVector2Array()
		var quads := []
		for k in part.size():
			var bottom := low + 16.0
			pts.append(part[k])
			pts.append(Vector2(part[k].x, bottom))
			uv.append(Vector2(part[k].x, 0.0))
			uv.append(Vector2(part[k].x, bottom - part[k].y))
			if k > 0:
				quads.append(PackedInt32Array([k * 2 - 2, k * 2, k * 2 + 1, k * 2 - 1]))
		nature_art(body, "Soil", pts, uv, quads, 3)


## 人の歩く道：踏みかためた土と小石の帯を、高さの線にそってしく。急な坂には 丸太の段を入れる
func add_road(body: Node2D, line: PackedVector2Array, row: int) -> void:
	var on := func(p: Vector2) -> bool:
		var x := int(p.x / T)
		if floor_y.get(x, -1) != row and floor_y.get(x - 1, -1) != row:
			return false
		for r in road:
			if p.x >= r[0] * T and p.x <= (r[1] + 1) * T:
				return true
		return false
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	var quads := []
	for k in line.size() - 1:
		if not on.call(line[k]) or not on.call(line[k + 1]):
			continue
		var n := pts.size()
		pts.append_array([line[k] + Vector2(0, -5), line[k + 1] + Vector2(0.5, -5), line[k + 1] + Vector2(0.5, 11), line[k] + Vector2(0, 11)])
		uv.append_array([Vector2(line[k].x, 0), Vector2(line[k + 1].x + 0.5, 0), Vector2(line[k + 1].x + 0.5, 16), Vector2(line[k].x, 16)])
		quads.append(PackedInt32Array([n, n + 1, n + 2, n + 3]))
	if quads.is_empty():
		return
	var art := Polygon2D.new()
	art.name = "Road"
	art.polygon = pts
	art.uv = uv
	art.polygons = quads
	art.texture = Art.tex("props/road")
	art.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	body.add_child(art, true)
	var last := -99.0
	for k in line.size() - 1:
		if absf(line[k + 1].y - line[k].y) > 2.2 and line[k].x - last >= 16.0 and on.call(line[k]):
			last = line[k].x
			var s := sprite(body, "road_log", line[k] + Vector2(0, 1), 0, "RoadLog")
			s.scale = Vector2(0.8, 0.8)


## 見えない かべ（絵だけの建物に使う）。マスの左・上・右・下
func hidden_wall(x0: int, y0: int, x1: int, y1: int) -> void:
	var b := StaticBody2D.new()
	b.name = "HiddenWall"
	b.collision_layer = 1
	b.collision_mask = 0
	b.position = Vector2((x0 + x1 + 1) * T / 2.0, (y0 + y1 + 1) * T / 2.0)
	col(b, rect_shape(Vector2((x1 - x0 + 1) * T, (y1 - y0 + 1) * T)))
	level_root.add_child(b, true)
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			air_walls[Vector2i(x, y)] = true


## 地面に立つ絵（絵の下の線が 地面）。dy は下へずらすドット
func stand(tex: String, x: float, z: int, dy := 1.0, fl := -1) -> Sprite2D:
	var t: Texture2D = Art.tex("props/" + tex)
	return sprite(props_group, tex, Vector2(x * T, (fy(x) if fl < 0 else fl) * T + dy - t.get_height() / 2.0), z, tex.to_pascal_case())


## 道の灯ろう（目印の明かり）
func road_lanterns(xs: Array) -> void:
	for x in xs:
		var s := stand("road_lantern", x, -5)
		light(s, Vector2(0, -8), Color(1.0, 0.72, 0.42), 0.8, 1.0)


## 石の床の絵。a から b（ドット）は、1枚ずつ少しかたむいた石だたみ。その外がわは坂なので、石の階段
func add_slabs(body: Node2D, line: PackedVector2Array, low: float, a: float, b: float) -> void:
	var x := line[0].x
	var end := line[-1].x
	var at := func(px: float) -> float:
		var k := clampi(int((px - line[0].x) / 8.0), 0, line.size() - 2)
		return lerpf(line[k].y, line[k + 1].y, clampf((px - line[k].x) / 8.0, 0.0, 1.0))
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	var quads := []
	while x < end:
		var stair: bool = x < a or x >= b
		var to: float = x + (8.0 if stair else rng.randi_range(18, 34))
		if x < a:
			to = minf(to, a)
		elif x < b:
			to = minf(to, b)
		to = minf(to, end)
		var y0: float = at.call(x + (to - x) * 0.25)
		var y1: float = at.call(x + (to - x) * 0.75)
		if minf(y0, y1) < low - 0.6:
			if stair:
				y0 = minf(low, at.call((x + to) / 2.0) + rng.randf_range(-0.6, 0.6))
				y1 = y0
			else:
				var lean := rng.randf_range(-1.6, 1.6)
				y0 = minf(low, y0 + lean)
				y1 = minf(low, y1 - lean)
			var x0 := x - (12.0 if x == line[0].x and a > x else 0.0)       # 階段の上のタイルの かどを かくす
			var x1 := to + (12.0 if to == end and b < to else 0.0)
			for q in [[x0, x1 - 1.0, y0, y1], [x1 - 1.0, x1, maxf(y0, y1) + 2.0, maxf(y0, y1) + 2.0]]:       # 石と、となりの石とのみぞ
				var n := pts.size()
				var bottom := low + 16.0
				pts.append_array([Vector2(q[0], q[2]), Vector2(q[1], q[3]), Vector2(q[1], bottom), Vector2(q[0], bottom)])
				uv.append_array([Vector2(q[0], 0.0), Vector2(q[1], 0.0), Vector2(q[1], bottom - q[3]), Vector2(q[0], bottom - q[2])])
				quads.append(PackedInt32Array([n, n + 1, n + 2, n + 3]))
		x = to
		if quads.size() > 40 or (x >= end and not quads.is_empty()):
			nature_art(body, "Slabs", pts, uv, quads, 3)
			pts = PackedVector2Array()
			uv = PackedVector2Array()
			quads = []


## かべと天井に、ごつごつした岩（mode 4）か、くずれた石積み（mode 5）の帯をはる。UV.x＝外がわ 9 ドットから中への深さ、UV.y＝ふちにそった位置（天井は 8192 を足す）
func add_cliffs(body: Node2D, mode: int) -> void:
	const OUT := 9.0
	const DEEP := 27.0
	var seen := {}
	var keys := solid.keys()
	keys.sort()
	for c in keys:
		for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
			var along := Vector2i(1, 0) if d.y != 0 else Vector2i(0, 1)
			if solid.has(c + d) or seen.has([c, d]) or c.x <= 0 or c.y <= 0:
				continue
			var n := 0
			while n < 20 and solid.has(c + along * n) and not solid.has(c + along * n + d):
				seen[[c + along * n, d]] = true
				n += 1
			var p := Vector2(c * T) + Vector2(T if d.x > 0 else 0, T if d.y > 0 else 0)
			var q := p + Vector2(along * n * T)
			if d.y == 0:
				if surface(c.x, c.y):
					p.y += 6.0                 # 草の下から
				if solid.has(c + along * n + d):
					q.y += 3.0                 # 足もとの岩は 草の上にのる
				elif not solid.has(c + along * n):
					q.y -= 2.0
			var o := Vector2(d) * OUT
			var i := -Vector2(d) * DEEP
			var off := 8192.0 if d.y != 0 else 0.0
			var t0: float = (p.x if d.y != 0 else p.y) + off
			var t1: float = (q.x if d.y != 0 else q.y) + off
			nature_art(body, "Cliff", PackedVector2Array([p + o, q + o, q + i, p + i]),
				PackedVector2Array([Vector2(0, t0), Vector2(0, t1), Vector2(OUT + DEEP, t1), Vector2(OUT + DEEP, t0)]), [PackedInt32Array([0, 1, 2, 3])], mode)


## 盛り土の上にある飾り・敵・宝物を、地面の高さまで上げる
func lift_things(line: PackedVector2Array, low: float) -> void:
	for g in [props_group, enemies_group, points_group]:
		for n in g.get_children():
			if not n is Node2D or n.position.x <= line[0].x or n.position.x >= line[-1].x:
				continue
			var feet: float = n.position.y
			if n is Sprite2D and n.texture != null and n.centered:
				feet += n.texture.get_height() * n.scale.y / 2.0
			if absf(feet - low) < 9.0 or (n.name.begins_with("Pickup") and absf(feet - low) < 20.0):
				var k := int((n.position.x - line[0].x) / 8.0)
				var h: float = low - lerpf(line[k].y, line[k + 1].y, fposmod(n.position.x - line[0].x, 8.0) / 8.0)
				n.position.y -= h - (2.0 if h > 1.0 and n is Sprite2D else 0.0)


## かがり火のそばは安全な場所にする：10マスより近い敵は外へずらし（ずらせなければ消す）、
## その先の敵も、かがり火に立っている主人公には気づかない距離（sight_range）にする
func calm_bonfires(file: String) -> void:
	for b in points_group.get_children():
		if b.get("bonfire_id") == null or b.get("hidden_until_boss"):
			continue
		var at: Vector2 = b.position
		for e in enemies_group.get_children():
			if e.get("sight_range") == null or e.is_in_group("boss") or absf(e.position.y - at.y) > maxf(e.sight_height, 56.0) + 40.0:
				continue
			var dir := 1 if e.position.x >= at.x else -1
			var x := int(e.position.x / T)
			var row := roundi(e.position.y / T)
			if absf(e.position.x - at.x) < 10 * T:
				var ok := false
				for i in 14:
					x += dir
					var ground: bool = solid.has(Vector2i(x, row)) or e.flying
					if not ground or solid.has(Vector2i(x, row - 1)) or solid.has(Vector2i(x, row - 2)):
						break
					if absf(x * T + 8.0 - at.x) >= 10 * T:
						ok = true
						break
				print("CALM ", file, " ", b.bonfire_id, " ", e.name, " ", "ずらす" if ok else "消す")
				if not ok:
					enemies_group.remove_child(e)
					e.free()
					continue
				e.position.x = x * T + 8.0
			var see: float = (absf(e.position.x - at.x) - 64.0) / (1.3 if e.elite else 1.0)
			if see < e.sight_range:
				e.sight_range = see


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


## カラスの止まり木。x＝幹の列、fl＝地面の行。枝は左へ のびて、上に乗れる（枝の高さは 地面から6マス）
func perch_tree(x: float, fl: int) -> void:
	sprite(props_group, "perch_tree", Vector2(x * T - 26, fl * T - 74), -6, "PerchTree")
	var b := StaticBody2D.new()
	b.name = "Perch"
	b.position = Vector2(x * T - 26 - 36, fl * T - 74 - 78 + 60)
	b.collision_layer = 1
	b.collision_mask = 0
	col(b, rect_shape(Vector2(44, 6)), Vector2(0, 3)).one_way_collision = true
	props_group.add_child(b, true)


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


## 説明の文。ふつうのステージでは、その場所の床に立てる看板になる（place_signs）。開発者の部屋だけ 空中の文字
func hint(x: float, y: float, text: String) -> void:
	if level_stage != "dev":
		sign_list.append([x, y, text])
		return
	var l := Label.new()
	l.name = "Hint"
	l.text = text
	l.position = Vector2(x * T, y * T)
	l.add_theme_color_override("font_color", Color(0.85, 0.85, 0.95))
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.05))
	l.add_theme_constant_override("outline_size", 4)
	l.z_index = 7                       # くさりや柱より手前に出す
	hints_group.add_child(l, true)


## 覚えておいた説明の文を、近くの平らな床の看板にする。扉・かがり火・とげ・水や溶岩の中・大きな飾りは さける
func place_signs(file: String) -> void:
	var look := "wood"
	if level_theme in ["dungeon", "forge"]:
		look = "iron"
	elif level_theme in ["cathedral", "tomb", "town", "temple", "seathrone"]:
		look = "stone"
	var used := []
	for h in sign_list:
		var best := Vector2i.ZERO
		var cost := 99.0
		for off in range(-15, 16):
			var x := int(h[0]) + 2 + off
			var y := int(h[1])
			if solid.has(Vector2i(x, y)):
				continue
			while y < int(h[1]) + 16 and not solid.has(Vector2i(x, y)) and not plat_cells.has(Vector2i(x, y)):
				y += 1
			var bad := absf(off) + (0.0 if solid.has(Vector2i(x, y)) else 3.0) + maxf(0.0, y - h[1] - 8.0)
			for k in [-1, 0, 1]:
				if not (solid.has(Vector2i(x + k, y)) or plat_cells.has(Vector2i(x + k, y))) or solid.has(Vector2i(x + k, y - 1)) or solid.has(Vector2i(x + k, y - 2)):
					bad += 50.0
			for u in used:
				if absf(u.x - x) < 5 and absi(u.y - y) < 4:
					bad += 50.0
			var at := Vector2(x * T + 8.0, y * T)
			for g in [points_group, hazards_group, props_group]:
				for n in g.get_children():
					if not n is Node2D:
						continue
					var d: Vector2 = n.position - at
					var body: Node = n.get_node_or_null("Body")
					if body is ColorRect:            # 水・溶岩・毒の四角
						if n.name.begins_with("Water"):
							continue
						if at.x > n.position.x - 20.0 and at.x < n.position.x + body.size.x + 20.0 and at.y > n.position.y and at.y < n.position.y + body.size.y + 24.0:
							bad += 50.0
					elif g == props_group:
						if absf(d.x) < 20.0 and absf(d.y) < 34.0 and not (n is Sprite2D and n.name.begins_with("Deco")):
							bad += 4.0
					elif n.name.begins_with("Bonfire"):          # 右どなりに野営（鍛冶屋・荷物・雨よけ・魔導士）がある
						if d.x > -160.0 and d.x < 40.0 and absf(d.y) < 40.0:
							bad += 50.0
					elif absf(d.x) < (52.0 if g == points_group else 30.0) and absf(d.y) < 40.0:
						bad += 50.0
			if bad < cost:
				cost = bad
				best = Vector2i(x, y)
		if cost > 40.0:
			print("SIGN NG ", file, " ", h, " cost=", cost)
			continue
		used.append(best)
		var a := Area2D.new()
		a.name = "Sign"
		a.collision_layer = 0
		a.collision_mask = 2
		a.set_script(load("res://scripts/world/sign.gd"))
		a.position = Vector2(best.x * T + 8.0, best.y * T)
		a.set("text", h[2])
		a.set("look", look)
		a.set_meta("spot", Vector2(h[0], h[1]))      # もとの文の場所（テスト用）
		col(a, rect_shape(Vector2(40, 36)), Vector2(0, -18))
		var art := Sprite2D.new()
		art.name = "Sprite"
		art.texture = Art.tex("props/sign_%s" % look)
		art.position = Vector2(0, -art.texture.get_height() / 2.0 + 1.0)
		a.add_child(art)
		points_group.add_child(a, true)
	sign_list.clear()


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
	if kind == "lava" and level_theme in REAL_THEMES:
		var lm := ShaderMaterial.new()
		lm.shader = load("res://assets/shaders/lava.gdshader")
		lm.set_shader_parameter("size", size)
		body.material = lm
	if kind != "lava" and level_theme in REAL_THEMES:
		var wm := ShaderMaterial.new()
		wm.shader = load("res://assets/shaders/liquid.gdshader")
		wm.set_shader_parameter("size", size)
		if kind == "poison":
			wm.set_shader_parameter("shallow", Color(0.52, 0.66, 0.12, 0.82))
			wm.set_shader_parameter("deep", Color(0.24, 0.12, 0.34, 0.94))
			wm.set_shader_parameter("foam", Color(0.86, 1.0, 0.42, 0.9))
			wm.set_shader_parameter("bubbles", 1.0)
		elif kind == "water":
			wm.set_shader_parameter("deep", Color(0.10, 0.34, 0.44, 0.55))
		body.color = Color.WHITE
		body.material = wm
	a.add_child(body)
	var top_line := ColorRect.new()
	top_line.name = "Surface"
	top_line.size = Vector2(size.x, 2)
	top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_line.color = {"water": Color(0.6, 0.9, 0.95, 0.7), "lava": Color(1.0, 0.85, 0.4), "deep_water": Color(0.6, 0.9, 1.0, 0.8), "poison": Color(0.8, 1.0, 0.4, 0.8)}[kind]
	a.add_child(top_line)
	top_line.visible = not level_theme in REAL_THEMES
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
		c.set("look", "ice_floe")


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


## 宝物。kind は "flask"（回復びん＋1）か "souls"（経験値）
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



## 鍵のかかった扉（key_door.gd）。地形を作るときに key_wall、敵を置くときに key_foe、物を置くときに key_door を呼ぶ。
## 口は (x, fl-4)〜(x+1, fl-1)。上は天井の行 top まで岩でふさぐ。from_side＝主人公が来る側（-1＝左、1＝右）
var _key := {}
func key_wall(x: int, top: int, fl: int) -> void:
	fill(x, top, x + 1, fl - 5)
	_key = {"x": x, "fl": fl}


## 空が見える所：道をふさぐ高い崖と、その中を通るほら穴（half＝足もとの半分の幅）
func key_cliff(x: int, fl: int, half := 5) -> void:
	for y in range(0, fl - 4):
		var w := 1 + roundi((half - 1) * pow(float(y) / (fl - 5), 0.8)) + (1 if (y / 5) % 3 == 1 else 0)
		fill(x - w + (1 if (y / 7) % 2 == 0 else 0), y, x + 1 + w, y)
	_key = {"x": x, "fl": fl}


func key_foe(foe_scene: String, x: float, y: int, elite := false) -> void:
	var e: Node = drop(enemies_group, "enemies/" + foe_scene, [[x, y]])[0]
	e.set("elite", elite)
	key_on(e, foe_scene)


func key_on(e: Node, foe_scene: String) -> void:
	e.add_to_group("key_foe", true)
	_key["foe"] = foe_scene
	_key["at"] = e.position
	_key["node"] = e


func key_door(from_side: int) -> void:
	var d := put(points_group, "props/key_door", _key["x"] + 0.5, _key["fl"], "KeyDoor")
	d.set("holder", _key["foe"])
	d.set("from_side", from_side)
	var out_door := points_group.get_node_or_null("ExitDoor")
	if out_door != null:
		d.set("boss_id", out_door.get("boss_id"))


## 高さ3マスのとびら（水晶・レバー・近道・かくし部屋のかべ）の上に、通れるすき間が無いか。あれば GATE NG と出る
func check_gate_tops(file: String) -> void:
	for g in points_group.get_children() + hazards_group.get_children():
		var n := String(g.name)
		if not (n.begins_with("SwitchGate") or n.begins_with("ShortcutGate") or n.begins_with("Barrier") or n.begins_with("IceWall")):
			continue
		var c := Vector2i(floori(g.position.x / T), roundi(g.position.y / T) - 1)
		var h := 0
		while not solid.has(c + Vector2i(0, -h)) and h < 40:
			h += 1
		print("GATE %s %s %s %s 口の高さ=%d" % ["ok" if h <= 3 else "NG", file, n, c, h])


## 扉をとじたままでは、ジャンプ・壁のぼり・泳ぎ・ひびの床など何を使っても ボスの門へ行けないこと、鍵の敵へは行けることを調べる
func check_key(file: String, start: Vector2i) -> void:
	if _key.is_empty():
		print("KEY NG ", file, " 鍵の扉が無い")
		return
	(_key["node"] as Node).set("key_id", "key_" + file)
	points_group.get_node("KeyDoor").set("key_id", "key_" + file)
	var seen := {start: true}
	var queue := [start]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var t: Vector2i = c + d
			if t.x < 0 or t.y < 0 or t.y > level_bottom or t.x > start.x + 900 or seen.has(t) or solid.has(t) or air_walls.has(t):
				continue
			if (t.x == _key["x"] or t.x == _key["x"] + 1) and t.y < _key["fl"] and t.y >= _key["fl"] - 4:
				continue
			seen[t] = true
			queue.append(t)
	var at := func(p: Vector2) -> Vector2i: return Vector2i(floori(p.x / T), floori(p.y / T) - 1)
	var gate: Vector2i = at.call((points_group.get_node("FogGate") as Node2D).position)
	var foe: Vector2i = at.call(_key["at"])
	print("KEY %s %s 門=%s 敵=%s %s" % ["ok" if not seen.has(gate) and seen.has(foe) else "NG", file, "行けない" if not seen.has(gate) else "★行けてしまう", _key["foe"], "行ける" if seen.has(foe) else "★行けない"])
	check_route(start, {"key foe": foe, "key door": Vector2i(_key["x"], _key["fl"] - 1), "gate": gate}, 6, 11)
	_key = {}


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
## 待ちぶせ（ambush.gd）。(x0, y0)〜(x1, y1) のマスに主人公が入ると、かくれていた敵が出てくる。
## list は [[敵の名前, x], …]（床の上に置く）か [[敵の名前, x, y], …]（y から下の床に置く）
var _ambush_n := 0
func ambush(x0: int, y0: int, x1: int, y1: int, list: Array, text := "待ちぶせだ！") -> void:
	_ambush_n += 1
	var gname := "ambush_%s_%d" % [level_stage, _ambush_n]
	var a := Area2D.new()
	a.name = "Ambush"
	a.set_script(load("res://scripts/world/ambush.gd"))
	a.set("group_name", gname)
	a.set("text", text)
	a.position = Vector2((x0 + x1 + 1) * T / 2.0, (y0 + y1 + 1) * T / 2.0)
	col(a, rect_shape(Vector2((x1 - x0 + 1) * T, (y1 - y0 + 1) * T)))
	hazards_group.add_child(a, true)
	for e in list:
		var ty: int = fy(e[1]) if e.size() < 3 else floor_at(e[1], e[2])
		var n := put(enemies_group, "enemies/" + e[0], e[1], ty)
		n.add_to_group(gname, true)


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


## through＝光の刃が すりぬける（とじた扉ごしに 水晶を光らせる なぞとき用）。レバーで開く扉は、矢も魔法も通さない
func switch_gate(x: float, y: int, link: String, through := false) -> void:
	var g := put(hazards_group, "props/switch_gate", x, floor_at(x, y))
	g.set("link", level_stage + "_" + link)
	g.set("collision_layer", 8 if through else 1)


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


## 真っ暗な場所（scripts/world/dark_zone.gd）。マスの左・上・右・下（はしのマスもふくむ）。中の たいまつ・ろうそく・光るかざりは、片づける。
## stands は火台 [列, 部屋の中の行, はじめから燃えているか]。入口には燃えている物を、おくには燃えていない物を置く。
## 主人公に松明が無くても通れるように、本道の暗い場所には 穴やとげを入れない。
func dark_zone(x0: int, y0: int, x1: int, y1: int, fade: Vector4, stands: Array) -> void:
	var r := Rect2(x0 * T, y0 * T, (x1 - x0 + 1) * T, (y1 - y0 + 1) * T)
	for n in props_group.get_children():
		if n is Node2D and r.has_point(n.position + Vector2(0, -4)) and (n.name.begins_with("Torch") or n.name.begins_with("Candle") or n is PointLight2D):
			props_group.remove_child(n)
			n.free()
	var z := Node2D.new()
	z.name = "DarkZone"
	z.set_script(load("res://scripts/world/dark_zone.gd"))
	z.position = r.position
	z.set("size", r.size)
	z.set("fade", fade)
	level_root.add_child(z, true)
	for c in stands:
		var b := StaticBody2D.new()
		b.name = "FireStand"
		b.set_script(load("res://scripts/world/fire_stand.gd"))
		b.set("stand_id", "%s_stand_%d_%d" % [level_stage, c[0], c[1]])
		b.set("start_lit", c[2])
		col(b, rect_shape(Vector2(22, 30)), Vector2(0, -20))
		b.position = Vector2(c[0] * T + 8.0, floor_at(c[0], c[1]) * T)
		props_group.add_child(b, true)


func torches(cells: Array) -> void:
	for c in cells:
		put(props_group, "props/torch", c[0], c[1])


## くりぬき式のボス部屋（まわりが全部かべのステージ用）
func boss_room_carve(gx: int, fl: int) -> void:
	room(gx + 2, fl - 16, gx + 49, fl - 1)
	room(gx, fl - 5, gx + 1, fl - 1)
	for x in range(gx + 8, gx + 48, 9):
		if level_theme in STONE_THEMES:
			_late_columns.append([x, fl - 16, fl])
		elif not level_theme in REAL_THEMES:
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


# ---------------------------------------------------------------- リアルな景色の道具（ステージ担当）
const REAL_THEMES := ["castle", "dungeon", "cathedral", "forge", "tomb", "forest", "beach", "coral", "town", "temple", "abyss", "seathrone", "swamp", "roots", "canopy", "hollow", "mush", "crown"]          # リアルな石の絵（assets/tiles/real/）があるテーマ


func real_mat(mode: int) -> ShaderMaterial:
	var path := "res://resources/%s_terrain_%d.tres" % [level_theme, mode]
	if ResourceLoader.exists(path):
		return load(path)
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/terrain.gdshader")
	m.set_shader_parameter("mode", mode)
	for k in ["wall", "rock", "cap"]:
		m.set_shader_parameter(k + "_tex", Art.tex("tiles/real/%s_%s" % [level_theme, k]))
	if Art.path("tiles/real/%s_rock" % level_theme).ends_with(".tres"):      # 2倍の細かさの絵
		m.set_shader_parameter("dens", 2.0)
	if mode == 0 and level_theme in STONE_THEMES:
		m.set_shader_parameter("crag", 2.0)
	if mode != 1 and level_theme in NATURE:
		m.set_shader_parameter("crag", 1.0)
		if level_theme in ["roots", "canopy", "hollow", "crown"]:       # 木の中：岩ではなく、たてに長い木の皮
			m.set_shader_parameter("rock_size", Vector2(7.0, 34.0))
			m.set_shader_parameter("grey", 0.12)
	if mode == 2 and level_theme != "castle":      # 窓わくの、外の光が当たる所の色
		var g: Color = VIEW_LIGHT.get(level_theme, Color.WHITE)
		m.set_shader_parameter("rim", Vector3(g.r, g.g, g.b) * 1.1)
	ResourceSaver.save(m, path)
	return load(path)


## 窓からさす光の色（テーマごと）
const VIEW_LIGHT := {"castle": Color(1.0, 0.62, 0.42), "dungeon": Color(0.45, 0.85, 0.85), "cathedral": Color(0.6, 0.66, 1.0), "forge": Color(1.0, 0.48, 0.24), "tomb": Color(0.55, 0.85, 1.0), "forest": Color(1.0, 0.8, 0.62),
	"beach": Color(0.9, 0.95, 0.9), "coral": Color(0.45, 0.9, 1.0), "town": Color(0.5, 1.0, 0.9), "temple": Color(0.6, 0.85, 1.0), "abyss": Color(0.35, 0.7, 0.9), "seathrone": Color(0.65, 0.7, 1.0),
	"swamp": Color(0.75, 0.9, 0.45), "roots": Color(1.0, 0.85, 0.5), "canopy": Color(0.85, 1.0, 0.7), "hollow": Color(1.0, 0.75, 0.35), "mush": Color(0.6, 0.5, 1.0), "crown": Color(1.0, 0.85, 0.8)}
const STONE_THEMES := ["castle", "dungeon", "cathedral", "forge", "tomb", "town", "temple", "seathrone"]      # 石の柱が似合うテーマ


## 流れおちる滝。(x, y0) は左上のマス、y1 は下の行、w は幅（マス）
func waterfall(x: float, y0: float, y1: float, w: float, z := -18, molten := false) -> void:
	var s := sprite(props_group, "waterfall", Vector2((x + w / 2.0) * T, (y0 + y1) * T / 2.0), z, "Waterfall")
	s.scale = Vector2(w * T / 64.0, (y1 - y0) * T / 128.0)
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/waterfall.gdshader")
	m.set_shader_parameter("tiles", s.scale)
	if molten:          # 溶岩の滝
		m.shader = load("res://assets/shaders/lava.gdshader")
		m.set_shader_parameter("size", Vector2(w * T, (y1 - y0) * T))
		m.set_shader_parameter("falling", true)
	s.material = m
	var l := light(props_group, Vector2((x + w / 2.0) * T, y1 * T - 8), Color(1.0, 0.5, 0.18) if molten else Color(0.5, 0.85, 0.9), 1.0 if molten else 0.5, 1.8 if molten else 1.2, false)
	l.name = "FallLight"


## 天井からさがる飾り（つらら石・コケ）。cells は [[x, 天井のすぐ下の行], …]
func hang(tex: String, cells: Array, z := -5) -> void:
	for c in cells:
		var s := sprite(props_group, tex, Vector2(c[0] * T, c[1] * T), z, "Hang")
		s.offset = Vector2(0, s.texture.get_height() / 2.0)


## 牢の鉄ごうし（4マス×5マス）。床の行 fl に立てる。奥の飾りで、ぶつからない
func cell_bars(x: float, fl: int) -> void:
	sprite(props_group, "cellbars", Vector2((x + 2) * T, fl * T - 40), -12, "CellBars")


func sprite(parent: Node, tex: String, pos: Vector2, z: int, node_name: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = node_name
	s.texture = Art.tex("props/%s" % tex)
	s.position = pos
	s.z_index = z
	parent.add_child(s, true)
	return s


## 外が見える あな（窓・くずれた壁）。(x, y) は左上のマス。その場所の奥の壁をはがして、わくを置く
func opening(tex: String, x: int, y: int) -> void:
	var size: Vector2 = (Art.tex("props/%s" % tex) as Texture2D).get_size()
	for cx in range(x, x + int(size.x / T)):
		for cy in range(y, y + int(size.y / T)):
			back_layer.erase_cell(Vector2i(cx, cy))
	var s := sprite(props_group, tex, Vector2(x * T, y * T) + size / 2.0, -19, "Opening")
	s.material = real_mat(2)
	# 窓からさす夕日
	var beam := sprite(props_group, "sunbeam", Vector2(x * T, y * T) + size * Vector2(0.5, 0.75) + Vector2(-20, 40), -6, "Sunbeam")
	beam.scale = Vector2(size.x / 112.0, clampf(size.y / 150.0, 0.8, 1.2))
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	beam.material = add
	var glow: Color = VIEW_LIGHT.get(level_theme, Color(1.0, 0.62, 0.42))
	if level_theme != "castle":
		beam.modulate = Color(glow.r, glow.g * 1.45, glow.b * 2.3, 0.75)      # もとの絵は夕日の色
	var l := light(props_group, Vector2(x * T, y * T) + size / 2.0, glow, 0.55, size.y / 64.0, false)
	l.name = "WindowLight"


## 太い柱。x の列の中心に、天井の行 y0 から床の行 y1 まで
func column(x: float, y0: int, y1: int) -> void:
	var cx := x * T + 8.0
	var mid := sprite(props_group, "column_mid", Vector2(cx, (y0 + y1) * T / 2.0), -14, "Column")
	mid.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	mid.region_enabled = true
	mid.region_rect = Rect2(0, 0, 36, (y1 - y0) * T)
	sprite(props_group, "column_top", Vector2(cx, y0 * T + 14), -13, "ColumnTop")
	sprite(props_group, "column_base", Vector2(cx, y1 * T - 12), -13, "ColumnBase")


## 本だな。上の板が行 y、高さ rows マス。幅3マス。stand=false なら かべに付いた本だな（下に受け板が付く）
func shelf(x: int, y: int, rows: int, stand := true) -> void:
	var s := sprite(props_group, "bookshelf", Vector2(x * T + 24, y * T + 4 + rows * 8), -7, "Bookshelf")
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, 48, rows * T - 8)
	if not stand:
		sprite(props_group, "platform", Vector2(x * T + 24, (y + rows) * T + 4), -6, "ShelfBase").scale.x = 1.1


func _hit_box(node_name: String, script: String, tex: String) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.name = node_name
	b.collision_layer = 4        # 主人公の攻撃だけが当たる
	b.collision_mask = 0
	b.z_index = -3
	b.set_script(load("res://scripts/world/%s.gd" % script))
	col(b, rect_shape(Vector2(24, 36)), Vector2(0, -20))
	var s := Sprite2D.new()
	s.name = "Sprite"
	s.texture = Art.tex("props/%s" % tex)
	s.position = Vector2(0, -24)
	b.add_child(s)
	light(b, Vector2(0, -24), Color(1.0, 0.75, 0.4), 0.5, 0.5)
	return b


## 落ちるシャンデリア。x=中心の列、top=天井の行、y=つるす行、fl=落ちる先の床の行。(cx, cy) は止め具の場所
func chandelier(x: float, top: int, y: int, fl: int, cx: float, cy: int, look := "chandelier") -> void:
	var n := Node2D.new()
	n.name = "Chandelier"
	n.set_script(load("res://scripts/world/chandelier.gd"))
	n.position = Vector2(x * T + 8.0, y * T)
	n.set("drop", float((fl - y) * T - 24))
	var rope := Sprite2D.new()
	rope.name = "Rope"
	rope.texture = Art.tex("props/chain")
	rope.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	rope.region_enabled = true
	var h := (y - top) * T - 20
	rope.region_rect = Rect2(0, 0, 8, h)
	rope.position = Vector2(0, -20 - h / 2.0)
	n.add_child(rope)
	var b := Node2D.new()
	b.name = "Body"
	n.add_child(b)
	b.add_child(anim_sprite(look, "lit"))
	light(b, Vector2(0, 8), Color(1.0, 0.72, 0.4), 0.95, 2.6)
	n.z_index = -1
	hazards_group.add_child(n, true)
	var c := _hit_box("Cleat", "chandelier_cleat", "cleat")
	c.position = Vector2(cx * T + 8.0, floor_at(cx, cy) * T)
	hazards_group.add_child(c, true)
	c.set("link", c.get_path_to(n))


## とびらを開けるレバー。link は trapdoor・switch_gate と同じ名前
func lever(x: float, y: int, link: String) -> void:
	var c := _hit_box("Lever", "chandelier_cleat", "cleat")
	c.position = Vector2(x * T + 8.0, y * T)
	c.set("gate_link", level_stage + "_" + link)
	hazards_group.add_child(c, true)


## 床のとびら（4マスぶん、x0 から）。先に その4マスをくりぬいておく。レバー（lever）で開く
func trapdoor(x0: int, y: int, link: String) -> void:
	var b := StaticBody2D.new()
	b.name = "Trapdoor"
	b.collision_layer = 1
	b.collision_mask = 0
	b.set_script(load("res://scripts/world/switch_gate.gd"))
	b.set("link", level_stage + "_" + link)
	b.position = Vector2(x0 * T + 32, y * T + 8)
	col(b, rect_shape(Vector2(64, 16)))
	var s := Sprite2D.new()
	s.name = "Sprite"
	s.texture = Art.tex("props/trapdoor")
	b.add_child(s)
	hazards_group.add_child(b, true)
	for x in range(x0, x0 + 4):
		stand_extra[Vector2i(x, y)] = true


## まわる歯車。(x, y) は中心（マス）、r は足場がまわる円の半径（ドット）、n は足場の数
func wheel(tex: String, x: float, y: float, r: float, n: int, period: float) -> void:
	var g := Node2D.new()
	g.name = "GearWheel"
	g.set_script(load("res://scripts/world/gear_wheel.gd"))
	g.set("radius", r)
	g.set("period", period)
	g.position = Vector2(x * T, y * T)
	g.z_index = -3
	var s := Sprite2D.new()
	s.name = "Sprite"
	s.texture = Art.tex("props/%s" % tex)
	g.add_child(s)
	for i in n:
		var m := inst("res://scenes/props/moving_platform.tscn")
		m.set_script(null)
		m.name = "Step%d" % i
		m.position = Vector2(cos(TAU * i / n), sin(TAU * i / n)) * r
		g.add_child(m)
	hazards_group.add_child(g, true)


## 昇降機（6マスぶん、x0 から）。y0=上の床の行、y1=下の床の行、ceiling=くさりをつるす天井の行。下は1マスくぼませておく
func lift(x0: int, y0: int, y1: int, ceiling: int) -> void:
	var b := AnimatableBody2D.new()
	b.name = "Lift"
	b.collision_layer = 1
	b.collision_mask = 0
	b.set_script(load("res://scripts/world/lift.gd"))
	b.set("travel", float((y1 - y0) * T))
	b.set("rope", float((y0 - ceiling) * T))
	b.set("lift_id", "%s_lift_%d" % [level_stage, x0])
	b.position = Vector2((x0 + 3) * T, y0 * T)
	col(b, rect_shape(Vector2(94, 8)), Vector2(0, 4)).one_way_collision = true
	for k in 2:
		var s := Sprite2D.new()
		s.name = "Sprite%d" % k
		s.texture = Art.tex("props/platform")
		s.position = Vector2(-24 + k * 48, 6)
		b.add_child(s)
	for k in 2:
		var c := Sprite2D.new()
		c.name = "Chain%d" % k
		c.texture = Art.tex("props/chain")
		c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		c.region_enabled = true
		c.position = Vector2(-43 + k * 86, 0)
		c.show_behind_parent = true
		b.add_child(c)
	var sen := Area2D.new()
	sen.name = "Sensor"
	sen.collision_layer = 0
	sen.collision_mask = 2
	b.add_child(sen)
	col(sen, rect_shape(Vector2(70, 10)), Vector2(0, -5))
	hazards_group.add_child(b, true)
	for x in range(x0, x0 + 6):
		stand_extra[Vector2i(x, y0)] = true
		stand_extra[Vector2i(x, y1)] = true


## 天気（weather.gd）。areas は外の範囲 [[左, 上, 右, 下], …]（マス）。空ならステージ全体
func weather(kind: String, areas: Array, outside: Color, wind := 60.0, amount := 60, thunder := false) -> void:
	var w := Node2D.new()
	w.name = "Weather"
	w.set_script(load("res://scripts/world/weather.gd"))
	var rs: Array[Rect2] = []
	for a in areas:
		rs.append(Rect2(a[0] * T, a[1] * T, (a[2] - a[0] + 1) * T, (a[3] - a[1] + 1) * T))
	w.set("kind", kind)
	w.set("areas", rs)
	w.set("outside", outside)
	w.set("wind", wind)
	w.set("amount", amount)
	w.set("thunder", thunder)
	level_root.add_child(w)


func stage_path(stage: String) -> String:
	var i := STAGES.find(stage)
	return "res://scenes/levels/stage%d_%s.tscn" % [i + 1, stage]


func next_path(stage: String) -> String:
	var i := STAGES.find(stage)
	return stage_path(STAGES[i + 1]) if i + 1 < STAGES.size() else ""


func stage_title(stage: String) -> String:
	return "第%dステージ" % (STAGES.find(stage) + 1)


# ================================================================ 第1ステージ：枯れ森と墓地
## 人の歩く道をたどって、遠くに見えるお城へ近づいていく（2026-12-31 ユーザーが決めた流れ）：
##  1 高さ0の野原 → 林へ（狼・カラス・くも）  2 少しずつ登る：石の橋 → くずれた木の橋 → 崖くずれ
##  3 集団墓地（ここから骨）と 下の墓の地下道  4 お城のまわりの こわれた建物  5 お城の門の前で 赤眼の人喰い狼 → 門から中へ
## わき道は3つだけ：大木の枝の上・墓の地下道・こわれた塔。どれも先は宝で、行き止まり
## ほら穴の中の くずれた たて穴：上は ふさがっていて、道ぞいの ほら穴の入口（side_way）から 上のたなへ出る。岩だなが 左右から たがいちがいに出ていて、3マスずつ とんで登れる。x から 9マスぶん。mirror なら左右が逆
func cave_in(x: int, g: int, mirror: bool) -> void:
	room(x, g, x + 8, g + 14)
	for q in [[0, 8, 0, 1], [5, 8, 6, 6], [6, 8, 7, 7], [0, 2, 9, 9], [0, 1, 10, 10], [4, 8, 12, 14]]:      # 天井・いちばん上のたな（ほら穴の入口から ここへ出る）・たな・下の山
		var a: int = x + (8 - q[1] if mirror else q[0])
		var b: int = x + (8 - q[0] if mirror else q[1])
		fill(a, g + q[2], b, g + q[3])

## 奥へ入る入口（scripts/world/side_way.gd）。id から to へ。絵は地面の絵に描きこむ（nature3.py の SIDES・CAVES と同じ列にする）
func side_way(x: float, y: int, id: String, to: String, label: String, deep := 20.0, view := Rect2()) -> void:
	var a := Area2D.new()
	a.name = "SideWay"
	a.set_script(load("res://scripts/world/side_way.gd"))
	a.position = Vector2(x * T, y * T)
	a.collision_layer = 0
	a.collision_mask = 2
	a.set("way_id", id)
	a.set("target", to)
	a.set("label", label)
	a.set("deep", deep)
	a.set("view", view)
	col(a, rect_shape(Vector2(34, 40)), Vector2(0, -20))
	points_group.add_child(a, true)


## 石の橋の床（すりぬけない）。x0〜x1、y の行の上に立てる
func deck(x0: int, x1: int, y: int) -> void:
	var b := StaticBody2D.new()
	b.name = "Deck"
	b.position = Vector2((x0 + x1 + 1) * T / 2.0, y * T + 7.0)
	b.collision_layer = 1
	b.collision_mask = 0
	col(b, rect_shape(Vector2((x1 - x0 + 1) * T + 4.0, 14)))
	props_group.add_child(b, true)
	for x in range(x0, x1 + 1):
		floor_y[x] = y
		stand_extra[Vector2i(x, y)] = true
		for k in 2:
			air_walls[Vector2i(x, y + k)] = true

## 洞くつの水の底を、坂になった地面の形に合わせる（水が 土の上に はみ出さないように）
func fit_pool(line: PackedVector2Array, y: float) -> void:
	for w in props_group.get_children():
		if not w is Polygon2D or not String(w.name).begins_with("CavePool") or absf(w.polygon[2].y - y) > 1.0:
			continue
		var top: float = w.polygon[0].y
		var size: Vector2 = w.texture.get_size()
		var low := PackedVector2Array()
		for q in line:
			if q.y > top + 0.3:
				low.append(q + Vector2(0, 2))
		if low.size() < 3:
			continue
		var pts := PackedVector2Array([Vector2(low[0].x, top), Vector2(low[-1].x, top)])
		low.reverse()
		pts.append_array(low)
		var uvs := PackedVector2Array()
		for q in pts:
			uvs.append(Vector2((q.x - low[-1].x) / 16.0, (q.y - top) / (y - top)) * size)
		w.polygon = pts
		w.uv = uvs


## 洞くつの水たまり（見た目だけ。足首くらい）
func cave_pool(x0: int, x1: int, top: float, bottom: float) -> void:
	var w := Polygon2D.new()
	w.name = "CavePool"
	var a := x0 * T + 4.0
	var b := (x1 + 1) * T - 4.0
	w.polygon = PackedVector2Array([Vector2(a, top * T), Vector2(b, top * T), Vector2(b, bottom * T), Vector2(a, bottom * T)])
	w.uv = PackedVector2Array([Vector2(0, 0), Vector2((b - a) / 16.0, 0), Vector2((b - a) / 16.0, 1), Vector2(0, 1)])
	w.texture = Art.tex("props/light")
	var uvs := w.uv                  # Polygon2D の uv は 絵のドットで数える
	for i in uvs.size():
		uvs[i] *= w.texture.get_size()
	w.uv = uvs
	w.z_index = 2
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/cave_pool.gdshader")
	w.material = m
	props_group.add_child(w, true)

func build_level_forest() -> void:
	begin_level("Stage1Forest", "forest", "forest", stage_title("forest"), "枯れ森と墓地", "music_forest", Color(0.74, 0.74, 0.84))
	level_bottom = 78
	var S1 := 52      # 木の橋
	var S2 := 50      # くずれた木の橋
	var G := 34       # 墓地と、長い石の橋
	var F := G + 15   # 地下の道の床
	var C := 30       # お城の前
	var GX := 1164     # 霧の門
	var B0 := 868     # 長い石の橋（はじめ）
	var B1 := 921     # （おわり）
	var Z0 := 1228     # 丘の向こうの 忘れられた小道（ほかと つながっていない。奥への小道から入る）
	var Z1 := 1308
	fill(0, 0, 1, level_bottom)
	# 篝火の間を 全部のばした（ユーザー 2027-01-02「全ての篝火間の距離をもっと開ける」）：64〜127 廃れた農家／162〜223 礼拝堂の丘と くぼ地／372〜467 見張り塔の尾根／736〜831 墓地の納骨堂／960〜1055 城下町の通り
	# 礼拝堂の丘は、初めのかがり火から 次までの道のりを伸ばしたところ（ユーザー 2027-01-02。かがり火は動かさない）：なだらかな丘の くずれた礼拝堂と、くぼ地
	profile([[74, 64], [84, 65], [100, 66], [108, 65], [162, 64], [169, 63], [176, 62], [192, 61], [199, 62], [205, 63], [210, 64], [219, 65], [228, 64], [240, 63], [254, 62], [272, 61], [288, 60], [302, 59], [320, 58], [329, 56], [337, 54], [342, S1],
		[344, S1 + 3], [346, S1 + 6], [356, S1 + 9], [358, S1 + 6], [360, S1 + 3], [368, S1], [380, S2], [390, 49], [400, 48], [422, 47], [432, 48], [440, 49], [476, S2],
		[502, S2 + 9], [515, S2], [523, 48], [534, 46], [544, 43], [557, 41], [568, 39], [579, 37],       # 岩がころがってくる 長い坂
		[668, G], [680, G - 1], [710, G - 2], [722, G - 1], [748, G], [760, G - 1], [786, G - 2], [798, G - 1], [B0, G],                       # 集団墓地（まん中が 少し高い）
		[B0 + 3, G + 3], [B0 + 6, G + 8], [B1 - 4, G + 15], [B1 - 1, G + 8], [B1 + 1, G + 3],         # 石の橋の下の 深い谷
		[984, G], [1004, G + 1], [1026, G + 2], [1040, G + 1], [1058, G], [1090, 33], [1120, 32], [1142, 31], [GX, C]])
	fill(GX, C, GX + 51, level_bottom)
	for x in range(GX, GX + 52):       # 飾りを置く前に、ボスの広場の床の高さを決めておく（空中にうくのを防ぐ）
		floor_y[x] = C
	# 丘の向こうの 忘れられた小道：両がわを高い崖にかこまれた 静かな谷
	fill(GX + 52, C, Z0 - 1, level_bottom)
	fill(Z1, C, 1311, level_bottom)
	for q in [[Z0, 1246, 50], [1246, 1258, 49], [1258, 1284, 48], [1284, 1296, 49], [1296, Z1, 50]]:
		fill(q[0], q[2], q[1] - 1, level_bottom)
		for x in range(q[0], q[1]):
			floor_y[x] = q[2]
	level_root.set("main_right", GX + 52)
	# 墓地の下の 古い坑道と洞くつ。道ぞいの ほら穴の入口から入り、くずれた岩だなを つたって おりる（はしごや板は無い）
	# 入口は まん中の1つだけ（648）。西のはし（601）と 東のはし（758）は 行き止まりで、宝がある（ユーザー 2027-01-01）
	for q in [[601, G + 9, 613, F - 1], [614, G + 8, 636, F - 1], [637, G + 8, 658, F - 1], [659, G + 7, 671, F - 1], [672, G + 5, 704, F - 1], [677, F, 694, F + 1],
			[705, G + 9, 715, F - 1], [716, G + 7, 736, F - 1], [737, G + 9, 758, F - 1]]:
		room(q[0], q[1], q[2], q[3])
	fill(716, F - 2, 735, F - 1)
	cave_in(648, G, false)
	_key = {"x": 1158, "fl": C}
	road = [[2, 341], [360, 475], [502, B0 - 1], [B1 + 1, GX + 47], [Z0, Z1 - 1]]
	finish_terrain()

	# ---- 遠くのお城（進むほど大きくなる）
	var view := Parallax2D.new()
	view.name = "Castle"
	view.scroll_scale = Vector2.ZERO
	view.follow_viewport = true
	var keep := Sprite2D.new()
	keep.name = "Sprite"
	keep.texture = Art.tex("props/castle_far")
	keep.material = (level_root.get_node("Background/Far/Sprite") as Sprite2D).material
	keep.set_script(load("res://scripts/world/castle_view.gd"))
	keep.set("stops", [[0, 0.24, 330, 146, 1.0], [510, 0.38, 318, 158, 1.0], [584, 0.48, 300, 166, 1.0], [616, 0.52, 296, 170, 0.0], [848, 0.66, 290, 186, 0.0],
		[872, 0.74, 286, 192, 1.0], [B1, 0.90, 290, 206, 1.0], [1116, 0.94, 300, 212, 1.0], [GX, 0.98, 320, 222, 1.0], [GX + 44, 1.05, 340, 240, 1.0], [Z0 - 4, 0.34, 150, 150, 1.0], [Z1, 0.36, 130, 150, 1.0]])
	view.add_child(keep)
	var bg := level_root.get_node("Background")
	bg.add_child(view)
	bg.move_child(view, 1)

	var mood := Node.new()             # 進むほど 空と光が変わる
	mood.name = "Mood"
	mood.set_script(load("res://scripts/world/forest_mood.gd"))
	mood.set("stops", [[0, Color(0.74, 0.74, 0.84), Color(1, 1, 1), 0.55, 0.26], [524, Color(0.74, 0.74, 0.84), Color(1, 1, 1), 0.55, 0.26],
		[590, Color(0.66, 0.64, 0.78), Color(0.90, 0.84, 0.90), 0.55, 0.22], [626, Color(0.50, 0.53, 0.68), Color(0.46, 0.46, 0.60), 0.30, 0.03],
		[844, Color(0.50, 0.53, 0.68), Color(0.46, 0.46, 0.60), 0.30, 0.03], [873, Color(0.80, 0.70, 0.74), Color(1.06, 0.88, 0.80), 0.60, 0.34],
		[926, Color(0.78, 0.68, 0.74), Color(1.0, 0.82, 0.78), 0.60, 0.30], [1086, Color(0.68, 0.62, 0.78), Color(0.80, 0.66, 0.78), 0.50, 0.16],
		[1154, Color(0.60, 0.58, 0.78), Color(0.54, 0.50, 0.72), 0.45, 0.06], [GX + 52, Color(0.58, 0.58, 0.80), Color(0.46, 0.45, 0.70), 0.40, 0.03],
		[Z0 - 2, Color(0.66, 0.70, 0.82), Color(0.74, 0.78, 1.02), 0.75, 0.30], [Z1, Color(0.72, 0.70, 0.80), Color(0.92, 0.86, 0.98), 0.75, 0.34]])
	mood.set("under", Rect2(600 * T, (G + 1) * T, 160 * T, 44 * T))
	level_root.add_child(mood)

	# ---- 2 登り道：木の橋（下は くも のいる谷）
	thin_floor(342, 359, S1)
	for x in [344.5, 351.0, 357.5]:
		sprite(props_group, "bridge_trestle", Vector2(x * T, S1 * T + 80), -7, "Bridge")
	for x in [347.7, 354.3]:
		sprite(props_group, "wbridge_brace", Vector2(x * T, S1 * T + 37), -6, "Bridge")
	sprite(props_group, "wbridge_rail", Vector2(351 * T, S1 * T - 22), -4, "Bridge")
	sprite(props_group, "wbridge", Vector2(351 * T, S1 * T + 8), 1, "Bridge")
	# くずれた木の橋（476〜501）。落ちても死なない
	thin_floor(476, 480, S2)
	thin_floor(487, 490, S2)
	thin_floor(497, 501, S2)
	for k in [481, 485, 491, 495]:      # 割れた板（乗ると落ちる）。323 と 493 は 穴
		crumble(k + 1, S2)
		hazards_group.get_child(-1).set("look", "bridge_plank")
		stand_extra[Vector2i(k, S2 - 1)] = true
		stand_extra[Vector2i(k + 1, S2 - 1)] = true
	for d in [["l", 478.5], ["m", 489.0], ["r", 499.5]]:
		sprite(props_group, "bridge_trestle", Vector2(d[1] * T, S2 * T + 80), -7, "Bridge")
		sprite(props_group, "bridge_rail_" + d[0], Vector2(d[1] * T, S2 * T - 22), -4, "Bridge")
		sprite(props_group, "bridge_" + d[0], Vector2(d[1] * T, S2 * T + 8), 1, "Bridge")
	for x in [484.0, 494.0]:
		sprite(props_group, "bridge_rope", Vector2(x * T, S2 * T + 11), -5, "Bridge")
	for x in [483.2, 484.9, 493.1, 494.8]:
		sprite(props_group, "bridge_dangle", Vector2(x * T, S2 * T + 32), -5, "Bridge")
	for x in [477, 498]:       # 橋げたの横木を 登って、橋の上へもどれる
		thin_floor(x, x + 2, S2 + 6)
		thin_floor(x, x + 2, S2 + 3)
	spikes(481, S2 + 9)
	spikes(493, S2 + 9)
	# 崖くずれ：坂の上の 落石の山から、岩がころがってくる
	gadget("snowball", 589, G, {"look": "boulder", "speed": -96.0, "travel": 76.0 * T, "every": 6.0, "damage": 14.0, "range_x": 1290.0, "range_y": 380.0})
	stand("rockslide", 588, -4, 4)
	for q in [[519, 1], [529, 0], [551, 1], [574, 0]]:
		stand("rockslide", q[0], -4, 5).flip_h = q[1] == 1
	deco("rubble", [512, 520, 525, 537, 542, 554, 562, 570, 582, ])

	# ---- 1 廃れた農家（浅いくぼ地）
	stand("ruin_house1", 92, -8, 3)
	stand("town_cart", 84, -4, 4).flip_h = true
	stand("town_well", 101, -5, 5)
	deco("rubble", [87.5, 97])

	# ---- 1 丘の上の くずれた礼拝堂と、くぼ地（伸ばした道）
	stand("town_chapel", 184, -8, 4).flip_h = true
	stand("ruin_wall", 175.5, -7, 3)
	deco("rubble", [178.5, 190.5])
	deco("candle", [180.3, 187.6])
	for x in [211.5, 217]:
		light(stand("glowshroom", x, -4, 3), Vector2(0, -2), Color(0.35, 0.95, 0.90), 0.6, 1.0, false)

	# ---- 2 見張り塔のあと（橋と橋の間の 尾根）
	stand("ruin_tower", 411, -8, 3).flip_h = true
	stand("ruin_wall", 403.5, -7, 3)
	stand("ruin_wall", 419, -7, 3).flip_h = true
	deco("rubble", [406, 416.5])
	deco("candle", [407.8, 414.6])

	# ---- 3 墓地の奥の くずれた納骨堂
	stand("ruin_arch", 762.5, -6, 3)
	stand("ruin_house2", 774, -8, 3).flip_h = true
	stand("ruin_wall", 783, -7, 3)
	deco("rubble", [767, 780.5])
	deco("candle", [765.5, 770, 778.3])
	deco("skulls", [745, 788, 812])

	# ---- 1 の わき道：林の大木の枝の上
	climb_tree(1, 234.5)
	climb_tree(2, 250.5)
	climb_tree(3, 266.5)
	climb_tree(4, 282.5)
	climb_tree(5, 297.5)

	# 木：野原では ぽつぽつ、林に近づくほど こくなる。登ると また まばらに
	deco("dead_tree", [22, 48, 130, 144, 154, 226, 237, 244, 250, 259, 265, 274, 282, 291, 300, 315, 323, 330, 336, 364, 370, 473, 506, 512, 524, 535, 548, 565, 580, 616, 625, 636, 660, 673, 685, 697, 712, 726, 838, 856, 864, 926, 942, 1061, 1084, 1114, 1132, 1148, 1173])
	for t in [[5, 1], [38, 0], [138, 1], [150, 0], [159, 1], [231, 0], [240, 1], [247, 0], [261, 1], [269, 0], [285, 1], [293, 0], [304, 1], [318, 0], [328, 1], [340, 0], [363, 1], [470, 0], [509, 1], [528, 0], [546, 1], [567, 0], [620, 1], [632, 0], [642, 1], [664, 0], [679, 1], [694, 0], [708, 1], [723, 0], [835, 1], [859, 0], [932, 1], [1076, 0], [1126, 1]]:
		sprite(props_group, ["big_tree", "big_tree2"][t[1]], Vector2(t[0] * T, fy(t[0]) * T - 92), -13, "BigTree")
	for k in 15:                         # 集団墓地：画面の上から 手前に 黒い葉が たれて、うす暗い
		var cv := sprite(props_group, ["canopy", "canopy2"][k % 2], Vector2((622 + k * 15.2) * T, (G - 11.3 - (k % 3) * 0.5) * T), 4, "Canopy")
		cv.flip_h = k % 4 > 1
	weather("leaves", [[0, 0, GX + 52, 66]], Color(1.0, 0.96, 0.94), 55.0, 46)

	# 忘れられた墓：道のわきに ぽつぽつ → 集団墓地では ならんでいる
	deco("gravestone", [18, 45, 142, 229, 257, 281, 299, 334, 368, 505])
	deco("cross", [46.5, 152, 258.5, 296, 369.5])
	deco("gravestone", range(614, 866, 5).filter(func(x): return not (x in range(646, 657) or x in range(844, 855))))
	deco("candle", [622, 661, 686, 692, 719, 837, 861, 1179, 1189, 1201])
	deco("skulls", [628, 665, 702, 733])

	# ---- 墓地の下：古い坑道（西と東）と、つらら石と水たまりの洞くつ（まん中）
	for x in [604.5, 610.7, 617, 623.5, 630, 636.5, 664.5, 709.5, 739.5, 746, 752.5]:       # 木の わく。1つおきに ランプ
		stand("mine_frame", x, -6, 4, floor_at(x, F - 3))
	for x in [607.6, 620.3, 633.3, 661.2, 712, 742.8, 755]:
		var lamp := sprite(props_group, "mine_lamp", Vector2(x * T, (F - 4.6) * T), -5, "MineLamp")
		light(lamp, Vector2(0, 6), Color(1.0, 0.66, 0.34), 1.0, 1.5)
	for q in [[620, F], [627, F], [634, F], [721, F - 2], [728, F - 2], [741, F]]:
		stand("mine_rail", q[0], -5, 5, q[1])
	stand("mine_cart", 628.5, -4, 4, F)
	stand("mine_cart", 725, -4, 4, F - 2).flip_h = true
	for q in [[601.9, F], [618.5, F], [639, F], [707, F], [732, F - 2], [744.5, F]]:
		stand("ore_pile", q[0], -4, 4, q[1])
	stand("miner_bones", 641.5, -3, 5, F)
	stand("miner_bones", 711, -3, 5, F).flip_h = true
	for q in [[639, 8, 0], [643.5, 8, 1], [661.5, 7, 0], [669, 7, 0], [675, 5, 1], [681, 5, 0], [685.5, 5, 1], [691, 5, 1], [697, 5, 0], [701.5, 5, 1], [719, 7, 0], [724, 7, 1], [731, 7, 0]]:
		stand(["stalactite", "stalactite2"][q[2]], q[0], -5, [51, 88][q[2]] + 4, G + q[1])
	for q in [[673.5, F, 0], [678.5, F + 2, 1], [687, F + 2, 0], [692.5, F + 2, 1], [698, F, 0], [703, F, 1], [668, F, 0]]:
		stand(["stalagmite", "stalagmite2"][q[2]], q[0], -5, 5, q[1])
	for q in [[671, F], [680.5, F + 2], [690, F + 2], [696, F], [705.5, F]]:
		light(stand("glowshroom", q[0], -4, 3, q[1]), Vector2(0, -2), Color(0.35, 0.95, 0.90), 0.7, 1.1, false)
	for q in [[608.5, F], [676, F], [684, F + 2], [700.5, F], [735, F - 2], [749.5, F], [758.2, F]]:
		light(stand("cave_crystal", q[0], -5, 4, q[1]), Vector2(0, -2), Color(0.35, 0.60, 1.0), 0.8, 1.2, false)
	for q in [[622, 8], [654.8, 8], [666, 7], [708, 9], [737.5, 9], [757, 9], [602.5, 9]]:
		stand("root_hang", q[0], -5, 54, G + q[1])
	cave_pool(677, 694, F + 0.9, F + 2)

	# 整備された道：灯ろう・さく・道しるべ
	road_lanterns([17, 42, 72, 105, 122, 132, 158, 172, 194, 220, 252, 270, 306, 338, 361.5, 376, 396, 426, 452, 473.5, 505, 523, 545, 564, 586, 613, 635, 658, 676, 699, 720, 741, 755, 790, 818, 834, 856, 865, 924.5, 945, 966, 987, 1006, 1024, 1045, 1064, 1093, 1117, 1135, 1153])
	for x in [27, 33, 56, 61, 147, 234, 263, 312, 317, 322.5, 364.5, 469, 503.5, 518, 540, 559, 617, 626, 638, 670, 690, 714, 730, 839, 927, 935, 1068, 1128]:
		stand("road_fence", x, -6, 2)
	for x in [35.5, 226, 325, 609.5, 929]:
		stand("road_sign", x, -5, 2)

	# ---- 長い石の橋：深い谷をわたる。ここで お城が 大きく見える。まん中に 鍵を持つトロール
	# おわりの アーチは 崩れていて（910〜919）、つり上げた木の橋を 向こう岸の的（弓）で下ろす。弓の宝箱は 橋の手前、矢立ては 切れ目の手前
	deck(B0, 909, G)
	deck(920, B1, G)
	for x in range(910, 920):      # 道しらべは、木の橋が下りたものとして通る
		stand_extra[Vector2i(x, G)] = true
	gadget("drop_bridge", 915, G, {"link": "forest_drop_bridge", "gap": 160.0})
	gadget("arrow_stand", 907.5, G)
	gadget("bow_switch", 921.2, G, {"link": "forest_drop_bridge"}).z_index = -3
	sprite(props_group, "stone_bridge_long", Vector2((B0 + B1 + 1) * T / 2.0, G * T + 220 - 146), -5, "StoneBridge")
	for q in [[873, 0.55], [886, 0.7], [900, 0.6], [914, 0.7]]:       # 谷の底の きり
		var mist := light(props_group, Vector2(q[0] * T, (G + 12) * T), Color(0.62, 0.60, 0.78), q[1], 3.0, false)
		mist.name = "Mist"

	# ---- 4 お城のまわりの こわれた建物
	stand("ruin_arch", 932, -6, 3)                   # 町の入口
	stand("ruin_wall", 939.5, -7, 3)
	stand("town_house4", 949, -8, 4)
	stand("town_well", 959.5, -5, 5)
	stand("town_house3", 1064.5, -8, 4)
	stand("town_cart", 1072.5, -4, 4)
	stand("town_chapel", 1082, -8, 4)
	stand("ruin_house1", 1096.5, -8, 3)
	stand("ruin_wall", 1104.5, -7, 3).flip_h = true
	stand("ruin_tower", 1112, -8, 3)
	stand("ruin_house2", 1120, -9, 3)
	stand("town_house3", 1139, -8, 4).flip_h = true
	stand("ruin_wall", 1147, -7, 3).flip_h = true
	stand("ruin_wall", 1152, -7, 3)
	# 伸ばした通り
	stand("town_house4", 971, -8, 4).flip_h = true
	stand("ruin_wall", 980.5, -7, 3)
	stand("town_house3", 992, -8, 4).flip_h = true
	stand("town_cart", 1001.5, -4, 4).flip_h = true
	stand("ruin_arch", 1010, -6, 3)
	stand("town_well", 1018, -5, 5)
	stand("ruin_house1", 1029, -8, 3).flip_h = true
	stand("ruin_wall", 1038.5, -7, 3).flip_h = true
	stand("ruin_house2", 1049, -9, 3).flip_h = true
	deco("candle", [997, 1021.5])
	deco("rubble", [976, 985.5, 1014, 1034, 1043])
	deco("rubble", [937, 944, 955, 1061, 1076, 1089, 1102, 1117, 1125, 1136, 1149])
	var TF := 32                       # 塔の根もと
	var tw := 1112 - 5.3               # 塔の中の床：1つめは とべば届く。上の2つは 二段ジャンプがいる
	thin_floor(int(tw) + 2, int(tw) + 8, TF - 3)
	thin_floor(int(tw) + 2, int(tw) + 8, TF - 8)
	thin_floor(int(tw) + 2, int(tw) + 5, TF - 13)

	# ---- 5 お城：外門（鍵の扉と 霧の門）→ 広場 → 正面の門
	stand("castle_gatehouse", 1161.8, -7, 4, C)
	hidden_wall(1156, -20, 1167, C - 5)
	hidden_wall(GX + 50, -20, GX + 51, C - 1)
	# ボスのあと：城門ではなく、城の入り口へ続く 最後の橋の たもと（ユーザー 2027-01-02）。橋の上からが 第2ステージ
	stand("bridge_head", GX + 47.2, -6, 20)
	put(props_group, "props/torch", GX + 47.1, C - 1.9)
	road_lanterns([GX + 14, GX + 28, GX + 39.5])
	deco("rubble", [GX + 9, GX + 33])
	stand("ruin_wall", GX + 21, -9, 4)

	bonfire(11, "forest_1", true)
	bonfire(310, "forest_2")
	# 骨の剣を作るまで先へ進めない いばらの壁（thorn_wall.gd）
	var thorn := StaticBody2D.new()
	thorn.name = "ThornWall"
	thorn.set_script(load("res://scripts/world/thorn_wall.gd"))
	thorn.position = Vector2(331 * T + 8.0, fy(331) * T)
	points_group.add_child(thorn)
	bonfire(596, "forest_3")
	bonfire(854, "forest_5")      # 石の橋の前（森を長くしたときに足した）
	bonfire(1124, "forest_4")
	boss_room(GX, C, "boss_red_wolf", "red_wolf", "forest", next_path("forest"), false)
	points_group.get_node("ExitDoor").set("look", "bridge")
	# 宝物の名前（pickup_id）は、作り直す前のまま（古いセーブで 2回取れないように）
	var old := func(id: String) -> void: points_group.get_child(-1).set("pickup_id", "forest_souls_" + id)
	treasure("souls", 94, 65, 100)          # 農家
	chest(411, 46, "loot:200:bone:3:iron:1")      # 見張り塔
	treasure("souls", 774, G - 3, 150)      # 納骨堂
	treasure("souls", 1029, G + 1, 150)     # 城下町の通り
	treasure("souls", 186, 60, 150)         # 丘の礼拝堂
	treasure("souls", 292, 48, 500)
	old.call("165_23")
	chest(294, 48, "loot:250:bone:4:fang:2")
	chest(865, G - 1, "sub:bow")      # 石の橋の手前。この先の木の橋は 弓がないと下ろせない
	treasure("souls", 351, S1 + 8, 200)
	old.call("387_32")
	treasure("souls", 488, S2 + 8, 300)
	old.call("82_48")
	treasure("souls", 695, G - 3, 250)      # 墓地のまん中の宝物（待ちぶせのえさ）
	old.call("255_39")
	treasure("souls", 685, F + 1, 400)
	old.call("214_50")
	treasure("souls", 1113, TF - 4, 300)
	old.call("404_28")
	chest(603, F - 1, "loot:300:bone:4:fang:2")      # ほら穴の西のはし
	treasure("souls", 606, F - 1, 250)
	old.call("382_48")
	chest(756, F - 1, "loot:350:bone:3:magic:1")      # ほら穴の東のはし
	treasure("souls", 753, F - 1, 250)
	old.call("529_48")
	chest(1109, TF - 14, "loot:500:silk:3:magic:1")

	# ---- 奥へ入る入口（ユーザーが選んだ 案1 と 案3）
	var zv := Rect2(Z0 * T, 0, (Z1 - Z0) * T, level_bottom * T)
	side_way(322.5, fy(322.5), "hill_a", "hill_a2", "小道の奥へ進む")
	side_way(1233, 50, "hill_a2", "hill_a", "もとの道へもどる", 20.0, zv)
	for q in [["cave_1", 652.0, 655.0]]:
		side_way(q[1], G, q[0], q[0] + "_in", "ほら穴に入る", 14.0)
		side_way(q[2], G + 6, q[0] + "_in", q[0], "外へ出る", 8.0)
	# 丘の向こう：隠者の庵のあと
	stand("ruin_house2", 1269, -8, 4)
	stand("town_well", 1261, -5, 5)
	stand("town_cart", 1278.5, -4, 4)
	stand("ruin_wall", 1288.5, -7, 3)
	deco("rubble", [1256, 1274, 1292])
	deco("candle", [1264.5, 1272.5, 1300.3, 1304])
	stand("ruin_wall", 1303, -7, 3).flip_h = true
	road_lanterns([1237, 1253, 1282, 1298.5])
	for x in [1238, 1244, 1257, 1294, 1305.5]:
		light(stand("glowshroom", x, -4, 3), Vector2(0, -2), Color(0.35, 0.95, 0.90), 0.6, 1.0, false)
	chest(1302, 49, "loot:400:bone:4:iron:3")      # 小道の最後（ユーザー 2027-01-01：小道は橋の前から入って 出口なし。宝箱をとって 同じ道をもどる。橋は飛ばせない）
	treasure("souls", 1291, 48, 200)
	old.call("875_48")

	# ---- 敵【数の決まり】ユーザー（2026-12-31）「モンスターが多い」「弓兵はまだ出さない」→ 1つの場面に1〜2体。
	#   かがり火2までは 同時に1体ずつ。墓地までは 狼・カラス・くもだけ。骨は墓地から。弓兵は かがり火3の後
	# 1 野原と林
	foes("wolf", [40])
	perch_tree(62, fy(62))                  # 枯れ木の枝に カラスが1羽
	fliers("crow", [[59, fy(62) - 7]])
	foes("spider", [88])                    # 農家
	perch_tree(119, fy(119))
	fliers("crow", [[116, fy(119) - 7]])
	foes("spider", [148])
	foes("wolf", [176])                     # 丘の くずれた礼拝堂の前
	perch_tree(207, fy(207))                # くぼ地
	fliers("crow", [[204, fy(207) - 7]])
	foes("wolf", [238])
	perch_tree(259, fy(259))
	fliers("crow", [[256, fy(259) - 7]])
	foes("spider", [276])
	foes("wolf", [296])
	# 2 登り道
	foes("spider", [332])
	foes_at("spider", [[352, S1 + 8]])      # 石の橋の下
	foes("wolf", [368])
	foes("spider", [396])                   # 見張り塔の尾根
	foes("wolf", [424])
	perch_tree(452, fy(452))
	fliers("crow", [[449, fy(452) - 7]])
	perch_tree(504, S2)                     # くずれた橋の先
	fliers("crow", [[501, S2 - 7]])
	foes_at("spider", [[492, S2 + 8]])
	# 岩がころがってくる坂（ユーザー 2027-01-01「坂道にもっと敵を配置して」）：岩をよけながら、11マスほどの間で 1体ずつ
	foes("wolf", [524])
	perch_tree(538, fy(538))
	fliers("crow", [[535, fy(538) - 7]])
	foes("wolf", [547])
	foes("spider", [557])
	perch_tree(571, fy(571))
	fliers("crow", [[568, fy(571) - 7]])
	foes("wolf", [577])
	# 3 墓地：手が地面からつかむ。まん中の宝物に近づくと、骸骨が2体出てくる。1つの場面が終わってから 次が出る間（20マス以上）をあける
	foes("skeleton", [623])                 # はじめての骨
	foes("hand", [641])
	foes("skeleton", [665])
	ambush(692, G - 6, 698, G - 3, [["skeleton", 687], ["skeleton", 703]])
	foes("hand", [727])
	foes("skeleton", [756])                 # 納骨堂
	foes("skeleton", [814])
	# 地下の坑道と洞くつ：怨骨が主（ぬし）
	foes_at("crawler", [[613, F - 1]], true)   # 宝箱の番人
	foes_at("hand", [[644, F - 1]])
	foes_at("spider", [[681, F + 1]])
	foes_at("crawler", [[699, F - 1]])
	foes_at("skeleton_fiend", [[727, F - 3]])      # 血ぬれの怨骨（はじめから強いので、強敵のしるしは付けない）
	# 4 長い石の橋：まん中に 鍵を持つトロール
	key_on(put(enemies_group, "enemies/troll", 894, G), "troll")
	# 5 寂れた城下町：ここで はじめて弓兵。2体を はなして。オークは 城門の前に1体だけ
	foes("archer", [951])
	foes("skeleton", [982])
	foes("wolf", [1008])
	foes("skeleton", [1036])
	foes("skeleton", [1077])
	foes_at("archer", [[1112, TF - 4]])
	foes("orc", [1147])

	# 丘の向こう
	foes("wolf", [1250])
	perch_tree(1286, fy(1286))
	fliers("crow", [[1283, fy(1286) - 7]])

	hint(6.5, 57, "左右キー：移動\n↑：ジャンプ")
	hint(15.0, 57, "A：攻撃（3回まで連続）\nS：強攻撃")
	hint(24.5, 57, "緑のバー（スタミナ）が\n切れると 攻撃できない")
	hint(30.0, 57, "敵は 攻撃の前に光る\n光ったら D でよけよう\nぎりぎりでよけると「見切り」\nすぐ斬れば 大ダメージ")
	hint(52.0, 57, "W：防御\nQ：回復")
	hint(219.0, 57, "木の枝の上にも 道がある\n先には 宝がある")
	hint(473.5, S2 - 7, "橋は こわれている\n穴は ジャンプで とびこえ\n割れた板では 止まらない")
	hint(507.0, S2 - 7, "崖くずれに 注意\nころがる岩は ジャンプでかわすか\n剣で くだける")
	hint(326.0, 48, "奥へのびる小道は 丘の向こうへ\n行き止まりに 宝が ねむっている")
	hint(647.5, G - 7, "ほら穴の奥は 古い坑道\n宝が ねむっている\n出入口は ここだけ")
	hint(1104.0, 24, "塔の上へは 二段ジャンプで\nてっぺんに 宝がある")
	if OS.has_environment("DUMP_MAP"):
		dump_map("forest", 1312)
	print("forest:")
	check_route(Vector2i(8, 63), {"bonfire2": Vector2i(310, 57), "bough chest": Vector2i(294, 49), "valley cache": Vector2i(351, S1 + 8), "ravine cache": Vector2i(488, S2 + 8),
		"ravine out": Vector2i(504, S2 - 1), "bonfire3": Vector2i(596, G - 1), "troll": Vector2i(894, G - 1),
		"bonfire4": Vector2i(1124, 31), "gate": Vector2i(1163, C - 1), "tower1": Vector2i(1113, TF - 4), "!tower2": Vector2i(1111, TF - 9), "!sky chest": Vector2i(1110, TF - 14)})
	check_route(Vector2i(488, S2 + 8), {"ravine out east": Vector2i(505, S2 - 1), "ravine out west": Vector2i(474, S2 - 1)})
	check_route(Vector2i(655, G + 5), {"cave pool": Vector2i(685, F + 1), "cave west chest": Vector2i(603, F - 1), "cave east chest": Vector2i(756, F - 1)})
	check_route(Vector2i(603, F - 1), {"cave back west": Vector2i(655, G + 5)})
	check_route(Vector2i(756, F - 1), {"cave back east": Vector2i(655, G + 5)})
	check_route(Vector2i(1233, 49), {"hill chest": Vector2i(1302, 49)})
	check_route(Vector2i(8, 63), {"sky chest (double jump)": Vector2i(1110, TF - 14)}, 6, 7)
	key_door(-1)
	end_level("stage1_forest", 8)


# ================================================================ 第2ステージ：城の入り口へ続く最後の橋 → 閉ざされた門 → 森の草むら → 洞窟 → 秘密の地下道 → 城の中
## ユーザーが決めた流れ（2027-01-02）。場所は4つに分かれていて、調べると移る（level.gd の areas）：
##  橋と城門 0〜127列 ／ 森の草むら 128〜255 ／ 岩の洞窟 256〜543、つづけて 石づくりの地下道と城の中 544〜895
## 絵：草むらと洞窟は tools/art3d/ground3.py、橋と城の中は tools/art3d/castle3.py（どちらも 32列で1枚）
const KEEP_IN := 128       # ここより左と、KEEP_OUT より右は 石づくり（床は平ら、段差は石の階段）
const KEEP_OUT := 544
func build_level_castle() -> void:
	begin_level("Stage2Castle", "castle", "forest", stage_title("castle"), "閉ざされた城", "music_castle", Color(0.56, 0.58, 0.78))
	level_bottom = 112
	var G := 30
	# ---- 1 橋と、城壁の前
	fill(0, G, 127, G + 4)
	for x in range(0, 128):
		floor_y[x] = G
	# ---- 2 森の草むら
	for q in [[128, 136, 30], [136, 152, 31], [152, 168, 30], [168, 180, 29], [180, 192, 28], [192, 206, 29], [206, 220, 30], [220, 236, 31], [236, 256, 30]]:
		fill(q[0], q[2], q[1] - 1, level_bottom)
		for x in range(q[0], q[1]):
			floor_y[x] = q[2]
	# ---- 3 岩の洞窟。[左の列, 右の列, 床の行, 天井までの高さ]
	fill(256, 12, 895, level_bottom)
	for q in [[259, 275, 30, 9], [276, 287, 32, 10], [288, 299, 34, 9], [300, 311, 36, 8], [312, 325, 38, 8], [326, 337, 41, 10], [338, 356, 43, 8],
			[357, 368, 46, 12], [369, 381, 49, 15], [382, 404, 52, 16], [405, 424, 58, 17], [425, 440, 60, 12], [441, 458, 62, 10],      # 大きな ほら
			[459, 474, 62, 8], [475, 488, 64, 8], [489, 500, 66, 11], [501, 510, 78, 22],                                                 # 折り返しの たて穴
			[484, 500, 78, 4], [469, 483, 78, 6], [452, 468, 80, 6], [442, 451, 92, 18],
			[452, 456, 92, 4], [457, 468, 92, 6], [469, 484, 94, 8], [485, 520, 96, 11], [521, 528, 98, 9], [529, 532, 98, 5], [533, 543, 100, 8]]:
		for x in range(q[0], q[1] + 1):        # 天井は でこぼこ
			var up: int = q[3] + (roundi(1.5 * sin(x * 0.31) + 1.1 * sin(x * 0.83 + 1.0)) if q[3] >= 8 and q[3] < 20 else 0)
			room(x, q[2] - up, x, q[2] - 1)
	# たて穴の岩だなは 1つずつ。上り口の真下に 6マスずつで、崖の端につかまって登る（ユーザー 2027-01-02「崖掴まり前提の高さでいいから、この横の段差は必要ない」）
	for q in [[501, 505, 72, 73], [447, 451, 86, 87]]:
		fill(q[0], q[2], q[1], q[3])
	# よじ登って越える岩山（崖つかまりで 5マス）。大きな ほら と、地下道の手前
	fill(376, 44, 380, 48)
	fill(381, 48, 384, 51)
	fill(514, 91, 518, 95)
	room(385, 54, 404, 57)             # 大きな ほらの下の、ひくい横穴（宝）
	room(429, 87, 441, 91)             # たて穴の底の 西のはし（宝）
	# ---- 4 城の秘密の地下道 → 酒蔵 → 詰所 → 大広間 → 塔 → 城門の巻き上げ部屋
	for q in [[544, 607, 100, 8], [608, 614, 97, 10], [615, 621, 94, 10], [622, 671, 91, 9], [672, 678, 88, 11], [679, 685, 85, 11], [686, 735, 82, 9],
			[736, 742, 79, 11], [743, 749, 76, 11], [750, 756, 73, 11], [757, 815, 70, 17], [816, 827, 70, 37],
			[828, 842, 42, 9], [843, 849, 39, 9], [850, 856, 36, 9], [857, 863, 33, 10], [864, 893, 30, 12]]:
		room(q[0], q[2] - q[3], q[1], q[2] - 1)
	for i in 9:                         # 塔：くずれた らせん階段の のこり（3マスずつ 左右に）
		var y := 67 - i * 3
		if i % 2 == 0:
			fill(823, y, 827, y)
		else:
			fill(816, y, 820, y)
	road = [[129, 255]]
	finish_terrain()
	var areas: Array[Rect2] = [Rect2(0, 8 * T, 128 * T, 31 * T), Rect2(128 * T, 6 * T, 128 * T, 33 * T), Rect2(256 * T, 0, 640 * T, 112 * T)]
	level_root.set("areas", areas)
	hidden_wall(-2, 0, -1, G - 1)
	hidden_wall(126, 0, 127, G - 1)
	hidden_wall(128, 0, 129, G)
	hidden_wall(254, 0, 255, G)

	# ---- 空と光：月の夜
	var view := Parallax2D.new()
	view.name = "Castle"
	view.scroll_scale = Vector2.ZERO
	view.follow_viewport = true
	var keep := Sprite2D.new()
	keep.name = "Sprite"
	keep.texture = Art.tex("props/castle_far")
	keep.material = (level_root.get_node("Background/Far/Sprite") as Sprite2D).material
	keep.set_script(load("res://scripts/world/castle_view.gd"))
	keep.set("stops", [[0, 1.05, 330, 250, 1.0], [70, 1.3, 350, 275, 1.0], [126, 1.5, 380, 300, 1.0], [128, 0.7, 120, 150, 0.9], [255, 0.8, 60, 160, 0.9]])
	keep.set("low_from", -2.0)
	keep.set("low_to", -1.0)
	view.add_child(keep)
	var bg := level_root.get_node("Background")
	bg.add_child(view)
	bg.move_child(view, 1)
	var mood := Node.new()
	mood.name = "Mood"
	mood.set_script(load("res://scripts/world/forest_mood.gd"))
	var night := Color(0.46, 0.45, 0.70)
	mood.set("stops", [[0, Color(0.66, 0.66, 0.86), night, 0.45, 0.05], [127, Color(0.66, 0.66, 0.86), night, 0.45, 0.05],
		[129, Color(0.54, 0.60, 0.76), Color(0.40, 0.44, 0.64), 0.55, 0.05], [255, Color(0.50, 0.55, 0.72), Color(0.36, 0.40, 0.60), 0.55, 0.03],
		[257, Color(0.70, 0.68, 0.80), night, 0.0, 0.0], [543, Color(0.70, 0.68, 0.80), night, 0.0, 0.0], [552, Color(0.80, 0.76, 0.84), night, 0.0, 0.0], [896, Color(0.84, 0.80, 0.88), night, 0.0, 0.0]])
	level_root.add_child(mood)

	# ---- かがり火
	bonfire(8, "castle_1", true)
	bonfire_at(454, 61, "castle_2")      # 洞窟や城の中は、上にも地面があるので 行も書く
	bonfire_at(700, 81, "castle_3")

	passage(1.5, G - 1, "back", "forest", "boss_exit", "森へもどる", Color(0.6, 0.6, 0.9))      # 橋の はじまり。絵は無い
	points_group.get_child(-1).set("plain", true)

	# ---- 城門と、横の小道
	gadget("great_gate", 84, G, {"way_id": "gate_out", "target": "gate_in", "outside": true})
	side_way(117.5, G, "wood_a", "wood_b", "横の小道へ入る")
	side_way(132.5, 30, "wood_b", "wood_a", "門の前へもどる")
	side_way(247.5, 30, "cave_a", "cave_b", "洞窟に入る", 14.0)
	side_way(261.5, 30, "cave_b", "cave_a", "外へ出る", 8.0)
	gadget("great_gate", 885, G, {"way_id": "gate_in", "target": "gate_out", "outside": false})
	gadget("gate_winch", 874, G)

	# ---- 壁の照明（松明の火を移すと、ずっと燃える）。はじめから ついているのは ところどころ
	dark_zone(263, 14, 541, 104, Vector4(70, 60, 90, 90), [])
	for q in [[264, 29, true], [284, 31, false], [303, 35, false], [321, 37, false], [341, 42, true], [362, 45, false], [378, 43, false], [388, 51, false], [411, 57, false], [399, 56, false], [433, 59, true],
			[450.5, 61, true], [470, 61, false], [492, 65, false], [503, 77, false], [476, 77, false], [456, 79, true], [446, 91, false], [466, 91, false], [488, 95, false], [502, 95, false], [516, 90, false], [526, 97, false]]:
		wall_lamp(q[0], q[1], q[2])

	# 城の中と橋の たいまつ（柱の かべかけ）
	for q in [[546, 100], [566, 100], [586, 100], [606, 100], [618, 94], [635.5, 91], [658.5, 91], [681, 85], [699.5, 82], [722.5, 82], [745, 76], [760, 70], [814, 70],
			[826.5, 62], [816.5, 52], [838, 42], [853, 36], [868, G], [878.6, G], [891.4, G], [78.8, G - 1], [89.2, G - 1]]:
		put(props_group, "props/torch", q[0] - 0.5, q[1] - 3.2)
	for x in [24, 40, 56]:          # 橋の らんかんの 火
		put(props_group, "props/torch", x - 0.5, G - 2.0)

	# ---- 宝
	chest(270, 29, "sub:torch")        # 洞窟の入口。この先は 松明が いる
	chest(387, 56, "loot:210:iron:3:magic:1")
	chest(431, 90, "loot:260:hardbone:2:iron:2")
	chest(654, 90, "loot:310:leather:3:iron:2")
	chest(713, 81, "loot:360:magic:2:bone:4")
	treasure("souls", 176, 28, 200)
	treasure("souls", 391, 56, 300)
	treasure("souls", 435, 90, 300)
	treasure("souls", 812, 69, 500)

	# ---- 敵：一体ずつ、間をあけて
	foes_at("wolf", [[168, 28]])
	foes_at("spider", [[212, 29]])
	foes_at("bat", [[396, 46], [364, 40], [474, 88], [506, 88]])
	foes_at("centipede", [[348, 42], [478, 77]])
	foes_at("rock_beetle", [[431, 59], [523, 97]])
	foes_at("skeleton", [[379, 43], [402, 51], [418, 57], [510, 95]])
	# 洞窟の仕かけ（ユーザー 2027-01-02「洞窟が少しつまらない。敵の数ももう少し増やしていいかも」）
	ambush(302, 28, 305, 35, [["bat", 308, 32], ["bat", 312, 31], ["bat", 316, 33]], "コウモリの群れだ！")
	ambush(492, 74, 496, 77, [["skeleton", 488, 77], ["skeleton", 501, 77]], "骨が 動きだした！")
	gadget("chase_boulder", 463.5, 62, {"trigger_x": 473.0 * T, "stop_x": 502.0 * T, "high": 100.0})
	for q in [[333, 40], [353, 42], [366, 45], [388, 51], [397, 51], [409, 57], [422, 57], [461, 79], [489, 95], [521, 97]]:      # 天井のつらら石
		var top: int = q[1]
		while not solid.has(Vector2i(q[0], top)):
			top -= 1
		gadget("stone_spike", q[0] + 0.5, top + 1, {"drop": float(q[1] - top) * T})
	var three: Array[String] = ["castle_lamp_502_95", "castle_lamp_516_90", "castle_lamp_526_97"]
	var door := gadget("lamp_door", 531, 98, {"door_id": "castle_lamp_door", "lamps": three})
	col(door, rect_shape(Vector2(36, 84)), Vector2(0, -42))
	foes_at("skeleton", [[574, 99], [600, 99], [650, 90], [726, 81], [783, 69]])
	foes_at("crawler", [[634, 90], [766, 69]])
	foes_at("archer", [[741, 78], [806, 69]])
	foes_at("bat", [[822, 56]])
	foes_at("orc", [[852, 35]])

	hint(77.0, 20, "城門は 閉ざされている\n内側からしか 上げられない")
	hint(112.0, 20, "門の横に 小道がある\n草むらの奥へ 続いている")
	hint(279.5, 28, "この先は まっ暗だ\n松明を 灯して進もう\n壁の照明にも 火を灯せる")
	hint(498.5, 95, "三つの火が そろう時\n岩の扉は 開く")
	for q in [[372.5, 49], [503.5, 72], [508.0, 78]]:          # 崖つかまりの説明（tutor.gd）：はじめて登り返せる崖の所
		var tip := Marker2D.new()
		tip.position = Vector2(q[0] * T, q[1] * T)
		tip.add_to_group("ledge_tips", true)
		tip.name = "LedgeTip%d" % int(q[0])
		points_group.add_child(tip)
	print("castle:")
	check_route(Vector2i(8, 29), {"side path": Vector2i(117, 29)})
	check_route(Vector2i(133, 29), {"cave mouth": Vector2i(247, 29)})
	check_route(Vector2i(262, 29), {"bonfire2": Vector2i(450, 61), "chest west": Vector2i(431, 91), "chest low": Vector2i(387, 57), "passage": Vector2i(560, 99), "bonfire3": Vector2i(700, 81), "hall": Vector2i(790, 69), "winch": Vector2i(874, 29)}, 6)
	end_level("stage2_castle", 4)


## 壁の照明（fire_stand.gd の look = "wall"）。x の列の、床の行 y の上
func wall_lamp(x: int, y: int, lit: bool) -> void:
	var b := StaticBody2D.new()
	b.name = "WallLamp"
	b.set_script(load("res://scripts/world/fire_stand.gd"))
	b.set("stand_id", "%s_lamp_%d_%d" % [level_stage, x, y])
	b.set("start_lit", lit)
	b.set("look", "wall")
	col(b, rect_shape(Vector2(22, 34)), Vector2(0, -44))
	b.position = Vector2(x * T + 8.0, floor_at(x, y) * T)
	props_group.add_child(b, true)


# ================================================================ 第2ステージ：暗いお城
## 前の第2ステージ（ゲームには出ない。作り直す前の形を のこしてある）
func build_level_castle_old() -> void:
	# 作りの考え方：城攻め。城壁の外から、てっぺんの玉座まで ひたすら攻めのぼる。右・左・右と折り返して登る。
	#  1 城の外の戦場（矢の雨・攻城やぐら）→ 2 城壁の上（大弓）→ 3 火の樽がころがる大階段 → かがり火
	#  → 4 シャンデリアの大広間（寄り道：酒蔵）→ 5 本だなの書庫を登る → かがり火 → 6 夕日の屋根（左へ）→ 7 歯車の塔 → 8 王の間の前 → ボス
	begin_level("Stage2Castle", "castle", "castle", stage_title("castle"), "暗いお城", "music_castle", Color(0.74, 0.70, 0.84))
	level_bottom = 162
	fill(0, 0, 235, level_bottom)
	# 1 城の外の戦場
	carve(2, 60, 71, 155)
	# 2 城壁の上
	carve(72, 60, 103, 141)
	fill(80, 141, 81, 141)
	# 3 大階段
	for x in range(104, 140):
		carve(x, 98, x, 141 - int((x - 104) / 6.0) * 3)
	carve(140, 98, 145, 123)
	# 4 大広間と 酒蔵
	room(146, 118, 147, 123)
	room(148, 106, 201, 123)
	fill(170, 122, 186, 123)
	fill(174, 119, 182, 121)
	room(202, 116, 203, 123)
	room(160, 129, 200, 136)
	room(196, 124, 198, 128)
	# 5 書庫（上へ）
	room(204, 59, 231, 123)
	room(202, 61, 203, 64)
	fill(204, 65, 210, 66)
	# 6 屋根の上（外。右から左へ 登っていく）
	carve(140, 36, 201, 69)
	for f in [[184, 201, 65], [178, 183, 68], [165, 177, 60], [160, 164, 64], [149, 159, 55], [145, 148, 59], [140, 144, 48]]:      # [左, 右, 床の行]
		fill(f[0], f[2], f[1], 69)
	# 7 歯車の塔
	room(121, 25, 137, 55)
	room(138, 44, 139, 47)
	room(138, 26, 139, 29)
	# 8 王の間の前 → ボス
	room(140, 14, 171, 29)
	boss_room_carve(172, 30)
	key_wall(163, 14, 30)
	finish_terrain()

	# ---- 1 戦場：矢の雨と、攻城やぐら
	plat(18, 22, 153)
	plat(28, 32, 153)
	for x in [20, 30]:
		sprite(props_group, "shelter", Vector2(x * T + 8.0, 153 * T + 21), -4, "Shelter")
	gadget("arrow_volley", 13, 100, {"size": Vector2(58 * T, 57 * T)})
	for x in range(46, 69, 4):
		spikes(x, 156)
	gadget("siege_tower", 38, 156, {"travel": 484.0})
	for y in [153, 150, 147, 144]:
		for x in range(36, 41):
			stand_extra[Vector2i(x, y)] = true
	for x in range(35, 72):
		stand_extra[Vector2i(x, 141)] = true
	# ---- 2・3 大弓と、火の樽
	gadget("ballista", 100, 142, {"ballista_id": "castle_ballista"})
	gadget("snowball", 138, 124, {"look": "barrel_roll", "speed": -120.0, "travel": 555.0, "every": 3.0, "range_y": 330.0, "range_x": 640.0})

	# ---- 足場
	plat(156, 162, 118)
	plat(189, 197, 116)
	plat(196, 198, 127)
	plat(192, 198, 132)
	cracked(196, 124)
	# 書庫：本だなの上を登っていく
	for s in [[208, 211, 118], [214, 216, 113], [219, 224, 108], [226, 231, 103], [218, 223, 98], [207, 213, 93], [204, 206, 88], [215, 220, 78], [222, 231, 73], [212, 217, 69]]:
		plat(s[0], s[1], s[2])
	mover(208.0, 84, Vector2(144, 0), 6.0)
	for x in range(207, 219):
		stand_extra[Vector2i(x, 84)] = true
	for s in [[208, 118, 6, true], [220, 108, 16, true], [227, 103, 21, true], [209, 93, 8, false], [216, 78, 4, false]]:
		shelf(s[0], s[1], s[2], s[3])
	# 屋根：くずれる足場
	for c in [[180, 63], [162, 57], [146, 52]]:
		crumble(c[0] + 0.5, c[1])
		for k in 2:
			stand_extra[Vector2i(c[0] + k, c[1])] = true
	spikes(181, 68)
	spikes(162, 64)
	# 塔：歯車に乗って登る
	wheel("gear_big", 126.5, 48.0, 62.0, 4, 13.0)
	wheel("gear_small", 131.5, 35.5, 46.0, 3, -9.0)
	for y in range(44, 53, 2):
		for x in [123, 130]:
			stand_extra[Vector2i(x, y)] = true
	for y in range(33, 39, 2):
		stand_extra[Vector2i(134, y)] = true
		stand_extra[Vector2i(129, y)] = true
	plat(121, 124, 40)
	plat(121, 126, 30)
	plat(135, 137, 48)
	plat(135, 137, 30)

	# ---- 窓とくずれた壁（外の夕日が見える）
	for x in [152, 164, 191]:
		opening("window_big", x, 111)
	opening("wall_hole", 216, 61)
	opening("window_big", 219, 82)
	opening("window_tall", 227, 90)
	opening("window_tall", 216, 114)
	opening("window_tall", 206, 97)
	opening("window_clock", 124, 26)
	for x in [146, 155]:
		opening("window_big", x, 19)
	opening("wall_hole", 182, 20)
	opening("window_big", 200, 18)
	opening("window_big", 209, 18)

	# ---- 柱
	for x in [150, 160, 172, 184, 196]:
		column(x, 106, floor_at(x, 108))
	for x in [142, 151, 160, 168]:
		column(x, 14, 30)

	# ---- 飾り
	put(props_group, "props/throne", 214, 30)
	for x in [155, 169, 187, 199]:
		put(props_group, "props/banner", x, 109)
	for x in [144, 158]:
		put(props_group, "props/banner", x, 17)
	for x in [177, 195, 219]:
		put(props_group, "props/banner", x, 18)
	deco_at("statue", [[210, 28], [219, 28]])
	deco_at("armor", [[158, 122], [199, 122], [206, 122], [144, 28], [159, 28]])
	deco_at("barrel", [[12, 155], [21, 155], [41, 155], [168, 135], [170, 135], [185, 135], [187, 135], [198, 135], [141, 123], [96, 140]])
	deco_at("crate", [[19, 155], [31, 155], [166, 135], [182, 135], [94, 140], [212, 122]])
	deco_at("cross", [[15, 155], [25, 155], [35, 155]])
	deco_at("rubble", [[24, 155], [43, 155], [90, 140], [112, 136], [128, 128], [153, 122], [189, 122], [190, 63], [173, 58], [151, 53], [183, 28], [177, 135], [128, 54]])
	deco_at("skulls", [[17, 155], [33, 155], [84, 140], [174, 135], [198, 28], [132, 54], [168, 58]])
	deco_at("candle", [[212, 28], [216, 28], [215, 112], [222, 107], [229, 102], [221, 97], [210, 92], [218, 77], [228, 72], [148, 28]])
	torches([[156, 121], [168, 118], [176, 115], [201, 120], [207, 120], [225, 120], [230, 81], [206, 71], [163, 133], [180, 133], [194, 133], [136, 44], [136, 27], [122, 53], [149, 26], [157, 26], [177, 26], [194, 26], [219, 26]])
	for r in [[73, 103, 142], [184, 201, 65], [165, 177, 60], [149, 159, 55]]:      # のこぎり形の低いかべ
		var mx: float = r[0] + 0.5
		while mx < r[1]:
			if absf(mx - 80.5) > 1.5:
				put(props_group, "props/merlon", mx, r[2])
			mx += 3.0
	for x in [166, 178, 190]:
		put(props_group, "props/chain", x, 129)

	# ---- シャンデリア [中心の列, 天井, 下の段（床）, 止め具の列, 止め具を探す行]
	chandelier(164, 106, 111, 124, 152, 122)
	chandelier(178, 106, 109, 119, 190, 114)

	# ---- かがり火・宝物・出口
	bonfire_at(8, 155, "castle_gate", true)
	bonfire_at(143, 123, "castle_wall")
	bonfire_at(225, 72, "castle_stairs")
	bonfire_at(169, 28, "castle_top")
	boss_room(172, 30, "boss_ash_king", "ash_king", "castle", next_path("castle"))
	(points_group.get_node("BonfireBoss") as Node2D).set("bonfire_id", "castle_throne")
	treasure("flask", 229, 101)
	points_group.get_child(-1).set("pickup_id", "castle_flask_148_66")      # 前の場所の名前のまま（古いセーブで 2つ目が取れないように）
	chest(231, 101, "sub:knife")
	treasure("souls", 163, 135, 500)
	treasure("souls", 167, 58, 500)
	treasure("souls", 30, 155, 200)
	passage(4, 155, "back", "forest", "boss_exit", "枯れ森へ戻る", Color(0.6, 1.0, 0.6))
	chest(123, 28, "loot:700:steel:2:magic:2")
	chest(161, 135, "loot:500:iron:4:hide:3")

	# ---- 敵（場面ごとに役目をもたせる）
	# 1 戦場
	foes_at("soldier", [[24, 155], [33, 155]])
	foes_at("archer", [[76, 140]])
	fliers("bat", [[55, 136]])
	# 2 城壁と 大階段
	foes_at("soldier", [[86, 140], [94, 140]])
	foes_at("soldier", [[120, 132]])
	foes_at("archer", [[133, 126]])
	# 4 大広間：シャンデリアの下に2体。段の上に重い騎士。上の席から弓
	foes_at("soldier", [[162, 122], [166, 122]])
	foes_at("heavy_knight", [[178, 117]], true)
	foes_at("archer", [[194, 114]])
	foes_at("assassin", [[199, 122]])
	# 酒蔵
	foes_at("crawler", [[170, 135], [178, 135], [186, 135]])
	# 5 書庫：高い所の弓と、本だなのかげの待ちぶせ
	foes_at("archer", [[222, 106], [208, 91]])
	foes_at("soldier", [[214, 122]])
	foes_at("mage", [[222, 122]])
	ambush(218, 93, 223, 97, [["headless", 222, 96]], "本だなの かげだ！")
	fliers("bat", [[216, 101], [224, 87]])
	# 6 屋根：せまい足場を弓がねらう
	foes_at("soldier", [[190, 63], [155, 53]])
	foes_at("archer", [[172, 58], [151, 53]])
	fliers("bat", [[182, 56], [161, 50]])
	# 7 塔：死神
	fliers("reaper", [[130, 42]])
	# 8 王の間の前：重い騎士に近づくと、よろいの かざりが動きだす
	key_foe("heavy_knight", 156, 28, true)      # 鍵を持つ敵
	ambush(147, 23, 152, 29, [["soldier", 144, 28], ["soldier", 157, 28]], "よろいが 動いた！")

	hint(13.0, 148.4, "角笛が鳴ると 矢の雨が降る\n屋根の下に かくれるか 盾で受ける")
	hint(33.0, 148.4, "攻城やぐらの てっぺんに乗ると\n城壁まで 進んでいく")
	hint(74.0, 134.4, "大弓の矢は とびこえる\n近づいて 剣で こわせる")
	hint(103.0, 134.0, "火の樽は とびこえるか\n剣で くだく")
	hint(149.0, 116.4, "くさりの止め具を たたくと\nシャンデリアが 落ちる")
	hint(205.0, 116.4, "書庫の上から 屋根へ出られる")
	hint(192.0, 57.4, "足場は くずれる\n止まらずに とぼう")
	hint(139.0, 40.4, "歯車に 乗って\n塔の上へ")

	# ---- 天気：外だけ、夕日の明るさと、風にまう枯れ葉
	weather("leaves", [[0, 60, 145, 157], [138, 36, 202, 70]], Color(1.0, 0.86, 0.78), -70.0, 46)

	print("castle:")
	check_route(Vector2i(6, 155), {"tower top": Vector2i(38, 141), "wall": Vector2i(90, 141), "bonfire wall": Vector2i(143, 123), "hall right": Vector2i(200, 123), "cleat 1": Vector2i(152, 123), "cleat 2": Vector2i(191, 115), "library": Vector2i(210, 123),
		"bonfire2": Vector2i(225, 72), "knife": Vector2i(229, 102), "roof": Vector2i(170, 59), "gear tower": Vector2i(136, 47), "tower chest": Vector2i(123, 29), "gate": Vector2i(150, 29)}, 6, 7)
	check_route(Vector2i(165, 136), {"back up from cellar": Vector2i(194, 123)}, 6, 7)
	check_route(Vector2i(180, 67), {"pit1 out": Vector2i(170, 59)}, 6, 7)
	check_route(Vector2i(161, 63), {"pit2 out": Vector2i(152, 54)}, 6, 7)
	check_route(Vector2i(146, 58), {"pit3 out": Vector2i(142, 47)}, 6, 7)
	key_door(-1)
	end_level("stage2_castle_old", 6, 155)


# ================================================================ 第3ステージ：地下牢と水路
## 下へ下へと降りていくステージ。5つの階を、たて穴でつなぐ
func build_level_dungeon() -> void:
	# 作りの考え方：まん中の大空洞は、はじめ水でいっぱい。水門のレバーで水をぬくたびに、下の入口があらわれる。
	#  1 入口の牢 → 泳いで東へ → 2 東の牢（レバー1：水がへる）→ 3 西の沈んだ広間（レバー2：底まで へる。かがり火へ近道）
	#  → 4 底の牢（鍵を持つ獄卒）→ 5 いかだに乗って レバー3：水がせり上がり、てっぺんまで のぼる → 鍵の扉 → ボス
	begin_level("Stage3Dungeon", "dungeon", "dungeon", stage_title("dungeon"), "地下牢と水路", "music_dungeon", Color(0.62, 0.74, 0.78))
	level_bottom = 132
	fill(0, 0, 193, level_bottom)
	# 1 入口の牢
	room(2, 40, 59, 50)
	fill(24, 48, 34, 50)
	# 大空洞。奥の壁をはらないので、遠くの水道橋と沈んだ町が見える
	carve(60, 4, 118, 119)
	for f in [[66, 70, 73], [100, 65, 107], [72, 97, 77]]:      # 宙にのこった石の島 [左, 行, 右]
		fill(f[0], f[1], f[2], f[1] + 1)
	fill(60, 114, 69, 119)
	fill(108, 114, 118, 119)
	fill(78, 114, 81, 119)
	# 2 東の牢
	room(119, 40, 160, 50)
	doorway(119, 40, 51)
	room(138, 51, 140, 53)
	room(130, 54, 152, 61)
	# 3 西の沈んだ広間と、入口の牢へもどるたて穴
	room(4, 74, 59, 85)
	fill(58, 74, 59, 81)
	fill(26, 83, 38, 85)
	room(10, 51, 18, 73)
	# 4 底の牢
	room(119, 102, 166, 113)
	fill(119, 102, 120, 109)
	room(150, 98, 166, 101)
	# 5 てっぺん → ボスの前
	room(119, 14, 139, 23)
	boss_room_carve(140, 24)
	key_wall(128, 14, 24)
	for y in [53, 88, 116]:                 # 水面（泳いで渡れる）
		for x in range(60, 119):
			if not solid.has(Vector2i(x, y)):
				stand_extra[Vector2i(x, y)] = true
	for y in range(26, 116, 5):             # いかだで のぼる道（さいごは 水面を泳いで岸へ）
		for x in range(83, 119 if y == 26 else 95):
			stand_extra[Vector2i(x, y)] = true
	finish_terrain()

	# ---- 水と、その仕かけ
	pool("deep_water", 60, 118, 53, 67)
	var water := hazards_group.get_child(hazards_group.get_child_count() - 1)
	var lv := gadget("water_level", 60, 0, {"levels": [53.0 * T, 88.0 * T, 116.0 * T] as Array[float], "raised": 26.0 * T, "bottom": 120.0 * T, "width": 59.0 * T, "stage": "dungeon",
		"gates": [Vector3(-8, 86 * T, 0), Vector3(59.0 * T + 8, 114 * T, 0), Vector3(-8, 51 * T, 0), Vector3(59.0 * T + 8, 51 * T, 0)] as Array[Vector3]})
	lv.set("water", lv.get_path_to(water))
	gadget("raft", 89, 53, {"width": 144.0})
	for l in [[156, 51, 1, "大空洞の 水が ひいていく"], [7, 86, 2, "水が 底まで ひいていく"], [79.5, 114, 0, "水が せり上がる！"]]:
		var c := _hit_box("WaterLever", "water_lever", "cleat")
		c.position = Vector2(l[0] * T + 8.0, l[1] * T)
		c.set("step", l[2])
		c.set("text", l[3])
		c.set("stage", "dungeon")
		hazards_group.add_child(c, true)
	waterfall(66, 4, 120, 4)
	waterfall(97, 4, 120, 5)
	waterfall(112, 4, 114, 2.5)
	waterfall(146, 40, 51, 2, -17)
	waterfall(48, 74, 86, 3, -17)
	waterfall(20, 74, 86, 2, -17)
	waterfall(136, 102, 114, 3, -17)

	# ---- 足場
	for s in [[114, 118, 55], [108, 112, 59], [112, 116, 62], [108, 112, 69], [113, 118, 73], [107, 111, 77], [112, 117, 81], [106, 110, 85]]:      # 東の岸をくだる道
		plat(s[0], s[1], s[2])
	for s in [[60, 64, 90], [66, 70, 94], [60, 64, 101], [66, 70, 105], [60, 64, 109]]:      # 西の岸をくだる道
		plat(s[0], s[1], s[2])
	plat(74, 78, 46)
	plat(100, 104, 46)
	plat(73, 77, 36)
	plat(101, 105, 32)
	cracked(138, 51)
	plat(144, 147, 59)
	plat(137, 142, 56)
	trapdoor(12, 51, "short")
	zigzag(10, 18, 54, 86, 4)
	lever(11, 59, "short")
	plat(10, 13, 59)
	for x in [42, 44, 46]:
		spikes(x, 86)
	crumble(43.5, 82)
	crumble(47.0, 81)
	for x in range(42, 49):
		stand_extra[Vector2i(x, 82)] = true
	plat(152, 155, 109)
	plat(157, 160, 105)

	# ---- 外（大空洞）が見える窓とくずれた壁
	for o in [["window_tall", 40, 41], ["wall_hole", 46, 42], ["wall_hole", 122, 42], ["window_tall", 143, 41], ["wall_hole", 28, 75], ["window_tall", 43, 75], ["wall_hole", 126, 103], ["wall_hole", 142, 103], ["wall_hole", 121, 15], ["window_big", 160, 10], ["window_big", 177, 10]]:
		opening(o[0], o[1], o[2])

	# ---- 柱・飾り
	for c in [[6, 40, 51], [20, 40, 51], [38, 40, 51], [55, 40, 51], [124, 40, 51], [152, 40, 51], [23, 74, 86], [40, 74, 86], [55, 74, 86], [123, 102, 114], [140, 102, 114], [126, 14, 24], [137, 14, 24], [73, 72, 97], [106, 67, 120]]:
		column(c[0], c[1], c[2])
	for c in [[26, 48], [30, 48], [44, 51], [132, 51], [48, 86], [130, 114], [146, 114], [132, 62], [146, 62]]:
		cell_bars(c[0], c[1])
	for c in [[18, 40], [35, 40], [128, 40], [150, 40], [36, 74], [52, 74], [134, 102], [160, 98], [90, 4], [80, 4]]:
		put(props_group, "props/cage", c[0], c[1])
	for c in [[23, 40], [48, 40], [136, 40], [26, 74], [46, 74], [128, 102], [148, 102], [133, 14], [104, 4]]:
		put(props_group, "props/chain", c[0], c[1])
	hang("stalactite", [[64, 4], [76, 4], [86, 4], [94, 4], [108, 4], [116, 4], [69, 72], [104, 67], [32, 74], [138, 102]])
	hang("stalactite_s", [[61, 4], [72, 4], [83, 4], [100, 4], [112, 4], [66, 72], [101, 67], [75, 99], [145, 54], [124, 14]])
	hang("moss", [[67, 72], [72, 72], [102, 67], [106, 67], [73, 99], [76, 99], [8, 40], [44, 40], [140, 40], [156, 40], [16, 74], [50, 74], [130, 102], [154, 98], [130, 14]])
	deco_at("skulls", [[22, 49], [31, 46], [46, 49], [130, 49], [150, 49], [24, 84], [52, 84], [128, 112], [148, 112], [63, 112], [134, 60]])
	deco_at("rubble", [[43, 49], [57, 49], [122, 49], [70, 68], [103, 63], [66, 112], [112, 112], [34, 81], [54, 84], [138, 112], [121, 22]])
	deco_at("barrel", [[127, 49], [159, 49], [125, 112], [131, 22]])
	deco_at("crate", [[128, 49], [126, 112], [150, 60], [132, 22]])
	torches([[13, 48], [22, 48], [37, 45], [50, 48], [57, 47], [121, 47], [134, 48], [149, 48], [159, 47], [133, 57], [149, 57], [8, 82], [22, 82], [39, 80], [53, 82], [16, 70], [12, 62], [122, 110], [134, 110], [149, 110], [163, 110], [120, 20], [125, 20], [136, 20]])

	# ---- かがり火・宝物・出口
	passage(3, 49, "back", "castle", "boss_exit", "お城へ戻る", Color(0.6, 1.0, 0.6))
	bonfire_at(8, 49, "dungeon_1", true)
	bonfire_at(126, 49, "dungeon_2")
	bonfire_at(124, 112, "dungeon_3")
	bonfire_at(134, 22, "dungeon_4")
	boss_room(140, 24, "boss_warden", "drowned_warden", "dungeon", next_path("dungeon"))
	treasure("souls", 30, 46, 300)
	treasure("souls", 70, 68, 500)
	treasure("souls", 104, 63, 500)
	treasure("souls", 32, 81, 400)
	treasure("souls", 145, 60, 600)
	treasure("souls", 76, 95, 800)
	chest(150, 60, "spell:fire_ball")
	chest(132, 60, "sub:bomb")
	chest(164, 99, "loot:900:steel:3:spirit:1")
	plat(162, 166, 101)

	# ---- 敵（場面ごとに役目をもたせる）
	foes_at("crawler", [[20, 49], [30, 46]])
	foes_at("soldier", [[38, 49]])
	ambush(39, 41, 46, 50, [["crawler", 35, 49], ["soldier", 49, 49]], "おりが 開いた！")
	fliers("bat", [[70, 44]])
	foes_at("archer", [[102, 44]])
	fliers("gazer", [[89, 38]])
	foes_at("soldier", [[130, 49]])
	foes_at("nurse", [[146, 49]])
	foes_at("jailer", [[142, 49]])
	foes_at("bloated", [[142, 60]])
	fliers("gazer", [[92, 74]])
	fliers("bat", [[104, 72]])
	foes_at("hand", [[51, 84], [18, 84]])
	foes_at("fishman", [[40, 84]])
	foes_at("fishman", [[32, 81]], true)
	foes_at("mage", [[22, 84]])
	fliers("bat", [[14, 66]])
	foes_at("fishman", [[64, 113]])
	foes_at("troll", [[133, 112]])
	foes_at("crawler", [[143, 112], [148, 112]])
	key_foe("jailer", 157, 112, true)      # 鍵を持つ敵
	fliers("bat", [[80, 88], [96, 60], [84, 18]])
	fliers("reaper", [[98, 26]])

	hint(17.0, 42.5, "高い段は\n二段ジャンプ（空中で↑）")
	hint(52.0, 42.6, "泳いで 東へ渡る\nレバーで 水の高さが変わる")
	hint(134.0, 42.6, "ひびの床は\n落下斬り（空中でS）で くだく")
	hint(154.0, 42.6, "レバーで 水をぬくと\n西の水門が あらわれる")
	hint(12.0, 77.6, "左のレバーで 底まで水をぬく\n上のレバーは 入口への近道")
	hint(116.0, 105.6, "柱のレバーで 水がせり上がる\nいかだに のって てっぺんへ")

	# ---- 天気：大空洞だけ、地上のわれ目から 雨がふりこむ
	weather("rain", [[60, 0, 118, 119]], Color(0.92, 1.02, 1.04), -30.0, 70)

	print("dungeon:")
	check_route(Vector2i(5, 50), {"east cell": Vector2i(126, 50), "lever1": Vector2i(156, 50), "west hall": Vector2i(52, 85), "lever2": Vector2i(8, 85), "short lever": Vector2i(11, 58), "bonfire3": Vector2i(124, 113), "chest": Vector2i(164, 100),
		"lever3": Vector2i(80, 113), "fire ball": Vector2i(150, 61), "bonfire4": Vector2i(134, 23), "gate": Vector2i(139, 23), "high step": Vector2i(30, 47)}, 6, 7)
	check_route(Vector2i(140, 61), {"cellar to cell": Vector2i(142, 50)}, 6, 7)
	key_door(-1)
	end_level("stage3_dungeon", 6, 49)


# ================================================================ 第4ステージ：灰の大聖堂
func build_level_cathedral() -> void:
	# 作りの考え方：まん中の大広間から、左右の塔へ。両方の鐘を鳴らすと 祭壇が動き、屋根の上のボスへ運んでくれる。塔はどちらから登ってもよい。
	#  1 前庭（外）→ 2 時計塔の足もとを通って 大広間（ばら窓・シャンデリア・大穴・祭壇）
	#  → 左：3 時計塔（歯車・ゆれる刃 → 鐘）／右：4 雷の外壁を登る（雷・せまい張り出し → 鐘 → 塔の中を おりて戻る）
	#  → 5 祭壇で屋根へ → 6 屋根の上（鍵の番人）→ ボス。寄り道：地下墓所
	begin_level("Stage4Cathedral", "cathedral", "cathedral", stage_title("cathedral"), "灰の大聖堂", "music_cathedral", Color(0.70, 0.68, 0.84))
	level_bottom = 125
	fill(0, 0, 205, level_bottom)
	# 1 前庭（外）
	carve(2, 30, 31, 111)
	room(32, 104, 33, 111)
	# 3 時計塔
	room(34, 38, 56, 111)
	fill(34, 50, 44, 51)
	fill(48, 62, 56, 63)
	fill(34, 76, 43, 77)
	fill(48, 88, 56, 89)
	# 2 大広間
	room(57, 92, 144, 111)
	doorway(58, 92, 112)
	room(118, 112, 127, level_bottom)      # 底なしの穴（落ちると やられる）
	fill(94, 110, 105, 111)              # 祭壇の段
	# 祭壇の通り道
	room(97, 26, 102, 91)
	# 寄り道：地下墓所（ひびの床の下）
	room(68, 114, 94, 119)
	room(76, 112, 78, 113)
	# 4 右の塔と、雷の外壁
	room(145, 106, 166, 111)
	room(148, 38, 164, 105)
	room(165, 43, 166, 51)
	fill(152, 52, 166, 53)
	carve(167, 30, 197, 111)
	for f in [[180, 106, 186], [190, 101, 197], [178, 96, 184], [167, 91, 172], [177, 86, 183], [189, 81, 197], [178, 76, 183], [167, 71, 172], [178, 66, 184], [189, 61, 197], [176, 56, 182], [167, 52, 171]]:      # 石の張り出し
		fill(f[0], f[1], f[2], f[1] + 1)
	# 6 屋根の上（外）
	carve(62, 2, 203, 25)
	key_wall(146, 0, 26)
	finish_terrain()

	# ---- 足場と仕かけ
	# 時計塔：歯車 → 刃の下を通る石の段 → 歯車 → 鐘
	for s in [[34, 39, 107], [47, 53, 103], [36, 43, 99], [45, 50, 95], [42, 46, 91]]:
		plat(s[0], s[1], s[2])
	plat(34, 40, 84)
	plat(44, 47, 80)
	wheel("gear_big", 51.5, 69.5, 50.0, 4, 11.0)
	for y in range(64, 77, 3):
		stand_extra[Vector2i(48, y)] = true
		stand_extra[Vector2i(54, y)] = true
	plat(45, 47, 72)
	plat(45, 47, 67)
	plat(34, 38, 58)
	plat(41, 47, 55)
	for w in [[40.5, 53, 0.0, 112.0], [52.0, 78, 0.0, 128.0], [38.5, 63, 0.35, 190.0], [40.0, 40, 0.5, 134.0]]:
		if w[0] != 40.5:
			gadget("pendulum", w[0], w[1], {"length": w[3], "phase": w[2]})
	hint(35.0, 102.4, "ゆれる刃は 通りすぎてから\n下を ぬける")
	var b1 := gadget("great_bell", 36.5, 48, {"bell_id": "cathedral_bell_west", "group": "cathedral_bell_"})
	b1.z_index = 1
	# 大広間
	plat(62, 67, 107)
	plat(84, 89, 106)
	plat(90, 94, 116)
	plat(76, 78, 116)
	cracked(76, 112)
	chandelier(71, 92, 97, 112, 64, 105)
	chandelier(135, 92, 97, 112, 141, 110)
	gadget("altar_lift", 100, 110, {"travel": 84.0 * T, "group": "cathedral_bell_"})
	for y in range(26, 112, 4):
		for x in range(97, 103):
			stand_extra[Vector2i(x, y)] = true
	# 右の塔（鐘のある上の間から、中を おりて戻る）
	gadget("great_bell", 161, 50, {"bell_id": "cathedral_bell_east", "group": "cathedral_bell_"})
	for y in [62, 74, 86, 97]:
		plat(148, 153, y)
	for y in [68, 80, 92]:
		plat(159, 164, y)
	gadget("lightning", 167, 30, {"size": Vector2(31 * T, 82 * T)})

	# ---- 窓（外は雷雨）
	opening("rose", 80, 94)
	for x in [60, 74, 90, 108, 130]:
		opening("stained_tall", x, 94)
	opening("window_clock", 46, 39)
	for o in [["window_tall", 36, 86], ["window_tall", 50, 78], ["window_tall", 39, 64], ["window_tall", 53, 53], ["window_tall", 154, 98], ["window_tall", 154, 84], ["window_tall", 154, 70], ["window_tall", 154, 56], ["window_tall", 153, 40]]:
		opening(o[0], o[1], o[2])

	# ---- 柱
	for x in [61, 70, 79, 88, 107, 116, 129, 138]:
		column(x, 92, 112)
	for x in [70, 82]:
		column(x, 114, 120)
	column(94, 92, 110)
	column(105, 92, 110)
	column(151, 38, 52)
	for r in [[57, 66], [68, 76], [78, 86], [88, 96], [98, 106], [108, 112]]:      # 外壁の ささえ柱
		column(179, r[0], r[1])
		column(182, r[0], r[1])

	# ---- 飾り
	sprite(props_group, "organ", Vector2(100 * T, 110 * T - 72), -14, "Organ")
	for x in [66, 73, 90, 132]:
		sprite(props_group, "pew", Vector2(x * T, 112 * T - 14), -5, "Pew")
	for c in [[6, 112], [32, 112], [196, 101], [182, 96], [195, 81], [168, 71], [193, 61], [180, 56], [70, 26], [88, 26], [116, 26], [138, 26], [200, 26]]:
		sprite(props_group, "gargoyle", Vector2(c[0] * T, c[1] * T - 22), -5, "Gargoyle").flip_h = c[0] % 4 == 0
	for x in [66, 84, 112, 134]:
		put(props_group, "props/banner", x, 93)
	for c in [[36, 38], [54, 38], [58, 92], [120, 92], [126, 92], [164, 38], [149, 54], [97, 27], [102, 27]]:
		put(props_group, "props/chain", c[0], c[1])
	deco_at("statue", [[92, 110], [108, 110], [140, 110], [147, 110], [164, 110], [156, 50]])
	deco_at("candle", [[64, 105], [86, 104], [95, 108], [104, 108], [72, 118], [80, 118], [92, 118], [84, 118], [130, 110], [144, 110], [158, 50], [110, 24], [130, 24]])
	deco_at("rubble", [[12, 111], [26, 111], [68, 110], [130, 110], [161, 110], [172, 110], [196, 110], [84, 24], [124, 24]])
	deco_at("skulls", [[20, 111], [74, 118], [86, 118], [180, 110], [52, 87], [36, 75]])
	put(props_group, "props/throne", 194, 26)
	for x in range(63, 145, 3):
		if x < 94 or x > 104:
			put(props_group, "props/merlon", x + 0.5, 26)
	for x in range(150, 203, 3):
		put(props_group, "props/merlon", x + 0.5, 26)
	torches([[31, 108], [45, 108], [55, 108], [55, 100], [35, 95], [55, 85], [35, 80], [44, 73], [55, 59], [35, 55], [44, 47], [54, 45], [60, 108], [76, 108], [92, 108], [107, 108], [116, 108], [129, 108], [143, 108], [76, 117], [88, 117], [150, 109], [163, 109], [163, 94], [149, 88], [163, 76], [149, 64], [150, 48], [163, 47], [97, 78], [102, 64], [97, 50], [102, 36], [144, 23], [148, 23]])

	# ---- かがり火・宝物・出口
	bonfire_at(26, 110, "cathedral_1", true)
	bonfire_at(110, 110, "cathedral_2")
	bonfire_at(149, 24, "cathedral_3")
	boss_room(152, 26, "boss_bishop", "bell_bishop", "cathedral", next_path("cathedral"), false)
	treasure("souls", 36, 98, 600)
	chest(37, 75, "sub:torch")
	treasure("souls", 93, 114, 700)
	treasure("souls", 195, 100, 600)
	treasure("souls", 181, 55, 1000)
	passage(4, 110, "back", "dungeon", "boss_exit", "地下牢へ戻る", Color(0.6, 1.0, 0.6))
	chest(69, 118, "loot:1200:spirit:2:ember:1")

	# ---- 敵（場面ごとに役目をもたせる）
	foes_at("soldier", [[16, 110]])
	# 2 大広間：祈る骸骨の上にシャンデリア
	foes_at("skeleton", [[70, 110], [73, 110]])
	foes_at("nurse", [[82, 110]])
	foes_at("paladin", [[90, 110]])
	foes_at("skeleton", [[133, 110], [136, 110]])
	foes_at("priest", [[131, 110]])
	fliers("bat", [[122, 100]])
	# 寄り道の墓所
	foes_at("summoner", [[80, 118]])
	# 3 時計塔
	fliers("bat", [[45, 96], [46, 70]])
	foes_at("skeleton", [[52, 87]])
	foes_at("headless", [[40, 75]])
	foes_at("mage", [[52, 61]])
	foes_at("assassin", [[41, 49]])
	# 4 右の塔と外壁
	foes_at("soldier", [[158, 110]])
	fliers("gazer", [[174, 92], [186, 70]])
	fliers("bat", [[176, 80], [184, 58]])
	foes_at("archer", [[193, 80]])
	foes_at("paladin", [[157, 51]])
	# 6 屋根
	foes_at("priest", [[122, 24]])
	fliers("gazer", [[112, 18]])
	foes_at("archer", [[80, 24]])
	key_foe("paladin", 132, 24, true)      # 鍵を持つ敵

	dark_zone(68, 113, 95, 121, Vector4(16, 16, 60, 40), [[75, 118, true], [71, 118, false], [91, 118, false]])
	hint(81.0, 114.6, "真っ暗な所は 松明で照らす\n灯す間は MPがへる")
	hint(112.5, 104.4, "大穴は 二段ジャンプのあと\n空中でD（空中ダッシュ）")
	hint(60.0, 104.4, "左右の塔の 鐘を2つ鳴らすと\nまん中の祭壇が 動きだす")
	hint(79.5, 104.4, "盾の騎士は 正面に強い\n強攻撃（S）か 背後から")
	hint(170.0, 104.4, "地面が 青白く光ったら\nそこに 雷が落ちる")
	hint(43.0, 103.4, "上の鐘まで 登って\n剣で 鳴らす")

	# ---- 天気：外は雷雨
	weather("rain", [[0, 0, 33, 112], [167, 27, 198, 112], [57, 0, 205, 26]], Color(0.80, 0.84, 1.0), -120.0, 300, true)

	print("cathedral:")
	check_route(Vector2i(5, 111), {"altar": Vector2i(95, 109), "bonfire2": Vector2i(112, 111), "west bell": Vector2i(38, 49), "torch": Vector2i(37, 75), "east base": Vector2i(160, 111), "east bell": Vector2i(161, 51), "roof": Vector2i(120, 25),
		"crypt": Vector2i(69, 119)}, 6, 11)
	check_route(Vector2i(72, 119), {"back up from crypt": Vector2i(82, 111)}, 6, 7)
	check_route(Vector2i(161, 51), {"down from east bell": Vector2i(150, 111)}, 6, 7)
	key_door(-1)
	end_level("stage4_cathedral", 24, 110)


# ================================================================ 第5ステージ：溶鉱の鍛冶場
## 降りて、溶岩の湖をわたり、また登る
func furnace(x: float, fl: int) -> void:      # 大きな炉（奥の飾り）
	sprite(props_group, "furnace", Vector2(x * T, fl * T - 56), -12, "Furnace")
	light(props_group, Vector2(x * T, fl * T - 40), Color(1.0, 0.5, 0.2), 1.0, 2.0).name = "FurnaceLight"


## scripts/world/ の仕かけを1つ置く（形や絵は、そのスクリプトが自分で作る）。(x, y) は左上のマス
func gadget(script: String, x: float, y: float, values := {}) -> Node2D:
	var src: GDScript = load("res://scripts/world/%s.gd" % script)
	var n: Node2D = src.new()
	n.name = script.to_pascal_case()
	n.position = Vector2(x * T, y * T)
	for k in values:
		n.set(k, values[k])
	hazards_group.add_child(n, true)
	return n


## 動く床。x0〜x1 の床（行 fl）を1マスくりぬいて、かわりに台を置く。belt_floor は地形のとき、belt は物を置くとき
func belt_floor(x0: int, x1: int, fl: int) -> void:
	room(x0, fl, x1, fl)
	for x in range(x0, x1 + 1):
		stand_extra[Vector2i(x, fl)] = true


func belt(x0: int, x1: int, fl: int, speed: float) -> void:
	gadget("conveyor", x0, fl, {"width": float((x1 - x0 + 1) * T), "speed": speed})


func build_level_forge() -> void:
	# 作りの考え方：山道 → 鍛冶場を地の底まで降りる → 溶岩の川を下る → 溶岩に追われて かけ登る → 火口。場面ごとに ちがう仕かけ。
	#  1 火山弾の山道（外）→ 2 大広間（るつぼ・水晶のとびら）→ 3 鋳造の通路（動く床・つぶす機械）→ 4 鋳こみの間（とけた鉄）
	#  → 5 溶岩の湖（水門で固めて渡る）→ 6 溶岩の川（つり台）→ 7 溶岩がせり上がるたて穴 → 8 火竜の火口（外）→ ボス
	begin_level("Stage5Forge", "forge", "forge", stage_title("forge"), "溶鉱の鍛冶場", "music_forge", Color(0.80, 0.68, 0.66))
	level_bottom = 118
	fill(0, 0, 267, level_bottom)
	# 1 火山弾の山道（外）
	carve(2, 2, 12, 35)
	carve(13, 2, 21, 32)
	carve(22, 2, 31, 30)
	carve(32, 2, 40, 27)
	# 2 大広間
	room(41, 14, 70, 27)
	doorway(56, 14, 28)
	# 3 鋳造の通路
	room(71, 18, 130, 27)
	belt_floor(76, 87, 28)
	room(91, 28, 93, 30)
	belt_floor(94, 107, 28)
	room(108, 28, 111, 30)
	belt_floor(118, 127, 28)
	# たて穴（下り）
	room(131, 18, 139, 69)
	# 4 鋳こみの間
	room(60, 54, 130, 69)
	room(99, 70, 106, 72)
	fill(86, 67, 95, 69)
	# 5 溶岩の湖
	room(4, 54, 59, 69)
	room(20, 70, 50, 73)
	for x in range(20, 51):
		stand_extra[Vector2i(x, 70)] = true
	# たて穴（下り）と、わき道
	room(4, 70, 10, 107)
	room(11, 86, 17, 89)
	# 6 溶岩の川
	room(11, 94, 139, 107)
	room(20, 108, 118, 112)
	for x in range(20, 119):
		stand_extra[Vector2i(x, 108)] = true
	room(140, 105, 142, 107)
	# 7 溶岩がせり上がるたて穴
	room(143, 32, 157, 107)
	room(143, 108, 157, 111)
	room(158, 32, 159, 35)
	# 近道（3 と 8 をつなぐ）
	room(140, 24, 159, 27)
	doorway(143, 24, 28)
	# 8 火竜の火口（外）→ ボスの前
	carve(160, 2, 204, 35)
	carve(169, 36, 172, 38)
	carve(188, 36, 191, 38)
	room(205, 24, 213, 35)
	boss_room_carve(214, 36)
	key_wall(206, 24, 36)
	finish_terrain()

	# ---- 1 火山弾の山道
	gadget("volcano_rain", 14, 2, {"size": Vector2(26 * T, 32 * T)})
	hint(10.0, 28.4, "赤く光る所に\n火山弾が 落ちてくる")
	passage(4, 34, "back", "cathedral", "boss_exit", "大聖堂へ戻る", Color(0.6, 1.0, 0.6))
	bonfire_at(8, 34, "forge_1", true)

	# ---- 2 大広間
	chandelier(49, 14, 18, 28, 44, 26, "crucible")
	hint(42.6, 20.4, "止め具で\nるつぼが 落ちる")
	switch_gate(56, 27, "door1", true)
	crystal(60.0, 27, "door1")
	hint(53.4, 20.4, "光の水晶は\nF（光の刃）で うつ")

	# ---- 3 鋳造の通路
	belt(76, 87, 28, -46.0)
	belt(94, 107, 28, 52.0)
	belt(118, 127, 28, -46.0)
	pool("lava", 91, 93, 28.5, 2.5)
	pool("lava", 108, 111, 28.5, 2.5)
	for p in [[79.5, 0.0], [85.0, 1.2], [97.5, 0.4], [102.0, 1.6], [106.0, 2.8], [120.5, 0.0], [125.5, 0.9]]:
		gadget("press", p[0], 28, {"rod": 160.0, "height": 112.0, "delay": p[1]})
	hint(72.6, 20.4, "つぶす機械は ふるえたら\n落ちてくる。上がるまで待つ")
	plat(135, 139, 28)
	zigzag(131, 139, 29, 70, 4)

	# ---- 4 鋳こみの間（右から左へ）
	for p in [[118.0, 0.0], [114.0, 0.8], [110.0, 1.6], [102.5, 0.4], [82.0, 0.0], [78.0, 1.1], [64.0, 0.5]]:
		gadget("metal_pour", p[0], 54, {"height": (70.0 if p[0] != 102.5 else 71.0) * T - 54.0 * T, "delay": p[1]})
	pool("lava", 99, 106, 70.5, 2.5)
	mover(100.0, 69, Vector2(64, 0), 4.2)
	bonfire_at(126, 68, "forge_2")
	hint(121.0, 62.4, "しずくが たれたら\nとけた鉄が 流れ落ちる")
	plat(69, 71, 66)
	plat(72, 76, 62)
	treasure("souls", 90, 65, 700)

	# ---- 5 溶岩の湖
	pool("lava", 20, 50, 70.3, 3.7)
	var lake_lava := hazards_group.get_child(hazards_group.get_child_count() - 1)
	var lake := gadget("cool_lake", 20, 70, {"size": Vector2(31 * T, 4 * T), "fall": 16.0 * T, "link": level_stage + "_valve"})
	lake.set("lava", lake.get_path_to(lake_lava))
	plat(56, 59, 66)
	plat(51, 55, 62)
	lever(52, 62, "valve")
	hazards_group.get_child(hazards_group.get_child_count() - 1).set("done_text", "水門が開いた")
	hint(57.0, 62.4, "上のレバーで 水門が開く\n溶岩は 水で 固まる")
	zigzag(4, 10, 70, 108, 4)
	treasure("flask", 15, 88)
	points_group.get_child(points_group.get_child_count() - 1).set("pickup_id", "forge_flask_55_77")      # 前の形で取った人が 2回取れないように、名前は そのまま

	# ---- 6 溶岩の川
	pool("lava", 20, 118, 109.0, 4.0)
	gadget("chain_ride", 23, 108, {"travel": 93.0 * T, "speed": 70.0, "rope": 13.0 * T + 4.0})
	var rail := sprite(props_group, "ride_rail", Vector2(69.5 * T, 94.7 * T), -3, "Rail")
	rail.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	rail.region_enabled = true
	rail.region_rect = Rect2(0, 0, 101 * T, 12)
	for s in [[35.0, 0.0], [46.0, 1.4], [58.0, 0.4], [61.0, 2.1], [77.0, 0.9], [90.0, 2.4], [93.0, 0.7], [106.0, 1.7]]:
		gadget("lava_spout", s[0], 109, {"height": 112.0, "delay": s[1]})
	for p in [[69.0, 0.3], [100.0, 1.2]]:
		gadget("metal_pour", p[0], 95, {"height": 14.0 * T, "delay": p[1]})
	plat(49, 52, 102)
	plat(82, 85, 102)
	hint(15.0, 100.4, "つり台に のると 動きだす\nあわが出た所から はなれて立つ")
	bonfire_at(128, 106, "forge_3")

	# ---- 7 溶岩がせり上がるたて穴
	plat(143, 147, 108)
	for i in 17:
		var y := 104 - i * 4
		var x0: int = 143 if i % 2 == 1 else 151
		if i in [5, 10, 14]:                       # くずれる足場
			for k in 2:
				crumble(x0 + 1.5 + k * 3.0, y)
			for x in range(x0, x0 + 6):
				stand_extra[Vector2i(x, y)] = true
		elif i in [7, 12]:                         # せまい足場
			plat(x0 + 2, x0 + 4, y)
		else:
			plat(x0, x0 + 6, y)
	plat(143, 148, 36)
	gadget("rising_lava", 143, 109.4, {"width": 15.0 * T, "rise": 69.0 * T, "depth": 2.6 * T, "done_id": level_stage + "_escape", "door": Vector2(-24.0, -1.4 * T)})
	hint(135.0, 100.4, "この先は 溶岩が せり上がる\n止まらずに 上へ")

	# ---- 8 火竜の火口・近道・ボスの前
	pool("lava", 169, 172, 36.5, 2.5)
	pool("lava", 188, 191, 36.5, 2.5)
	gadget("lava_spout", 171, 36.5, {"height": 110.0, "period": 4.6})
	gadget("lava_spout", 190, 36.5, {"height": 110.0, "period": 4.6, "delay": 2.3})
	plat(161, 164, 32)
	switch_gate(143, 27, "short")
	lever(155, 28, "short")
	hint(157.4, 20.4, "レバーで 近道が開く")
	bonfire_at(210, 34, "forge_4")
	boss_room(214, 36, "boss_giant", "forge_giant", "forge", next_path("forge"))
	chest(74, 60, "spell:heal")
	treasure("souls", 136, 26, 700)

	# ---- 溶岩の滝（奥）
	for f in [[24, 54, 70.4, 3], [44, 54, 70.4, 2], [30, 94, 109.2, 3], [54, 94, 109.2, 2], [73, 94, 109.2, 4], [97, 94, 109.2, 2], [112, 94, 109.2, 3]]:
		waterfall(f[0], f[1], f[2], f[3], -16, true)

	# ---- 外が見える所
	for o in [["window_big", 62, 15], ["wall_hole", 88, 19], ["wall_hole", 112, 19], ["wall_hole", 133, 32], ["window_tall", 134, 50], ["window_big", 88, 55], ["wall_hole", 34, 57], ["window_tall", 10, 56],
			["wall_hole", 40, 96], ["window_big", 63, 96], ["wall_hole", 84, 96], ["window_big", 131, 96], ["wall_hole", 148, 86], ["wall_hole", 147, 62], ["wall_hole", 149, 42], ["window_big", 224, 21], ["window_big", 242, 21], ["wall_hole", 254, 23]]:
		opening(o[0], o[1], o[2])

	# ---- 柱・飾り
	for c in [[43, 14, 28], [68, 14, 28], [74, 18, 28], [89, 18, 28], [115, 18, 28], [129, 18, 28], [123, 54, 70], [108, 54, 70], [97, 54, 70], [84, 54, 67], [67, 54, 70], [57, 54, 70], [17, 54, 70], [13, 94, 108], [121, 94, 108], [137, 94, 108], [211, 24, 36]]:
		column(c[0], c[1], c[2])
	for f in [[52, 28], [65, 28], [113, 28], [94, 67], [72, 70], [54, 70], [14, 70], [18, 108], [133, 108]]:
		furnace(f[0], f[1])
	for x in [220, 238, 256]:
		furnace(x, 36)
	deco_at("anvil", [[46, 26], [63, 26], [89, 26], [116, 26], [120, 68], [92, 65], [124, 106], [230, 34], [247, 34]])
	deco_at("barrel", [[39, 26], [40, 26], [69, 26], [129, 26], [130, 68], [62, 68], [130, 106], [207.5, 34]])
	deco_at("crate", [[70, 26], [128, 26], [75, 68], [18, 68], [123, 106], [201, 34]])
	deco_at("rubble", [[11, 34], [20, 31], [29, 29], [36, 26], [98, 68], [51, 68], [13, 68], [120, 106], [165, 34], [183, 34], [198, 34], [260, 34]])
	deco_at("skulls", [[17, 31], [26, 29], [90, 26], [80, 68], [16, 68], [166, 34], [176, 34], [194, 34]])
	for c in [[46, 14], [66, 14], [77, 18], [92, 18], [109, 18], [122, 18], [134, 18], [116, 54], [104, 54], [80, 54], [62, 54], [30, 54], [8, 54], [146, 32], [154, 32], [224, 20], [240, 20], [256, 20]]:
		put(props_group, "props/chain", c[0], c[1])
	hang("stalactite", [[27, 54], [40, 54], [49, 54], [26, 94], [50, 94], [80, 94], [104, 94]])
	hang("stalactite_s", [[22, 54], [36, 54], [44, 94], [68, 94], [91, 94], [116, 94]])
	torches([[41, 24], [54, 24], [59, 24], [69, 24], [73, 24], [90, 24], [114, 24], [129, 24], [132, 26], [138, 36], [132, 44], [138, 52], [132, 60], [124, 66], [107, 66], [96, 63], [85, 66], [68, 66], [60, 66], [53, 58], [15, 66], [5, 74], [9, 84], [5, 94], [9, 104], [14, 87],
		[15, 104], [120, 104], [130, 104], [139, 104], [144, 100], [156, 90], [144, 78], [156, 66], [144, 54], [156, 42], [159, 33], [146, 25], [153, 25], [205, 32], [212, 32]])

	# ---- 敵（場面ごとに役目をもたせる）
	fliers("ember_bat", [[24, 22]])
	foes_at("smith", [[27, 29], [36, 26]])
	foes_at("smith", [[48, 26], [51, 26]])       # るつぼの下
	foes_at("ooze", [[64, 26]])
	foes_at("smith", [[89, 26]])
	foes_at("smith", [[113, 26]])
	foes_at("archer", [[116, 26]])
	fliers("ember_bat", [[135, 40], [134, 56]])
	foes_at("ooze", [[112, 68]])
	foes_at("mage", [[88, 65]])
	foes_at("forge_guard", [[73, 68]])
	foes_at("smith", [[66, 68]])
	fliers("ember_bat", [[34, 62]])
	ambush(24, 60, 46, 69, [["smith", 53, 68], ["forge_guard", 14, 68]], "はさまれた！")
	fliers("ember_bat", [[7, 80]])
	foes_at("archer", [[50, 100], [83, 100]])
	fliers("ember_bat", [[40, 101], [66, 102], [97, 101], [110, 102]])
	foes_at("summoner", [[136, 106]])
	fliers("ember_bat", [[150, 70], [150, 50]])
	foes_at("dragon", [[180, 34]])
	key_foe("forge_guard", 197, 34, true)      # 鍵を持つ敵

	# ---- 天気：外は、風にまう火の粉
	weather("ash", [[0, 0, 40, 36], [160, 0, 204, 40]], Color(1.0, 0.82, 0.74), 50.0, 90)

	print("forge:")
	check_route(Vector2i(8, 35), {"hall": Vector2i(66, 27), "belt end": Vector2i(129, 27), "bonfire2": Vector2i(126, 69), "chest": Vector2i(74, 61), "valve": Vector2i(53, 61), "west bank": Vector2i(15, 69), "flask": Vector2i(15, 89),
		"ride": Vector2i(18, 107), "bonfire3": Vector2i(128, 107), "escape top": Vector2i(158, 35), "lever": Vector2i(155, 27), "bonfire4": Vector2i(210, 35), "gate": Vector2i(213, 35)}, 6, 11)
	key_door(-1)
	end_level("stage5_forge", 6, 34)


# ================================================================ 第6ステージ：凍った王墓
## 氷の墓を、底へ底へと降りていく
## 下を通ると落ちてくる つらら。top は天井のすぐ下の行、fl は床の行
func icicle(x: float, top: int, fl: int, wait := 0.45) -> void:
	var n := Node2D.new()
	n.name = "Icicle"
	n.set_script(load("res://scripts/world/icicle.gd"))
	n.position = Vector2(x * T + 8.0, top * T)
	n.set("drop", float((fl - top) * T))
	n.set("wait", wait)
	var s := Sprite2D.new()
	s.name = "Sprite"
	s.texture = Art.tex("props/icicle_one")
	s.offset = Vector2(0, 24)
	s.z_index = -1
	n.add_child(s)
	hazards_group.add_child(n, true)


## 吹き上げる風。x0〜x1 の列、下の行 fl から上の行 top まで。道の確認のために、とちゅうに「立てる所」を入れておく
func updraft(x0: int, x1: int, fl: int, top: int) -> void:
	gadget("updraft", (x0 + x1 + 1) / 2.0, fl, {"size": Vector2((x1 - x0 + 1) * T - 8.0, (fl - top) * T)})
	for y in range(top + 1, fl, 4):
		for x in range(x0, x1 + 1):
			stand_extra[Vector2i(x, y)] = true


func build_level_tomb() -> void:
	# 作りの考え方：ふもとから雪山を登り、頂上の墓へ。下から上へ、右・左・右と折り返して登る。氷の床はすべる。
	#  1 ふもとの斜面（外・雪玉）→ 2 氷の湖の洞くつ（うすい氷・つらら・氷の壁）→ 3 風穴（吹き上げる風で登る）
	#  → 4 風の回廊（横風。岩のかげに かくれて進む）→ 5 がけの風に乗って尾根へ（外・石碑・氷の竜）→ 6 頂上の墓 → 王の間
	begin_level("Stage6Tomb", "tomb", "tomb", stage_title("tomb"), "凍った王墓", "music_tomb", Color(0.68, 0.76, 0.92), true)
	level_bottom = 162
	fill(0, 0, 254, level_bottom)
	# 1 ふもとの斜面（外）
	carve(2, 2, 13, 149)
	carve(14, 2, 24, 146)
	carve(25, 2, 35, 143)
	carve(36, 2, 46, 140)
	carve(47, 2, 60, 137)
	carve(61, 2, 65, 83)
	# 2 氷の湖の洞くつ
	room(61, 124, 133, 137)
	fill(61, 124, 62, 133)
	room(74, 138, 94, 143)
	for x in range(74, 95):
		stand_extra[Vector2i(x, 138)] = true
	doorway(104, 124, 138)
	# 3 風穴
	room(121, 74, 133, 123)
	fill(127, 118, 133, 119)
	fill(121, 102, 128, 103)
	# 近道の昇降機のたて穴
	room(134, 134, 142, 137)
	room(137, 58, 142, 133)
	# 4 風の回廊
	room(66, 74, 120, 83)
	room(101, 84, 106, 87)
	room(88, 84, 93, 87)
	for x in [111, 98, 82, 72]:
		fill(x, 82, x + 1, 83)
	# 5 尾根（外）
	carve(66, 2, 170, 57)
	carve(95, 58, 102, 64)
	fill(106, 55, 124, 57)
	# 6 頂上の墓
	room(171, 46, 185, 57)
	room(186, 22, 194, 57)
	room(195, 22, 199, 29)
	boss_room_carve(200, 30)
	key_wall(172, 46, 58)
	finish_terrain()

	# ---- 1 ふもと
	passage(4, 148, "back", "forge", "boss_exit", "鍛冶場へ戻る", Color(0.6, 1.0, 0.6))
	bonfire_at(8, 148, "tomb_1", true)
	gadget("snowball", 57, 137.8, {"travel": 41.0 * T})
	hint(12.0, 142.4, "雪玉は とびこえるか\n剣で くだく")

	# ---- 2 氷の湖
	pool("deep_water", 74, 94, 138.6, 5.4)
	gadget("freezing", 74, 138.8, {"size": Vector2(21 * T, 5.2 * T)})
	for x in [75.5, 78.5, 81.5, 85.0, 88.0, 91.0, 93.5]:
		crumble(x, 138)
	hint(71.0, 130.4, "うすい氷は 乗ると われる\n下の水は こごえるほど冷たい")
	for f in [[67, 124, 138], [97, 124, 138], [101, 124, 138]]:
		icicle(f[0], f[1], f[2])
	ice_wall(104, 136)
	hint(99.0, 130.4, "氷の壁は 魔法\n「炎の剣」で とかす")
	bonfire_at(112, 136, "tomb_2")

	# ---- 3 風穴
	updraft(121, 126, 138, 114)
	updraft(129, 133, 118, 98)
	updraft(121, 125, 102, 78)
	hint(118.0, 130.4, "吹き上げる風に 乗ると\n上へ 運ばれる")
	lift(137, 58, 138, 50)

	# ---- 4 風の回廊（右から左へ。風は右へ吹く）
	gadget("gust", 66, 74, {"size": Vector2(50 * T, 13 * T)})
	hint(118.6, 76.4, "強い風が 吹いたら\n岩の かげに かくれる")
	for x in [101, 103, 105, 88, 90, 92]:
		spikes(x, 88)

	# ---- 5 尾根
	updraft(61, 65, 84, 54)
	var stone := put(points_group, "props/skill_stone", 76, 58, "SkillStone")
	stone.set("skill", "frost_step")
	hint(72.0, 50.4, "石碑を調べると\n技を覚える")
	bonfire_at(82, 56, "tomb_3")
	for x in [95, 97, 99, 101]:
		spikes(x, 65)
	mover(96.5, 58, Vector2(80, 0), 4.0)
	for x in range(95, 103):
		stand_extra[Vector2i(x, 58)] = true
	bonfire_at(132, 56, "tomb_4")

	# ---- 6 頂上の墓
	zigzag(186, 194, 30, 58, 4)
	for f in [[177, 46, 58], [182, 46, 58]]:
		icicle(f[0], f[1], f[2])
	bonfire_at(197, 28, "tomb_5")
	boss_room(200, 30, "boss_first_king", "first_king", "tomb", "")
	treasure("souls", 71, 82, 900)
	treasure("souls", 131, 116, 1500)
	treasure("souls", 100, 63, 900)

	# ---- 外が見える所
	for o in [["wall_hole", 68, 126], ["wall_hole", 86, 126], ["window_tall", 108, 126], ["wall_hole", 124, 108], ["wall_hole", 124, 88], ["wall_hole", 74, 75], ["wall_hole", 91, 75], ["wall_hole", 106, 75], ["window_tall", 178, 47], ["window_tall", 189, 42], ["window_tall", 188, 26],
			["stained_tall", 209, 16], ["rose", 214, 15], ["stained_tall", 227, 16], ["wall_hole", 236, 16]]:
		opening(o[0], o[1], o[2])

	# ---- 柱・飾り
	for c in [[107, 124, 138], [117, 124, 138], [116, 74, 84], [175, 46, 58], [184, 46, 58], [196, 22, 30]]:
		column(c[0], c[1], c[2])
	for w in [[72, 124, 138, 2], [79, 124, 139, 3], [129, 74, 118, 2]]:      # 凍った滝（とまっている）
		waterfall(w[0], w[1], w[2], w[3], -16)
		var fall := props_group.get_child(props_group.get_child_count() - 2) as Sprite2D
		(fall.material as ShaderMaterial).set_shader_parameter("speed", 0.0)
		(fall.material as ShaderMaterial).set_shader_parameter("tint", Color(1.25, 1.35, 1.5))
	deco_at("sarcophagus", [[110, 136], [176, 56], [180, 56]])
	deco_at("statue", [[70, 56], [109, 136], [130, 56], [174, 56], [183, 56], [230, 28]])
	deco_at("crystal", [[11, 148], [22, 145], [33, 142], [54, 136], [65, 136], [96, 136], [102, 136], [132, 116], [122, 100], [115, 82], [95, 82], [79, 82], [68, 56], [90, 56], [105, 56], [126, 56], [146, 56], [168, 56]])
	for c in [[18, 147], [40, 141], [52, 138], [70, 138], [98, 138], [109, 84], [86, 84], [69, 84], [88, 58], [112, 55], [120, 55], [148, 58], [160, 58]]:
		sprite(props_group, "ice_spire", Vector2(c[0] * T, c[1] * T - 28), -12, "IceSpire")
	hang("icicle", [[65, 124], [76, 124], [90, 124], [99, 124], [114, 124], [103, 74], [94, 74], [80, 74], [123, 74], [179, 46], [191, 22], [206, 14], [222, 14], [240, 14]])
	hang("icicle_s", [[71, 124], [83, 124], [95, 124], [110, 124], [119, 74], [88, 74], [70, 74], [129, 74], [174, 46], [184, 46], [214, 14], [232, 14]])
	deco_at("skulls", [[28, 142], [66, 136], [113, 82], [150, 56], [163, 56]])
	for c in [[111, 124], [118, 124], [187, 22], [193, 22]]:
		put(props_group, "props/chain", c[0], c[1])
	torches([[64, 134], [72, 134], [96, 134], [106, 134], [110, 134], [119, 134], [127, 134], [122, 126], [132, 114], [122, 98], [132, 90], [119, 80], [114, 80], [97, 80], [81, 80], [68, 80], [135, 136], [173, 54], [178, 54], [184, 54], [187, 48], [193, 40], [187, 32], [198, 26]])
	put(props_group, "props/throne", 241, 30)

	# ---- 敵（場面ごとに役目をもたせる）
	foes_at("spearman", [[30, 142], [44, 139]])
	foes_at("archer", [[52, 136]])
	fliers("ghost", [[36, 132]])
	foes_at("spearman", [[69, 136]])
	fliers("ghost", [[86, 130]])
	foes_at("priest", [[100, 136]])
	foes_at("ice_knight", [[115, 136]], true)
	fliers("ghost", [[130, 108], [124, 92]])
	foes_at("spearman", [[113, 82]])
	fliers("gazer", [[104, 78]])
	foes_at("nurse", [[86, 82]])
	foes_at("spearman", [[80, 82]])
	foes_at("headless", [[90, 56]])
	fliers("reaper", [[99, 50]])
	foes_at("assassin", [[110, 53]])
	foes_at("summoner", [[119, 53]])
	key_foe("ice_dragon", 157, 56)      # 鍵を持つ敵
	ambush(176, 46, 180, 57, [["spearman", 175, 56], ["spearman", 184, 56]], "石棺の ふたが 開いた！")
	fliers("ghost", [[190, 48], [190, 40]])

	# ---- 天気：外は吹雪
	weather("snow", [[0, 0, 60, 152], [61, 0, 65, 86], [66, 0, 170, 60]], Color(0.92, 0.98, 1.10), 200.0, 420)

	print("tomb:")
	check_route(Vector2i(8, 149), {"cave": Vector2i(70, 137), "bonfire2": Vector2i(112, 137), "ledge1": Vector2i(131, 117), "ledge2": Vector2i(123, 101), "corridor": Vector2i(118, 83), "corridor end": Vector2i(68, 83), "stone": Vector2i(76, 57),
		"bonfire4": Vector2i(132, 57), "bonfire5": Vector2i(197, 29), "gate": Vector2i(199, 29)}, 6, 11)
	key_door(-1)
	end_level("stage6_tomb", 6, 148)


# ================================================================ 開発者の部屋（チート用）
## F1 で来られる。全ステージへの扉・広い闘技場・とぶ練習の足場がある。F2 で開発パネル
func build_level_dev() -> void:
	begin_level("DevRoom", "dev", "castle", "開発者の部屋", "なんでも試せる場所", "music_castle", Color(0.95, 0.95, 1.0))
	level_bottom = 39
	fill(0, 0, 447, level_bottom)
	room(2, 8, 143, 27)          # 右はしは、ワールドの扉12個ぶん
	room(150, 8, 198, 27)        # 格闘場
	# とぶ練習：幅5・8・12マスの穴（落ちても もどれる）
	for c in [[88, 92], [98, 105], [111, 122]]:
		room(c[0], 28, c[1], 30)
	# ためす部屋（開発パネルの「場所」から行く。名前と説明は scripts/core/dev_news.gd の SPOTS）。左右は かべ、部屋どうしは 扉でつながる
	room(206, 21, 240, 27)       # 低い天井（高さ7マス）
	room(246, 6, 290, 27)        # 登る練習
	for c in [[256, 4], [265, 5], [274, 6]]:
		fill(c[0], 28 - c[1], c[0] + 2, 27)
	room(296, 8, 345, 27)        # 弓の練習
	carve(312, 28, 321, 36)
	back(312, 28, 321, 36)
	room(351, 14, 380, 27)       # くずれる床
	carve(360, 28, 369, 31)
	back(360, 28, 369, 31)
	room(386, 14, 414, 27)       # まっ暗な部屋
	room(420, 10, 443, 27)       # いばらの壁
	finish_terrain()
	# 高さ3・6マスの足場
	plat(72, 76, 25)
	plat(78, 82, 22)
	plat(84, 86, 16)
	for x in range(8, 126, 10):
		torches([[x, 19 if x == 78 else 23]])      # 78 は 板の足場の上
	var names := ["枯れ森と墓地", "閉ざされた城", "地下牢と水路", "灰の大聖堂", "溶鉱の鍛冶場", "凍った王墓"]
	for i in STAGES.size():
		passage(6 + i * 6, 26, "dev_%d" % (i + 1), STAGES[i], "", "第%dステージ「%s」へ" % [i + 1, names[i]], Color.from_hsv(i / 6.0, 0.5, 1.0))
		hint(6.0 + i * 6, 21, "%d" % (i + 1))
	var w := 0
	for sp in world_specs():
		passage(96 + w * 4, 26, "dev_w%d" % w, "", "", "%s「%s」へ" % [sp["title"], sp["sub"]], Color.from_hsv(0.5 if w < 6 else 0.3, 0.6, 1.0))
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
	hint(46.0, 15, "1：この部屋にもどる\n2：開発パネル（ためす道具）\n3：マップワープ\n9：時間を止めて1コマずつ")
	hint(20.0, 18, "↓ 各ステージへの扉（E）")
	hint(60.0, 21, "» ここで敵と戦う")
	hint(79.0, 12, "高さ 3マス・6マス")
	hint(90.0, 22, "幅5")
	hint(101.5, 22, "幅8")
	hint(116.5, 22, "幅12")
	# 格闘場（combat_arena.gd）：剣の攻撃を ためして作る場所
	var back := "res://scenes/levels/dev_room.tscn"
	for d in [[40.0, "dev_arena", "arena_back", "格闘場へ（剣の攻撃をためす）"], [154.0, "arena_back", "dev_arena", "開発者の部屋へ もどる"]]:
		passage(d[0], 26, d[1], "", d[2], d[3], Color(1.0, 0.55, 0.25))
		(points_group.get_child(points_group.get_child_count() - 1) as Node2D).set("target_level", back)
	for x in [160, 189]:
		stand("sword_rack", x, -8, 2, 28)
	for x in [164, 174, 184]:
		torches([[x, 21]])
	var arena := Node2D.new()
	arena.name = "CombatArena"
	arena.set_script(load("res://scripts/world/combat_arena.gd"))
	arena.position = Vector2(174 * T, 28 * T)
	arena.set("half", 24.0 * T)
	points_group.add_child(arena)
	# ---- ためす部屋の中身
	var rooms := [["low", 206, 240, "低い天井の部屋"], ["climb", 246, 290, "登る練習"], ["bow", 296, 345, "弓の練習"], ["floor", 351, 380, "くずれる床"], ["dark", 386, 414, "まっ暗な部屋"], ["thorn", 420, 443, "いばらの壁"]]
	passage(194, 26, "arena_next", "", "low_in", "ためす部屋へ（低い天井の部屋）", Color(0.5, 0.9, 0.7))
	(points_group.get_child(-1) as Node2D).set("target_level", back)
	for i in rooms.size():
		var r: Array = rooms[i]
		passage(r[1] + 2, 26, r[0] + "_in", "", "arena_next" if i == 0 else rooms[i - 1][0] + "_out", "前の部屋へ もどる", Color(1.0, 0.55, 0.25))
		(points_group.get_child(-1) as Node2D).set("target_level", back)
		if i < rooms.size() - 1:
			passage(r[2] - 2, 26, r[0] + "_out", "", rooms[i + 1][0] + "_in", "次の部屋へ（%s）" % rooms[i + 1][3], Color(0.5, 0.9, 0.7))
			(points_group.get_child(-1) as Node2D).set("target_level", back)
	torches([[214, 24], [223, 24], [232, 24], [251, 23], [262, 18], [262, 24], [271, 18], [271, 24], [284, 18], [302, 23], [308, 23], [326, 23], [334, 23], [342, 23], [356, 22], [365, 22], [374, 22], [426, 22], [438, 22]])
	# 登る：うすい板と、上下に動く床
	plat(261, 263, 20)
	plat(270, 272, 15)
	mover(282.0, 24.0, Vector2(0, -160), 6.0)
	# 弓：矢立て・下ろす橋・的・遠くの人形
	gadget("arrow_stand", 306, 28)
	gadget("drop_bridge", 317, 28, {"link": "dev_drop_bridge", "gap": 160.0})
	gadget("bow_switch", 323.2, 28, {"link": "dev_drop_bridge"}).z_index = -3
	for c in [["training_dummy", 329.0], ["training_dummy", 334.0], ["training_dummy_hang", 339.0]]:
		put(enemies_group, "props/" + c[0], c[1], 28)
	# くずれる床と とげ
	for x in [361.5, 364.5, 367.5]:
		crumble(x, 28)
	for x in range(360, 370):
		spikes(x, 32)
	dark_zone(386, 14, 414, 28, Vector4(20, 20, 20, 20), [[392, 26, true], [401, 26, false], [409, 26, false]])
	# いばらの壁（切っても 記録に残らない練習用）
	var thorn := StaticBody2D.new()
	thorn.name = "ThornWall"
	thorn.set_script(load("res://scripts/world/thorn_wall.gd"))
	thorn.set("practice", true)
	thorn.position = Vector2(434 * T, 28 * T)
	points_group.add_child(thorn)
	# 開発パネルから行く所の しるし
	for c in [["start", 43.0], ["hall", 70.0], ["jump", 70.5], ["arena", 168.0], ["low", 213.0], ["climb", 252.0], ["bow", 304.0], ["floor", 356.0], ["dark", 390.5], ["thorn", 428.0]]:
		var m := Marker2D.new()
		m.name = "Spot_" + c[0]
		m.position = Vector2(c[1] * T, 28 * T - 1)
		points_group.add_child(m)
	end_level("dev_room", 42, 26)


# ================================================================ 錬成所（かがり火の横の扉から入る）
func build_level_smith() -> void:
	build_frames("blacksmith")
	strip_frames("forge_fire", 128, 132, {"default": [0, 4, 9.0, true]}, "forge_fire")
	begin_level("SmithRoom", "smith", "forge", "錬成所", "素材とお金で 装備を作る", "music_forge", Color(0.8, 0.7, 0.68))
	level_bottom = 32
	fill(0, 0, 43, level_bottom)
	room(4, 11, 39, 21)
	finish_terrain()
	# 左：出口と、作業台・武器の棚・よろい
	stand_sprite("barrel", 4.4, 22, -5)
	torches([[9, 17]])
	sprite(props_group, "weapon_rack", Vector2(12.5 * T, 16.0 * T), -12, "WeaponRack")
	stand_sprite("workbench", 12, 22, -8)
	stand_sprite("armor", 15.0, 22, -9).modulate = Color(0.7, 0.7, 0.75)
	# まん中：炉と鍛冶屋
	var fire := anim_sprite("forge_fire", "default", "Forge")
	fire.position = Vector2(19.5 * T, 22 * T - 65)
	fire.z_index = -11
	props_group.add_child(fire)
	light(props_group, Vector2(19.8 * T, 20 * T), Color(1.0, 0.5, 0.2), 0.95, 2.6).name = "ForgeLight"
	stand_sprite("coal", 24.2, 22, -9)
	sprite(props_group, "tool_wall", Vector2(28.2 * T, 14.9 * T), -12, "ToolWall")
	stand_sprite("quench", 29, 22, -8)
	# 右：魔導士の書斎
	pillar(31, 11, 21)
	shelf(35, 14, 8)
	stand_sprite("mage_desk", 37, 22, -5)
	light(props_group, Vector2(36.4 * T, 19.6 * T), Color(0.55, 0.6, 1.0), 0.7, 1.4).name = "OrbLight"
	deco_at("candle", [[31.9, 20]])
	for x in [10, 24, 28]:
		put(props_group, "props/chain", x, 11)
	# 出口
	var ex := Area2D.new()
	ex.name = "SmithExit"
	ex.collision_layer = 0
	ex.collision_mask = 2
	ex.z_index = -4
	ex.position = Vector2(7 * T, 22 * T)
	ex.set_script(load("res://scripts/world/smith_exit.gd"))
	col(ex, rect_shape(Vector2(28, 44)), Vector2(0, -22))
	var exs := Sprite2D.new()
	exs.name = "Sprite"
	exs.texture = Art.tex("props/gate_back")
	exs.offset = Vector2(0, -36)
	ex.add_child(exs)
	var exg := _art("Glow", "gate_back_glow", 73)
	exg.modulate = Color(1.0, 0.8, 0.5, 0.8)
	ex.add_child(exg)
	points_group.add_child(ex)
	# 鍛冶屋
	var sm := Area2D.new()
	sm.name = "Blacksmith"
	sm.collision_layer = 0
	sm.collision_mask = 2
	sm.position = Vector2(25 * T, 22 * T)
	sm.set_script(load("res://scripts/world/blacksmith.gd"))
	col(sm, rect_shape(Vector2(64, 40)), Vector2(4, -20))
	var sms := anim_sprite("blacksmith", "idle")      # 絵の中の足もとは y＝80、金床もいっしょ。左向き
	sms.offset = Vector2(0, -38)
	sms.flip_h = true
	sm.add_child(sms)
	sms.modulate = Color(1.0, 0.96, 0.96)
	light(sm, Vector2(-30, -26), Color(1.0, 0.55, 0.25), 0.35, 0.6)
	points_group.add_child(sm)
	# 魔導士（魔法を育てる）。絵と明かりは mage.gd が付ける
	var mg := Area2D.new()
	mg.name = "Mage"
	mg.collision_layer = 0
	mg.collision_mask = 2
	mg.position = Vector2(34 * T, 22 * T)
	mg.set_script(load("res://scripts/world/mage.gd"))
	col(mg, rect_shape(Vector2(40, 40)), Vector2(0, -20))
	points_group.add_child(mg)
	hint(9.0, 17.0, "敵を倒して 素材とお金を集めよう")
	end_level("smith_room", 10, 20)


## 新しいワールドのステージの一覧。1行が1ステージ。
## plan＝ステージの形。階ごとに「場面」の名前を進む順にならべる（場面の中身は world_seg()。"siphon:40" のように幅を付けられる物もある）
## shafts＝階と階をつなぐ たて穴の種類。{番号: "kick"} と書いた穴は足場がなく、壁けりで登る
## dir＝"down"（下へ降りる）か "up"（上へ登る）、open＝屋根のない外
## foes＝地上の敵、air＝飛ぶ敵、elite＝強敵にする敵、item＝かくし部屋の中身（"sub:◯◯" "spell:◯◯" か "flask"）
## barrier＝かくし部屋をふさぐ物（"vines"＝つた、"crack"＝ひびのかべ、"gate"＝的で開く格子）
func world_specs() -> Array:
	var D := Color(0.72, 0.8, 0.9)
	return [
		{"file": "w2_1_beach", "stage": "w2_beach", "key": [-9, 0, "w2_pirate", -14, true], "theme": "beach", "title": "第2ワールド 1", "sub": "難破船の浜", "music": "music_w2_beach", "dark": Color(0.86, 0.9, 1.0),
			"plan": [["run","tide","deck","pit","swim","pair","steps","tide","deck","fire","gap","dive","arena","columns","pair","deck","swim","run"]],
			"shafts": {}, "dir": "down", "open": true, "foes": ["w2_crab", "w2_pirate", "w2_shark"], "air": ["w2_jelly"], "elite": "w2_pirate",
			"boss": "boss_w2_captain", "boss_id": "ghost_captain", "item": "sub:whip", "barrier": "vines", "hint": "盾で守る敵は 強攻撃か 背後から",
			"swap": [[57, 38, "w2_orc"], [234, 38, "w2_orc"]]},
		{"file": "w2_2_coral", "stage": "w2_coral", "key": [89, 3, "w2_orc", 71, true], "theme": "coral", "title": "第2ワールド 2", "sub": "さんごの洞くつ", "music": "music_w2_coral", "dark": D,
			"cave": [2, "loot:900:pearl:2:coral:4"],
			"plan": [["run","swim","tunnel","pit","pair"],["dive","steps","run","swim"],["tunnel","columns","swim","pair"],["pair","dive","arena","pit"]],
			"shafts": {}, "dir": "down", "foes": ["w2_crab", "w2_eel", "w2_fishman", "w2_clam"], "air": ["w2_jelly"], "elite": "w2_fishman",
			"boss": "boss_w2_octopus", "boss_id": "great_octopus", "item": "spell:ice_spear", "barrier": "crack",
			"casters": [["w2_nurse", 27, 31], ["w2_mage", 26, 83]],
			"swap": [[70, 112, "w2_fiend"], [33, 34, "w2_fiend"]]},
		{"file": "w2_3_town", "stage": "w2_town", "key": [96, 0, "w2_troll", 76, false], "theme": "town", "title": "第2ワールド 3", "sub": "沈んだ町", "music": "music_w2_town", "dark": D,
			"plan": [["pair","steps","swim","arena","gap"],["columns","pair","dive","ledges","run"],["run","bridge","tide","arena","steps"]],
			"shafts": {}, "dir": "down", "foes": ["w2_pirate", "w2_fishman", "w2_knight", "w2_mermaid"], "air": ["w2_jelly", "w2_deepfish"], "elite": "w2_knight",
			"boss": "boss_w2_witch", "boss_id": "mermaid_witch", "item": "sub:boomerang", "barrier": "gate", "den": [1, "w2_den_boss", "slot:accessory"], "hint": "騎士は 正面から斬ると 反撃する",
			"casters": [["w2_mage", 24, 57], ["w2_summoner", 78, 83]], "clear": [[79, 79, 34], [70, 82, 86]],
			"swap": [[35, 34, "w2_orc"], [36, 60, "w2_orc"], [75, 34, "w2_troll"]]},
		{"file": "w2_4_temple", "stage": "w2_temple", "key": [59, 4, "w2_serpent", 52, true], "theme": "temple", "title": "第2ワールド 4", "sub": "海底の神殿", "music": "music_w2_temple", "dark": D,
			"plan": [["run","columns","pair","swim"],["steps","tunnel","dive"],["siphon:40","pair"],["ledges","bridge","pit","run"],["columns","arena","swim"]],
			"shafts": {}, "dir": "up", "foes": ["w2_serpent", "w2_knight", "w2_mermaid", "w2_clam"], "air": ["w2_deepfish"], "elite": "w2_serpent",
			"boss": "boss_w2_idol", "boss_id": "sea_idol", "item": "sub:hookshot", "barrier": "vines",
			"casters": [["w2_knight", 80, 135], ["w2_mage", 86, 135], ["w2_nurse", 22, 57]],
			"swap": [[71, 86, "w2_fiend"], [30, 60, "w2_fiend"]]},
		{"file": "w2_5_abyss", "stage": "w2_abyss", "key": [30, 2, "w2_golem", 37, true], "theme": "abyss", "title": "第2ワールド 5", "sub": "深海のさけ目", "music": "music_w2_abyss", "dark": Color(0.5, 0.56, 0.74),
			"cave": [2, "loot:1600:abyssiron:3:deeplight:3"],
			"plan": [["pair","gap","dive","tunnel"],["siphon:64"],["bridge","columns","pair","pit"],["swim","arena","tunnel","gap"]],
			"shafts": {}, "dir": "down", "foes": ["w2_shark", "w2_eel", "w2_golem", "w2_serpent"], "air": ["w2_deepfish", "w2_wisp"], "elite": "w2_golem",
			"boss": "boss_w2_lantern", "boss_id": "lantern_fish", "item": "spell:thunder", "barrier": "crack", "hint": "海の鬼火は 魔法（F）でしか 倒せない",
			"casters": [["w2_mage", 28, 83], ["w2_summoner", 56, 109]], "clear": [[48, 58, 112]],
			"swap": [[81, 34, "w2_orc"], [36, 86, "w2_orc"]]},
		{"file": "w2_6_seathrone", "stage": "w2_seathrone", "key": [95, 0, "w2_troll", 90, false], "theme": "seathrone", "title": "第2ワールド 6", "sub": "海の王の玉座", "music": "music_w2_seathrone", "dark": D,
			"plan": [["pair","columns","dive","steps"],["siphon:44","arena"],["ledges","bridge","pair","columns","run"]],
			"shafts": {}, "dir": "up", "foes": ["w2_knight", "w2_serpent", "w2_golem", "w2_mermaid"], "air": ["w2_wisp", "w2_deepfish"], "elite": "w2_knight",
			"boss": "boss_w2_king", "boss_id": "sea_king", "item": "flask", "barrier": "gate",
			"casters": [["w2_mage", 41, 31], ["w2_nurse", 37, 83], ["w2_summoner", 30, 57]], "clear": [[34, 42, 60]],
			"swap": [[31, 86, "w2_fiend"], [65, 34, "w2_fiend"]]},
		{"file": "w3_1_swamp", "stage": "w3_swamp", "key": [-9, 0, "w3_toad", -14, true], "theme": "swamp", "title": "第3ワールド 1", "sub": "毒の沼", "music": "music_w3_swamp", "dark": Color(0.8, 0.9, 0.8),
			"plan": [["run","poison","pair","steps","bog","tide","caps","pit","fire","poison","arena","bog","deck","gap","poison","pair","bog","columns","run"]],
			"shafts": {}, "dir": "down", "open": true, "foes": ["w3_toad", "w3_snake", "w3_shroom"], "air": ["w3_wasp"], "elite": "w3_toad",
			"boss": "boss_w3_toad", "boss_id": "swamp_toad", "item": "sub:hammer", "barrier": "crack", "hint": "守る敵・反撃する敵に 気をつけて",
			"casters": [["w3_mage", 60, 35]],
			"swap": [[53, 38, "w3_orc"], [195, 38, "w3_orc"]]},
		{"file": "w3_2_roots", "stage": "w3_roots", "key": [80, 3, "w3_troll", 71, false], "theme": "roots", "title": "第3ワールド 2", "sub": "大樹の根の国", "music": "music_w3_roots", "dark": Color(0.74, 0.76, 0.7),
			"cave": [2, "loot:1600:amber:3:heartwood:2"],
			"plan": [["run","tunnel","poison","pair","pit"],["bog","steps","tunnel","run"],["columns","poison","ledges","pair"],["tunnel","bog","arena"]],
			"shafts": {}, "dir": "down", "foes": ["w3_snake", "w3_shroom", "w3_beetle", "w3_thorn"], "air": ["w3_moth"], "elite": "w3_beetle",
			"boss": "boss_w3_worm", "boss_id": "root_worm", "item": "spell:barrier", "barrier": "vines",
			"casters": [["w3_nurse", 33, 31], ["w3_mage", 25, 83]], "clear": [[74, 74, 112]],
			"swap": [[40, 34, "w3_fiend"], [39, 86, "w3_fiend"], [70, 112, "w3_troll"]]},
		{"file": "w3_3_canopy", "stage": "w3_canopy", "key": [39, 3, "w3_orc", 49, true], "theme": "canopy", "title": "第3ワールド 3", "sub": "こずえの道", "music": "music_w3_canopy", "dark": Color(0.84, 0.94, 0.84),
			"plan": [["run","caps","pair","gap"],["bridge","steps","poison"],["caps","bridge","run"],["columns","pair","ledges","pit"],["bridge","arena","gap"]],
			"shafts": {1: "kick", 3: "kick"}, "dir": "up", "foes": ["w3_flower", "w3_beetle", "w3_witch", "w3_thorn"], "air": ["w3_wasp", "w3_moth"], "elite": "w3_flower",
			"boss": "boss_w3_witch", "boss_id": "forest_witch", "item": "sub:gun", "barrier": "gate", "hint": "食人花には 魔法や飛び道具を",
			"casters": [["w3_mage", 64, 135], ["w3_summoner", 60, 31]], "clear": [[54, 62, 34]],
			"swap": [[42, 138, "w3_orc"], [48, 60, "w3_orc"]]},
		{"file": "w3_4_hollow", "stage": "w3_hollow", "key": [31, 2, "w3_guard", 39, true], "theme": "hollow", "title": "第3ワールド 4", "sub": "大樹のうろ", "music": "music_w3_hollow", "dark": Color(0.8, 0.74, 0.66),
			"cave": [1, "loot:2200:heartwood:3:glowstone:1"],
			"plan": [["pair","tunnel","ledges","poison"],["mire:30","steps","run"],["columns","tunnel","arena","pit"],["caps","bog","pair"]],
			"shafts": {0: "kick", 2: "kick"}, "dir": "up", "foes": ["w3_guard", "w3_flower", "w3_treant", "w3_witch"], "air": ["w3_mist"], "elite": "w3_guard",
			"boss": "boss_w3_knight", "boss_id": "hollow_knight", "item": "sub:mirror", "barrier": "crack", "hint": "霧の精霊は 魔法（F）でしか 倒せない",
			"casters": [["w3_guard", 81, 83], ["w3_mage", 87, 83], ["w3_guard", 37, 31], ["w3_nurse", 44, 31]],
			"swap": [[70, 112, "w3_fiend"], [43, 112, "w3_fiend"]]},
		{"file": "w3_5_mush", "stage": "w3_mush", "key": [43, 3, "w3_troll", 56, false], "theme": "mush", "title": "第3ワールド 5", "sub": "光るきのこの谷", "music": "music_w3_mush", "dark": Color(0.62, 0.56, 0.78),
			"plan": [["run","caps","poison","pair"],["caps","bog","pit","run"],["mire:36","arena"],["columns","caps","tunnel"],["poison","pair","caps","gap"]],
			"shafts": {}, "dir": "down", "foes": ["w3_shroom", "w3_treant", "w3_guard", "w3_beetle"], "air": ["w3_mist", "w3_moth"], "elite": "w3_treant",
			"boss": "boss_w3_queen", "boss_id": "spore_queen", "item": "spell:wind_blade", "barrier": "vines",
			"casters": [["w3_mage", 80, 31], ["w3_summoner", 76, 83]], "clear": [[49, 49, 112], [70, 78, 86]],
			"swap": [[42, 34, "w3_orc"], [45, 87, "w3_orc"], [55, 112, "w3_troll"]]},
		{"file": "w3_6_crown", "stage": "w3_crown", "key": [51, 1, "w3_fiend", 58, true], "theme": "crown", "title": "第3ワールド 6", "sub": "大樹のいただき", "music": "music_w3_crown", "dark": Color(0.84, 0.92, 0.8),
			"plan": [["pair","bridge","columns","poison","run"],["mire:26","caps","arena","pit"],["bridge","ledges","pair","columns","gap"]],
			"shafts": {1: "kick"}, "dir": "up", "foes": ["w3_guard", "w3_flower", "w3_treant", "w3_witch", "w3_thorn"], "air": ["w3_mist", "w3_wasp"], "elite": "w3_guard",
			"boss": "boss_w3_heart", "boss_id": "heart_of_tree", "item": "flask", "barrier": "gate",
			"casters": [["w3_mage", 104, 83], ["w3_nurse", 71, 31], ["w3_summoner", 38, 57]], "clear": [[37, 45, 60]],
			"swap": [[31, 86, "w3_fiend"], [57, 60, "w3_fiend"]]},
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
				for u in ([] if level_theme in REAL_THEMES else [3, 9, 15]):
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
				if _duels == 0:      # そのステージで最初の広場は、すばやい剣士か狩人が相手
					foes_at("w2_duelist" if level_stage.begins_with("w2") else "w3_hunter", [[int(sx(12)), fl - 2]])
				else:
					sfoe(sp, 4, fl - 3)
					sfoe(sp, 12, fl - 3)
				_duels += 1


var _duels := 0
## ワールドのステージの見た目。floor＝床の飾り、ceil＝天井からさがる飾り、glow＝たいまつの代わりに光る物 [絵, 色]（無ければ たいまつ）、
## win＝かべのあな、sky＝天気 [種類, 風, 数]
const WORLD_LOOK := {
	"beach": {"floor": ["anchor", "barrel", "crate", "reed", "rubble"], "ceil": [], "win": [], "sky": ["rain", 90.0, 40]},
	"coral": {"floor": ["coral_red", "coral_gold", "seaweed", "coral_tube", "coral_violet", "pearl"], "ceil": ["moss", "stalactite"], "glow": ["tube_worm", Color(0.4, 1.0, 0.95)], "win": ["wall_hole"], "sky": ["bubbles", 6.0, 40]},
	"town": {"floor": ["barrel", "seaweed", "crate", "anchor", "statue", "coral_tube"], "ceil": ["moss", "chain"], "win": ["window_tall", "wall_hole"], "sky": ["bubbles", 6.0, 30]},
	"temple": {"floor": ["statue", "seaweed", "rubble", "coral_violet", "pearl"], "ceil": ["moss", "chain"], "win": ["window_tall", "wall_hole"], "sky": ["bubbles", 6.0, 30]},
	"abyss": {"floor": ["ribs", "skulls", "tube_worm", "seaweed", "anchor"], "ceil": ["stalactite", "stalactite_s"], "glow": ["tube_worm", Color(0.35, 1.0, 0.95)], "win": ["wall_hole"], "sky": ["bubbles", 4.0, 24]},
	"seathrone": {"floor": ["pearl", "statue", "coral_red", "armor", "coral_violet"], "ceil": ["chain", "moss"], "win": ["window_tall", "stained"], "sky": ["bubbles", 6.0, 30]},
	"swamp": {"floor": ["reed", "dead_tree", "mush_brown", "fern", "big_tree", "skulls"], "ceil": [], "win": [], "sky": ["fireflies", 10.0, 46]},
	"roots": {"floor": ["mush_brown", "fern", "mush_blue", "skulls"], "ceil": ["root_hang", "vine"], "glow": ["mush_blue", Color(0.5, 1.0, 0.9)], "win": ["wall_hole"], "sky": ["spores", 8.0, 34]},
	"canopy": {"floor": ["fern", "flower_pink", "mush_brown", "fern"], "ceil": ["vine"], "win": ["wall_hole"], "sky": ["greenleaves", 40.0, 30]},
	"hollow": {"floor": ["amber", "mush_brown", "fern", "armor"], "ceil": ["root_hang", "vine"], "glow": ["amber", Color(1.0, 0.7, 0.25)], "win": ["wall_hole"], "sky": ["embers", 6.0, 34]},
	"mush": {"floor": ["mush_pink", "mush_blue", "mush_giant", "fern_blue"], "ceil": ["vine"], "glow": ["mush_pink", Color(1.0, 0.45, 0.85)], "win": ["wall_hole"], "sky": ["spores", 8.0, 46]},
	"crown": {"floor": ["flower_pink", "fern", "flower_pink", "statue"], "ceil": ["vine"], "win": ["wall_hole"], "sky": ["petals", 50.0, 40]},
}


## 床の行 fl に立つ飾り（下のはしを床に合わせる）
func stand_sprite(tex: String, x: float, fl: int, z := -12) -> Sprite2D:
	var h: float = (Art.tex("props/%s" % tex) as Texture2D).get_height()
	return sprite(props_group, tex, Vector2(x * T + 8.0, fl * T - h / 2.0 + 1.0), z, "Deco")


func glow_at(look: Dictionary, x: float, fl: int) -> void:      # たいまつか、光る生き物・こはく
	if look.has("glow"):
		stand_sprite(look["glow"][0], x, fl, -7)
		light(props_group, Vector2(x * T + 8.0, fl * T - 22.0), look["glow"][1], 0.8, 1.9).name = "GlowLight"
	else:
		torches([[x, fl - 3]])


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
	_duels = 0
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
	var vistas := []                 # 奥のかべが無く、外の景色が見える広間 [左, 右, 天井, 床]
	if not open:
		for sg in segs:
			var kind: String = str(sg[0]).split(":")[0]
			if kind in ["arena", "bridge", "columns", "caps", "gap", "steps"]:
				var e: int = sg[1] + sg[2] * (seg_width(sg[0]) - 1)
				vistas.append([mini(sg[1], e), maxi(sg[1], e), sg[3] - 5, sg[4]])
		for v in vistas:
			carve(v[0] + 1, v[2], v[1] - 1, v[2] + 4)       # 天井を高くする
		for k in n:
			back(X0, tops[k] - 5, W, tops[k] + H + 9)     # くりぬいた穴・水の底にも 奥のかべをはる
		for v in vistas:
			for x in range(v[0] + 1, v[1]):
				for y in range(v[2], v[3] + 9):
					back_layer.erase_cell(Vector2i(x, y))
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
	# わき道の強敵の部屋 "den": [階, 敵, 宝箱の中身]。その階の右のはしの外がわ（敵の絵ができるまでは作らない）
	var den: Array = sp.get("den", [])
	if not den.is_empty() and not ResourceLoader.exists("res://scenes/enemies/%s.tscn" % den[1]):
		den = []
	if not den.is_empty():
		var dfl: int = tops[den[0]] + H
		room(W + 1, dfl - 3, W + 3, dfl - 1)
		room(W + 4, dfl - 12, W + 35, dfl - 1)
	# 真っ暗な わき道のほら穴 "cave": [階, 宝箱の中身]。その階の右のはしの外がわ
	var cave: Array = sp.get("cave", [])
	if not cave.is_empty():
		var cfl: int = tops[cave[0]] + H
		room(W + 1, cfl - 3, W + 3, cfl - 1)
		room(W + 4, cfl - 8, W + 31, cfl - 1)
		fill(W + 13, cfl - 2, W + 16, cfl - 1)
		fill(W + 20, cfl - 8, W + 23, cfl - 5)
		fill(W + 27, cfl - 1, W + 31, cfl - 1)
	# 鍵のかかった扉 "key": [扉の列, 階, 敵, 敵の列, 強敵か]。列がマイナスなら 右のはしから数える
	var key: Array = sp["key"]
	var kfl: int = tops[key[1]] + H
	var kx: int = key[0] if key[0] >= 0 else W + key[0]
	var kfoe: int = key[3] if key[3] >= 0 else W + key[3]
	if open:
		key_cliff(kx, kfl, 4)
	else:
		key_wall(kx, tops[key[1]], kfl)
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
	var look: Dictionary = WORLD_LOOK[level_theme]
	var fi := 0
	for k in n:
		var fl: int = tops[k] + H
		var in_vista := func(x0: int, x1: int) -> bool:
			for v in vistas:
				if v[3] == fl and x1 >= v[0] and x0 <= v[1]:
					return true
			return false
		var free := func(x0: int, x1: int, y0: int) -> bool:      # 床があり、上があいている
			if fl == kfl and x1 >= kx - 1 and x0 <= kx + 2:       # 鍵の扉の前には置かない
				return false
			for x in range(x0, x1 + 1):
				if not solid.has(Vector2i(x, fl)):
					return false
				for y in range(y0, fl):
					if solid.has(Vector2i(x, y)) or plat_cells.has(Vector2i(x, y)):
						return false
			return true
		var last_win := -99
		for x in range(X0 + 2, W - 2):
			if (x - X0) % 10 == 6 and free.call(x, x, fl - 3):
				glow_at(look, x, fl)
			elif (x - X0) % 5 == 3 and not (look["floor"] as Array).is_empty() and free.call(x - 1, x + 1, fl - 3):
				var tex: String = look["floor"][(fi * 7 + k * 3 + fi / 3) % (look["floor"] as Array).size()]
				fi += 1
				if tex in ["mush_giant", "big_tree"] and not free.call(x - 3, x + 3, fl - 8):
					tex = look["floor"][0]
				stand_sprite(tex, x, fl)
				if tex in ["mush_giant", "mush_blue", "mush_pink", "tube_worm", "amber", "pearl"]:
					light(props_group, Vector2(x * T + 8.0, fl * T - 30.0), VIEW_LIGHT[level_theme], 0.4, 1.4, false).name = "GlowLight"
			if not open and (x - X0) % 7 == 4 and not (look["ceil"] as Array).is_empty() and not in_vista.call(x - 1, x + 1) and solid.has(Vector2i(x, tops[k] - 1)) and not solid.has(Vector2i(x, tops[k])):
				hang(look["ceil"][(x / 7 + k) % (look["ceil"] as Array).size()], [[x + 0.5, tops[k]]])
			# かべのあな：外の景色が見える
			if not (look["win"] as Array).is_empty() and x - last_win > 17 and not in_vista.call(x, x + 11) and x + 12 < W:
				var clear_wall := true
				for cx in range(x, x + 11):
					for cy in range(tops[k], tops[k] + 9):
						if solid.has(Vector2i(cx, cy)):
							clear_wall = false
				if clear_wall:
					var wn: String = look["win"][(x / 18 + k) % (look["win"] as Array).size()]
					if wn == "wall_hole":
						opening("wall_hole", x, tops[k] + 1)
					elif wn == "window_tall":
						opening("window_tall", x + 1, tops[k] + 1)
						opening("window_tall", x + 6, tops[k] + 1)
					else:
						opening("window_tall", x + 4, tops[k] + 1)
					last_win = x
	for v in vistas:       # 広間のはしの柱・たれた つる
		for x in [v[0], v[1]]:
			if level_theme in STONE_THEMES:
				if solid.has(Vector2i(x, v[3])) and not solid.has(Vector2i(x, v[3] - 1)):
					column(x, v[2] + 5, v[3])
		if not (look["ceil"] as Array).is_empty():
			for x in range(v[0] + 2, v[1] - 1, 4):
				if solid.has(Vector2i(x, v[2] - 1)):
					hang(look["ceil"][(x / 4) % (look["ceil"] as Array).size()], [[x + 0.5, v[2]]])
	for c in [[gx + 12, 0], [gx + 21, 1], [gx + 30, 0], [gx + 38, 1]]:      # ボスの部屋
		if level_theme in ["town", "temple", "seathrone"]:
			opening("window_big" if c[1] == 0 else "stained_tall", c[0] - 2, bfl - 14)
		else:
			opening("wall_hole", c[0] - 4, bfl - 14 + c[1])
		if not (look["floor"] as Array).is_empty():
			stand_sprite(look["floor"][c[1]], c[0] + 3, bfl)
	if not (look["ceil"] as Array).is_empty():
		for x in range(gx + 5, gx + 46, 7):
			hang(look["ceil"][x % (look["ceil"] as Array).size()], [[x, bfl - 16]])
	for x in [gx + 6, gx + 18, gx + 28, gx + 41]:
		glow_at(look, x, bfl)
	weather(look["sky"][0], [], sp["dark"], look["sky"][1], look["sky"][2])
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
	# ---- わき道の強敵と宝箱
	if not den.is_empty():
		var dfl: int = tops[den[0]] + H
		var grp := stage + "_den"
		for e in drop(enemies_group, "enemies/" + str(den[1]), [[W + 25, dfl - 2]]):
			e.add_to_group(grp, true)
		chest(W + 33, dfl - 2, den[2])
		(points_group.get_child(-1) as Node).set("guard_group", grp)
		torches([[W + 6, dfl - 4], [W + 14, dfl - 4], [W + 22, dfl - 4], [W + 30, dfl - 4]])
		hint(W - 7.0, dfl - 7, "この奥に とても強い番人")
	# ---- 真っ暗な ほら穴（わき道の行き止まりだけ。本道の一部だけを 暗くしない）
	if not cave.is_empty():
		var cfl: int = tops[cave[0]] + H
		var foes: Array = sp["foes"]
		foes_at(foes[0], [[W + 15, cfl - 4]])
		foes_at(foes[1], [[W + 22, cfl - 3]])
		foes_at(foes[0], [[W + 25, cfl - 3]])
		if not (look["floor"] as Array).is_empty():
			for x in [W + 7, W + 10, W + 24]:
				stand_sprite(look["floor"][0], x, cfl)
		chest(W + 30, cfl - 3, cave[1])
		dark_zone(W + 1, cfl - 9, W + 33, cfl + 1, Vector4(48, 20, 40, 32), [[W + 5, cfl - 2, true], [W + 18, cfl - 2, false], [W + 28, cfl - 3, false]])
		hint(W - 6.0, cfl - 7, "この先は 真っ暗。松明がいる\n灯す間は MPがへる")
	# ---- 癒やし手・召喚士・魔術師（world_specs の casters：[敵, 列, 部屋の中の行]）。clear＝召喚士だけの広間にするため、先にいた敵をどける [左, 右, 床の行]
	for c in sp.get("clear", []):
		for e in enemies_group.get_children():
			if e.position.x >= c[0] * T and e.position.x < (c[1] + 1) * T and e.position.y <= c[2] * T + 1.0 and e.position.y > (c[2] - 9) * T:
				enemies_group.remove_child(e)
				e.free()
	# swap：前からいる敵を 別の敵に入れかえる [列, 床の行, 新しい敵]
	for c in sp.get("swap", []):
		var old: Node2D = null
		for e in enemies_group.get_children():
			if absf(e.position.x / T - c[0] - 0.5) < 1.5 and absf(e.position.y / T - c[1]) < 1.5 and (old == null or absf(e.position.x / T - c[0] - 0.5) < absf(old.position.x / T - c[0] - 0.5)):
				old = e
		if old == null:
			print("SWAP NG ", sp["file"], " ", c)
			continue
		var at := old.position
		enemies_group.remove_child(old)
		old.free()
		put(enemies_group, "enemies/" + str(c[2]), at.x / T, at.y / T)
	for c in sp.get("casters", []):
		foes_at(c[0], [[c[1], c[2]]])
	# 鍵を持つ敵：その列の近くに同じ敵がいれば その敵、いなければ 近くの敵と入れかえる
	var keeper: Node2D = null
	for e in enemies_group.get_children():
		var ex: float = e.position.x / T - 0.5
		if absf(ex - kfoe) < 3.0 and e.position.y <= kfl * T + 1.0 and e.position.y > (kfl - 6) * T and not e.scene_file_path.get_file().get_basename() in sp["air"]:
			if keeper == null or absf(ex - kfoe) < absf(keeper.position.x / T - 0.5 - kfoe):
				keeper = e
	if keeper != null:
		enemies_group.remove_child(keeper)
		keeper.free()
	key_foe(key[2], kfoe, kfl - 2, key[4])
	key_door(-1 if right[key[1]] else 1)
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
