class_name NightLevel
extends Node2D
## 依 NightOne 的資料蓋出第一夜：地面、單向平台、沙文平台、荊棘、燈臺。
## 碰撞層：1 地面、2 單向平台、3 沙文平台。

const G := NightOne.GROUND_TOP
const GROUND_COLOR := Color8(0x14, 0x1c, 0x1c)
const GROUND_TOP_COLOR := Color8(0x24, 0x33, 0x2e)
const GROUND_LINE := Color8(0x6f, 0x8f, 0x74)
const GRASS := Color8(0x55, 0x75, 0x63)
const LEDGE := Color8(0x2c, 0x2a, 0x24)
const LEDGE_LINE := Color8(0xa9, 0x90, 0x62)

var veiled_alpha := 0.0
var thorns_now := 0.0
var lit_lamps := {}
var arena_wall: StaticBody2D
var arena_wall_view: Polygon2D
var lamp_lights := {}


func _ready() -> void:
	for seg in NightOne.GROUND_SEGMENTS:
		_add_body(Rect2(seg.from, G, seg.to - seg.from, 160.0), 1, false)
	for ledge in NightOne.LEDGES:
		_add_body(Rect2(ledge.x, ledge.y, ledge.width, 18.0), 2, true)
	for platform in NightOne.VEILED_PLATFORMS:
		_add_body(Rect2(platform.x, platform.y, platform.width, 16.0), 3, true)
	arena_wall = _add_body(Rect2(NightOne.ARENA_LEFT - 30.0, G - 420.0, 40.0, 420.0), 1, false)
	_set_wall(false)
	for stand in NightOne.LAMP_STANDS:
		var light := PointLight2D.new()
		light.texture = LightTexture.radial()
		light.position = Vector2(stand.x, G - 128.0)
		light.texture_scale = 2.2
		light.energy = 1.1
		light.color = Color(1.0, 0.82, 0.55)
		light.enabled = false
		add_child(light)
		lamp_lights[stand.id] = light


func _add_body(rect: Rect2, layer: int, one_way: bool) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 0
	body.collision_mask = 0
	body.set_collision_layer_value(layer, true)
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.position + rect.size / 2.0
	shape.one_way_collision = one_way
	body.add_child(shape)
	add_child(body)
	return body


func _set_wall(on: bool) -> void:
	arena_wall.set_collision_layer_value(1, on)
	queue_redraw()


func lock_arena(on: bool) -> void:
	_set_wall(on)


func light_lamp(id: String) -> void:
	lit_lamps[id] = true
	(lamp_lights[id] as PointLight2D).enabled = true
	queue_redraw()


func tick(now: float, veiled_solid_alpha: float) -> void:
	thorns_now = now
	veiled_alpha = veiled_solid_alpha
	queue_redraw()


func _draw() -> void:
	for seg in NightOne.GROUND_SEGMENTS:
		var w: float = seg.to - seg.from
		draw_rect(Rect2(seg.from, G, w, 160.0), GROUND_COLOR)
		draw_rect(Rect2(seg.from, G, w, 10.0), GROUND_TOP_COLOR)
		draw_line(Vector2(seg.from, G + 1.0), Vector2(seg.to, G + 1.0), Color(GROUND_LINE, 0.55), 2.0)
		var x: float = seg.from + 12.0
		while x < seg.to - 8.0:
			var h := 6.0 + float(int(x * 37.0) % 11)
			draw_line(Vector2(x, G + 2.0), Vector2(x + 3.0, G - h), Color(GRASS, 0.65), 1.5)
			x += 22.0
		draw_rect(Rect2(seg.from, G + 60.0, w, 100.0), Color(0, 0, 0, 0.35))
	for ledge in NightOne.LEDGES:
		draw_rect(Rect2(ledge.x, ledge.y, ledge.width, 18.0), LEDGE)
		draw_line(Vector2(ledge.x + 6.0, ledge.y + 2.0), Vector2(ledge.x + ledge.width - 6.0, ledge.y + 2.0), Color(LEDGE_LINE, 0.6), 2.0)
	# 沙文平台：舉燈時亮起
	for platform in NightOne.VEILED_PLATFORMS:
		var a := veiled_alpha
		var rect := Rect2(platform.x, platform.y, platform.width, 16.0)
		draw_rect(rect, Color(0.95, 0.78, 0.43, 0.28 * a))
		draw_rect(rect, Color(1.0, 0.89, 0.63, 0.9 * a), false, 2.0)
		var i := 0.0
		while i < platform.width - 20.0:
			draw_line(Vector2(platform.x + 10.0 + i, platform.y + 8.0), Vector2(platform.x + 16.0 + i, platform.y + 5.0), Color(1, 0.94, 0.78, 0.8 * a), 1.5)
			i += 18.0
	# 斷路底下的沙文刻痕：提示這裡有東西
	for r in 6:
		draw_arc(Vector2(2945.0, G + 40.0), 30.0 + r * 14.0, 0.0, TAU, 48, Color(0.78, 0.65, 0.41, 0.25), 1.0)
	# 荊棘
	var out := NightOne.thorns_out(thorns_now)
	for row in NightOne.THORN_ROWS:
		var count := int(row.width / 14.0)
		for k in count:
			var bx: float = row.x + k * 14.0
			var tip := G - (34.0 if out else 8.0)
			draw_colored_polygon(PackedVector2Array([Vector2(bx, G), Vector2(bx + 7.0, tip), Vector2(bx + 14.0, G)]), Color8(0x4a, 0x3a, 0x32) if out else Color8(0x2a, 0x26, 0x22))
	# 燈臺
	for stand in NightOne.LAMP_STANDS:
		var sx: float = stand.x
		draw_rect(Rect2(sx - 5.0, G - 120.0, 10.0, 120.0), Color8(0x3a, 0x33, 0x2a))
		draw_rect(Rect2(sx - 22.0, G - 10.0, 44.0, 10.0), Color8(0x2c, 0x27, 0x20))
		draw_rect(Rect2(sx - 16.0, G - 150.0, 32.0, 32.0), Color8(0x4a, 0x40, 0x32))
		var lit: bool = lit_lamps.has(stand.id)
		draw_circle(Vector2(sx, G - 134.0), 9.0, Color(1.0, 0.8, 0.45, 0.95) if lit else Color(0.4, 0.36, 0.3))
	# 競技場的石牆
	if arena_wall.get_collision_layer_value(1):
		draw_rect(Rect2(NightOne.ARENA_LEFT - 30.0, G - 420.0, 40.0, 420.0), Color8(0x1c, 0x22, 0x24))
		draw_rect(Rect2(NightOne.ARENA_LEFT - 30.0, G - 420.0, 40.0, 420.0), Color(0.78, 0.65, 0.41, 0.5), false, 2.0)
	# 打倒頭目後的石門
	draw_rect(Rect2(NightOne.STONE_GATE_X - 50.0, G - 260.0, 100.0, 260.0), Color8(0x26, 0x2b, 0x2a))
	draw_rect(Rect2(NightOne.STONE_GATE_X - 50.0, G - 260.0, 100.0, 260.0), Color(0.78, 0.65, 0.41, 0.35), false, 3.0)
