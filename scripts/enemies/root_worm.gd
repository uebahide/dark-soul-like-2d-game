class_name RootWorm
extends Boss
## 根をはむ大虫（第3ワールド・ステージ2のボス）。土の中を泳ぐ、長い虫。体のどこでも斬れるが、頭がいちばん よく効く。
##   とびこえる（arc。赤）：土から とび出して、主人公のいる所へ 頭から落ちる。土が もりあがった2つの場所が、出る所と落ちる所
##   はう（plow。赤）：半分だけ体を出して 横ぎる。とびこえる
##   立つ（stand。黄）：そばに立ちあがって かみつく。外すと 歯が地面にささる（stuck）＝攻めどき。そのあと幼虫をはく
##   根のとげ（quake）：土の中から 根をつき出す。すきまに立つ
## 第2形態：体が2つに ちぎれて、2匹になる（体力は いっしょ）
## 体のつなぎ方は worm_body.gd、絵は tools/art/monsters/root_worm.py、強さの数字は tools/build_enemies.gd

@export_group("根をはむ大虫")
@export var arc_damage := 18.0
@export var plow_damage := 16.0
@export var bite_damage := 19.0
@export var spike_damage := 13.0
@export var larva_damage := 7.0
@export var stuck_time := 1.8
@export var stuck_bonus := 1.45

const WARN := 0.8
const WIND := 0.55
const ROOT := Color(0.5, 0.36, 0.24)

var body: WormBody
var twin: WormBody
var _floor := 0.0
var _step := ""
var _st := 0.0              # いまの段階の時間
var _count := 0
var _wait := 0.6
var _since_stand := 0
var _last := ""
var _aim := Vector2.ZERO
var _hit_lock := 0.0
var _mat: ShaderMaterial
static var _hinted := false


func _ready() -> void:
	super._ready()
	collision_mask = 0
	visuals.z_index = 1
	_mat = ShaderMaterial.new()
	var s := Shader.new()
	s.code = WormBody.CODE
	_mat.shader = s
	sprite.material = _mat
	_set_facing(1)
	body = WormBody.make(self, 10, _mat, sprite)


func _physics_process(delta: float) -> void:
	_hit_lock = maxf(0.0, _hit_lock - delta)
	if _floor == 0.0:
		var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -20), global_position + Vector2(0, 300), 1))
		_floor = hit.position.y if not hit.is_empty() else global_position.y
		body.floor_y = _floor
		_mat.set_shader_parameter("floor_y", _floor + 1.0)
		body.stand(global_position.x)
	super._physics_process(delta)


func _bar_height() -> float:
	return 60.0


func start_fight() -> void:
	super.start_fight()
	_set_facing(1)
	_mode_roar()


func _mode_roar() -> void:
	if body.mode != "stand":
		body.stand(clampf(player.global_position.x + 120.0 if player != null else global_position.x, arena_left + 40.0, arena_right - 40.0))
	body.look = -PI / 2.0
	body.goal = Vector2(body.base_x, _floor - 116.0)


func _ai(delta: float) -> void:
	velocity = Vector2.ZERO
	_st += delta
	if state == State.DEAD:
		body.update(delta)
		if twin != null:
			twin.update(delta)
		global_position = Vector2(body.head.x, minf(body.head.y, _floor - 8.0))
		sprite.global_position = body.head
		_boss_dead(delta)
		body.modulate.a = modulate.a
		if twin != null:
			twin.modulate.a = modulate.a
		return
	if not active:
		var p := get_tree().get_first_node_in_group("player") as Player
		body.goal = Vector2(body.base_x + sin(_t * 1.3) * 10.0, _floor - 92.0 + sin(_t * 2.1) * 5.0)
		body.look = -0.9 if p != null and p.global_position.x > body.base_x else PI + 0.9
	elif state == State.SPECIAL:
		if _t > 0.9:
			_enter(State.CHASE)
			body.sink()
			_move = ""
			_wait = 0.5
	elif not _player_alive():
		body.sink()
	elif _move == "":
		_wait -= delta
		if _wait <= 0.0 and body.mode == "" and (twin == null or twin.mode == ""):
			_start_move(_choose())
	else:
		_do_move(delta)
	body.update(delta)
	if twin != null:
		twin.update(delta)
	# 本体は 頭の場所（土の中なら 床のすぐ上）
	global_position = Vector2(clampf(body.head.x, arena_left, arena_right), minf(body.head.y, _floor - 8.0))
	sprite.global_position = body.head
	collision_layer = 4 if body.mode != "" and body.head.y < _floor + 8.0 else 0


func _choose() -> String:
	if _since_stand >= 1:
		_since_stand = 0
		return "stand"
	_since_stand += 1
	var s := ["arc", "plow", "quake"]
	s.erase(_last)
	_last = s.pick_random()
	return _last


func _in(x: float) -> float:
	return clampf(x, arena_left + 26.0, arena_right - 26.0)


func _go(step: String) -> void:
	_step = step
	_st = 0.0


func _start_move(m: String) -> void:
	_move = m
	_count = 0
	_enter(State.RECOVER)
	var px := player.global_position.x
	match m:
		"arc": _mark_arc(body)
		"plow":
			var side := 1.0 if px - arena_left > arena_right - px else -1.0      # 広いほうから来る
			_aim = Vector2(_in(px - side * 250.0), _in(px + side * 270.0))
			body.mark(_aim.x, WARN)
			_go("warn")
			Game.sfx("slam", -14.0)
			if not _hinted:
				_hinted = true
				Game.banner.emit("地面が ゆれる", "土の もりあがった所から 出てくる", Color(1.0, 0.8, 0.55))
		"stand":
			var side := 1.0 if randf() < 0.5 else -1.0
			if px + side * 100.0 > arena_right - 30.0 or px + side * 100.0 < arena_left + 30.0:
				side = -side
			_aim.x = _in(px + side * 100.0)
			body.mark(_aim.x, 0.6)
			_go("warn")
		"quake":
			_go("warn")
			EnemyVoice.play(self, "alert", true)
			if player != null:
				player.shake(5.0)


## 出る所と 落ちる所に、土の もりあがりを出す
func _mark_arc(b: WormBody) -> void:
	var px := player.global_position.x + player.velocity.x * 0.25
	var side := 1.0 if _count % 2 == 0 else -1.0
	if player.global_position.x < (arena_left + arena_right) * 0.5:
		side = -side
	var to := _in(px)
	var from := _in(px - side * 235.0)
	if absf(from - to) < 130.0:
		from = _in(px + side * 235.0)
	_aim = Vector2(from, to)
	b.mark(from, WARN)
	b.mark(to, WARN + 0.7)
	Game.sfx("slam", -14.0)
	_go("warn")


func _hurt(b: WormBody, damage: float, red: bool, head_only := false) -> void:
	if not b.hit and _player_alive() and b.touches(player, head_only):
		b.hit = player.take_hit(damage * power, b.head.x, 210.0, red)


func _do_move(delta: float) -> void:
	match _move:
		"arc":
			var b := body if twin == null or _count % 2 == 0 else twin
			var others := [body] if twin == null else [body, twin]
			for o: WormBody in others:
				if o.mode in ["arc", "down"]:
					_hurt(o, arc_damage, true)
			if _step == "warn":
				_open_mouth(b)
				if _st >= WARN and b.mode == "":
					b.arc(_aim.x, _aim.y, 150.0)
					Game.sfx("swing_heavy", 0.0)
					EnemyVoice.play(self, "attack", true)
					_go("fly")
			elif _step == "fly":
				var landed := b.mode in ["down", ""]
				if landed and _st < 90.0:
					Game.sfx("slam", -2.0)
					player.shake(5.0)
					_st = 100.0
				if landed and (twin != null or b.mode == ""):
					_count += 1
					if _count < (2 if twin == null else 4):
						_mark_arc(body if twin == null or _count % 2 == 0 else twin)
					else:
						_go("end")
			elif body.mode == "" and (twin == null or twin.mode == ""):
				_finish(0.45)
		"plow":
			var pair := [body] if twin == null else [body, twin]
			for o: WormBody in pair:
				_hurt(o, plow_damage, true)
			if _step == "warn":
				if _st >= WARN:
					body.plow(_aim.x, _aim.y)
					Game.sfx("slam", -5.0)
					if twin != null:
						twin.mark(_aim.y, WARN)
					_go("run")
			elif _step == "run":
				# 2匹のときは、もう1匹が むこうから来る
				if twin != null and _st > 1.0 and _count == 0:
					_count = 1
					twin.plow(_aim.y, _aim.x)
				if body.mode == "" and (twin == null or (_count == 1 and twin.mode == "")):
					_finish(0.45)
		"quake": _quake()
		"stand": _stand()


func _open_mouth(b: WormBody) -> void:
	if b.head_sprite.animation != "open":
		b.head_sprite.play("open")


func _finish(wait: float) -> void:
	_move = ""
	_wait = wait * (1.0 if phase == 1 else 0.6) * randf_range(0.8, 1.3)
	_enter(State.CHASE)


func _quake() -> void:
	if _st >= 0.35 and _count < (2 if phase == 1 else 3):
		_st = -0.75
		var off := 23.0 * (_count % 2)
		_count += 1
		for i in range(-4, 5):
			var x := player.global_position.x + i * 46.0 + off
			if x > arena_left and x < arena_right:
				BossHazard.make(get_parent(), Vector2(x, _floor), "spike", spike_damage * power, ROOT, {"warn": 0.7, "height": 62.0, "life": 0.4})
	elif _st >= 0.35:
		_finish(0.7)


func _stand() -> void:
	var to := player.global_position - Vector2(body.base_x, _floor)
	var dir := 1.0 if to.x >= 0.0 else -1.0
	match _step:
		"warn":
			if _st >= 0.6:
				body.stand(_aim.x)
				body.look = -PI * 0.5
				sprite.play("idle")
				Game.sfx("slam", -5.0)
				_go("rise")
		"rise":
			if _st >= 0.4:
				_go("wind")
				EnemyVoice.play(self, "attack", true)
		"wind":     # 頭をうしろへ引いて ねらう
			_open_mouth(body)
			body.goal = Vector2(body.base_x - dir * 26.0, _floor - 112.0)
			body.speed = 260.0
			body.look = (player.global_position + Vector2(0, -10) - body.head).angle()
			if _st < WIND - 0.12:
				_aim = Vector2(body.base_x + clampf(to.x, -150.0, 150.0), _floor - 14.0)
			if _st >= WIND:
				body.goal = _aim
				body.speed = 760.0
				body.hit = false
				body.look = (_aim - body.head).angle()
				Game.sfx("swing_heavy", 0.0)
				_go("lunge")
		"lunge":
			_hurt(body, bite_damage, false, true)
			if body.head.distance_to(_aim) < 4.0 or _st > 0.4:
				sprite.play("stagger")
				Game.sfx("slam", -2.0)
				player.shake(4.0)
				body.look = 0.7 if _aim.x >= body.base_x else PI - 0.7
				_go("stuck")
		"stuck":
			if _st >= stuck_time * (1.0 if phase == 1 else 0.85):
				_count += 1
				body.goal = Vector2(body.base_x, _floor - 108.0)
				body.speed = 330.0
				sprite.play("idle")
				_go("wind" if _count < phase else "spit")
		"spit":
			body.goal = Vector2(body.base_x, _floor - 112.0)
			body.look = -PI * 0.5 + dir * 0.7
			_open_mouth(body)
			if _st >= 0.6 and _count < 90:
				_count = 99
				for i in 2 + phase:
					if get_tree().get_nodes_in_group("swamp_brood").size() < 5:
						SwampBrood.make(get_parent(), body.head, Vector2(dir * (50.0 + i * 55.0), -120.0), "larva", larva_damage * power)
				Game.sfx("magic", -8.0)
			if _st >= 1.0:
				body.sink()
				_go("end")
		"end":
			if body.mode == "":
				_finish(0.5)


# ---------- 形態・ダメージ ----------
func _cancel_move() -> void:
	_move = ""


func _start_phase(new_phase: int) -> void:
	_move = ""
	super._start_phase(new_phase)
	_mode_roar()
	# 体の うしろ半分が ちぎれて、もう1匹になる
	for i in range(body._segs.size() - 1, 5, -1):
		if i < body._segs.size() - 1:
			body._segs[i].queue_free()
			body._parts[i].queue_free()
			body._segs.remove_at(i)
			body._parts.remove_at(i)
	var h := AnimatedSprite2D.new()
	h.sprite_frames = sprite.sprite_frames
	h.offset = sprite.offset
	h.play("open")
	twin = WormBody.make(self, 5, _mat, h)
	twin.floor_y = _floor
	twin.hide_body()
	Game.banner.emit("大虫が ちぎれた", "2匹になって おそってくる", Color(1.0, 0.7, 0.55))


func _on_stagger(_dir: float, _knockback: float) -> void:
	# 立っているときだけ、たおれこむ
	if _move == "stand" and _step in ["wind", "spit", "rise"]:
		var dir := 1.0 if player != null and player.global_position.x >= body.base_x else -1.0
		_aim = Vector2(body.base_x + dir * 60.0, _floor - 14.0)
		body.goal = _aim
		body.speed = 420.0
		body.look = 0.7 if dir > 0.0 else PI - 0.7
		sprite.play("stagger")
		Game.sfx("clang", 0.0)
		_go("stuck")
		_st = -0.6


func _finish_death(dir: float) -> void:
	global_position = Vector2(clampf(body.head.x, arena_left, arena_right), _floor - 8.0)
	super._finish_death(dir)
	velocity = Vector2.ZERO
	body.fall_dead()
	if twin != null:
		if twin.mode == "":
			twin.visible = false
		twin.fall_dead()


func is_open() -> bool:
	return _move == "stand" and _step == "stuck"


func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	# ふしが たくさんあるので、1回の攻撃で 何度も当たらないようにする
	if _hit_lock > 0.0:
		return false
	if is_open():
		damage *= stuck_bonus
	var ok := super.take_hit(damage, from_x, poise_damage, knockback)
	if ok:
		_hit_lock = 0.16
	return ok


func _tell() -> float:
	var left := -1.0
	match _move:
		"arc": left = WARN - _st if _step == "warn" else -1.0
		"stand": left = WIND - _st if _step == "wind" else -1.0
	return 0.35 + 0.4 * (1.0 - left / 0.35) if left > 0.0 and left < 0.35 else 0.0


func _tell_red() -> bool:
	return _move != "stand"
