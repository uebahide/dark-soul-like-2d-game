class_name HeartKnot
extends AnimatableBody2D
## 大樹の心臓に 樹液をおくる「根のこぶ」。何回か斬ると つぶれる（強い武器でも 回数は同じ）

static var TEX: Texture2D = HdTex.of(preload("res://assets/sprites/heart_knot.png"))

static var _dark: ShaderMaterial

var heart: Node2D
var need := 3
var left := 3
var alive := true
var _t := 0.0
var _shake := 0.0
var _last := -9.0
var _shape := CollisionShape2D.new()
var _sprite := Sprite2D.new()


## 敵の絵と同じ「色×色」の濃さで出す（flash.gdshader と そろえる）
static func dark() -> ShaderMaterial:
	if _dark == null:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nvoid fragment() { COLOR.rgb *= COLOR.rgb; }"
		_dark = ShaderMaterial.new()
		_dark.shader = sh
	return _dark


static func make(heart_: Node2D, parent: Node, pos: Vector2, need_: int) -> HeartKnot:
	var k := HeartKnot.new()
	k.heart = heart_
	k.need = need_
	k.left = need_
	k.sync_to_physics = false
	k.collision_layer = 4
	k.collision_mask = 0
	k.z_index = 1
	var r := RectangleShape2D.new()
	r.size = Vector2(34, 34)
	k._shape.shape = r
	k._shape.position = Vector2(0, -17)
	k.add_child(k._shape)
	k._sprite.texture = TEX
	k._sprite.hframes = 4
	k._sprite.material = dark()
	k._sprite.position = Vector2(0, -20)
	k.add_child(k._sprite)
	parent.add_child(k)
	k.global_position = pos
	k.add_to_group("heart_knots")
	return k


func _physics_process(delta: float) -> void:
	_t += delta
	_shake = maxf(0.0, _shake - delta)
	if not is_instance_valid(heart):
		queue_free()
		return
	_sprite.position.x = sin(_t * 70.0) * _shake * 10.0
	if alive:
		_sprite.frame = 2 if left == 1 else int(_t * 3.0) % 2
	else:
		_sprite.frame = 3
	_sprite.scale = _sprite.scale.move_toward(Vector2.ONE, delta * 2.0)


func regrow() -> void:
	alive = true
	left = need
	_sprite.scale = Vector2(0.4, 0.3)
	set_deferred("collision_layer", 4)


func wither() -> void:
	alive = false
	set_deferred("collision_layer", 0)


func take_hit(_damage: float, _from_x: float, _poise := 1.0, _knock := 90.0) -> bool:
	var now := Engine.get_physics_frames() / 60.0
	if not alive or now - _last < 0.12:
		return false
	_last = now
	left -= 1
	_shake = 0.25
	Game.sfx("hit", -2.0)
	if left <= 0:
		wither()
		Game.sfx("slam", -4.0)
		heart.call("knot_broken")
	return true
