class_name SkeletonDigger
extends Enemy
## 墓場の骸骨だけの動き。敵の基本（enemy.gd）を受けついで、次を足している：
## ・土の中にかくれていて、主人公が近づくと はい出てくる（buried）
## ・腕の骨がはずれてのび、遠くまでスコップが届く（attack）。すぐ前には、かみつき（attack2）
## ・自分の頭を投げる（throw）。頭がもどるまで体はふらふらで、受けるダメージが増える
## ・倒すと ばらばらになるが、頭が残っていると組み上がる。くずれている間に もう一度攻撃すると終わり
## ・斬られると、骨を鳴らして後ろへはねる。そのあと少しの間は ひるまないので、連打だけでは勝てない
## 強くて凶悪な なかま「血ぬれの怨骨」は skeleton_fiend.gd（これを受けついでいる）
## 絵は tools/art/monsters/skeleton.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("骸骨")
@export var buried := true              ## true なら、土の中にかくれて待つ
@export var wake_range := 92.0          ## はい出てくる距離（横）
@export var headless_damage := 1.5      ## 頭がない間に受けるダメージの倍率
@export var skull_texture: Texture2D = preload("res://assets/sprites/bone_skull.png")   ## 投げる頭の絵
@export var skull_height := 34.0        ## 頭の高さ（投げるとき・もどるとき）
@export var skull_chase := 0.0          ## 0より大きいと、投げた頭が主人公を追いかける（曲がる強さ）
@export var skull_time := 0.62          ## 頭が飛んでいる秒数（このあと体へもどる）
@export var hop_back := 185.0           ## 斬られたとき、後ろへはねる速さ
@export var brave_time := 1.8           ## はねたあと、ひるまない秒数（この間に反撃してくる）

const EMERGE_TIME := 1.15
const RISE_TIME := 0.55

var _hidden := false
var _emerging := false
var _rising := false
var _skull: SkeletonSkull = null
var _brave := 0.0           # 残りの「ひるまない」時間


func _ready() -> void:
	super._ready()
	roam = 48.0
	if buried:
		_hidden = true
		collision_layer = 0        # 土の中には攻撃が当たらない
		sprite.play("buried")


func _ai(delta: float) -> void:
	_brave = maxf(0.0, _brave - delta)
	if _hidden:
		_state_buried(delta)
	elif is_headless() and state not in [State.HURT, State.DEAD, State.SPECIAL]:
		_state_headless(delta)
	else:
		super._ai(delta)


func is_headless() -> bool:
	return _skull != null and is_instance_valid(_skull)


# ---------- 土の中から はい出る ----------
func _state_buried(_delta: float) -> void:
	velocity.x = 0.0
	if not _emerging:
		if _player_alive():
			var to := player.global_position - global_position
			if absf(to.x) < wake_range and absf(to.y) < 44.0:
				_emerging = true
				_t = 0.0
				_set_facing(1 if to.x >= 0.0 else -1)
				sprite.play("emerge")
				Game.sfx("land", -6.0)
		return
	if _t >= EMERGE_TIME * 0.5 and collision_layer == 0:
		collision_layer = 4        # 上半身が出たら、攻撃が当たる
	if _t >= EMERGE_TIME:
		_wake()


func _wake() -> void:
	_hidden = false
	_emerging = false
	collision_layer = 4
	_cooldown = 0.35
	_enter(State.CHASE)


# ---------- 頭を投げる ----------
func _shoot(a: AttackData) -> void:
	_skull = SkeletonSkull.new()
	get_parent().add_child(_skull)
	_skull.global_position = global_position + Vector2(facing * 26.0, -skull_height) * _size
	var aim := Vector2(facing, 0.0)
	if _player_alive():
		aim = (player.global_position + Vector2(0, -16) - _skull.global_position).normalized()
		aim.y = clampf(aim.y, -0.45, 0.45)
	_skull.throw(self, aim, a.damage * power * (1.4 if elite else 1.0), _size)


## 頭がもどってくるまで：手さぐりで、ふらふら歩く
func _state_headless(delta: float) -> void:
	if state != State.RECOVER and not (state == State.ATTACK and _t < _attack.total):
		_enter(State.RECOVER)
	if state == State.ATTACK:
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		return
	_play("headless")
	var way := 1.0 if fmod(_t, 1.0) < 0.5 else -1.0
	velocity.x = move_toward(velocity.x, way * 14.0 if is_on_floor() and _can_walk(way) else 0.0, 200.0 * delta)


## 頭がもどった（skeleton_skull.gd から呼ばれる）
func catch_skull() -> void:
	_skull = null
	if state in [State.DEAD, State.SPECIAL]:
		return
	Game.sfx("clang", -14.0)
	_cooldown = attack_cooldown
	if state != State.HURT:
		_enter(State.RECOVER)


func _drop_skull() -> void:
	if is_headless():
		_skull.queue_free()
	_skull = null


# ---------- ダメージ ----------
func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _hidden:
		if collision_layer == 0:
			return false
		_wake()                    # はい出る途中をたたいた
	if is_headless():
		damage *= headless_damage
	return super.take_hit(damage, from_x, poise_damage, knockback)


## 骸骨の ひるまない時間は brave_time で決める
func _can_flinch(_poise_damage: float) -> bool:
	return true


func _on_stagger(dir: float, knockback: float) -> void:
	if is_headless():
		# 頭がない間は、ふんばれない。ここが攻めどき
		super._on_stagger(dir, knockback)
		sprite.play("hurt_nohead")
		return
	if _brave > 0.0:
		return
	super._on_stagger(dir, knockback)
	_brave = brave_time
	_cooldown = 0.0                # 着地したら すぐ反撃
	_dodge_inv = 0.3               # はねている間は当たらない
	velocity = Vector2(dir * hop_back, -120.0)


## 受け流しだけは、いつでも効く
func parried() -> void:
	_brave = 0.0
	super.parried()
	_brave = 0.0
	_dodge_inv = 0.0
	velocity = Vector2.ZERO


## はねて空中にいる間は、よろけを終わらせない
func _state_hurt(delta: float) -> void:
	if not is_on_floor() and _t < 0.8:
		return
	super._state_hurt(delta)


func _die(dir: float) -> void:
	_drop_skull()
	_rising = false
	super._die(dir)


func _finish_death(dir: float) -> void:
	_drop_skull()
	super._finish_death(dir)
	sprite.play("shatter")


## ばらばらの間。頭が光り、ふるえてから組み上がる
func _state_down(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
	if not _down:
		return
	if not _rising:
		if _t > revive_time - 0.9:
			_play("rattle")
		if _t >= revive_time:
			_rising = true
			_t = 0.0
			sprite.play("rise")
			Game.sfx("clang", -10.0)
	elif _t >= RISE_TIME:
		_rising = false
		_down = false
		_poise = 0.0
		hp = max_hp * 0.6
		hp_changed.emit()
		_cooldown = 0.5
		_enter(State.RECOVER)
