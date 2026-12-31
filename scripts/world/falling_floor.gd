extends StaticBody2D
## くずれる床。乗ると、少しふるえてから落ちる。しばらくすると元にもどる。

@export var delay := 0.55        ## 乗ってから落ちるまでの秒数
@export var respawn_time := 4.0  ## 元にもどるまでの秒数
@export var look := ""            ## 絵の名前（空なら 石）

var _state := 0   # 0=待ち、1=ふるえている、2=落ちた
var _t := 0.0

@onready var sprite: Sprite2D = $Sprite
@onready var shape: CollisionShape2D = $Shape
@onready var sensor: Area2D = $Sensor


func _ready() -> void:
	if look != "":
		sprite.texture = Art.tex("props/" + look)


func _physics_process(delta: float) -> void:
	_t += delta
	match _state:
		0:
			for b in sensor.get_overlapping_bodies():
				if b is Player and b.is_on_floor():
					_state = 1
					_t = 0.0
					Game.sfx("step", -6.0)
		1:
			sprite.position.x = sin(_t * 70.0) * 1.0
			if _t >= delay:
				_state = 2
				_t = 0.0
				shape.set_deferred("disabled", true)
				Game.sfx("land", -6.0)
		2:
			sprite.position.y += 260.0 * delta
			sprite.modulate.a = maxf(0.0, 1.0 - _t * 2.5)
			if _t >= respawn_time:
				_state = 0
				sprite.position = Vector2.ZERO
				sprite.modulate.a = 1.0
				shape.set_deferred("disabled", false)
