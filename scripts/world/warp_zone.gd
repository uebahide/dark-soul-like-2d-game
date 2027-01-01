class_name WarpZone
extends Node2D
## かがり火の横の「転移の石」：火がともると青く光り、調べると鍛冶場（錬成所の部屋）へ飛ぶ。
## かがり火（scenes/props/bonfire.tscn）の子。飛ぶ中身は smith_door.gd、帰りは部屋の smith_exit.gd。
##
## 絵：tools/art3d/camp3.py の camp_warp（assets/props/camp_warp）。光の柱と粒は この下で描く
## 置く場所を変えたいとき：下の WARP_X（かがり火から右へ何ドットか。マイナスは左）

const WARP_X := 62.0            ## 転移の石の場所
const FADE := 1.2               ## 火をともしてから 現れるまでの秒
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
	if visible:
		_fx.queue_redraw()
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
	return _bonfire != null and _bonfire.visible and _bonfire.get("lit") == true and Game.level_path != Game.SMITH_ROOM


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
