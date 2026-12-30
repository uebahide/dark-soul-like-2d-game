extends Interactable
## 霧の門。くぐるとボス戦が始まり、倒すまで出られない。

## ボス部屋の範囲（この門からの相対位置）。エディタで青い枠 Arena を動かして決める
@onready var arena_shape: CollisionShape2D = $Arena/Shape
@onready var wall: CollisionShape2D = $Wall/Shape
@onready var sprite: AnimatedSprite2D = $Sprite

## くぐったあとに立つ場所（門からの相対位置）
@export var enter_offset := Vector2(40, 0)

var is_opened := false      ## 霧が晴れたか（石のアーチは残る）


func _ready() -> void:
	super._ready()
	add_to_group("boss_gates")
	prompt = "霧を抜ける"
	var boss := get_tree().get_first_node_in_group("boss") as Boss
	if boss == null or Game.defeated_bosses.has(boss.boss_id):
		open()


func can_interact() -> bool:
	return not is_opened


func interact(player: Player) -> void:
	var level := get_tree().current_scene as Level
	if level == null or level.boss_fight:
		return
	player.global_position = global_position + enter_offset
	player.velocity = Vector2.ZERO
	release()
	monitoring = false
	Game.sfx("bonfire", -6.0, 0.0)
	var rect := arena_shape.shape as RectangleShape2D
	var center := arena_shape.global_position
	level.start_boss_fight(Rect2(center - rect.size / 2.0, rect.size))


## ボスを倒したら霧が消える（石のアーチは残る）
func open() -> void:
	release()
	is_opened = true
	sprite.visible = false
	$Light.visible = false
	set_deferred("monitoring", false)
	wall.set_deferred("disabled", true)
