class_name PlayerTools
extends Node2D
## サブ武器（G）と魔法（F）の中身。主人公（player.gd）の子として自動で作られる。
## 一覧・説明・値段は scripts/core/game.gd の SUBWEAPONS と SPELLS。
## サブ武器の動きは subs.gd と sub_fx.gd、魔法の動きは spells.gd と spell_fx.gd。

var player: Player
var barrier := 0.0          ## バリアの残り時間（0より大きい間、次の攻撃を1回防ぐ）
var barrier_left := 1       ## バリアが防げる残りの回数（魔法の段階で1〜3）
var barrier_stage := 1      ## バリアを出したときの段階

var charging := false       ## 魔法をためているか（F を押したまま）
var charge_t := 0.0         ## ためている時間（秒）

var _cool := 0.0            # サブ武器を次に使えるまで
var _stage_now := 1         # いま たまっている段階（音を鳴らすために覚えておく）
static var _staged := -1    # spells.gd に「段階」のしくみがあるか（-1＝まだ調べていない）
var _mirror_t := 0.0        # 鏡の盾をかまえている残り時間
var _light: PointLight2D
var _light_base := Vector2.ZERO

## たいまつ【ステージ担当】：サブ武器のボタンで灯す・消す。灯している間はMPが減り、真っ暗な場所（dark_zone.gd）を照らす。攻撃はしない
const TORCH_COST := [2.0, 2.0, 1.2]       ## 1秒に減るMP（Lv1〜3）
const TORCH_R := [88.0, 122.0, 122.0]     ## 照らす半径（ドット）
const TORCH_MIN := 4.0                    ## 灯すのに要るMP
const TORCH_TEX := preload("res://assets/props/hand_torch.tres")
var torch_lit := false
var _torch_t := 0.0
var _torch: Sprite2D


func _ready() -> void:
	player = get_parent() as Player
	z_index = 8
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED     # ための光の玉は、暗い場所でも見える
	material = m
	for c in player.get_children():
		if c is PointLight2D:
			_light = c
			_light_base = Vector2(c.energy, c.texture_scale)
	_torch = Sprite2D.new()
	_torch.texture = TORCH_TEX
	_torch.hframes = 8
	_torch.show_behind_parent = true
	_torch.visible = false
	_torch.material = material
	player.add_child.call_deferred(_torch)


func _physics_process(delta: float) -> void:
	_cool = maxf(0.0, _cool - delta)
	# 魔法のため：0.4秒ごとに1段階。攻撃を受けたり防御したりすると消える
	if charging:
		if player.state != Player.State.FREE or Game.ring_open or not player.controllable:
			cancel_charge()
		else:
			charge_t += delta
			var s := charge_stage()
			if s != _stage_now:
				_stage_now = s
				Game.sfx("ui", -5.0, 0.0)
			queue_redraw()
	_torch_step(delta)
	if not torch_lit or _near_fire():       # 松明を灯している間は、MPは自然に もどらない
		Game.mp = minf(Game.max_mp(), Game.mp + Game.MP_REGEN * (1.0 + Game.equip("mregen")) * delta)
	barrier = maxf(0.0, barrier - delta)
	# 鏡の盾：前から来る弾をはね返す
	if _mirror_t > 0.0:
		_mirror_t -= delta
		var front := player.global_position + Vector2(player.facing * 14.0, -16.0)
		for p in get_tree().get_nodes_in_group("enemy_shots"):
			if not p.reflected and p.global_position.distance_to(front) < 30.0:
				p.reflect(3.0)     # 2回当たる不具合（afb2b19で直した）があったころの強さに合わせてある
				Subs.reflected(player, p.global_position, Game.sub_level("mirror"), _atk(1.0))


# ---------------------------------------------------------------- たいまつ
func toggle_torch() -> void:
	if torch_lit:
		put_out()
		return
	if Game.mp < TORCH_MIN or player.is_swimming():
		Game.sfx("ui", -6.0)
		return
	torch_lit = true
	_torch_t = 0.0
	Game.sfx("sub_torch_use", -3.0, 0.05)


func put_out() -> void:
	if torch_lit:
		torch_lit = false
		Game.sfx("land", -9.0)


## 照らす半径。灯した直後は広がり、MPが残り少ないと せまくなって知らせる
func torch_radius() -> float:
	if not torch_lit:
		return 0.0
	var r: float = TORCH_R[clampi(Game.sub_level("torch"), 1, 3) - 1]
	return r * minf(1.0, 0.25 + _torch_t * 3.0) * lerpf(0.5, 1.0, clampf(Game.mp / 15.0, 0.0, 1.0))


## 燃えている火台か、かがり火のそばか（そばでは松明のMPが へらない）
func _near_fire() -> bool:
	for g in ["fire_stands", "bonfires"]:
		for s: Node2D in get_tree().get_nodes_in_group(g):
			if s.lit and s.visible and s.global_position.distance_to(player.global_position) < 56.0:
				return true
	return false


func _torch_step(delta: float) -> void:
	if torch_lit:
		_torch_t += delta
		if not _near_fire():
			Game.mp = maxf(0.0, Game.mp - TORCH_COST[clampi(Game.sub_level("torch"), 1, 3) - 1] * delta)
		if Game.mp <= 0.0 or Game.sub_equipped != "torch" or player.state == Player.State.DEAD or player.is_swimming():
			put_out()
	if _light != null:
		_light.energy = _light_base.x * (1.8 if torch_lit else 1.0)
		_light.texture_scale = _light_base.y * (1.7 if torch_lit else 1.0)
	_torch.visible = torch_lit and player.sprite.visible
	if torch_lit:       # うしろの手で 高くかかげる
		_torch.frame = int(_torch_t * 11.0) % 8
		_torch.position = Vector2(-player.facing * 9.0, -36.0 + (roundf(sin(_torch_t * 10.0)) if absf(player.velocity.x) > 20.0 else 0.0))
		_torch.rotation = -player.facing * 0.22


# ---------------------------------------------------------------- サブ武器
func can_sub() -> bool:
	var id := Game.sub_equipped
	if Game.sub_level(id) <= 0 or _cool > 0.0 or player.stamina <= 0.0:
		return false
	if id == "bow" and Game.arrows() <= 0:
		_no_arrow()
		return false
	return id != "hammer" or player.is_on_floor()


## 矢がないとき：カチッと鳴らして、左下に知らせる（押しっぱなしでも、くり返しすぎない）
func _no_arrow() -> void:
	_cool = 0.6
	Game.sfx("ui", -4.0, 0.0)
	Game.loot.emit("矢がない（敵か 錬成所で 手に入る）")


func _atk(power: float) -> float:
	return player.base_damage * power * Game.damage_mult()


## サブ武器を使う（主人公が腕をふった瞬間に呼ばれる）
func fire_sub() -> void:
	var id := Game.sub_equipped
	var lv := Game.sub_level(id)
	if lv <= 0:
		return
	var info: Dictionary = Game.SUBWEAPONS[id]
	_cool = info["cool"] * (0.65 if id == "gun" and lv >= 2 else 1.0)
	player._use_stamina(info["stamina"] * Game.difficulty_mult("tire"))
	if id == "bow":
		Game.use_arrow()
	Subs.use(player, id, lv, _atk(Items.ARROWS[Game.arrow_shot]["power"] if id == "bow" else 1.0))        # 中身は subs.gd


# ---------------------------------------------------------------- 魔法
## 魔法は Lv1〜5 に育てられる（錬成所の魔導士。Game.spell_level）。
## F を押すと Lv1 が出る。押したままにすると CHARGE_TIME 秒ごとに1段階たまり、はなすと その段階の魔法が出る。
## 段階が高いほど MP を多く使う。段階ごとの中身と MP は spells.gd（Spells.cast の stage、Spells.mp）。
const OLD_MP := [0.45, 0.7, 1.0, 1.35, 1.8]        # spells.gd に段階のしくみが無いときの、MPの倍率（Lv1〜5）
const OLD_POWER := [0.4, 0.6, 0.8, 1.0, 1.25]      # 同じく、威力の倍率


func _has_stages() -> bool:
	if _staged < 0:
		_staged = 0
		for m in (Spells as GDScript).get_script_method_list():
			if m["name"] == "mp":
				_staged = 1
	return _staged == 1


## その段階で使うMP
func spell_mp(id: String, stage: int) -> float:
	if _has_stages():
		return float((Spells as GDScript).call("mp", id, stage))
	return float(Game.SPELLS[id]["mp"]) * OLD_MP[clampi(stage, 1, 5) - 1]


## 1段階ためるのにかかる秒数
func charge_time() -> float:
	return float((Spells as GDScript).get_script_constant_map().get("CHARGE_TIME", 0.4))


## いま ためられる いちばん上の段階（魔法のレベルと、残りのMPで決まる）
func max_stage() -> int:
	var id := Game.current_spell()
	if id == "":
		return 1
	var top := 1
	for s in range(2, Game.spell_level(id) + 1):
		if Game.mp >= spell_mp(id, s):
			top = s
	return top


## いま たまっている段階
func charge_stage() -> int:
	return clampi(1 + int(charge_t / charge_time()), 1, max_stage())


func begin_charge() -> void:
	charging = true
	charge_t = 0.0
	_stage_now = 1
	queue_redraw()


## ためを終えて、たまった段階を返す
func end_charge() -> int:
	var s := charge_stage()
	charging = false
	queue_redraw()
	return s


func cancel_charge() -> void:
	charging = false
	queue_redraw()


## ための光の玉：主人公の頭の上に、魔法のレベルの数だけ ならぶ。たまった数だけ光る
func _draw() -> void:
	if not charging:
		return
	var id := Game.current_spell()
	var cols: Array = SpellFx.COLORS.get(id, [Color.WHITE, Color.WHITE, Color.WHITE])
	var n := Game.spell_level(id)
	var now := charge_stage()
	var top := max_stage()
	var part := fmod(charge_t, charge_time()) / charge_time()
	for i in n:
		var at := Vector2((i - (n - 1) * 0.5) * 9.0, -62.0)
		if i < now:
			draw_circle(at, 3.6, cols[0])
			draw_circle(at, 2.6, cols[1])
			draw_circle(at + Vector2(-0.7, -0.7), 1.0, cols[2])
		else:
			draw_circle(at, 3.0, Color(0.05, 0.05, 0.08, 0.75))
			if i == now and i < top:
				draw_circle(at, 0.6 + 2.2 * part, Color(cols[1], 0.8))      # 次の玉が ふくらんでいく
			elif i >= top:
				draw_line(at + Vector2(-1.6, -1.6), at + Vector2(1.6, 1.6), Color(0.55, 0.55, 0.6), 1.0)   # MPが足りない
	# 手もとの光：段階が上がるほど大きい
	var hand := Vector2(player.facing * 12.0, -30.0)
	var r := 3.0 + now * 1.6 + sin(charge_t * 22.0) * 0.8
	draw_circle(hand, r, Color(cols[0], 0.35))
	draw_circle(hand, r * 0.55, Color(cols[1], 0.7))


func can_spell() -> bool:
	var id := Game.current_spell()
	if id == "":
		return false
	if Game.mp < spell_mp(id, 1):
		Game.sfx("ui", -6.0)
		return false
	return true


## 魔法を使う（主人公が腕をふった瞬間に呼ばれる）。stage＝ためた段階（1〜魔法のレベル）
func fire_spell(stage := 1) -> void:
	var id := Game.current_spell()
	if id == "":
		return
	stage = clampi(stage, 1, Game.spell_level(id))
	while stage > 1 and Game.mp < spell_mp(id, stage):
		stage -= 1
	var cost := spell_mp(id, stage)
	if Game.mp < cost:
		return
	Game.mp -= cost
	# 中身は spells.gd。魔法の強さは、魔力と装備の「魔法の力」で決まる（game.gd の magic_mult。筋力は効かない）
	var unit := player.base_damage * Game.magic_mult()
	if _has_stages():
		(Spells as GDScript).call("cast", player, id, unit, stage)
	else:
		Spells.cast(player, id, unit * OLD_POWER[stage - 1])


## バリアが攻撃を受け止める。受け止めたら true
func absorb_hit() -> bool:
	if barrier <= 0.0:
		return false
	Spells.guard(player)         # 残りの回数をへらす。0になったら割れて、まわりの敵をはじく
	return true
