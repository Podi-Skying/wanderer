class_name Night
extends RefCounted
## 七夜的關卡資料，從 res://data/nights.json 讀進來（最早由 godot/tools/export_nights.py 從 Phaser 版轉出；
## 2026-12-17 起由設計部直接改這個檔，不再重跑轉檔）。
## 一開始是第一夜；換夜用 Night.load_night(i)。座標都是世界座標（px），地面頂端是 600。

const DATA_PATH := "res://data/nights.json"
const INT_KEYS := ["damage", "count", "max_health", "attack_damage", "contact_damage", "lamp_shards", "star_sand", "health"]

const THORN_CYCLE := {"out_ms": 1600.0, "in_ms": 700.0, "damage": 10}

const STRAW_DOLL := {
	"id": "fog-straw-doll", "name": "霧林草偶", "max_health": 42,
	"patrol_speed": 55.0, "chase_speed": 120.0, "aggro_range": 420.0, "attack_range": 120.0, "hit_reach": 130.0,
	"windup_ms": 520.0, "recover_ms": 650.0, "attack_damage": 10, "contact_damage": 6, "lunge_px": 46.0,
	"shelled": false, "hit_stagger_ms": 260.0, "lamp_shards": 1, "star_sand": 3,
}

const SHELLED_STRAW_DOLL := {
	"id": "mist-shelled-doll", "name": "霧殼草偶", "max_health": 70,
	"patrol_speed": 55.0, "chase_speed": 100.0, "aggro_range": 420.0, "attack_range": 120.0, "hit_reach": 130.0,
	"windup_ms": 640.0, "recover_ms": 650.0, "attack_damage": 14, "contact_damage": 6, "lunge_px": 60.0,
	"shelled": true, "hit_stagger_ms": 180.0, "lamp_shards": 2, "star_sand": 6,
}

const MOTH := {"health": 12, "contact_damage": 8, "star_sand": 2}

static var all: Array = _read_all()
static var index := 0
static var def: Dictionary = {}
static var WIDTH := 6400.0
static var GROUND_TOP := 600.0
static var HERO_START_X := 160.0
static var ARENA_LEFT := 5120.0
static var ARENA_RIGHT := 6400.0
static var ARENA_GATE_X := 5180.0
static var BOSS_X := 6020.0
## 關底石門（出口）的位置
static var STONE_GATE_X := 6250.0
## 地面段，中間的缺口就是坑
static var GROUND_SEGMENTS: Array = []
## 單向平台（從下面可以跳上去）
static var LEDGES: Array = []
## 沙文平台：只有舉燈時（以及放開後 2 秒內）才踩得到
static var VEILED_PLATFORMS: Array = []
static var THORN_ROWS: Array = []
## 後面幾夜才用到的地形：流沙、可打破的牆、水池、墨鉤
static var QUICKSAND: Array = []
static var BLOCKS: Array = []
static var POOLS: Array = []
static var HOOKS: Array = []
static var LAMP_STANDS: Array = []
static var TUTORIAL_HINTS: Array = []
## 每隻敵人自帶數值（archetype）、巡邏範圍和外觀
static var ENEMY_SPAWNS: Array = []
static var MOTH_SPAWNS: Array = []
static var STONE_GATE_BOSS: Dictionary = {}
static var BOSS_LINES: Dictionary = {}
static var _booted := _boot()


static func _boot() -> bool:
	load_night(0)
	return true


## 荊棘目前是否伸出
static func thorns_out(now: float, offset_ms: float = 0.0) -> bool:
	var period: float = THORN_CYCLE.out_ms + THORN_CYCLE.in_ms
	var t := fposmod(now + offset_ms, period)
	return t < THORN_CYCLE.out_ms


## 沙文平台是否實體化：舉燈中，或放開後還在 2 秒內
static func veiled_platform_solid(raised: bool, last_raised_at: float, now: float) -> bool:
	return raised or now - last_raised_at <= Tuning.FEEL.veiled_platform_linger_ms


static func archetype(kind: String) -> Dictionary:
	return SHELLED_STRAW_DOLL if kind == "shelled" else STRAW_DOLL


## 讀進所有夜晚。JSON 的數字都會變成 float，這裡把該是整數的欄位轉回 int
static func _read_all() -> Array:
	var text := FileAccess.get_file_as_string(DATA_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_ARRAY:
		push_error("讀不到夜晚資料：" + DATA_PATH)
		return []
	return _fix_ints(parsed, "")


static func _fix_ints(value: Variant, key: String) -> Variant:
	if value is Dictionary:
		var out := {}
		for k in value:
			out[k] = _fix_ints(value[k], k)
		return out
	if value is Array:
		return value.map(func(v): return _fix_ints(v, key))
	if key in INT_KEYS and value is float:
		return int(value)
	return value


## 這一夜的調色盤顏色（nights.json 存成 0xRRGGBB 整數）
static func color(key: String, fallback: Color = Color.WHITE) -> Color:
	var palette: Dictionary = def.get("palette", {})
	if not palette.has(key):
		return fallback
	var c := Color.hex((int(palette[key]) << 8) | 0xff)
	# 色調蓋在霧林圖上會整片變暗，往白拉 25% 保住能看清楚的亮度
	return c.lerp(Color.WHITE, 0.25) if key.ends_with("_tint") else c


## 夜色：第一夜 0.58，越深的夜整體越暗
static func darkness_scale() -> float:
	var palette: Dictionary = def.get("palette", {})
	return clampf(1.0 - (float(palette.get("darkness", 0.58)) - 0.58) * 1.5, 0.8, 1.1)


static func count() -> int:
	return all.size()


## 換到第 i 夜（從 0 開始）
static func load_night(i: int) -> void:
	index = clampi(i, 0, all.size() - 1)
	def = all[index]
	WIDTH = float(def.width)
	GROUND_TOP = float(def.ground_top)
	HERO_START_X = float(def.hero_start_x)
	ARENA_LEFT = float(def.arena_left)
	ARENA_RIGHT = float(def.arena_right)
	ARENA_GATE_X = float(def.arena_gate_x)
	BOSS_X = float(def.boss_x)
	STONE_GATE_X = float(def.exit_x)
	GROUND_SEGMENTS = def.ground
	LEDGES = def.ledges
	VEILED_PLATFORMS = def.veiled
	THORN_ROWS = def.thorns
	QUICKSAND = def.quicksand
	BLOCKS = def.blocks
	POOLS = def.pools
	HOOKS = def.hooks
	LAMP_STANDS = def.lamps
	TUTORIAL_HINTS = def.hints
	ENEMY_SPAWNS = def.enemies
	MOTH_SPAWNS = def.moths.map(func(m): return Vector2(m.x, m.y))
	STONE_GATE_BOSS = def.boss.def
	BOSS_LINES = def.boss.lines
