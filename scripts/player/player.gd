class_name Player
extends CharacterBody2D
## プレイヤー（騎士）の動き。
## 数字はインスペクターで変えられる。攻撃の中身は下の ATTACKS を直す。

signal hp_changed
signal stamina_changed
signal died

enum State { FREE, ROLL, ATTACK, GUARD, HEAL, HURT, DEAD, REST, LEDGE }

@export_group("移動")
@export var run_speed := 100.0
@export var jump_speed := 300.0
@export var gravity := 780.0
@export var roll_speed := 185.0
@export var roll_time := 0.44
@export var guard_walk_speed := 32.0

@export_group("スタミナ")
@export var stamina_regen := 44.0        ## 1秒あたりの回復量
@export var stamina_regen_delay := 0.65  ## 使ってから回復が始まるまでの秒数
@export var roll_cost := 22.0
@export var dash_speed := 1.6            ## ダッシュ（シフト か C を押しながら移動）の速さ。走る速さの何倍か
@export var dash_cost := 20.0            ## ダッシュが1秒に使うスタミナ
@export var dash_start := 10.0           ## ダッシュを始めるのに要るスタミナ（使い切ったあと、少し回復するまで走れない）
@export var charge_walk := 0.45          ## 魔法をためている間の、歩く速さの倍率
@export var jump_cost := 0.0

@export_group("覚えた技")
@export var air_dash_speed := 250.0
@export var air_dash_time := 0.17
@export var plunge_speed := 430.0
@export var light_blade: PackedScene     ## 「光の刃」で飛ばすもの

@export_group("戦い")
@export var base_damage := 20.0
@export var hurt_invincible_time := 0.7  ## 攻撃を受けたあとの無敵時間
@export var heal_ratio := 0.45           ## 回復びん1本で最大HPの何割を回復するか
@export var heal_time := 0.85

## 攻撃の一覧。time=全体の長さ、hit_from〜hit_to=当たり判定が出る時間、
## power=ダメージ倍率、stamina=使うスタミナ、push=踏み込む速さ、
## poise=敵をひるませる強さ、next=続けて出せる攻撃
## reach・high（書けば）＝当たる所の 横の広さと高さの倍率、anim＝絵の速さの倍率。格闘場（combat_arena.gd）が その場で書きかえるので static var
static var ATTACKS := {
	"attack1": {"time": 0.38, "hit_from": 0.11, "hit_to": 0.24, "power": 1.0, "stamina": 16.0, "push": 60.0, "poise": 1.0, "next": "attack2", "sfx": "swing"},
	"attack2": {"time": 0.38, "hit_from": 0.11, "hit_to": 0.24, "power": 1.05, "stamina": 16.0, "push": 60.0, "poise": 1.0, "next": "attack3", "sfx": "swing"},
	"attack3": {"time": 0.46, "hit_from": 0.19, "hit_to": 0.32, "power": 1.35, "stamina": 20.0, "push": 150.0, "poise": 1.6, "next": "", "sfx": "swing"},
	# ---- 覚えた技 ----
	"plunge": {"time": 9.0, "hit_from": 0.0, "hit_to": 9.0, "power": 1.8, "stamina": 18.0, "push": 0.0, "poise": 3.0, "next": "", "sfx": "swing_heavy"},
	"use": {"time": 0.34, "hit_from": 9.0, "hit_to": 9.0, "power": 0.0, "stamina": 0.0, "push": 0.0, "poise": 0.0, "next": "", "sfx": "swing"},   # サブ武器・魔法をふる動き
	"flame": {"time": 0.74, "hit_from": 9.0, "hit_to": 9.0, "power": 0.0, "stamina": 0.0, "push": 0.0, "poise": 0.0, "next": "", "sfx": "swing"},   # 魔法「炎の剣」：炎をまとった剣を ふりぬく（当たりは spells.gd）
	"cast": {"time": 0.42, "hit_from": 9.0, "hit_to": 9.0, "power": 0.0, "stamina": 24.0, "push": 0.0, "poise": 0.0, "next": "", "sfx": "swing"},
	"torch": {"time": 0.44, "hit_from": 0.17, "hit_to": 0.29, "power": 0.5, "stamina": 13.0, "push": 60.0, "poise": 0.7, "next": "", "sfx": "sub_torch_use"},   # 灯した松明をふる（torch_hand.gd）。連続では つながらない
	"heavy": {"time": 0.74, "hit_from": 0.33, "hit_to": 0.50, "power": 2.3, "stamina": 32.0, "push": 70.0, "poise": 3.0, "next": "", "sfx": "swing_heavy"},
}

var hp := 100.0
var stamina := 100.0
var facing := 1
var state := State.FREE
var interact_target: Node = null   # 近くにある「調べられるもの」
var last_safe_pos := Vector2.ZERO  # 最後に地面に立っていた場所
var controllable := true
var _cut := false          # ステージを移る演出の間（cut_walk）
var _cut_x := 0.0
var speed_mult := 1.0              # 水の中などで遅くなるとき、1より小さくする
var slippery := false              # 氷の上ですべるとき true（ステージが決める）
var swim_areas: Array = []         # いま入っている深い水（deep_water.gd が出し入れする）
var breath := BREATH_MAX           # 水の中で息が続く残り時間（秒）
const BREATH_MAX := 9.0

var _air_jump := true        # 二段ジャンプをまだ使えるか
var _air_dash := true        # 空中ダッシュをまだ使えるか
var _dash_t := 0.0
var _landed_t := -1.0        # 落下斬りで着地してからの時間
var _cast_done := false
var _cast_kind := ""         # いまふっているのは "sub"（サブ武器）か "spell"（魔法）か
var _cast_stage := 1         # いま出す魔法の段階（F を長押しして ためた数。1〜魔法のレベル）
var dashing := false         # いまダッシュしているか
var _jump2_t := 0.0          # 二段ジャンプの「空中をける」絵を出す残り時間
var _land_t := 0.0           # 着地の絵を出す残り時間
var _hook_to := Vector2.ZERO # フックショットで飛んでいく先
var _hook_t := 0.0
var tools: PlayerTools       # サブ武器と魔法の中身（scripts/player/player_tools.gd）

var _t := 0.0                # いまの状態になってからの時間
var _attack := ""            # いま出している攻撃
var _hit_done: Array = []    # 今回の攻撃ですでに当てた相手
var _queued := ""            # 先行入力された行動
var _combo_next := ""        # ふり終わった後も、少しの間は 続きの攻撃につながる（連打しなくても 連撃になる）
var _combo_t := 0.0
const COMBO_GRACE := 0.5     ## ふり終わってから、続きの攻撃につながる時間（秒）
var _recover := ""           # 攻撃のあと、立ち姿へ なめらかに戻る絵（名前の後ろに _r。tools/art3d/anims.py）
var _turn_t := 0.0           # ふり向きの絵を出す残り時間
const TURN_TIME := 5.0 / 30.0
var _sheet_left := false     # いま付けている絵が 左向き用か
var _sheet_torch := false    # いま付けている絵が 松明を持った絵か
var _queued_time := 0.0
var _regen_wait := 0.0
var _invincible := 0.0
var _healed := false
var _coyote := 0.0
var _step_t := 0.0
var _step_frame := -1            # 前のコマ（足が地面につくコマに入った時に 足音を鳴らす）
var _step_skip := false
var _armor_last := {}            # 音の名前 → 前に鳴らした番号（同じ番号を続けない）
const STEP_FRAMES := {"run": [4, 12], "sprint": [4, 12], "guard_walk": [5, 11]}     ## 足が地面につくコマ（tools/art3d/anims.py の動きから）
var _was_on_floor := true
var _flash := 0.0
var _heal_fx: HealGlow                  # 回復の光（飲んでいる間だけ持っている）
var _wall_t := 0.0           # 壁けりのあと、少しの間は横の入力を弱める
var _drown_t := 0.0
var _regen_hp_t := 0.0
var _breath_bar: Node2D
## ---- 戦いの手ごたえ ----
## 見切り：敵の攻撃を、回避（D）の無敵時間でぎりぎりよけると起きる。スタミナが少しもどり、
## COUNTER_TIME 秒の間、次の剣の一撃が COUNTER_POWER 倍になって、敵を必ずひるませる。
const COUNTER_TIME := 1.6
const COUNTER_POWER := 1.6
## 盾で守るごほうび。
## 守った直後 GUARD_COUNTER_TIME 秒の間、次の剣の一撃が GUARD_COUNTER_POWER 倍になって、敵を必ずひるませる（盾返し）。
## 構えてから JUST_GUARD 秒以内に受けると「ぴったり防御」：スタミナを使わず、敵がよろけ、盾返しが JUST_COUNTER_POWER 倍になる。
## 技「受け流し」を覚えると、ぴったり防御の時間が PARRY_SKILL_TIME だけのびる（装備の parry でも のびる）。
const GUARD_COUNTER_TIME := 1.2
const GUARD_COUNTER_POWER := 1.4
const JUST_GUARD := 0.11
const JUST_COUNTER_POWER := 1.7
const PARRY_SKILL_TIME := 0.11
const GUARD_DRAIN := 13.0      # 構えている間、1秒に減る体力（スタミナ）。難しさで軽くなる
const GUARD_START := 12.0      # これだけ体力が無いと、バリアを出せない
const GUARD_BROKEN := 0.9      # 体力が切れてバリアが割れたあと、また出せるまでの秒
const GUARD_COST := 0.8        # 守るスタミナ＝受けるはずのダメージ × これ（盾と防御力で さらに軽くなる）
const DODGE_REFUND := 24.0   # 見切りでもどるスタミナ
## 当たった瞬間に止まる長さ（秒）。攻撃ごと。ここに無い攻撃は 0.06
const HIT_STOP := {"attack3": 0.09, "heavy": 0.13, "plunge": 0.12}
var _dodged := false         # 今回の回避で、もう見切りが起きたか
var _counter_t := 0.0        # 見切りのあと、反撃が強くなる残り時間
var _empowered := false      # いまふっている攻撃が、見切りの反撃か
var _counter_power := COUNTER_POWER     # 反撃の倍率（見切り・盾返し・ぴったり防御で ちがう）
var _counter_text := "反撃！"
static var _guard_tip := false
var guard_fx: GuardFx         # 前に出るバリア（guard_fx.gd）
var _jumped := false          # いま空中にいるのは、ジャンプしたからか（歩いて降りたなら false）
var _guard_lock := 0.0        # バリアが割れて、出せない残り時間
var _guard_rang := false
var _guard_held := false      # 割れたあと、ボタンを押しっぱなしか（はなすまで出ない）
var short_t := 0.0            # 「体力が足りない」合図の残り時間（HUD のゲージが赤くゆれる）
const SNEAK_SPEED := 46.0    # しのび足の速さ
const SNEAK_STRIDE := 32.0   # しのび足の絵（sneak）を ふつうの速さで回した時に進む速さ（足が すべって見えないように合わせる）
const BODY_H := [26.0, 17.0] # 体の当たりの高さ：立っている時・かがんでいる時
var sneaking := false        # かがんでいる（↓）。enemy.gd の _sees_player が見る
const DROP_HOLD := 0.38      # ↓ をこの秒数 押しつづけると、うすい足場から下へ降りる
var _down_t := 0.0           # ↓ を押しつづけている時間
var _drop_t := 0.0           # 降りている最中（この間は うすい足場をすり抜ける）
var _drop_body: PhysicsBody2D = null   # すり抜けている「動く足場」

@onready var visuals: Node2D = $Visuals
@onready var sprite: AnimatedSprite2D = $Visuals/Sprite
@onready var hitbox: Area2D = $Visuals/Hitbox
@onready var camera: Camera2D = $Camera


func _ready() -> void:
	add_to_group("player")
	floor_snap_length = 6.0         # 坂を下るとき、地面からはなれない
	guard_fx = GuardFx.new()
	visuals.add_child(guard_fx)
	tools = PlayerTools.new()
	tools.name = "Tools"
	add_child(tools)
	_breath_bar = Node2D.new()      # 息のゲージ（水にもぐっている間だけ、頭の上に出る）
	_breath_bar.z_index = 6
	_breath_bar.draw.connect(_draw_breath)
	add_child(_breath_bar)
	# 装備に合わせて見た目の色を変える（シェーダーは assets/shaders/player_look.gdshader）
	var look := sprite.material as ShaderMaterial
	if look != null:
		look.shader = load("res://assets/shaders/player_look.gdshader")
		_apply_equipment_look()
		Game.equipment_changed.connect(_apply_equipment_look)
	hp = Game.max_hp()
	stamina = Game.max_stamina()
	last_safe_pos = global_position
	sprite.play("idle")
	Game.stats_changed.connect(_on_stats_changed)


func _on_stats_changed() -> void:
	hp = Game.max_hp()
	stamina = Game.max_stamina()
	hp_changed.emit()
	stamina_changed.emit()


func _physics_process(delta: float) -> void:
	_t += delta
	_invincible = maxf(0.0, _invincible - delta)
	_queued_time = maxf(0.0, _queued_time - delta)
	if _queued_time == 0.0:
		_queued = ""
	_combo_t = maxf(0.0, _combo_t - delta)
	_read_buffered_input()
	_update_flash(delta)

	_wall_t = maxf(0.0, _wall_t - delta)
	if _counter_t > 0.0:
		_counter_t -= delta
		if state != State.ATTACK and fmod(_counter_t, 0.3) < delta:
			_flash_color(Color(1.0, 0.9, 0.45), 0.45)      # 反撃できる間は、体が金色にまたたく
	_update_water(delta)
	if is_swimming() and state != State.DEAD:
		# 深い水の中：ゆっくり沈む。↑ でひとかき
		velocity.y = move_toward(velocity.y, 70.0, gravity * 0.45 * delta)
		_coyote = 0.0
		_air_jump = true
		_air_dash = true
	elif not is_on_floor():
		velocity.y = minf(velocity.y + gravity * delta, 520.0)
		_coyote = maxf(0.0, _coyote - delta)
	else:
		_jumped = false
		_off_dir = facing
		_off_y = global_position.y
		_coyote = 0.1
		_air_jump = true
		_air_dash = true

	if state == State.LEDGE:
		_state_ledge(delta)
		return
	_ledge_wait = maxf(0.0, _ledge_wait - delta)

	# フックショットで引っぱられている間は、ほかの動きをしない
	if _hook_t > 0.0:
		_hook_t -= delta
		var to := _hook_to - (global_position + Vector2(0, -16))
		if to.length() < 14.0 or _hook_t <= 0.0 or (_hook_t < 0.52 and (is_on_wall() or is_on_ceiling())):
			_hook_t = 0.0
			_jumped = true
			velocity = Vector2(facing * 50.0, -160.0)   # 着いたら、ふちに乗れるよう少しはねる
			_air_jump = true
			_air_dash = true
		else:
			velocity = to.normalized() * 400.0
			_play("dash")
			move_and_slide()
			return

	_update_sneak()
	_update_drop(delta)
	match state:
		State.FREE: _state_free(delta)
		State.ROLL: _state_roll(delta)
		State.ATTACK: _state_attack(delta)
		State.GUARD: _state_guard(delta)
		State.HEAL: _state_heal(delta)
		State.HURT: _state_hurt(delta)
		State.DEAD: velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		State.REST: velocity.x = 0.0

	_body_block()
	var fall_speed := velocity.y
	move_and_slide()

	if is_on_floor():
		if not _was_on_floor and state != State.DEAD:
			if is_swimming():
				Game.sfx("land", -16.0)
			else:
				_armor_sound("land_armor", 2, -2.0)          # 鎧ごと どしんと降りる
				_step_skip = true                            # すぐ後の1歩は 鳴らさない
			if fall_speed > 230.0:
				_land_t = 0.28           # 高い所から降りたら、着地の絵を出す（動きは止めない）
		if state != State.ROLL and state != State.HURT:
			last_safe_pos = global_position
	_was_on_floor = is_on_floor()

	_update_guard_fx(delta)
	# スタミナの自然回復（防御中は回復しない。減っていく）
	# 空中では スタミナが もどらない（走る → とぶ → 走る のくり返しで、ずっと走れてしまうため。ユーザー 2027-01-02）
	var footing := is_on_floor() or is_swimming()
	if footing:
		_regen_wait = maxf(0.0, _regen_wait - delta)
	if footing and _regen_wait == 0.0 and stamina < Game.max_stamina() and state != State.ROLL and state != State.ATTACK and state != State.GUARD:
		var rate := stamina_regen * (1.0 + Game.equip("regen"))
		stamina = minf(Game.max_stamina(), stamina + rate * delta)
		stamina_changed.emit()


## かがむ：地面の上で ↓ を押している間。体の当たりも低くなる（頭の上が せまい所では 立てない）
func _update_sneak() -> void:
	var was := sneaking
	sneaking = controllable and not Game.ring_open and state == State.FREE and is_on_floor() and not is_swimming() \
		and not tools.charging and Input.is_action_pressed("ui_down")
	if was == sneaking:
		return
	var shape: RectangleShape2D = $Shape.shape
	shape.size.y = BODY_H[1] if sneaking else BODY_H[0]
	$Shape.position.y = -shape.size.y * 0.5
	if sneaking:
		_armor_sound("armor_move", 3, -9.0)


## うすい足場（下からすり抜けられる足場・動く足場）の上で ↓ を少し長く押すと、下へ降りる。
## 石の床の上では何も起きない。押す長さは DROP_HOLD。
func _update_drop(delta: float) -> void:
	if _drop_t > 0.0:
		_drop_t -= delta
		if _drop_t <= 0.0:
			if state != State.DEAD:
				set_collision_mask_value(4, true)
			if is_instance_valid(_drop_body):
				remove_collision_exception_with(_drop_body)
			_drop_body = null
		return
	var want := sneaking and is_on_floor() and _move_input() == 0.0      # 枝の上を しのび足で歩いている間は 降りない
	_down_t = _down_t + delta if want else 0.0
	if _down_t < DROP_HOLD:
		return
	_down_t = 0.0
	var c := move_and_collide(Vector2(0, 3), true)     # 足もとに何があるか調べる（動かない）
	if c == null:
		return
	var body := c.get_collider()
	if body is TileMapLayer:
		# タイル：足もとの左・まん中・右のマスを見る。うすい足場は、当たり判定の2番目の層（層4）に形がある。
		# 石の床（1番目の層）にも乗っているときは降りない
		var thin := false
		for dx in [-5.0, 0.0, 5.0]:
			var td: TileData = body.get_cell_tile_data(body.local_to_map(body.to_local(global_position + Vector2(dx, 3.0))))
			if td == null:
				continue
			if td.get_collision_polygons_count(0) > 0:
				return
			thin = thin or td.get_collision_polygons_count(1) > 0
		if not thin:
			return
		set_collision_mask_value(4, false)
	elif body is PhysicsBody2D and body.is_shape_owner_one_way_collision_enabled(body.shape_find_owner(c.get_collider_shape_index())):
		_drop_body = body
		add_collision_exception_with(body)
	else:
		return
	_drop_t = 0.16
	_coyote = 0.0
	velocity.y = 60.0


# ---------- 入力 ----------
func _read_buffered_input() -> void:
	if not controllable or state == State.DEAD or state == State.REST or Game.ring_open:
		return
	if tools.torch_lit and Input.is_action_just_pressed("guard"):
		_queued = "torch"
		_queued_time = 0.22
		if state == State.ATTACK and ATTACKS.has(_attack) and _attack != "torch":      # 剣をふっている間に押したら、ふり終わってから
			_queued_time = maxf(0.22, float(ATTACKS[_attack]["time"]) - _t + 0.08)
	for action in ["attack", "heavy", "roll", "jump", "heal", "skill", "sub"]:
		if Input.is_action_just_pressed(action):
			_queued = action
			_queued_time = 0.22
			# ふっている間に押した攻撃は、ふり終わるまで おぼえておく（早く連打しなくても 連撃になる）
			if action == "attack" and state == State.ATTACK and ATTACKS.has(_attack):
				_queued_time = maxf(0.22, float(ATTACKS[_attack]["time"]) - _t + 0.08)


func _take_queued() -> String:
	var q := _queued
	_queued = ""
	_queued_time = 0.0
	return q


func _move_input() -> float:
	if _cut:                                     # ステージを移る演出：門まで歩く
		var d := _cut_x - global_position.x
		return signf(d) if absf(d) > 3.0 else 0.0
	if not controllable or Game.ring_open:      # えらぶ輪の間は、左右キーは輪を回すのに使う
		return 0.0
	return Input.get_axis("move_left", "move_right")


# ---------- 状態ごとの動き ----------
func _state_free(delta: float) -> void:
	var dir := _move_input()
	if dir != 0.0:
		_set_facing(1 if dir > 0.0 else -1)
	var accel := 900.0 if is_on_floor() else 520.0
	if slippery and is_on_floor() and not Game.has_skill("frost_step"):
		accel = 170.0   # 氷：なかなか止まれない
	# 空中ダッシュ中は、重力を無視してまっすぐ進む
	if _dash_t > 0.0:
		_dash_t -= delta
		velocity = Vector2(facing * air_dash_speed, 0.0)
		_play("dash")
		if _dash_t <= 0.0:
			velocity.x = facing * run_speed
		return
	var top_speed := run_speed * speed_mult * (1.0 + Game.equip("speed"))
	if is_swimming():
		top_speed = run_speed * (0.62 + Game.equip("swim") + (0.3 if Game.has_skill("mermaid_breath") else 0.0))
		accel = 420.0
	if _wall_t > 0.0:
		accel *= 0.15
	# 魔法をためている間は、ゆっくり歩く
	if tools.charging:
		top_speed *= charge_walk
	# ダッシュ：シフト か C を押しながら移動。地面の上だけ。スタミナを使いつづけ、無くなると止まる
	var was_dashing := dashing
	if sneaking:
		top_speed = minf(top_speed, SNEAK_SPEED * speed_mult * (1.0 + Game.equip("speed")))
	dashing = controllable and not sneaking and dir != 0.0 and is_on_floor() and not is_swimming() and not tools.charging \
		and Input.is_action_pressed("dash") and (stamina >= dash_start if not was_dashing else stamina > 0.0)
	if dashing:
		_use_stamina(dash_cost * delta)
		top_speed *= dash_speed
		accel *= 1.5
	elif was_dashing and not is_on_floor():
		# ダッシュからジャンプしても、とべる距離は変わらない（ステージの関門は ふつうの速さで作ってある）
		velocity.x = clampf(velocity.x, -top_speed, top_speed)
	velocity.x = move_toward(velocity.x, dir * top_speed, accel * delta)
	# 技：壁けり。かべにふれて落ちている間は、ずり落ちる速さがおそい
	if not is_on_floor() and not is_swimming() and velocity.y > 0.0 and dir != 0.0 and Game.has_skill("wall_kick") and _wall_side() == int(signf(dir)):
		velocity.y = minf(velocity.y, 55.0)

	if is_on_floor():
		_jump2_t = 0.0
		_land_t = maxf(0.0, _land_t - delta)
		sprite.speed_scale = 1.0
		if sneaking:
			_turn_t = 0.0
			_land_t = 0.0
			if absf(velocity.x) > 6.0:
				_play_or("sneak", "run")         # しのび足
				sprite.speed_scale = clampf(absf(velocity.x) / SNEAK_STRIDE, 0.5, 2.0)
			else:
				_play("rest")                    # かがんで じっとする
		elif _turn_t > 0.0:
			_turn_t -= delta                     # ふり向き：体を回す絵（右向きと左向きの絵の間をつなぐ）
			_play_or("turn", "idle")
		elif tools.charging:
			_play_or("charge", "idle")           # 魔法をためている：手を前に出す
		elif dashing:
			_play_or("sprint", "run")            # ダッシュ：前かがみで大またに走る
		elif absf(velocity.x) > 12.0:
			_play("run")
			sprite.speed_scale = clampf(absf(velocity.x) / run_speed, 0.6, 1.3)     # 足の動きを、進む速さに合わせる
		elif _land_t > 0.0:
			_play_or("land", "idle")             # 高い所から降りた：ひざを曲げて受ける
		elif _recover != "" and sprite.animation == _recover and sprite.is_playing():
			pass                                 # 攻撃のあと：立ち姿へ戻る絵が終わるまで待つ
		else:
			_play("idle")
		if sprite.animation != _recover:
			_recover = ""
		if absf(velocity.x) > 12.0 and not sneaking:
			_land_t = 0.0
			_footstep(dashing)
		else:
			_step_frame = -1
	else:
		_jump2_t = maxf(0.0, _jump2_t - delta)
		_turn_t = 0.0
		if _jump2_t > 0.0 or (velocity.y < 0.0 and sprite.animation == "jump2"):
			_play_or("jump2", "jump")            # 二段ジャンプ：けってから、ひざを かかえたまま のぼる
		else:
			_play("jump" if velocity.y < 0.0 else "fall")
		sprite.speed_scale = 1.0

	if not controllable:
		return
	if _try_ledge(dir):
		return

	# 調べる（かがり火・霧の門など）
	if Input.is_action_just_pressed("interact") and interact_target != null and is_on_floor():
		if interact_target.has_method("interact"):
			interact_target.interact(self)
			return

	# 防御（押している間）。松明を灯している間は 盾が無いので、W は松明をふる（_read_buffered_input）
	if not tools.torch_lit and Input.is_action_pressed("guard") and is_on_floor() and not _guard_held:
		if _guard_lock <= 0.0 and stamina >= GUARD_START:
			_enter(State.GUARD)
			if not _guard_rang:      # 盾を構える音。W を押すたびに1回だけ（受けたあとに もどる時は鳴らさない）
				_guard_rang = true
				Game.sfx("guard_up", -4.0)
			return
		_guard_held = true
		no_stamina()

	# 魔法をためている（F を押したまま）。はなすと、たまった段階の魔法が出る
	if tools.charging:
		if not Input.is_action_pressed("skill"):
			_cast_stage = tools.end_charge()
			_take_queued()
			_start_spell()
			return
		if _queued == "roll":
			tools.cancel_charge()            # 回避すると、ためは消える（MPは へらない）
		elif _queued != "jump":
			_take_queued()                   # ため中は、攻撃などはできない

	match _queued:
		"jump":
			if is_swimming():
				# 泳ぐ：水の中では ひとかき。水面では 水から飛び出す
				_take_queued()
				_jumped = true
				velocity.y = -jump_speed * (0.5 if is_underwater() else 0.95)
				Game.sfx("step", -8.0, 0.2)
			elif _coyote <= 0.0 and Game.has_skill("wall_kick") and _wall_side() != 0:
				# 技：壁けり。かべをけって、反対側へ跳ぶ
				_take_queued()
				var side := _wall_side()
				velocity = Vector2(-side * run_speed * 1.25, -jump_speed * 0.94)
				_set_facing(-side)
				_wall_t = 0.17
				_air_dash = true
				Game.sfx("jump", -6.0)
				Game.voice("jump")
				_flash_color(Color(0.8, 1.0, 0.7), 0.4)
			elif _coyote > 0.0:
				_take_queued()
				_jumped = true
				velocity.y = -jump_speed * (0.85 if speed_mult < 1.0 else 1.0)
				_coyote = 0.0
				Game.sfx("jump", -10.0)
				Game.voice("jump")
			elif _air_jump and Game.has_skill("double_jump"):
				# 技：二段ジャンプ
				_take_queued()
				_air_jump = false
				_jumped = true
				velocity.y = -jump_speed * 0.92
				Game.sfx("air_jump", -5.0)
				Game.voice("jump", true)
				_flash_color(Color(0.8, 0.9, 1.0), 0.5)
				# 空中をける絵と、足もとに広がる空気の輪（見た目だけ。当たり判定は無い）
				_jump2_t = 0.3
				sprite.stop()
				var burst := AirBurst.new()
				get_parent().add_child(burst)
				burst.global_position = global_position + Vector2(0, -1)
		"roll":
			if is_on_floor() and stamina > 0.0:
				_take_queued()
				_start_roll()
			elif not is_on_floor() and _air_dash and stamina > 0.0 and Game.has_skill("air_dash"):
				# 技：空中ダッシュ
				_take_queued()
				_air_dash = false
				_use_stamina(14.0)
				var d := _move_input()
				if d != 0.0:
					_set_facing(1 if d > 0.0 else -1)
				_dash_t = air_dash_time
				_invincible = maxf(_invincible, air_dash_time)
				Game.sfx("roll", -4.0)
				Game.voice("dodge")
		"skill":
			# 魔法（F）。中身は player_tools.gd
			# 育てた魔法は、押したままにすると たまる（上の「ためている」へ）。Lv1 の魔法は すぐ出る
			_take_queued()
			if tools.can_spell():
				if tools.max_stage() > 1:
					tools.begin_charge()
				else:
					_cast_stage = 1
					_start_spell()
		"sub":
			# サブ武器（G）
			_take_queued()
			if Game.sub_equipped == "torch":
				tools.toggle_torch()        # たいまつは攻撃しない。灯す・消す（動きは止まらない）
			elif tools.can_sub():
				_cast_done = false
				_cast_kind = "sub"
				_start_attack("use")
		"attack":
			if stamina > 0.0:
				_take_queued()
				# ふり終わった直後なら、続きの攻撃（2段目・3段目）につなげる
				_start_attack(_combo_next if _combo_t > 0.0 and ATTACKS.has(_combo_next) else "attack1")
		"torch":
			_take_queued()
			if tools.torch_lit:
				if stamina > 0.0:
					_start_attack("torch")
				else:
					no_stamina()
		"heavy":
			if stamina > 0.0 and is_on_floor():
				_take_queued()
				_start_attack("heavy")
			elif stamina > 0.0 and not is_on_floor() and Game.has_skill("plunge"):
				# 技：落下斬り
				_take_queued()
				_landed_t = -1.0
				_start_attack("plunge")
				Game.voice("heavy")
		"heal":
			_take_queued()
			if is_on_floor() and Game.flasks > 0 and hp < Game.max_hp():
				_healed = false
				_enter(State.HEAL)
				_play("heal")
				# 回復の光（見た目だけ。scripts/player/heal_glow.gd）
				_heal_fx = HealGlow.new()
				add_child(_heal_fx)
			elif Game.flasks <= 0:
				Game.sfx("ui", -6.0)


func _start_roll() -> void:
	_use_stamina(roll_cost)
	var dir := _move_input()
	if dir != 0.0:
		_set_facing(1 if dir > 0.0 else -1)
	sprite.self_modulate = Color.WHITE
	_dodged = false
	_enter(State.ROLL)
	_play("roll")
	Game.sfx("roll", -4.0)
	Game.voice("dodge")


func _state_roll(_delta: float) -> void:
	# 転がりはじめ〜中ほどは無敵（敵の攻撃をすり抜けられる）
	var k := _t / roll_time
	velocity.x = facing * roll_speed * (1.0 if k < 0.7 else 0.55)
	if _t >= roll_time:
		_enter(State.FREE)


## 敵の体は すり抜けられない（転がりと空中ダッシュだけは抜けられる）。
## 重なったら 横へそっと押し出し、敵の方へは進めなくする。かたい壁にはしないので、はさまって動けなくなることは無い。
## 体そのものが危ない敵（enemy.gd の touch_damage が 0 より大きい間）に触れると、ダメージを受ける。
const BODY_PUSH := 160.0        # 押し出す速さの上限
const BODY_PAD := 7.0           # 体の当たりより、これだけ手前で止まる（見た目の体は 当たりより大きいので）
const BODY_FRONT := 5.0         # 敵の正面にいるときは、さらに これだけ手前
const TOUCH_WAIT := 0.5         # 危ない体に触れたとき、同じ敵から 次に当たるまでの間（秒）
var _body_clock := 0.0
var _touch_at := {}             # 敵の番号 → 最後に体で当たった時刻
func _body_block() -> void:
	if state == State.DEAD or state == State.REST:
		return
	var mine := _body_rect(self)
	if mine.size.x <= 0.0:
		return
	_body_clock += get_physics_process_delta_time()
	if _touch_at.size() > 40:
		_touch_at.clear()
	var through := state == State.ROLL or _dash_t > 0.0
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e.state == Enemy.State.DEAD or absf(e.global_position.x - global_position.x) > 260.0:
			continue
		var body := _body_rect(e)
		if body.size.x <= 0.0 or not body.intersects(mine):
			continue
		if e.touch_damage > 0.0 and _body_clock - float(_touch_at.get(e.get_instance_id(), -9.0)) >= TOUCH_WAIT:
			_touch_at[e.get_instance_id()] = _body_clock      # 同じ敵からは 少し間をあける（盾で受けている間、毎コマ スタミナが減らないように）
			take_hit(e.touch_damage * e.power * (1.4 if e.elite else 1.0), e.global_position.x, 150.0)
		if through or not e.solid_body or e.flying or e.ghost:
			continue
		if e.collision_layer == 0 or not e.visible or (e.visuals != null and not e.visuals.visible):
			continue                       # 土や水にもぐっている・姿を消している間は、体が無い（足もとから出る攻撃が 外れないように）
		var top := maxf(body.position.y, mine.position.y)
		var bottom := minf(body.end.y, mine.end.y)
		if bottom - top < 6.0:
			continue                       # 頭の上をこえている・足の下にいる
		var dx := mine.get_center().x - body.get_center().x
		# 止まる距離：体の はばの半分ずつ＋少し。ただし、敵のいちばん短い攻撃が とどく距離よりは近くまで寄れる
		var stop := (mine.size.x + body.size.x) * 0.5 + BODY_PAD
		if dx * e.facing > 0.0:
			stop += BODY_FRONT             # 敵の正面は、頭や武器のぶんだけ 手前で止まる
		stop = minf(stop, maxf(12.0, e._shortest_range() - 5.0))
		var depth := stop - absf(dx)
		if depth <= 0.0:
			continue
		var dir := signf(dx) if absf(dx) > 0.5 else float(-facing)
		if velocity.x * dir < 0.0:
			velocity.x = 0.0               # 敵の方へは進めない
		if e.velocity.x * dir > 30.0:
			continue                       # 敵のほうが こちらへ走りこんで来ている（はさみうち・とびこみ）ときは、押し出さない。主人公が敵に運ばれないように
		velocity.x = maxf(velocity.x * dir, minf(depth * 14.0, BODY_PUSH)) * dir


## 体の当たりの四角（世界の位置）。形が無ければ 大きさ0
func _body_rect(who: Node2D) -> Rect2:
	var shape: CollisionShape2D = null
	if who.has_meta("_body_shape"):
		shape = who.get_meta("_body_shape") as CollisionShape2D
	else:
		for c in who.get_children():
			if c is CollisionShape2D:
				shape = c
				break
		who.set_meta("_body_shape", shape)
	if shape == null or shape.shape == null or shape.disabled:
		return Rect2()
	var r := shape.shape.get_rect()
	var sc := shape.global_scale.abs()
	return Rect2(shape.global_position + r.position * sc, r.size * sc)


func is_roll_invincible() -> bool:
	return state == State.ROLL and _t > 0.03 and _t < roll_time * 0.75


func _start_attack(attack_name: String) -> void:
	var a: Dictionary = ATTACKS[attack_name]
	_empowered = _counter_t > 0.0 and float(a["power"]) > 0.0      # 見切りのあとの一撃
	_use_stamina(a["stamina"] * Game.difficulty_mult("tire"))
	var dir := _move_input()
	if dir != 0.0:
		_set_facing(1 if dir > 0.0 else -1)
	_attack = attack_name
	_hit_done.clear()
	hitbox.scale = Vector2((1.0 if attack_name == "torch" else Game.reach()) * float(a.get("reach", 1.0)), float(a.get("high", 1.0)))
	_enter(State.ATTACK)
	# サブ武器ごとの構えと、手に持つ道具の絵（subs.gd）。魔法は attack2 のまま
	var anim: String = Subs.begin(self, _cast_kind) if attack_name == "use" else ({"cast": "attack2", "flame": "heavy"}.get(attack_name, attack_name))
	# 大剣は、体ごと大きくふる動き（名前の後ろに _g。tools/art3d/anims.py）
	if not attack_name in ["use", "torch"] and Game.weapon_kind() == "greatsword" and sprite.sprite_frames.has_animation(anim + "_g"):
		anim += "_g"
	sprite.play(anim)
	sprite.frame = 0


## 魔法を出す動き。「炎の剣」だけは、強攻撃と同じ構えから 剣をふりぬく
func _start_spell() -> void:
	_cast_done = false
	_cast_kind = "spell"
	if Game.current_spell() == "flame_sword":
		_start_attack("flame")
		Spells.flame_ready(self, _cast_stage)
	else:
		_start_attack("use")


func _state_attack(delta: float) -> void:
	var a: Dictionary = ATTACKS[_attack]
	if _attack == "plunge":
		_state_plunge(delta, a)
		return
	if _attack == "use" and _cast_kind == "sub" and Subs.bow_hold(self, delta):      # 弓を引いたまま ためている。左右で向きを変えられ、回避で やめられる
		var way := _move_input()
		if way != 0.0:
			_set_facing(1 if way > 0.0 else -1)
		if is_on_floor():
			velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
		if _queued == "roll" and is_on_floor() and stamina > 0.0:
			_take_queued()
			sprite.speed_scale = 1.0
			_start_roll()
		return
	if (_attack == "use" and not _cast_done and _t >= Subs.shot_time()) or (_attack == "flame" and not _cast_done and _t >= 0.27):
		_cast_done = true
		if _cast_kind == "sub":
			tools.fire_sub()
		else:
			tools.fire_spell(_cast_stage)
			Game.voice("heavy" if _attack == "flame" else "cast")
	if _attack == "use":
		a = a.duplicate()
		a["time"] = Subs.use_time()          # 弓は、つがえて引くぶん長い
	# ---- 武器の個性（weapon_traits.gd）：武器ごとの ふりの速さ
	var pace := 1.0 if _attack == "torch" else WeaponTraits.speed(_attack)
	_t += delta * (pace - 1.0)
	delta *= pace
	# ----
	var active: bool = _t >= a["hit_from"] and _t <= a["hit_to"]
	if is_on_floor():
		var target_speed: float = facing * a["push"] if active else 0.0
		velocity.x = move_toward(velocity.x, target_speed, 1400.0 * delta)
	if _t >= a["hit_from"] and _t - delta < a["hit_from"]:
		Game.sfx(a["sfx"] if _attack == "torch" else WeaponTraits.on_swing(self, _attack, a["sfx"]), -4.0)     # 武器の個性（weapon_traits.gd）
		Game.voice("heavy" if _attack == "heavy" else "attack")
	if active:
		_check_hits(a)
	ShotCut.check(self, a, _t)      # 飛んでくる矢や頭蓋骨を 剣で壊す（shot_cut.gd）

	# 攻撃のおわり際に次の入力があれば、続けて出す（コンボ）
	if _t >= a["time"] * 0.62 and _queued != "":
		if _queued == "attack" and a["next"] != "" and stamina > 0.0:
			_take_queued()
			_start_attack(a["next"])
			return
		if _queued == "roll" and is_on_floor() and stamina > 0.0:
			_take_queued()
			_start_roll()
			return
	if _t >= a["time"]:
		_end_attack()


## 技：落下斬り。まっすぐ落ちて、着地するまで当たり判定が出つづける
func _state_plunge(delta: float, a: Dictionary) -> void:
	if _landed_t < 0.0:
		velocity = Vector2(0.0, plunge_speed)
		_check_hits(a)
		ShotCut.check(self, a, _t)
		if is_on_floor():
			_landed_t = 0.0
			_hit_done.clear()
			_check_hits(a)
			Game.sfx("slam", -8.0)
			WeaponTraits.on_swing(self, _attack, "")     # 武器の個性（weapon_traits.gd）
			shake(4.0)
	else:
		_landed_t += delta
		velocity.x = 0.0
		if _landed_t < 0.1:
			_check_hits(a)
		if _landed_t >= 0.28:
			_end_attack()


func _end_attack() -> void:
	sprite.self_modulate = Color.WHITE
	_combo_next = str(ATTACKS.get(_attack, {}).get("next", ""))
	_combo_t = COMBO_GRACE if _combo_next != "" else 0.0
	var back := String(sprite.animation) + "_r"
	_enter(State.FREE)
	# 立ち姿へ、なめらかに戻る（動き出したら すぐやめる。_state_free）
	if is_on_floor() and sprite.sprite_frames.has_animation(back):
		_recover = back
		sprite.play(back)


func _check_hits(a: Dictionary) -> void:
	for body in hitbox.get_overlapping_bodies():
		if body in _hit_done or not body.has_method("take_hit"):
			continue
		_hit_done.append(body)
		var dmg: float = base_damage * a["power"] * Game.damage_mult()
		var element := Elements.weapon()      # 属性（scripts/core/elements.gd）：剣の属性
		var poise: float = a["poise"]
		if _empowered:                 # 見切りの反撃・盾返し：強く、必ずひるませる
			dmg *= _counter_power
			poise = maxf(poise * 2.0, 3.0)
		Elements.now = element
		var struck := TorchHand.strike(self, body, dmg, poise) if _attack == "torch" else WeaponTraits.strike(self, body, dmg, poise, _attack)     # 武器の個性（weapon_traits.gd）
		Elements.now = ""
		if struck:
			if _attack != "torch":
				Game.sfx(WeaponTraits.hit_sound(), -2.0)
			# 手ごたえ：重い攻撃ほど長く止まり、大きくゆれる。とどめと反撃は、さらに強く
			var stop: float = HIT_STOP.get(_attack, 0.06)
			var power := 4.0 if _attack in ["heavy", "plunge"] else (3.0 if _attack == "attack3" else 2.0)
			if body is Enemy and (body as Enemy).hp <= 0.0:      # とどめ：長く止まり、大きくゆれる
				stop += 0.10
				power += 3.0
			if _empowered:
				stop += 0.06
				power += 2.0
				if _counter_t > 0.0:
					_counter_t = 0.0
					Game.sfx("clang", -4.0, 0.0)
					pop_text(_counter_text, Color(1.0, 0.85, 0.4))
			Game.hitstop(stop)
			shake(power)


func _state_guard(delta: float) -> void:
	var dir := _move_input()
	velocity.x = move_toward(velocity.x, dir * guard_walk_speed, 700.0 * delta)
	# 盾を構えたまま歩く。後ろへ下がるときは、同じ絵を逆向きに回す
	if absf(velocity.x) > 4.0 and not is_on_wall():
		_play_or("guard_walk", "guard")
		sprite.speed_scale = (1.0 if velocity.x * facing > 0.0 else -1.0) * clampf(absf(velocity.x) / guard_walk_speed, 0.5, 1.2)
	else:
		_play("guard")
		sprite.speed_scale = 1.0
	if not Input.is_action_pressed("guard") or not is_on_floor():
		_enter(State.FREE)
		return
	_use_stamina(GUARD_DRAIN * Game.difficulty_mult("tire") * delta)
	if stamina <= 0.0:
		_guard_break()
		return
	if _queued == "roll" and stamina > 0.0:
		_take_queued()
		_start_roll()
	elif _queued == "attack" and stamina > 0.0:
		_take_queued()
		_start_attack("attack1")


## 体力が切れて、バリアが割れる。少しの間は出せない
func _guard_break() -> void:
	guard_fx.shatter()
	_guard_lock = GUARD_BROKEN
	_guard_held = true
	Game.sfx("clang", -1.0, 0.0)
	Game.sfx("loot_gem", 0.0)
	shake(4.0)
	no_stamina()
	_enter(State.FREE)


## 体力（スタミナ）が足りない合図：頭の上の言葉と、左上のゲージの赤いまたたき
func no_stamina() -> void:
	if short_t <= 0.3:
		pop_text("体力が足りない！", Color(1.0, 0.45, 0.32))
	short_t = 0.9


func _update_guard_fx(delta: float) -> void:
	_guard_lock = maxf(0.0, _guard_lock - delta)
	short_t = maxf(0.0, short_t - delta)
	if not Input.is_action_pressed("guard"):
		_guard_held = false
		_guard_rang = false
	guard_fx.ratio = stamina / Game.max_stamina()
	guard_fx.show_up(state == State.GUARD)


func _state_heal(delta: float) -> void:
	velocity.x = move_toward(velocity.x, _move_input() * 22.0, 600.0 * delta)
	if not _healed and _t >= heal_time * 0.6:
		_healed = true
		Game.flasks -= 1
		var before := hp
		hp = minf(Game.max_hp(), hp + Game.max_hp() * heal_ratio)
		hp_changed.emit()
		Game.sfx("heal", -4.0, 0.0)
		_flash_color(Color(1.0, 0.8, 0.4), 0.6)
		# 光の輪・光の柱・光のつぶ、体の光、回復した数字
		if is_instance_valid(_heal_fx):
			_heal_fx.burst()
		pop_text("＋%d" % int(round(hp - before)), Color(0.62, 1.0, 0.6))
	if _t >= heal_time:
		_enter(State.FREE)


func _state_hurt(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
	if _t >= 0.32:
		_enter(State.FREE)


# ---------- ダメージ ----------
## 敵の攻撃が当たったときに呼ばれる。当たったら true、かわしたら false を返す
func take_hit(damage: float, from_x: float, knockback := 140.0, unblockable := false) -> bool:
	if state == State.DEAD or state == State.REST or _invincible > 0.0 or (state == State.LEDGE and _ledge_climb):
		return false
	if is_roll_invincible():
		_just_dodge()
		return false
	damage *= Game.enemy_damage() * Game.difficulty_mult("hurt")    # 敵の攻撃の重さ（ステージやボスごとの倍率。resources/power.json）
	if tools.absorb_hit():       # 魔法のバリア
		_invincible = 0.5
		return true
	_hook_t = 0.0
	var push_dir := 1.0 if global_position.x >= from_x else -1.0

	# 盾で受ける：正面からの攻撃だけ防げる。スタミナが足りないと崩される
	if state == State.GUARD and not unblockable and push_dir != float(facing):
		# ぴったり防御：構えた直後に受けると、スタミナを使わず、敵がよろける（技「受け流し」で時間がのびる）
		if _t <= JUST_GUARD + (PARRY_SKILL_TIME if Game.has_skill("parry") else 0.0) + Game.equip("parry"):
			Game.sfx("clang", 2.0, 0.0)
			Game.hitstop(0.12)
			shake(3.0)
			_flash_color(Color(1.0, 1.0, 0.7), 0.8)
			_invincible = 0.35
			pop_text("ぴったり！", Color(1.0, 1.0, 0.7))
			guard_fx.hit()
			_guard_reward(damage, JUST_COUNTER_POWER)
			for e in get_tree().get_nodes_in_group("enemies"):
				if e is Enemy and absf(e.global_position.x - global_position.x) < 80.0 and absf(e.global_position.y - global_position.y) < 60.0 and (e.global_position.x - global_position.x) * facing > 0.0:
					e.parried()
			return true
		var cost := damage * GUARD_COST * Game.guard_cost_mult()
		if stamina >= cost:
			_use_stamina(cost)
			guard_fx.hit()
			velocity.x = push_dir * knockback * 0.5
			Game.sfx("clang", -3.0)
			shake(2.0)
			_guard_reward(damage, GUARD_COUNTER_POWER)
			return true
		_use_stamina(stamina)
		_guard_break()
		damage *= 0.5
		Game.sfx("clang", -3.0)

	damage *= Game.damage_taken_mult()   # 防具と防御力
	hp = maxf(0.0, hp - damage)
	hp_changed.emit()
	Game.sfx("hurt", -2.0)
	Game.voice("hurt")
	shake(5.0)
	Game.hitstop(0.08)
	_flash_color(Color(1.0, 0.3, 0.3), 0.9)
	velocity = Vector2(push_dir * knockback, -90.0)
	sprite.self_modulate = Color.WHITE
	_dash_t = 0.0
	if hp <= 0.0:
		_die()
	else:
		_invincible = hurt_invincible_time
		_enter(State.HURT)
		sprite.play("hurt")
	return true


## フックショットが かべに刺さった。そこへ一気に飛ぶ
func start_hook(point: Vector2) -> void:
	_hook_to = point
	_hook_t = 0.6
	velocity = Vector2.ZERO


## 穴に落ちたときなど、すぐにやられる
func kill() -> void:
	if state == State.DEAD:
		return
	hp = 0.0
	hp_changed.emit()
	_die()


func _die() -> void:
	_enter(State.DEAD)
	sprite.play("death")
	Game.sfx("death", -2.0, 0.0)
	Game.voice("death")
	set_collision_mask_value(4, false)
	died.emit()


## ステージを移る演出（scripts/ui/stage_move.gd）が使う：操作を止めて、to_x まで歩かせる。その間は攻撃が当たらない
func cut_walk(to_x: float) -> void:
	controllable = false
	_cut = true
	_cut_x = to_x
	_invincible = maxf(_invincible, 60.0)
	_queued = ""
	if state != State.FREE and state != State.DEAD and state != State.REST:
		sprite.self_modulate = Color.WHITE
		_enter(State.FREE)


func cut_end() -> void:
	_cut = false
	controllable = true
	_invincible = 0.0


## かがり火に座る
func start_rest() -> void:
	_enter(State.REST)
	velocity = Vector2.ZERO
	sprite.play("rest")


func stop_rest() -> void:
	if state == State.REST:
		_enter(State.FREE)


## 盾で守れたときの ごほうび：次の一撃が強くなる「盾返し」と、盾の効果（装備のキー guard_mp・guard_hp・thorns）
func _guard_reward(_damage: float, power: float) -> void:
	_counter_t = GUARD_COUNTER_TIME
	_counter_power = power
	_counter_text = "盾返し！"
	if not _guard_tip:             # 遊び始めて最初の1回だけ、左下に教える
		_guard_tip = true
		Game.loot.emit("守った！ すぐ攻撃すると強い「盾返し」")
	var mp_back := Game.equip("guard_mp")
	if mp_back > 0.0:
		Game.mp = minf(Game.max_mp(), Game.mp + mp_back)
	var hp_back := Game.equip("guard_hp")
	if hp_back > 0.0 and hp > 0.0:
		hp = minf(Game.max_hp(), hp + hp_back)
		hp_changed.emit()
	var thorns := Game.equip("thorns")
	if thorns > 0.0:
		# とげの盾：正面のいちばん近い敵に、自分の攻撃力の何割かを返す
		var best: Enemy = null
		for e in get_tree().get_nodes_in_group("enemies"):
			if e is Enemy and (e.global_position.x - global_position.x) * facing > 0.0 and absf(e.global_position.x - global_position.x) < 90.0 and absf(e.global_position.y - global_position.y) < 60.0:
				if best == null or absf(e.global_position.x - global_position.x) < absf(best.global_position.x - global_position.x):
					best = e
		if best != null:
			best.take_hit(base_damage * Game.damage_mult() * thorns, global_position.x, 0.0, 0.0)


## 見切り：回避の無敵時間で敵の攻撃をすり抜けた
func _just_dodge() -> void:
	if _dodged:
		return
	_dodged = true
	_counter_t = COUNTER_TIME
	_counter_power = COUNTER_POWER
	_counter_text = "反撃！"
	stamina = minf(Game.max_stamina(), stamina + DODGE_REFUND)
	stamina_changed.emit()
	_regen_wait = 0.0
	Game.sfx("skill", -7.0, 0.0)
	Game.hitstop(0.1)
	_flash_color(Color(0.75, 0.9, 1.0), 1.0)
	pop_text("見切り！", Color(0.75, 0.92, 1.0))


## 頭の上に、短い文字を出す（上へのぼって消える）
func pop_text(text: String, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08))
	l.add_theme_constant_override("outline_size", 4)
	l.z_index = 50
	l.size = Vector2(96, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	get_parent().add_child(l)
	l.global_position = global_position + Vector2(-48, -62)
	var tw := l.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(l, "position:y", l.position.y - 16.0, 0.7)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.35)
	tw.tween_callback(l.queue_free)


# ---------- 小さな道具 ----------
func _enter(new_state: State) -> void:
	state = new_state
	_t = 0.0
	_turn_t = 0.0
	_recover = ""
	if new_state != State.FREE:
		_combo_t = 0.0
	sprite.speed_scale = WeaponTraits.speed(_attack) * float(ATTACKS.get(_attack, {}).get("anim", 1.0)) if new_state == State.ATTACK else 1.0     # 武器の個性（weapon_traits.gd）


func _play(anim: String) -> void:
	if sprite.animation != anim:
		sprite.play(anim)


## その絵があれば出す。無ければ other（古い絵のままでも動くように）
func _play_or(anim: String, other: String) -> void:
	_play(anim if sprite.sprite_frames.has_animation(anim) else other)


func _set_facing(dir: int) -> void:
	var turned := dir != facing
	facing = dir
	visuals.scale.x = dir
	if not turned:
		return
	_use_sheet()
	# 地面で 自由に動ける時は、体を回す絵をはさむ（一瞬で うら返らないように）
	if state == State.FREE and is_on_floor() and _dash_t <= 0.0 and (tools == null or not tools.charging) and sprite.sprite_frames.has_animation("turn"):
		_turn_t = TURN_TIME
		_recover = ""
		sprite.play("turn")
		sprite.frame = 0


## 向きに合った絵（右向き用・左向き用）を付ける。左向き用は 体の左側から写してあるので、左を向いても剣は右手・盾は左手のまま
func _use_sheet(force := false) -> void:
	var left := facing < 0
	var torch := tools != null and tools.torch_lit
	if not torch and _sheet_torch and (state == State.DEAD or String(sprite.animation).begins_with("torch")):
		torch = true       # 倒れた時と、ふっている途中に火が消えた時は、松明を持ったまま
	if left == _sheet_left and torch == _sheet_torch and not force:
		return
	_sheet_left = left
	_sheet_torch = torch
	var tex := Game.hero_texture(Game.equipped, left, torch)
	var frames := sprite.sprite_frames
	for anim in frames.get_animation_names():
		for i in frames.get_frame_count(anim):
			var at := frames.get_frame_texture(anim, i) as AtlasTexture
			if at != null:
				at.atlas = tex


func _use_stamina(amount: float) -> void:
	stamina = maxf(0.0, stamina - amount)
	_regen_wait = stamina_regen_delay * (1.6 if stamina == 0.0 else 1.0)
	stamina_changed.emit()


func shake(power: float) -> void:
	if camera and camera.has_method("shake"):
		camera.shake(power)


func _flash_color(color: Color, amount: float) -> void:
	var m := sprite.material as ShaderMaterial
	if m:
		m.set_shader_parameter("flash_color", color)
	_flash = amount


func _update_flash(delta: float) -> void:
	var m := sprite.material as ShaderMaterial
	if m == null:
		return
	m.set_shader_parameter("bend", Subs.bow_bend(self))      # 弓のねらい：上半身を かたむける
	_flash = maxf(0.0, _flash - delta * 4.0)
	m.set_shader_parameter("flash", _flash)
	# 無敵時間中は点滅させる
	sprite.modulate.a = 0.55 if _invincible > 0.0 and not _cut and fmod(_invincible, 0.12) < 0.06 else 1.0



## 装備の形（絵の重ね）と色を、主人公の絵につける
func _apply_equipment_look() -> void:
	hitbox.scale = Vector2(Game.reach(), 1.0)      # 長い剣ほど、攻撃が遠くまで届く
	Game.apply_look(sprite.material as ShaderMaterial)
	Game.hero_texture(Game.equipped, facing > 0, _sheet_torch)      # 反対向きの絵も先に作っておく（はじめて ふり向いた時に 止まらないように）
	_use_sheet(true)


# ---------- 水・息 ----------
## 深い水の中にいるか（deep_water.gd の水に体が入っている）
func is_swimming() -> bool:
	return not swim_areas.is_empty()


## 頭まで水にもぐっているか
func is_underwater() -> bool:
	for a in swim_areas:
		if is_instance_valid(a) and global_position.y - 22.0 > a.global_position.y:
			return true
	return false


func _update_water(delta: float) -> void:
	var limit := BREATH_MAX + Game.equip("breath")
	if is_underwater() and not Game.has_skill("mermaid_breath") and state != State.DEAD:
		breath = maxf(0.0, breath - delta)
		if breath <= 0.0:
			# 息が切れた：少しずつダメージ
			_drown_t -= delta
			if _drown_t <= 0.0:
				_drown_t = 0.8
				hp = maxf(0.0, hp - Game.max_hp() * 0.08)
				hp_changed.emit()
				Game.sfx("hurt", -6.0)
				_flash_color(Color(0.5, 0.7, 1.0), 0.8)
				if hp <= 0.0:
					_die()
	else:
		breath = minf(limit, breath + delta * 6.0)
	_breath_bar.visible = breath < limit - 0.05
	_breath_bar.queue_redraw()
	# 技：大樹の加護。HPが少しずつ回復する
	if Game.has_skill("tree_blessing") and state != State.DEAD and hp < Game.max_hp():
		_regen_hp_t += delta
		if _regen_hp_t >= 0.5:
			_regen_hp_t = 0.0
			hp = minf(Game.max_hp(), hp + Game.max_hp() * 0.006)
			hp_changed.emit()


func _draw_breath() -> void:
	var limit := BREATH_MAX + Game.equip("breath")
	_breath_bar.draw_rect(Rect2(-11, -44, 22, 4), Color(0.05, 0.05, 0.1, 0.8))
	_breath_bar.draw_rect(Rect2(-10, -43, 20.0 * clampf(breath / limit, 0.0, 1.0), 2), Color(0.5, 0.85, 1.0) if breath > 2.5 else Color(1.0, 0.4, 0.4))


## 体のすぐ横に かべがあるか。右なら 1、左なら -1、無ければ 0
# ---------- 崖の端につかまる・よじ登る（ledge.gd） ----------
var _ledge := Vector2.ZERO      # つかまっている崖の角
var _ledge_from := Vector2.ZERO # つかまった瞬間の場所（ここから なめらかに寄せる）
var _ledge_board: Node2D = null # つかまっている板（動く床など）。崖なら null
var _ledge_at := Vector2.ZERO   # その板から見た 角の場所
var _ledge_hold := false        # ふり向いて つかまった：キーを一度はなすまで 登らない
var _off_dir := 1               # 最後に地面にいた時の 向き
var _off_y := 0.0               # その高さ
var _ledge_climb := false       # 登っている最中か
var _ledge_wait := 0.0          # はなしてから、次につかまれるまでの秒


func _try_ledge(dir: float) -> bool:
	if is_on_floor() or is_swimming() or _ledge_wait > 0.0 or velocity.y < -40.0 or tools.charging \
			or not sprite.sprite_frames.has_animation("climb"):
		return false
	# 地面を離れてから ふり向いた（落ちながら 崖のほうを向いた）：手をのばして つかまる。押しているのが一瞬でも よい
	var back := facing != _off_dir and velocity.y > -10.0
	if dir == 0.0 and not back:
		return false
	# 歩いて降りただけなら つかまらない（ジャンプした時・↑ を押している時・ふり向いた時・大きく落ちている時だけ）
	if not back and not _jumped and not Input.is_action_pressed("jump") and global_position.y - _off_y < 60.0:
		return false
	var corner := Ledge.find(self, facing, back)
	_ledge_board = null
	if corner == Vector2.INF:      # 崖が無ければ、板の端
		var b := Ledge.find_board(self, facing, back)
		if b.is_empty() or Input.is_action_pressed("ui_down"):
			return false
		corner = b["corner"]
		_ledge_board = b["body"]
		_ledge_at = _ledge_board.to_local(corner)
	_ledge_from = global_position
	_ledge_hold = back          # ふり向いて つかまった時は、まず ぶら下がる（向きのキーを押し直すか ↑ で登る）
	_ledge = corner
	_ledge_climb = false
	_enter(State.LEDGE)
	_take_queued()
	velocity = Vector2.ZERO
	_play("hang")
	_armor_sound("armor_move", 3, -2.0)
	return true


func _state_ledge(_delta: float) -> void:
	velocity = Vector2.ZERO
	_air_jump = true
	_air_dash = true
	if _ledge_board != null:                 # 動く床なら いっしょに動く。こわれたら 落ちる
		if is_instance_valid(_ledge_board):
			var now_at := _ledge_board.to_global(_ledge_at)
			_ledge_from += now_at - _ledge
			_ledge = now_at
		if not is_instance_valid(_ledge_board) or not Ledge.still_there(self, _ledge, facing):
			_ledge_wait = 0.35
			_enter(State.FREE)
			return
	if _ledge_climb:
		global_position = _ledge + Ledge.at(_t, facing)
		sprite.frame = mini(int(_t / Ledge.CLIMB_T * 12.0), 11)
		if _t >= Ledge.CLIMB_T:
			global_position = _ledge + Ledge.at(Ledge.CLIMB_T, facing) + Vector2(0, -0.5)
			_was_on_floor = true                 # 着地の音は鳴らさない
			_coyote = 0.1
			velocity.y = 30.0
			_enter(State.FREE)
			_play("idle")
		return
	global_position = _ledge_from.lerp(_ledge + Ledge.at(0.0, facing), 1.0 - pow(1.0 - minf(_t / 0.10, 1.0), 2.0))
	var dir := _move_input()
	if dir == 0.0:
		_ledge_hold = false
	if controllable and (Input.is_action_pressed("ui_down") or dir * facing < 0.0):
		_ledge_wait = 0.35
		_enter(State.FREE)
		return
	if _t >= Ledge.HANG_MIN and controllable and ((dir * facing > 0.0 and not _ledge_hold) or _queued == "jump" or Input.is_action_pressed("ui_up")):
		_take_queued()
		_ledge_climb = true
		_t = 0.0
		sprite.play("climb")
		sprite.pause()
		_armor_sound("armor_move", 3, 0.0)
		Game.voice("jump")


func _wall_side() -> int:
	if test_move(global_transform, Vector2(3, 0)):
		return 1
	if test_move(global_transform, Vector2(-3, 0)):
		return -1
	return 0


## 鎧の足音：走る絵の「足が地面についたコマ」で鳴らす（音は音楽担当の step_armor・step_dash）
func _footstep(dash: bool) -> void:
	var marks: Array = STEP_FRAMES.get(String(sprite.animation), [])
	var f := sprite.frame
	if f == _step_frame:
		return
	_step_frame = f
	if not marks.has(f) or is_swimming():
		return
	if _step_skip:
		_step_skip = false
		return
	if dash:
		_armor_sound("step_dash", 4, -2.0)
	else:
		_armor_sound("step_armor", 6, -3.0)


## 番号つきの音を、同じ番号を続けずに鳴らす（鎧がこすれる音 armor_move も これで）
func _armor_sound(base: String, count: int, volume: float) -> void:
	var k := randi_range(1, count)
	if k == int(_armor_last.get(base, 0)):
		k = k % count + 1
	_armor_last[base] = k
	Game.sfx("%s%d" % [base, k], volume, 0.05)
