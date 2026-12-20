class_name EnemyBrain
extends RefCounted
## 一般敵人的行為（純邏輯）。每一幀把玩家位置交給 step()，回傳想走的速度與事件。

var arch: Dictionary
var mode := "patrol"   # patrol / chase / windup / recover / stagger / dead
var mode_ends_at := 0.0
var health := 0
var facing := -1
var patrol_direction := -1
var shell_intact := false
var shell_exposure_ms := 0.0
var vulnerable_until := 0.0


func _init(archetype: Dictionary) -> void:
	arch = archetype
	health = archetype.max_health
	shell_intact = archetype.shelled


## 預備時間不會短於設計下限
func telegraph_ms() -> float:
	return maxf(Tuning.FEEL.minimum_telegraph_ms, arch.windup_ms)


## input: now, x, player_x, player_y, enemy_y, home_left, home_right
## 回傳 {"velocity_x": float, "events": Array}
func step(input: Dictionary) -> Dictionary:
	var events: Array = []
	if mode == "dead":
		return {"velocity_x": 0.0, "events": events}
	var now: float = input.now
	var dx: float = input.player_x - input.x
	var distance := absf(dx)
	var same_floor := absf(input.player_y - input.enemy_y) < 150.0
	var toward := int(signf(dx))
	if toward == 0:
		toward = facing

	if mode == "stagger" or mode == "recover":
		if now < mode_ends_at:
			return {"velocity_x": 0.0, "events": events}
		mode = "chase" if distance <= arch.aggro_range and same_floor else "patrol"

	if mode == "windup":
		if now < mode_ends_at:
			return {"velocity_x": 0.0, "events": events}
		events.append({
			"type": "strike", "direction": facing, "reach": arch.hit_reach,
			"lunge_px": arch.lunge_px, "damage": arch.attack_damage,
		})
		mode = "recover"
		mode_ends_at = now + arch.recover_ms
		return {"velocity_x": 0.0, "events": events}

	if same_floor and distance <= arch.attack_range:
		var duration := telegraph_ms()
		events.append({"type": "telegraph", "direction": toward, "duration_ms": duration})
		mode = "windup"
		mode_ends_at = now + duration
		facing = toward
		return {"velocity_x": 0.0, "events": events}

	if same_floor and distance <= arch.aggro_range:
		var at_edge: bool = (toward < 0 and input.x <= input.home_left) or (toward > 0 and input.x >= input.home_right)
		mode = "chase"
		facing = toward
		return {"velocity_x": 0.0 if at_edge else toward * arch.chase_speed, "events": events}

	var direction := patrol_direction
	if input.x <= input.home_left:
		direction = 1
	if input.x >= input.home_right:
		direction = -1
	mode = "patrol"
	patrol_direction = direction
	facing = direction
	return {"velocity_x": direction * arch.patrol_speed, "events": events}


## 回傳 {"dealt": int, "blocked_by_shell": bool, "killed": bool}
func damage(amount: float, now: float) -> Dictionary:
	if mode == "dead" or amount <= 0.0:
		return {"dealt": 0, "blocked_by_shell": false, "killed": false}
	if shell_intact:
		return {"dealt": 0, "blocked_by_shell": true, "killed": false}
	var multiplier: float = Tuning.FEEL.shell_break_damage_multiplier if now < vulnerable_until else 1.0
	var dealt := roundi(amount * multiplier)
	health = maxi(0, health - dealt)
	if health == 0:
		mode = "dead"
		return {"dealt": dealt, "blocked_by_shell": false, "killed": true}
	# 預備中的大招不會被輕攻擊打斷，其他狀態吃短硬直
	var interruptible := mode != "windup" and mode != "stagger"
	if interruptible and arch.hit_stagger_ms > 0:
		mode = "stagger"
		mode_ends_at = now + arch.hit_stagger_ms
	return {"dealt": dealt, "blocked_by_shell": false, "killed": false}


## 被完美格擋：打斷預備和出招，僵直 ms
func parried(now: float, ms: float) -> bool:
	if mode == "dead":
		return false
	mode = "stagger"
	mode_ends_at = now + ms
	return true


## 舉燈照著時累積照射時間，滿了碎殼並僵直 3 秒。回傳 {"broke": bool, "progress": float}
func expose_shell(lit: bool, delta_ms: float, now: float, break_after_ms: float) -> Dictionary:
	if not shell_intact or mode == "dead":
		return {"broke": false, "progress": 0.0 if shell_intact else 1.0}
	shell_exposure_ms = minf(break_after_ms, shell_exposure_ms + minf(delta_ms, 100.0)) if lit else 0.0
	if shell_exposure_ms >= break_after_ms:
		shell_intact = false
		mode = "stagger"
		mode_ends_at = now + Tuning.FEEL.shell_break_stagger_ms
		vulnerable_until = now + Tuning.FEEL.shell_break_stagger_ms
		return {"broke": true, "progress": 1.0}
	return {"broke": false, "progress": shell_exposure_ms / break_after_ms}


## 提燈蛾：會撲向舉起的燈，不舉燈時在家附近繞圈
static func step_moth(pos: Vector2, home: Vector2, target: Vector2, raised: bool, delta_ms: float, now: float) -> Vector2:
	var dt := minf(delta_ms, 50.0) / 1000.0
	var offset := target - pos
	var distance := offset.length()
	if raised and distance < 560.0 and distance > 1.0:
		return pos + offset / distance * 210.0 * dt
	var orbit := Vector2(home.x + cos(now / 600.0) * 36.0, home.y + sin(now / 430.0) * 18.0)
	return pos + (orbit - pos) * minf(1.0, dt * 2.4)
