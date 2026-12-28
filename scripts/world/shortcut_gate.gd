extends Interactable
## 近道のとびら。決まった側からだけ開けられる。一度開けると、ずっと開いたまま。

@export var gate_id := ""          ## ゲーム全体で重ならない名前
@export var open_from := 1         ## どちら側から開けられるか（1=右側から、-1=左側から）

@onready var wall: CollisionShape2D = $Wall/Shape
@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	super._ready()
	if Game.collected.has(gate_id):
		_open()


func _right_side() -> bool:
	return _player_inside != null and signf(_player_inside.global_position.x - global_position.x) == float(open_from)


func get_prompt() -> String:
	return "とびらを開ける" if _right_side() else "向こう側から開く"


func interact(_player: Player) -> void:
	if not _right_side():
		Game.sfx("ui", -4.0)
		return
	Game.collected.append(gate_id)
	Game.save_game()
	Game.sfx("clang", -2.0, 0.0)
	Game.banner.emit("近道が開いた", "", Color(0.9, 0.88, 0.8))
	_open()


func _open() -> void:
	release()
	sprite.visible = false
	wall.set_deferred("disabled", true)
	set_deferred("monitoring", false)
