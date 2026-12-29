class_name PlayerTools
extends Node2D
## サブ武器（G）と魔法（F）の中身。主人公（player.gd）の子として自動で作られる。
## 一覧・説明・値段は scripts/core/game.gd の SUBWEAPONS と SPELLS。
## 飛ぶ物は player_shot.gd、すぐ消える見た目は player_fx.gd。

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
				p.reflect(2.5 if Game.sub_level("mirror") >= 3 else 1.5)
				Game.sfx("clang", -2.0)
				PlayerFx.make(player.get_parent(), p.global_position, "sparkle", {"color": Color(0.8, 0.95, 1.0), "size": 10.0})
	queue_redraw()


func _draw() -> void:
	if barrier > 0.0:
		var a := 0.35 + 0.2 * sin(Time.get_ticks_msec() * 0.006)
		if barrier < 3.0:
			a *= 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.03)   # 切れる前は ちらつく
		draw_arc(Vector2(0, -15), 19.0, 0.0, TAU, 24, Color(0.55, 0.8, 1.0, a), 2.0)
		draw_circle(Vector2(0, -15), 18.0, Color(0.55, 0.8, 1.0, a * 0.2))


# ---------------------------------------------------------------- サブ武器
func can_sub() -> bool:
	var id := Game.sub_equipped
	if Game.sub_level(id) <= 0 or _cool > 0.0 or player.stamina <= 0.0:
		return false
	return id != "hammer" or player.is_on_floor()


func _atk(power: float) -> float:
	return player.base_damage * power * Game.damage_mult()


func _muzzle() -> Vector2:
	return player.global_position + Vector2(player.facing * 14.0, -16.0)


func _shoot(kind: String, velocity: Vector2, damage: float, opts := {}, offset := Vector2.ZERO) -> PlayerShot:
	return PlayerShot.make(player.get_parent(), _muzzle() + offset, kind, velocity, damage, opts)


## サブ武器を使う（主人公が腕をふった瞬間に呼ばれる）
func fire_sub() -> void:
	var id := Game.sub_equipped
	var lv := Game.sub_level(id)
	if lv <= 0:
		return
	var info: Dictionary = Game.SUBWEAPONS[id]
	var f := float(player.facing)
	var dmg := _atk(info["power"])
	_cool = info["cool"]
	player._use_stamina(info["stamina"])
	match id:
		"bow":
			var fire := lv >= 3
			var opts := {"tags": ["arrow", "fire"] if fire else ["arrow"], "life": 1.1}
			_shoot("arrow", Vector2(f * 330.0, 0), dmg * (1.5 if fire else 1.0), opts)
			if lv >= 2:
				_shoot("arrow", Vector2(f * 330.0, 0), dmg * (1.5 if fire else 1.0), opts, Vector2(-f * 10.0, -5.0))
			Game.sfx("arrow", -2.0)
		"boomerang":
			_shoot("boomerang", Vector2(f * 250.0, 0), dmg * (1.6 if lv >= 3 else 1.0),
				{"tags": ["arrow", "knife"], "life": 3.0, "pierce": 99, "out_time": 0.55 if lv >= 2 else 0.38, "owner_node": player})
			Game.sfx("swing", -2.0)
		"whip":
			var reach := 84.0 if lv >= 2 else 64.0
			_melee(Vector2(reach, 16.0), 6.0, dmg * (1.5 if lv >= 3 else 1.0), ["knife"], 1.0, 70.0)
			PlayerFx.make(player.get_parent(), _muzzle() + Vector2(-f * 8.0, 0), "whip", {"to": Vector2(f * reach, 0), "life": 0.18})
			Game.sfx("swing", 0.0)
		"gun":
			if lv >= 2:
				_cool = 0.8
			_shoot("bullet", Vector2(f * 620.0, 0), dmg, {"tags": ["arrow", "gun"], "life": 0.6, "pierce": 3 if lv >= 3 else 1, "poise": 2.0, "knock": 120.0})
			PlayerFx.make(player.get_parent(), _muzzle(), "boom", {"size": 7.0, "life": 0.1, "color": Color(1.0, 0.9, 0.5)})
			Game.sfx("slam", -3.0)
			player.shake(2.0)
		"hookshot":
			_hook([120.0, 165.0, 210.0][lv - 1], dmg)
		"bomb":
			_shoot("bomb", Vector2(f * 150.0, -190.0), dmg * (1.5 if lv >= 3 else 1.0),
				{"tags": ["bomb", "fire"], "life": 1.2, "grav": 560.0, "radius": 46.0 if lv >= 2 else 34.0})
			Game.sfx("swing", -4.0)
		"knife":
			var d2 := dmg * (1.6 if lv >= 3 else 1.0)
			_shoot("knife", Vector2(f * 380.0, 0), d2, {"tags": ["knife", "arrow"], "life": 0.7})
			if lv >= 2:
				_shoot("knife", Vector2(f * 370.0, -70.0), d2, {"tags": ["knife", "arrow"], "life": 0.7})
				_shoot("knife", Vector2(f * 370.0, 70.0), d2, {"tags": ["knife", "arrow"], "life": 0.7})
			Game.sfx("arrow", -6.0)
		"torch":
			var len := 50.0 if lv >= 2 else 36.0
			_melee(Vector2(len, 34.0), 4.0, dmg * (1.6 if lv >= 3 else 1.0), ["fire"], 0.5, 40.0)
			PlayerFx.make(player.get_parent(), _muzzle() + Vector2(-f * 6.0, 2.0), "flame", {"to": Vector2(f * len, -4.0), "size": 16.0 if lv >= 2 else 12.0, "life": 0.3})
			Game.sfx("swing_heavy", -4.0)
		"hammer":
			var wide := 64.0 if lv >= 3 else 38.0
			_melee(Vector2(wide, 40.0), 2.0, dmg * (1.35 if lv >= 2 else 1.0), ["hammer", "bomb"], 4.0, 140.0)
			PlayerFx.make(player.get_parent(), player.global_position + Vector2(f * (10.0 + wide * 0.5), 0), "smash", {"size": wide * 0.6, "life": 0.25})
			Game.sfx("slam", 0.0)
			Game.hitstop(0.06)
			player.shake(5.0)
		"mirror":
			_mirror_t = 1.1 if lv >= 2 else 0.6
			var fx := PlayerFx.make(player.get_parent(), _muzzle(), "mirror", {"size": 15.0, "life": _mirror_t, "follow": player, "follow_offset": Vector2(f * 8.0, -16.0), "anchor": Vector2.ZERO})
			fx.scale.x = f
			Game.sfx("clang", -8.0)


## 前の四角の中にいる相手を打つ（むち・たいまつ・ハンマー）
func _melee(box: Vector2, gap: float, dmg: float, tags: Array, poise: float, knock: float) -> void:
	var space := player.get_world_2d().direct_space_state
	var q := PhysicsShapeQueryParameters2D.new()
	var r := RectangleShape2D.new()
	r.size = box
	q.shape = r
	q.transform = Transform2D(0.0, player.global_position + Vector2(player.facing * (gap + box.x * 0.5), -4.0 - box.y * 0.5))
	q.collision_mask = 5
	var hit_any := false
	for hit in space.intersect_shape(q, 24):
		var body: Object = hit["collider"]
		for t in tags:
			if body.has_method(t + "_hit"):
				body.call(t + "_hit")
		if body.has_method("take_hit") and body.take_hit(dmg, player.global_position.x, poise, knock):
			hit_any = true
	if hit_any:
		Game.sfx("hit", -3.0)


## フックショット：まっすぐ（ジャンプを押していれば ななめ上へ）のばし、かべに当たれば そこへ飛ぶ
func _hook(length: float, dmg: float) -> void:
	var dir := Vector2(player.facing, 0)
	if Input.is_action_pressed("jump"):
		dir = Vector2(player.facing, -1).normalized()
	var from := player.global_position + Vector2(0, -16)
	var q := PhysicsRayQueryParameters2D.create(from, from + dir * length, 1 | 4 | 8)
	q.exclude = [player.get_rid()]
	var hit := player.get_world_2d().direct_space_state.intersect_ray(q)
	Game.sfx("arrow", 0.0)
	if hit.is_empty():
		PlayerFx.make(player.get_parent(), from, "chain", {"to": dir * length, "life": 0.15})
		return
	var body: Object = hit["collider"]
	var point: Vector2 = hit["position"]
	if body.has_method("hook_hit"):
		body.call("hook_hit")
	if body is CharacterBody2D and body.has_method("take_hit"):
		body.take_hit(dmg, player.global_position.x, 1.5, -80.0)   # 敵は こちらへ引きよせる
		PlayerFx.make(player.get_parent(), from, "chain", {"to": point - from, "life": 0.15})
		Game.sfx("hit", -3.0)
		return
	PlayerFx.make(player.get_parent(), from, "chain", {"life": 0.7, "follow": player, "follow_offset": Vector2(0, -16), "anchor": point, "to": point - from})
	player.start_hook(point)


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
	var f := float(player.facing)
	var dmg := _atk(info["power"]) * (1.0 + Game.equip("magic"))    # 装備の「魔法の力」
	match id:
		"light_blade":
			if player.light_blade != null:
				var b := player.light_blade.instantiate()
				player.get_parent().add_child(b)
				b.global_position = _muzzle()
				b.launch(Vector2(f, 0), dmg)
			Game.sfx("arrow", -2.0)
		"fire_ball":
			_shoot("fire_ball", Vector2(f * 230.0, 0), dmg, {"tags": ["fire", "magic"], "life": 1.3, "radius": 26.0})
			Game.sfx("swing_heavy", -4.0)
		"ice_spear":
			_shoot("ice_spear", Vector2(f * 400.0, 0), dmg, {"tags": ["ice", "magic", "arrow"], "life": 0.9, "pierce": 4})
			Game.sfx("arrow", 0.0)
		"wind_blade":
			_shoot("wind_blade", Vector2(f * 300.0, 0), dmg, {"tags": ["wind", "magic"], "life": 0.8, "pierce": 5, "knock": 220.0, "poise": 2.0})
			Game.sfx("swing", 0.0)
		"thunder":
			var pos := player.global_position + Vector2(f * 80.0, 0)
			var best := 9999.0
			for e in get_tree().get_nodes_in_group("enemies"):
				var d: Vector2 = e.global_position - player.global_position
				if d.x * f > 0.0 and absf(d.x) < 180.0 and absf(d.y) < 90.0 and d.length() < best and e.get("hp") != null and e.hp > 0.0:
					best = d.length()
					pos = e.global_position
			PlayerFx.make(player.get_parent(), pos, "bolt", {"life": 0.28})
			PlayerShot.blast(player.get_parent(), pos + Vector2(0, -12), 26.0, dmg, ["thunder", "magic"])
			player.shake(3.0)
		"heal":
			player.hp = minf(Game.max_hp(), player.hp + Game.max_hp() * 0.3)
			player.hp_changed.emit()
			player._flash_color(Color(0.6, 1.0, 0.7), 0.7)
			PlayerFx.make(player.get_parent(), player.global_position + Vector2(0, -14), "sparkle", {"color": Color(0.6, 1.0, 0.7), "size": 18.0, "life": 0.6})
			Game.sfx("heal", -4.0, 0.0)
		"barrier":
			barrier = 20.0
			player._flash_color(Color(0.55, 0.8, 1.0), 0.6)
			Game.sfx("skill", -6.0)


## バリアが攻撃を受け止める。受け止めたら true
func absorb_hit() -> bool:
	if barrier <= 0.0:
		return false
	barrier = 0.0
	PlayerFx.make(player.get_parent(), player.global_position + Vector2(0, -15), "boom", {"size": 20.0, "color": Color(0.55, 0.8, 1.0)})
	Game.sfx("clang", -2.0)
	return true
