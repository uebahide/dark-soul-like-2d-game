class_name FoamBubble
extends Node2D
## ゆっくり ただよう泡（岩がに）。さわると はじけて傷つく。盾で受けられる。剣をふると わって消せる

var damage := 8.0
var velocity := Vector2.ZERO
var radius := 6.0
var life := 3.6
var _t := 0.0
var _pop := 0.0


static func make(parent: Node, pos: Vector2, speed: Vector2, damage_: float, radius_ := 6.0) -> FoamBubble:
	var b := FoamBubble.new()
	b.damage = damage_
	b.velocity = speed
	b.radius = radius_
	b.z_index = 3
	parent.add_child(b)
	b.global_position = pos
	b.add_to_group("foam_bubbles")
	return b


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _pop > 0.0:
		_pop -= delta
		if _pop <= 0.0:
			queue_free()
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	var want := Vector2(signf(velocity.x) * 26.0, sin(_t * 2.6 + radius) * 14.0)
	if p != null:
		var to := p.global_position + Vector2(0, -20) - global_position
		want += to.normalized() * 24.0
		if absf(to.x) < 9.0 + radius and absf(to.y) < 20.0 + radius:
			p.take_hit(damage, global_position.x, 60.0, false)
			_burst()
			return
		if p.state == Player.State.ATTACK and absf(to.x) < 44.0 and absf(to.y) < 34.0 and -to.x * p.facing > 0.0 and _t > 0.3:
			_burst()
			return
	velocity = velocity.lerp(want, 1.0 - exp(-2.2 * delta))
	global_position += velocity * delta
	if _t > life:
		_burst()


func _burst() -> void:
	_pop = 0.18
	Game.sfx("hit", -20.0)


func _draw() -> void:
	if _pop > 0.0:
		var k := 1.0 - _pop / 0.18
		for i in 7:
			var d := Vector2.from_angle(i * TAU / 7.0)
			draw_line(d * radius * (0.9 + k * 0.5), d * radius * (1.2 + k), Color(0.85, 1.0, 1.0, 1.0 - k), 1.0)
		return
	var r := radius * minf(1.0, _t * 4.0 + 0.3) * (1.0 + sin(_t * 7.0) * 0.05)
	draw_circle(Vector2.ZERO, r, Color(0.5, 0.8, 0.85, 0.28))
	draw_arc(Vector2.ZERO, r, 0, TAU, 20, Color(0.8, 0.98, 1.0, 0.9), 1.0)
	draw_circle(Vector2(-r * 0.35, -r * 0.4), maxf(1.0, r * 0.2), Color(1, 1, 1, 0.95))
