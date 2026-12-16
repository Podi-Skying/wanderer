class_name Journey
extends RefCounted
## 旅程：每打完一夜拿到一個新能力（Phaser 版 src/game/systems/journey.ts）。
## 能力存在 static 變數，換夜重載場景時會保留。

const ABILITIES := {
	"mistStep": {"name": "霧行", "hint": "霧行　・　在空中也能按 Shift 閃避一次"},
	"sandWalk": {"name": "沙行", "hint": "沙行　・　走過流沙不會下陷"},
	"puppetThrust": {"name": "影偶", "hint": "影偶　・　閃避撞上裂牆，可以把牆撞碎"},
	"paperKite": {"name": "紙鳶", "hint": "紙鳶　・　在空中再按一次跳躍，二段跳"},
	"starDive": {"name": "星潛", "hint": "星潛　・　可以潛進水裡游過去"},
	"inkLine": {"name": "墨線", "hint": "墨線　・　空中靠近墨鉤時按 E，把自己拉過去"},
}

static var abilities: Array = []


static func has(id: String) -> bool:
	return abilities.has(id)


static func grant(id) -> void:
	if id is String and ABILITIES.has(id) and not abilities.has(id):
		abilities.append(id)


## 從第 index 夜（0 起算）開始玩時，前面幾夜的能力都該有了
static func abilities_before(index: int) -> Array:
	var out := []
	for i in mini(index, Night.count()):
		var reward = Night.all[i].reward
		if reward is String:
			out.append(reward)
	return out


static func start_at(index: int) -> void:
	abilities = abilities_before(index)
