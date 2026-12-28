class_name ShotTarget
extends StaticBody2D
## 的（まと）。弓・投げナイフ・銃・ブーメラン・氷のやりを当てると、同じ名前（link）の格子（barrier.gd の gate）が開く。

@export var link := ""

var _on := false
var _t := 0.0


func _ready() -> void:
	_on = Game.collected.has(link)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func arrow_hit() -> void:
	if _on:
		return
	_on = true
	Game.collected.append(link)
	Game.save_game()
	Game.sfx("skill", -2.0)
	Game.banner.emit("とびらが開いた", "", Color(0.7, 0.9, 1.0))
	for g in get_tree().get_nodes_in_group("switch_gates"):
		if g.link == link:
			g.open()


func take_hit(_damage: float, _from_x: float, _poise := 1.0, _knockback := 0.0) -> bool:
	return false


func _draw() -> void:
	var glow := 0.0 if _on else 0.5 + 0.5 * sin(_t * 4.0)
	draw_circle(Vector2.ZERO, 9.0, Color(0.9, 0.9, 0.85))
	draw_circle(Vector2.ZERO, 6.5, Color(0.3, 0.7, 0.4) if _on else Color(0.85, 0.2 + glow * 0.15, 0.2))
	draw_circle(Vector2.ZERO, 3.5, Color(0.9, 0.9, 0.85))
	draw_circle(Vector2.ZERO, 1.5, Color(0.3, 0.7, 0.4) if _on else Color(0.85, 0.2, 0.2))
