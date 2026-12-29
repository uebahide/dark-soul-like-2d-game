extends StaticBody2D
## くさりの止め具。たたくと、同じ link のシャンデリアが落ちる（link が "gate:◯◯" なら とびらが開く レバーになる）。

@export var link: NodePath            ## つながっているシャンデリア
@export var gate_link := ""           ## とびらを開けるレバーとして使うとき：とびらの名前（switch_gate と同じ link）

var _on := false

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	if gate_link != "" and Game.collected.has(gate_link):
		_done()


func take_hit(_damage: float, _from_x: float, _poise := 1.0, _knockback := 0.0) -> bool:
	if _on:
		return false
	_done()
	if gate_link != "":
		Game.collected.append(gate_link)
		Game.save_game()
		Game.banner.emit("下のとびらが開いた", "", Color(0.9, 0.88, 0.8))
		Game.sfx("clang", 0.0, 0.0)
		for g in get_tree().get_nodes_in_group("switch_gates"):
			if g.link == gate_link:
				g.open()
	else:
		var c := get_node_or_null(link) as Chandelier
		if c != null:
			c.fall()
	return true


func arrow_hit() -> void:
	take_hit(0.0, 0.0)


func _done() -> void:
	_on = true
	sprite.flip_v = true
	sprite.modulate = Color(0.6, 0.6, 0.65)
