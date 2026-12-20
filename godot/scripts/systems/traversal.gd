class_name Traversal
extends RefCounted
## 探索能力對移動的影響（純邏輯）。

const QUICKSAND_SINK_LIMIT_PX := 70.0
const INK_LINE_RANGE_PX := 260.0


static func can_air_dash(grounded: bool, air_dash_used: bool, has_mist_step: bool) -> bool:
	if grounded:
		return true
	return has_mist_step and not air_dash_used


## 掉坑、碰危險區後的提示（月下鳴鐘機制 4/6）：教長按跳高；有「霧行」才提空中閃避
static func fall_hint(has_mist_step: bool, touch: bool) -> String:
	var jump := "長按跳躍可以跳得更高" if touch else "長按 Space 跳得更高"
	if not has_mist_step:
		return jump
	return jump + ("　・　空中也能閃避一次" if touch else "　・　空中按 Shift 閃避")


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
## 地面段兩端各留 margin、避開擋路的石塊、深流沙和荊棘（傷害範圍再往外 margin）；浮空平台（霧中平台會消失）不算。
## same_segment = true 時只在 x 所在的那段地面裡找：掉坑時傳起跳那一側的 x，就不會被放到坑的另一邊（任務 #1）。
## 之前直接回到「最後站過的 x」，站過霧中平台的話會被放回坑上，一直摔死。
static func safe_ground_x(x: float, ground: Array, blocks: Array, sands: Array, margin: float = 70.0,
		thorns: Array = [], same_segment: bool = false) -> float:
	var spans: Array = []
	var home := segment_at(x, ground) if same_segment else -1
	for i in ground.size():
		if home >= 0 and i != home:
			continue
		var seg: Dictionary = ground[i]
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
	for row in thorns:
		# 荊棘的傷害範圍是 x - 10 到 x + width + 10（main.gd _check_thorns）
		cuts.append([float(row.x) - THORN_REACH - margin, float(row.x) + float(row.width) + THORN_REACH + margin])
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
	if spans.is_empty() and home >= 0:
		# 起跳那一段整段都不安全（不應該發生）：退回不限地面段
		return safe_ground_x(x, ground, blocks, sands, margin, thorns, false)
	var best := x
	var best_d := INF
	for span in spans:
		var c := clampf(x, span[0], span[1])
		if absf(c - x) < best_d:
			best_d = absf(c - x)
			best = c
	return best


## 荊棘傷害範圍超出圖的寬度（main.gd _check_thorns 的 ±10）
const THORN_REACH := 10.0


## x 在第幾段地面上（坑上、水池上回傳 -1）
static func segment_at(x: float, ground: Array) -> int:
	for i in ground.size():
		if x >= float(ground[i].from) and x <= float(ground[i].to):
			return i
	return -1


## 站的是地面本身（不是棧板、霧中平台、石塊頂、水池底）：高度在地面線上、x 在某段地面裡
static func on_ground(pos: Vector2, ground: Array, ground_top: float) -> bool:
	return absf(pos.y - ground_top) <= 8.0 and segment_at(pos.x, ground) >= 0


## 被深流沙吞下去後要回到的 x：從哪一側走（或跳）進來就回到那一側外面（之後還要再過一次 safe_ground_x）。
## entered_x 是走進流沙前最後站穩的 x（track_footing 的 safe，流沙裡不更新），所以在流沙外面：
## 在流沙左邊就回左邊、右邊就回右邊。之前用流沙中線判斷，空中閃避跳過中線會被送到對岸（QA P3）。
## entered_x 落在流沙裡（例如一開場就站在流沙上，不該發生）才退回用中線。
static func sink_exit_x(zone: Dictionary, entered_x: float) -> float:
	var from := float(zone.from)
	var to := float(zone.to)
	var left := from - 60.0
	var right := to + 60.0
	if entered_x < from:
		return left
	if entered_x > to:
		return right
	return left if entered_x <= (from + to) / 2.0 else right


## 每格更新主角「最後站穩的位置」（player.gd 呼叫）：
## - safe：站在任何地方（含棧板、霧中平台），但不在流沙裡、也沒在下陷。深流沙吞下去時用它判斷從哪一側進來。
## - ground：只算站在地面本身（不是棧板、霧中平台、石塊頂、水池底）。掉坑時用它回到起跳那一側（任務 #1）。
## 回傳 {"safe", "ground"}
static func track_footing(safe_x: float, ground_x: float, pos: Vector2, grounded: bool, sink: float,
		ground: Array, ground_top: float, sands: Array) -> Dictionary:
	var out := {"safe": safe_x, "ground": ground_x}
	if not grounded or sink > 0.0:
		return out
	if quicksand_at(sands, pos.x) == null:
		out.safe = pos.x
	if on_ground(pos, ground, ground_top):
		out.ground = pos.x
	return out


## 掉坑後回來的 x：用最後站在地面本身的 x（ground_x），只在那一段地面裡找安全點，所以回到起跳那一側。
## 不能用 safe_x：站在霧中平台右段時 safe_x 在坑上靠右，會被放到坑的另一邊（任務 #1、QA P3）。
static func pit_return_x(_safe_x: float, ground_x: float, ground: Array, blocks: Array, sands: Array, thorns: Array) -> float:
	return safe_ground_x(ground_x, ground, blocks, sands, 70.0, thorns, true)
