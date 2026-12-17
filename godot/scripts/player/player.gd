class_name Player
extends CharacterBody2D
## 白貓的移動與動作。物理每一格由 main.gd 呼叫 physics_step(now, delta)，
## 這樣頓幀（hitstop）時整個世界可以一起停下來。
## 碰撞層：1 地面、2 單向平台、3 沙文平台（舉燈才開）。

signal swing(step: int)
signal hit_window(step: int)
signal jumped
signal dashed

const BODY_SIZE := Vector2(30, 64)

var facing := 1
var health := 100
var energy := 100.0
var raised := false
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
var last_safe_x := 0.0
## 最後一次站在地面（不是棧板、霧中平台）上的 x：掉坑時回到這一側（任務 #1）
var last_ground_x := 0.0
var combo := Combo.new()
var rig: CatRigView
var input_locked := false
## 打擊停頓時按下的攻擊，停頓結束後補上
var pending_attack := false
## 探索能力相關：空中閃避用過沒、流沙的減速和下陷（由 main 每格設定）
var air_dash_used := false
var speed_mult := 1.0
## 星辰被動（瞬息本能）給的跑速
var passive_speed := 1.0
var jump_mult := 1.0
var sink := 0.0
## 墨線甩出去的這段時間不讓方向鍵蓋掉水平速度
var fling_until := 0.0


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
	last_safe_x = position.x
	last_ground_x = position.x


func lantern_point() -> Vector2:
	return global_position + Vector2(facing * 26.0, -112.0 if raised else -58.0)


## 第一夜選了平分噩夢的話，旅人的燈從此照得近一點（企劃的「力量伴隨代價」）
const NIGHTMARE_LIGHT_COST := 0.85


func light_radius() -> float:
	var r := Tuning.lantern_light_radius(energy, raised)
	return r * NIGHTMARE_LIGHT_COST if Story.has("night_01_traveler_carries_nightmare") else r


func is_dashing(now: float) -> bool:
	return now < dash_until


func is_invulnerable(now: float) -> bool:
	return now < invulnerable_until or now < dash_until - (Tuning.FEEL.dash_duration_ms - Tuning.FEEL.dash_invulnerable_ms)


func physics_step(now: float, delta: float) -> void:
	var delta_ms := delta * 1000.0
	var grounded := is_on_floor()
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
	if not input_locked:
		axis = Input.get_axis("move_left", "move_right")
		if absf(axis) < 0.3:
			axis = 0.0
		wants_raise = Input.is_action_pressed("raise_lantern") and energy > 0.0
		if Input.is_action_just_pressed("jump"):
			jump_buffered_at = now
		if Input.is_action_just_released("jump") and velocity.y < 0.0 and not jump_cut_done:
			velocity.y = Tuning.cut_jump_velocity(velocity.y)
			jump_cut_done = true
		if Input.is_action_just_pressed("dash"):
			_try_dash(now, grounded, axis)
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
	set_collision_mask_value(3, Night.veiled_platform_solid(raised, last_raised_at, now))

	for event in combo.advance(now):
		if event.type == "swing":
			swing.emit(event.step)
		elif event.type == "hit_window":
			hit_window.emit(event.step)

	var dashing := is_dashing(now)
	if dashing:
		velocity = Vector2(dash_direction * Tuning.dash_speed(), 0.0)
	else:
		velocity.y = minf(velocity.y + Tuning.GRAVITY * delta, 900.0)
		if now >= hurt_until and now >= fling_until:
			var speed: float = Tuning.ACTION.walk_speed * speed_mult * passive_speed
			if combo.is_striking() and grounded:
				speed *= 0.25
			velocity.x = axis * speed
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
	global_position.x = clampf(global_position.x, 20.0, Night.WIDTH - 20.0)
	_update_rig(now, dashing)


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


## 受傷：擊退、無敵、打斷連擊。回傳是否真的受傷。
## knockback = false 時（堅定守序）不被打退、不打斷連擊
func hurt(amount: int, from_x: float, now: float, ignore_invulnerable: bool = false, knockback: bool = true) -> bool:
	if not ignore_invulnerable and is_invulnerable(now):
		return false
	health = maxi(0, health - amount)
	invulnerable_until = now + Tuning.FEEL.hurt_invulnerable_ms
	if not knockback:
		return true
	hurt_until = now + 180.0
	var away := 1.0 if global_position.x >= from_x else -1.0
	velocity = Vector2(away * Tuning.FEEL.hurt_knockback_px / 0.18, -180.0)
	combo.reset()
	rig.play("hurt", now, -1.0, 60.0, true)
	return true


func respawn(x: float, now: float) -> void:
	global_position = Vector2(x, Night.GROUND_TOP - 2.0)
	velocity = Vector2.ZERO
	health = Tuning.ACTION.max_health
	energy = Tuning.ACTION.max_energy
	invulnerable_until = now + 1200.0
	combo.reset()
	last_safe_x = x
	last_ground_x = x


func _update_rig(now: float, dashing: bool) -> void:
	rig.scale.x = -1.0 if facing < 0 else 1.0
	rig.position.y = sink
	var grounded := is_on_floor()
	if now < hurt_until:
		pass
	elif combo.step > 0:
		rig.play("attack%d" % combo.step, now, Tuning.FEEL.combo_windup_ms + Tuning.FEEL.combo_active_ms + Tuning.FEEL.combo_recovery_ms, 40.0)
	elif dashing:
		rig.play("dash", now, Tuning.FEEL.dash_duration_ms, 50.0)
	elif not grounded:
		rig.play("jump" if velocity.y < 0.0 else "fall", now, -1.0, 120.0)
	elif absf(velocity.x) > 20.0:
		rig.play("run", now, -1.0, 120.0)
	elif raised:
		rig.play("cast", now, -1.0, 160.0)
	else:
		rig.play("idle", now, -1.0, 160.0)
	rig.update_pose(now)
	var flicker := now < invulnerable_until and not dashing and int(now / 70.0) % 2 == 0
	rig.modulate.a = 0.45 if flicker else 1.0
