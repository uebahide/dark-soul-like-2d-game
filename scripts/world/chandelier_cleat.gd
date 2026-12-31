extends StaticBody2D
## くさりの止め具。たたくと、同じ link のシャンデリアが落ちる（link が "gate:◯◯" なら とびらが開く レバーになる）。

@export var link: NodePath            ## つながっているシャンデリア
@export var gate_link := ""           ## とびらを開けるレバーとして使うとき：とびらの名前（switch_gate と同じ link）
@export var done_text := "下のとびらが開いた"   ## 動かしたときに出す言葉

var _on := false

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	if gate_link != "" and Game.collected.has(gate_link):
		_done()


func take_hit(_damage: float, _from_x: float, _poise := 1.0, _knockback := 0.0) -> bool:
	if _on or (gate_link != "" and not _in_sight()):
		return false
	_pull()
	return true


## とびらのレバーは、主人公とのあいだに かべや とじた扉があると動かない（かべごしの剣・魔法で 近道が開くのを防ぐ）
func _in_sight() -> bool:
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p == null:
		return true
	var space := get_world_2d().direct_space_state
	for y in [-8.0, -20.0, -34.0]:
		if space.intersect_ray(PhysicsRayQueryParameters2D.create(p.global_position + Vector2(0, y), $Shape.global_position, 1)).is_empty():
			return true
	return false


func _pull() -> void:
	_done()
	if gate_link != "":
		Game.collected.append(gate_link)
		Game.save_game()
		Game.banner.emit(done_text, "", Color(0.9, 0.88, 0.8))
		Game.sfx("clang", 0.0, 0.0)
		for g in get_tree().get_nodes_in_group("switch_gates"):
			if g.link == gate_link:
				g.open()
	else:
		var c := get_node_or_null(link) as Chandelier
		if c != null:
			c.fall()


func arrow_hit() -> void:
	take_hit(0.0, 0.0)


func _done() -> void:
	_on = true
	sprite.flip_v = true
	sprite.modulate = Color(0.6, 0.6, 0.65)
