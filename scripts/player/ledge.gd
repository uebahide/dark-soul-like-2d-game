class_name Ledge
## 崖の端につかまって、よじ登る。空中で、壁のほうへ進みながら 端が手の高さに来ると つかまる。
## つかまっている間：壁のほうへ進む・↑・ジャンプ＝登る、↓・反対へ進む＝はなす
##
## 板・木の枝・動く床など、うすい足場の端にも つかまれる（find_board。ユーザー 2027-01-02「こういう板とか全ての端っこにしがみついて登れるように」）
##
## 絵は tools/art3d/anims.py の hang（2コマ）と climb（12コマ）。PATH は その絵と同じ表（変えるときは 両方）
## つかまれないようにしたい所：グループ「no_ledge」に入れた Area2D（層は 何でもよい）を かぶせる

const M := 22.45                ## 絵の 1m が、ゲームの何ドットか
const CLIMB_T := 0.66           ## 登る長さ（秒）
const HANG_MIN := 0.14          ## つかまってから登り始めるまでの、いちばん短い間（秒）
const REACH := 14.0             ## 壁まで これより近いと つかまる（ドット）
const REACH_BACK := 34.0        ## 落ちながら 崖のほうへ ふり向いた時は、これだけ離れていても 手をのばして つかまる
const LOW := 12.0               ## 手より これだけ下の端まで つかまる（ドット）
const LOW_BACK := 30.0          ## ふり向いた時・落ちている時
const PATH := [[0.0, -0.32, -1.74], [0.10, -0.32, -1.66], [0.28, -0.24, -0.98], [0.42, -0.02, -0.50], [0.56, 0.26, -0.10], [CLIMB_T, 0.36, 0.0]]      ## [時刻, 角から前へ何m, 角から上へ何m]


## 登っている時刻 t の足もとの場所（崖の角から見て。dir＝壁の向き）
static func at(t: float, dir: int) -> Vector2:
	for i in range(1, PATH.size()):
		var a: Array = PATH[i - 1]
		var b: Array = PATH[i]
		if t <= b[0]:
			var u := clampf((t - a[0]) / (b[0] - a[0]), 0.0, 1.0)
			u = u * u * (3.0 - 2.0 * u)
			return Vector2(lerpf(a[1], b[1], u) * dir, -lerpf(a[2], b[2], u)) * M
	return Vector2(PATH[-1][1] * dir, -PATH[-1][2]) * M


## つかめる端があれば、その角の場所を返す。無ければ Vector2.INF。back＝落ちながら ふり向いた（遠く・低い端まで手がとどく）
static func find(p: Player, dir: int, back := false) -> Vector2:
	var space := p.get_world_2d().direct_space_state
	var feet := p.global_position
	var hand: float = -PATH[0][2] * M         # 手の高さ
	var low := LOW_BACK if back else (LOW + 8.0 if p.velocity.y > 90.0 else LOW)
	# 手の下に壁があるか（地面のタイルだけ。とびら・動く物は つかまない）
	var side := {}
	for h: float in [7.0, 16.0, low + 2.0]:
		side = _ray(space, feet + Vector2(0, -hand + h), Vector2(dir * (5.0 + (REACH_BACK if back else REACH)), 0))
		if not side.is_empty():
			break
	if side.is_empty() or not side["collider"] is TileMapLayer or absf(side["normal"].y) > 0.3:
		return Vector2.INF
	# その壁の上の面
	var from := Vector2(side["position"].x + dir * 3.0, feet.y - hand - 11.0)
	var point := PhysicsPointQueryParameters2D.new()
	point.position = from
	point.collision_mask = 1
	if not space.intersect_point(point, 1).is_empty():
		return Vector2.INF
	var top := _ray(space, from, Vector2(0, 11.0 + low))
	if top.is_empty() or not top["collider"] is TileMapLayer or top["normal"].y > -0.9:
		return Vector2.INF
	var corner := Vector2(side["position"].x, top["position"].y)
	return corner if _free(space, feet, corner, dir) else Vector2.INF


const THICK := 26.0             ## これより うすい物を「板」とみなす（とびらや壁は つかまない）
const INSIDE := 9.0             ## 板の下に これだけ入っていても、端に手がとどく

## うすい足場の端。{"corner": 角, "body": その足場}。無ければ 空
static func find_board(p: Player, dir: int, back := false) -> Dictionary:
	var space := p.get_world_2d().direct_space_state
	var feet := p.global_position
	var high: float = feet.y + PATH[0][2] * M - 11.0
	var deep := 11.0 + (LOW_BACK if back else (LOW + 8.0 if p.velocity.y > 90.0 else LOW))
	# 前のほうへ、上の面をさがす
	var hit := {}
	var x := 0.0
	var far := 5.0 + (REACH_BACK if back else REACH)
	while x <= far:
		hit = _ray(space, Vector2(feet.x + dir * x, high), Vector2(0, deep), 9)
		if not hit.is_empty():
			break
		x += 2.0
	if hit.is_empty() or hit["normal"].y > -0.9:
		return {}
	# 手前へ もどって、端をさがす
	var y: float = hit["position"].y
	var body: Object = hit["collider"]
	var edge := x
	while true:
		var h := _ray(space, Vector2(feet.x + dir * (edge - 1.0), high), Vector2(0, deep), 9)
		if h.is_empty() or absf(h["position"].y - y) > 3.0:
			break
		edge -= 1.0
		if edge < -INSIDE:
			return {}           # 板の まん中の下
	var corner := Vector2(feet.x + dir * edge, y)
	# うすいか（厚い物は 崖か とびら）
	var point := PhysicsPointQueryParameters2D.new()
	point.position = corner + Vector2(dir * 3.0, THICK)
	point.collision_mask = 1
	if not space.intersect_point(point, 1).is_empty():
		return {}
	point.position = Vector2(corner.x + dir * 3.0, high)
	if not space.intersect_point(point, 1).is_empty():
		return {}
	return {"corner": corner, "body": body} if _free(space, feet, corner, dir) else {}


## つかまっている板が まだそこにあるか（こわれる板・動く床）
static func still_there(p: Player, corner: Vector2, dir: int) -> bool:
	return not _ray(p.get_world_2d().direct_space_state, corner + Vector2(dir * 3.0, -5.0), Vector2(0, 11.0), 9).is_empty()


## そこに ぶら下がって、上に立てるか
static func _free(space: PhysicsDirectSpaceState2D, feet: Vector2, corner: Vector2, dir: int) -> bool:
	# すぐ下が地面なら つかまらない（低い段は ふつうに とび乗れる）
	if not _ray(space, feet, Vector2(0, 9.0), 9).is_empty():
		return false
	# ぶら下がる場所に 体が入るか（足が地面に うまらないか）
	var hang := corner + at(0.0, dir)
	if not _ray(space, hang + Vector2(0, -20), Vector2(0, 21.0)).is_empty():
		return false
	# 上に立てる広さがあるか
	var box := RectangleShape2D.new()
	box.size = Vector2(9, 25)
	var room := PhysicsShapeQueryParameters2D.new()
	room.shape = box
	room.collision_mask = 1
	room.transform = Transform2D(0.0, corner + at(CLIMB_T, dir) + Vector2(0, -14))
	if not space.intersect_shape(room, 1).is_empty():
		return false
	var point := PhysicsPointQueryParameters2D.new()
	point.position = corner
	point.collision_mask = 0xFFFFFFFF
	point.collide_with_areas = true
	point.collide_with_bodies = false
	for hit in space.intersect_point(point, 16):
		if hit["collider"].is_in_group("no_ledge"):
			return false
	return true


static func _ray(space: PhysicsDirectSpaceState2D, from: Vector2, way: Vector2, mask := 1) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + way, mask))
