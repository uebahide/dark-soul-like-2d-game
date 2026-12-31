class_name Air
extends Node
## 光と空気の演出。ステージが始まると hud.gd の setup が Air.attach(level) で1つ作る。
##   奥（assets/shaders/air_back.gdshader）：遠景と地面のあいだに、日のすじ・日のまわりの光・地平のもや
##   手前（assets/shaders/air_front.gdshader）：画面全体に、明るい所のにじみ・色の調整・すみを少し暗く
## ステージごとの数字は MOODS（ステージのファイル名 → 数字）。書いていないステージは DEFAULT（にじみと色だけ）。
## 重いときは Air.enabled = false で全部消える。
## 注意：真っ暗な場所の黒い幕（dark_zone.gd、z_index 60）より下に置くこと（奥は z -50、手前は HUD の下の層）。

static var enabled := true

const BACK_Z := -50          # 遠景（-100）より手前、木や奥の壁（-20 から）より奥
const FRONT_LAYER := 5       # HUD（10）より下

## sun＝空の絵の中の日の位置（ドット。空の絵は 480×270）。無ければ日のすじは出ない
const DEFAULT := {"ray": 0.0, "haze": 0.0, "fog": 0.0, "bloom": 0.8, "thresh": 0.7, "sat": 1.08, "curve": 0.22, "vig": 0.7}
const MOODS := {
	"stage1_forest": {
		"sun": Vector2(300, 150), "ray": 0.26, "haze": 0.12, "ray_col": Color(1.0, 0.78, 0.52),
		"fog": 0.55, "fog_col": Color(0.80, 0.66, 0.62), "fog_y": 0.57, "fog_h": 0.07,
		"bloom": 0.95, "thresh": 0.68, "sat": 1.12, "curve": 0.3, "vig": 0.8,
	},
	"stage2_castle": {      # 夕焼け
		"sun": Vector2(314, 125), "ray": 0.24, "haze": 0.12, "ray_col": Color(1.00, 0.62, 0.44),
		"fog": 0.35, "fog_col": Color(0.72, 0.42, 0.46), "fog_y": 0.66, "fog_h": 0.09,
		"bloom": 0.95, "thresh": 0.68, "sat": 1.12, "curve": 0.28, "vig": 0.80,
	},
	"stage3_dungeon": {      # 天井の穴からの光
		"sun": Vector2(222, 10), "ray": 0.20, "haze": 0.10, "ray_col": Color(0.50, 0.95, 0.88),
		"fog": 0.30, "fog_col": Color(0.22, 0.46, 0.46), "fog_y": 0.74, "fog_h": 0.10,
		"bloom": 0.90, "thresh": 0.66, "sat": 1.10, "curve": 0.26, "vig": 0.90,
	},
	"stage4_cathedral": {      # 嵐の夜
		"fog": 0.30, "fog_col": Color(0.36, 0.34, 0.56), "fog_y": 0.68, "fog_h": 0.10,
		"bloom": 0.95, "thresh": 0.66, "sat": 1.08, "curve": 0.28, "vig": 0.90,
	},
	"stage5_forge": {      # 火山の口
		"sun": Vector2(246, 78), "ray": 0.20, "haze": 0.16, "ray_col": Color(1.00, 0.42, 0.16),
		"fog": 0.35, "fog_col": Color(0.62, 0.22, 0.10), "fog_y": 0.76, "fog_h": 0.10,
		"bloom": 1.00, "thresh": 0.66, "sat": 1.10, "curve": 0.28, "vig": 0.85,
	},
	"stage6_tomb": {      # 月と雪
		"sun": Vector2(352, 60), "ray": 0.16, "haze": 0.12, "ray_col": Color(0.66, 0.82, 1.00),
		"fog": 0.40, "fog_col": Color(0.50, 0.60, 0.76), "fog_y": 0.74, "fog_h": 0.10,
		"bloom": 0.90, "thresh": 0.70, "sat": 1.06, "curve": 0.24, "vig": 0.80,
	},
	"w2_1_beach": {      # 雲の切れ間
		"sun": Vector2(300, 40), "ray": 0.16, "haze": 0.04, "ray_col": Color(1.00, 0.95, 0.82),
		"fog": 0.25, "fog_col": Color(0.62, 0.68, 0.70), "fog_y": 0.58, "fog_h": 0.05,
		"bloom": 0.65, "thresh": 0.74, "sat": 1.08, "curve": 0.24, "vig": 0.65,
	},
	"w2_2_coral": {      # 水の中
		"sun": Vector2(288, -30), "ray": 0.18, "haze": 0.10, "ray_col": Color(0.50, 0.90, 1.00),
		"fog": 0.25, "fog_col": Color(0.20, 0.46, 0.58), "fog_y": 0.72, "fog_h": 0.12,
		"bloom": 0.90, "thresh": 0.70, "sat": 1.14, "curve": 0.24, "vig": 0.80,
	},
	"w2_3_town": {      # 水の中
		"sun": Vector2(336, -30), "ray": 0.18, "haze": 0.10, "ray_col": Color(0.50, 1.00, 0.86),
		"fog": 0.28, "fog_col": Color(0.18, 0.46, 0.42), "fog_y": 0.74, "fog_h": 0.12,
		"bloom": 0.95, "thresh": 0.68, "sat": 1.12, "curve": 0.26, "vig": 0.85,
	},
	"w2_4_temple": {      # 水の中
		"sun": Vector2(264, -30), "ray": 0.20, "haze": 0.10, "ray_col": Color(0.60, 0.84, 1.00),
		"fog": 0.28, "fog_col": Color(0.28, 0.44, 0.66), "fog_y": 0.74, "fog_h": 0.12,
		"bloom": 0.90, "thresh": 0.70, "sat": 1.10, "curve": 0.24, "vig": 0.80,
	},
	"w2_5_abyss": {      # 光のとどかない海
		"fog": 0.25, "fog_col": Color(0.10, 0.22, 0.36), "fog_y": 0.70, "fog_h": 0.14,
		"bloom": 1.10, "thresh": 0.60, "sat": 1.14, "curve": 0.22, "vig": 0.95,
	},
	"w2_6_seathrone": {      # 水の中
		"sun": Vector2(240, -30), "ray": 0.20, "haze": 0.10, "ray_col": Color(0.66, 0.72, 1.00),
		"fog": 0.28, "fog_col": Color(0.30, 0.34, 0.68), "fog_y": 0.74, "fog_h": 0.12,
		"bloom": 0.95, "thresh": 0.68, "sat": 1.12, "curve": 0.26, "vig": 0.85,
	},
	"w3_1_swamp": {      # 緑の霧と月
		"sun": Vector2(150, 96), "ray": 0.14, "haze": 0.12, "ray_col": Color(0.86, 1.00, 0.62),
		"fog": 0.36, "fog_col": Color(0.46, 0.56, 0.28), "fog_y": 0.70, "fog_h": 0.12,
		"bloom": 0.70, "thresh": 0.70, "sat": 1.10, "curve": 0.26, "vig": 0.85,
	},
	"w3_2_roots": {      # 根のすきまの光
		"sun": Vector2(252, -20), "ray": 0.20, "haze": 0.10, "ray_col": Color(1.00, 0.80, 0.50),
		"fog": 0.28, "fog_col": Color(0.44, 0.34, 0.20), "fog_y": 0.74, "fog_h": 0.10,
		"bloom": 0.95, "thresh": 0.66, "sat": 1.10, "curve": 0.28, "vig": 0.90,
	},
	"w3_3_canopy": {      # 木もれ日
		"sun": Vector2(110, -10), "ray": 0.20, "haze": 0.04, "ray_col": Color(1.00, 1.00, 0.78),
		"fog": 0.15, "fog_col": Color(0.56, 0.68, 0.52), "fog_y": 0.66, "fog_h": 0.10,
		"bloom": 0.50, "thresh": 0.86, "sat": 1.10, "curve": 0.22, "vig": 0.60,
	},
	"w3_4_hollow": {      # こはく色の光
		"sun": Vector2(240, -10), "ray": 0.18, "haze": 0.12, "ray_col": Color(1.00, 0.78, 0.40),
		"fog": 0.25, "fog_col": Color(0.60, 0.42, 0.20), "fog_y": 0.74, "fog_h": 0.10,
		"bloom": 0.95, "thresh": 0.70, "sat": 1.08, "curve": 0.26, "vig": 0.80,
	},
	"w3_5_mush": {      # 星とひかるきのこ
		"fog": 0.40, "fog_col": Color(0.40, 0.28, 0.66), "fog_y": 0.74, "fog_h": 0.12,
		"bloom": 1.10, "thresh": 0.60, "sat": 1.14, "curve": 0.24, "vig": 0.90,
	},
	"w3_6_crown": {      # 雲の上の朝日
		"sun": Vector2(331, 158), "ray": 0.14, "haze": 0.03, "ray_col": Color(1.00, 0.86, 0.66),
		"fog": 0.10, "fog_col": Color(0.66, 0.56, 0.60), "fog_y": 0.70, "fog_h": 0.08,
		"bloom": 0.45, "thresh": 0.88, "sat": 1.08, "curve": 0.22, "vig": 0.55,
	},
}

var _level: Node2D
var _mood := {}
var _back: ColorRect
var _back_mat: ShaderMaterial
var _front: CanvasLayer
var _sky: Sprite2D


static func attach(level: Node) -> void:
	if not enabled or level == null or not (level is Node2D) or level.has_node("Air"):
		return
	var a := Air.new()
	a.name = "Air"
	a._level = level
	level.add_child.call_deferred(a)


static func mood_of(level: Node) -> Dictionary:
	var m := DEFAULT.duplicate()
	var key := level.scene_file_path.get_file().get_basename()
	if MOODS.has(key):
		m.merge(MOODS[key], true)
	return m


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_mood = mood_of(_level)
	_sky = _level.get_node_or_null("Background/Sky/Sprite") as Sprite2D
	if _mood["ray"] > 0.0 or _mood["haze"] > 0.0 or _mood["fog"] > 0.0:
		_back = ColorRect.new()
		_back.z_as_relative = false
		_back.z_index = BACK_Z
		_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_back_mat = ShaderMaterial.new()
		_back_mat.shader = load("res://assets/shaders/air_back.gdshader")
		for k in ["ray", "haze", "ray_col", "fog", "fog_col", "fog_y", "fog_h"]:
			if _mood.has(k):
				_back_mat.set_shader_parameter(k, _mood[k])
		_back.material = _back_mat
		add_child(_back)
	_front = CanvasLayer.new()
	_front.layer = FRONT_LAYER
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/air_front.gdshader")
	for k in ["bloom", "thresh", "sat", "curve", "cool", "warm", "vig"]:
		if _mood.has(k):
			m.set_shader_parameter(k, _mood[k])
	r.material = m
	_front.add_child(r)
	add_child(_front)
	_place()


func _process(_delta: float) -> void:
	_place()


## 奥の光を、いま画面に映っている範囲に合わせる。日の位置は、空の絵が画面のどこにあるかから決める
func _place() -> void:
	if _back == null:
		return
	var vp := get_viewport()
	var view := vp.get_visible_rect().size
	var inv := vp.get_canvas_transform().affine_inverse()
	var a := inv * Vector2.ZERO
	var b := inv * view
	_back.global_position = a - Vector2(8, 8)
	_back.size = (b - a) + Vector2(16, 16)
	if _sky != null and _mood.has("sun") and _sky.texture != null:
		var at := _sky.get_global_transform_with_canvas() * (_sky.get_rect().position + (_mood["sun"] as Vector2))
		var rep := view.x
		var par := _sky.get_parent() as Parallax2D
		if par != null and par.repeat_size.x > 0.0:
			rep = par.repeat_size.x        # 空の絵は この幅でくり返す
		_back_mat.set_shader_parameter("sun", Vector2(fposmod(at.x, rep) / view.x, at.y / view.y))
	_back_mat.set_shader_parameter("aspect", view.x / maxf(view.y, 1.0))
