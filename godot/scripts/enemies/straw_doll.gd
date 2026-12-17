class_name StrawDoll
extends Node2D
## 霧林草偶／霧殼草偶。行為在 EnemyBrain，這裡只負責移動、畫面與預警光。

const TEXTURE_PATH := "res://assets/enemies/straw-doll-side.png"
## 腳底中心在圖寬的 43%（鐮刀往右伸出去）
const PIVOT_X := 0.43
## ChatGPT 畫的八格走路（朝右），霧林草偶這一家用它；腳底中心在每格寬的 39%（每格留夠寬，鐮刀不會被切掉）
const WALK_PATH := "res://assets/enemies/straw-doll-walk.png"
const WALK_FRAMES := 8
const WALK_FOOT_X := 0.392
const LOOK_HEIGHT := 150.0
## 特效圖（assets/fx）：死亡稻草、夜殼環、出手預警
const SCRAPS_SCALE := 0.25
const NIGHT_SHELL_RADIUS := 182.0
const WARN_SCALE := 0.3
var glow_layer: FxLayer

var brain: EnemyBrain
var home_left := 0.0
var home_right := 0.0
var size_scale := 1.0
var push_velocity := 0.0
var telegraph_until := 0.0
var telegraph_start := 0.0
var shell_progress := 0.0
var hit_flash_until := 0.0
var sprite: Sprite2D
var _now := 0.0
var texture_path := TEXTURE_PATH
var tint := Color.WHITE
var look_height := LOOK_HEIGHT
## 走路動畫：照走的距離推進步伐，身體上下彈、前傾、左右晃
var walk_phase := 0.0
var _base_scale := 1.0
var _strike_at := -9999.0
## 受擊後仰和倒地動畫（EnemyFx）
var hurt_at := -9999.0
var died_at := -1.0
var _death_face := 1.0


func setup(spawn: Dictionary) -> void:
	var arch: Dictionary = spawn.archetype if spawn.has("archetype") else Night.archetype(spawn.get("kind", "straw"))
	brain = EnemyBrain.new(arch)
	position = Vector2(spawn.x, Night.GROUND_TOP)
	home_left = spawn.home_left
	home_right = spawn.home_right
	size_scale = float(spawn.scale)
	texture_path = texture_for(str(arch.get("id", "")))
	# 還沒有自己圖的敵人先借草偶的圖，染上這一夜給的顏色
	var look: Dictionary = spawn.get("look", {})
	if texture_path == TEXTURE_PATH and look.has("tint"):
		tint = Color.hex((int(look.tint) << 8) | 0xff)
	if texture_path != TEXTURE_PATH:
		# 草偶圖的 150 對應資料裡的 160，自己的圖照同樣比例換算
		look_height = float(look.get("height", 160.0)) * LOOK_HEIGHT / 160.0


## 草偶的鐮刀往右伸，腳在 43%；其他敵人的圖去背後裁切，腳在正中間
func pivot_x() -> float:
	if sprite != null and sprite.hframes > 1:
		return WALK_FOOT_X
	return PIVOT_X if texture_path == TEXTURE_PATH else 0.5


func _frame_width() -> float:
	return float(sprite.texture.get_width()) / float(sprite.hframes)


## 敵人有 ChatGPT 畫的側面圖（assets/enemies/<id>-side.png）就用，沒有就用草偶
static func texture_for(id: String) -> String:
	var path := "res://assets/enemies/%s-side.png" % id
	return path if id != "" and ResourceLoader.exists(path) else TEXTURE_PATH


func _ready() -> void:
	if _bar_tex == null and ResourceLoader.exists(BAR_ART):
		_bar_tex = load(BAR_ART)
	sprite = Sprite2D.new()
	var texture: Texture2D = load(texture_path)
	if texture_path == TEXTURE_PATH and ResourceLoader.exists(WALK_PATH):
		texture = load(WALK_PATH)
		sprite.hframes = WALK_FRAMES
	sprite.texture = texture
	sprite.centered = false
	var s := look_height / float(texture.get_height()) * size_scale
	sprite.scale = Vector2(s, s)
	_base_scale = s
	sprite.offset = Vector2(-_frame_width() * pivot_x(), -texture.get_height() * 0.99)
	sprite.modulate = tint
	if brain.arch.shelled:
		sprite.modulate = tint * Color8(0x9f, 0xb0, 0xb4)
	# 精靈畫在節點自己的 _draw 底下，夜殼、稻草、血條才在身體前面
	sprite.show_behind_parent = true
	add_child(sprite)
	sprite.material = HitFlash.material()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	glow_layer = FxArt.add_layer(self, _draw_glow, true)


func alive() -> bool:
	return brain.mode != "dead"


func hurt_box() -> Rect2:
	var w := 70.0 * size_scale
	var h := look_height * size_scale * 0.9
	return Rect2(position.x - w / 2.0, position.y - h, w, h)


func tick(now: float, delta_ms: float, player: Player) -> Array:
	_now = now
	if not alive():
		return []
	var result := brain.step({
		"now": now, "x": position.x, "player_x": player.global_position.x, "player_y": player.global_position.y,
		"enemy_y": position.y, "home_left": home_left, "home_right": home_right,
	})
	var dt := delta_ms / 1000.0
	var before := position.x
	position.x += (float(result.velocity_x) + push_velocity) * dt
	push_velocity = move_toward(push_velocity, 0.0, 820.0 * dt)
	position.x = clampf(position.x, home_left - 40.0, home_right + 40.0)
	for event in result.events:
		if event.type == "telegraph":
			telegraph_start = now
			telegraph_until = now + float(event.duration_ms)
		elif event.type == "strike":
			position.x += float(event.direction) * float(event.lunge_px)
			_strike_at = now
	var face := -1.0 if brain.facing < 0 else 1.0
	var walked := absf(position.x - before) if absf(push_velocity) < 1.0 else 0.0
	_animate(now, face, walked)
	sprite.offset.x = -_frame_width() * pivot_x()
	var base := (Color8(0x9f, 0xb0, 0xb4) if brain.shell_intact else Color.WHITE) * tint
	sprite.modulate = base
	# 受擊暖白閃（之前整隻染正紅）
	HitFlash.set_amount(sprite, HitFlash.amount(now, hit_flash_until))
	queue_redraw()
	glow_layer.queue_redraw()
	return result.events


## 依狀態擺姿勢：走路（彈、傾、晃）、待機呼吸、出手前往後拉、出手時往前撲、硬直時抖
static func pose(mode: String, now: float, phase: float, windup_p: float, since_strike: float) -> Dictionary:
	var lift := 0.0
	var lean := 0.0
	var sx := 1.0
	var sy := 1.0
	if since_strike < 220.0:
		var k := 1.0 - since_strike / 220.0
		lean = 0.2 * k
		sx = 1.0 + 0.1 * k
		sy = 1.0 - 0.08 * k
	elif mode == "windup":
		lean = -0.14 * windup_p
		sy = 1.0 + 0.08 * windup_p
		sx = 1.0 - 0.05 * windup_p
	elif mode == "stagger":
		lean = sin(now / 40.0) * 0.06
		sy = 0.94
	elif mode == "patrol" or mode == "chase":
		var step := sin(phase)
		lift = absf(step) * 7.0
		lean = (0.1 if mode == "chase" else 0.05) + step * 0.05
		sy = 1.0 + 0.04 * absf(step)
		sx = 1.0 - 0.03 * absf(step)
	else:
		sy = 1.0 + 0.018 * sin(now / 380.0)
	return {"lift": lift, "lean": lean, "sx": sx, "sy": sy}


func _animate(now: float, face: float, walked: float) -> void:
	walk_phase += walked * 0.085
	var p := 0.0
	if now < telegraph_until:
		p = clampf((now - telegraph_start) / maxf(1.0, telegraph_until - telegraph_start), 0.0, 1.0)
	var moving := walked > 0.05
	var mode := brain.mode if moving or brain.mode != "patrol" and brain.mode != "chase" else "idle"
	var pz := pose(mode, now, walk_phase, p, now - _strike_at)
	var hp := EnemyFx.hurt_pose(now - hurt_at)
	pz.lean = float(pz.lean) + float(hp.lean)
	pz.sx = float(pz.sx) * float(hp.sx)
	pz.sy = float(pz.sy) * float(hp.sy)
	var lift := float(pz.lift)
	if sprite.hframes > 1:
		# 分格圖自己會邁腿：走路時照步伐換格，彈跳減到三成；停下來站第一格
		sprite.frame = int(fposmod(walk_phase, TAU) / TAU * WALK_FRAMES) % WALK_FRAMES if moving else 0
		lift *= 0.3
	sprite.position = Vector2(float(hp.shift) * face, -lift * size_scale)
	sprite.rotation = float(pz.lean) * face
	sprite.scale = Vector2(_base_scale * float(pz.sx) * face, _base_scale * float(pz.sy))


## 被打中：後仰一下
func on_hurt(now: float) -> void:
	hurt_at = now


## 被打倒：開始倒地動畫（往後倒、沉下去、散出稻草），播完才消失
func die(now: float) -> void:
	died_at = now
	_death_face = -1.0 if brain.facing < 0 else 1.0
	telegraph_until = 0.0


## 死了以後每格叫這個；倒地動畫播完就藏起來，回傳還在不在播
func tick_dead(now: float) -> bool:
	_now = now
	if not visible:
		return false
	if died_at < 0.0:
		visible = false
		return false
	var d := EnemyFx.doll_death(now - died_at)
	if d.done:
		visible = false
		return false
	if sprite.hframes > 1:
		sprite.frame = 0
	sprite.rotation = float(d.rot) * _death_face
	sprite.position = Vector2(0, float(d.sink) * size_scale)
	sprite.scale = Vector2(_base_scale * float(d.sx) * _death_face, _base_scale * float(d.sy))
	sprite.modulate = Color(tint.r * 0.8, tint.g * 0.78, tint.b * 0.74, float(d.alpha))
	HitFlash.set_amount(sprite, HitFlash.amount(now, hit_flash_until))
	queue_redraw()
	glow_layer.queue_redraw()
	return true


func knock(direction: float, px: float) -> void:
	push_velocity = direction * px / 0.12


## 一般混色：倒地散出的稻草、夜殼、血條（精靈設成 show_behind_parent，這些畫在身體前面）
func _draw() -> void:
	if not alive():
		if died_at >= 0.0 and visible:
			var t := clampf((_now - died_at) / EnemyFx.DOLL_DEATH_MS, 0.0, 1.0)
			var h0 := look_height * size_scale
			# 稻草從身體中心散開、往下飄、淡出
			var at := Vector2(0, -h0 * 0.5 + 40.0 * size_scale * t)
			var k := SCRAPS_SCALE * size_scale * lerpf(1.0, 1.1, t)
			FxArt.draw_at(self, "straw_scraps", "center", at, k, Color(1, 1, 1, 1.0 - t * t), _death_face < 0.0)
		return
	var h := look_height * size_scale
	# 夜殼：一圈淡藍的殼，舉燈照它時越來越亮
	if brain.shell_intact:
		var k := 62.0 * size_scale / NIGHT_SHELL_RADIUS
		FxArt.draw_at(self, "night_shell", "ring_center", Vector2(0, -h * 0.5), k, Color(1, 1, 1, 0.35 + shell_progress * 0.6))
	# 血條：介面部的 bar_short 長條框，填色用同一張圖上橫桿那一段染成褪色赭紅（Sprint 1 QA 複驗 P2：之前是 draw_rect）
	var ratio := float(brain.health) / float(brain.arch.max_health)
	if ratio < 1.0 and _bar_tex != null:
		for part in health_bar_parts(h, ratio):
			draw_texture_rect_region(_bar_tex, part.dest, part.src, part.color)


## 血條的圖：assets/ui/bar_short.png（395×36，兩條橫桿中間的空隙 y 12–25，左右收尾到 x 30／365，見 frames.json）
const BAR_ART := "res://assets/ui/bar_short.png"
const BAR_W := 60.0
const BAR_H := 5.0
const BAR_GAP := Vector2(12, 25)
const BAR_INNER := Vector2(30, 365)
const BAR_SIZE := Vector2(395, 36)
## 填色：上面那根橫桿（y 6–11 全不透明）的直段，染成褪色赭紅
const BAR_FILL_SRC := Rect2(60, 6, 280, 6)
const BAR_FILL_TINT := Color(0.95, 0.52, 0.42)
static var _bar_tex: Texture2D


## 血條各段（純計算，畫圖和測試用）：左收尾、中段、右收尾照同一個倍率 k 縮小（不放大、不變形），填色在兩條橫桿中間
static func health_bar_parts(h: float, ratio: float) -> Array:
	var inner := Rect2(-BAR_W / 2.0 - 1.0, -h - 16.0 - 1.0, BAR_W + 2.0, BAR_H + 2.0)
	var k := inner.size.y / (BAR_GAP.y - BAR_GAP.x)
	var top := inner.position.y - BAR_GAP.x * k
	var x0 := BAR_INNER.x
	var x1 := BAR_INNER.y
	var mid_src_w := inner.size.x / k
	var mid_src_x := (x0 + x1) / 2.0 - mid_src_w / 2.0
	var out: Array = []
	var fill_w := BAR_W * clampf(ratio, 0.0, 1.0)
	if fill_w > 0.0:
		var src_w := minf(BAR_FILL_SRC.size.x, fill_w / k)
		out.append({"dest": Rect2(-BAR_W / 2.0, -h - 16.0, fill_w, BAR_H),
			"src": Rect2(BAR_FILL_SRC.position, Vector2(src_w, BAR_FILL_SRC.size.y)), "color": BAR_FILL_TINT})
	out.append({"dest": Rect2(inner.position.x - x0 * k, top, x0 * k, BAR_SIZE.y * k), "src": Rect2(0, 0, x0, BAR_SIZE.y), "color": Color.WHITE})
	out.append({"dest": Rect2(inner.position.x, top, inner.size.x, BAR_SIZE.y * k), "src": Rect2(mid_src_x, 0, mid_src_w, BAR_SIZE.y), "color": Color.WHITE})
	out.append({"dest": Rect2(inner.end.x, top, (BAR_SIZE.x - x1) * k, BAR_SIZE.y * k), "src": Rect2(x1, 0, BAR_SIZE.x - x1, BAR_SIZE.y), "color": Color.WHITE})
	return out


## 相加混色：出手預備時腳下朝出手那一側亮起一道光，越接近出手越亮（不透明度 0.5 起）
func _draw_glow(layer: CanvasItem) -> void:
	if not alive() or _now >= telegraph_until:
		return
	var span := maxf(1.0, telegraph_until - telegraph_start)
	var p := clampf((_now - telegraph_start) / span, 0.0, 1.0)
	var reach: float = brain.arch.hit_reach
	var dir := 1.0 if brain.facing > 0 else -1.0
	FxArt.draw_at(layer, "ground_warn", "hot_spot", Vector2(dir * reach / 2.0, 2.0), WARN_SCALE * reach / 130.0, Color(1, 1, 1, lerpf(0.5, 1.0, p)))
