class_name FaceCrow
extends Enemy
## 人面鴉（カラス）：人の顔の皮をかぶった、大きなカラス。足は、やせた人の手。
## ・地面で死肉をつついている（perch）。近づくと鳴いて飛び立ち、近くの仲間も いっしょに飛び立つ
## ・頭の上をまわって（CHASE）、鳴いてから（caw。黄色い合図）急降下する（dive）
## ・よけられて地面にぶつかると、くちばしがささって動けない（stuck）＝攻めどき
## ・急降下が当たっても、すぐには逃げない。地面に落ちて しばらく もがく（down）＝攻めどき（ユーザーの決まり 2027-01-01）
## ・空中で羽を広げて、羽を3本とばす（fan。盾で防げる）。そのあと つかれて、剣の届く高さまで下りてくる（sink）
## ・枝や木の橋のような、下からぬけられる足場は すりぬけて飛ぶ（枝の下の主人公にも届く。ユーザー 2027-01-02）
## ・いちどに急降下するのは1羽だけ（_turn）
## 絵は tools/art/monsters/crow.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("人面鴉")
@export var dive_damage := 11.0         ## 急降下のダメージ
@export var dive_speed := 340.0
@export var feather_damage := 7.0       ## 羽1本のダメージ
@export var warn_time := 0.5            ## 鳴いてから急降下するまでの秒数（合図）
@export var stuck_time := 1.4           ## くちばしがささっている秒数
@export var down_time := 1.0            ## 急降下が当たったあと、地面で もがく秒数
@export var sink_time := 1.5            ## 羽をとばしたあと、低い所を ふらふら飛ぶ秒数
@export var stuck_bonus := 1.6          ## その間に受けるダメージの倍率
@export var wake_range := 105.0         ## 飛び立つ距離
@export var flock_range := 210.0        ## いっしょに飛び立つ仲間の距離

const FEATHER := preload("res://assets/sprites/crow_feather.png")
const FEET := 27.0                      # 体の中心から足までの高さ
const BEAK := 21.0                      # ささったとき、体の中心から地面までの高さ

static var _turn := -1000               # 最後に急降下が始まったコマ

var _mode := ""             # perch / caw / dive / stuck / down / fan / sink / up
var _set_up := false
var _dir := Vector2.DOWN
var _side := 1.0
var _shot_done := false
var _peck := 4.0


func _ready() -> void:
	super._ready()
	collision_mask = 1      # 乗れる枝・うすい足場（8）には ぶつからない


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if state != State.DEAD:
		_slip_through()
	if not _set_up:
		_set_up = true
		_side = 1.0 if randf() < 0.5 else -1.0
		_try_perch()


## 止まり木のように 本当の地面と同じ層にある足場は、ぶつかった時に すりぬける相手として おぼえる
func _slip_through() -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if _one_way(c):
			add_collision_exception_with(c.get_collider())
			global_position += c.get_remainder()


func _one_way(c: KinematicCollision2D) -> bool:
	var body := c.get_collider() as PhysicsBody2D
	return body != null and body.is_shape_owner_one_way_collision_enabled(body.shape_find_owner(c.get_collider_shape_index()))


## 急降下の先が、主人公の立っている高さの足場か。とちゅうの枝（主人公の頭より上）は数えない
func _on_footing() -> bool:
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, BEAK * 0.6), 9)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	return not hit.is_empty() and _player_alive() and hit.position.y > player.global_position.y - 6.0


## 下に地面があれば、おりて死肉をつつく
func _try_perch() -> void:
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 170), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or state not in [State.IDLE, State.CHASE]:
		return
	global_position.y = hit.position.y - FEET * _size
	velocity = Vector2.ZERO
	_set_mode("perch", "perch")
	sprite.frame = randi() % 5


func _set_mode(m: String, anim: String) -> void:
	_mode = m
	_shot_done = false
	_enter(State.SPECIAL)
	sprite.play(anim)
	if m != "dive":
		visuals.rotation = 0.0


func _calm(wait: float) -> void:
	_mode = ""
	_cooldown = wait
	_enter(State.CHASE)
	sprite.play("idle")


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
		visuals.rotation = 0.0
	super._ai(delta)


func _do_mode(delta: float) -> void:
	match _mode:
		"perch":
			velocity = Vector2.ZERO
			if _t > _peck:             # ときどき 向きを変えて、つつく場所をかえる
				_t = 0.0
				_peck = randf_range(3.0, 7.0)
				_set_facing(-facing)
			if _player_alive():
				var to := player.global_position - global_position
				if absf(to.x) < wake_range and to.y > -90.0 and to.y < 160.0:
					fly_up()
					for o in get_tree().get_nodes_in_group("enemies"):
						if o is FaceCrow and o != self and o.global_position.distance_to(global_position) < flock_range:
							o.fly_up()
		"up":
			velocity = velocity.move_toward(Vector2(-facing * 40.0, -40.0), 260.0 * delta)
			if _t >= 0.5:
				_calm(randf_range(0.4, 1.6))
		"caw":
			velocity = velocity.move_toward(Vector2(-facing * 14.0, -26.0), 400.0 * delta)
			if _player_alive() and _t < warn_time - 0.12:
				_set_facing(1 if player.global_position.x >= global_position.x else -1)
				_dir = (player.global_position + Vector2(0, -8) - global_position).normalized()
			if _t >= warn_time:
				_set_mode("dive", "dive")
				_hit_done = false
				# 体は、飛ぶ向きに合わせてかたむける（絵は、はじめから45度くらい下を向いている）
				visuals.rotation = (_dir.angle() - 0.75) if facing > 0 else (_dir.angle() - PI + 0.75)
				Game.sfx("foe_claw", -8.0)
		"dive":
			velocity = _dir * dive_speed
			if not _hit_done and _player_alive():
				var to := player.global_position + Vector2(0, -15) - global_position
				if absf(to.x) < 17.0 * _size and absf(to.y) < 24.0 * _size:
					if player.take_hit(dive_damage * power * (1.4 if elite else 1.0), global_position.x, 110.0, false):
						_hit_done = true
						velocity = Vector2(-facing * 50.0, -40.0)
						_set_mode("down", "hurt")
						return
			if _t > 0.03 and _on_footing():
				_stick()
			elif _t > 0.03 and get_slide_collision_count() > 0 and not _one_way(get_slide_collision(0)):
				if get_slide_collision(0).get_normal().y < -0.6:
					_stick()
				else:
					_fly_away()
			elif _t > 0.9:
				_fly_away()
		"stuck":
			velocity = Vector2.ZERO
			visuals.position.x = sin(_t * 40.0) * 0.8
			if _t >= stuck_time:
				visuals.position.x = 0.0
				_fly_away()
		"down":
			velocity.x = 0.0 if _shot_done else move_toward(velocity.x, 0.0, 120.0 * delta)
			velocity.y = 0.0 if _shot_done else minf(velocity.y + gravity * delta, 300.0)
			if not _shot_done:
				var q := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, FEET * _size + 2.0), 9)
				var hit := get_world_2d().direct_space_state.intersect_ray(q)
				if velocity.y > 0.0 and not hit.is_empty():
					_shot_done = true      # 足が地面についた
					_t = 0.0
					global_position.y = hit.position.y - FEET * _size
					sprite.play("perch")
				elif _t > 1.2:      # 下に床がない
					_fly_away()
			elif _t >= down_time:
				_fly_away()
		"sink":
			if _player_alive():
				var low := player.global_position.y - 24.0 + sin(_t * 9.0) * 3.0
				velocity = velocity.move_toward(Vector2(0.0, clampf((low - global_position.y) * 5.0, -90.0, 130.0)), 420.0 * delta)
				_set_facing(1 if player.global_position.x >= global_position.x else -1)
			if _t >= sink_time:
				_fly_away()
		"fan":
			velocity = velocity.move_toward(Vector2.ZERO, 500.0 * delta)
			if _t >= 0.5 and not _shot_done and _player_alive():
				_shot_done = true
				_feathers()
			if _t >= 0.75:
				_set_mode("sink", "idle")


## 鳴いて飛び立つ（仲間からも呼ばれる）
func fly_up() -> void:
	if state != State.SPECIAL or _mode != "perch":
		return
	if _player_alive():
		_set_facing(1 if player.global_position.x >= global_position.x else -1)
	home = global_position + Vector2(0, -60)
	velocity = Vector2(-facing * 70.0, -190.0)
	_set_mode("up", "idle")
	EnemyVoice.play(self, "alert")


func _fly_away() -> void:
	visuals.position.x = 0.0
	velocity = Vector2(-facing * 40.0, -110.0)      # ゆっくり飛び立つ（とびのかない）
	_side = -_side
	_set_mode("up", "idle")


func _stick() -> void:
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 40), 9)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		global_position.y = hit.position.y - BEAK
	_set_mode("stuck", "stuck")
	Game.sfx("land", -8.0)


# ---------- 頭の上をまわる ----------
func _chase_flying(delta: float, to: Vector2) -> void:
	var target := player.global_position + Vector2(_side * (72.0 + sin(_t * 1.7) * 26.0), -88.0 + sin(_t * 3.1) * 12.0)
	var want := (target - global_position).limit_length(40.0) / 40.0 * move_speed * 1.4
	velocity = velocity.move_toward(want, 420.0 * delta)
	_play("idle")
	if _cooldown > 0.0 or to.length() > 190.0 or to.y < 24.0:
		return
	if randf() < 0.3 and absf(to.x) > 50.0:
		_set_mode("fan", "fan")
		EnemyVoice.play(self, "attack")
	elif Engine.get_physics_frames() - _turn > 50:
		_turn = Engine.get_physics_frames()
		_set_mode("caw", "caw")
		EnemyVoice.play(self, "attack", true)
	else:
		_cooldown = 0.3


func _feathers() -> void:
	var from := global_position + Vector2(facing * 8.0, 0.0)
	var aim := (player.global_position + Vector2(0, -17) - from).angle()
	for i in 3:
		var p := projectile.instantiate()
		p.speed = 215.0
		p.set("cut_as", "feather")      # 剣で壊せる（shot_cut.gd）
		get_parent().add_child(p)
		p.global_position = from
		var s := p.get_node_or_null("Sprite") as Sprite2D
		if s != null:
			s.texture = FEATHER
			s.scale = Vector2(0.5, 0.5)      # 2倍細かい絵
		p.launch(Vector2.from_angle(aim + (i - 1) * 0.24), feather_damage * power * (1.4 if elite else 1.0))
	Game.sfx("arrow", -8.0)


# ---------- ダメージ・合図 ----------
func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.SPECIAL and _mode in ["stuck", "perch"]:
		damage *= stuck_bonus
	var ok := super.take_hit(damage, from_x, poise_damage, knockback)
	if ok and state == State.SPECIAL and _mode == "perch":
		fly_up()
	return ok


func _can_flinch(poise_damage: float) -> bool:
	return false if state == State.SPECIAL and _mode in ["stuck", "down"] else super._can_flinch(poise_damage)


func _finish_death(dir: float) -> void:
	visuals.rotation = 0.0
	visuals.position.x = 0.0
	super._finish_death(dir)
	velocity = Vector2(dir * 60.0, -60.0)


func _tell() -> float:
	if state == State.SPECIAL and (_mode == "caw" or (_mode == "fan" and _t < 0.5)):
		var left := (warn_time if _mode == "caw" else 0.5) - _t
		return 0.35 + 0.4 * (1.0 - left / 0.3) if left < 0.3 and left > 0.0 else 0.0
	return super._tell()
