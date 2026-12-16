class_name NightOne
extends RefCounted
## 第一夜「霧林邊境」的關卡資料。從 Phaser 版 src/game/data/nightOneLevel.ts 搬過來。
## 座標都是世界座標（px），地面頂端是 600。

const WIDTH := 6400.0
const GROUND_TOP := 600.0
const HERO_START_X := 160.0
const ARENA_LEFT := 5120.0
const ARENA_RIGHT := 6400.0
const ARENA_GATE_X := 5180.0
const BOSS_X := 6020.0
const STONE_GATE_X := 6250.0

## 地面段，中間的缺口就是坑
const GROUND_SEGMENTS := [
	{"from": 0.0, "to": 900.0},
	{"from": 1040.0, "to": 2620.0},
	{"from": 3220.0, "to": 6400.0},
]

## 單向平台（從下面可以跳上去）
const LEDGES := [
	{"x": 1900.0, "y": 470.0, "width": 180.0},
	{"x": 3600.0, "y": 460.0, "width": 200.0},
	{"x": 3880.0, "y": 360.0, "width": 160.0},
	{"x": 4560.0, "y": 470.0, "width": 180.0},
]

## 沙文平台：只有舉燈時（以及放開後 2 秒內）才踩得到
const VEILED_PLATFORMS := [
	{"x": 2690.0, "y": 530.0, "width": 130.0},
	{"x": 2880.0, "y": 480.0, "width": 130.0},
	{"x": 3060.0, "y": 520.0, "width": 130.0},
]

const THORN_ROWS := [
	{"x": 1450.0, "width": 110.0},
	{"x": 4180.0, "width": 90.0},
]

const THORN_CYCLE := {"out_ms": 1600.0, "in_ms": 700.0, "damage": 10}

const LAMP_STANDS := [
	{
		"id": "moren-lamp", "x": 3400.0, "name": "守林人莫倫的燈臺",
		"lines": [
			"莫倫：「白貓，你也是從沙城那邊被夜吹過來的吧。」",
			"莫倫：「燈臺會記住你走到哪。倒下了，燈會帶你回來。」",
			"莫倫：「前面的蛾會撲向舉起的燈，別一直舉著。」",
		],
	},
	{
		"id": "gate-lamp", "x": 4860.0, "name": "石門前的燈臺",
		"lines": ["說書人的字跡刻在燈座上：「守門的石頭，只怕光照進它的心。」"],
	},
]

const TUTORIAL_HINTS := [
	{"x": 520.0, "text": "Space 跳躍　・　按久一點跳得更高"},
	{"x": 1250.0, "text": "Shift 閃避　・　閃避瞬間不會受傷，可以穿過荊棘"},
	{"x": 1850.0, "text": "X 提燈斬　・　連按三下打出三段連擊"},
	{"x": 2450.0, "text": "按住 V 舉燈　・　燈光會照出沙文鋪成的路"},
	{"x": 4300.0, "text": "有夜殼的敵人打不動　・　舉燈照它 1.2 秒，殼就會碎"},
]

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

const ENEMY_SPAWNS := [
	{"kind": "straw", "x": 2250.0, "home_left": 2080.0, "home_right": 2520.0, "scale": 1.0},
	{"kind": "straw", "x": 3760.0, "home_left": 3560.0, "home_right": 4100.0, "scale": 1.0},
	{"kind": "shelled", "x": 4500.0, "home_left": 4320.0, "home_right": 4760.0, "scale": 1.25},
]

const MOTH_SPAWNS := [Vector2(3520, 380), Vector2(4020, 300)]
const MOTH := {"health": 12, "contact_damage": 8, "star_sand": 2}

const BOSS_LINES := {
	"intro": ["石門守像：「……燈。又是一盞想穿過門的燈。」", "石門守像：「說書人沒說完的故事，不准任何人讀下去。」"],
	"phase_two": "石門守像的門心長出夜殼　・　舉燈照它",
	"phase_three": "石門守像：「門……要塌了……」",
	"ending": [
		"燈火照進石門的縫，門上的沙文一行一行亮起來。",
		"說書人的字：「第一夜，白貓穿過了霧。門後的路，通往停在第一千夜的沙城。」",
		"獲得篇章　《石門之息》",
	],
}

## 石門守像的數值（Phaser 版 stoneGateBoss.ts）
const STONE_GATE_BOSS := {
	"id": "stone-gate-sentinel", "name": "石門守像", "max_health": 450,
	"phase_two_at": 0.6, "phase_three_at": 0.3,
	"awakening_ms": 1600.0, "roar_ms": 1100.0, "kneel_ms": 1500.0,
	"shell_break_ms": 1200.0, "shell_regrow_ms": 5000.0, "shell_in_phase_two": true,
	"idle_gap_ms": [1100.0, 900.0, 750.0], "recover_ms": 700.0,
	"attacks": {
		"slam": {"windup_ms": [560.0, 500.0, 460.0], "damage": [18, 18, 22], "count": [1, 1, 1], "reach": 360.0},
		"rockfall": {"windup_ms": [750.0, 750.0, 750.0], "damage": [15, 15, 15], "count": [3, 3, 5], "reach": 0.0},
		"mist_wave": {"windup_ms": [650.0, 650.0, 650.0], "damage": [18, 18, 18], "count": [1, 1, 1], "reach": 0.0},
	},
	"patterns": [
		["slam", "rockfall", "slam", "rockfall"],
		["slam", "mist_wave", "rockfall"],
		["rockfall", "slam", "mist_wave"],
	],
	"big_moves": ["slam", "mist_wave"],
}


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
