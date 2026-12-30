class_name SporeSoldier
extends Enemy
## 菌にのられた兵：死んだ兵の頭から きのこが生えて、体を動かしている。
## ・きのこのかたまった こん棒で なぐる（club。黄）
## ・頭をふるわせて（puff）胞子の雲をまく。雲の中にいると 少しずつ けずられる。風下へ下がるか、とびこんで斬る
## ・たおすと、頭のきのこが はずれて走ってくる（spore_cap.gd）。斬るか、にげる
## 絵は tools/art/monsters/spore_soldier.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("菌にのられた兵")
@export var cloud_damage := 4.0
@export var cap_damage := 12.0
@export var puff_every := 6.5

const PUFF_AT := 0.32

var _puffing := false
var _did := false
var _puff_wait := 2.5


func _physics_process(delta: float) -> void:
	_puff_wait = maxf(0.0, _puff_wait - delta)
	super._physics_process(delta)


func _state_chase(delta: float) -> void:
	if _player_alive() and _cooldown == 0.0 and _puff_wait == 0.0 and not _too_far() and is_on_floor():
		var to := player.global_position - global_position
		if absf(to.x) < 130.0 * _size and absf(to.y) < sight_height:
			_puff_wait = puff_every * randf_range(0.9, 1.3)
			_set_facing(1 if to.x >= 0.0 else -1)
			_puffing = true
			_did = false
			_enter(State.SPECIAL)
			sprite.play("puff")
			return
	super._state_chase(delta)


func _state_down(delta: float) -> void:
	if not _puffing:
		super._state_down(delta)
		return
	velocity.x = move_toward(velocity.x, 0.0, 700.0 * delta)
	if _t >= PUFF_AT and not _did:
		_did = true
		Game.sfx("magic", -10.0)
		for i in 3:
			BossHazard.make(get_parent(), global_position + Vector2(facing * (24.0 + i * 26.0), -26.0 - (i % 2) * 14.0) * Vector2(1, _size), "cloud", cloud_damage * power, Color(1.0, 0.5, 0.82), {"radius": 25.0, "warn": 0.55, "life": 3.0, "drift": Vector2(facing * 9.0, -1.0)})
	if _t >= 1.0:
		_puffing = false
		_cooldown = 0.5
		_enter(State.CHASE)


func _finish_death(dir: float) -> void:
	super._finish_death(dir)
	SporeCap.make.call_deferred(get_parent(), global_position + Vector2(0, -40.0 * _size), cap_damage * power * (1.4 if elite else 1.0))
