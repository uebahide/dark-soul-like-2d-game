extends Interactable
## 石碑。調べると技を1つ覚える。

@export var skill := "frost_step"   ## 覚える技（Game.SKILLS のキー）


func _ready() -> void:
	super._ready()
	prompt = "石碑を読む"


func can_interact() -> bool:
	return not Game.has_skill(skill)


func interact(_player: Player) -> void:
	Game.learn_skill(skill, 0.0, true)
	release()
