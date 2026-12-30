class_name HealGlow
extends Node2D
## 回復びんを飲んだときの演出。見た目だけで、当たり判定は無い。
## 1) 飲んでいる間：小さな光のつぶが、まわりから胸へ集まる
## 2) 回復した瞬間（player.gd が burst() を呼ぶ）：足もとに光の輪が広がり、光の柱が立ちのぼって、
##    光のつぶが体のまわりを回りながら上がる。その間、主人公の体も金色に光る
## player.gd が、飲み始めに主人公の子として1つ置く。飲むのを止められたら（攻撃を受けた等）すぐ消える。
## 色や長さは、下の定数を直す。

const GATHER := 0.7                           ## 飲んでいる間の長さの上限（burst が来なければ ここで消える）
const LIFE := 1.2                             ## 回復してから消えるまで（秒）
const BODY_GLOW := 0.9                        ## 体が光っている長さ（秒）
const C_GOLD := Color(1.0, 0.84, 0.42)        ## 光の柱・輪
const C_LEAF := Color(0.6, 1.0, 0.58)         ## いやしの光のつぶ（みどり）
const C_WHITE := Color(1.0, 0.97, 0.82)       ## つぶの芯
const CHEST := Vector2(0, -20)                ## 胸の高さ（足もとが 0）
const MOTES := 14

var _t := 0.0
var _burst := -1.0                            # burst() からの時間。-1 は まだ飲んでいる途中
var _seeds: Array = []


func _ready() -> void:
	z_index = 6
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD      # 光なので、色を足して描く
	material = m
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261230
	for i in MOTES:
		_seeds.append([rng.randf(), rng.randf(), rng.randf()])


## 回復した瞬間に呼ぶ
func burst() -> void:
	_burst = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	var p := get_parent() as Player
	if _burst < 0.0:
		# 飲み終わる前に 別の動きに変わった（攻撃を受けた等）→ 消える
		if _t >= GATHER or (p != null and p.state != Player.State.HEAL):
			queue_free()
			return
	else:
		_burst += delta
		if _burst >= LIFE:
			queue_free()
			return
		# 体も光る（はじめ強く、ゆっくり弱く。少しゆらぐ）。やられている間は光らせない
		if p != null and _burst < BODY_GLOW and p.state != Player.State.HURT and p.state != Player.State.DEAD:
			var k := _burst / BODY_GLOW
			var amount := (1.0 - k) * (0.62 + 0.12 * sin(_burst * 20.0))
			p._flash_color(C_GOLD.lerp(C_LEAF, 0.35), amount)
	queue_redraw()


func _draw() -> void:
	if _burst < 0.0:
		_draw_gather()
	else:
		_draw_burst()


## 光のつぶ1つ（十字の形。r が大きいほど 腕が長い）
func _mote(at: Vector2, r: float, color: Color, a: float) -> void:
	if a <= 0.01:
		return
	var p := at.round()
	var n := int(round(r))
	if n >= 1:
		draw_rect(Rect2(p.x - n, p.y, n * 2 + 1, 1), Color(color, a * 0.7))
		draw_rect(Rect2(p.x, p.y - n, 1, n * 2 + 1), Color(color, a * 0.7))
	draw_rect(Rect2(p.x, p.y, 1, 1), Color(C_WHITE, a))


func _draw_gather() -> void:
	var k := clampf(_t / 0.5, 0.0, 1.0)
	# まわりから胸へ、うずを巻いて集まる
	for i in 8:
		var s: Array = _seeds[i]
		var start: float = clampf((k - s[0] * 0.35) / 0.65, 0.0, 1.0)
		if start <= 0.0:
			continue
		var ang: float = TAU * (i / 8.0) + start * 2.2
		var rad: float = lerpf(26.0, 2.0, start * start)
		var at: Vector2 = CHEST + Vector2(cos(ang) * rad, sin(ang) * rad * 0.7)
		_mote(at, 1.0 if start < 0.7 else 0.0, C_GOLD.lerp(C_LEAF, s[1]), 0.35 + 0.55 * start)
	# 胸のあたりが、少しずつ明るくなる
	var g := k * k
	draw_circle(CHEST, 4.0 + 5.0 * g, Color(C_GOLD, 0.10 * g))
	draw_circle(CHEST, 2.0 + 3.0 * g, Color(C_WHITE, 0.12 * g))


func _draw_burst() -> void:
	var k := clampf(_burst / LIFE, 0.0, 1.0)
	var out := 1.0 - pow(1.0 - k, 3.0)             # はじめは速く、あとは ゆっくり
	var fade := 1.0 - k

	# 回復した瞬間の、ぱっと広がる光
	if _burst < 0.16:
		var f := 1.0 - _burst / 0.16
		draw_circle(CHEST, 10.0 + 18.0 * (1.0 - f), Color(C_WHITE, 0.30 * f))

	# 光の柱：足もとから立ちのぼる。まん中ほど明るく、上へいくほど うすい
	var top := lerpf(18.0, 62.0, out)
	var pillar := clampf(1.0 - _burst / 0.8, 0.0, 1.0)
	if pillar > 0.0:
		for ix in range(-7, 8):
			var side := 1.0 - absf(ix) / 8.0
			var h := top * (0.55 + 0.45 * side)
			for seg in 5:
				var y0 := -h * (seg / 5.0)
				var y1 := -h * ((seg + 1) / 5.0)
				var a := 0.20 * side * side * pillar * (1.0 - seg / 5.5)
				draw_rect(Rect2(ix * 2 - 1, y1, 2, y0 - y1), Color(C_GOLD, a))

	# 足もとの光の輪：横につぶれた輪が2つ、少しずれて広がる
	draw_set_transform(Vector2(0, -1), 0.0, Vector2(1.0, 0.3))
	draw_arc(Vector2.ZERO, 4.0 + out * 24.0, 0.0, TAU, 32, Color(C_GOLD, 0.85 * fade * fade), lerpf(5.0, 1.5, k))
	if _burst > 0.12:
		var k2 := clampf((_burst - 0.12) / (LIFE - 0.12), 0.0, 1.0)
		var out2 := 1.0 - pow(1.0 - k2, 3.0)
		draw_arc(Vector2.ZERO, 3.0 + out2 * 15.0, 0.0, TAU, 28, Color(C_LEAF, 0.7 * (1.0 - k2)), lerpf(4.0, 1.0, k2))
	draw_set_transform(Vector2.ZERO)

	# 光のつぶ：体のまわりを回りながら上がる
	for i in MOTES:
		var s: Array = _seeds[i]
		var born: float = s[0] * 0.45
		var life: float = 0.55 + s[1] * 0.3
		var m: float = (_burst - born) / life
		if m <= 0.0 or m >= 1.0:
			continue
		var ang: float = TAU * s[2] + m * (3.0 + s[1] * 2.0)
		var rad: float = 7.0 + 7.0 * s[1] + 3.0 * m
		var y: float = lerpf(-2.0, -46.0 - 10.0 * s[2], 1.0 - pow(1.0 - m, 2.0))
		var a: float = sin(m * PI)
		var depth: float = sin(ang)                      # 奥にあるつぶは 小さく うすく
		var color := C_LEAF if i % 3 != 0 else C_GOLD
		_mote(Vector2(cos(ang) * rad, y), 1.0 if depth > -0.2 else 0.0, color, a * (0.95 if depth > -0.2 else 0.5))
