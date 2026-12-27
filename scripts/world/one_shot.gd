extends CPUParticles2D
## 一度だけ出て、終わったら消えるエフェクト。


func _ready() -> void:
	emitting = true
	await get_tree().create_timer(lifetime + 0.2).timeout
	queue_free()
