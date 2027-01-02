extends Area2D
## やられたときに落とした残り火。触れると取り戻せる。


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if body is Player and Game.has_drop:
		Game.has_drop = false
		Game.give_loot({"souls": Game.drop_amount}, 0)
		Game.drop_amount = 0
		Game.save_game()
		Game.sfx("soul", 0.0)
		Game.banner.emit("残り火を取り戻した", "", Color(0.6, 1.0, 0.9))
		queue_free()
