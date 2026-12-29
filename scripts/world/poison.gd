extends Area2D
## 毒の沼。入っている間、動きが遅くなり、少しずつダメージを受ける。
## 技「毒よけ」があればダメージなし。装備の poison（0〜1）でダメージが減る。

@export var damage := 9.0      ## 1回のダメージ（0.6秒ごと。最大HPが多いほど少し増える）
@export var slow := 0.6

var _tick := 0.0


func _ready() -> void:
	body_entered.connect(func(b): if b is Player: b.speed_mult = slow)
	body_exited.connect(func(b): if b is Player: b.speed_mult = 1.0)


func _physics_process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	for body in get_overlapping_bodies():
		if body is Player and not Game.has_skill("poison_ward") and body.state != Player.State.DEAD:
			_tick = 0.6
			var d: float = (damage + Game.max_hp() * 0.03) * (1.0 - clampf(Game.equip("poison"), 0.0, 1.0))
			body.hp = maxf(0.0, body.hp - d)
			body.hp_changed.emit()
			body._flash_color(Color(0.7, 0.3, 1.0), 0.7)
			Game.sfx("hurt", -10.0)
			if body.hp <= 0.0:
				body._die()
