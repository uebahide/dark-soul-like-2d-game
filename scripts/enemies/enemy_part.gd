class_name EnemyPart
extends AnimatableBody2D
## 敵の体からはなれた、もう1つの当たる場所（のびた体・触手など）。斬られると、持ち主の take_hit にわたす
## bonus＝ダメージの倍率。on が false の間は当たらない

var boss: Enemy = null
var bonus := 1.0
var on := false: set = _set_on
var on_hit := Callable()            ## 斬られたときに呼ぶもの（ダメージを引数で受けとる。なくてもよい）
var _shape := CollisionShape2D.new()
var _last := -9.0


static func make(owner_: Enemy, size: Vector2, bonus_ := 1.0) -> EnemyPart:
	var p := EnemyPart.new()
	p.boss = owner_
	p.bonus = bonus_
	p.sync_to_physics = false
	p.collision_layer = 0
	p.collision_mask = 0
	var r := RectangleShape2D.new()
	r.size = size
	p._shape.shape = r
	p.add_child(p._shape)
	p.scale = Vector2.ONE * owner_._size
	owner_.add_child(p)
	return p


func _set_on(v: bool) -> void:
	if v != on:
		on = v
		set_deferred("collision_layer", 4 if v else 0)


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	var now := Time.get_ticks_msec() * 0.001 if Engine.get_physics_frames() == 0 else Engine.get_physics_frames() / 60.0
	if not on or not is_instance_valid(boss) or now - _last < 0.05:
		return false
	_last = now
	if on_hit.is_valid():
		on_hit.call(damage)
	return boss.take_hit(damage * bonus, from_x, poise_damage, knockback)
