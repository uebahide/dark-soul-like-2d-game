extends StaticBody2D
## 光の水晶。技「光の刃」（F）を当てると光り、同じ名前（link）の とびらが開く。

@export var link := ""           ## つながっている とびらの名前

var _on := false
var _hint_wait := 0.0


func _ready() -> void:
	add_to_group("switches")
	if Game.collected.has(link):
		_light_up()


func _process(delta: float) -> void:
	_hint_wait -= delta


## 光の刃が当たったとき
func light_hit() -> void:
	if _on:
		return
	Game.collected.append(link)
	Game.save_game()
	Game.sfx("skill", -2.0)
	Game.banner.emit("とびらが開いた", "", Color(0.7, 0.9, 1.0))
	_light_up()
	for g in get_tree().get_nodes_in_group("switch_gates"):
		if g.link == link:
			g.open()


func take_hit(_damage: float, _from_x: float, _poise := 1.0, _knockback := 0.0) -> bool:
	if not _on and _hint_wait <= 0.0:
		_hint_wait = 5.0
		Game.banner.emit("光の水晶", "光の刃（F）にだけ 反応する", Color(0.7, 0.9, 1.0))
	return false


func _light_up() -> void:
	_on = true
	$Sprite.modulate = Color(1.8, 1.8, 1.4)
	$Light.energy = 1.4
