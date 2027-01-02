extends Camera2D
## プレイヤーを追うカメラ。shake() で画面をゆらせる。

var look := Vector2.ZERO        ## 主人公から どれだけ ずらして映すか（場面で何かを見せるとき。終わったら 0 にもどす）
var _shake := 0.0


func shake(power: float) -> void:
	_shake = maxf(_shake, power)


func _process(delta: float) -> void:
	if _shake > 0.05:
		offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake) - 28.0) + look
		_shake = lerpf(_shake, 0.0, minf(1.0, delta * 12.0 / maxf(Engine.time_scale, 0.05)))
	else:
		offset = Vector2(0.0, -28.0) + look


## カメラが映してよい範囲を決める
func set_limits(rect: Rect2) -> void:
	limit_left = int(rect.position.x)
	limit_top = int(rect.position.y)
	limit_right = int(rect.end.x)
	limit_bottom = int(rect.end.y)
