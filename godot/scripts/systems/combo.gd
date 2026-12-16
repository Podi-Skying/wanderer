class_name Combo
extends RefCounted
## 提燈斬三段連擊的狀態機（純邏輯）。一段 = windup → active → recovery。
## 收招最後 combo_chain_window_ms 內按攻擊會接下一段；windup/active 時按會先記住。

var phase := "idle"   # idle / windup / active / recovery
var step := 0
var phase_ends_at := 0.0
var queued := false
var hit_resolved := false


static func damage_for(s: int) -> int:
	var table: Array = Tuning.FEEL.combo_damage
	return table[clampi(s, 1, table.size()) - 1]


static func is_finisher(s: int) -> bool:
	return s >= Tuning.FEEL.combo_damage.size()


func _start_step(s: int, now: float) -> void:
	phase = "windup"
	step = s
	phase_ends_at = now + Tuning.FEEL.combo_windup_ms
	queued = false
	hit_resolved = false


func reset() -> void:
	phase = "idle"
	step = 0
	phase_ends_at = 0.0
	queued = false
	hit_resolved = false


## 按下攻擊；回傳這一刻發生的事件（{"type": "swing", "step": n}）
func press(now: float) -> Array:
	var max_step: int = Tuning.FEEL.combo_damage.size()
	if phase == "idle":
		_start_step(1, now)
		return [{"type": "swing", "step": 1}]
	if phase == "recovery":
		var chain_opens_at: float = phase_ends_at - Tuning.FEEL.combo_chain_window_ms
		if now >= chain_opens_at and step < max_step:
			queued = true
		return []
	if step < max_step:
		queued = true
	return []


## 每一幀推進；一幀可能跨過好幾個階段
func advance(now: float) -> Array:
	var events: Array = []
	var guard := 0
	while guard < 6 and phase != "idle" and now >= phase_ends_at:
		guard += 1
		if phase == "windup":
			phase = "active"
			phase_ends_at += Tuning.FEEL.combo_active_ms
			events.append({"type": "hit_window", "step": step})
		elif phase == "active":
			phase = "recovery"
			phase_ends_at += Tuning.FEEL.combo_recovery_ms
		else:
			if queued and step < Tuning.FEEL.combo_damage.size():
				var next_step := step + 1
				_start_step(next_step, phase_ends_at)
				events.append({"type": "swing", "step": next_step})
			else:
				events.append({"type": "end", "step": step})
				reset()
	return events


func is_striking() -> bool:
	return phase == "windup" or phase == "active"
