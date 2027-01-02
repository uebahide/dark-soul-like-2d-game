class_name Subs
extends RefCounted
## たいまつだけは攻撃しない道具なので、player_tools.gd の toggle_torch にある。
## サブ武器10種の中身：動き・範囲・Lvごとの変化・音。【装備・錬成担当のファイル】
## 名前・説明・スタミナ・待ち時間・威力は scripts/core/game.gd の SUBWEAPONS。絵は sub_fx.gd、音は tools/art/sub_sounds.py。
## 威力は「剣の弱攻撃1発＝1.0」。長さは16＝1マス。

const SPEED := {"knife": 1.7, "hammer": 0.7}       ## 使う動きの速さ（書いていない物は1.0）
const AIM := ["bow", "gun", "hookshot", "mirror"]  ## 「かまえる」ポーズの物。ほかは「ふる」ポーズ
const BOW_TIME := 0.66          ## 弓の動きの長さ（秒）。絵は tools/art3d/anims.py の bow（11コマ）
const BOW_SHOT := 0.40          ## 弓の矢を放す時刻（秒）。絵の BOW_SHOT と同じにする
const BOW_HAND := Vector2(14, -32)     ## 放す時の矢の場所（弓をにぎる手）
## 弓のため：G を押したままにすると、引ききった姿のまま止まる。BOW_FULL 秒で いっぱい。はなすと飛ぶ
const BOW_HOLD := 0.345        ## ここで止まる（引ききった絵）
const BOW_FULL := 1.0
## ねらい：引いている間 ↑↓ で 矢の向きを変える（度。上が＋。ユーザー 2027-01-02）
const BOW_AIM := [-35.0, 45.0]      ## 下と上の はし
const BOW_AIM_SPEED := 70.0         ## 1秒に 何度うごくか
const BOW_WAIST := Vector2(-1, -19) ## 上半身を かたむける中心（腰。足もとから）
const BOW_ARM := Vector2(0, -33)    ## 腕と弓を 上げ下げする中心（肩。足もとから）
const BOW_LEAN := 0.35              ## ねらいの角度のうち、腰で かたむく分（残りは 肩から先。シェーダーの lean と同じ）
const BOW_LIFT := 1.6               ## 上へ向けた矢ほど 重さを ふやす（遠くへ 飛びすぎないように）
const BOW_SPEED := [290.0, 500.0]      ## 矢の速さ（ドット/秒）［ためない, いっぱい］。速いほど 遠くまで飛ぶ（平らな所で 約200 → 約370）
const BOW_RISE := [5.0, 4.0]   ## 少し上へ向けて放つ角度（度）
const BOW_FALL := 210.0        ## 矢にかかる重さ。放した時から ずっと かかるので、ゆるい弓なりに飛ぶ
const BOW_POWER := 1.0         ## いっぱいに ためた時に増える威力（1.0＝2倍）
const KNIFE_MAX := 5            ## 敵に刺さるナイフの最大の数
const KNIFE_BURST := 0.35       ## 剣で斬ったとき、刺さったナイフ1本ごとに増える威力

## 道具を持つ手の位置（足もとから。主人公の絵 tools/art/hero.py の aim・throw に合わせてある）
const HAND_AIM := Vector2(14, -33)
const HAND_THROW := [Vector2(-10, -33), Vector2(-11, -34), Vector2(-11, -36), Vector2(5, -39), Vector2(14, -37), Vector2(22, -22)]   # コマごと
const HAND_THROW_L := [Vector2(-15, -31), Vector2(-14, -34), Vector2(-12, -35), Vector2(-1, -37), Vector2(9, -35), Vector2(22, -22)]   # 左向きの絵での位置（数字は右向きと同じ向き）
## 弾が出る高さ。手は小さい敵の頭より高いので、弾の当たりは下へ 広げてある（BOX は 中心のずれ）
const SHOT := Vector2(22, -28)
const BOX := Vector2(0, 6)

static var _using := ""         # いま使っているサブ武器（魔法を使っているときは ""）


static func sound(id: String, part: String, volume := -3.0) -> void:
	Game.sfx("sub_%s_%s" % [id, part], volume, 0.05)


## いまの道具（魔法も）の動きの長さと、物が出る時刻。player.gd の _state_attack が見る
static func use_time() -> float:
	return BOW_TIME if _using == "bow" else 0.34


static func shot_time() -> float:
	return BOW_SHOT if _using == "bow" else 0.14


static func speed() -> float:
	return SPEED.get(_using, 1.0)


## 使いはじめ（player.gd の _start_attack から）。主人公のポーズの名前を返し、手に道具を出す
static func begin(p: Player, cast_kind: String) -> String:
	_using = Game.sub_equipped if cast_kind == "sub" else ""
	if _using == "":
		p.sprite.speed_scale = 1.0
		return _pose(p, "aim", "attack2")       # 魔法：手を前に出す
	p.sprite.speed_scale = speed()
	var old := p.get_node_or_null("SubHold")
	if old != null:
		old.name = "OldHold"
		old.queue_free()
	var lv := Game.sub_level(_using)
	if _using == "bow" and p.sprite.sprite_frames.has_animation("bow"):      # 弓は主人公の絵に入っている
		sound("bow", "draw", -6.0)
		_charge = 0.0
		_aim = 0.0
		var ar := SubFx.put(p, Vector2.ZERO, "hold_arrow", {"life": 30.0, "dir": p.facing, "arrow": Game.current_arrow(), "fire": lv >= 3})      # 種類ごとの矢を、主人公の絵の矢に かさねる
		ar.name = "SubHold"
		ar.material = null
		ar.each = _hold_arrow.bind(p)
		var path := SubFx.put(p, Vector2.ZERO, "bow_path", {"life": 30.0})      # 飛ぶ道すじの 点線
		path.top_level = true
		path.position = Vector2.ZERO
		path.scale = Vector2.ONE
		path.visible = false
		path.each = _show_path.bind(p)
		return "bow"
	var time := 0.34 / speed()
	if _using == "mirror":
		time = 0.14 + _mirror_time(lv)
	var hold := SubFx.put(p, Vector2(p.facing * HAND_AIM.x, HAND_AIM.y), "hold_" + _using, {"dir": p.facing, "life": time, "lv": lv, "fire": lv >= 3, "to": _hook_dir(1)})
	hold.name = "SubHold"
	hold.each = _follow_hand.bind(p)
	if _using == "hammer":
		sound("hammer", "use", -4.0)
	return _pose(p, "aim" if _using in AIM else "throw", "guard")


## つがえた矢の先（主人公の絵の まん中から見た場所 x, y）・角度・手から前に見えている長さ。コマごと（tools/art3d/arrows.py hold で出す）
const ARROW_AT := [[13.2, 35.3, 54.0, 13], [26.5, 11.0, 0.0, 12], [25.9, 7.8, -5.2, 12], [25.6, 8.4, -2.5, 12], [20.1, 8.8, 0.0, 7], [18.3, 8.8, 0.0, 6]]
const ARROW_AT_L := [[14.1, 35.0, 55.1, 13], [26.9, 10.9, 0.0, 12], [27.1, 7.5, -5.8, 12], [24.0, 8.9, 0.0, 10], [19.0, 9.2, 3.2, 7], [17.6, 9.0, 3.8, 6]]

static func _hold_arrow(fx: SpellFx, _delta: float, p: Player) -> void:
	var table: Array = ARROW_AT_L if p.facing < 0 else ARROW_AT
	if p.sprite.animation != "bow" or p._cast_done or p.state != Player.State.ATTACK:
		fx.queue_free()
		return
	fx.visible = p.sprite.frame < table.size()
	if fx.visible:
		var a: Array = table[p.sprite.frame]
		var mid := p.sprite.position + Vector2(0, p.sprite.offset.y)
		fx.dir = p.facing
		fx.scale.x = p.facing
		fx.position = mid + Vector2(p.facing * (a[0] - 1.0), a[1] - 3.0)
		fx.ang = deg_to_rad(a[2])
		var bend := deg_to_rad(_aim)
		fx.position = _bow_turn(p, fx.position)
		fx.ang -= bend
		fx.show_len = a[3]
		fx.power = bow_charge()


static var _charge := 0.0       # 弓をためている秒数

## 弓の ためぐあい 0〜1
static func bow_charge() -> float:
	return clampf(_charge / BOW_FULL, 0.0, 1.0) if _using == "bow" else 0.0


static var _aim := 0.0          # ねらいの向き（度。上が＋）

## 肩と腰で ねらいの向きへ回した場所（足もとから）
static func _bow_turn(p: Player, at: Vector2) -> Vector2:
	var waist := Vector2(p.facing * BOW_WAIST.x, BOW_WAIST.y)
	var arm := Vector2(p.facing * BOW_ARM.x, BOW_ARM.y)
	var turn := -deg_to_rad(_aim) * p.facing
	at = arm + (at - arm).rotated(turn * (1.0 - BOW_LEAN))
	return waist + (at - waist).rotated(turn * BOW_LEAN)


## 主人公の上半身を かたむける角度（ラジアン。左向きの絵も 中では右向きなので 同じ符号。player.gd が 毎コマ シェーダーの bend に入れる）
static func bow_bend(p: Player) -> float:
	if p.sprite.animation != "bow" or p.state != Player.State.ATTACK:
		return 0.0
	return -deg_to_rad(_aim) * (1.0 - smoothstep(BOW_SHOT + 0.1, BOW_TIME, p._t))


## 放つ時の はじめの場所（足もとから）・速さ・重さ・当たりの ずれ。飛ぶ矢と 点線の 両方が使う
static func _bow_start(p: Player, k: float) -> Dictionary:
	var way := deg_to_rad(lerpf(BOW_RISE[0], BOW_RISE[1], k) + _aim)
	return {"hand": _bow_turn(p, Vector2(p.facing * BOW_HAND.x, BOW_HAND.y)), "ang": -way,
		"vel": Vector2(p.facing * cos(way), -sin(way)) * lerpf(BOW_SPEED[0], BOW_SPEED[1], k),
		"fall": BOW_FALL * (1.0 + BOW_LIFT * maxf(0.0, sin(deg_to_rad(_aim)))),
		"box": (BOX + Vector2(0, SHOT.y - BOW_HAND.y)) * maxf(0.0, 1.0 - absf(_aim) / 20.0)}       # まっすぐの時だけ 当たりを下げる（小さい敵にも当たる）


## 当たりの ずれは、矢が落ちるにつれて なくなる（矢そのものの場所で当たる）
static func _bow_box(box: Vector2, drop: float) -> Vector2:
	return box * (1.0 - clampf(drop / 16.0, 0.0, 1.0))


## 引いている間の 点線。飛ぶ矢と同じ計算で 先を たどる
static func _show_path(fx: SpellFx, _delta: float, p: Player) -> void:
	if p.sprite.animation != "bow" or p._cast_done or p.state != Player.State.ATTACK:
		fx.queue_free()
		return
	fx.visible = _charge > 0.04
	if not fx.visible:
		return
	var s := _bow_start(p, bow_charge())
	var at: Vector2 = p.global_position + s["hand"]
	var top := at.y
	var vel: Vector2 = s["vel"]
	var pts := PackedVector2Array([at])
	var shape := RectangleShape2D.new()
	shape.size = Vector2(18, 18)
	var hit := 0                  # 1＝かべや地面、2＝敵や的
	var step := 1.0 / 60.0
	for i in 60:
		var old := at + _bow_box(s["box"], at.y - top)
		for n in 3:
			at += vel * step
			vel.y += s["fall"] * step
		var now := at + _bow_box(s["box"], at.y - top)
		for h in fx._query(shape, now, 20):
			if h["collider"].has_method("take_hit") or h["collider"].has_method("arrow_hit"):
				hit = 2
		var ray := p.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(old, now, 1))
		if hit == 0 and not ray.is_empty() and not ray["collider"] is CharacterBody2D:
			hit = 2 if ray["collider"].has_method("arrow_hit") else 1
			at += ray["position"] - now
		pts.append(at)
		if hit > 0:
			break
	fx.points = pts
	fx.hit = hit
	fx.power = bow_charge()


## 弓を引いたまま G を押している間 true（動きを ここで止める。player.gd の _state_attack から 毎コマ）
static func bow_hold(p: Player, delta: float) -> bool:
	if _using != "bow" or p._cast_done or p._t < BOW_HOLD or p.sprite.animation != "bow":
		return false
	if not Input.is_action_pressed("sub") or not p.controllable:
		if p.sprite.speed_scale == 0.0:
			p.sprite.speed_scale = 1.0
		return false
	var old := _charge
	_charge += delta
	p._t = BOW_HOLD
	_aim = clampf(_aim + Input.get_axis("ui_down", "ui_up") * BOW_AIM_SPEED * delta, BOW_AIM[0], BOW_AIM[1])
	if p._queued == "jump":       # ↑は ジャンプのキーでもあるので、引いている間は とばない
		p._take_queued()
	p.sprite.frame = 5
	p.sprite.speed_scale = 0.0
	if old < BOW_FULL and _charge >= BOW_FULL:        # いっぱいに なった合図
		sound("bow", "draw", -8.0)
		Game.sfx("ui", -4.0, 0.0)
	return true


static func _pose(p: Player, want: String, other: String) -> String:
	return want if p.sprite.sprite_frames.has_animation(want) else other


## 道具の絵を、手のコマに合わせて動かす
static func _follow_hand(fx: SpellFx, _delta: float, p: Player) -> void:
	if p.sprite.animation == "throw":
		var h: Vector2 = (HAND_THROW_L if p.facing < 0 else HAND_THROW)[mini(p.sprite.frame, HAND_THROW.size() - 1)]
		fx.position = Vector2(fx.dir * h.x, h.y)


static func _mirror_time(lv: int) -> float:
	return 0.7 if lv < 2 else 1.2


static func _hook_dir(facing: int) -> Vector2:
	return Vector2(facing, -1).normalized() if Input.is_action_pressed("jump") else Vector2(facing, 0)


## 使う（player_tools.gd の fire_sub から）。unit＝威力1.0ぶんのダメージ
static func use(p: Player, id: String, lv: int, unit: float) -> void:
	var par := p.get_parent()
	var f := p.facing
	var at := p.global_position
	var hand := at + Vector2(f * SHOT.x, SHOT.y)
	var d: float = unit * float(Game.SUBWEAPONS[id]["power"])
	if id not in ["hammer", "hookshot"]:
		sound(id, "use")
	match id:
		"bow":
			# 放した時から ゆるい弓なりに飛び、地面や かべに刺さる。遠くまで飛ぶほど強い（10マスで1.6倍）。長くためるほど 速く・遠く・強い。Lv2：2本、Lv3：火の矢
			var shot: String = Game.arrow_shot
			var k := bow_charge()
			var s := _bow_start(p, k)
			var rise: float = -s["ang"]
			var v0: Vector2 = s["vel"]
			var box: Vector2 = s["box"]
			var fall: float = s["fall"]
			hand = at + s["hand"]
			if k >= 1.0:
				p.shake(2.0)
				SubFx.put(par, hand + v0.normalized() * 12.0, "bow_burst", {"dir": f, "life": 0.28, "ang": -rise})
			for i in (2 if lv >= 2 else 1):
				var dmg := d * (0.75 if lv >= 2 else 1.0) * (1.0 + BOW_POWER * k)
				var fly := {"dist": 0.0, "ang": -rise, "top": hand.y - 7 * i}
				SubFx.put(par, hand + Vector2(0, -7 * i), "arrow", {"dir": f, "vel": v0, "life": 4.0, "delay": i * 0.07, "damage": dmg, "center": box, "area": Vector2(9, 9), "solid": true, "pierce": 1, "fire": lv >= 3, "arrow": shot, "power": k, "ang": -rise,
					"tags": ["arrow", "fire"] if lv >= 3 else ["arrow"], "poise": 1.0 + k, "knock": 70.0 + 70.0 * k, "on_hit": _bow_hit.bind(unit, lv),
					"each": func(fx: SpellFx, delta: float) -> void:
						fly["dist"] += absf(fx.vel.x) * delta
						fx.vel.y += fall * delta
						fly["ang"] = atan2(fx.vel.y, absf(fx.vel.x))
						fx.ang = fly["ang"]
						fx.center = _bow_box(box, fx.global_position.y - fly["top"])
						fx.damage = dmg * (1.0 + 0.6 * minf(fly["dist"] / 160.0, 1.0)),
					"on_end": func(pos: Vector2) -> void:
						var way := Vector2(f * cos(fly["ang"]), sin(fly["ang"]))
						var ray := PhysicsRayQueryParameters2D.create(pos - way * 6.0, pos + way * 16.0, 1)
						var hit := p.get_world_2d().direct_space_state.intersect_ray(ray)
						if not hit.is_empty():       # かべ・地面に刺さって、しばらく残る
							var stuck := SubFx.put(par, hit["position"] + way * 1.0, "arrow_stuck", {"dir": f, "life": 5.0, "arrow": shot, "ang": fly["ang"]})
							stuck.z_index = 1
							sound("bow", "hit", -12.0)})
		"boomerang":
			# 行きと帰りで当たる。Lv2：先でしばらく回る、Lv3：2枚
			for i in (2 if lv >= 3 else 1):
				var way := {"out": 0.42, "stay": 0.45 if lv >= 2 else 0.0, "back": false, "rise": -70.0 * i, "carry": []}
				SubFx.put(par, hand, "boomerang", {"dir": f, "vel": Vector2(f * 270.0, way["rise"]), "life": 4.0, "damage": d * (0.8 if lv >= 3 else 1.0), "center": Vector2(0, 5), "area": Vector2(12, 11), "again": 0.14 if lv >= 2 else 0.3, "times": 3 if lv >= 2 else 1,
					"tags": ["arrow", "knife"], "poise": 0.7, "knock": 30.0, "each": _boomerang_step.bind(p, way, f), "on_hit": _simple_hit.bind("boomerang")})
		"whip":
			_whip(p, lv, d, unit)
		"gun":
			SubFx.put(par, hand + Vector2(f * 16, -4), "bullet", {"dir": f, "vel": Vector2(f * 720.0, 0), "life": 0.55, "damage": d, "center": BOX + Vector2(0, 3), "area": Vector2(9, 9), "solid": true, "pierce": 4 if lv >= 3 else 1,
				"tags": ["arrow", "gun"], "poise": 2.5, "knock": 210.0, "on_hit": _simple_hit.bind("gun")})
			SubFx.put(par, hand + Vector2(f * 16, -6), "muzzle", {"dir": f, "life": 0.13})
			SubFx.put(par, hand + Vector2(f * 16, -7), "smoke", {"dir": f, "life": 0.7})
			var shell := SubFx.put(par, hand + Vector2(0, -5), "shell", {"dir": -f, "vel": Vector2(-f * 70.0, -120.0), "life": 0.6})
			shell.each = func(fx: SpellFx, delta: float) -> void: fx.vel.y += 480.0 * delta
			p.velocity.x = -f * 130.0          # 反動
			p.shake(4.0)
		"hookshot":
			_hook(p, [120.0, 165.0, 210.0][lv - 1], d)
		"bomb":
			_throw_bomb(par, hand, Vector2(f * 170.0, -60.0), 0.95, d, 40.0 if lv < 2 else 56.0, lv, unit)
		"knife":
			for i in (3 if lv >= 2 else 1):
				SubFx.put(par, hand, "knife", {"dir": f, "vel": Vector2(f * 430.0, [0, -60, 60][i]), "life": 0.6, "damage": d * (0.7 if lv >= 2 else 1.0), "center": BOX, "area": Vector2(8, 9), "solid": true, "pierce": 1, "lv": lv,
					"tags": ["knife", "arrow"], "poise": 0.4, "knock": 20.0, "on_hit": _knife_hit.bind(unit, lv)})
		"hammer":
			_smash(p, lv, d, unit)
		"mirror":
			p.tools._mirror_t = _mirror_time(lv)
			SubFx.put(par, hand + Vector2(f * 2, 2), "flash", {"dir": f, "life": 0.25, "damage": d, "area": Vector2(32, 24), "center": Vector2(32, 0), "poise": 2.5, "knock": 60.0, "on_hit": _simple_hit.bind("mirror")})


# ---------------------------------------------------------------- 当たったときの効果
static func _simple_hit(e: Enemy, id: String) -> void:
	SubFx.put(e.get_parent(), WeaponTraits.center(e), {"gun": "bullet_hit"}.get(id, id + "_hit"), {"life": 0.32})
	sound(id, "hit", -4.0)


static func _bow_hit(e: Enemy, unit: float, lv: int) -> void:
	SubFx.put(e.get_parent(), WeaponTraits.center(e), "arrow_hit", {"life": 0.3})
	sound("bow", "hit")
	if Items.ARROWS[Game.arrow_shot].has("slow") and e.state != Enemy.State.DEAD:      # 糸の矢
		WeaponStatus.on(e).slow(Items.ARROWS[Game.arrow_shot]["slow"], 0.5)
	if lv >= 3 and e.state != Enemy.State.DEAD:
		WeaponStatus.on(e).burn(unit * 0.12)


static func _knife_hit(e: Enemy, unit: float, lv: int) -> void:
	SubFx.put(e.get_parent(), WeaponTraits.center(e), "knife_hit", {"life": 0.25})
	sound("knife", "hit", -5.0)
	if e.state == Enemy.State.DEAD:
		return
	WeaponStatus.on(e).add_knife()
	if lv >= 3:
		WeaponStatus.on(e).poison(unit * 0.05)


## 持ち上がる敵か（ボスと、とても重い敵は動かない）
static func light(e: Enemy) -> bool:
	return not e is Boss and e.poise_max < 90.0


# ---------------------------------------------------------------- むち：先の1.5マスが当たると強い
static func _whip(p: Player, lv: int, d: float, unit: float) -> void:
	var f := p.facing
	var hand := p.global_position + Vector2(f * 16.0, -24.0)
	var reach := 100.0 if lv >= 2 else 76.0
	var hit := p.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(hand, hand + Vector2(f * reach, 0), 1))
	if not hit.is_empty():
		reach = absf(hit["position"].x - hand.x) + 4.0
	SubFx.put(p, Vector2(f * 16, -24), "whip", {"dir": f, "life": 0.3, "to": Vector2(reach, 0)})
	var inner := maxf(8.0, reach - 24.0)
	# 先に「先っぽ」を調べ、当たった敵には手前の分は当てない
	var tipped := []
	SubFx.put(p.get_parent(), hand + Vector2(f * (reach - 12.0), 0), "", {"dir": f, "life": 0.1, "damage": d * 1.8, "center": Vector2(0, 4), "area": Vector2(12, 14), "tags": ["knife"], "poise": 2.5, "knock": 60.0, "on_hit": func(e: Enemy) -> void:
		tipped.append(e)
		SubFx.put(e.get_parent(), WeaponTraits.center(e), "whip_hit", {"life": 0.3, "lv": lv})
		sound("whip", "hit", 0.0)
		if lv >= 3 and e.state != Enemy.State.DEAD:
			WeaponStatus.on(e).slow(2.5, 0.4)})
	p.get_tree().create_timer(0.05, false, true).timeout.connect(func() -> void:
		if not is_instance_valid(p) or not p.is_inside_tree():
			return
		for e: Enemy in Spells._foes(p):
			var to := WeaponTraits.center(e) - hand
			if e not in tipped and to.x * f > -8.0 and to.x * f < inner and absf(to.y) < 24.0:
				if e.take_hit(d, p.global_position.x, 0.8, 50.0):
					sound("whip", "hit", -10.0))


# ---------------------------------------------------------------- ブーメラン
static func _boomerang_step(fx: SpellFx, delta: float, p: Player, way: Dictionary, f: int) -> void:
	if not is_instance_valid(p):
		fx._finish()
		return
	if not way["back"]:
		if way["out"] > 0.0:
			way["out"] -= delta
			fx.vel = Vector2(f * 270.0 * clampf(way["out"] * 6.0, 0.25, 1.0), way["rise"])
			var ray := PhysicsRayQueryParameters2D.create(fx.global_position, fx.global_position + Vector2(f * 12.0, 0), 1)
			if not fx.get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
				way["out"] = 0.0
				way["stay"] = 0.0
		elif way["stay"] > 0.0:
			way["stay"] -= delta            # その場で回って切りつづける
			fx.vel = Vector2.ZERO
		else:
			way["back"] = true
			fx._seen.clear()                # 帰りにも当たる
	else:
		var to := p.global_position + Vector2(0, -26) - fx.global_position
		if to.length() < 14.0:
			for l in way["carry"]:
				if is_instance_valid(l):
					l.carry(p.global_position + Vector2(0, -4))      # このあと足もとに落ちる
			fx._finish()
			return
		fx.vel = to.normalized() * 300.0
	# 落とし物を運ぶ
	for l in fx.get_tree().get_nodes_in_group("loot"):
		if l not in way["carry"] and (l.global_position + Vector2(0, -14)).distance_to(fx.global_position) < 24.0:
			way["carry"].append(l)
	for l in way["carry"]:
		if is_instance_valid(l):
			l.carry(fx.global_position + Vector2(0, 8))


# ---------------------------------------------------------------- ばくだん：はねて転がり、敵にふれるか時間で ばくはつ
static func _throw_bomb(par: Node, from: Vector2, vel: Vector2, fuse: float, d: float, r: float, lv: int, unit: float) -> void:
	SubFx.put(par, from, "bomb", {"vel": vel, "life": fuse, "lv": lv, "each": _bomb_step, "on_end": _boom.bind(par, d, r, lv, unit)})


static func _bomb_step(fx: SpellFx, delta: float) -> void:
	var space := fx.get_world_2d().direct_space_state
	var step := fx.vel * delta
	var before := fx.global_position - step
	var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(before, fx.global_position + step.normalized() * 5.0, 1 | 8 if fx.vel.y > 0.0 else 1))
	if not hit.is_empty():
		fx.global_position = before
		var n: Vector2 = hit["normal"]
		if absf(n.y) > 0.5:
			fx.vel = Vector2(fx.vel.x * 0.65, -fx.vel.y * 0.35)
		else:
			fx.vel.x *= -0.1
	fx.vel.y += 620.0 * delta
	if fx._t > 0.08:
		for e in Spells._foes(fx):
			if WeaponTraits.center(e).distance_to(fx.global_position) < 17.0:
				fx._finish()
				return


static func _boom(at: Vector2, par: Node, d: float, r: float, lv: int, unit: float) -> void:
	SubFx.put(par, at, "boom", {"life": 0.55, "damage": d, "area": Vector2(r, r) * 0.95, "tags": ["bomb", "fire"], "poise": 3.0, "knock": 190.0, "on_hit": func(e: Enemy) -> void:
		if light(e) and e.state != Enemy.State.DEAD:
			e.velocity.y = -170.0})
	sound("bomb", "hit", 0.0 if lv < 9 else -7.0)
	var p := par.get_tree().get_first_node_in_group("player") as Player
	if p != null:
		p.shake(6.0 if lv < 9 else 2.0)
	if lv == 3:       # 小さいばくだんが3つ飛びちる（lv 9＝小さいばくだんの印）
		for i in 3:
			_throw_bomb(par, at + Vector2(0, -6), Vector2((i - 1) * 110.0, -230.0), 0.6 + i * 0.08, unit * 0.7, 26.0, 9, unit)


# ---------------------------------------------------------------- ハンマー：地面をたたく
static func _smash(p: Player, lv: int, d: float, unit: float) -> void:
	var f := p.facing
	var par := p.get_parent()
	var at := _floor(p, p.global_position + Vector2(f * 40.0, -10), 26.0, p.global_position + Vector2(f * 40.0, 0))
	SubFx.put(par, at, "smash", {"dir": f, "life": 0.45, "damage": d, "area": Vector2(30, 23), "center": Vector2(-6, -22), "tags": ["hammer", "bomb"], "poise": 4.0, "knock": 60.0, "on_hit": func(e: Enemy) -> void:
		if light(e) and e.state != Enemy.State.DEAD:
			e.velocity.y = -230.0})       # 軽い敵は打ち上がる
	sound("hammer", "hit", 0.0)
	Game.hitstop(0.07)
	p.shake(7.0)
	if lv >= 2:       # しょうげき波が左右に走る
		for side in [1, -1]:
			SubFx.put(par, at + Vector2(side * 14, 0), "shock", {"dir": side, "vel": Vector2(side * 200.0, 0), "life": 0.42, "damage": unit * 0.6, "area": Vector2(9, 9), "center": Vector2(0, -10), "solid": true, "poise": 1.0, "knock": 120.0, "each": _ground_step})
	if lv >= 3:       # 岩のとげが前へ走る
		for i in 4:
			var x := f * (38.0 + i * 20.0)
			var g := _floor(p, at + Vector2(x, -12), 30.0, Vector2.INF)
			var wall := p.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(at + Vector2(0, -12), at + Vector2(x, -12), 1))
			if g == Vector2.INF or not wall.is_empty():
				break
			SubFx.put(par, g, "rock", {"dir": f, "delay": 0.08 + i * 0.07, "life": 0.5, "damage": unit * 0.8, "area": Vector2(9, 17), "center": Vector2(0, -18), "poise": 1.5, "knock": 60.0, "seed": i})


# ---------------------------------------------------------------- フックショット
## かべなら自分が飛ぶ。軽い敵は引きよせ、重い敵とボスには自分が飛びこむ
static func _hook(p: Player, length: float, d: float) -> void:
	var dir := _hook_dir(p.facing)
	var from := p.global_position + Vector2(0, -16)
	var hand := Vector2(p.facing * (HAND_AIM.x + 8), HAND_AIM.y)      # くさりの絵は手から出す
	var q := PhysicsRayQueryParameters2D.create(from, from + dir * length, 1 | 4 | 8)
	q.exclude = [p.get_rid()]
	var hit := p.get_world_2d().direct_space_state.intersect_ray(q)
	sound("hookshot", "use")
	if hit.is_empty():
		SubFx.put(p, hand, "chain", {"to": dir * (length - 18.0), "life": 0.25})
		return
	var body: Object = hit["collider"]
	var point: Vector2 = hit["position"]
	if body.has_method("hook_hit"):
		body.call("hook_hit")
	SubFx.put(p.get_parent(), point, "hook_hit", {"life": 0.3})
	sound("hookshot", "hit")
	var fly := true
	if body is Enemy:
		var e := body as Enemy
		var hurt: bool = e.take_hit(d, p.global_position.x, 2.5, 0.0)
		if light(e):
			fly = false
			if hurt and e.state != Enemy.State.DEAD:
				var gap := absf(e.global_position.x - p.global_position.x) - 24.0
				e.velocity = Vector2(-p.facing * clampf(gap * 3.6, 0.0, 600.0), -70.0)
	var chain := SubFx.put(p, hand, "chain", {"to": point - p.global_position - hand, "life": 0.7 if fly else 0.3})
	chain.each = func(fx: SpellFx, _delta: float) -> void:
		if fly:
			fx.to = point - fx.global_position
			if p._hook_t <= 0.0 and fx._t > 0.1:
				fx._finish()
	if fly:
		p.start_hook(point)


# ---------------------------------------------------------------- 鏡の盾：弾をはね返した（player_tools.gd から）
static func reflected(p: Player, at: Vector2, lv: int, unit: float) -> void:
	SubFx.put(p.get_parent(), at, "mirror_hit", {"life": 0.35})
	sound("mirror", "hit", 0.0)
	if lv >= 3:       # 光の矢も3本返す
		for i in 3:
			var v := Vector2(p.facing, (i - 1) * 0.22).normalized() * 380.0
			SubFx.put(p.get_parent(), at, "beam", {"dir": p.facing, "vel": v, "life": 0.8, "damage": unit * 0.7, "area": Vector2(10, 4), "solid": true, "pierce": 2, "poise": 1.0, "knock": 60.0, "tags": ["arrow"], "on_hit": _simple_hit.bind("mirror")})


# ---------------------------------------------------------------- 道具
static func _floor(n: Node2D, from: Vector2, depth: float, other: Vector2) -> Vector2:
	return Spells._floor(n, from, depth, other)


static func _ground_step(fx: SpellFx, delta: float) -> void:
	Spells._wind_step(fx, delta)
