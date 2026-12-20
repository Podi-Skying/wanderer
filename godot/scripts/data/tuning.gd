class_name Tuning
extends RefCounted
## 手感數值。從 Phaser 版 src/game/data/actionTuning.ts 原樣搬過來，數字一樣才能比較兩版手感。

static var GRAVITY: float:
	get: return ACTION.gravity
const GROUND_TOP := 600.0

const DEFAULT_ACTION := {
	"gravity": 1100.0,
	"max_fall_speed": 900.0,
	"striking_speed_mult": 0.25,
	"lamp_reach_px": 70.0,
	"ending_guard_ms": 9000.0,
	"max_health": 100,
	"max_energy": 100,
	"lantern_regen_per_second": 8.0,
	"fall_damage": 18,
	"walk_speed": 255.0,
	"jump_velocity": -560.0,
	"double_jump_velocity": -500.0,
	"jump_cut_multiplier": 0.48,
	"coyote_time_ms": 100.0,
	"jump_buffer_ms": 120.0,
	"lantern_hold_drain_per_second": 20.0,
	"lantern_empty_radius": 90.0,
	"lantern_full_radius": 260.0,
	"lantern_raised_multiplier": 2.0,
	"shell_break_light_ms": 1200.0,
}

## 對話站位（Kai 12/18，scripts/systems/talk_spot.gd）：白貓站在 NPC 前方，不壓到 NPC 或道具
const TALK := {
	"cat_half_w": 40.0,       # 白貓在世界裡的半寬（對話框用的畫面半寬 50 ÷ 鏡頭 1.2，取整）
	"npc_gap": 40.0,          # 白貓圖邊離 NPC 圖邊至少多遠
	"body_half_w": 15.0,      # 碰撞框半寬（站位要整個在地面上、不在流沙上）
	"edge": 8.0,              # 碰撞框離坑邊至少多遠
	"max_back": 200.0,        # 最多往後退多遠找站位
	"step": 2.0,              # 找站位每次退幾 px
	"arrive_px": 4.0,         # 離站位這麼近就算走到
	"walk_timeout_ms": 3000.0, # 走這麼久還沒到就不開始（走不到就不開始）
	"retry_ms": 1500.0,       # 沒走到之後多久才再試
	"e_reach": 160.0,         # 站位左邊這麼遠以內按 E 也會開始
	"mark_size": 26,          # 頭上「…」字級
	"mark_gap": 22.0,         # 「…」基線在 NPC 圖頂上方多遠
}

const DEFAULT_FEEL := {
	"melee_reach_px": 95.0,
	"melee_height_px": 84.0,
	"hit_energy": 6.0,
	"starfire_lifetime_ms": 900.0,
	"starfire_radius_px": 10.0,
	"boss_opening_gap_ms": 600.0,
	"rockfall_speed": 1400.0,
	"rockfall_half_width_px": 50.0,
	"rockfall_height_px": 120.0,
	"wave_speed": 640.0,
	"wave_start_px": 60.0,
	"wave_half_width_px": 34.0,
	"wave_height_px": 70.0,
	"combo_damage": [10, 10, 16],
	"combo_windup_ms": 70.0,
	"combo_active_ms": 90.0,
	"combo_recovery_ms": 180.0,
	"combo_chain_window_ms": 100.0,
	"enemy_knockback_px": 24.0,
	"enemy_knockback_finisher_px": 52.0,
	"hit_stop_ms": 50.0,
	# 打擊感（Gemini WO-001）：普通 50、終結 85、終結擊退 52 px（實際用 HitFeel.EVENTS，這裡留給舊程式和測試對照）
	"finisher_hit_stop_ms": 85.0,
	"dash_duration_ms": 320.0,
	"dash_distance_px": 150.0,
	"dash_invulnerable_ms": 220.0,
	"dash_cooldown_ms": 350.0,
	"hurt_hit_stop_ms": 80.0,
	"hurt_knockback_px": 60.0,
	"hurt_invulnerable_ms": 800.0,
	# 死亡重生（Sprint 3 第三輪，遊戲總監）：重生後無敵 3 秒（從 respawn 那一刻算，敵人、陷阱、頭目、掉坑都不扣血），
	# 前 350 ms 鎖輸入（燈臺前星砂聚回來的表現）；致命那一下頓幀 140 ms（一般受傷 80）
	"respawn_invulnerable_ms": 3000.0,
	"respawn_input_lock_ms": 350.0,
	"fatal_hit_stop_ms": 140.0,
	# 重生無敵的畫面：美術總監 A11 是「主角不閃、腰間星砂光環」（預設）；改成 true 就用遊戲總監原本的 1.0／0.7 閃爍
	"respawn_blink": false,
	# 主角受傷（美術總監 A7–A10）：hurt 動作 260 ms（硬直 180 ms 後沒輸入就播完回穩）；
	# 傷害 ≥ 15 算重擊：頓幀 110 ms（一般 80）、後腳揚塵、鏡頭震 3 px／140 ms
	"hurt_anim_ms": 260.0,
	"heavy_hurt_damage": 15,
	"heavy_hurt_hit_stop_ms": 110.0,
	"minimum_telegraph_ms": 350.0,
	# 小怪普通攻擊的三段節奏（#35，EnemyRhythm）：預備＝後仰（coil）＋停住（hold），出手（strike），收招（settle 垂頭＋return 回待機）。
	# 預備總長照資料的 windup_ms，停住那段盡量 enemy_hold_ms，後仰在 min–max 之間；停住一開始閃一下白。
	# Sprint 3 第二輪（美術總監 A6）：出手 220 ms（前 70 ms 把 lunge_px 補間走完，之後定住）、
	# 收招垂頭 230 ms、剩下到 recover_ms 結束慢慢回待機；停住最後 100 ms 抖 1.5 px。只改畫面，不改判定時機
	"enemy_hold_ms": 350.0,
	"enemy_coil_min_ms": 120.0,
	"enemy_coil_max_ms": 250.0,
	"enemy_tell_flash": 0.22,
	"enemy_tell_flash_ms": 160.0,
	"enemy_strike_ms": 220.0,
	"enemy_lunge_ms": 70.0,
	"enemy_settle_ms": 230.0,
	"enemy_hold_shake_ms": 100.0,
	"enemy_hold_shake_px": 1.5,
	"starfire_cost": 20.0,
	"starfire_damage": 14,
	"starfire_speed": 760.0,
	"starfire_cooldown_ms": 450.0,
	"shell_break_stagger_ms": 3000.0,
	"shell_break_damage_multiplier": 2.0,
	"veiled_platform_linger_ms": 2000.0,
	"lamp_shard_energy": 10.0,
}


## 一次啟動只選一份資料。標題在建立角色前套用已驗證的試玩數值。
static var ACTION: Dictionary = DEFAULT_ACTION
static var FEEL: Dictionary = DEFAULT_FEEL


static func can_jump_from_ground_grace(is_grounded: bool, last_grounded_at: float, now: float) -> bool:
	return is_grounded or now - last_grounded_at <= ACTION.coyote_time_ms


static func has_buffered_jump(buffered_at: float, now: float) -> bool:
	return now - buffered_at <= ACTION.jump_buffer_ms


static func cut_jump_velocity(velocity_y: float) -> float:
	return velocity_y * ACTION.jump_cut_multiplier if velocity_y < 0.0 else velocity_y


static func lantern_light_radius(energy: float, raised: bool) -> float:
	var ratio := clampf(energy / float(ACTION.max_energy), 0.0, 1.0)
	var radius: float = ACTION.lantern_empty_radius + (ACTION.lantern_full_radius - ACTION.lantern_empty_radius) * ratio
	if raised and ratio > 0.0:
		return radius * ACTION.lantern_raised_multiplier
	return radius


static func dash_speed() -> float:
	return FEEL.dash_distance_px / (FEEL.dash_duration_ms / 1000.0)
