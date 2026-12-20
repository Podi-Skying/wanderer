class_name BossBrain
extends RefCounted
## 七夜頭目共用的戰鬥流程（純邏輯）。
## - 每一招都有預警，最短 minimum_telegraph_ms。
## - 第二階段長出夜殼，舉燈照滿 shell_break_ms 才碎；碎後僵直、兩倍傷害。
## - 第三階段的大招之後會跪下喘息。
## - 第一階段的傷害停在第二階段門檻，不讓一擊跳過夜殼。
## - 半血狂怒（月下鳴鐘機制 5/6）：生命降到 ENRAGE_AT 以下，出招預警變短、空檔變短，
##   近身招（COMBO_ATTACKS）打完隔一下再補一刀（連斬），補刀一樣有預警。

var boss_def: Dictionary
var mode := "dormant"   # dormant / awakening / idle / windup / recover / kneel / stagger / roar / defeated
var mode_ends_at := 0.0
var health := 0
var phase := 1
var pattern_index := 0
var attack := ""
var shell_intact := false
var shell_exposure_ms := 0.0
var shell_regrow_at := 0.0
var vulnerable_until := 0.0
var enraged := false
## 連斬：這一刀打完要補的招（空字串＝不補）
var followup := ""
var _is_followup := false

const ENRAGE_AT := 0.5
const ENRAGE_WINDUP_MULT := 0.75
const ENRAGE_GAP_MULT := 0.7
## 連斬第二刀：前一刀收招後隔多久開始預警、預警是原本的幾倍（不短於最短預警）
const COMBO_GAP_MS := 280.0
const COMBO_WINDUP_MULT := 0.6
const COMBO_ATTACKS := ["slam", "charge"]


func _init(definition: Dictionary) -> void:
	boss_def = definition
	health = definition.max_health


func phase_for_health(h: int) -> int:
	# 和 damage 的鎖血用同一個整數門檻，否則調整生命後可能永遠卡在第一階段。
	if h <= roundi(boss_def.max_health * boss_def.phase_three_at):
		return 3
	if h <= _phase_two_health():
		return 2
	return 1


func _phase_two_health() -> int:
	return roundi(boss_def.max_health * boss_def.phase_two_at)


func awaken(now: float) -> void:
	if mode == "dormant":
		mode = "awakening"
		mode_ends_at = now + boss_def.awakening_ms


func windup_ms(attack_name: String, p: int) -> float:
	var base: float = boss_def.attacks[attack_name].windup_ms[p - 1]
	if enraged:
		base *= ENRAGE_WINDUP_MULT
	return maxf(Tuning.FEEL.minimum_telegraph_ms, base)


func _idle_gap() -> float:
	return float(boss_def.idle_gap_ms[phase - 1]) * (ENRAGE_GAP_MULT if enraged else 1.0)


## 狂怒的生命門檻（boss_def 可用 enrage_at 覆寫）
func enrage_health() -> int:
	return roundi(boss_def.max_health * float(boss_def.get("enrage_at", ENRAGE_AT)))


func step(now: float) -> Array:
	var events: Array = []
	if mode == "dormant" or mode == "defeated":
		return events
	if boss_def.shell_in_phase_two and phase == 2 and not shell_intact and shell_regrow_at > 0.0 \
			and now >= shell_regrow_at and mode != "stagger":
		shell_intact = true
		shell_exposure_ms = 0.0
		shell_regrow_at = 0.0
		events.append({"type": "shell_grown"})
	if now < mode_ends_at:
		return events
	match mode:
		"awakening":
			events.append({"type": "awakened"})
			mode = "idle"
			mode_ends_at = now + Tuning.FEEL.boss_opening_gap_ms
		"recover" when followup != "":
			# 連斬第二刀：同一招再預警一次（較短，但不短於最短預警）
			var again := followup
			followup = ""
			var dur := maxf(Tuning.FEEL.minimum_telegraph_ms, windup_ms(again, phase) * COMBO_WINDUP_MULT)
			events.append({"type": "telegraph", "attack": again, "duration_ms": dur,
				"count": boss_def.attacks[again].count[phase - 1], "followup": true})
			mode = "windup"
			mode_ends_at = now + dur
			attack = again
		"roar", "stagger", "kneel", "recover":
			# 被打斷（僵直、轉階段）就不補刀
			followup = ""
			_is_followup = false
			mode = "idle"
			mode_ends_at = now + _idle_gap()
		"idle":
			var pattern: Array = boss_def.patterns[phase - 1]
			var next_attack: String = pattern[pattern_index % pattern.size()]
			var duration := windup_ms(next_attack, phase)
			var count: int = boss_def.attacks[next_attack].count[phase - 1]
			events.append({"type": "telegraph", "attack": next_attack, "duration_ms": duration, "count": count})
			mode = "windup"
			mode_ends_at = now + duration
			attack = next_attack
			pattern_index += 1
		"windup":
			var used: String = attack if attack != "" else boss_def.patterns[0][0]
			var spec: Dictionary = boss_def.attacks[used]
			var second := _is_followup
			_is_followup = false
			events.append({
				"type": "strike", "attack": used, "damage": spec.damage[phase - 1],
				"reach": spec.reach, "count": spec.count[phase - 1],
			})
			attack = ""
			if phase == 3 and boss_def.big_moves.has(used):
				events.append({"type": "kneel", "duration_ms": boss_def.kneel_ms})
				mode = "kneel"
				mode_ends_at = now + boss_def.recover_ms + boss_def.kneel_ms
			elif enraged and not second and COMBO_ATTACKS.has(used):
				followup = used
				_is_followup = true
				mode = "recover"
				mode_ends_at = now + COMBO_GAP_MS
			else:
				mode = "recover"
				mode_ends_at = now + boss_def.recover_ms
	return events


## 回傳 {"dealt": int, "blocked_by_shell": bool, "events": Array}
func damage(amount: float, now: float) -> Dictionary:
	if mode in ["defeated", "dormant", "awakening"] or amount <= 0.0:
		return {"dealt": 0, "blocked_by_shell": false, "events": []}
	if shell_intact:
		return {"dealt": 0, "blocked_by_shell": true, "events": []}
	var multiplier: float = Tuning.FEEL.shell_break_damage_multiplier if now < vulnerable_until else 1.0
	var dealt := roundi(amount * multiplier)
	var phase_two_health := _phase_two_health()
	if phase == 1 and health - dealt < phase_two_health:
		dealt = health - phase_two_health
	health = maxi(0, health - dealt)
	var events: Array = []
	if health == 0:
		events.append({"type": "defeated"})
		mode = "defeated"
		attack = ""
		shell_intact = false
		return {"dealt": dealt, "blocked_by_shell": false, "events": events}
	if not enraged and health <= enrage_health():
		enraged = true
		events.append({"type": "enrage"})
	var new_phase := phase_for_health(health)
	if new_phase != phase:
		followup = ""
		_is_followup = false
		events.append({"type": "phase", "phase": new_phase})
		phase = new_phase
		pattern_index = 0
		attack = ""
		mode = "roar"
		mode_ends_at = now + boss_def.roar_ms
		vulnerable_until = 0.0
		if new_phase == 2 and boss_def.shell_in_phase_two:
			shell_intact = true
			shell_exposure_ms = 0.0
			shell_regrow_at = 0.0
			events.append({"type": "shell_grown"})
		else:
			shell_intact = false
			shell_regrow_at = 0.0
	return {"dealt": dealt, "blocked_by_shell": false, "events": events}


## 被完美格擋：出招中斷、僵直 ms（不碎殼、不換階段）
func parried(now: float, ms: float) -> bool:
	if mode in ["defeated", "dormant", "awakening", "roar"]:
		return false
	mode = "stagger"
	attack = ""
	followup = ""
	_is_followup = false
	mode_ends_at = now + ms
	return true


## 舉燈照夜殼累積時間，滿 shell_break_ms 碎殼。回傳 {"broke": bool, "progress": float}
func expose_shell(lit: bool, delta_ms: float, now: float) -> Dictionary:
	if not shell_intact or mode == "defeated":
		return {"broke": false, "progress": 0.0}
	shell_exposure_ms = minf(boss_def.shell_break_ms, shell_exposure_ms + minf(delta_ms, 100.0)) if lit else 0.0
	if shell_exposure_ms < boss_def.shell_break_ms:
		return {"broke": false, "progress": shell_exposure_ms / boss_def.shell_break_ms}
	shell_intact = false
	shell_exposure_ms = 0.0
	mode = "stagger"
	attack = ""
	mode_ends_at = now + Tuning.FEEL.shell_break_stagger_ms
	vulnerable_until = now + Tuning.FEEL.shell_break_stagger_ms
	shell_regrow_at = now + Tuning.FEEL.shell_break_stagger_ms + boss_def.shell_regrow_ms
	return {"broke": true, "progress": 1.0}


## 震地是否打中：只打地面上的人
static func ground_slam_hits(boss_x: float, player_x: float, player_grounded: bool, reach: float) -> bool:
	return player_grounded and absf(player_x - boss_x) <= reach


## 衝撞：頭目這一格從 from_x 衝到 to_x，主角在路徑上（左右各放寬 60）且離地不到 70 就被撞到
static func charge_hits(from_x: float, to_x: float, player_x: float, height_above_ground: float) -> bool:
	var left := minf(from_x, to_x)
	var right := maxf(from_x, to_x)
	return player_x >= left - 60.0 and player_x <= right + 60.0 and height_above_ground < 70.0


## 彈幕落點：第一發瞄準主角，其餘左右交錯平均散開，都留在競技場內
static func volley_targets(count: int, player_x: float, arena_left: float, arena_right: float) -> Array:
	var first := clampf(player_x, arena_left + 60.0, arena_right - 60.0)
	var targets := [first]
	var span := arena_right - arena_left - 120.0
	for i in range(1, count):
		var side := 1.0 if i % 2 == 0 else -1.0
		var offset := side * ceilf(i / 2.0) * span / float(count + 1)
		targets.append(clampf(first + offset, arena_left + 60.0, arena_right - 60.0))
	return targets
