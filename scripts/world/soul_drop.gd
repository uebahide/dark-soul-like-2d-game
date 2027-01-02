extends Area2D
## やられたときに落とした経験値。触れると取り戻せる。


var _t := 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	$Sprite.visible = false      # 炎の絵ではなく 青白い玉（落とし物と同じ）
	$Light.color = Color(0.5, 0.72, 1.0)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	LootDrop.orb(self, Vector2(0, sin(_t * 2.4) * 2.0), 5.4 + 0.5 * sin(_t * 3.7), _t * 2.2)


func _on_body_entered(body: Node) -> void:
	if body is Player and Game.has_drop:
		Game.has_drop = false
		Game.give_loot({"souls": Game.drop_amount}, 0)
		Game.drop_amount = 0
		Game.save_game()
		Game.sfx("soul", 0.0)
		Game.banner.emit("経験値を取り戻した", "", Color(0.66, 0.84, 1.0))
		queue_free()
