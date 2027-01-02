class_name JailCage
extends Node2D
## 上から落ちてくる おり（鍵穴の獄卒が よぶ）。床の赤い影で知らせてから落ちる。防御できない。
## つかまると中から出られない。中で攻撃すると こわれる（強攻撃は2回ぶん）。外れたおりは しばらくすると消える

static var CAGE: Texture2D = HdTex.of(preload("res://assets/sprites/jail_cage.png"))
const WARN := 0.85         ## 影が出てから、床に落ちるまでの秒数
const WIDTH := 20.0        ## つかまる幅（中心から左右へ）
const NEED := 4            ## こわすのに要る攻撃の回数
const HOLD := 3.2          ## こわさなくても、この秒数で開く

var damage := 12.0
var keeper: Enemy = null
var caught := false
var _t := 0.0
var _landed := false
var _broken := 0
var _player: Player = null
var _gone := -1.0
var _shake := 0.0


static func make(parent: Node, pos: Vector2, damage_: float, keeper_: Enemy) -> JailCage:
	var c := JailCage.new()
	c.damage = damage_
	c.keeper = keeper_
	c.z_index = 4
	parent.add_child(c)
	c.global_position = pos
	c.add_to_group("jail_cages")
	return c


func _physics_process(delta: float) -> void:
	_t += delta
	_shake = maxf(0.0, _shake - delta * 8.0)
	queue_redraw()
	if _gone >= 0.0:
		_gone += delta
		if _gone > 0.6:
			queue_free()
		return
	if _t >= WARN and not _landed:
		_landed = true
		_shake = 1.0
		Game.sfx("slam", -5.0)
		_player = get_tree().get_first_node_in_group("player") as Player
		if _player != null:
			var to := _player.global_position - global_position
			if absf(to.x) < 140.0:
				_player.shake(3.0)
			if absf(to.x) < WIDTH and to.y > -50.0 and to.y < 14.0 and not is_instance_valid(Enemy.holder) and is_instance_valid(keeper) and keeper.state != Enemy.State.DEAD:
				if _player.take_hit(damage, global_position.x, 0.0, true) and _player.state != Player.State.DEAD:
					caught = true
					_t = WARN
					Enemy.holder = keeper
					keeper.call_out("おりに とじこめられた", "攻撃して、おりをこわす", Color(1.0, 0.7, 0.6), true)
	if not caught:
		if _t > WARN + 1.4:
			_gone = 0.0
		return
	if not is_instance_valid(_player) or _player.state == Player.State.DEAD or not is_instance_valid(keeper) or keeper.state == Enemy.State.DEAD or _t > WARN + HOLD:
		_open()
		return
	# 中にいる間：おりの外へ出られない
	_player.global_position.x = clampf(_player.global_position.x, global_position.x - 11.0, global_position.x + 11.0)
	_player.velocity.y = maxf(_player.velocity.y, 0.0)
	for b in ["attack", "heavy"]:
		if Input.is_action_just_pressed(b) and _player.state != Player.State.HURT:
			_broken += 2 if b == "heavy" else 1
			_shake = 1.0
			Game.sfx("clang", -4.0)
	MashMark.tell(_player, float(_broken) / NEED)
	if _broken >= NEED:
		_open()


func _open() -> void:
	if caught and is_instance_valid(keeper) and Enemy.holder == keeper:
		Enemy.holder = null
	caught = false
	_gone = 0.0
	Game.sfx("clang", 0.0)


func _exit_tree() -> void:
	if caught and is_instance_valid(keeper) and Enemy.holder == keeper:
		Enemy.holder = null


func _draw() -> void:
	if _t < WARN and _gone < 0.0:
		var k := _t / WARN
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, lerpf(12.0, 27.0, k), Color(0.02, 0.0, 0.02, 0.35 + 0.35 * k))
		draw_arc(Vector2.ZERO, lerpf(14.0, 27.0, k), 0.0, TAU, 32, Color(1.0, 0.25, 0.2, 0.3 + 0.6 * k), 2.0)
		draw_set_transform(Vector2.ZERO)
	var fall := clampf((_t - WARN + 0.22) / 0.22, 0.0, 1.0)
	if fall <= 0.0:
		return
	var y := -230.0 * (1.0 - fall * fall)
	var f := 0 if _broken < 2 else (1 if _broken < NEED else 2)
	var a := 1.0 if _gone < 0.0 else 1.0 - _gone / 0.6
	var x := sin(_t * 70.0) * 2.0 * _shake
	if y < -1.0:
		draw_line(Vector2(0, y - 66.0), Vector2(0, -330.0), Color(0.25, 0.24, 0.27), 2.0)
	draw_texture_rect_region(CAGE, Rect2(-28.0 + x, y - 66.0, 56.0, 70.0), Rect2(f * 56, 0, 56, 70), Color(0.55, 0.53, 0.56, a))
