extends Area2D
## 深い水。入ると泳ぎになる（ゆっくり沈み、↑ でひとかき）。頭までもぐると息のゲージが減る。
## 息が切れると少しずつダメージ。技「人魚の息」があれば息は切れない。
## 水面の高さは、この Area2D の位置（上の辺）。


func _ready() -> void:
	body_entered.connect(func(b): if b is Player and not b.swim_areas.has(self): b.swim_areas.append(self))
	body_exited.connect(func(b): if b is Player: b.swim_areas.erase(self))
