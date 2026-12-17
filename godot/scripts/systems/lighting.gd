class_name Lighting
extends RefCounted
## 打光的規則。畫面先用 CanvasModulate 壓暗到四成多，PointLight2D 是加上去的光；
## 兩盞光疊在一起時加起來會超過原本的亮度、整片爆白（Kai 12/17 回報）。
## 規則：單盞燈的 energy 不超過 1；提燈靠近已點亮的燈臺時自動收小；星火也一樣（任務 #9）。

const LAMP_ENERGY := 0.7
## 提燈在燈臺旁最多收到原本的 45%
const MIN_LANTERN := 0.45
## 燈臺光影響的半徑
const LAMP_REACH := 320.0
## 星火的光：小、偏琥珀（不要青白），單獨時 0.55
const STARFIRE_ENERGY := 0.55
const STARFIRE_COLOR := Color(1.0, 0.7, 0.36)
const STARFIRE_SCALE := 0.5
## 星火在點亮的燈臺或提燈旁最多收到 35%
const MIN_STARFIRE := 0.35
## 提燈光影響星火的半徑（星火剛射出時就在提燈旁）
const LANTERN_REACH := 220.0


## 提燈的亮度倍率：離最近一盞點亮的燈臺越近越暗
static func lantern_exposure(lantern: Vector2, lit_points: Array) -> float:
	var k := 1.0
	for p in lit_points:
		var d := lantern.distance_to(p)
		var near := clampf(1.0 - d / LAMP_REACH, 0.0, 1.0)
		k = minf(k, lerpf(1.0, MIN_LANTERN, near))
	return k


## 星火的燈光亮度：靠近點亮的燈臺或主角的提燈就收小，三盞疊在一起也不會洗白
static func starfire_energy(at: Vector2, lit_points: Array, lantern: Vector2) -> float:
	var k := 1.0
	for p in lit_points:
		var near := clampf(1.0 - at.distance_to(p) / LAMP_REACH, 0.0, 1.0)
		k = minf(k, lerpf(1.0, MIN_STARFIRE, near))
	var near_lantern := clampf(1.0 - at.distance_to(lantern) / LANTERN_REACH, 0.0, 1.0)
	k = minf(k, lerpf(1.0, MIN_STARFIRE, near_lantern))
	return STARFIRE_ENERGY * k
