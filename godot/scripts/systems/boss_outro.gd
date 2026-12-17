class_name BossOutro
extends RefCounted
## 打倒頭目後到結尾對話之間的 1.8 秒崩落（EnemyFx.BOSS_FALL_MS）（任務 #14）：
## 倒下當下就存勝利、鏡頭左邊界鎖在競技場、主角這段時間不受傷。


## 勝利要存的夜晚：下一夜；最後一夜打完存回第一夜（和 _finish_night 一樣）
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


## 存勝利（倒下當下）：寫下這一夜打完的旗標，存成下一夜
static func save_victory(night_index: int, night_count: int, path: String = SaveGame.PATH) -> bool:
	Story.set_flag("night_%02d_done" % (night_index + 1))
	return SaveGame.save(victory_night(night_index, night_count), path)
