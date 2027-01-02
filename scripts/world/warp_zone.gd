class_name WarpZone
extends Node2D
## かがり火の横の「転移の石」：火がともると青く光り、調べると鍛冶場（錬成所の部屋）へ飛ぶ。
## かがり火（scenes/props/bonfire.tscn）の子。飛ぶ中身は smith_door.gd、帰りは部屋の smith_exit.gd。
##
## 絵：tools/art3d/camp3.py の camp_warp（assets/props/camp_warp）。光の柱と粒は この下で描く
## 置く場所を変えたいとき：下の WARP_X（かがり火から右へ何ドットか。マイナスは左）

const WARP_X := 62.0            ## 転移の石の場所
const FADE := 1.2               ## 火をともしてから 現れるまでの秒
const WALL_PAN := 1.6           ## いばらの壁まで カメラが動く秒
const WALL_STAY := 1.6          ## 言葉を閉じたあと、いばらを映したまま じっとする秒（早く閉じても、着いてから これだけは見せる）
const WALL_BACK := 2.4          ## 主人公まで ゆっくり もどる秒
const GLOW := Color(0.45, 0.72, 1.0)       ## 光の色

var _bonfire: Node
var _shown := false
var _door: Area2D
var _t := 0.0
var _fx: Node2D


func _ready() -> void:
	_bonfire = get_parent()
	position.x = WARP_X
	var s := Sprite2D.new()
	s.name = "Stone"
	s.texture = load("res://assets/props/camp_warp.tres")      # 道を全部書く（ブラウザ版を作る道具が、使う絵を この字で見つける）
	s.offset = Vector2(0, -(s.texture.get_height() / 2.0 - 3))
	add_child(s)
	# 光の柱と のぼる粒（足し算で光らせる）
	_fx = Node2D.new()
	_fx.name = "Glow"
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_fx.material = m
	_fx.draw.connect(_draw_glow)
	add_child(_fx)
	var light := PointLight2D.new()
	light.name = "Light"
	light.texture = load("res://assets/props/light.png")
	light.color = GLOW
	light.energy = 0.9
	light.texture_scale = 0.7
	light.position = Vector2(0, -14)
	add_child(light)
	# 調べる所（smith_door.gd が、親の親＝かがり火を見る）
	_door = Area2D.new()
	_door.name = "Door"
	_door.collision_layer = 0
	_door.collision_mask = 2
	_door.set_script(load("res://scripts/world/smith_door.gd"))
	var c := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(30, 40)
	c.shape = r
	c.position = Vector2(0, -20)
	_door.add_child(c)
	add_child(_door)
	_shown = _lit()
	visible = _shown
	_door.set_deferred("monitoring", _shown)
	_settle()


func _process(delta: float) -> void:
	_t += delta
	if not _dust.is_empty() or _flash > 0.0:
		_draw_dust(delta)
	if visible:
		_fx.queue_redraw()
	if _calling:
		return
	if _waiting() and _bonfire.lit:
		var p := get_tree().get_first_node_in_group("player") as Player
		if p != null and p.state == Player.State.FREE and p.controllable and p.is_on_floor() and absf(p.global_position.x - _bonfire.global_position.x) < 70.0 \
				and absf(p.global_position.y - _bonfire.global_position.y) < 40.0 and not get_tree().paused:
			_call(p)
		return
	var on := _lit()
	if on == _shown:
		return
	_shown = on
	_door.set_deferred("monitoring", on)
	if on:                       # 火がともった：ゆっくり現れる
		visible = true
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, FADE)
	else:
		visible = false
		_door.release()


func _lit() -> bool:
	return _bonfire != null and _bonfire.visible and _bonfire.get("lit") == true and Game.level_path != Game.SMITH_ROOM \
			and _bonfire.bonfire_id != Game.FIRST_FIRE and Game.forge_open()


## 2個めの かがり火で、鍛冶場への道が まだ ひらいていないか
func _waiting() -> bool:
	return _bonfire.get("bonfire_id") == Game.SECOND_FIRE and not Game.forge_open() and Game.level_path != Game.SMITH_ROOM


var _calling := false
var _pan: Tween              # いばらの壁へ カメラを動かしている間
var _dust: Array = []
var _rise := 1.0            # 石が 地面から出ている割合

## 2個めの かがり火に はじめて火をともした時：地面がゆれて 転移の石がせり上がり、鍛冶屋の声がする
func _call(p: Player) -> void:
	_calling = true
	var scene := get_tree().current_scene
	var hud = scene.get("hud")
	p.controllable = false
	p.velocity = Vector2.ZERO
	p._invincible = maxf(p._invincible, 60.0)
	var foes: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_physics_processing():
			e.set_physics_process(false)
			foes.append(e)
	await get_tree().create_timer(1.3).timeout
	if hud != null:
		hud.visible = false
	p._set_facing(1 if global_position.x > p.global_position.x else -1)
	var t := create_tween()
	t.tween_property(p.camera, "look:x", 46.0, 1.0).set_trans(Tween.TRANS_SINE)
	# ゆれて、土の中から 石が せり上がる
	var s: Sprite2D = $Stone
	var full := s.texture.get_size()
	var base := s.offset.y + full.y * 0.5
	s.region_enabled = true
	_fx.modulate.a = 0.0
	$Light.energy = 0.0
	visible = true
	modulate.a = 1.0
	Game.sfx("slam", -4.0)
	var k := 0.0
	var beat := 0.0
	while k < 1.0:
		var d := get_process_delta_time()
		k = minf(1.0, k + d / 2.0)
		beat -= d
		if beat <= 0.0:
			beat = 0.28
			p.shake(2.2 + 2.0 * k)
			Game.sfx("land", -6.0 + 3.0 * k)
			for i in 9:
				_dust.append([Vector2(randf_range(-24, 24), -2), Vector2(randf_range(-34, 34), randf_range(-70, -18)), randf_range(0.5, 1.1), randf_range(1.0, 3.2), randf() < 0.4])
		_rise = ease(k, 0.6)
		var h := full.y * _rise
		s.region_rect = Rect2(0, 0, full.x, maxf(1.0, h))
		s.offset = Vector2(0, base - h * 0.5)
		await get_tree().process_frame
	s.region_enabled = false
	s.offset.y = base - full.y * 0.5
	# 青く目ざめる
	p.shake(5.0)
	Game.sfx("bonfire", 0.0, 0.0)
	Game.sfx("soul", -2.0)
	_flash = 1.0
	t = create_tween().set_parallel()
	t.tween_property(_fx, "modulate:a", 1.0, 0.5)
	t.tween_property($Light, "energy", 0.9, 0.5)
	# 掘り返された土から、骨と 古いお金が とびだす（骨の剣に足りない分）
	var short := Game.first_sword_short()
	for m in short:
		LootDrop.spawn(scene, global_position + Vector2(-6, -18), m, int(short[m]), true)
	await get_tree().create_timer(1.1).timeout
	var wall: Node2D = get_tree().get_first_node_in_group("thorn_walls")
	await TalkBox.say(scene, "鍛冶屋の声", [
		"……その火、たしかに 見えたぞ。\nこの森に、まだ 歩ける者が いたとはな。",
		"その石は、わしの鍛冶場へ つながっておる。\n足もとの骨を 拾って、持ってこい。",
		"この先の いばらは、ただの剣では 切れん。\nまずは 骨の剣を 打ってやろう。"],
		func(i: int) -> void:
			if i == 2 and wall != null:
				_pan = create_tween()
				_pan.tween_property(p.camera, "look", Vector2(wall.global_position.x - p.global_position.x - 30.0, -48.0), WALL_PAN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT))
	if _pan != null and _pan.is_running():
		await _pan.finished
	await get_tree().create_timer(WALL_STAY).timeout
	t = create_tween()
	t.tween_property(p.camera, "look", Vector2.ZERO, WALL_BACK).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	Game.collected.append(Game.FORGE_OPEN)
	Game.goal_item = "bone_sword"
	Game.save_game()
	for e in foes:
		if is_instance_valid(e):
			e.set_physics_process(true)
	if hud != null:
		hud.visible = true
	p._invincible = 1.0
	p.controllable = true
	_shown = true
	_door.set_deferred("monitoring", true)
	_calling = false
	Game.banner.emit("鍛冶場への道が ひらいた", "転移の石から 行ける", Color(0.7, 0.86, 1.0))


var _flash := 0.0

func _draw_dust(d: float) -> void:
	for q in _dust:
		q[0] += q[1] * d
		q[1].y += 150.0 * d
		q[2] -= d
	_dust = _dust.filter(func(q): return q[2] > 0.0)
	_flash = maxf(0.0, _flash - d * 1.4)
	queue_redraw()


func _draw() -> void:
	for q in _dust:
		if q[4]:
			draw_rect(Rect2(q[0] - Vector2(1, 1), Vector2(2, 2)), Color(0.30, 0.21, 0.15, minf(1.0, q[2] * 3.0)))
		else:
			draw_circle(q[0], q[3] * (2.0 - q[2]), Color(0.55, 0.43, 0.32, 0.3 * q[2]))
	if _flash > 0.0:
		var r := (1.0 - _flash) * 150.0
		draw_arc(Vector2(0, -16), r, 0.0, TAU, 48, Color(0.7, 0.88, 1.0, _flash), 3.0 * _flash + 0.5, true)
		draw_circle(Vector2(0, -16), 46.0 * _flash, Color(0.8, 0.92, 1.0, 0.5 * _flash))


func _draw_glow() -> void:
	var pulse := 0.75 + 0.25 * sin(_t * 2.2)
	# うすい光の柱（下ほど明るい）
	for i in 6:
		var w := 19.0 - i * 2.6
		var col := Color(GLOW.r, GLOW.g, GLOW.b, 0.11 * pulse)
		_fx.draw_polygon(PackedVector2Array([Vector2(-w, -5), Vector2(w, -5), Vector2(w * 0.8, -44 - i * 3), Vector2(-w * 0.8, -44 - i * 3)]),
				PackedColorArray([col, col, Color(col, 0.0), Color(col, 0.0)]))
	# のぼる粒
	for i in 9:
		var k := fmod(_t * (0.22 + 0.05 * (i % 3)) + i * 0.137, 1.0)
		var x := sin(i * 2.4 + _t * 0.9) * (15.0 - k * 6.0)
		var a := sin(k * PI) * 0.9
		_fx.draw_rect(Rect2(x - 0.5, -6.0 - k * 42.0, 1, 1 + (i % 2)), Color(0.75, 0.9, 1.0, a))


## 地面が少し かたむいていても、地面の上に置く
func _settle() -> void:
	if not is_inside_tree():
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var from := Vector2(global_position.x, get_parent().global_position.y - 20.0)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 44.0), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		global_position.y = hit["position"].y
