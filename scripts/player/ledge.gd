class_name Ledge
## 崖の端につかまって、よじ登る。空中で、壁のほうへ進みながら 端が手の高さに来ると つかまる。
## つかまっている間：壁のほうへ進む・↑・ジャンプ＝登る、↓・反対へ進む＝はなす
##
## 絵は tools/art3d/anims.py の hang（2コマ）と climb（12コマ）。PATH は その絵と同じ表（変えるときは 両方）
## つかまれないようにしたい所：グループ「no_ledge」に入れた Area2D（層は 何でもよい）を かぶせる

const M := 22.45                ## 絵の 1m が、ゲームの何ドットか
const CLIMB_T := 0.66           ## 登る長さ（秒）
const HANG_MIN := 0.14          ## つかまってから登り始めるまでの、いちばん短い間（秒）
const REACH := 10.0             ## 壁まで これより近いと つかまる（ドット）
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


## つかめる端があれば、その角の場所を返す。無ければ Vector2.INF
static func find(p: Player, dir: int) -> Vector2:
	var space := p.get_world_2d().direct_space_state
	var feet := p.global_position
	var hand: float = -PATH[0][2] * M         # 手の高さ
	# 手の少し下に壁があるか（地面のタイルだけ。とびら・動く物は つかまない）
	var side := _ray(space, feet + Vector2(0, -hand + 7.0), Vector2(dir * (5.0 + REACH), 0))
	if side.is_empty() or not side["collider"] is TileMapLayer or absf(side["normal"].y) > 0.3:
		return Vector2.INF
	# その壁の上の面
	var from := Vector2(side["position"].x + dir * 3.0, feet.y - hand - 9.0)
	var point := PhysicsPointQueryParameters2D.new()
	point.position = from
	point.collision_mask = 1
	if not space.intersect_point(point, 1).is_empty():
		return Vector2.INF
	var top := _ray(space, from, Vector2(0, 16.0))
	if top.is_empty() or not top["collider"] is TileMapLayer or top["normal"].y > -0.9:
		return Vector2.INF
	var corner := Vector2(side["position"].x, top["position"].y)
	# すぐ下が地面なら つかまらない（低い段は ふつうに とび乗れる）
	if not _ray(space, feet, Vector2(0, 9.0)).is_empty():
		return Vector2.INF
	# 上に立てる広さがあるか
	var box := RectangleShape2D.new()
	box.size = Vector2(9, 25)
	var room := PhysicsShapeQueryParameters2D.new()
	room.shape = box
	room.collision_mask = 1
	room.transform = Transform2D(0.0, corner + at(CLIMB_T, dir) + Vector2(0, -14))
	if not space.intersect_shape(room, 1).is_empty():
		return Vector2.INF
	point.position = corner
	point.collision_mask = 0xFFFFFFFF
	point.collide_with_areas = true
	point.collide_with_bodies = false
	for hit in space.intersect_point(point, 16):
		if hit["collider"].is_in_group("no_ledge"):
			return Vector2.INF
	return corner


static func _ray(space: PhysicsDirectSpaceState2D, from: Vector2, way: Vector2) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + way, 1))
