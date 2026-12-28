extends StaticBody2D
## 水晶でひらく とびら。同じ名前（link）の「光の水晶」が光ると開く。

@export var link := ""


func _ready() -> void:
	add_to_group("switch_gates")
	if Game.collected.has(link):
		queue_free()


func open() -> void:
	Game.sfx("clang", -2.0, 0.0)
	queue_free()
