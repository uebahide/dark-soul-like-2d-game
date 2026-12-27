extends Interactable
## かがり火。火をともすと復活地点になり、休むと回復できる（敵も復活する）。

## ステージの中で重ならない名前をつける
@export var bonfire_id := "bonfire_1"
## 最初から火がついているか
@export var start_lit := false
## ボスを倒すまで隠しておくなら true
@export var hidden_until_boss := false

var lit := false

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var light: PointLight2D = $Light
@onready var embers: CPUParticles2D = $Embers


func _ready() -> void:
	super._ready()
	add_to_group("bonfires")
	if hidden_until_boss:
		add_to_group("boss_rewards")
		if not Game.lit_bonfires.has(bonfire_id) and get_tree().get_first_node_in_group("boss") != null \
				and not Game.defeated_bosses.has((get_tree().get_first_node_in_group("boss") as Boss).boss_id):
			visible = false
			monitoring = false
	if start_lit and not Game.lit_bonfires.has(bonfire_id):
		Game.lit_bonfires.append(bonfire_id)
		if Game.checkpoint_id == "":
			Game.checkpoint_id = bonfire_id
	_set_lit(Game.lit_bonfires.has(bonfire_id))


func appear() -> void:
	visible = true
	set_deferred("monitoring", true)


func _process(_delta: float) -> void:
	if lit:
		light.energy = 1.0 + sin(Time.get_ticks_msec() * 0.012) * 0.08 + randf() * 0.05


func _set_lit(value: bool) -> void:
	lit = value
	sprite.play("lit" if lit else "unlit")
	light.visible = lit
	embers.emitting = lit


func get_prompt() -> String:
	return "休む" if lit else "火をともす"


func interact(player: Player) -> void:
	if not lit:
		_set_lit(true)
		Game.lit_bonfires.append(bonfire_id)
		Game.checkpoint_id = bonfire_id
		Game.flasks = Game.flasks_max
		player.hp = Game.max_hp()
		player.hp_changed.emit()
		Game.save_game()
		Game.sfx("bonfire", 0.0, 0.0)
		Game.banner.emit("かがり火をともした", "", Color(1.0, 0.8, 0.45))
	else:
		Game.sfx("bonfire", -4.0, 0.0)
		Game.rest_at(bonfire_id)
