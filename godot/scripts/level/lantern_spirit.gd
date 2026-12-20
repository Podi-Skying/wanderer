class_name LanternSpirit
extends Sprite2D
## 從燈芯飛起，接著追向最近的有效目標。每格最多飛到目標中心，避免高速穿透。
## 目標由夜晚提供，不保存已倒下的敵人節點。

var spec: Dictionary
var origin: Vector2
var launched_at: float
var direction: float


func setup(definition: Dictionary, at: Vector2, facing: int, now: float) -> void:
	spec = definition
	origin = at
	position = at
	launched_at = now
	direction = facing
	texture = load(spec.sheet)
	hframes = int(spec.frames)
	scale = Vector2.ONE * float(spec.scale)
	material = FxArt.additive_material()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	self_modulate = Color(0.53, 0.96, 1.24, 0.82)
	z_index = 5


func expired(now: float) -> bool:
	return now >= launched_at + spec.lifetime_ms


func step(now: float, delta_ms: float, targets: Array) -> Node2D:
	var elapsed := now - launched_at
	frame = int(elapsed / spec.frame_ms) % hframes
	if elapsed < spec.rise_ms:
		var u: float = elapsed / spec.rise_ms
		position = origin + Vector2.UP * float(spec.rise_px) * (1.0 - (1.0 - u) * (1.0 - u))
		flip_h = direction < 0
		return null
	var nearest: Node2D
	var distance: float = spec.range_px
	for target in targets:
		var d := position.distance_to(target.hurt_box().get_center())
		if d <= distance:
			nearest = target
			distance = d
	var travel: float = spec.speed * delta_ms / 1000.0
	if nearest == null:
		position.x += direction * travel
		return null
	var box: Rect2 = nearest.hurt_box()
	var aim := box.get_center()
	direction = 1.0 if aim.x > position.x else -1.0
	flip_h = direction < 0.0
	position = position.move_toward(aim, travel)
	return nearest if box.has_point(position) else null
