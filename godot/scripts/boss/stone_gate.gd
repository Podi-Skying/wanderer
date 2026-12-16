class_name StoneGate
extends Node2D
## 第一夜頭目「石門守像」。流程在 BossBrain；這裡畫預警、落石、霧波，並判定打中主角。
## 第一階段：門柱拳擊（地面裂紋光）、拱頂落石（地上先有影子）。
## 第二階段：門心長夜殼，舉燈照 1.2 秒才碎；加入橫掃全場的霧波。
## 第三階段：落石變多，大招後跪下喘息。

signal hurt_player(amount: int, from_x: float)
signal announce(text: String)
signal awakened
signal phase_changed(phase: int)
signal defeated

const TEXTURE_PATH := "res://assets/enemies/stone-gate-front.png"
const LOOK_HEIGHT := 400.0
## 胸口花形門心在身高的 49% 處（ChatGPT 三視圖正面）
const HEART_RATIO := 0.49
const G := NightOne.GROUND_TOP

var brain := BossBrain.new(NightOne.STONE_GATE_BOSS)
var sprite: Sprite2D
var base_scale := 1.0
var telegraph_attack := ""
var telegraph_start := 0.0
var telegraph_until := 0.0
var rocks: Array = []        # {"x", "state": "shadow"/"falling", "y", "damage", "done"}
var wave = null              # {"left", "right", "damage", "hit_done"}
var shell_progress := 0.0
var flash_until := 0.0
var _now := 0.0


func _ready() -> void:
	position = Vector2(NightOne.BOSS_X, G + 6.0)
	sprite = Sprite2D.new()
	var texture: Texture2D = load(TEXTURE_PATH)
	sprite.texture = texture
	sprite.centered = false
	base_scale = LOOK_HEIGHT / float(texture.get_height())
	sprite.scale = Vector2(base_scale, base_scale)
	sprite.offset = Vector2(-texture.get_width() / 2.0, -texture.get_height())
	add_child(sprite)


func heart_point() -> Vector2:
	return global_position + Vector2(0, -LOOK_HEIGHT * HEART_RATIO)


func hurt_box() -> Rect2:
	return Rect2(position.x - 120.0, position.y - LOOK_HEIGHT, 240.0, LOOK_HEIGHT)


func active() -> bool:
	return brain.mode != "dormant" and brain.mode != "defeated"


func awaken(now: float) -> void:
	brain.awaken(now)


func tick(now: float, delta_ms: float, player: Player) -> void:
	_now = now
	for event in brain.step(now):
		_handle(event, now, player)
	_update_rocks(now, delta_ms, player)
	_update_wave(delta_ms, player, now)
	var tint := Color.WHITE  # 新圖本身已經上好色
	if brain.mode == "stagger" or brain.mode == "kneel":
		tint = Color8(0xff, 0xd8, 0xb0)
	if now < flash_until:
		tint = Color(1.0, 0.7, 0.6)
	if brain.mode == "defeated":
		tint = Color8(0x90, 0x94, 0x92)
	sprite.modulate = tint
	var squash := 1.0
	if brain.mode == "windup":
		squash = 1.0 + 0.06 * clampf((now - telegraph_start) / maxf(1.0, telegraph_until - telegraph_start), 0.0, 1.0)
	elif brain.mode == "kneel":
		squash = 0.92
	sprite.scale = Vector2(base_scale * squash, base_scale * (2.0 - squash))
	queue_redraw()


func take_hit(amount: float, now: float) -> Dictionary:
	var result := brain.damage(amount, now)
	if result.dealt > 0:
		flash_until = now + 90.0
	for event in result.events:
		_handle(event, now, null)
	return result


func expose(lit: bool, delta_ms: float, now: float) -> bool:
	var result := brain.expose_shell(lit, delta_ms, now)
	shell_progress = result.progress
	if result.broke:
		announce.emit("夜殼碎了　・　趁現在攻擊")
	return result.broke


func _handle(event: Dictionary, now: float, player) -> void:
	match event.type:
		"awakened":
			awakened.emit()
		"telegraph":
			telegraph_attack = event.attack
			telegraph_start = now
			telegraph_until = now + float(event.duration_ms)
			if event.attack == "rockfall" and player != null:
				_spawn_rocks(int(event.count), player.global_position.x)
		"strike":
			telegraph_attack = ""
			match event.attack:
				"slam":
					if player != null and BossBrain.ground_slam_hits(position.x, player.global_position.x, player.is_on_floor(), float(event.reach)):
						hurt_player.emit(int(event.damage), position.x)
				"rockfall":
					for rock in rocks:
						rock["state"] = "falling"
						rock["damage"] = int(event.damage)
				"mist_wave":
					wave = {"left": position.x - 60.0, "right": position.x + 60.0, "damage": int(event.damage), "hit_done": false}
		"phase":
			phase_changed.emit(int(event.phase))
		"defeated":
			rocks.clear()
			wave = null
			telegraph_attack = ""
			defeated.emit()


func _spawn_rocks(count: int, player_x: float) -> void:
	rocks.clear()
	var xs := [player_x]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_now)
	for i in range(1, count):
		xs.append(rng.randf_range(NightOne.ARENA_LEFT + 80.0, NightOne.ARENA_RIGHT - 120.0))
	for x in xs:
		rocks.append({"x": clampf(x, NightOne.ARENA_LEFT + 60.0, NightOne.ARENA_RIGHT - 60.0), "state": "shadow", "y": -60.0, "damage": 0, "done": false})


func _update_rocks(now: float, delta_ms: float, player: Player) -> void:
	var dt := delta_ms / 1000.0
	for rock in rocks:
		if rock.state != "falling" or rock.done:
			continue
		rock["y"] += 1400.0 * dt
		if rock.y >= G - 20.0:
			rock["done"] = true
			var p := player.global_position
			if absf(p.x - float(rock.x)) < 50.0 and p.y > G - 120.0:
				hurt_player.emit(int(rock.damage), float(rock.x))
	rocks = rocks.filter(func(r): return not r.done)


func _update_wave(delta_ms: float, player: Player, now: float) -> void:
	if wave == null:
		return
	var step := 640.0 * delta_ms / 1000.0
	wave["left"] -= step
	wave["right"] += step
	var p := player.global_position
	var low := p.y > G - 70.0
	if not wave.hit_done and low and (absf(p.x - wave.left) < 34.0 or absf(p.x - wave.right) < 34.0):
		if not player.is_invulnerable(now):
			wave["hit_done"] = true
			hurt_player.emit(int(wave.damage), position.x)
	if wave.left < NightOne.ARENA_LEFT - 80.0 and wave.right > NightOne.ARENA_RIGHT + 80.0:
		wave = null


func _draw() -> void:
	var origin := -position  # 用世界座標畫
	var progress := 0.0
	if telegraph_attack != "":
		progress = clampf((_now - telegraph_start) / maxf(1.0, telegraph_until - telegraph_start), 0.0, 1.0)
	if telegraph_attack == "slam":
		var reach: float = NightOne.STONE_GATE_BOSS.attacks.slam.reach
		draw_rect(Rect2(-reach, -46.0, reach * 2.0, 40.0), Color(1.0, 0.7, 0.4, 0.12 * progress + 0.05))
		for i in 6:
			var x := -reach + reach * 2.0 * (i + 0.5) / 6.0
			draw_line(Vector2(x, -6), Vector2(x + 18.0 * progress, -14.0 - 10.0 * progress), Color(1.0, 0.7, 0.4, 0.3 + progress * 0.6), 2.0)
	elif telegraph_attack == "mist_wave":
		_draw_ellipse(Vector2(0, -36), Vector2(100.0 + progress * 130.0, 35.0), Color(0.55, 0.57, 0.54, 0.1 + progress * 0.25))
	for rock in rocks:
		var local_x: float = float(rock.x) + origin.x
		if rock.state == "shadow":
			_draw_ellipse(Vector2(local_x, -4), Vector2(10.0 + 35.0 * progress, 4.0 + 5.0 * progress), Color(0, 0, 0, 0.25 + 0.35 * progress))
		else:
			_draw_ellipse(Vector2(local_x, -4), Vector2(45, 9), Color(0, 0, 0, 0.6))
			var ry: float = float(rock.y) + origin.y
			draw_colored_polygon(PackedVector2Array([
				Vector2(local_x - 26, ry), Vector2(local_x - 8, ry - 24), Vector2(local_x + 22, ry - 14),
				Vector2(local_x + 26, ry + 12), Vector2(local_x - 14, ry + 20)]), Color8(0x8d, 0x91, 0x8a))
	if wave != null:
		for x in [wave.left, wave.right]:
			var lx: float = float(x) + origin.x
			_draw_ellipse(Vector2(lx, -40), Vector2(35, 36), Color(0.55, 0.57, 0.54, 0.45))
			_draw_ellipse(Vector2(lx, -32), Vector2(20, 23), Color(0.91, 0.96, 0.95, 0.6))
	# 門心：亮著的核心；有夜殼時外面一圈殼
	if active():
		var heart := Vector2(0, -LOOK_HEIGHT * HEART_RATIO)
		draw_circle(heart, 14.0, Color(1.0, 0.75, 0.4, 0.55 if brain.mode != "stagger" else 0.95))
		if brain.shell_intact:
			draw_arc(heart, 40.0, 0.0, TAU, 40, Color(0.7, 0.85, 0.95, 0.35 + shell_progress * 0.6), 4.0)


func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		points.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_colored_polygon(points, color)
