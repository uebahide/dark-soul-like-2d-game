class_name ThrownCorpse
extends Node2D
## 大ダコが投げつける、おぼれた水夫。回りながら飛んで、床に落ちるとしばらくして くずれる。盾で受けられる

static var TEX: Texture2D = HdTex.of(preload("res://assets/sprites/octo_corpse.png"))

var damage := 16.0
var velocity := Vector2.ZERO
var _look := Sprite2D.new()
var _t := 0.0
var _down := -1.0


static func make(parent: Node, pos: Vector2, speed: Vector2, damage_: float) -> ThrownCorpse:
	var b := ThrownCorpse.new()
	b.damage = damage_
	b.velocity = speed
	b._look.texture = TEX
	b._look.flip_h = speed.x > 0.0
	b.add_child(b._look)
	b.z_index = 3
	parent.add_child(b)
	b.global_position = pos
	b.add_to_group("thrown_corpses")
	return b


func _physics_process(delta: float) -> void:
	_t += delta
	if _down >= 0.0:
		_down += delta
		modulate.a = clampf((1.6 - _down) / 0.6, 0.0, 1.0)
		if _down > 1.6:
			queue_free()
		return
	velocity.y += 560.0 * delta
	_look.rotation += signf(velocity.x) * 9.0 * delta
	var step := velocity * delta
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, global_position + step + Vector2(0, 9), 1))
	if not hit.is_empty() and velocity.y > 0.0:
		global_position = (hit.position as Vector2) - Vector2(0, 9)
		_look.rotation = 0.0
		_down = 0.0
		Game.sfx("land", -2.0)
		return
	global_position += step
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null and damage > 0.0:
		var to := global_position - p.global_position
		if absf(to.x) < 24.0 and to.y > -50.0 and to.y < 8.0:
			if p.take_hit(damage, global_position.x - signf(velocity.x) * 20.0, 190.0, false):
				damage = 0.0
	if _t > 4.0:
		queue_free()
