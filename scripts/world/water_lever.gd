extends StaticBody2D
## 水門のレバー。たたくと、大空洞の水の高さが変わる。step＝何番目の高さか（0 は いっぱいまで上げる。何度でも動かせる）

@export var step := 1
@export var text := "水が ひいていく"
@export var stage := ""

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	if step > 0 and Game.collected.has("%s_water_%d" % [stage, step]):
		_done()


func _done() -> void:
	sprite.flip_v = true
	sprite.modulate = Color(0.6, 0.6, 0.65)


func take_hit(_damage: float, _from_x: float, _poise := 1.0, _knockback := 0.0) -> bool:
	var w := get_tree().get_first_node_in_group("water_level") as WaterLevel
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if w == null or p == null or p.global_position.distance_to(global_position) > 90.0:
		return false
	if step == 0 and w.rising or step > 0 and Game.collected.has("%s_water_%d" % [stage, step]):
		return false
	Game.sfx("clang", 0.0, 0.0)
	Game.banner.emit(text, "", Color(0.72, 0.9, 1.0))
	if step > 0:
		_done()
	w.move_to(step)
	return true
