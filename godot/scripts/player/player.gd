class_name Player
extends CharacterBody2D
## 白貓的移動與動作。物理每一格由 main.gd 呼叫 physics_step(now, delta)，
## 這樣頓幀（hitstop）時整個世界可以一起停下來。
## 碰撞層：1 地面、2 單向平台、3 沙文平台（舉燈才開）。

signal swing(step: int)
signal hit_window(step: int)
signal jumped
signal dashed
## 往下穿過單向平台（下＋跳）
signal dropped

const BODY_SIZE := Vector2(30, 64)
## 往下穿過單向平台：這段時間不碰單向平台（層 2）和沙文平台（層 3）；300 ms 約掉 50 px，穿過 18 px 厚的棧板
const DROP_MS := 300.0

var facing := 1
var health: int = Tuning.ACTION.max_health
var energy: float = Tuning.ACTION.max_energy
var raised := false
var channeling := false
var last_raised_at := -100000.0
var invulnerable_until := 0.0
var dash_until := 0.0
var dash_ready_at := 0.0
var dash_direction := 1
var jump_buffered_at := -100000.0
var last_grounded_at := 0.0
var jump_count := 0
var jump_cut_done := false
var hurt_until := 0.0
## 完美格擋（Parry）：最近一次按下格擋鍵的時間、下次能按的時間、追擊（下一刀加重）到什麼時候
var guard_pressed_at := -100000.0
var guard_ready_at := 0.0
var counter_until := -100000.0
## 月華（0–3 格）：完美格擋得一格，滿了可放月華斬
var lunar := 0
var last_safe_x := 0.0
## 最後一次站在地面（不是棧板、霧中平台）上的 x：掉坑時回到這一側（任務 #1）
var last_ground_x := 0.0
var combo := Combo.new()
var rig: CatRigView
var input_locked := false
## 走去對話站位的目標 x（NAN = 沒有）：main.gd 開對話前設，走到或放棄時清掉
var auto_walk_x := NAN
## 打擊停頓時按下的攻擊，停頓結束後補上
var pending_attack := false
## 垂直移動（房間制地圖，Kai 12/18）：穿過單向平台到什麼時候、現在是不是站在單向平台上、
## 碰到哪一邊的牆（-1 左、1 右、0 沒有）、按著「下」多久（看下方用）
var drop_until := -100000.0
var on_one_way := false
var wall_side := 0
var look_down_since := -1.0
## 左右可以走到哪（NAN = 照舊用 20 到 Night.WIDTH - 20；房間地圖用整張地圖的範圍）
var x_min := 20.0
var x_max := NAN
## 探索能力相關：空中閃避用過沒、流沙的減速和下陷（由 main 每格設定）
var air_dash_used := false
var speed_mult := 1.0
## 星辰被動（瞬息本能）給的跑速
var passive_speed := 1.0
var jump_mult := 1.0
var sink := 0.0
## 墨線甩出去的這段時間不讓方向鍵蓋掉水平速度
var fling_until := 0.0
## 死亡與重生（PlayerDeath 的時間表）：dying 時由 main 改呼叫 death_step，世界停住、主角和骨架繼續動
var dying := false
var died_at := -100000.0
## 空中被打死時停在後仰那一格等落地的時間（死亡時間表往後順延這麼久）
var death_air_wait := 0.0
var _death_last_now := 0.0
## 被打退的方向（+1 往右、-1 往左），星砂往反方向飄
var death_knock_dir := 1.0
## 死亡開始那一刻的位置（測試、記錄用：半空中倒下有沒有往下掉）
var death_from := Vector2.ZERO
var respawned_at := -100000.0
## B7 死亡分格圖（有圖才建）
var death_sheet: Sprite2D
var death_sheet_prev: Sprite2D
## 受傷（美術總監 A7–A10）：被打那一刻、hurt 動作播到哪時、擊退初速（帶方向）、這一下閃色的峰值
var hurt_at := -100000.0
var hurt_anim_until := 0.0
var hurt_v0 := 0.0
var hurt_flash_peak := 0.0

## 受傷閃色：淡玫瑰（和敵人的暖白分開），峰值 0.4（堅定守序擋下擊退那一下 0.3），120 ms 線性退到 0
const HURT_FLASH_COLOR := Color(0.95, 0.66, 0.60)
const HURT_FLASH_PEAK := 0.4
const STEADFAST_FLASH_PEAK := 0.3
const HURT_FLASH_MS := 120.0
## 擊退：180 ms 內 vx = v0 × (1 − u)，v0 = 2 × hurt_knockback_px / 0.18，總距離不變、一開始快最後停穩
const KNOCK_MS := 180.0
## 一般受傷的無敵：0–180 ms 不透明，180–760 ms 在 1.0 和 0.6 之間柔和起伏（週期 340 ms），之後 1.0
const HURT_STEADY_MS := 180.0
const HURT_WAVE_TO := 760.0
const HURT_WAVE_MS := 340.0
## 受傷動作被輸入打斷時切到下一個動作的混合時間
const HURT_EXIT_BLEND := 90.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	set_collision_mask_value(1, true)
	set_collision_mask_value(2, true)
	set_collision_mask_value(3, false)
	floor_snap_length = 8.0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = BODY_SIZE
	shape.shape = rect
	shape.position = Vector2(0, -BODY_SIZE.y / 2.0)
	add_child(shape)
	rig = CatRigView.new()
	add_child(rig)
	if PlayerDeath.has_sheet():
		death_sheet = _make_sheet_sprite()
		death_sheet_prev = _make_sheet_sprite()
	last_safe_x = position.x
	last_ground_x = position.x


func lantern_point() -> Vector2:
	return global_position + Vector2(facing * 26.0, -112.0 if raised else -58.0)


## 畫面上提燈的光要放在哪（燈芯的世界座標，跟著骨架走）。只給視覺的光用；
## 玩法判定（照亮夜殼、平台、星火出手點）照舊用 lantern_point()，那是設計部的數值（美術 sprint3-art-lantern-menu 1.4、1.5）
func lantern_glow_point() -> Vector2:
	if rig == null or not rig.bones.has("lantern"):
		return lantern_point()
	return global_position + Vector2(0.0, rig.position.y) + rig.lantern_flame_local()


## 第一夜選了平分噩夢的話，旅人的燈從此照得近一點（企劃的「力量伴隨代價」）
const NIGHTMARE_LIGHT_COST := 0.85


func light_radius() -> float:
	var r := Tuning.lantern_light_radius(energy, raised)
	return r * NIGHTMARE_LIGHT_COST if Story.has("night_01_traveler_carries_nightmare") else r


func is_dashing(now: float) -> bool:
	return now < dash_until


## 按下格擋：冷卻中、受傷硬直中、閃避中不算
func try_guard(now: float) -> bool:
	if now < guard_ready_at or now < hurt_until or is_dashing(now):
		return false
	guard_pressed_at = now
	guard_ready_at = now + Parry.COOLDOWN_MS
	return true


## 按住格擋鍵（普通格擋，傷害減半）
func guard_held() -> bool:
	return not input_locked and InputMap.has_action("guard") and Input.is_action_pressed("guard")


func is_invulnerable(now: float) -> bool:
	return now < invulnerable_until or now < dash_until - (Tuning.FEEL.dash_duration_ms - Tuning.FEEL.dash_invulnerable_ms)


## 自動走路這一格往哪邊（-1、0、1）：離目標 arrive 以內就停
static func auto_walk_axis(x: float, target: float, arrive: float) -> float:
	var dx := target - x
	if absf(dx) <= arrive:
		return 0.0
	return signf(dx)


func physics_step(now: float, delta: float) -> void:
	var delta_ms := delta * 1000.0
	var grounded := is_on_floor()
	# 重生後前 350 ms 鎖輸入（燈臺前聚回來的表現）
	var locked := input_locked or PlayerDeath.input_locked(now - respawned_at)
	if grounded:
		last_grounded_at = now
		jump_count = 0
		air_dash_used = false
	var footing := Traversal.track_footing(last_safe_x, last_ground_x, global_position, grounded, sink,
		Night.GROUND_SEGMENTS, Night.GROUND_TOP, Night.QUICKSAND)
	last_safe_x = footing.safe
	last_ground_x = footing.ground

	var axis := 0.0
	var wants_raise := false
	# 走去對話站位（main 設 auto_walk_x）：不讀玩家輸入，自己往站位走，到了就停
	var walking := not is_nan(auto_walk_x)
	if walking:
		axis = auto_walk_axis(global_position.x, auto_walk_x, float(Tuning.TALK.arrive_px))
	if not locked and not walking:
		axis = Input.get_axis("move_left", "move_right")
		if absf(axis) < 0.3:
			axis = 0.0
		wants_raise = Input.is_action_pressed("raise_lantern") and energy > 0.0
		var down_held := Input.is_action_pressed("look_down")
		if down_held and look_down_since < 0.0:
			look_down_since = now
		elif not down_held:
			look_down_since = -1.0
		if Input.is_action_just_pressed("jump"):
			if wants_drop(grounded, on_one_way, down_held):
				drop_until = now + DROP_MS
				dropped.emit()
			else:
				jump_buffered_at = now
		if Input.is_action_just_released("jump") and velocity.y < 0.0 and not jump_cut_done:
			velocity.y = Tuning.cut_jump_velocity(velocity.y)
			jump_cut_done = true
		if Input.is_action_just_pressed("dash"):
			_try_dash(now, grounded, axis)
		if Input.is_action_just_pressed("guard"):
			try_guard(now)
		if (Input.is_action_just_pressed("attack") or pending_attack) and now >= hurt_until and not is_dashing(now):
			pending_attack = false
			for event in combo.press(now):
				swing.emit(event.step)

	# 燈火：舉燈消耗，放下回復
	raised = wants_raise
	if raised:
		last_raised_at = now
		energy = maxf(0.0, energy - Tuning.ACTION.lantern_hold_drain_per_second * delta)
	else:
		energy = minf(Tuning.ACTION.max_energy, energy + Tuning.ACTION.lantern_regen_per_second * delta)
	var dropping := now < drop_until
	set_collision_mask_value(2, not dropping)
	set_collision_mask_value(3, Night.veiled_platform_solid(raised, last_raised_at, now) and not dropping)

	for event in combo.advance(now):
		if event.type == "swing":
			swing.emit(event.step)
		elif event.type == "hit_window":
			hit_window.emit(event.step)

	var dashing := is_dashing(now)
	if dashing:
		velocity = Vector2(dash_direction * Tuning.dash_speed(), 0.0)
	else:
		velocity.y = minf(velocity.y + Tuning.GRAVITY * delta, Tuning.ACTION.max_fall_speed)
		if now < hurt_until:
			velocity.x = knock_vx(hurt_v0, now - hurt_at - delta_ms / 2.0)
		elif now >= fling_until:
			velocity.x = axis * move_speed(grounded, speed_mult, passive_speed, combo.is_striking())
			if axis != 0.0 and not combo.is_striking():
				facing = 1 if axis > 0.0 else -1
		if Tuning.has_buffered_jump(jump_buffered_at, now) and jump_count == 0 \
				and Tuning.can_jump_from_ground_grace(grounded, last_grounded_at, now):
			velocity.y = Tuning.ACTION.jump_velocity * jump_mult
			jump_count = 1
			jump_cut_done = false
			jump_buffered_at = -100000.0
			jumped.emit()
		elif Tuning.has_buffered_jump(jump_buffered_at, now) and not grounded \
				and maxi(jump_count, 1) < Traversal.max_jumps(Journey.has("paperKite")) \
				and not Tuning.can_jump_from_ground_grace(grounded, last_grounded_at, now):
			# 紙鳶：空中再跳一次
			velocity.y = Tuning.ACTION.double_jump_velocity
			jump_count = maxi(jump_count, 1) + 1
			jump_cut_done = false
			jump_buffered_at = -100000.0
			jumped.emit()

	move_and_slide()
	_read_contacts()
	global_position.x = clampf(global_position.x, x_min, (Night.WIDTH - 20.0) if is_nan(x_max) else x_max)
	_update_rig(now, dashing)


## 這一格碰到什麼：腳下是不是單向平台（棧板、沙文平台）、哪一邊貼著牆
func _read_contacts() -> void:
	on_one_way = false
	wall_side = 0
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var n := c.get_normal()
		var body := c.get_collider() as CollisionObject2D
		if n.y < -0.7 and body != null and (body.get_collision_layer_value(2) or body.get_collision_layer_value(3)):
			on_one_way = true
		if absf(n.x) > 0.7:
			wall_side = contact_side(n.x)


## 牆的法線朝外：法線往左（牆在右邊）是 1，往右（牆在左邊）是 -1
static func contact_side(normal_x: float) -> int:
	if absf(normal_x) <= 0.7:
		return 0
	return 1 if normal_x < 0.0 else -1


## 按著下再按跳：站在單向平台上才往下穿（站在實心地面上就是普通的跳）
static func wants_drop(grounded: bool, standing_on_one_way: bool, down_held: bool) -> bool:
	return grounded and standing_on_one_way and down_held


## 往 dir 走會不會頂到牆（自動試玩、房間地圖用：頂到牆就不要再往那邊推）。
## 閃避撞牆不提早結束：影偶要靠閃避貼著裂牆撞碎（第三夜起）
static func pushing_wall(side: int, dir: int) -> bool:
	return side != 0 and side == dir


## 站著不動按住下多久（看下方用；沒按回傳 0）
func look_down_held_ms(now: float) -> float:
	return now - look_down_since if look_down_since >= 0.0 else 0.0


## 水平移動速度。懶惰（七罪 v1）只乘在站在地面上的時候：空中左右、跳躍高度、二段跳、閃避、墨線、擊退都不變，
## 所以每個缺口要跳的距離和沒有懶惰時一樣。地面上和流沙相乘後懶惰不會把它壓到 0.4 以下（Sins.ground_combined）
static func move_speed(grounded: bool, terrain_mult: float, passive: float, striking: bool) -> float:
	var mult := Sins.ground_combined(terrain_mult) if grounded else terrain_mult
	var speed: float = Tuning.ACTION.walk_speed * mult * passive
	if striking and grounded:
		speed *= Tuning.ACTION.striking_speed_mult
	return speed


## 打擊停頓期間由 main 呼叫，記住這段時間按下的鍵
func buffer_input_while_frozen(now: float) -> void:
	if Input.is_action_just_pressed("attack"):
		pending_attack = true
	if Input.is_action_just_pressed("jump"):
		jump_buffered_at = now


func _try_dash(now: float, grounded: bool, axis: float) -> void:
	# 一開始只有地面閃避；空中閃避要第一夜的獎勵「霧行」，落地前只能用一次
	if now < dash_ready_at or is_dashing(now) or not Traversal.can_air_dash(grounded, air_dash_used, Journey.has("mistStep")):
		return
	if not grounded:
		air_dash_used = true
	dash_direction = facing if axis == 0.0 else (1 if axis > 0.0 else -1)
	facing = dash_direction
	dash_until = now + Tuning.FEEL.dash_duration_ms
	dash_ready_at = dash_until + Tuning.FEEL.dash_cooldown_ms
	combo.reset()
	dashed.emit()


## 重生無敵（3 秒）：連掉坑、深流沙這種平常無視無敵的傷害也擋下
func respawn_guarded(now: float) -> bool:
	return PlayerDeath.guarded(now, respawned_at)


## 受傷：擊退、無敵、打斷連擊。回傳是否真的受傷。from_x 傳 NAN 表示沒有攻擊者（不水平擊退）
## knockback = false 時（堅定守序）不被打退、不打斷連擊、不播 hurt，只閃色
func hurt(amount: int, from_x: float, now: float, ignore_invulnerable: bool = false, knockback: bool = true) -> bool:
	if dying or respawn_guarded(now):
		return false
	if not ignore_invulnerable and is_invulnerable(now):
		return false
	health = maxi(0, health - amount)
	invulnerable_until = now + Tuning.FEEL.hurt_invulnerable_ms
	hurt_at = now
	hurt_flash_peak = HURT_FLASH_PEAK if knockback else STEADFAST_FLASH_PEAK
	if rig:
		rig.set_flash(hurt_flash_peak * GameSettings.flash_k())
	if not knockback:
		return true
	hurt_until = now + KNOCK_MS
	var away := knock_away(global_position.x, from_x)
	hurt_v0 = away * 2.0 * Tuning.FEEL.hurt_knockback_px / (KNOCK_MS / 1000.0)
	velocity = Vector2(hurt_v0, -180.0)
	combo.reset()
	hurt_anim_until = now + Tuning.FEEL.hurt_anim_ms
	if rig:
		# 第一格就是衝擊姿勢（混合 0），馬上算一次姿勢：頓幀停住的那一格就是被打到的樣子（A7）
		rig.play(hurt_clip(away, facing), now, -1.0, 0.0, true)
		rig.update_pose(now)
	return true


## 擊退方向：離開攻擊者那一邊（1 往右、-1 往左）。from_x 是 NAN（掉坑、深流沙，沒有攻擊者）時是 0：
## 只閃色、小跳一下、播受擊，不水平推，免得被推回缺口（QA3-04）
static func knock_away(x: float, from_x: float) -> float:
	if is_nan(from_x):
		return 0.0
	return 1.0 if x >= from_x else -1.0


## 攻擊者在面前（被往後打退）播 hurt 後仰；從背後被打（往前打退）播 hurt_back 往前撲（A7 的替代做法，不改朝向）
static func hurt_clip(away: float, face: int) -> String:
	return "hurt" if signf(away) != float(face) else "hurt_back"


## 擊退的水平速度（A8）：ms 是被打後過了多久（取這一格的中點，60 fps 下總距離約 60 px）
static func knock_vx(v0: float, ms: float) -> float:
	return v0 * maxf(0.0, 1.0 - ms / KNOCK_MS)


## 一般受傷無敵的透明度（A10）
## k：設定「受擊閃爍」（關 0、弱 0.5、標準 1），只調深淺，k = 1 時和原本一樣（0.6–1.0）
static func hurt_alpha(t: float, k: float = 1.0) -> float:
	if t < HURT_STEADY_MS or t >= HURT_WAVE_TO:
		return 1.0
	return 1.0 - 0.2 * k * (1.0 - cos(TAU * (t - HURT_STEADY_MS) / HURT_WAVE_MS))


## 受傷閃色的強度
static func hurt_flash(age: float, peak: float) -> float:
	if age < 0.0 or age >= HURT_FLASH_MS:
		return 0.0
	return peak * (1.0 - age / HURT_FLASH_MS)


## 倒下（main._on_player_down）：從受傷那一格接骨架的 down 動作，輸入、連擊、舉燈都停
func start_death(now: float) -> void:
	dying = true
	died_at = now
	death_air_wait = 0.0
	_death_last_now = now
	death_from = global_position
	death_knock_dir = signf(velocity.x) if absf(velocity.x) > 1.0 else float(-facing)
	raised = false
	pending_attack = false
	dash_until = 0.0
	fling_until = 0.0
	combo.reset()
	if rig:
		rig.play("down", now, -1.0, 60.0, true)


## 死亡時間（扣掉空中等落地的時間）
func death_t(now: float) -> float:
	return now - died_at - death_air_wait


## 死亡期間每一格（main 呼叫，取代 physics_step）：照舊有重力、擊退、地面摩擦，骨架照死亡時間表推進
func death_step(now: float, delta: float) -> void:
	var grounded := is_on_floor()
	var t := death_t(now)
	var frame_ms := maxf(0.0, now - _death_last_now)
	_death_last_now = now
	# 空中被打死：停在後仰那一格往下掉（骨架不前進、時間表順延），落地或等滿 600 ms 才接跪倒
	var hold := not grounded and t >= PlayerDeath.DOWN_HOLD_AT and death_air_wait < PlayerDeath.AIR_WAIT_MAX_MS
	if hold:
		death_air_wait = minf(PlayerDeath.AIR_WAIT_MAX_MS, death_air_wait + frame_ms)
		t = death_t(now)
	velocity.y = minf(velocity.y + Tuning.GRAVITY * delta, Tuning.ACTION.max_fall_speed)
	if now < hurt_until:
		# 致命那一下的擊退照樣減速（A8）
		velocity.x = knock_vx(hurt_v0, now - hurt_at - frame_ms / 2.0)
	elif grounded:
		velocity.x = move_toward(velocity.x, 0.0, PlayerDeath.GROUND_FRICTION * delta)
	move_and_slide()
	global_position.x = clampf(global_position.x, 20.0, Night.WIDTH - 20.0)
	if rig == null:
		return
	rig.scale.x = -1.0 if facing < 0 else 1.0
	rig.position.y = sink
	rig.update_pose(now, 0.0 if hold else 1.0)
	rig.set_flash(hurt_flash(now - hurt_at, hurt_flash_peak) * GameSettings.flash_k())
	var sheet := death_sheet != null
	rig.modulate.a = PlayerDeath.rig_alpha(t, sheet)
	rig.set_lantern(PlayerDeath.lantern_tint(t), PlayerDeath.lamp_out(t))
	if sheet:
		_update_death_sheet(t)


func respawn(x: float, now: float) -> void:
	global_position = Vector2(x, Night.GROUND_TOP - 2.0)
	velocity = Vector2.ZERO
	# 傲慢（七罪 v1）：重生只補到目前的生命上限
	health = Sins.max_health()
	energy = Tuning.ACTION.max_energy
	dying = false
	respawned_at = now
	# 重生無敵 3 秒（遊戲總監），從這一刻算
	invulnerable_until = now + Tuning.FEEL.respawn_invulnerable_ms
	hurt_until = 0.0
	hurt_anim_until = 0.0
	hurt_at = -100000.0
	dash_until = 0.0
	fling_until = 0.0
	raised = false
	sink = 0.0
	combo.reset()
	last_safe_x = x
	last_ground_x = x
	if rig:
		rig.play("idle", now, -1.0, 0.0, true)
		rig.modulate.a = 0.0
		rig.set_lantern(PlayerDeath.LANTERN_OUT_TINT, true)
	if death_sheet:
		death_sheet.visible = false
		death_sheet_prev.visible = false


func _make_sheet_sprite() -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(PlayerDeath.SHEET_PATH)
	sprite.centered = false
	sprite.region_enabled = true
	sprite.visible = false
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(sprite)
	return sprite


## B7 分格圖：第 1 格站姿身高對齊骨架 idle 的高度（json 的 stand_h，沒寫就用格高），不放大
func _update_death_sheet(t: float) -> void:
	var meta := PlayerDeath.sheet_meta()
	var state := PlayerDeath.sheet_frame(t)
	var k := minf(1.0, CatRig.height_px(rig.rig) / float(meta.get("stand_h", meta.h)))
	for pair in [[death_sheet, int(state.frame), float(state.alpha) * float(state.mix)], [death_sheet_prev, int(state.prev), float(state.alpha) * (1.0 - float(state.mix))]]:
		var sprite: Sprite2D = pair[0]
		var i: int = pair[1]
		sprite.visible = i >= 0 and float(pair[2]) > 0.0
		if not sprite.visible:
			continue
		sprite.region_rect = Rect2(float(meta.w) * i, 0.0, float(meta.w), float(meta.h))
		sprite.scale = Vector2(k * (-1.0 if facing < 0 else 1.0), k)
		sprite.offset = -Vector2(PlayerDeath.sheet_foot_x(meta, i), float(meta.base_y))
		sprite.position = Vector2(float(state.dx) * facing, float(state.dy) + sink)
		sprite.modulate.a = float(pair[2])


func _update_rig(now: float, dashing: bool) -> void:
	rig.scale.x = -1.0 if facing < 0 else 1.0
	rig.position.y = sink
	var grounded := is_on_floor()
	var rt := now - respawned_at
	# 硬直 180 ms 內一定播 hurt；之後沒有輸入（站著不動、沒出招、沒閃避、沒舉燈）就讓 260 ms 的回穩播完（A7）
	var in_hurt := rig.clip == "hurt" or rig.clip == "hurt_back"
	var blend_out := HURT_EXIT_BLEND if in_hurt else -1.0
	if now < hurt_until:
		pass
	elif in_hurt and now < hurt_anim_until and combo.step == 0 and not dashing and grounded and absf(velocity.x) <= 20.0 and not raised:
		pass
	elif combo.step > 0:
		rig.play("attack%d" % combo.step, now, Tuning.FEEL.combo_windup_ms + Tuning.FEEL.combo_active_ms + Tuning.FEEL.combo_recovery_ms, 40.0)
	elif dashing:
		rig.play("dash", now, Tuning.FEEL.dash_duration_ms, 50.0)
	elif not grounded:
		rig.play("jump" if velocity.y < 0.0 else "fall", now, -1.0, blend_out if blend_out > 0.0 else 120.0)
	elif absf(velocity.x) > 20.0:
		rig.play("run", now, -1.0, blend_out if blend_out > 0.0 else 120.0)
	elif raised or channeling or PlayerDeath.casting(rt):
		# 重生 150 ms 起舉燈一次（360 ms）再回待機
		rig.play("cast", now, -1.0, blend_out if blend_out > 0.0 else 160.0)
	else:
		rig.play("idle", now, -1.0, blend_out if blend_out > 0.0 else 160.0)
	# 懶惰：地面跑步動畫的播放速度乘同一個倍率，腳不會在地上滑
	rig.update_pose(now, Sins.ground_speed_mult() if grounded and rig.clip == "run" else 1.0)
	rig.set_flash(hurt_flash(now - hurt_at, hurt_flash_peak) * GameSettings.flash_k())
	if respawn_guarded(now):
		# 重生無敵：150–350 ms 淡入，成形之後主角不閃（光環由 main 畫）；燈 350 ms 起亮回來
		rig.modulate.a = PlayerDeath.respawn_alpha(rt, -1.0, bool(Tuning.FEEL.respawn_blink))
		if rt < PlayerDeath.LIGHT_BACK_AT + PlayerDeath.LIGHT_BACK_MS + 100.0:
			rig.set_lantern(PlayerDeath.lantern_back_tint(rt), rt < PlayerDeath.LIGHT_BACK_AT)
		return
	# 一般受傷的無敵：不閃到半透明，0.6–1.0 柔和起伏；閃避無敵不改透明度（A10）
	rig.modulate.a = 1.0 if dashing or now >= invulnerable_until else hurt_alpha(now - hurt_at, GameSettings.flash_k())
