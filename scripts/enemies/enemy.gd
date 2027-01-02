class_name Enemy
extends CharacterBody2D
## 敵の基本の動き。兵士・弓兵・重騎士・コウモリはこのスクリプトを使い、
## インスペクターの数字と「攻撃」の一覧だけを変えている。
## ボスは boss.gd でこのスクリプトを引きついで、動きを上書きしている。

signal died(enemy: Enemy)
signal hp_changed

enum State { IDLE, CHASE, ATTACK, RECOVER, HURT, DEAD, SPECIAL }

const SMALL := preload("res://assets/fonts/small.fnt")     # 敵の名前の小さな字（tools/art/small_font.py）
@export_group("能力")
@export var display_name := "亡者の兵"
@export var max_hp := 60.0
@export var souls := 40                 ## 倒したときにもらえる経験値
@export var move_speed := 45.0
@export var poise_max := 1.0            ## この値ぶん攻撃を受けるとひるむ（大きいほどひるみにくい）
@export var hurt_time := 0.35
@export var steady_time := 1.2          ## ひるんだあと、この秒数は弱い攻撃では ひるまない（連打で止め続けられないように）。強攻撃なら ひるむ

@export_group("感知")
const SNEAK_BACK := 0.18                 ## しのび足の主人公に 気づく距離の倍率：背中を向けている時
const SNEAK_FRONT := 0.38                ## こちらを向いている時（150ドット → 57ドット。ユーザー 2027-01-02「正面からもある程度近づかないと察知されない」）
@export var sight_range := 150.0        ## プレイヤーに気づく距離（横）
@export var sight_height := 56.0        ## プレイヤーに気づく距離（縦）
@export var leash := 280.0              ## 持ち場からこれ以上は追いかけない
@export var attack_cooldown := 0.9      ## 攻撃のあとの休み時間
@export var tell_time := 0.26           ## 攻撃が当たる何秒前から、体を光らせて知らせるか（黄＝防御できる、赤＝防御できない）

@export_group("攻撃")
@export var attacks: Array[AttackData] = []
@export var keep_distance := 0.0        ## 0より大きいと、この距離を保とうとする（弓兵用）
@export var projectile: PackedScene     ## 飛び道具のシーン（弓兵用）
@export var shot_offset := Vector2(10, -20)   ## 飛び道具が出る位置（右向きのとき）

@export_group("飛行")
@export var flying := false             ## 空を飛ぶ敵なら true（コウモリ用）
@export var ghost := false              ## 壁をすり抜ける（亡霊用）。flying といっしょに使う

@export_group("特別な力")
@export var revives := 0                ## 倒れても、この回数だけ起き上がる（骸骨用）。倒れている間に攻撃すると砕ける
@export var revive_time := 3.2          ## 起き上がるまでの秒数
@export var front_guard := 0.0          ## 正面からの攻撃をこの割合だけ防ぐ（盾持ち用。0.8で8割カット）。強い攻撃や背後からは防げない
@export var tint := Color.WHITE         ## 体の色あい
@export var combo_chance := 0.0         ## 攻撃のあと、休まずにもう一撃くり出す確率（0〜1）
@export var bar_height := 0.0           ## HPバーを出す高さ（0なら体の大きさから自動）。体より絵が大きい敵（竜など）で使う
@export var drop := ""   ## （いまは使っていない。落とす素材は scripts/core/game.gd の DROPS で決まる）                  ## 倒すと落とす素材（Game.MATERIALS のキー。空なら落とさない）
@export var drop_chance := 0.6          ## 素材を落とす確率（強敵とボスは必ず落とす）
@export var power := 1.0                ## 攻撃のダメージの倍率（ワールドが進むほど大きくする）
@export var counter := 0.0              ## 正面から斬られたとき、この確率（0〜1）で受け流して すぐ反撃する。強攻撃・背後・魔法には反撃できない
@export var magic_only := false         ## true なら、魔法（F）でしか傷つかない
@export var leap := 0.0                 ## 0より大きいと、攻撃のとき この強さでとびかかる（カエル・さめ・へび）
@export var dodge := 0.0                ## 主人公が剣をふったとき、この確率（0〜1）で うしろへとびのく
@export var death_cloud := Color(0, 0, 0, 0)   ## 色を入れると、倒れたときに その色の雲（毒・胞子・電気）を残す
@export var aura := 0.0                 ## 0より大きいと、近づいた相手に 体のまわりで はじける攻撃をする（くらげ・鬼火）。数字はダメージ
@export var spike_attack := false       ## true なら、遠くからの攻撃が「足もとから とげを出す」になる（古木・ゴーレム）
@export var look := 1.0                 ## 見た目の大きさ（tools/enemy_look.json の数字が入る）。絵は もう この大きさで描いてある。当たる場所や間合いも いっしょに変わる
@export var dens := 1.0                 ## 絵の細かさ（sprite_meta.json の dens が入る）。2 なら、2倍細かく描いた絵を 半分の大きさで置く
@export var wits := -1.0                ## かけひきの うまさ（0〜1）。-1 なら、ステージの表 WITS から自動で決まる。0 なら かけひきをしない
@export var elite := false              ## 強敵にする：体が大きく、体力2.6倍・攻撃1.4倍・ひるみにくい・経験値4倍
@export var key_id := ""                ## 書くと、鍵を持つ敵になる。はじめて倒すと Game.collected に この名前が入り、同じ名前の扉が開けられる（key_keeper.gd）

## ステージごとの、敵の かけひきの うまさ。大きいほど、下の「かけひき」をよく使う
const WITS := {
	"stage1_forest": 0.25, "stage2_castle": 0.35, "stage3_dungeon": 0.42, "stage4_cathedral": 0.5, "stage5_forge": 0.55, "stage6_tomb": 0.6,
	"w2_1_beach": 0.6, "w2_2_coral": 0.63, "w2_3_town": 0.66, "w2_4_temple": 0.7, "w2_5_abyss": 0.73, "w2_6_seathrone": 0.76,
	"w3_1_swamp": 0.75, "w3_2_roots": 0.78, "w3_3_canopy": 0.8, "w3_4_hollow": 0.84, "w3_5_mush": 0.88, "w3_6_crown": 0.92,
	"dev_room": 0.6,
}
const JOLT := 3.0           ## 斬られたとき、体がずれるドット
const JOLT_TIME := 0.13     ## もとの場所へ もどるまでの秒数
const TURN_TIME := 0.17     ## ふり向く（体を回す）絵の秒数
## 左向き用の絵がある敵（コマの表の名前 → 左向き用の表）。武器を持つ手が、左を向いても右手のままになる。
## 道を字でそのまま書いておくと、ブラウザ版を作る道具（only_open.py）が見つけて残す
const LEFT := {
	"bone_digger": "res://resources/bone_digger_l_frames.tres",
	"bone_fiend": "res://resources/bone_fiend_l_frames.tres",
	"butcher_orc": "res://resources/butcher_orc_l_frames.tres",
	"bone_archer": "res://resources/bone_archer_l_frames.tres",
	"grave_troll": "res://resources/grave_troll_l_frames.tres",
}
static var _left_cache := {}
static var wits_on := true  ## false にすると、どの敵も かけひきをしない（1つずつ動きをたしかめるテスト用）

## いま主人公をつかんでいる敵（同時に1体だけ。這いずる屍・つかむ手）
static var holder: Enemy = null

var hp := 0.0
var facing := -1
var state := State.IDLE
var home := Vector2.ZERO
var _home_set := false
var player: Player = null
var touch_damage := 0.0      ## 0より大きい間、体に触れた主人公が このダメージを受ける（突進の最中・炎やトゲをまとった体）。危ない間だけ入れて、終わったら 0 に戻す
var solid_body := true       ## false なら、主人公が体をすり抜けられる（小さな虫・地面から出る手 など）。空を飛ぶ敵と亡霊は、もともと すり抜けられる
var gravity := 780.0
var eyes_shut := false         ## true の間、暗い場所（dark_zone.gd）で目が光らない（岩などに化けている時）
var eye_at := Vector2.ZERO     ## 暗い場所で目が光る場所（足もとから）。ZERO なら 当たりの四角の上のはし
var _danger := 0.0          # いまの _body_danger()
var _holding := false       # 主人公をつかんでいるか
var _solid_was := true

var _t := 0.0
var _cooldown := 0.0
var _poise := 0.0
var _attack: AttackData = null
var _hit_done := false
var _shot := false
var _flash := 0.0
var _turn_t := 0.0          # ふり向いている残り時間
var _sheets: Array = []     # [右向き用の表, 左向き用の表]（左がある敵だけ）
var _jolt := 0.0            # 斬られて、体が小さくゆれている残り（1→0）
var _jolt_by := 0.0         # ゆれの大きさ（ドット。＋なら右へ）
var _jolt_now := 0.0        # いま sprite に足している ずれ
var _steady := 0.0          # 残りの「弱い攻撃では ひるまない」時間
var _told := false          # いまの攻撃の合図の音を鳴らしたか
var _bar_time := 0.0
var _bar_lag := 1.0             # HPバーの「へった分」が追いかける位置（0〜1）
var _bar: Node2D
var _planted := 0.0        # 坂で 絵を下げている量
var _swoop_dir := Vector2.ZERO
var _hint_wait := 0.0
var _dodge_seen := false
var _dodge_inv := 0.0
var _aura_t := 1.5
var blessed := 0.0          # 0より大きい間、百手の司祭の いのりに守られている（受けるダメージ7割へらし、ひるまない）
var _down := false          # 倒れて、起き上がりを待っている
var _delay := 0.0            # ふりかぶったまま ためている残り時間（フェイント）
var _delay_at := 0.0
var _fake := false          # いまの ふりかぶりは うそ
static var roam_far := 560.0   # 主人公がこれより遠い敵は、歩き回らない（軽くするため）
var roam := 0.0             # 待っている間に歩き回る広さ（持ち場からのドット）。0 なら立っている
var roam_speed := 0.42      # その時の速さ（move_speed の何倍か）
var roam_rest := Vector2(2.0, 4.5)   # 止まっている秒数（短い・長い）
var roam_acts: Array = []   # とちゅうで見せる しぐさの絵
var _rm := ""               # stand / walk / act
var _rm_t := 0.0
var _rm_x := 0.0
var _was := State.IDLE      # 1コマ前の状態
var _slip := 0.0            # 主人公の うしろへ かけぬけている残り時間
var _slip_dir := 0.0
var _cast_seen := false
var _pelted := 0.0          # 遠くから つづけて当てられた回数（時間でへる）
var _pelt_at := -9.0
var _t_all := 0.0           # 出てきてからの時間
static var _pelt_told := false
var _size := 1.0            # 見た目の大きさ（強敵は大きい）

@onready var visuals: Node2D = $Visuals
@onready var sprite: AnimatedSprite2D = $Visuals/Sprite
@onready var hitbox: Area2D = $Visuals/Hitbox
@onready var hit_shape: CollisionShape2D = $Visuals/Hitbox/Shape
@onready var floor_check: RayCast2D = $Visuals/FloorCheck
@onready var wall_check: RayCast2D = $Visuals/WallCheck


func _ready() -> void:
	add_to_group("enemies")
	floor_snap_length = 6.0                  # 坂を下るとき、地面からはなれない
	# HPバーは、絵より手前に出す
	_bar = Node2D.new()
	_bar.z_index = 5
	add_child(_bar)
	_bar.draw.connect(_draw_bar)
	hp = max_hp
	home = global_position
	_cooldown = randf_range(0.0, 0.4)
	sprite.play("idle")
	sprite.frame = randi() % 3
	_load_left()
	_size = look
	sprite.scale = Vector2.ONE / (look * dens)        # visuals が look 倍になるので、絵は もとの細かさのまま出る
	_set_facing(facing)
	modulate = tint
	if elite:
		max_hp *= 2.6
		hp = max_hp
		souls *= 4
		poise_max += 3.0
		combo_chance = maxf(combo_chance, 0.6)
		attack_cooldown *= 0.75
		sight_range *= 1.3
		display_name = "古強者の" + display_name
		_size = look * 1.3
		modulate = tint * Color(1.25, 0.8, 0.8)
		_set_facing(facing)
	if ghost:
		collision_mask = 0
	if wits < 0.0:
		wits = WITS.get(Game.level_path.get_file().get_basename(), 0.0)
	KeyKeeper.attach(self)
	Game.scale_foe(self)      # ステージやボスごとの強さ（HPと経験値。resources/power.json）


func _physics_process(delta: float) -> void:
	if not _home_set:
		# 出したあとで場所を決める場合（開発パネル・手下）もあるので、最初のコマで持ち場を決める
		_home_set = true
		home = global_position
	_hint_wait -= delta
	_t += delta
	_turn_t = maxf(0.0, _turn_t - delta)
	if _turn_t <= 0.0 and state == State.ATTACK and _attack != null and _act() == "turn":
		_attack_pose(_t)       # ふり向き終わったら、攻撃の絵に追いつく
	_cooldown = maxf(0.0, _cooldown - delta)
	_steady = maxf(0.0, _steady - delta)
	blessed = maxf(0.0, blessed - delta)
	_bar_time = maxf(0.0, _bar_time - delta)
	_bar_lag = maxf(hp / max_hp, move_toward(_bar_lag, hp / max_hp, delta * 0.55))
	_update_flash(delta)
	_update_jolt(delta)
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as Player

	if not flying and not is_on_floor():
		velocity.y = minf(velocity.y + gravity * delta, 520.0)

	_extra_moves(delta)
	_think(delta)
	_was = state
	_ai(delta)
	if state != State.IDLE:
		_roam_end()
	move_and_slide()
	_step_back()
	_update_body()
	_plant_feet(delta)
	_bar.queue_redraw()


## 体そのものの危なさ（touch_damage）と、すり抜けられるか（solid_body）を そろえる。
## どの敵も _body_danger() を書くだけでよい。技が終わる・ひるむ・やられる・姿を消すと、かならず 0 にもどる
func _update_body() -> void:
	var there := state != State.DEAD and state != State.HURT and collision_layer != 0 and visuals.visible
	var danger := _body_danger() if there else 0.0
	if danger != _danger:
		_danger = danger
		touch_damage = danger
	# つかんでいる・のみこんでいる間は、主人公を体の外へ 押し出さない
	if (holder == self) != _holding:
		_holding = not _holding
		if _holding:
			_solid_was = solid_body
			solid_body = false
		else:
			solid_body = _solid_was


## いま体に触れた人が受けるダメージ（0＝触れても平気）。power とエリートの倍率は、主人公の側で掛ける。
## 技の当たりが もう体ぜんぶをおおっている突進には いらない。防御できない技（赤）では、触れたほうが先に当たって防御できてしまわないように気をつける
func _body_danger() -> float:
	return 0.0


## 坂や階段では、体の当たり判定の角が先に地面に当たって 絵がうく。そのぶん絵だけ下げて、足を地面につける
func _plant_feet(delta: float) -> void:
	if flying or self is Boss:
		return
	var want := 0.0
	if is_on_floor():
		var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -4), global_position + Vector2(0, 16), 9))
		if not hit.is_empty() and hit.position.y - global_position.y > 1.5:
			want = hit.position.y - global_position.y
	if want == _planted:
		return
	var before := _planted
	_planted = move_toward(_planted, want, 60.0 * delta)
	sprite.position.y += _planted - before


## 状態ごとの動き。ボスはここを上書きする
func _ai(delta: float) -> void:
	match state:
		State.IDLE: _state_idle(delta)
		State.CHASE: _state_chase(delta)
		State.ATTACK: _state_attack(delta)
		State.RECOVER: _state_recover(delta)
		State.HURT: _state_hurt(delta)
		State.DEAD: _state_dead(delta)
		State.SPECIAL: _state_down(delta)


## 骸骨：倒れている。時間がたつと起き上がる
func _state_down(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
	if not _down:
		return
	# 起き上がる少し前に、ふるえて知らせる
	if _t > revive_time - 0.8:
		visuals.position.x = sin(_t * 60.0) * 1.0
	if _t >= revive_time:
		_down = false
		visuals.position.x = 0.0
		hp = max_hp * 0.6
		hp_changed.emit()
		sprite.play_backwards("death")
		Game.sfx("clang", -10.0)
		_cooldown = 0.7
		_enter(State.RECOVER)


# ---------- 状態 ----------
func _state_idle(delta: float) -> void:
	if flying:
		velocity = velocity.move_toward((home - global_position).limit_length(1.0) * move_speed * 0.6, 200.0 * delta)
		if global_position.distance_to(home) < 4.0:
			velocity = Vector2.ZERO
	elif roam > 0.0 and absf(home.x - global_position.x) < roam + 10.0:
		_roam(delta)
	else:
		# 持ち場から離れていたら歩いて戻る
		_roam_end()
		var dx := home.x - global_position.x
		if absf(dx) > 8.0 and _can_walk(signf(dx)):
			_set_facing(int(signf(dx)))
			velocity.x = signf(dx) * move_speed * 0.6
			_play("walk")
		else:
			velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
			_play("idle")
	if _sees_player():
		EnemyVoice.play(self, "alert")
		_enter(State.CHASE)


# ---------- 待っている間の、自然な動き（ユーザー 2027-01-02「のそのそ歩き回ったり、止まったり」） ----------
## 持ち場のまわり（roam ドット）を のそのそ歩く → 止まる → しぐさ（roam_acts）・ふり向く。止まるのは roam_rest 秒（背中を取るすき）
func _roam(delta: float) -> void:
	_rm_t -= delta
	if _rm == "walk":
		var dir := signf(_rm_x - global_position.x)
		if absf(_rm_x - global_position.x) < 3.0 or _rm_t <= 0.0 or not _can_walk(dir):
			_roam_stand()
			return
		_set_facing(int(dir))
		velocity.x = move_toward(velocity.x, dir * move_speed * roam_speed, 90.0 * delta)
		_play("walk")
		# 足がすべらないように、歩く絵も 同じだけゆっくり回す
		sprite.speed_scale = clampf(absf(velocity.x) / move_speed * 1.15, 0.3, 1.0) if _act() == "walk" else 1.0
		return
	velocity.x = move_toward(velocity.x, 0.0, 200.0 * delta)
	sprite.speed_scale = 1.0
	if _rm != "act" or not sprite.is_playing():
		_play("idle")
	if _rm == "":
		_roam_stand()
		_rm_t *= randf()         # みんなが同じ時に動きださないように
	if _rm_t > 0.0 or (player != null and is_instance_valid(player) and absf(player.global_position.x - global_position.x) > roam_far):
		return                   # 遠くにいる間は 立っているだけ（軽くするため）
	var pick := randf()
	if pick < 0.3 and not roam_acts.is_empty() and _rm != "act":
		var a: String = roam_acts.pick_random()
		_rm = "act"
		_rm_t = randf_range(2.6, 4.2)
		_play(a)
	elif pick < (0.42 if not roam_acts.is_empty() else 0.25):
		_set_facing(-facing)
		_roam_stand()
	else:
		_rm_x = home.x + randf_range(-roam, roam)
		if absf(_rm_x - global_position.x) < 22.0:
			_rm_x = home.x + (-1.0 if global_position.x > home.x else 1.0) * roam * randf_range(0.7, 1.0)
		_rm = "walk"
		_rm_t = 9.0


func _roam_stand() -> void:
	_rm = "stand"
	_rm_t = randf_range(roam_rest.x, roam_rest.y)


## 気づいた・斬られた時は、絵の速さを すぐもどす
func _roam_end() -> void:
	if _rm != "":
		_rm = ""
		sprite.speed_scale = 1.0


func _state_chase(delta: float) -> void:
	if not _player_alive() or _too_far():
		_enter(State.IDLE)
		return
	var to := player.global_position - global_position
	var dist := absf(to.x)
	_set_facing(1 if to.x >= 0.0 else -1)

	if flying:
		_chase_flying(delta, to)
		return

	var want := 0.0
	if keep_distance > 0.0:
		# 弓兵：近づかれたら下がり、遠ければ少し寄る
		if dist < keep_distance * 0.55:
			want = -float(facing)
		elif dist > keep_distance * 1.3:
			want = float(facing)
	else:
		var reach := _shortest_range() * 0.8
		if dist > reach:
			want = float(facing)
		elif _cooldown > 0.3 and _tricky() > 0.3 and _nimble() and dist < reach + 20.0 and _ground_ahead(-facing):
			want = -float(facing) * 0.8        # すぐ斬られる所には 立ち止まらない

	if want != 0.0 and _can_walk(want):
		velocity.x = move_toward(velocity.x, want * move_speed, 500.0 * delta)
		_play("walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		_play("idle")

	if _cooldown == 0.0 and absf(to.y) < sight_height:
		var a := _pick_attack(dist)
		if a != null:
			_start_attack(a)


func _chase_flying(delta: float, to: Vector2) -> void:
	# プレイヤーの頭の上あたりを、ふわふわ飛ぶ
	var target := player.global_position + Vector2(-facing * 34.0, -46.0 + sin(_t * 4.0) * 8.0)
	var want := (target - global_position).limit_length(1.0) * move_speed
	velocity = velocity.move_toward(want, 260.0 * delta)
	_play("walk")
	if _cooldown == 0.0 and to.length() < 90.0 and not attacks.is_empty():
		_start_attack(attacks[0])
		_swoop_dir = (player.global_position + Vector2(0, -14) - global_position).normalized()


## 第2・第3ワールドの敵の、追加の動き（とびのく・体のまわりの電気）
func _extra_moves(delta: float) -> void:
	_dodge_inv = maxf(0.0, _dodge_inv - delta)
	if state == State.DEAD or _down or not _player_alive():
		return
	var to := player.global_position - global_position
	if dodge > 0.0:
		var swinging: bool = player.state == Player.State.ATTACK
		if swinging and not _dodge_seen and state in [State.IDLE, State.CHASE, State.RECOVER] and absf(to.x) < 52.0 and absf(to.y) < 40.0 and is_on_floor():
			if randf() < dodge:
				velocity = Vector2(-signf(to.x) * 190.0, -110.0)
				_dodge_inv = 0.3
				_cooldown = minf(_cooldown, 0.25)     # とびのいたら、すぐ反撃
				_enter(State.RECOVER)
		_dodge_seen = swinging
	if aura > 0.0:
		_aura_t -= delta
		if _aura_t <= 0.0 and to.length() < 46.0:
			_aura_t = 2.8
			_flash = 0.8
			var h := BossHazard.make(self, global_position + Vector2(0, -10 if not flying else 0), "burst", aura * power, Color(0.6, 0.9, 1.0), {"radius": 34.0, "warn": 0.55, "life": 0.25})
			h.top_level = false


# ---------- かけひき（wits） ----------
func _tricky() -> float:
	return wits if wits_on else 0.0


## 身がるな敵か（とびのく・うしろへ回る）
func _nimble() -> bool:
	if flying or self is Boss or move_speed < 34.0 or poise_max > 4.0:
		return false
	var r := $Shape.shape as RectangleShape2D
	return r != null and r.size.x <= 31.0


## ときどき、ふりかぶったまま ためて、よけるタイミングを ずらす。身がるな敵は ふりかぶりが うそのこともある
## 光る合図（tell_time）は いつでも当たる直前なので、光を見てよければ まにあう
func _plan_feint(a: AttackData) -> void:
	_delay = 0.0
	_fake = false
	sprite.speed_scale = 1.0
	var at := maxf(0.05, a.hit_from - tell_time - 0.04)
	if flying or a.hit_from < 0.3 or randf() >= _tricky() * 0.5:
		return
	_delay_at = at
	_delay = randf_range(0.22, 0.5)
	_fake = _nimble() and not a.ranged and randf() < 0.35


func _think(delta: float) -> void:
	_t_all += delta
	_pelted = maxf(0.0, _pelted - delta * 0.4)
	# ためる（または うそ）
	if _delay > 0.0:
		if state != State.ATTACK:
			_delay = 0.0
			sprite.speed_scale = 1.0
		elif _t >= _delay_at:
			_delay -= delta
			_t = maxf(0.0, _t - delta)
			sprite.speed_scale = 0.1
			if _delay <= 0.0:
				sprite.speed_scale = 1.0
				if _fake and _back_off():
					_cooldown = 0.12
	if not _nimble() or _tricky() <= 0.0 or not _player_alive():
		return
	var to := player.global_position - global_position
	if _slip > 0.0:
		_slip -= delta
		velocity.x = _slip_dir * 270.0
		visuals.modulate.a = 0.45
		if _slip <= 0.0 or state not in [State.RECOVER, State.CHASE] or not _ground_ahead(_slip_dir):
			_slip = 0.0
			visuals.modulate.a = 1.0
			velocity.x *= 0.2
		return
	# 攻撃のあと：とびのいて 反撃を空ぶりさせるか、うしろへ かけぬける
	if _was in [State.ATTACK, State.SPECIAL] and state in [State.RECOVER, State.CHASE] and is_on_floor() and absf(to.y) < 40.0:
		var roll := randf()
		if roll < _tricky() * 0.35 and absf(to.x) < 60.0:
			_slip_past(signf(to.x))
		elif roll < _tricky() * 0.8 and absf(to.x) < 70.0:
			_back_off()
	# 主人公が 遠くから魔法やサブ武器をかまえたら、とびこえて つめよる
	var casting: bool = player.state == Player.State.ATTACK and player._attack == "use"
	if casting and not _cast_seen and state in [State.CHASE, State.RECOVER] and is_on_floor() and absf(to.x) > 60.0 and absf(to.x) < 230.0:
		if randf() < _tricky() * 0.7 and _ground_ahead(signf(to.x), 70.0):
			velocity = Vector2(signf(to.x) * 150.0, -215.0)
			_dodge_inv = 0.4
			_enter(State.RECOVER)
			_t = -0.3
			_cooldown = minf(_cooldown, 0.1)
	_cast_seen = casting


## 主人公から はなれる向きへ とびのく。床がなければ やめる
func _back_off() -> bool:
	if not _player_alive() or not is_on_floor():
		return false
	var away := -signf(player.global_position.x - global_position.x)
	if away == 0.0:
		away = -float(facing)
	if not _ground_ahead(away, 56.0):
		return false
	velocity = Vector2(away * 200.0, -95.0)
	_dodge_inv = 0.16
	_enter(State.RECOVER)
	return true


func _slip_past(dir: float) -> void:
	if dir == 0.0 or not _ground_ahead(dir, 90.0):
		return
	_slip_dir = dir
	_slip = 0.3
	_enter(State.RECOVER)
	_dodge_inv = 0.25
	_cooldown = 0.2
	Game.sfx("foe_light", -12.0)


## その向きの distance 先まで、かべがなく、床があるか
func _ground_ahead(dir: float, distance := 24.0) -> bool:
	return _path_end(dir, distance) != Vector2.INF


## 足もとの地面にそって distance 進んだ所。8ドットずつ たしかめて進む（坂や階段は上り下りできる）。
## 直角のかべや がけで行けないときは Vector2.INF
func _path_end(dir: float, distance: float, mask := 1) -> Vector2:
	var space := get_world_2d().direct_space_state
	var at := global_position
	var left := distance
	while left > 0.0:
		var step := minf(8.0, left)
		left -= step
		at.x += dir * step
		var q := PhysicsRayQueryParameters2D.create(at + Vector2(0, -13), at + Vector2(0, 14), mask)
		q.hit_from_inside = true
		var hit := space.intersect_ray(q)
		if hit.is_empty() or hit.normal == Vector2.ZERO:      # がけ／かべの中
			return Vector2.INF
		at.y = hit.position.y
	return at


## 横の位置 x の床（坂の上でも、とげや手が 地面から出るように）。見つからなければ 自分の足もとの高さ
func _floor_at(x: float) -> Vector2:
	var hit := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x, global_position.y - 44.0), Vector2(x, global_position.y + 60.0), 1))
	return Vector2(x, global_position.y) if hit.is_empty() else hit.position


## 遠くから 同じように当てつづけると、見切られて 効きにくくなる（半分まで）。近くで戦えば、もとにもどる
func _pelt_rate(from_x: float) -> float:
	if _tricky() <= 0.0 or magic_only or not _player_alive() or absf(player.global_position.x - global_position.x) < 85.0 or player.state == Player.State.ROLL:
		return 1.0
	var rate := 1.0 - _tricky() * 0.6 * clampf((_pelted - 1.0) / 2.0, 0.0, 1.0)
	if _t_all - _pelt_at > 0.3:          # 何度も当たる魔法は、まとめて1回と数える
		_pelt_at = _t_all
		_pelted = minf(_pelted + 1.0, 5.0)
	if _pelted >= 3.0:
		_cooldown = minf(_cooldown, 0.1)
		if self is Boss and get("_special") is float:
			set("_special", minf(float(get("_special")), 0.2))      # 大技で はらいのけに来る
		if not _pelt_told:
			_pelt_told = true
			call_out("見切られている", "遠くからの攻撃を つづけると効きにくい。近づいて 変化をつけよう", Color(1.0, 0.8, 0.5))
	return rate


## 攻撃の絵を、始まってから at 秒の所から出す
func _attack_pose(at: float) -> void:
	sprite.play(_attack.anim)
	var sf := sprite.sprite_frames
	sprite.frame = mini(int(at * sf.get_animation_speed(sprite.animation)), sf.get_frame_count(sprite.animation) - 1) if sf.has_animation(_attack.anim) else 0


func _start_attack(a: AttackData) -> void:
	if leap > 0.0 and not flying and not a.ranged and is_on_floor():
		velocity.y = -leap
	_attack = a
	_hit_done = false
	_shot = false
	_plan_feint(a)
	EnemyVoice.play(self, "attack")
	_enter(State.ATTACK)
	if _turn_t <= 0.0 or _act() != "turn":      # ふり向いている途中なら、まず体を回しきる（攻撃の時間は変わらない）
		_attack_pose(0.0)
	var rect := hit_shape.shape as RectangleShape2D
	if rect:
		rect.size = a.hit_size
		hit_shape.position = a.hit_offset


func _state_attack(delta: float) -> void:
	var a := _attack
	var active := _t >= a.hit_from and _t <= a.hit_to
	if flying:
		# 急降下：予備動作で少し下がり、いっきに突っこむ
		if _t < a.hit_from:
			velocity = velocity.move_toward(-_swoop_dir * 30.0, 300.0 * delta)
		elif active:
			velocity = _swoop_dir * a.lunge
		else:
			velocity = velocity.move_toward(Vector2(0, -60), 300.0 * delta)
	else:
		var target_speed := facing * a.lunge if active else 0.0
		if not _can_walk(float(facing)):
			target_speed = 0.0
		velocity.x = move_toward(velocity.x, target_speed, 1200.0 * delta)

	if _t >= a.hit_from and _t - delta < a.hit_from:
		Game.sfx(a.sfx, -8.0)
		_aim_slope(a)
	if a.ranged:
		if not _shot and _t >= a.hit_from:
			_shot = true
			_shoot(a)
	elif active and not _hit_done:
		_check_hit(a)
	if _t >= a.total:
		# 続けてもう一撃（強敵や、combo_chance を上げた敵）
		if not flying and not a.ranged and randf() < combo_chance and _player_alive():
			var to := player.global_position - global_position
			var next := _pick_attack(absf(to.x) * 0.7)
			if next != null and absf(to.y) < sight_height:
				_set_facing(1 if to.x >= 0.0 else -1)
				_start_attack(next)
				return
		_cooldown = attack_cooldown * randf_range(0.8, 1.3)
		_enter(State.RECOVER)


## 坂や段の上下に立っている相手へ、ふりおろす高さを合わせる（空中の相手には合わせない。とんでよけられるように）
func _aim_slope(a: AttackData) -> void:
	if flying or a.ranged or not is_on_floor() or not _player_alive() or not player.is_on_floor():
		return
	var gap := player.global_position.y - global_position.y
	if absf(gap) > 6.0 and absf(gap) < 36.0:
		hit_shape.position.y = a.hit_offset.y + gap / _size


func _check_hit(a: AttackData) -> void:
	for body in hitbox.get_overlapping_bodies():
		if body is Player:
			if body.take_hit(a.damage * power * (1.4 if elite else 1.0), global_position.x, a.knockback, a.unblockable):
				_hit_done = true


func _shoot(a: AttackData) -> void:
	if spike_attack and _player_alive():
		# 足もとから とげ：主人公の立っている所に、少し先読みして出す
		for i in (3 if elite else 2):
			var x := player.global_position.x + player.velocity.x * 0.35 * i + (i * 14.0 * facing if i > 0 else 0.0)
			BossHazard.make(get_parent(), _floor_at(x), "spike", a.damage * power, modulate.lightened(0.2), {"delay": i * 0.22, "height": 44.0})
		return
	if projectile == null:
		return
	var p := projectile.instantiate()
	get_parent().add_child(p)
	p.global_position = global_position + Vector2(facing * shot_offset.x, shot_offset.y) * _size
	var aim := Vector2(facing, 0.0)
	if _player_alive():
		aim = (player.global_position + Vector2(0, -16) - p.global_position).normalized()
		aim.y = clampf(aim.y, -0.5, 0.5)
		aim = aim.normalized()
	if p.has_method("launch"):
		p.launch(aim, a.damage * power)


func _state_recover(delta: float) -> void:
	if flying:
		velocity = velocity.move_toward(Vector2(0, -40), 200.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	_play("idle")
	if _t >= 0.25:
		_enter(State.CHASE)


func _state_hurt(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
	if flying:
		velocity.y = move_toward(velocity.y, 0.0, 300.0 * delta)
	if _t >= hurt_time:
		_enter(State.CHASE)


func _state_dead(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
	if flying:
		velocity.y = minf(velocity.y + gravity * delta, 300.0)
	if _t > 1.4:
		modulate.a = maxf(0.0, modulate.a - delta * 1.5)
		if modulate.a <= 0.0:
			queue_free()


# ---------- ダメージ ----------
## プレイヤーの攻撃が当たったときに呼ばれる
func take_hit(damage: float, from_x: float, poise_damage := 1.0, knockback := 90.0) -> bool:
	if state == State.DEAD or _dodge_inv > 0.0:
		return false
	if _down:
		# 倒れている骸骨に追い打ち：砕けて、もう起き上がらない
		_down = false
		revives = 0
		visuals.position.x = 0.0
		_flash = 1.0
		_spawn_spark()
		_finish_death(1.0 if global_position.x >= from_x else -1.0)
		return true
	# 魔法しか効かない敵
	if magic_only and not Game.magic_hit:
		Game.sfx("clang", -8.0)
		if _hint_wait <= 0.0:
			_hint_wait = 6.0
			call_out("剣が すりぬける", "魔法（F）なら効きそうだ", Color(0.7, 0.8, 1.0))
		return false
	# 反撃する敵：正面からの軽い攻撃を受け流し、すぐに斬りかえす
	if counter > 0.0 and not Game.magic_hit and poise_damage < 2.5 and state in [State.IDLE, State.CHASE, State.RECOVER] and (from_x - global_position.x) * facing > 0.0 and randf() < counter and not attacks.is_empty():
		Game.sfx("clang", -3.0)
		_flash = 0.5
		_start_attack(attacks[0])
		_t = minf(attacks[0].hit_from * 0.45, 0.2)   # 予備動作を短くして、すばやく反撃
		return true
	# 盾持ち：正面からの弱い攻撃は、ほとんど防ぐ
	if front_guard > 0.0 and state != State.ATTACK and state != State.HURT and poise_damage < 2.5:
		var from_front := (from_x - global_position.x) * facing > 0.0
		if from_front:
			damage *= 1.0 - front_guard
			poise_damage = 0.0
			Game.sfx("clang", -6.0)
	if blessed > 0.0:
		damage *= 0.3
		poise_damage = 0.0
		Game.sfx("clang", -12.0)
	# 属性の相性（scripts/core/elements.gd）：弱点は大きく効き、効きにくい属性は ほとんど効かず、ひるまない
	var element_rate := Elements.scale(self)
	if element_rate != 1.0:
		damage *= element_rate
		poise_damage = 0.0 if element_rate < 1.0 else poise_damage * 1.5
	damage *= _pelt_rate(from_x)
	hp = maxf(0.0, hp - damage)
	_flash = 1.0
	_bar_time = 4.0
	hp_changed.emit()
	_spawn_spark()
	var dir := 1.0 if global_position.x >= from_x else -1.0
	_jolt = 1.0
	_jolt_by = dir * (JOLT * 1.6 if poise_damage >= 2.5 else JOLT) * (0.4 if damage < max_hp * 0.004 else 1.0)
	if hp <= 0.0:
		_die(dir)
		return true
	if state == State.IDLE:
		_enter(State.CHASE)
	if not _can_flinch(poise_damage):
		return true
	_poise += poise_damage
	if _poise >= poise_max:
		_poise = 0.0
		_steady = hurt_time + steady_time
		EnemyVoice.play(self, "hurt")
		_on_stagger(dir, knockback)
		_cooldown = minf(_cooldown, 0.25)      # 立ち直ったら、すぐ反撃してくる
	return true


## いま ひるむことがあるか。骸骨とボスは自分の決まりがあるので上書きしている
func _can_flinch(poise_damage: float) -> bool:
	return _steady <= 0.0 or poise_damage >= 2.5


## 主人公の「受け流し」を受けた：攻撃を止めて、長くよろける
func parried() -> void:
	if state == State.DEAD or _down:
		return
	_flash = 1.0
	_poise = 0.0
	_cooldown = 1.0
	_on_stagger(-float(facing), 60.0)
	_t = -0.9          # ふつうより 0.9秒 長くよろける


## ひるんだとき。ボスはここを上書きする
func _on_stagger(dir: float, knockback: float) -> void:
	velocity.x = dir * knockback
	if flying:
		velocity.y = -40.0
	_enter(State.HURT)
	sprite.play("hurt")


func _die(dir: float) -> void:
	if revives > 0:
		# 骸骨：いったん崩れるが、放っておくと起き上がる
		revives -= 1
		_down = true
		_enter(State.SPECIAL)
		velocity = Vector2(dir * 50.0, -40.0)
		sprite.play("death")
		Game.sfx("enemy_death", -8.0)
		return
	_finish_death(dir)


func _finish_death(dir: float) -> void:
	_enter(State.DEAD)
	# とどめの手ごたえ：大きく ふき飛び、白く光り、光の輪が広がる（kill_fx.gd）
	velocity = Vector2(dir * 150.0, -120.0 if not flying else -30.0)
	sprite.play("death")
	KillFx.burst(self, dir, 1.6 if (elite or self is Boss) else 1.0)
	var flash := create_tween()
	sprite.modulate = Color(3.0, 3.0, 3.0)
	flash.tween_property(sprite, "modulate", Color(1, 1, 1), 0.22)
	Game.sfx("slam", -9.0, 0.1)
	set_deferred("collision_layer", 0)
	# 声があれば、いつもの音は小さくして重ねる
	Game.sfx("enemy_death", -12.0 if EnemyVoice.play(self, "death") else -4.0)
	if death_cloud.a > 0.0:
		BossHazard.make(get_parent(), global_position + Vector2(0, -12), "cloud", 7.0 * power, death_cloud, {"radius": 26.0, "warn": 0.5, "life": 3.5})
	if souls > 0:
		# 素材とお金。強敵は2つ、ボスは3つ、必ず落とす
		var sure: bool = elite or self is Boss
		var count := 0
		var what: String = Game.BOSS_DROPS.get(str(get("boss_id")), "scale") if self is Boss else Items.drop_of(scene_file_path.get_file().get_basename(), Game.level_path.get_file().get_basename())
		if sure:
			count = 3 if self is Boss else 2
		else:      # めずらしい素材ほど落ちにくい。1をこえた分は、もう1つ落とす確率
			var chance: float = drop_chance * Game.RARITY_DROP[int(Game.RARITY.get(what, 1))] * Game.DROP_MORE.get(what, 1.0) * Items.STAGE_MORE.get(Game.level_path.get_file().get_basename(), 1.0)
			count = int(chance) + int(randf() < fmod(chance, 1.0))
		count = Game.loot_count(count, self is Boss)      # 素材が増える指輪（game.gd）
		Game.drop_loot(global_position, what, count, int(ceil(souls * 0.4)), int(round(souls * (1.0 + Game.equip("souls_up")))))
		var also: Array = Items.ALSO_DROPS.get(scene_file_path.get_file().get_basename(), [])
		if not also.is_empty() and randf() < also[1]:
			Game.drop_loot(global_position, also[0], Game.loot_count(1), 0)
		var arrow := Game.arrow_drop(scene_file_path.get_file().get_basename())
		Game.drop_loot(global_position, arrow[0], arrow[1], 0)      # 弓兵と骸骨は矢も落とす
		if not self is Boss:
			var carried := Game.carry_loot(2 if elite else 1)      # 前のステージ・前のワールドの素材
			for m in carried:
				Game.drop_loot(global_position, m, carried[m], 0)
		FoeReward.give(self)      # 強い敵のごほうび（foe_reward.gd）
	died.emit(self)


# ---------- 判断の道具 ----------
## 主人公が生きていて、ねらってよいか
func _player_alive() -> bool:
	return player != null and is_instance_valid(player) and player.state != Player.State.DEAD and not _shut_out()


## ボス戦のあいだ、ボス部屋の外にいる敵は手を出さない（霧の門ごしに つかんで外へ引き出すのを防ぐ）
func _shut_out() -> bool:
	if self is Boss or souls == 0:
		return false
	var level := get_tree().current_scene as Level
	if level == null or not level.boss_fight or not is_instance_valid(level._boss):
		return false
	return global_position.x < level._boss.arena_left - 24.0 or global_position.x > level._boss.arena_right + 24.0


func _sees_player() -> bool:
	if not _player_alive():
		return false
	var to := player.global_position - global_position
	var far := sight_range
	if player.sneaking:      # しのび足：背中を向けている敵には、すぐ後ろまで気づかれない（ユーザー 2027-01-02）
		far *= SNEAK_BACK if to.x * facing < 0.0 else SNEAK_FRONT
	if absf(to.x) >= far:
		return false
	if absf(to.y) < sight_height:
		return true
	# 階段や坂の上と下：地面が続いていれば、もっと高さがちがっても気づく
	if flying or absf(to.y) > minf(150.0, sight_height * 2.4) or not player.is_on_floor() or not is_on_floor():
		return false
	var end := _path_end(signf(to.x), absf(to.x))
	return end != Vector2.INF and absf(end.y - player.global_position.y) < 24.0


func _too_far() -> bool:
	var to := player.global_position - global_position
	return absf(global_position.x - home.x) > leash and absf(to.x) > sight_range * 0.8 \
		or absf(to.x) > sight_range * 2.2 or absf(to.y) > sight_height * 2.5


## その方向へ歩いても、落ちたり壁にぶつかったりしないか
func _can_walk(dir: float) -> bool:
	if flying:
		return true
	if absf((global_position.x + dir * 6.0) - home.x) > leash:
		return false
	if not is_on_floor():
		return false
	if int(signf(dir)) != facing:
		return _path_end(dir, floor_check.position.x, 9) != Vector2.INF
	return _floor_next() and not _wall_ahead()


## 体の少し先に 床が続いているか。階段や坂の上り下りも 床が続いていると数える（がけは だめ）
func _floor_next() -> bool:
	return floor_check.is_colliding() or _path_end(float(facing), floor_check.position.x, 9) != Vector2.INF


## 目の前が かべか。坂（ななめの床）は かべと数えない
func _wall_ahead() -> bool:
	return wall_check.is_colliding() and wall_check.get_collision_normal().y > -0.5


func _shortest_range() -> float:
	var r := 9999.0
	for a in attacks:
		r = minf(r, a.use_range)
	return r if r < 9999.0 else 30.0


## いまの距離で使える攻撃から1つ選ぶ
func _pick_attack(dist: float) -> AttackData:
	var options: Array[AttackData] = []
	for a in attacks:
		if dist <= a.use_range and dist >= a.min_range:
			options.append(a)
	if options.is_empty():
		return null
	return options[randi() % options.size()]


func _enter(new_state: State) -> void:
	state = new_state
	_t = 0.0


func _play(anim: String) -> void:
	if _hold_pose(anim):
		return
	if sprite.animation != anim and sprite.sprite_frames.has_animation(anim):
		sprite.play(anim)


## 前を向いたまま下がる時は、歩く絵を逆に回す（足が すべって見えないように）
func _step_back() -> void:
	var back := str(sprite.animation).begins_with("walk") and velocity.x * facing < -4.0 and not flying
	if back and sprite.speed_scale > 0.0:
		sprite.speed_scale = -1.0
	elif not back and sprite.speed_scale < 0.0:
		sprite.speed_scale = 1.0


## いま出している絵を まだ変えないか：ふり向きの途中と、攻撃のあと 立ち姿へ なめらかに戻っている途中
func _hold_pose(anim: String) -> bool:
	if anim == "idle" and _attack != null and _act() == _attack.anim and sprite.is_playing() and state in [State.RECOVER, State.CHASE, State.IDLE] and not sprite.sprite_frames.get_animation_loop(_attack.anim):
		return true
	return _turn_t > 0.0 and _act() == "turn" and anim in ["idle", "walk", "run"]


## いまの動きの名前（矢や墓石の数・第2形態の印 _2 などは のぞく）
func _act() -> String:
	return str(sprite.animation).get_slice("_", 0)


func _set_facing(dir: int) -> void:
	if dir == 0:
		return
	var turned := dir != facing
	facing = dir
	visuals.scale = Vector2(dir * _size, _size)
	_use_sheet()
	# 歩いている・立っている時は、体を回す絵をはさむ（一瞬で うら返らないように）
	if turned and state in [State.IDLE, State.CHASE, State.RECOVER] and _t_all > 0.1 and is_on_floor() and (_act() in ["idle", "walk", "run", "turn"] or (_attack != null and _act() == _attack.anim)) and sprite.sprite_frames.has_animation("turn"):
		_turn_t = TURN_TIME
		sprite.play("turn")
		sprite.frame = 0


func _load_left() -> void:
	var right := sprite.sprite_frames
	var key := right.resource_path.get_file().trim_suffix("_frames.tres")
	if not LEFT.has(key):
		return
	if not _left_cache.has(key):
		_left_cache[key] = load(LEFT[key])
	_sheets = [right, _left_cache[key]]


## 向きに合った絵を付ける。動きの途中なら、同じコマから続ける
func _use_sheet() -> void:
	if _sheets.is_empty():
		return
	var want: SpriteFrames = _sheets[1 if facing < 0 else 0]
	if sprite.sprite_frames == want:
		return
	var anim := sprite.animation
	var f := sprite.frame
	var p := sprite.frame_progress
	var going := sprite.is_playing()
	sprite.sprite_frames = want
	if not want.has_animation(anim):
		return
	if going:
		sprite.play(anim)
	else:
		sprite.animation = anim
	sprite.set_frame_and_progress(f, p)


func _spawn_spark() -> void:
	var scene: PackedScene = load("res://scenes/effects/hit_spark.tscn")
	var s := scene.instantiate()
	get_parent().add_child(s)
	s.global_position = global_position + Vector2(0, -minf(_bar_height(), 44.0) * 0.5)


## 当たるたびに、体だけ 斬られた向きへ小さくずれて、すぐもどる（ひるまない時も「斬った感じ」が出るように）。
## 見た目だけ：当たり判定も、敵の攻撃も、そのまま。visuals は ほかの動きが使うので、sprite のほうを動かす
func _update_jolt(delta: float) -> void:
	if _jolt <= 0.0 and _jolt_now == 0.0:
		return
	_jolt = maxf(0.0, _jolt - delta / JOLT_TIME)
	var side := signf(visuals.scale.x) if visuals.scale.x != 0.0 else 1.0
	var now := _jolt_by * _jolt * _jolt * side / look
	sprite.position.x += now - _jolt_now
	_jolt_now = now


func _update_flash(delta: float) -> void:
	var m := sprite.material as ShaderMaterial
	if m == null:
		return
	_flash = maxf(0.0, _flash - delta * 6.0)
	# 攻撃の合図：当たる少し前に光る。斬られた白い光のほうを優先する
	var tell := _tell()
	if tell <= 0.0:
		_told = false
	elif not _told:
		_told = true
		if player != null and is_instance_valid(player) and global_position.distance_to(player.global_position) < 170.0:
			Game.sfx("ui", -10.0)
	if tell > _flash:
		m.set_shader_parameter("flash_color", Color(1.0, 0.25, 0.2) if _tell_red() else Color(1.0, 0.85, 0.45))
		m.set_shader_parameter("flash", tell)
	else:
		m.set_shader_parameter("flash_color", Color.WHITE)
		m.set_shader_parameter("flash", _flash)


## 攻撃の合図の強さ（0〜1）。当たる tell_time 秒前から光りはじめ、当たる直前が一番明るい
func _tell() -> float:
	if state != State.ATTACK or _attack == null or tell_time <= 0.0:
		return 0.0
	var left := _attack.hit_from - _t
	if left <= 0.0 or left > tell_time:
		return 0.0
	return 0.35 + 0.4 * (1.0 - left / tell_time)


## 防御できない攻撃なら、合図は赤
func _tell_red() -> bool:
	return _attack != null and _attack.unblockable


# ---------- 頭の上のHPバー ----------
## 頭の上に 技の名前の小さな札を出す（skill_tag.gd）。よけ方は はじめての技だけ。always なら毎回
func call_out(title: String, hint := "", color := Color(1.0, 0.85, 0.6), always := false) -> void:
	SkillTag.show_for(self, title, hint, color, always)


func _bar_height() -> float:
	if bar_height > 0.0:
		return bar_height
	var shape := $Shape.shape as RectangleShape2D
	if shape == null:
		return 40.0
	return (shape.size.y * 0.5 if flying else shape.size.y) / look + 14.0


## HPバーの上の小さな名前。敵が重なっているときは、あとから斬ったほうの名前だけ出す
func _draw_name(y: float, fade: float) -> void:
	var half := _name_width() * 0.5
	for n in get_tree().get_nodes_in_group("enemies"):
		var o := n as Enemy
		if o == null or o == self or o._bar_time <= 0.0 or o.state == State.DEAD or o is Boss:
			continue
		var newer := o._bar_time > _bar_time or (o._bar_time == _bar_time and o.get_instance_id() > get_instance_id())
		var gap := (o.global_position + Vector2(0, -o._bar_height() * o._size)) - (global_position + Vector2(0, -_bar_height() * _size))
		if newer and absf(gap.x) < half + o._name_width() * 0.5 + 4.0 and absf(gap.y) < 18.0:
			return
	var at := Vector2(-roundf(half), y)
	for d: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		_bar.draw_string(SMALL, at + d, display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.03, 0.03, 0.055, 0.85 * fade))
	_bar.draw_string(SMALL, at, display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.92, 0.9, 0.86, fade))


func _name_width() -> float:
	return SMALL.get_string_size(display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x


func _draw_bar() -> void:
	if blessed > 0.0 and state != State.DEAD:
		# いのりの光の輪
		_bar.draw_set_transform(Vector2(0, -_bar_height() * _size + 4.0), 0.0, Vector2(1.0, 0.35))
		_bar.draw_arc(Vector2.ZERO, 13.0 * _size, 0.0, TAU, 24, Color(1.0, 0.85, 0.4, 0.9), 2.5)
		_bar.draw_set_transform(Vector2.ZERO)
	if _bar_time <= 0.0 or state == State.DEAD or _down or self is Boss:
		return
	var y := roundf(-_bar_height() * _size)
	var fade := clampf(_bar_time / 0.4, 0.0, 1.0)
	var w := 26.0 * _size / look
	UiSkin.draw_enemy_bar(_bar, roundf(w), roundf(y), hp / max_hp, _bar_lag, clampf(_bar_time / 0.4, 0.0, 1.0))     # 見た目は scripts/ui/ui_skin.gd
	_draw_name(y - 3.0, fade)
