class_name TerrainShade
## リアルな地形（assets/shaders/terrain.gdshader）の影を作る。ステージが始まるときに level.gd が1回だけ呼ぶ。
## 石の中へ入るほど暗く、部屋のすみと天井ぎわも少し暗くする。マスをエディタで直しても、影は自動で合う。

const ROCK := [1.0, 0.98, 0.60, 0.34, 0.20, 0.12]      # 表面からの深さ → 地面の明るさ
const WALL := [0.42, 0.60, 0.80, 0.93, 1.0]            # 近くの石からの距離 → 奥の壁の明るさ


static func apply(level: Node2D, ground: TileMapLayer) -> void:
	var mat := ground.material as ShaderMaterial
	if mat == null or ground.tile_set == null:
		return
	var used := ground.get_used_rect().grow(1)
	var w := used.size.x
	var h := used.size.y
	var n := w * h
	var solid := PackedByteArray()
	solid.resize(n)
	for c in ground.get_used_cells():
		var at := ground.get_cell_atlas_coords(c)
		if at.x < 4 and at.y < 4:
			solid[(c.y - used.position.y) * w + c.x - used.position.x] = 1
	var rock := _distance(solid, w, h, 1, ROCK.size() - 1)
	var wall := _distance(solid, w, h, 0, WALL.size() - 1)
	var px := PackedByteArray()
	px.resize(n * 2)
	for i in n:
		px[i * 2] = int(ROCK[rock[i]] * 255.0)
		px[i * 2 + 1] = int(WALL[wall[i]] * 255.0)
	var tex := ImageTexture.create_from_image(Image.create_from_data(w, h, false, Image.FORMAT_RG8, px))
	var rect := Vector4(used.position.x * 16.0, used.position.y * 16.0, w * 16.0, h * 16.0)
	var mats := [mat]
	for n2 in level.find_children("*", "CanvasItem", true, false):
		var m := (n2 as CanvasItem).material as ShaderMaterial
		if m != null and m != mat and m.shader == mat.shader and not mats.has(m):
			mats.append(m)
	for m in mats:
		m.set_shader_parameter("shade_tex", tex)
		m.set_shader_parameter("shade_rect", rect)


## kind のマスについて、ちがう種類のマスまでの距離（最大 limit）を数える。ちがう種類のマスは 0
static func _distance(solid: PackedByteArray, w: int, h: int, kind: int, limit: int) -> PackedByteArray:
	var d := PackedByteArray()
	d.resize(w * h)
	for i in w * h:
		d[i] = limit if solid[i] == kind else 0
	for y in range(1, h):
		for x in range(1, w - 1):
			var i := y * w + x
			if d[i] > 0:
				d[i] = mini(d[i], mini(mini(d[i - 1], d[i - w]), mini(d[i - w - 1], d[i - w + 1])) + 1)
	for y in range(h - 2, -1, -1):
		for x in range(w - 2, 0, -1):
			var i := y * w + x
			if d[i] > 0:
				d[i] = mini(d[i], mini(mini(d[i + 1], d[i + w]), mini(d[i + w + 1], d[i + w - 1])) + 1)
	return d
