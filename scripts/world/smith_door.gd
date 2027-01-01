extends Interactable
## 鍛冶場への転移。かがり火の横の「転移の石」（warp_zone.gd）の子で、火がともっている間だけ使える。

@onready var _bonfire := get_parent().get_parent()      # 転移の石 → かがり火


func _ready() -> void:
	super._ready()
	prompt = "鍛冶場へ転移する"


func can_interact() -> bool:
	return _bonfire != null and _bonfire.visible and _bonfire.lit and Game.level_path != Game.SMITH_ROOM


func interact(_player: Player) -> void:
	Game.smith_return_level = Game.level_path
	Game.smith_return_bonfire = _bonfire.bonfire_id
	Game.level_path = Game.SMITH_ROOM
	Game.checkpoint_id = ""
	Game.arrive_door = ""
	Game.save_game()
	Game.move_stage(self, false)
