extends StaticBody2D
## 氷の壁。魔法「炎の剣」が当たったときだけ とける。一度とかすと、ずっと開いたまま。

@export var barrier_id := ""

var _hint_wait := 0.0


func _ready() -> void:
	if Game.collected.has(barrier_id):
		queue_free()


func _process(delta: float) -> void:
	_hint_wait -= delta


## 魔法「炎の剣」が当たった（spell_fx.gd の印 flame_sword から）
func flame_sword_hit() -> void:
	if Game.collected.has(barrier_id):
		return
	Game.collected.append(barrier_id)
	Game.save_game()
	Game.sfx("splash", 0.0)
	Game.banner.emit("氷の壁がとけた", "", Color(1.0, 0.7, 0.4))
	queue_free()


func take_hit(_damage: float, _from_x: float, _poise := 1.0, _knockback := 0.0) -> bool:
	Game.sfx("clang", -6.0)
	if _hint_wait <= 0.0:
		_hint_wait = 5.0
		var text := "魔法「炎の剣」で とかせる" if "flame_sword" in Game.known_spells() else "剣にまとうほどの炎があれば とかせそうだ"
		Game.banner.emit("氷の壁", text, Color(0.7, 0.9, 1.0))
	return false
