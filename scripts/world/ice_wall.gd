extends StaticBody2D
## 氷の壁。技「炎の剣」を覚えたあとの 強攻撃（S）か落下斬りでだけ とける。一度とかすと、ずっと開いたまま。

@export var barrier_id := ""

var _hint_wait := 0.0


func _ready() -> void:
	if Game.collected.has(barrier_id):
		queue_free()


func _process(delta: float) -> void:
	_hint_wait -= delta


func take_hit(_damage: float, _from_x: float, _poise := 1.0, _knockback := 0.0) -> bool:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null and Game.has_skill("flame_sword") and p.state == Player.State.ATTACK and p._attack in ["heavy", "plunge"]:
		Game.collected.append(barrier_id)
		Game.save_game()
		Game.sfx("splash", 0.0)
		Game.banner.emit("氷の壁がとけた", "", Color(1.0, 0.7, 0.4))
		queue_free()
		return true
	Game.sfx("clang", -6.0)
	if _hint_wait <= 0.0:
		_hint_wait = 5.0
		var text := "強攻撃（S）の炎で とかせる" if Game.has_skill("flame_sword") else "炎の力があれば とかせそうだ"
		Game.banner.emit("氷の壁", text, Color(0.7, 0.9, 1.0))
	return false
