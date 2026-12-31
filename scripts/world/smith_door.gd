extends Interactable
## 錬成所への扉。かがり火の横にあり、火がともっている間だけ使える。

@onready var _bonfire := get_parent()


func _ready() -> void:
	super._ready()
	prompt = "錬成所に入る"


func _process(_delta: float) -> void:
	visible = can_interact()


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
