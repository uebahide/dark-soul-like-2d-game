class_name Interactable
extends Area2D
## 近づくと「E：◯◯」と表示され、調べられるものの共通部分。
## かがり火・霧の門・出口がこれを引きついでいる。

## 画面に出す言葉（例：「休む」）
@export var prompt := "調べる"

var _player_inside: Player = null


func _ready() -> void:
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)


func _on_enter(body: Node) -> void:
	if body is Player and can_interact():
		_player_inside = body
		body.interact_target = self


func _on_exit(body: Node) -> void:
	if body is Player:
		_player_inside = null
		if body.interact_target == self:
			body.interact_target = null


func get_prompt() -> String:
	return prompt


func can_interact() -> bool:
	return true


## プレイヤーが調べたときに呼ばれる。引きついだ先で中身を書く
func interact(_player: Player) -> void:
	pass


## 調べられなくなったとき（消えるときなど）に呼ぶ
func release() -> void:
	if _player_inside != null and _player_inside.interact_target == self:
		_player_inside.interact_target = null
	_player_inside = null


## となりの物（落とし物など）が消えて「調べる相手」が空いたら、まだ中にいるプレイヤーの相手になる
func _physics_process(_delta: float) -> void:
	if not monitoring or not can_interact():
		return
	for b in get_overlapping_bodies():
		if b is Player and (b.interact_target == null or not is_instance_valid(b.interact_target)):
			_on_enter(b)
