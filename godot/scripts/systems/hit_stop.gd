class_name HitStop
extends RefCounted
## 打擊停頓（hitstop）。照 ChatGPT 的建議獨立成一個系統，不動 Engine.time_scale。
## 遊戲裡的計時都看 clock_ms：停頓時它不走，所以閃避、無敵、土狼時間、
## 敵人預備這些計時不會被停頓吃掉；停頓中按的鍵由主角先記下，停頓結束再用。

## 單次停頓最長多久，避免連續命中把畫面卡住
const MAX_MS := 120.0

var clock_ms := 0.0
var frozen_left_ms := 0.0


## 要求停頓。重疊時取比較長的剩餘時間，不會疊加。
func request(ms: float) -> void:
	frozen_left_ms = maxf(frozen_left_ms, clampf(ms, 0.0, MAX_MS))


func is_frozen() -> bool:
	return frozen_left_ms > 0.0


## 每個物理影格呼叫一次。回傳這一格是否停頓中。
func advance(delta_ms: float) -> bool:
	if frozen_left_ms > 0.0:
		frozen_left_ms = maxf(0.0, frozen_left_ms - delta_ms)
		return true
	clock_ms += delta_ms
	return false


func reset() -> void:
	clock_ms = 0.0
	frozen_left_ms = 0.0
