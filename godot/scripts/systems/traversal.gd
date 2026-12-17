class_name Traversal
extends RefCounted
## 探索能力對移動的影響（純邏輯，Phaser 版 src/game/systems/traversal.ts）。

const QUICKSAND_SINK_LIMIT_PX := 70.0
const INK_LINE_RANGE_PX := 260.0


static func can_air_dash(grounded: bool, air_dash_used: bool, has_mist_step: bool) -> bool:
	if grounded:
		return true
	return has_mist_step and not air_dash_used


static func max_jumps(has_paper_kite: bool) -> int:
	return 2 if has_paper_kite else 1


## 流沙的效果：沒有沙行時變慢、跳不高；深流沙還會往下陷
static func quicksand_effect(zone, has_sand_walk: bool) -> Dictionary:
	if zone == null or has_sand_walk:
		return {"speed": 1.0, "jump": 1.0, "sink_per_second": 0.0}
	if zone.deep:
		return {"speed": 0.35, "jump": 0.55, "sink_per_second": 60.0}
	return {"speed": 0.55, "jump": 0.8, "sink_per_second": 0.0}


static func quicksand_at(zones: Array, x: float):
	for zone in zones:
		if x >= float(zone.from) and x <= float(zone.to):
			return zone
	return null


## 影偶：閃避中撞上裂牆（牆面前 40px 內）就把牆撞碎
static func puppet_breaks_wall(dashing: bool, has_puppet: bool, player_front_x: float, wall_x: float, facing: int) -> bool:
	if not dashing or not has_puppet:
		return false
	var distance := wall_x - player_front_x if facing > 0 else player_front_x - wall_x
	return distance >= -20.0 and distance <= 40.0


## 墨線：找最近、在範圍內、而且不在腳下太低的墨鉤
static func nearest_ink_hook(hooks: Array, x: float, y: float, has_ink_line: bool):
	if not has_ink_line:
		return null
	var best = null
	var best_distance := INF
	for hook in hooks:
		var distance := Vector2(float(hook.x) - x, float(hook.y) - y).length()
		if distance <= INK_LINE_RANGE_PX and float(hook.y) < y + 20.0 and distance < best_distance:
			best = hook
			best_distance = distance
	return best


## 從墨鉤甩出去的速度：往鉤子的方向，並帶一點向上
static func ink_line_launch(from: Vector2, hook) -> Vector2:
	var d := Vector2(float(hook.x), float(hook.y)) - from
	var length := maxf(1.0, d.length())
	var speed := 720.0
	return Vector2(d.x / length * speed, minf(-380.0, d.y / length * speed))


## 掉坑或倒下後回來的位置：離 x 最近、確定站得住的地面。
## 地面段兩端各留 margin、避開擋路的石塊和深流沙；浮空平台（霧中平台會消失）不算。
## 之前直接回到「最後站過的 x」，站過霧中平台的話會被放回坑上，一直摔死。
static func safe_ground_x(x: float, ground: Array, blocks: Array, sands: Array, margin: float = 70.0) -> float:
	var spans: Array = []
	for seg in ground:
		var a := float(seg.from) + margin
		var b := float(seg.to) - margin
		if b > a:
			spans.append([a, b])
	var cuts: Array = []
	for block in blocks:
		cuts.append([float(block.x) - margin, float(block.x) + float(block.width) + margin])
	for sand in sands:
		if sand.get("deep", false):
			cuts.append([float(sand.from) - margin, float(sand.to) + margin])
	for cut in cuts:
		var next: Array = []
		for span in spans:
			if cut[1] <= span[0] or cut[0] >= span[1]:
				next.append(span)
				continue
			if cut[0] > span[0]:
				next.append([span[0], cut[0]])
			if cut[1] < span[1]:
				next.append([cut[1], span[1]])
		spans = next
	var best := x
	var best_d := INF
	for span in spans:
		var c := clampf(x, span[0], span[1])
		if absf(c - x) < best_d:
			best_d = absf(c - x)
			best = c
	return best
