class_name Icicle
extends Node2D
## 天井のつらら。下を主人公が通ると、ふるえてから落ちる（一度落ちたら、しばらくして また生える）。

@export var drop := 160.0        ## 床までの高さ（ドット）
@export var damage := 16.0
@export var wait := 0.45         ## ふるえてから落ちるまで（秒）

var _state := 0     # 0=ぶらさがる、1=ふるえる、2=落ちる、3=くだけた
var _t := 0.0
var _v := 0.0
var _hit := false

@onready var sprite: Sprite2D = $Sprite


func _physics_process(delta: float) -> void:
	_t += delta
	var p := get_tree().get_first_node_in_group("player") as Player
	match _state:
		0:
			if p != null and absf(p.global_position.x - global_position.x) < 30.0 \
					and p.global_position.y > global_position.y and p.global_position.y < global_position.y + drop + 20.0:
				_state = 1
				_t = 0.0
				Game.sfx("clang", -14.0, 0.2)
		1:
			sprite.position.x = sin(_t * 70.0) * 1.5
			if _t > wait:
				_state = 2
				_v = 0.0
		2:
			_v += 900.0 * delta
			sprite.position.y += _v * delta
			var tip := sprite.global_position + Vector2(0, 30)
			if not _hit and p != null and absf(p.global_position.x - tip.x) < 13.0 and absf(p.global_position.y - 18.0 - tip.y) < 26.0:
				_hit = true
				p.take_hit(damage, tip.x, 90.0)
			if sprite.position.y >= drop - 26.0:
				_state = 3
				_t = 0.0
				sprite.visible = false
				Game.sfx("clang", -8.0, 0.2)
				_shatter()
		3:
			if _t > 6.0:
				_state = 0
				_hit = false
				sprite.visible = true
				sprite.position = Vector2.ZERO
				create_tween().tween_property(sprite, "scale:y", 1.0, 0.6).from(0.1)


func _shatter() -> void:
	var c := CPUParticles2D.new()
	c.position = Vector2(0, drop - 4.0)
	c.one_shot = true
	c.emitting = true
	c.explosiveness = 1.0
	c.amount = 14
	c.lifetime = 0.6
	c.direction = Vector2.UP
	c.spread = 70.0
	c.initial_velocity_min = 50.0
	c.initial_velocity_max = 130.0
	c.gravity = Vector2(0, 420)
	c.scale_amount_min = 1.0
	c.scale_amount_max = 2.5
	c.color = Color(0.8, 0.92, 1.0)
	add_child(c)
	c.finished.connect(c.queue_free)
