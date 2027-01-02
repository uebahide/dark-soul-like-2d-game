class_name GuardFx
extends Node2D
## 防御のバリア：盾を構えている間だけ、体の前に出る光の膜（後ろは守れないことが分かる）。
## 体力（スタミナ）が減ると 青 → 黄 → 赤 と色が変わって うすくなり、切れると割れて飛びちる。
## Player が show_up・hit・shatter を呼ぶ。大きさを変えたいとき：下の R・SPAN・MID

const MID := Vector2(0, -21)     ## 膜の円の中心（足もとから）
const R := Vector2(25.0, 29.0)   ## 円の大きさ（横・たて）
const SPAN := 1.12               ## 上下に広がる角度（ラジアン）。大きくすると 背中のほうまで回りこむ
const FULL := Color(0.42, 0.72, 1.0)
const HALF := Color(1.0, 0.80, 0.32)
const LOW := Color(1.0, 0.30, 0.20)

var ratio := 1.0                 ## 残りの体力（0〜1）
var _on := 0.0                   # 出ぐあい
var _want := false
var _t := 0.0
var _hit := 0.0                  # 受けた時の光
var _hit_y := 0.0
var _shards: Array = []          # 割れた かけら [場所, 速さ, 角度, 回る速さ, 大きさ]
var _shard_t := 0.0


func _ready() -> void:
	z_index = 5
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m


func show_up(on: bool) -> void:
	_want = on


## 攻撃を受け止めた：膜が白く光って、波が広がる
func hit() -> void:
	_hit = 1.0
	_hit_y = randf_range(-0.35, 0.35)


## 体力が切れて割れる
func shatter() -> void:
	_want = false
	_on = 0.0
	_shard_t = 0.6
	_shards.clear()
	for i in 16:
		var a := lerpf(-SPAN, SPAN, (i + 0.5) / 16.0)
		_shards.append([MID + Vector2(cos(a), sin(a)) * R, Vector2(cos(a) * randf_range(50, 130), sin(a) * 70.0 - randf_range(10, 60)), randf() * TAU, randf_range(-9, 9), randf_range(2.5, 5.0)])


func _process(delta: float) -> void:
	_t += delta
	_on = move_toward(_on, 1.0 if _want else 0.0, delta * (9.0 if _want else 7.0))
	_hit = maxf(0.0, _hit - delta * 3.6)
	if _shard_t > 0.0:
		_shard_t -= delta
		for s in _shards:
			s[0] += s[1] * delta
			s[1].y += 300.0 * delta
			s[2] += s[3] * delta
	visible = _on > 0.0 or _shard_t > 0.0
	if visible:
		queue_redraw()


func _color() -> Color:
	return LOW.lerp(HALF, clampf(ratio / 0.45, 0.0, 1.0)) if ratio < 0.45 else HALF.lerp(FULL, clampf((ratio - 0.45) / 0.25, 0.0, 1.0))


func _draw() -> void:
	if _on > 0.0:
		_film()
	if _shard_t > 0.0:
		var a := clampf(_shard_t / 0.4, 0.0, 1.0)
		for s in _shards:
			var p := PackedVector2Array()
			for k in 3:
				p.append(s[0] + Vector2.from_angle(s[2] + k * TAU / 3.0) * s[4] * (0.55 if k == 1 else 1.0))
			draw_colored_polygon(p, Color(1.0, 0.45, 0.30, 0.75 * a))
			draw_line(p[0], p[1], Color(1.0, 0.85, 0.7, a), 0.8)


func _film() -> void:
	var col := _color()
	var low := ratio < 0.3
	var blink := 0.62 + 0.38 * sin(_t * 26.0) if low else 1.0       # 切れそうな時は ちかちかする
	var k := ease(_on, 0.5)
	var a := k * blink * (0.55 + 0.45 * clampf(ratio * 1.6, 0.0, 1.0))
	var n := 22
	var outer := PackedVector2Array()
	var size := R * (0.72 + 0.28 * k) * (1.0 + 0.05 * _hit)
	for i in n + 1:
		var ang := lerpf(-SPAN, SPAN, float(i) / n)
		outer.append(MID + Vector2(cos(ang), sin(ang)) * size)
	# 膜：ふちが明るく、内側へ うすく消える
	for i in n:
		var f0 := _fade(float(i) / n)
		var f1 := _fade(float(i + 1) / n)
		var in0 := MID + (outer[i] - MID) * Vector2(0.52, 0.94)
		var in1 := MID + (outer[i + 1] - MID) * Vector2(0.52, 0.94)
		var c0 := Color(col, (0.42 + 0.45 * _hit) * a * f0)
		var c1 := Color(col, (0.42 + 0.45 * _hit) * a * f1)
		draw_polygon(PackedVector2Array([outer[i], outer[i + 1], in1, in0]), PackedColorArray([c0, c1, Color(col, 0.0), Color(col, 0.0)]))
		# ふちの線
		draw_line(outer[i], outer[i + 1], Color(col, 0.35 * a * f0), 3.4, true)
		draw_line(outer[i], outer[i + 1], Color(col.lightened(0.55), 0.95 * a * f0), 1.1, true)
	# 膜の上を流れる光
	for j in 3:
		var u := fposmod(_t * 0.55 + j / 3.0, 1.0)
		var ang := lerpf(-SPAN, SPAN, u)
		var at := MID + Vector2(cos(ang), sin(ang)) * size * Vector2(0.9, 1.0)
		draw_circle(at, 2.2, Color(col.lightened(0.5), 0.5 * a * _fade(u)))
		draw_circle(at, 1.0, Color(1, 1, 1, 0.8 * a * _fade(u)))
	# 受けた所から 波が広がる
	if _hit > 0.0:
		var at := MID + Vector2(cos(_hit_y), sin(_hit_y)) * size
		var p := 1.0 - _hit
		draw_circle(at, 9.0 * (1.0 - p * 0.5), Color(1, 1, 1, 0.55 * _hit))
		draw_arc(at, 4.0 + p * 20.0, PI * 0.5, PI * 1.5, 18, Color(col.lightened(0.6), _hit), 1.6, true)


func _fade(u: float) -> float:
	return clampf(sin(u * PI) * 1.9, 0.0, 1.0)
