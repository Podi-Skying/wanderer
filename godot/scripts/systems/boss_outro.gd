class_name BossOutro
extends RefCounted
## 打倒頭目後到結尾對話之間的 1.8 秒崩落（EnemyFx.BOSS_FALL_MS）（任務 #14），和勝利的存檔。
##
## 存檔分兩步（QA Sprint 1 報告 P0、P1）：
## 1. 倒下當下（save_victory）：存檔**留在本夜**，記下「本夜頭目已打倒」，本夜的能力一起存進去。
##    之前倒下就存成下一夜、能力要到結局才給，倒下後馬上關遊戲，下一夜就沒有能力、卡關（P0）；
##    第一夜莫倫那段選擇也會整段跳過（P1）。
## 2. 結尾對話走完（save_finished）：記下本夜完成，存成下一夜。選擇旗標、人格分數在玩家選的時候才寫進 Story／Personality，
##    這時一起存。
## 讀檔時本夜頭目已打倒、結局還沒走完（pending_outro）：主角放回頭目區、不生成頭目，接著播本夜結尾對話。


## 勝利後下一個要玩的夜晚：下一夜；最後一夜打完回第一夜
static func victory_night(night_index: int, night_count: int) -> int:
	if night_index < night_count - 1:
		return mini(night_index + 1, night_count - 1)
	return 0


## 現在是不是在崩落中（defeated_at < 0 表示還沒打倒）
static func falling(defeated_at: float, now: float) -> bool:
	return defeated_at >= 0.0 and now - defeated_at < EnemyFx.BOSS_FALL_MS


## 崩落中主角不受傷
static func protects_player(defeated_at: float, now: float) -> bool:
	return falling(defeated_at, now)


## 鏡頭左邊界：頭目戰中和崩落中鎖在競技場左牆，其他時候 0
static func camera_left(arena_locked: bool, defeated_at: float, now: float, arena_left: float) -> int:
	if arena_locked or falling(defeated_at, now):
		return int(arena_left)
	return 0


static func boss_down_flag(night_index: int) -> String:
	return "night_%02d_boss_down" % (night_index + 1)


static func done_flag(night_index: int) -> String:
	return "night_%02d_done" % (night_index + 1)


## 這一夜的能力（第七夜沒有，回傳 ""）
static func reward_of(night_index: int) -> String:
	if night_index < 0 or night_index >= Night.count():
		return ""
	var reward = Night.all[night_index].reward
	return reward if reward is String else ""


## 存勝利（倒下當下）：存檔留在本夜、記下頭目已打倒、本夜能力一起給並存進去
static func save_victory(night_index: int, _night_count: int, path: String = SaveGame.active_path) -> bool:
	Story.set_flag(boss_down_flag(night_index))
	var reward := reward_of(night_index)
	if reward != "":
		Journey.grant(reward)
	return SaveGame.save(night_index, path)


## 本夜結尾對話走完：記下本夜完成、存成下一夜（選擇旗標和人格分數這時已經在 Story／Personality 裡）。
## 最後一夜：顯示最終畫面的那一刻就清成「從第一夜重新開始」，和按 Space 一樣（new_journey）。
## 之前存成第一夜但旗標和人格分數都留著：不按 Space 直接關遊戲再開，村民和莫倫的對話不會出現、
## 結尾再選一次會重複加人格分數（Sprint 1 QA 複驗 P2）
static func save_finished(night_index: int, night_count: int, path: String = SaveGame.active_path) -> bool:
	if night_index >= night_count - 1:
		new_journey(path)
		return true
	Story.set_flag(boss_down_flag(night_index))
	Story.set_flag(done_flag(night_index))
	var reward := reward_of(night_index)
	if reward != "":
		Journey.grant(reward)
	end_night(night_index)
	return SaveGame.save(victory_night(night_index, night_count), path)


## 換夜（七罪 v1）：本夜沒有加分的罪 −10（平靜的一夜）、NPC 被打次數歸零、清空本夜事件。只做一次（旗標記著）
static func end_night(night_index: int) -> void:
	var flag := "night_%02d_sins_settled" % (night_index + 1)
	if Story.has(flag):
		return
	Story.set_flag(flag)
	Sins.end_night(night_index)
	NpcState.end_night()
	EventLog.end_night()


## 全部清空、從第一夜重新開始：能力、故事旗標、人格分數、事件、七罪、NPC 狀態歸零，刪掉存檔（按 Space／Backspace 重來、第七夜通關都走這裡）
static func new_journey(path: String = SaveGame.active_path) -> void:
	Journey.start_at(0)
	SaveGame.clear_progress()
	SaveGame.erase(path)


## 鏡頭的 y：平常跟著主角上下（夾在 300–420）；頭目戰和崩落中固定在 ARENA_CAM_Y，
## 地面一直在畫面 y 576，主角跳起來只會往上走，頭目和主角都不會進到畫面下方那一行字（Sprint 1 QA 複驗 P2）
const ARENA_CAM_Y := 420.0


static func camera_y(boss_view: bool, player_y: float) -> float:
	if boss_view:
		return ARENA_CAM_Y
	return clampf(player_y - 90.0, 300.0, ARENA_CAM_Y)


## 讀檔後：本夜頭目已打倒、結局還沒走完
static func pending_outro(night_index: int) -> bool:
	return Story.has(boss_down_flag(night_index)) and not Story.has(done_flag(night_index))


## 讀檔時要怎麼開這一夜：outro = 直接接結尾、spawn_boss = 要不要生成頭目、x = 主角站哪裡（-1 照原本）
static func resume_plan(night_index: int) -> Dictionary:
	if not pending_outro(night_index):
		return {"outro": false, "spawn_boss": true, "x": -1.0}
	return {"outro": true, "spawn_boss": false, "x": resume_x()}


## 接結尾時主角站的位置：頭目原本站的地方往左 200（頭目區裡、競技場觸發線右邊，站得住的地面）
static func resume_x() -> float:
	var x := clampf(Night.BOSS_X - 200.0, Night.ARENA_GATE_X + 40.0, Night.ARENA_RIGHT - 80.0)
	return Traversal.safe_ground_x(x, Night.GROUND_SEGMENTS, Night.BLOCKS, Night.QUICKSAND, 70.0, Night.THORN_ROWS)


## 結尾對話的 talk id：劇情有 finale 就播它，沒有回傳 ""（直接結算）
static func outro_talk(story: Dictionary) -> String:
	return "finale" if story.get("talks", {}).has("finale") else ""
