class_name CastleView
extends Sprite2D
## 森の遠景のお城。進むほど せまってくる（ユーザーが選んだ「案1 城がだんだんせまってくる」2027-01-01）。
## はじめは遠く小さい → 集団墓地では木に隠れる → 石の橋で 大きく現れる → 城下町で見上げる高さ → 最後は 手前の城門の後ろの お城そのものになる。
## いっしょに、手前の木の列を はじまりの野原では消し、登るほど 林を下へさげる（見おろす感じになる）。

## [列, 大きさ, 画面の横の位置, 画面の縦の位置（お城の足もと）, 見える度合い] を 左から順に
@export var stops: Array = []
@export var small := 0.27           ## ステージの札の景色（stage_move.gd）に出すときの大きさ
@export var near_from := 700.0     ## 手前の木が見え始める所
@export var near_to := 2100.0
@export var low_from := 200.0      ## 林が下がり始める所と、下がりきる所（列）
@export var low_to := 560.0

@onready var _far: Sprite2D = get_node_or_null("../../Far/Sprite")
@onready var _near: Sprite2D = get_node_or_null("../../Near/Sprite")
var _x := -1.0


func _ready() -> void:
	centered = false
	offset = Vector2(-texture.get_width() / 2.0, -texture.get_height())


func _process(delta: float) -> void:
	var c := get_viewport().get_camera_2d()
	if c == null or stops.size() < 2:
		return
	var x := c.get_screen_center_position().x
	_x = x if _x < 0.0 or absf(x - _x) > 600.0 else lerpf(_x, x, minf(1.0, delta * 4.0))
	var q := _x / 16.0
	var i := 0
	while i < stops.size() - 2 and q > stops[i + 1][0]:
		i += 1
	var a: Array = stops[i]
	var b: Array = stops[i + 1]
	var t := clampf((q - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	var k: float = a[1] * pow(b[1] / a[1], t)           # 同じ歩数で、同じ割合ずつ大きくなる
	scale = Vector2(k, k)
	position = Vector2(lerpf(a[2], b[2], t), lerpf(a[3], b[3], t))
	modulate.a = lerpf(a[4], b[4], t)
	var low := smoothstep(low_from, low_to, q)
	if _far != null:
		_far.position.y = 62.0 * low
	if _near != null:
		_near.position.y = 86.0 * low
		_near.modulate.a = 0.75 * smoothstep(near_from, near_to, _x) * (1.0 - 0.9 * smoothstep(low_from + 180.0, low_to, q))
