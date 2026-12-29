class_name PlayerTools
extends Node2D
## サブ武器（G）と魔法（F）の中身。主人公（player.gd）の子として自動で作られる。
## 一覧・説明・値段は scripts/core/game.gd の SUBWEAPONS と SPELLS。
## サブ武器の動きは subs.gd と sub_fx.gd、魔法の動きは spells.gd と spell_fx.gd。

var player: Player
var barrier := 0.0          ## バリアの残り時間（0より大きい間、次の攻撃を1回防ぐ）

var _cool := 0.0            # サブ武器を次に使えるまで
var _mirror_t := 0.0        # 鏡の盾をかまえている残り時間
var _light: PointLight2D
var _light_base := Vector2.ZERO
var _torch_on := false


func _ready() -> void:
	player = get_parent() as Player
	for c in player.get_children():
		if c is PointLight2D:
			_light = c
			_light_base = Vector2(c.energy, c.texture_scale)


func _physics_process(delta: float) -> void:
	_cool = maxf(0.0, _cool - delta)
	Game.mp = minf(Game.max_mp(), Game.mp + Game.MP_REGEN * (1.0 + Game.equip("mregen")) * delta)
	barrier = maxf(0.0, barrier - delta)
	# たいまつを装備している間は、まわりが明るい
	var torch := Game.sub_equipped == "torch"
	if torch != _torch_on and _light != null:
		_torch_on = torch
		_light.energy = _light_base.x * (1.8 if torch else 1.0)
		_light.texture_scale = _light_base.y * (1.7 if torch else 1.0)
	# 鏡の盾：前から来る弾をはね返す
	if _mirror_t > 0.0:
		_mirror_t -= delta
		var front := player.global_position + Vector2(player.facing * 14.0, -16.0)
		for p in get_tree().get_nodes_in_group("enemy_shots"):
			if not p.reflected and p.global_position.distance_to(front) < 30.0:
				p.reflect(3.0)     # 2回当たる不具合（afb2b19で直した）があったころの強さに合わせてある
				Subs.reflected(player, p.global_position, Game.sub_level("mirror"), _atk(1.0))


# ---------------------------------------------------------------- サブ武器
func can_sub() -> bool:
	var id := Game.sub_equipped
	if Game.sub_level(id) <= 0 or _cool > 0.0 or player.stamina <= 0.0:
		return false
	return id != "hammer" or player.is_on_floor()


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
	player._use_stamina(info["stamina"])
	Subs.use(player, id, lv, _atk(1.0))        # 中身は subs.gd


# ---------------------------------------------------------------- 魔法
func can_spell() -> bool:
	var id := Game.current_spell()
	if id == "":
		return false
	if Game.mp < float(Game.SPELLS[id]["mp"]):
		Game.sfx("ui", -6.0)
		return false
	return true


## 魔法を使う（主人公が腕をふった瞬間に呼ばれる）
func fire_spell() -> void:
	var id := Game.current_spell()
	if id == "":
		return
	var info: Dictionary = Game.SPELLS[id]
	if Game.mp < float(info["mp"]):
		return
	Game.mp -= float(info["mp"])
	# 中身は spells.gd（装備の「魔法の力」もここでかける）
	Spells.cast(player, id, _atk(1.0) * (1.0 + Game.equip("magic")))


## バリアが攻撃を受け止める。受け止めたら true
func absorb_hit() -> bool:
	if barrier <= 0.0:
		return false
	barrier = 0.0
	Spells.shatter(player)       # 割れて、まわりの敵をはじく
	return true
