class_name GraveTroll
extends Enemy
## 墓背負い（トロール）：背中に墓石がめりこんだ、こけだらけの巨人。
## ・たたきつけ（slam。赤い合図＝防御できない）。左右に衝撃波が走る（ジャンプでよける）。
##   そのあと少しの間、こん棒を持ち上げられない（down）＝攻めどき
## ・なぎはらい（sweep）
## ・はなれていると、背中の墓石をぬいて投げる（take）
## ・ふり向くのがおそい（turn_time）。墓石がある間は、後ろからの攻撃は石に当たって ほとんど効かない。
##   墓石がへるほど、背中のむき出しの肉に大きなダメージが入る。強攻撃を後ろから当てると、墓石を1つ くだける
## ・体勢をくずすと、ひざをつく（kneel）
## 絵は tools/art/monsters/troll.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("トロール")
@export var shockwave: PackedScene
@export var wave_damage := 16.0         ## 衝撃波のダメージ
@export var throw_damage := 26.0        ## 投げた墓石のダメージ
@export var turn_time := 0.55           ## 後ろへ回られてから、ふり向くまでの秒数
@export var down_time := 1.1            ## たたきつけのあと、動けない秒数
@export var kneel_time := 2.4           ## ひざをついている秒数
@export var kneel_bonus := 1.4          ## その間に受けるダメージの倍率

const GRAVE := preload("res://assets/sprites/troll_grave.png")
const GRAVES := 3
## 後ろから斬ったときのダメージの倍率（墓石の残り 0・1・2・3 のとき）
const BACK := [1.7, 1.45, 1.2, 0.4]

var graves := GRAVES
var _mode := ""             # down / take / kneel
var _behind := 0.0
var _shot_done := false
var _throw_cool := 1.5


func _ready() -> void:
	super._ready()
	combo_chance = 0.0


func _physics_process(delta: float) -> void:
	_throw_cool = maxf(0.0, _throw_cool - delta)
	super._physics_process(delta)
	_sync_graves()


# ---------- 背中の墓石の数に合わせた絵 ----------
func _base() -> String:
	return str(sprite.animation).split("_")[0]


func _play(anim: String) -> void:
	if _base() != anim:
		sprite.play(anim)


func _sync_graves() -> void:
	var want := _base() + ("" if graves >= GRAVES else "_%d" % maxi(graves, 0))
	if sprite.animation != want and sprite.sprite_frames.has_animation(want):
		var f := sprite.frame
		var p := sprite.frame_progress
		sprite.play(want)
		sprite.set_frame_and_progress(f, p)


# ---------- 動き ----------
func _set_mode(m: String, anim := "") -> void:
	_mode = m
	_shot_done = false
	_enter(State.SPECIAL)
	sprite.play(anim if anim != "" else m)


func _calm(wait: float) -> void:
	_mode = ""
	_cooldown = wait
	_enter(State.CHASE)


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
	super._ai(delta)


func _state_chase(delta: float) -> void:
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	var to := player.global_position - global_position
	var dist := absf(to.x)
	# ふり向くのがおそい
	if to.x * facing < -4.0:
		_behind += delta
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		_play("idle")
		if _behind >= turn_time:
			_behind = 0.0
			_set_facing(-facing)
		return
	_behind = 0.0
	if _cooldown == 0.0 and absf(to.y) < sight_height and is_on_floor():
		if graves > 0 and _throw_cool == 0.0 and dist > 110.0 and dist < 260.0:
			_set_mode("take")
			EnemyVoice.play(self, "attack")
			return
		var a := _pick_attack(dist)
		if a != null:
			_start_attack(a)
			return
	if dist > 62.0 and _can_walk(float(facing)):
		velocity.x = move_toward(velocity.x, facing * move_speed, 300.0 * delta)
		_play("walk")
		# のしのし歩く足音
		if fmod(_t, 0.43) < delta and dist < 200.0:
			Game.sfx("land", -14.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		_play("idle")


func _state_attack(delta: float) -> void:
	var slam := _attack.anim == "slam"
	super._state_attack(delta)
	if slam and state == State.ATTACK and _t >= _attack.hit_from + 0.05 and _t - delta < _attack.hit_from + 0.05:
		Game.sfx("slam", 0.0)
		if _player_alive() and absf(player.global_position.x - global_position.x) < 220.0:
			player.shake(7.0)
		_waves()
	if slam and state == State.RECOVER:
		_set_mode("down")


func _do_mode(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
	match _mode:
		"take":
			if _t >= 0.78 and not _shot_done:
				_shot_done = true
				graves -= 1
				_throw_cool = 5.0
				_throw_grave()
			if _t >= 1.1:
				_calm(attack_cooldown * 0.6)
		"down":
			if _t >= down_time:
				_calm(0.3)
		"kneel":
			if _t >= kneel_time:
				_steady = steady_time
				_calm(0.3)


## 衝撃波を左右へ
func _waves() -> void:
	if shockwave == null:
		return
	for dir in [-1, 1]:
		var s := shockwave.instantiate()
		get_parent().add_child(s)
		s.global_position = global_position + Vector2(facing * 78.0 * _size + dir * 14.0, 0.0)
		s.launch(Vector2(dir, 0), wave_damage * power * (1.4 if elite else 1.0))


## 墓石を、主人公のいる所へ山なりに投げる
func _throw_grave() -> void:
	if not _player_alive():
		return
	var from := global_position + Vector2(facing * 52.0, -66.0) * _size
	var to := player.global_position + Vector2(0, -14) - from
	var time := clampf(absf(to.x) / 230.0, 0.45, 0.95)
	var g := 620.0
	var v := Vector2(to.x / time, to.y / time - g * time * 0.5)
	var p := projectile.instantiate()
	p.speed = v.length()
	p.fall = g
	p.spin = 7.0 * facing
	p.rotate_to_aim = false
	p.knockback = 190.0
	get_parent().add_child(p)
	p.global_position = from
	var s := p.get_node_or_null("Sprite") as Sprite2D
	if s != null:
		s.texture = GRAVE
		s.centered = true
		s.offset = Vector2.ZERO
		s.position = Vector2.ZERO
	var shape := p.get_node_or_null("Shape") as CollisionShape2D
	if shape != null:
		shape.position = Vector2.ZERO
		shape.shape = RectangleShape2D.new()
		shape.shape.size = Vector2(15, 15)
	p.launch(v, throw_damage * power * (1.4 if elite else 1.0))
	Game.sfx("swing_heavy", -2.0)


# ---------- ダメージ ----------
func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.DEAD:
		return false
	var back := (from_x - global_position.x) * facing < 0.0
	if back:
		damage *= BACK[clampi(graves, 0, GRAVES)]
		if graves > 0:
			Game.sfx("clang", -6.0)
			if poise_damage >= 2.5:
				graves -= 1       # 墓石が1つ くだける
				Game.sfx("slam", -8.0)
				if player != null and is_instance_valid(player):
					player.shake(3.0)
	if state == State.SPECIAL and _mode == "kneel":
		damage *= kneel_bonus
	return super.take_hit(damage, from_x, poise_damage, knockback)


func _can_flinch(poise_damage: float) -> bool:
	return false if state == State.SPECIAL and _mode == "kneel" else super._can_flinch(poise_damage)


func _on_stagger(dir: float, _knockback: float) -> void:
	velocity.x = dir * 20.0
	_set_mode("kneel")
	Game.sfx("land", 0.0)


func _tell() -> float:
	if state == State.SPECIAL and _mode == "take" and _t > 0.5 and _t < 0.78:
		return 0.35 + 0.4 * (_t - 0.5) / 0.28
	return super._tell()


func _tell_red() -> bool:
	return state == State.ATTACK and super._tell_red()
