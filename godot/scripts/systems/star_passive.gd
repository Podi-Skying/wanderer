class_name StarPassive
extends RefCounted
## 星辰人格的四個群組被動（企劃 7.3 的初版）。
## 純邏輯：main 把戰鬥裡發生的事丟進 feed()，再問它這一擊、這次受傷要怎麼算。
## 群組由 Personality 決定；人格只影響被動，不鎖任何主要技能。

const MAX_CHARGE := 100.0
## 同一次閃避碰到好幾下只算一次
const MIX_WINDOW_MS := 900.0
## 守序：上次受傷後要撐這麼久，連擊收尾才算「穩定」
const STEADY_MS := 2500.0

const DEFS := {
	# 解析：閃過攻擊、打出收尾都在讀對手；滿了下一擊打弱點
	"analyst": {"gain": {"dodge": 34.0, "finisher": 22.0, "hit": 4.0}, "strike_mult": 1.8},
	# 共鳴：點燈、打倒敵人、挨打都在累積；滿了擋下一次傷害並回燈火
	"diplomat": {"gain": {"lamp": 50.0, "kill": 16.0, "hurt": 20.0, "hit": 5.0}, "energy": 30.0},
	# 守序：精準閃避和沒被打斷的完整連擊；滿了一段時間減傷、不被打退
	"sentinel": {"gain": {"dodge": 26.0, "steady_finisher": 30.0, "hit": 3.0}, "duration_ms": 5000.0, "damage_mult": 0.5},
	# 本能：閃避和換著用不同招；滿了一段時間跑更快、星火冷卻減半
	"explorer": {"gain": {"dodge": 30.0, "mix": 16.0, "hit": 3.0}, "duration_ms": 4000.0, "speed_mult": 1.25, "cooldown_mult": 0.5},
}

var group := ""
var charge := 0.0
var active_until := -1.0
## 解析的「下一擊」、共鳴的「護盾」
var primed := false
var last_hurt_at := -100000.0
var _last_dodge_id := -1.0
var _last_action := ""
var _last_action_at := -100000.0


func set_group(g: String) -> void:
	if g == group:
		return
	group = g if DEFS.has(g) else ""
	charge = 0.0
	active_until = -1.0
	primed = false


func ratio() -> float:
	return clampf(charge / MAX_CHARGE, 0.0, 1.0)


func is_active(now: float) -> bool:
	return primed or now < active_until


## 丟進一件事；回傳 true 代表這一下剛好集滿、被動發動了
func feed(event: String, now: float) -> bool:
	if group == "":
		return false
	if event == "hurt":
		last_hurt_at = now
	if event == "finisher" and group == "sentinel" and now - last_hurt_at >= STEADY_MS:
		event = "steady_finisher"
	if is_active(now):
		return false
	var gain: float = DEFS[group].gain.get(event, 0.0)
	if gain <= 0.0:
		return false
	charge += gain
	if charge < MAX_CHARGE:
		return false
	charge = 0.0
	if group == "analyst" or group == "diplomat":
		primed = true
	else:
		active_until = now + float(DEFS[group].duration_ms)
	return true


## 閃避時剛好躲過一下；dash_id 用閃避的結束時間，同一次只算一次
func dodge(dash_id: float, now: float) -> bool:
	if dash_id == _last_dodge_id:
		return false
	_last_dodge_id = dash_id
	return feed("dodge", now)


## 記下用了哪一招（attack / dash / starfire / jump），換招夠快就算本能
func action(kind: String, now: float) -> bool:
	var mixed := _last_action != "" and kind != _last_action and now - _last_action_at <= MIX_WINDOW_MS
	_last_action = kind
	_last_action_at = now
	return feed("mix", now) if mixed else false


## 這一擊的倍率（先看不用掉；打中了再 consume_strike）
func strike_mult() -> float:
	return float(DEFS.analyst.strike_mult) if group == "analyst" and primed else 1.0


func consume_strike() -> void:
	if group == "analyst":
		primed = false


## 受傷前問一下：回傳 {amount, knockback, absorbed}
func incoming(amount: int, now: float) -> Dictionary:
	if group == "diplomat" and primed:
		primed = false
		return {"amount": 0, "knockback": false, "absorbed": true}
	if group == "sentinel" and now < active_until:
		return {"amount": maxi(1, ceili(amount * float(DEFS.sentinel.damage_mult))), "knockback": false, "absorbed": false}
	return {"amount": amount, "knockback": true, "absorbed": false}


## 共鳴發動時回多少燈火
func energy_on_trigger() -> float:
	return float(DEFS.diplomat.energy) if group == "diplomat" else 0.0


func speed_mult(now: float) -> float:
	return float(DEFS.explorer.speed_mult) if group == "explorer" and now < active_until else 1.0


func cooldown_mult(now: float) -> float:
	return float(DEFS.explorer.cooldown_mult) if group == "explorer" and now < active_until else 1.0


## 發動時的提示：解鎖星辰前不說名字，只說星光有反應
func trigger_text() -> String:
	if not Personality.unlocked():
		return "星光回應了你"
	var info: Dictionary = Personality.GROUPS.get(group, {})
	return String(info.get("passive", "星光回應了你"))
