class_name Chandelier
extends Node2D
## 落ちるシャンデリア。止め具（chandelier_cleat.gd）をたたくと落ちて、下にいる敵に大ダメージ。
## 主人公が下にいても当たるので注意。かがり火で休むと元にもどる。

@export var drop := 200.0          ## 床までの高さ（ドット）
@export var damage := 130.0        ## 敵へのダメージ（これより強い敵には、HPの割合で決める）
@export var player_damage := 30.0  ## 主人公へのダメージ
@export var half_width := 52.0     ## 当たる はば（中心から左右へ）

var _state := 0     # 0=つるされている、1=落ちている、2=落ちた
var _v := 0.0
var _y := 0.0
var _t := 0.0

@onready var body: Node2D = $Body
@onready var sprite: AnimatedSprite2D = $Body/Sprite
@onready var glow: PointLight2D = $Body/Light
@onready var rope: Sprite2D = $Rope


func fall() -> void:
	if _state != 0:
		return
	_state = 1
	Game.sfx("clang", 0.0, 0.0)


func _physics_process(delta: float) -> void:
	_t += delta
	match _state:
		0:
			body.rotation = sin(_t * 0.9 + global_position.x) * 0.02
		1:
			_v += 900.0 * delta
			_y += _v * delta
			if _y >= drop:
				_y = drop
			body.position.y = _y
			if _y >= drop:
				_land()


func _land() -> void:
	_state = 2
	body.rotation = 0.05
	sprite.play("out")
	glow.set("base_energy", 0.25)
	rope.visible = false
	Game.sfx("slam", 2.0)
	Game.hitstop(0.07)
	var at := body.global_position
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node2D and e.has_method("take_hit") and _under((e as Node2D).global_position, at):
			# 敵のHPはステージごとに変わるので、割合でも決める：ふつうの敵は たおれる、強敵は 半分へる
			var hurt := damage
			if e is Enemy and not e is Boss:
				hurt = maxf(damage, e.max_hp * (0.5 if e.elite else 1.1))
			e.take_hit(hurt, at.x, 5.0, 160.0)
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		p.shake(6.0)
		if _under(p.global_position, at):
			p.take_hit(player_damage, at.x, 160.0, true)


func _under(pos: Vector2, at: Vector2) -> bool:
	return absf(pos.x - at.x) < half_width and pos.y > at.y - 50.0 and pos.y < at.y + 30.0
