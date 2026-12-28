extends StaticBody2D
## ひびの入った床。技「落下斬り」（空中でS）を上から当てると くだける。一度くだくと、ずっと開いたまま。

@export var barrier_id := ""     ## ゲーム全体で重ならない名前

@onready var sensor: Area2D = $Sensor
var _hint_wait := 0.0


func _ready() -> void:
	if Game.collected.has(barrier_id):
		queue_free()


func _physics_process(delta: float) -> void:
	_hint_wait -= delta
	for b in sensor.get_overlapping_bodies():
		if not b is Player:
			continue
		if b._attack == "plunge" and b.state == Player.State.ATTACK:
			_break(b)
			return
		if _hint_wait <= 0.0 and b.is_on_floor():
			_hint_wait = 6.0
			var text := "空中でS（落下斬り）で くだける" if Game.has_skill("plunge") else "技「落下斬り」があれば くだけそうだ"
			Game.banner.emit("ひびの入った床", text, Color(0.9, 0.88, 0.8))


func _break(player: Player) -> void:
	Game.collected.append(barrier_id)
	Game.save_game()
	Game.sfx("slam", 0.0)
	Game.hitstop(0.08)
	player.shake(5.0)
	queue_free()
