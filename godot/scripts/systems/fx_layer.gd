class_name FxLayer
extends Node2D
## 只負責畫特效的子節點：父節點把畫法（painter）交給它，相加混色的特效就能和一般的分開。

var painter: Callable


func _draw() -> void:
	if painter.is_valid():
		painter.call(self)
