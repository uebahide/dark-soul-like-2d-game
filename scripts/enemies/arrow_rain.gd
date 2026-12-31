class_name ArrowRain
extends Node2D
## 空から落ちてくる矢（骨の弓の射手）。先に地面へ赤い印を出し、少したつと落ちる。防御できない

const ARROW := preload("res://assets/sprites/bone_arrow.png")
const WARN := 0.95           ## 印が出てから、ささるまでの秒数
const FALL := 0.16           ## 落ちてくるのが見えている秒数
const STAY := 1.0            ## ささったまま残る秒数
const WIDTH := 11.0          ## 当たる幅（中心から左右へ）

var damage := 14.0
var delay := 0.0
var _t := 0.0
var _landed := false


## 下にある地面をさがして、そこに落とす。地面がなければ何もしない
static func make(parent: Node, pos: Vector2, damage_: float, delay_ := 0.0) -> void:
	var space: PhysicsDirectSpaceState2D = parent.get_world_2d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(pos, pos + Vector2(0, 130), 9))
	if hit.is_empty() or hit.position.y <= pos.y + 0.5:
		return
	var r := ArrowRain.new()
	r.damage = damage_
	r.delay = delay_
	r.z_index = 4
	parent.add_child(r)
	r.global_position = hit.position
	r.add_to_group("arrow_rain")


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	var t := _t - delay
	if t >= WARN and not _landed:
		_landed = true
		Game.sfx("hit", -14.0)
		var p := get_tree().get_first_node_in_group("player") as Player
		if p != null:
			var to := p.global_position - global_position
			if absf(to.x) < WIDTH and to.y < 8.0 and to.y > -60.0:
				p.take_hit(damage, global_position.x, 90.0, true)
	if t >= WARN + STAY:
		queue_free()


func _draw() -> void:
	var t := _t - delay
	if t < 0.0:
		return
	if t < WARN:
		var k := t / WARN
		draw_set_transform(Vector2(0, -1), 0.0, Vector2(1.0, 0.25))
		draw_circle(Vector2.ZERO, WIDTH + 2.0, Color(1.0, 0.2, 0.15, 0.15 + 0.35 * k))
		draw_arc(Vector2.ZERO, lerpf(22.0, WIDTH, k), 0.0, TAU, 20, Color(1.0, 0.35, 0.25, 0.9), 1.5)
	if t >= WARN - FALL:
		var up := maxf(0.0, (WARN - t) / FALL) * 190.0
		var a := clampf((WARN + STAY - t) * 3.0, 0.0, 1.0)
		draw_set_transform(Vector2(0, -8.0 - up), PI / 2.0, Vector2(0.5, 0.5))      # 2倍細かい絵
		draw_texture(ARROW, -ARROW.get_size() / 2.0, Color(1, 1, 1, a))
