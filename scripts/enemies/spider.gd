class_name GraveSpider
extends Enemy
## 墓蜘蛛：背中に死人の頭をくくりつけた、大きな蜘蛛。
## ・いつも上で待つ：近くの木の枝の巣か 幹に はりつき、天井があれば 糸でぶら下がる（hang。場所は spider_nest.gd が決める）
##   下を通ると、ふるえてから落ちてくる（warn → drop）
## ・カサカサ走って、ぴたっと止まる（_run と _rest のくり返し）
## ・前足をふり上げて、つきさす（attack）。はなれていると糸をはく（spit → spider_web.gd）
## ・強い攻撃を当てるか、ぶら下がっている間に斬ると、ひっくり返る（flip）＝攻めどき
## 絵は tools/art/monsters/spider.py、強さの数字は tools/build_enemies.gd の build_unique_enemies()

@export_group("蜘蛛")
@export var dash_speed := 165.0         ## カサカサ走る速さ
@export var drop_damage := 16.0         ## 落ちてきたときのダメージ
@export var warn_time := 0.55           ## 糸がゆれてから落ちるまでの秒数（合図）
@export var flip_time := 1.7            ## ひっくり返っている秒数
@export var flip_bonus := 1.6           ## その間に受けるダメージの倍率
@export_enum("自動:", "巣:web", "幹:trunk", "地面:floor") var perch := ""   ## 待つ場所。空なら、近い木か天井を使う

const BODY_TOP := 62.0       # ぶら下がったとき、足もとの点から糸のつけ根までの高さ（大きさ1のとき）
const SEE_DOWN := 210.0      # 上で待っている時、どれだけ下まで気づくか

var _mode := ""             # hang / warn / drop / land / back / flip
var _run := 0.0
var _rest := 0.3
var _ceiling := 0.0
var _hang_y := 0.0
var _heavy := false
var _thread: Line2D
var _nest: SpiderNest
var _clings := false        # 巣か幹に はりついている（糸でぶら下がっているのではない）


func _ready() -> void:
	super._ready()
	_nest = SpiderNest.new()
	_nest.spider = self
	_nest.position = position
	get_parent().add_child.call_deferred(_nest)


## 待つ場所が決まった（spider_nest.gd から）。at＝はりつく足もとの点、天井なら糸のつけ根
func settle(nest: SpiderNest, at: Vector2) -> void:
	_clings = nest.kind in ["web", "trunk"]
	velocity = Vector2.ZERO
	if _clings:
		_hang_y = at.y
	else:
		_ceiling = at.y
		_hang_y = at.y + 22.0 + BODY_TOP * _size + (100.0 if nest.kind == "thread" else 0.0)
		_thread = Line2D.new()
		_thread.width = 1.0
		_thread.default_color = Color(0.84, 0.85, 0.9, 0.8)
		_thread.z_index = -1
		add_child(_thread)
	global_position = Vector2(at.x, _hang_y)
	_set_mode("hang", _up_anim("cling"))


func _up_anim(a: String) -> String:
	if _clings and _nest.kind == "trunk" and a != "fall":
		return {"cling": "grip", "wake": "grip_wake"}[a]
	return a if _clings else "hang"


func _set_mode(m: String, anim: String) -> void:
	_mode = m
	_enter(State.SPECIAL)
	sprite.play(anim)


func _calm(wait: float) -> void:
	_mode = ""
	_cooldown = wait
	_run = 0.0
	_rest = 0.25
	_enter(State.CHASE)


func _ai(delta: float) -> void:
	if _mode != "":
		if state == State.SPECIAL:
			_do_mode(delta)
			return
		_mode = ""
		_cut_thread()
	super._ai(delta)


func _do_mode(delta: float) -> void:
	match _mode:
		"hang", "warn":
			velocity = Vector2.ZERO
			var sway := 0.0 if _clings else sin(_t * (3.0 if _mode == "hang" else 26.0)) * (1.0 if _mode == "hang" else 2.0)
			visuals.position.x = sway
			_draw_thread(sway)
			if not _player_alive():
				return
			var to := player.global_position - global_position
			if _mode == "hang":
				if absf(to.x) < 46.0 and to.y > -10.0 and to.y < SEE_DOWN:
					_set_facing(1 if to.x >= 0.0 else -1)
					_set_mode("warn", _up_anim("wake"))
					Game.sfx("step", -4.0)
					EnemyVoice.play(self, "alert", true)
			else:
				# 糸を少しのばして、上からのぞきこむ
				if not _clings:
					global_position.y = _hang_y + minf(_t / warn_time, 1.0) * 14.0
				_nest.shake()
				if _t >= warn_time:
					visuals.position.x = 0.0
					_hit_done = false
					_cut_thread()
					_set_mode("drop", _up_anim("fall"))
					velocity.y = 40.0 if _clings else 150.0
		"drop":
			velocity.x = 0.0
			velocity.y = minf(velocity.y + 560.0 * delta, 460.0)
			if not _hit_done and _player_alive():
				var to := player.global_position - global_position
				if absf(to.x) < 30.0 * _size and absf(to.y) < 36.0 * _size:
					_hit_done = player.take_hit(drop_damage * power * (1.4 if elite else 1.0), global_position.x, 130.0, false)
			if is_on_floor() and _t > 0.05:
				home = global_position
				_set_mode("land", "land")
				Game.sfx("land", -2.0)
		"land":
			velocity.x = 0.0
			if _t >= 0.55:
				_calm(0.4)
		"back":
			var away := -facing
			velocity.x = away * 200.0 if _ground_at(global_position.x + away * 24.0) else 0.0
			if _t >= 0.3:
				velocity.x = 0.0
				_calm(0.2)
		"flip":
			velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
			if _t >= flip_time:
				_poise = 0.0
				_steady = steady_time
				_calm(0.15)


## その場所の足もとに地面があるか
func _ground_at(x: float) -> bool:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, global_position.y - 12.0), Vector2(x, global_position.y + 26.0), 1 | 8)
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()


## よろけたあとは、カサカサと後ろへ逃げて、間合いをとる
func _state_hurt(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
	if _t >= hurt_time:
		if _player_alive():
			_set_facing(1 if player.global_position.x >= global_position.x else -1)
		_set_mode("back", "walk")


func _draw_thread(sway: float) -> void:
	if _thread != null:
		_thread.points = PackedVector2Array([Vector2(0, _ceiling - global_position.y), Vector2(-9.5 * _size * facing + sway, -57.0 * _size)])


func _cut_thread() -> void:
	visuals.position.x = 0.0
	if is_instance_valid(_nest):
		_nest.tear()
	if _thread != null:
		_thread.queue_free()
		_thread = null


# ---------- カサカサ走って、ぴたっと止まる ----------
func _state_chase(delta: float) -> void:
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	var to := player.global_position - global_position
	var dist := absf(to.x)
	_set_facing(1 if to.x >= 0.0 else -1)
	if _run > 0.0:
		_run -= delta
		if dist < 34.0 or not _can_walk(float(facing)):
			_run = 0.0
		velocity.x = facing * dash_speed if _run > 0.0 else 0.0
		_play("walk")
		if _run <= 0.0:
			_rest = randf_range(0.22, 0.55)
		return
	velocity.x = move_toward(velocity.x, 0.0, 2400.0 * delta)
	_play("idle")
	_rest -= delta
	if _cooldown == 0.0 and absf(to.y) < sight_height and is_on_floor():
		var a := _pick_attack(dist)
		if a != null and (not a.ranged or (_rest <= 0.0 and randf() < 0.5 and not SpiderWeb.is_stuck(player))):
			_start_attack(a)
			return
	if _rest <= 0.0:
		if dist > 34.0:
			_run = randf_range(0.3, 0.6)
		else:
			_rest = 0.15


func _shoot(a: AttackData) -> void:
	var w := SpiderWeb.new()
	get_parent().add_child(w)
	w.global_position = global_position + Vector2(facing * 18.0, -15.0) * _size
	var aim := Vector2(facing, 0.0)
	if _player_alive():
		aim = (player.global_position + Vector2(0, -16) - w.global_position).normalized()
		aim.y = clampf(aim.y, -0.4, 0.4)
	w.launch(aim, a.damage * power)


# ---------- ダメージ ----------
func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if _mode == "flip":
		damage *= flip_bonus
	_heavy = poise_damage >= 2.5
	var above := _mode in ["hang", "warn", "drop"]
	var ok := super.take_hit(damage, from_x, poise_damage, knockback)
	if ok and state == State.DEAD:
		_cut_thread()
	elif ok and above and state != State.DEAD:
		# 糸を切られて、背中から落ちる
		_cut_thread()
		_flip()
	return ok


func _can_flinch(poise_damage: float) -> bool:
	return false if _mode != "" else super._can_flinch(poise_damage)


func _on_stagger(dir: float, knockback: float) -> void:
	if _heavy:
		velocity.x = dir * knockback
		_flip()
	else:
		super._on_stagger(dir, knockback)


func parried() -> void:
	super.parried()
	if state != State.DEAD:
		_flip()


func _flip() -> void:
	_set_mode("flip", "flip")
	velocity.y = -90.0
	EnemyVoice.play(self, "hurt")


# ---------- 合図の光 ----------
func _tell() -> float:
	if _mode == "warn":
		return 0.35 + 0.4 * minf(_t / warn_time, 1.0)
	return super._tell()
