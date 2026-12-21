extends Node2D
## 每一夜的總指揮（資料在 Night）：蓋關卡、放主角與敵人、處理打擊判定、燈臺、頭目戰與結局。
## 時間一律用 now（毫秒），等於 HitStop 的遊戲時鐘：打擊停頓時它不走，所有計時一起暫停。

## 地面頂端；七夜都是 600（Night.GROUND_TOP）
const G := 600.0
const CAMERA_ZOOM := 1.2
const SMOKE_FRAMES_ARG := "--smoke-frames="
## 自動建置在虛擬螢幕上截圖用：--shot-dir=資料夾，配合 --smoke-frames 在固定幾格存圖
const SHOT_DIR_ARG := "--shot-dir="
## 從第幾夜開始（1 到 7），給測試和截圖用
const NIGHT_ARG := "--night="
## 截圖用：假裝讀到「本夜頭目已打倒、結尾還沒走完」的存檔，拍讀檔接結尾的畫面（只在 --smoke-frames 時有效）
const RESUME_OUTRO_ARG := "--resume-outro"
## 截圖用：地形巡禮（--terrain-tour，配合 --smoke-frames、--shot-dir），依序看這一夜的流沙、裂牆、蓮花石台、墨池、墨鉤、
## 最靠近頭目場的荊棘（伸出）、競技場石柱＋落石陰影、頭目場前的燈臺點亮、頭目場的門（未亮／發亮），
## 每一站存一張原尺寸 fx_t_<站名>.png（Sprint 3 程式部第三輪 B；荊棘、燈臺點亮是合併前美術總監要補看的）
const TERRAIN_TOUR_ARG := "--terrain-tour"
const TOUR_STEP_FRAMES := 40
const TOUR_SHOT_AT := 30
## 指定夜晚只在第一次載入時套用，之後換夜靠 Night.load_night
static var night_arg_used := false
## 暫停檢查（--pause-check，配 --smoke-frames）：一般遊玩、對話中、頭目戰中各叫出暫停一次，確認世界停住、關掉後接著走
const PAUSE_CHECK_ARG := "--pause-check"
const TITLE_SCENE := "res://title.tscn"
## 從標題進來：整個畫面從底色淡入（沒有書頁轉場圖 page_turn 時的替代，menus.md 1.6）
const FADE_IN_MS := 300.0
const SHOT_FRAMES := [30, 120, 200, 280, 330, 450, 600, 850]

var now := 0.0
var hitstop := HitStop.new()
## 打擊感（Gemini WO-001）：各命中事件的鏡頭震動、音效時間點、手把震動
var feel := HitFeel.new()
## 星辰人格的群組被動（群組由 Personality 決定）
var passive := StarPassive.new()
var level: NightLevel
var player: Player
var spirits: SpiritController
var camera: Camera2D
var hud: Hud
var sfx: Sfx
var boss: StoneGate
var enemies: Array = []
var moths: Array = []
var starfires: Array = []   # {"node": Node2D, "vx": float, "born": float}
var next_starfire_at := 0.0
## 放出去的星火總數（--force-death 檢查重生鎖輸入時用）
var starfires_fired := 0
var lantern_light: PointLight2D
var shown_hints := {}
## 試玩回報（12/19）：夜殼教學、頭目開場白只說一次、第一次倒下的提示
## 夜殼教學：這次遊玩還沒親手照碎過夜殼前，走近有殼的敵人就一直提示「按住舉燈」，並顯示照亮進度
var shell_taught := false
var boss_intro_said := false
var death_tip_shown := false
const SHELL_TEACH_RANGE := 360.0
## 第一次倒下、重生後的提示（說明回到哪裡、怎麼躲）
const DEATH_TIP := "回到最後點亮的燈臺　・　閃避的瞬間不會受傷"
var checkpoint_x := Night.HERO_START_X
var arena_locked := false
var finished := false
var finished_at := 0.0
## 主角死亡與重生（PlayerDeath 的時間表；Sprint 3 第三輪 A1–A6）
## 重生那一刻（-100000 = 還沒重生過）、鏡頭平移的起點、頭目戰中倒下要在平移結束後重建頭目的時間（-1 = 不用）
var respawned_at := -100000.0
var respawn_cam_from := Vector2.ZERO
var respawn_panning := false
var boss_rebuild_at := -1.0
## 化成星砂時每根骨頭的世界位置（900 ms 那一格記下來）、這次死亡的星砂出生表
var death_bones := {}
var death_motes: Array = []
var death_banner_shown := false
## 死亡、重生的特效：相加層（星砂、煙、燈臺亮一下）、一般層（觸地灰塵）
var death_glow_layer: FxLayer
var death_dust_layer: FxLayer
var gather_motes: Array = PlayerDeath.gather_spawns()
## 自動試玩 --force-death：記下死亡、重生、頭目重建、無敵期間擋下幾次傷害，結束時印成 DEATH_TRACE
const FORCE_DEATH_ARG := "--force-death"
var force_death := false
var death_trace := {"deaths": 0, "respawns": 0, "guard_blocked": 0, "hurt_after_guard": 0, "min_alpha": 1.0,
	"half_alpha": 0, "air": false, "air_drop": -1.0, "rebuilt": "", "air_deaths": 0, "ground_deaths": 0,
	"deflects": 0, "guard_alpha_min": 1.0, "hurts": 0, "hurt_alpha_min": 1.0, "impact_torso": 0.0,
	"lock_presses": 0, "lock_leaks": 0, "unlock_shots": 0, "banner_left": 0.0}
## 整個世界的暗度（死亡時一起暗一點）
var dark: CanvasModulate
var dark_base := Color.WHITE
## 復活無敵的光環（A11）：骨架後面、前面各一層（主角的子節點，座標相對腳底），身後微光
var ward_back_layer: FxLayer
var ward_front_layer: FxLayer
var ward_glow: PointLight2D
## 無敵中擋下攻擊的閃光：{"pos"（世界座標）, "at"}；最近一次的時間（300 ms 內最多一次）
var deflects: Array = []
var last_deflect_at := -100000.0
## 完美格擋次數、這次遊玩有沒有提示過「按住格擋只減半」
var parry_count := 0
var burst_count := 0
var bellheart_count := 0
var boss_enraged_count := 0
## 敲鐘結局（第七夜）：頭目倒下、結尾走完後等白貓去敲暮鐘
var bell_waiting := false
var bell_rung := false
var block_hint_shown := false
## 這一夜掉坑提示講過幾次（最多 FALL_HINT_TIMES 次，月下鳴鐘機制 4/6）
var fall_hints := 0
const FALL_HINT_TIMES := 2
## 主角重擊受傷的揚塵：{"pos", "at", "dir"}
var hurt_dusts: Array = []
const HURT_SPARK_SCALE := 0.13
const STEADFAST_SPARK_SCALE := 0.10
const HURT_SPARK_MS := 160.0
const HURT_SPARK_COLOR := Color(1.0, 0.84, 0.78)
const HURT_DUST_SCALE := 0.12
const HURT_DUST_ALPHA := 0.45
const HURT_DUST_MS := 260.0
const HURT_DUST_DRIFT := 12.0
## 命中火花（assets/fx/hit_spark.webp）：{"pos", "at", "rot"}
var sparks: Array = []
var spark_layer: FxLayer
const SPARK_MS := 110.0
const SPARK_SCALE := 0.2
## 提燈的光（和 CanvasModulate 的暗度搭配：單盞光最多把畫面拉回原本亮度，不過曝）
const LANTERN_ENERGY := 0.9
## 頭目崩落動畫播完的時間；播完才接這一夜的結尾對話
var boss_fall_done_at := -1.0
var smoke_frames := -1
var smoke_total := 0
var shot_dir := ""
var shots_taken := {}
var smoke_skip_done := false
## 送過去之後又倒下、重生回很前面：再送一次（送到頭目區前的燈臺旁，先點亮當重生點）。12/18 三罪最重的第六夜：
## 第一次送到 4920 正好在小怪巡邏裡，生命上限 60 被打倒，重生回 1300 的燈臺，走到 2800 的蓮花石台（230 高）前停住
var smoke_reskip_done := false
var smoke_skip_at := -1.0
## 自動試玩爬不可破的石台：0 沒在爬；1 第一跳按住；2 快到頂放開；3 二段跳按住（落地回 0）
var climb_stage := 0
var climb_block := -1
var climb_at := 0.0
var smoke_path := {"respawn_x": [], "climbed": [], "skips": []}
var smoke_stats := {"max_x": 0.0, "downs": 0, "boss_hits": 0, "kills": 0}
## 這一夜的劇情（data/story/night<N>.json）：村民對話、選擇、結局分支
var story: Dictionary = {}
var dialogue_box: DialogueBox
var touch_controls: TouchControls
var npcs := {}
## 對話 id → 站在那裡的 NPC id（第一夜兩者一樣；第三夜照劇本 npcs 表的 talk）
var talk_npc := {}
## 對話站位（Kai 12/18，TalkSpot）：talk id → {"x", "face", "npc_x", …}
var talk_spots := {}
## 等著開始的對話（在空中就等落地、落地後走到站位才開）；開始等的時間
var talk_pending := ""
## 靠近 NPC 時角落提示「E 對話」；最後一次顯示的時間（測試用）
var talk_hint_at := -100000.0
const TALK_HINT := "E 對話"
const TALK_HINT_TOUCH := "互動　・　對話"
var talk_pending_at := 0.0
## 沒走到站位放棄後，這段對話什麼時候才能再試（talk id → 毫秒）
var talk_retry_at := {}
## 在空中按 E 點燈臺：落地後才點（燈臺 id）
var lamp_pending := ""
## 對話站位的紀錄（--talk-check 印 TALK_TRACE）
var talk_trace: Array = []
var talk_check := false
## 自動試玩 --npc-check（七罪 v1 第 4 節）：第三夜打 NPC 的流程跑一次，結束時印 NPC_TRACE
const NPC_CHECK_ARG := "--npc-check"
## 對話站位檢查（Kai 12/18）：每段有人的對話，把白貓丟到半空中按 E，要等落地、走到站位、面向 NPC 才開
const TALK_CHECK_ARG := "--talk-check"
var npc_check := false
var npc_trace := {"blocked_hits": 0, "child_events": 0, "kills": 0, "notes": []}
## 開發用 --sins=max 或 --sins=pride:60,wrath:80,sloth:55（規格 6.5 E11）：開場就是這些數值
const SINS_ARG := "--sins="
var finale_done := false
## 第三夜進城（sprint4）：城市資料裡有的夜晚（第三夜）預設在城市房間裡過，不是一條直線（Kai 12/18 選預設進城；
## CityNight、CityNightLevel、RoomView）。--line 強制走直線版，--city 強制進城
const CITY_ARG := "--city"
const LINE_ARG := "--line"
## 頭目門（Kai 12/19）：打倒頭目後不停住，白貓自己走到頭目身後的門按 E 進下一夜（城裡的頭目門直接走過去）；
## 走到一夜最左邊會回到上一夜，出現在上一夜的門前。回到打完的夜晚，頭目復活但不主動打，白貓先打牠才開戰
static var arrive_from_next := false
var boss_peaceful := false
var rematch := false
var travel_started := false
var door_hint_at := -100000.0
const DOOR_REACH := 70.0
## 回上一夜：起點左邊這麼遠以內、按著左（城裡最左邊有牆，走不到 x_min）
const BACK_EDGE := 90.0
const BACK_HINT_REACH := 140.0
## 開發用 --door-check（配 --night=N）：第 N 夜打完 → 進門到下一夜 → 走回第 N 夜門前 → 打頭目才開戰，印 DOOR_TRACE
const DOOR_CHECK_ARG := "--door-check"
var door_check := false
## 完美格擋檢查（--parry-check，配 --smoke-frames）：自動試玩中途找一隻稻草人，按格擋後被打 → 不扣血、對方僵直、下一刀是追擊
const BELLHEART_CHECK_ARG := "--bellheart-check"
const BELL_CHECK_ARG := "--bell-check"
const PARRY_CHECK_ARG := "--parry-check"
var parry_check := false
var bellheart_check := false
var bell_check := false
var bellheart_trace := {}
var parry_checked := false
static var door_trace := {"stage": 0, "went": [], "back_x": -1.0, "peaceful": false, "woke": false}
var city_arg := false
var line_arg := false
var city := false
var city_map: RoomMap
var view: RoomView
## 城市機關的旗標（頭目門、鐵柵、活門、裂牆）
var city_flags := {}
var city_trace := {"rooms": [], "hazards": 0, "opened": [], "lamps": [], "talks": [], "triggers": []}
## 城市自動試玩：走到第幾個停靠點、這一站送到了沒、送到的那一格
var city_stop := 0
var city_stop_arrived := false
var city_stop_frame := 0
## 第一夜：霧林外的村莊遠景，往森林深處走就淡掉
var village_far: Parallax2D
## 一開遊戲先讀存檔（只讀一次；直接開 main.tscn 時用）。從標題進來時標題已經處理好存檔
static var save_checked := false
var resumed := false
var fake_resume := false
var terrain_tour := false
var tour_stops: Array = []
var tour_cam_x := -1.0
var tour_lit_lamp := ""

## 暫停選單（menus.md 第 2 節）：CanvasLayer 在暫停時照樣處理（PROCESS_MODE_ALWAYS）
var pause_layer: CanvasLayer
var pause_menu: MenuScreen
## 房間（sprint4 整座城地圖的底層）：七夜先包成「一列房間」（RoomMap.from_night），鏡頭照舊是七夜的 legacy 模式
var rooms: RoomMap
var room_id := ""
var map_layer: CanvasLayer
var map_screen: MapScreen
var dark_before_pause := Color.WHITE
var from_title := false
var fade_from_ms := -1.0
var was_fullscreen := false
var pause_check := false
var pause_trace := {"plain": "", "dialogue": "", "boss": "", "resumed": 0, "opened": 0}
var pc_stage := ""
var pc_snap := {}
var pc_ticks := 0
var pc_closed_frame := -1
var pc_closed_now := 0.0
var pc_frame := 0
## 最近一次對話框開著的那一格（一般遊玩那次等對話關掉 90 格、HUD 回來後才叫出）
var pc_dialogue_frame := -1000
## 七罪 v1：點燈臺那一刻本夜憤怒已加了多少（之後沒再加才能在燈臺休息）、休息過／看過解除提示的燈臺
var wrath_gain_at_lamp := 0
var lamp_rested := {}
var lamp_hints_shown := {}


## 網頁版沒有命令列：網址 ?city&night=3 換成 --city、--night=3（Kai 12/19 想在網頁玩到第三夜進城）
## 夜數只在第一次進主場景時套用（之後重載不再跳回第三夜）；city 整段遊玩都保持
static var _web_args_used := false
static var _web_city := false


static func web_query_args() -> Array:
	if not OS.has_feature("web"):
		return []
	if _web_args_used:
		return [CITY_ARG] if _web_city else []
	_web_args_used = true
	var args := parse_web_query(String(JavaScriptBridge.eval("window.location.search", true)))
	_web_city = args.has(CITY_ARG)
	return args


## 純邏輯：只認 city 和 night=1..7，其他參數不理
static func parse_web_query(query: String) -> Array:
	var out: Array = []
	for part in query.trim_prefix("?").split("&", false):
		if part == "city" or part == "city=1":
			out.append(CITY_ARG)
		elif part.begins_with("night=") and part.substr(6).is_valid_int():
			var n := int(part.substr(6))
			if n >= 1 and n <= 7:
				out.append(NIGHT_ARG + str(n))
	return out


func _ready() -> void:
	var all_args: Array = Array(OS.get_cmdline_user_args() + OS.get_cmdline_args()) + web_query_args()
	for arg in all_args:
		if arg.begins_with(SMOKE_FRAMES_ARG):
			smoke_frames = int(arg.substr(SMOKE_FRAMES_ARG.length()))
			smoke_total = smoke_frames
		elif arg.begins_with(SHOT_DIR_ARG):
			shot_dir = arg.substr(SHOT_DIR_ARG.length())
		elif arg.begins_with(NIGHT_ARG) and not night_arg_used:
			night_arg_used = true
			Night.load_night(int(arg.substr(NIGHT_ARG.length())) - 1)
			Journey.start_at(Night.index)
		elif arg == RESUME_OUTRO_ARG and not save_checked:
			fake_resume = true
		elif arg == TERRAIN_TOUR_ARG:
			terrain_tour = true
		elif arg == FORCE_DEATH_ARG:
			force_death = true
		elif arg == PAUSE_CHECK_ARG:
			pause_check = true
		elif arg == NPC_CHECK_ARG:
			npc_check = true
		elif arg == TALK_CHECK_ARG:
			talk_check = true
		elif arg.begins_with(SINS_ARG):
			Sins.apply_preset(arg.substr(SINS_ARG.length()))
		elif arg == CITY_ARG:
			city_arg = true
		elif arg == LINE_ARG:
			line_arg = true
		elif arg == DOOR_CHECK_ARG:
			door_check = true
		elif arg == PARRY_CHECK_ARG:
			parry_check = true
		elif arg == BELLHEART_CHECK_ARG:
			bellheart_check = true
		elif arg == BELL_CHECK_ARG:
			bell_check = true
	GameSettings.ensure_loaded()
	sfx = Sfx.new()
	add_child(sfx)
	# 從標題選「繼續旅程」或「新的旅程」進來：標題已經讀好存檔（或清掉），這裡不再自動讀檔
	from_title = MenuFlow.from_title
	MenuFlow.from_title = false
	if MenuFlow.take_resume():
		resumed = true
	if from_title:
		save_checked = true
	if fake_resume and smoke_frames >= 0 and not save_checked:
		Story.set_flag(BossOutro.boss_down_flag(Night.index))
		resumed = true
	if not save_checked:
		save_checked = true
		if smoke_frames < 0 and not night_arg_used:
			var saved := SaveGame.load_save()
			if saved >= 0:
				Night.load_night(saved)
				resumed = true
	story = Dialogue.story_for(Night.index)
	CityNight.active = false
	if wants_city(city_arg, line_arg, terrain_tour or npc_check or talk_check or force_death or pause_check) \
			and CityNight.apply(Night.index):
		city = true
		city_map = CityNight.map
		story = CityNight.remap_story(story, CityNight.cast_for(city_map, Night.index))
	# 每夜開始是安全點：罪的等級照數值套用（讀檔已經重算過）
	Sins.refresh_levels()
	if smoke_frames >= 0:
		print("SINS_STATE pride %d wrath %d sloth %d max_health %d" % [Sins.value("pride"), Sins.value("wrath"), Sins.value("sloth"), Sins.max_health()])
	wrath_gain_at_lamp = Sins.night_gain("wrath", Night.index)
	if city:
		view = RoomView.new(city_map)
		view.build_backgrounds(self)
		var cl := CityNightLevel.new()
		cl.setup_city(city_map)
		level = cl
	else:
		_build_background()
		level = NightLevel.new()
	add_child(level)
	_spawn_enemies()
	boss = StoneGate.new()
	add_child(boss)
	boss.hurt_player.connect(_on_boss_hurt_player)
	boss.announce.connect(func(text): hud.show_banner(text, now))
	boss.phase_changed.connect(_on_boss_phase)
	boss.enraged.connect(_on_boss_enraged)
	boss.defeated.connect(_on_boss_defeated)
	boss.fall_impact.connect(_on_boss_fall_impact)
	boss.cue.connect(_on_sfx_cue)
	player = Player.new()
	player.position = Vector2(Night.HERO_START_X, G - 2.0)
	# 城裡：存的燈臺換成城裡同一盞（直線版的舊存檔也接得上）
	var saved_cp := CityNight.checkpoint_x(SaveGame.last_checkpoint) if city else SaveGame.last_checkpoint
	if resumed and saved_cp > Night.HERO_START_X and saved_cp < Night.ARENA_LEFT:
		checkpoint_x = saved_cp
		player.position.x = checkpoint_x
		for stand in Night.LAMP_STANDS:
			if is_equal_approx(stand.x, checkpoint_x):
				level.light_lamp(stand.id)
				break
	if city:
		var world := city_map.world_rect()
		player.x_min = world.position.x + 20.0
		player.x_max = world.end.x - 20.0
	SaveGame.last_checkpoint = -1.0
	# 讀檔時本夜頭目已打倒、結局還沒走完：放回頭目區，頭目不再出現（QA P0、P1）
	var plan := BossOutro.resume_plan(Night.index) if resumed else {"outro": false}
	if plan.outro:
		player.position.x = float(plan.x)
	# 打完的夜晚：頭目在，但不主動打（Kai 12/19）
	boss_peaceful = night_cleared_flag(Night.index) and not plan.outro
	if arrive_from_next:
		# 從下一夜走回來：站在這一夜的門前、面朝左
		arrive_from_next = false
		player.position.x = door_x() - DOOR_REACH - 10.0
		player.facing = -1
	player.health = Sins.max_health()
	add_child(player)
	# 光環後半圈在骨架後面（主角的第一個子節點），前半圈在骨架前面（最後一個）
	ward_back_layer = FxArt.add_layer(player, _draw_ward_back, true)
	player.move_child(ward_back_layer, 0)
	ward_front_layer = FxArt.add_layer(player, _draw_ward_front, true)
	ward_glow = PointLight2D.new()
	ward_glow.texture = LightTexture.radial()
	ward_glow.color = PlayerDeath.WARD_GLOW_COLOR
	ward_glow.energy = 0.0
	ward_glow.position = Vector2(0.0, PlayerDeath.WARD_GLOW_DY)
	ward_glow.visible = false
	player.add_child(ward_glow)
	player.hit_window.connect(_on_hit_window)
	player.swing.connect(_on_player_swing)
	player.dashed.connect(_on_player_dashed)
	player.jumped.connect(_on_player_jumped)
	passive.set_group(Personality.group())
	lantern_light = PointLight2D.new()
	lantern_light.texture = LightTexture.radial()
	lantern_light.color = Color(1.0, 0.85, 0.6)
	lantern_light.energy = LANTERN_ENERGY
	add_child(lantern_light)
	spark_layer = FxArt.add_layer(self, _draw_sparks, true, 5)
	death_dust_layer = FxArt.add_layer(self, _draw_death_dust, false, 4)
	death_glow_layer = FxArt.add_layer(self, _draw_death_glow, true, 6)
	dark = CanvasModulate.new()
	dark.color = Color(0.46, 0.5, 0.54) * Night.darkness_scale()
	dark.color.a = 1.0
	dark_base = dark.color
	add_child(dark)
	camera = Camera2D.new()
	if city:
		# 城市：房間地圖就是城市；鏡頭由 RoomView 夾在每一間的範圍裡（Camera2D 自己的界線放很大）
		rooms = city_map
		view.start(player.position, player.facing)
		room_id = view.room_id
		dark.color = view.dark_to
		dark_base = dark.color
		city_trace.rooms.append(room_id)
	else:
		_build_foreground()
		rooms = RoomMap.for_night(Night.index)
		room_id = rooms.room_at(Vector2(player.global_position.x, G - 32.0)) if player != null else String(rooms.start.room)
		Explore.see(rooms.area, room_id)
	# 界線從房間資料來：七夜包成一列房間，整夜同一個鏡頭群組，範圍就是 0..WIDTH × 0..720（和以前一樣）
	var cam_rect := rooms.camera_bounds(room_id)
	camera.limit_left = int(cam_rect.position.x)
	camera.limit_right = int(cam_rect.end.x)
	camera.limit_top = int(cam_rect.position.y)
	camera.limit_bottom = int(cam_rect.end.y)
	camera.position_smoothing_enabled = not city
	camera.position_smoothing_speed = 7.0
	if city:
		camera.limit_left = -10000000
		camera.limit_top = -10000000
		camera.limit_right = 10000000
		camera.limit_bottom = 10000000
		camera.position = view.cam_center
	# 鏡頭拉近 1.2 倍：白貓在 720p 畫面上約 90px 高，接近一般橫向動作遊戲的 1/8 畫面高
	camera.zoom = Vector2(CAMERA_ZOOM, CAMERA_ZOOM)
	add_child(camera)
	camera.make_current()
	hud = Hud.new()
	add_child(hud)
	if rooms != null:
		hud.map_hint = "M 地圖"
	hud.subtitle_backing = Hud.SUBTITLE_BACKING_NIGHTS.has(Night.index + 1)
	# 讀檔接結尾時不放這一夜的標題（對話時橫幅暫停，會等到結局畫面才冒出來）
	if not plan.outro:
		hud.show_banner("%s　%s" % [Night.def.ordinal, Night.def.area], 0.0, 3200.0)
	if not RunProfile.active.get("spirits", []).is_empty():
		spirits = SpiritController.new(player, RunProfile.active)
		add_child(spirits)
		spirits.struck.connect(_on_spirit_hit)
		spirits.hint.connect(func(text): hud.show_hint(text, now, 1800.0))
		spirits.cue.connect(_on_sfx_cue)
		hud.spirit_kit = spirits.kit
	hud.gear_pressed.connect(_on_gear_pressed)
	Input.joy_connection_changed.connect(_on_joy_changed)
	get_tree().process_frame.connect(_pause_check_tick)
	was_fullscreen = GameSettings.is_fullscreen()
	if from_title:
		fade_from_ms = float(Time.get_ticks_msec())
		_set_fade(0.0)
	dialogue_box = DialogueBox.new()
	add_child(dialogue_box)
	dialogue_box.closed.connect(_on_dialogue_closed)
	dialogue_box.sound_requested.connect(_on_sfx_cue)
	touch_controls = TouchControls.new()
	add_child(touch_controls)
	touch_controls.confirm_requested.connect(dialogue_box.press_confirm)
	_spawn_cast()
	if boss_peaceful:
		# 打完的夜晚：門一直開著（石門亮、城裡的頭目門開）
		level.gate_lit_at = 0.0
		if city:
			city_flags["boss_down"] = true
	if plan.outro:
		_resume_outro()


func _spawn_enemies() -> void:
	for spawn in Night.ENEMY_SPAWNS:
		var doll := StrawDoll.new()
		doll.setup(spawn)
		add_child(doll)
		enemies.append(doll)
	for at in Night.MOTH_SPAWNS:
		var moth := LanternMoth.new()
		moth.setup(at)
		add_child(moth)
		moths.append(moth)


func _rest_at_lamp() -> void:
	if spirits:
		spirits.refill()
	var rest: Dictionary = RunProfile.active.get("rest", {})
	if rest.get("refill_energy", false):
		player.energy = Tuning.ACTION.max_energy
	if rest.get("respawn_enemies", false):
		for enemy in enemies + moths:
			enemy.queue_free()
		enemies.clear()
		moths.clear()
		for shot in starfires:
			shot.node.queue_free()
		starfires.clear()
		_spawn_enemies()


func _on_spirit_hit(target: Node2D, power: int, at: Vector2) -> void:
	if target is StrawDoll:
		if not _hit_doll(target, power, "starfire"):
			return
	elif target is LanternMoth:
		target.damage(power, now)
	elif target is StoneGate:
		if target.take_hit(power, now).dealt == 0:
			return
	sparks.append({"pos": at, "at": now, "rot": now * 0.01})
	sfx.play("hit")


## 讀檔接結尾：頭目已經倒了（不生成、不鎖競技場），石門亮著，接著播本夜結尾對話
func _resume_outro() -> void:
	boss.mark_gone()
	level.gate_lit_at = 0.0
	# 先把鏡頭擺好，對話框才知道主角在畫面上哪裡
	_aim_camera()
	camera.reset_smoothing()
	_after_boss_fall()


## 打開對話框：把主角在畫面上的範圍傳過去，面板放在不壓到主角的那一邊
func _open_dialogue(d: Dialogue) -> void:
	dialogue_box.open(d, now, DialogueBox.hero_screen_rect(player.global_position, _camera_center(), CAMERA_ZOOM))


## 鏡頭這一格要去的中心（套用左右上下邊界；不算平滑移動，對話時世界暫停，鏡頭會停在這裡）
func _camera_center() -> Vector2:
	var half := Vector2(640.0, 360.0) / CAMERA_ZOOM
	var c := camera.position
	return Vector2(clampf(c.x, camera.limit_left + half.x, camera.limit_right - half.x),
		clampf(c.y, camera.limit_top + half.y, camera.limit_bottom - half.y))


const PROPS_DIR := "res://assets/environment/forest/props"
## 第二夜起的中景零件（ChatGPT 畫的），第一夜用霧林樹幹
const MID_SETS := {1: "caravan", 2: "sandgate", 3: "market", 4: "well", 5: "library", 6: "palace"}


func _build_background() -> void:
	var sky := Parallax2D.new()
	sky.scroll_scale = Vector2.ZERO
	sky.z_index = -30
	var sky_rect := ColorRect.new()
	sky_rect.color = Night.color("sky", Color8(0x0b, 0x14, 0x18))
	sky_rect.size = Vector2(1280, 720)
	sky.add_child(sky_rect)
	add_child(sky)
	# 這一夜有 ChatGPT 畫的遠景（far/night2.webp 起）就用，不然霧林遠景染這一夜的色調
	var own_far := "res://assets/environment/far/night%d.webp" % (Night.index + 1)
	if ResourceLoader.exists(own_far):
		_add_layer(own_far, 0.15, -20, 1.0)
	else:
		_add_layer("res://assets/environment/far.webp", 0.15, -20, 1.0, Night.color("far_tint"))
	if Night.index == 0 and ResourceLoader.exists(VILLAGE_FAR):
		village_far = _add_layer(VILLAGE_FAR, 0.15, -20, 1.0, Color(0.92, 0.95, 0.97))
		_build_village()
	if MID_SETS.has(Night.index):
		var props := PropScatter.read_set("res://assets/environment/props/" + MID_SETS[Night.index], "prop")
		if not props.is_empty():
			# 中景零件比遠景近、比地面遠：壓暗偏藍，後排更淡
			var mid_tint := Night.color("mid_tint")
			_add_scatter(props, 0.3, -19, Color(0.5, 0.55, 0.62) * mid_tint, 650.0, 101, 260.0, 520.0, 200.0, 290.0)
			_add_scatter(props, 0.45, -18, Color(0.62, 0.66, 0.72) * mid_tint, 690.0, 202, 380.0, 760.0, 260.0, 360.0)
			return
	var trunks := PropScatter.read_set(PROPS_DIR, "trunk")
	if trunks.is_empty():
		_add_layer("res://assets/environment/mid.webp", 0.4, -19, 0.92, Night.color("mid_tint"))
	else:
		# 樹幹組到了：散放取代整張中景，前後兩排深淺不同，看起來有深度
		# ChatGPT 的樹幹偏亮偏綠，乘上霧林的深藍綠，壓到和舊中景差不多的亮度；後排較淡像隔著霧
		_add_scatter(trunks, 0.3, -19, Color(0.48, 0.72, 0.79) * Night.color("mid_tint"), 660.0, 101, 200.0, 380.0, 560.0, 660.0)
		_add_scatter(trunks, 0.45, -18, Color(0.35, 0.56, 0.61) * Night.color("mid_tint"), 690.0, 202, 300.0, 600.0, 640.0, 760.0)


func _build_foreground() -> void:
	var clumps := PropScatter.read_set(PROPS_DIR, "clump")
	if clumps.is_empty():
		var fg := _add_layer("res://assets/environment/fg.webp", 1.2, 40, 0.55, Night.color("mid_tint"))
		fg.light_mask = 0
	else:
		# 前景草叢樹根：稀疏、很暗，只在畫面底邊露一點，不擋主角
		var fg := _add_scatter(clumps, 1.2, 40, Color(0.2, 0.33, 0.37, 0.92) * Night.color("mid_tint"), 770.0, 303, 700.0, 1300.0, 170.0, 240.0)
		fg.light_mask = 0


const VILLAGE_FAR := "res://assets/environment/far/night1-village.webp"
const VILLAGE_DIR := "res://assets/environment/props/village"
## 第一夜開頭的村莊：ChatGPT 畫的房子、水井、曬衣繩…照位置擺在地面上（x, 零件, 畫出來的高度）


func _build_village() -> void:
	var pieces := PropScatter.read_set(VILLAGE_DIR, "prop")
	if pieces.is_empty():
		return
	var root := Node2D.new()
	root.z_index = -4
	for spot in Village.LAYOUT:
		if not pieces.has(spot[1]):
			continue
		var tex: Texture2D = pieces[spot[1]]
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.centered = false
		sprite.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())
		var k: float = float(spot[2]) / float(tex.get_height())
		sprite.scale = Vector2(k, k)
		sprite.position = Vector2(float(spot[0]), G + 6.0)
		sprite.modulate = Color(0.72, 0.76, 0.8)
		root.add_child(sprite)
	add_child(root)


## 把零件散放成一層：bottom 是零件底邊的 y，height_min/max 是整組最高零件畫出來的高度
func _add_scatter(pieces: Dictionary, factor: float, z: int, tint: Color, bottom: float, rng_seed: int,
		gap_min: float, gap_max: float, height_min: float, height_max: float) -> Parallax2D:
	var layer := Parallax2D.new()
	layer.scroll_scale = Vector2(factor, 0.0)
	layer.z_index = z
	var span := maxf(Night.WIDTH - 1280.0 / CAMERA_ZOOM, 0.0) * factor + 1280.0
	var names := pieces.keys()
	names.sort()
	# 照整組最高的零件算比例，樹樁之類的小零件保持小
	var tallest := 1.0
	for key in names:
		tallest = maxf(tallest, float(pieces[key].get_height()))
	for spot in PropScatter.place(names, span, rng_seed + Night.index * 1000, gap_min, gap_max, 0.0, 1.0):
		var texture: Texture2D = pieces[spot.name]
		var s := lerpf(height_min, height_max, spot.scale) / tallest
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.centered = false
		sprite.offset = Vector2(-texture.get_width() / 2.0, -texture.get_height())
		sprite.scale = Vector2(s, s)
		sprite.flip_h = spot.flip
		sprite.position = Vector2(spot.x, bottom)
		sprite.modulate = tint
		layer.add_child(sprite)
	add_child(layer)
	return layer


func _add_layer(path: String, factor: float, z: int, alpha: float, tint: Color = Color.WHITE) -> Parallax2D:
	var layer := Parallax2D.new()
	layer.scroll_scale = Vector2(factor, 0.0)
	layer.z_index = z
	var texture: Texture2D = load(path)
	var s := 720.0 / float(texture.get_height())
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.scale = Vector2(s, s)
	sprite.modulate = Color(tint.r, tint.g, tint.b, alpha)
	layer.repeat_size = Vector2(texture.get_width() * s, 0.0)
	layer.repeat_times = 3
	layer.add_child(sprite)
	add_child(layer)
	return layer


func _physics_process(delta: float) -> void:
	var delta_ms := delta * 1000.0
	var frozen := hitstop.advance(delta_ms)
	now = hitstop.clock_ms
	EventLog.night_ms = now
	# 到時間的命中音效（音效系統接上前只取出、不播）
	feel.due_cues(now)
	# 對話框打開時 HUD 收起技能欄、提示、字幕（對話時本來就不能用技能）
	hud.dialogue_open = dialogue_box.is_open()
	hud.dialogue_top = dialogue_box.top
	_update_touch_mode()
	if smoke_frames >= 0:
		smoke_frames -= 1
		# 上一格遊戲世界裡（主角爪擊、星火、舉燈）夜殼有沒有長出來或碎掉
		_trace_shell(smoke_total - smoke_frames - 1, "遊戲")
		if door_check:
			if _door_check_step(smoke_total - smoke_frames):
				return
		elif bellheart_check:
			_bellheart_check_step(smoke_total - smoke_frames)
		elif bell_check:
			_bell_check_step(smoke_total - smoke_frames)
		else:
			_autopilot(smoke_total - smoke_frames)
			if parry_check and not parry_checked and smoke_total - smoke_frames >= 60:
				_parry_check()
		_trace_shell(smoke_total - smoke_frames, "自動試玩")
		pc_frame = smoke_total - smoke_frames
		_pause_check_trigger(pc_frame)
		if get_tree().paused:
			return
		if smoke_frames <= 0:
			if not shell_trace.is_empty():
				print("SHELL_TRACE ", " | ".join(shell_trace))
			var killed := enemies.filter(func(d): return not d.alive()).size()
			if force_death:
				print("DEATH_TRACE ", "ok" if death_trace_ok(death_trace) else "bad", " ", death_trace)
			if pause_check:
				print("PAUSE_TRACE ", "ok" if pause_trace_ok(pause_trace) else "bad", " ", pause_trace)
			if npc_check:
				_print_npc_trace()
			if talk_check:
				_print_talk_trace()
			print("SMOKE_PATH downs ", smoke_stats.downs, " respawn_x ", smoke_path.respawn_x, " skips ", smoke_path.skips,
				" climbed ", smoke_path.climbed)
			print("ROOM_TRACE area %s rooms %d seen %d now %s" % [rooms.area, rooms.rooms.size(), Explore.seen(rooms.area).size(), room_id])
			if city:
				_print_city_trace(killed)
			print("SMOKE_OK player at ", player.global_position, " health ", player.health,
				" max_x ", smoke_stats.max_x, " downs ", smoke_stats.downs, " dolls_down ", killed,
				" boss ", boss.brain.mode, " boss_hp ", boss.brain.health, " enraged ", boss_enraged_count, " bell ", bell_rung, " finished ", finished)
			get_tree().quit(0)
			return
	# 頭上的「…」：對話中（和走去站位時）收起來
	var hide_marks := dialogue_box.is_open() or talk_pending != ""
	for nid in npcs:
		npcs[nid].hide_mark = hide_marks
	if dialogue_box.is_open():
		dialogue_box.step(now)
		hud.tick(now)
		level.tick_time(now)
		return
	if finished and Night.index >= Night.count() - 1:
		hud.tick(now)
		level.tick_time(now)
		# 結局字幕跑完才接受重新開始，免得連按攻擊的人一打倒頭目就被重開
		var can_restart: bool = now - finished_at > Tuning.ACTION.ending_guard_ms and smoke_total == 0
		if can_restart and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump")):
			if Night.index >= Night.count() - 1:
				# 第七夜走完：回到標題（存檔已在 save_finished 清掉，標題只剩「新的旅程」）
				Night.load_night(0)
				_new_journey()
				TitleScreen.skip_intro_once = true
				get_tree().change_scene_to_file(TITLE_SCENE)
				return
			Night.load_night(Night.index + 1)
			get_tree().reload_current_scene()
		return
	if player.dying:
		# 死亡：世界（敵人、頭目、陷阱、粒子以外的關卡）停住，主角、骨架、鏡頭、燈光、特效層繼續走
		if not frozen:
			_step_death(delta)
		# 倒下中 _update_presentation 不跑：生命條在這裡跟上（致命那一下若在這一格之前才扣，條要變空）
		hud.health_ratio = float(player.health) / float(Tuning.ACTION.max_health + BellHeart.bonus())
		hud.tick(now)
		return
	if boss_rebuild_at >= 0.0 and now >= boss_rebuild_at:
		_rebuild_boss()
	_sync_passive_group()
	player.passive_speed = passive.speed_mult(now)
	if frozen:
		player.buffer_input_while_frozen(now)
		if spirits and not _actions_locked():
			spirits.buffer_input()
	else:
		player.physics_step(now, delta)
		_update_world(delta_ms)
	_update_presentation()


func _update_world(delta_ms: float) -> void:
	var p := player.global_position
	_track_room(p)
	if city:
		_city_rules()
	# 掉進坑：扣血，回到起跳那一側（最後站在地面上的那一段）站得住的地方（城市的坑是危險區，由 _city_rules 管）
	elif p.y > 720.0 + 120.0:
		player.global_position = Vector2(Traversal.pit_return_x(player.last_safe_x, player.last_ground_x, Night.GROUND_SEGMENTS, Night.BLOCKS, Night.QUICKSAND, Night.THORN_ROWS), G - 4.0)
		player.velocity = Vector2.ZERO
		# 沒有攻擊者：from_x 給 NAN，不水平擊退（以前用自己的 x，恆往右推，可能推回缺口；QA3-04）
		_hurt_player(Tuning.ACTION.fall_damage, NAN, true)
		_fall_hint()
	var locked := _actions_locked()
	if force_death:
		_probe_lock(locked)
	_check_hints(p)
	# 重生後 350 ms 內不開對話、不吃 E、不放星火（QA3-05）
	if not locked:
		_check_talks(p.x)
		if not dialogue_box.is_open() and not arena_locked and talk_pending == "":
			_check_triggers(p.x)
	_update_talk_pending()
	_check_lamps(p, locked)
	_check_bellhearts(p)
	_check_doors(p, locked)
	_check_bell(p, locked)
	_check_thorns(p)
	_update_traversal(delta_ms)
	_update_enemies(delta_ms)
	_update_moths(delta_ms)
	_update_npcs(delta_ms)
	_update_starfires(delta_ms)
	# 頭目戰中倒下：舊的頭目停在原地，等鏡頭平移完重建（A5）
	if boss_rebuild_at < 0.0:
		_update_boss(delta_ms)
	if spirits and not player.dying and not dialogue_box.is_open():
		spirits.tick(now, delta_ms, _actions_locked() or talk_pending != "", enemies, moths, boss)
	var fired_before := starfires_fired
	if Input.is_action_just_pressed("starfire") and not locked:
		_try_starfire()
	if Input.is_action_just_pressed("burst") and not locked:
		_try_burst()
	if force_death and starfires_fired > fired_before:
		if locked:
			death_trace.lock_leaks += 1
		elif lock_probe_stage == 1:
			death_trace.unlock_shots += 1
	if arena_locked and player.global_position.x < Night.ARENA_LEFT + 20.0:
		player.global_position.x = Night.ARENA_LEFT + 20.0


func _update_presentation() -> void:
	var cam_x := _aim_camera()
	if city:
		dark_base = view.dark_color(now)
		dark.color = dark_base
		view.update_backgrounds(now)
	_respawn_presentation()
	if village_far:
		village_far.modulate.a = clampf(1.0 - (cam_x - 1400.0) / 900.0, 0.0, 1.0)
	# 光心在燈芯（跟著骨架走）；半徑、亮度不變（美術 sprint3-art-lantern-menu 1.4）
	var glow_at := player.lantern_glow_point()
	lantern_light.position = glow_at
	lantern_light.texture_scale = player.light_radius() / 128.0 * 1.25
	# 曝光補償：靠近點亮的燈臺時，提燈的光自動收小，兩盞光疊在一起不會爆白
	lantern_light.energy = LANTERN_ENERGY * Lighting.lantern_exposure(glow_at, level.lit_lamp_points()) \
		* (PlayerDeath.light_back_k(now - respawned_at) if now - respawned_at < PlayerDeath.LIGHT_BACK_AT + PlayerDeath.LIGHT_BACK_MS else 1.0)
	var solid := Night.veiled_platform_solid(player.raised, player.last_raised_at, now)
	var alpha := 1.0 if player.raised else (clampf(1.0 - (now - player.last_raised_at) / Tuning.FEEL.veiled_platform_linger_ms, 0.0, 1.0) * 0.65 + 0.35 if solid else 0.0)
	level.tick(now, alpha)
	sparks = sparks.filter(func(sp): return now - float(sp.at) < float(sp.get("ms", SPARK_MS)))
	spark_layer.queue_redraw()
	_ward_presentation()
	hud.health_ratio = float(player.health) / float(Tuning.ACTION.max_health + BellHeart.bonus())
	hud.energy_ratio = player.energy / float(Tuning.ACTION.max_energy)
	hud.skills = [
		{"key": "X", "name": "爪擊", "icon": "claw", "cd": 0.0, "usable": true},
		{"key": "C", "name": "星火", "icon": "star", "cd": (next_starfire_at - now) / (Tuning.FEEL.starfire_cooldown_ms * Sins.starfire_cooldown_mult()), "usable": player.energy >= Sins.starfire_cost()},
		{"key": "Shift", "name": "閃避", "icon": "dash", "cd": (player.dash_ready_at - now) / Tuning.FEEL.dash_cooldown_ms, "usable": true},
		{"key": "V", "name": "舉燈", "icon": "lantern", "cd": 0.0, "usable": player.energy > 0.0},
	]
	hud.abilities = Journey.abilities
	hud.lunar = player.lunar
	hud.bellhearts = BellHeart.count()
	hud.bellheart_total = BellHeart.total()
	hud.star_ratio = passive.ratio() if passive.group != "" else -1.0
	hud.star_active = passive.is_active(now)
	if boss.active() and boss_rebuild_at < 0.0:
		hud.boss_ratio = float(boss.brain.health) / float(boss.brain.boss_def.max_health)
		hud.boss_name = boss.brain.boss_def.name
		hud.boss_shell = boss.brain.shell_intact
	else:
		hud.boss_ratio = -1.0
	hud.tick(now)


## 鏡頭的目標：拉近後畫面只看得到 600px 高，平常跟著主角上下移，地面留在畫面下方；
## 頭目戰放在主角和守像中間、y 固定（BossOutro.camera_y），頭目和主角都不會掉進畫面下方那一行字。回傳鏡頭 x
func _aim_camera() -> float:
	var p := player.global_position
	var cam_x := p.x + player.facing * 60.0
	var boss_falling := BossOutro.falling(boss.defeated_at, now)
	var boss_view := arena_locked or boss_falling or (boss.active() and p.x > Night.ARENA_LEFT)
	if city:
		# 城市：房間制鏡頭；頭目戰時對準主角和頭目中間（一樣夾在 G13 裡）
		var focus := Vector2(lerpf(p.x, boss.position.x, 0.5) if boss_view else p.x, p.y)
		camera.position = view.update_camera(player, now, get_physics_process_delta_time(), focus)
		camera.offset = feel.offset(now)
		return camera.position.x
	if boss_view:
		cam_x = lerpf(p.x, boss.position.x, 0.5)
	camera.position = Vector2(cam_x, BossOutro.camera_y(boss_view, p.y))
	# 設定「畫面震動」：關 0、弱 0.5、標準 1（menus.md 3.3）
	camera.offset = feel.offset(now)
	# 頭目戰和崩落中鏡頭左邊界鎖在競技場（崩落時不會突然跟著主角往左甩）
	camera.limit_left = BossOutro.camera_left(arena_locked, boss.defeated_at, now, Night.ARENA_LEFT)
	return cam_x


func _check_hints(p: Vector2) -> void:
	for i in Night.TUTORIAL_HINTS.size():
		var hint: Dictionary = Night.TUTORIAL_HINTS[i]
		# 城市的提示有房間、y：要在那一間、同一層樓
		if not shown_hints.has(i) and p.x >= hint.x and CityNight.in_room(hint, room_id) and CityNight.same_floor(hint, p):
			shown_hints[i] = true
			var text := String(hint.text)
			if _touch_enabled():
				text = hint.get("touch_text", TouchControls.touch_hint_text(text))
			elif not Input.get_connected_joypads().is_empty():
				text = hint.get("pad_text", text)
			hud.show_hint(text, now)


func _touch_enabled() -> bool:
	return touch_controls != null and touch_controls.is_enabled()


## 依遊戲狀態切換觸控按鍵群：一般遊玩、對話選項、結局繼續；暫停、倒下與轉場時收起。
func _update_touch_mode() -> void:
	if touch_controls == null:
		return
	var touch := touch_controls.is_enabled()
	hud.touch_mode = touch
	dialogue_box.touch_prompt = touch
	var wanted := "game"
	if fade_from_ms >= 0.0 or get_tree().paused:
		wanted = "hidden"
	if dialogue_box.is_open():
		wanted = "dialogue"
	elif finished:
		wanted = "ending"
	elif player.dying:
		wanted = "hidden"
	touch_controls.set_mode(wanted)


## 走到村民面前就開始對話（每段只說一次）
## 這一格要不要開始這段對話：有 NPC 站位的只有在 NPC 前按 E 才開（Kai 12/19）；沒有站位的旁白式對話走到就開
static func talk_starts(x: float, talk_x: float, spot: Dictionary, pressed: bool) -> bool:
	if spot.is_empty():
		return x >= talk_x
	return pressed and TalkSpot.in_reach(x, spot)


## 走到對話點（或在 NPC 前按 E）：記成「等著開始」，由 _update_talk_pending 等落地、走到站位才真的打開（Kai 12/18）
func _check_talks(x: float) -> void:
	if talk_pending != "" or dialogue_box.is_open():
		return
	var talks: Dictionary = story.get("talks", {})
	# 旁邊有還沒點亮的燈臺時，E 只點燈，不同時開對話（試玩回報 #7：提示寫「點亮燈臺」卻走去找人說話）
	var pressed := Input.is_action_just_pressed("interact") and not _unlit_lamp_near(player.global_position)
	for id in talks:
		var t: Dictionary = talks[id]
		if not t.has("x") or Story.has(_talk_flag(id)) or now < float(talk_retry_at.get(id, -1.0)):
			continue
		# 城市：對話點在哪一間，就要在那一間、站在街上那一層（往右走到別的房間不會觸發）
		if not CityNight.in_room(t, room_id) or (t.has("room") and absf(player.global_position.y - CityNight.STREET_Y) >= CityNight.SAME_FLOOR):
			continue
		# 這段對話的人被打跑了（這一夜不再出現）：不開
		if talk_npc.has(id) and (not npcs.has(talk_npc[id]) or _npc_leaving(talk_npc[id])):
			continue
		var spot: Dictionary = talk_spots.get(id, {})
		# 有人的對話一定要有站位：找不到站得住的地方就不開始（測試保證七夜都有）
		if talk_npc.has(id) and spot.is_empty():
			continue
		# 有 NPC 站位的對話要玩家自己按 E 才開始（Kai 12/19：不要走過去就自動開）；沒有站位的旁白式對話照舊走到就開
		if not spot.is_empty() and TalkSpot.in_reach(x, spot) and not pressed:
			talk_hint_at = now
			hud.show_hint(TALK_HINT_TOUCH if _touch_enabled() else TALK_HINT, now, 300.0)
		if talk_starts(x, float(t.x), spot, pressed):
			talk_pending = String(id)
			talk_pending_at = now
			return


## 等著開始的對話：在空中就等落地；落地後自己走到站位、面向 NPC，才寫旗標、打開對話框。
## 走太久（被擋住、被打退）就放棄，過一陣子再試（走不到就不開始）
func _update_talk_pending() -> void:
	if talk_pending == "":
		return
	var id := talk_pending
	var spot: Dictionary = talk_spots.get(id, {})
	if player.dying or (talk_npc.has(id) and (not npcs.has(talk_npc[id]) or _npc_leaving(talk_npc[id]))):
		_drop_talk_pending(false)
		return
	if now - talk_pending_at > float(Tuning.TALK.walk_timeout_ms):
		_drop_talk_pending(true)
		return
	if not player.is_on_floor():
		player.auto_walk_x = NAN
		return
	if not spot.is_empty():
		var sx := float(spot.x)
		if absf(player.global_position.x - sx) > float(Tuning.TALK.arrive_px) * 2.0:
			player.auto_walk_x = sx
			return
		player.global_position.x = sx
		player.facing = int(spot.face)
	player.auto_walk_x = NAN
	player.velocity.x = 0.0
	talk_pending = ""
	Story.set_flag(_talk_flag(id))
	if talk_check:
		_record_talk(id, spot)
	if city:
		(city_trace.talks as Array).append(id)
	_open_dialogue(Dialogue.new(id, story.talks[id]))


## 受傷走開中、倒下中的人不能說話
func _npc_leaving(nid: String) -> bool:
	var npc: Npc = npcs.get(nid, null)
	return npc != null and (npc.dying() or npc.flee_speed > 0.0)


func _drop_talk_pending(retry: bool) -> void:
	if retry:
		talk_retry_at[talk_pending] = now + float(Tuning.TALK.retry_ms)
		if talk_check:
			talk_trace.append("%s 沒走到站位" % talk_pending)
	talk_pending = ""
	player.auto_walk_x = NAN


func _talk_flag(id: String) -> String:
	return "night_%02d_talked_%s" % [Night.index + 1, id]


func _on_dialogue_closed(id: String) -> void:
	var who := String(talk_npc.get(id, id))
	if npcs.has(who):
		npcs[who].talked = true
	if id == "finale":
		finale_done = true
		_finish_night()
		return
	# 安全點（七罪 v1）：對話關閉時（不在頭目戰裡）才換罪的等級、套用效果
	if not arena_locked:
		_apply_sins_safe_point()


## 安全點：照數值換等級、套用效果（上限變低就把生命壓到上限；變高不補血，到燈臺才補滿），顯示說書人的句子
func _apply_sins_safe_point() -> void:
	var changes := Sins.refresh_levels()
	player.health = mini(player.health, Sins.max_health())
	var lines := _sin_change_lines(changes)
	if not lines.is_empty():
		hud.say(lines, now)


func _sin_change_lines(changes: Array) -> Array:
	var out := []
	for c in changes:
		out += Sins.change_lines(c)
	return out


## 2 級起在燈臺按 E：燈座多一行解除的提示（每座燈臺一次）
func _lamp_sin_hints(lamp_id: String) -> Array:
	if lamp_hints_shown.has(lamp_id):
		return []
	var out := []
	for sk in ["pride", "wrath", "sloth"]:
		if Sins.level(sk) >= 2 and Sins.lamp_hint(sk) != "":
			out.append(Sins.lamp_hint(sk))
	if not out.is_empty():
		lamp_hints_shown[lamp_id] = true
	return out


## 憤怒專用的燈臺休息：憤怒 ≥ 25、點燈後沒有再加憤怒、這座燈臺還沒休息過
func _lamp_rest(lamp_id: String) -> Array:
	var rest: Dictionary = Sins.rules.get("lamp_rest", {})
	var sk := String(rest.get("sin", "wrath"))
	if lamp_rested.has(lamp_id) or Sins.value(sk) < int(rest.get("min_value", 25)):
		return []
	if Sins.night_gain(sk, Night.index) != wrath_gain_at_lamp:
		return []
	lamp_rested[lamp_id] = true
	var ev := {"key": "n%d_lamprest_%s" % [Night.index + 1, lamp_id.replace("-", "_")], "type": "lamp_rest",
		"scene": "n%d_lamp" % (Night.index + 1), "target": lamp_id, "action": "rest", "remedy": {sk: -int(rest.get("amount", -10))}}
	if not EventLog.dispatch(ev).get("recorded", false):
		return []
	var line := String(Sins.rules.get("lines", {}).get(sk, {}).get("lamp_rest", ""))
	return [line] if line != "" else []


## 每夜結算多的句子：哪一罪本夜加過分、有沒有補救
func _sin_summary_lines() -> Array:
	var out := []
	var tpl: Dictionary = Sins.rules.get("summary", {})
	var ord := String(Night.def.get("ordinal", ""))
	for sk in ["pride", "wrath", "sloth"]:
		if Sins.gained_on(sk, Night.index) and tpl.has(sk):
			out.append(String(tpl[sk]).replace("{night}", ord).replace("{promised}", str(EventLog.count_tonight("promise"))).replace("{kept}", str(EventLog.count_tonight("promise_kept"))))
	if EventLog.count_tonight("remedy") > 0 and tpl.has("remedy"):
		out.append(String(tpl.remedy))
	return out


func _new_journey() -> void:
	BossOutro.new_journey()


func _unhandled_input(event: InputEvent) -> void:
	# Esc、P、手把 Start：叫出暫停（menus.md 2.1）
	if event.is_action_pressed("pause") and not event.is_echo():
		if _open_pause():
			get_viewport().set_input_as_handled()
	# Tab、M、手把 Back：地圖（和暫停一樣把世界停住）
	elif event.is_action_pressed("map") and not event.is_echo():
		if _open_map():
			get_viewport().set_input_as_handled()


## ---- 房間、地圖 ----

## 主角身體中間在哪一間房：換了就記進探索（存檔第 3 版）。七夜整夜同一個鏡頭群組，換房不動鏡頭
func _track_room(p: Vector2) -> void:
	if city:
		var e := view.enter_if_moved(p, now, dark.color)
		if not e.is_empty():
			room_id = view.room_id
			if not (city_trace.rooms as Array).has(room_id):
				(city_trace.rooms as Array).append(room_id)
			if smoke_frames >= 0:
				print("ROOM_ENTER %s %s" % [room_id, String(e.kind)])
		return
	if rooms == null:
		return
	var id := rooms.room_at(Vector2(p.x, minf(p.y, G) - 32.0), room_id)
	if id != "" and id != room_id:
		room_id = id
		Explore.see(rooms.area, id)


## 掉坑回到安全點後：前兩次提醒長按跳高（有霧行再提空中閃避）。還活著才講
func _fall_hint() -> void:
	if fall_hints >= FALL_HINT_TIMES or player.health <= 0:
		return
	fall_hints += 1
	# 用字幕行（hud.say）：提示列會被門口、燈臺的提示每格蓋掉
	hud.say([Traversal.fall_hint(Journey.has("mistStep"), _touch_enabled())], now)


## 城市：危險區（碰到回最後站穩的安全點、扣血）、機關（頭目門、鐵柵、活門、裂牆）
func _city_rules() -> void:
	var kind := view.check_hazards(player, now)
	if kind != "":
		city_trace.hazards = int(city_trace.hazards) + 1
		player.global_position = view.safe_pos + Vector2(0.0, -2.0)
		player.velocity = Vector2.ZERO
		_hurt_player(RoomMap.HAZARD_DAMAGE, NAN, true)
		if kind == "pit":
			_fall_hint()
	for m in view.update_mechs(level, player, now, city_flags, Input.is_action_just_pressed("interact")):
		(city_trace.opened as Array).append(String(m.id))


## 城市：這個 x 有沒有燈臺（讀檔的檢查點要是城市裡的燈臺才用）
## 這一夜要不要進城（城市資料裡沒有這一夜時 CityNight.apply 會回 false，照樣走直線）：
## --line 一律直線；--city 一律進城；地形巡覽、NPC、對話站位、死亡、暫停這些量直線座標的檢查預設走直線
static func wants_city(city_flag: bool, line_flag: bool, line_check: bool) -> bool:
	if line_flag:
		return false
	return city_flag or not line_check


func _open_map() -> bool:
	if rooms == null or not MenuFlow.can_pause(_pause_ctx()) or dialogue_box.is_open() or player.dying:
		return false
	if map_layer == null:
		map_layer = CanvasLayer.new()
		map_layer.layer = 20
		map_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(map_layer)
		map_screen = MapScreen.new()
		map_layer.add_child(map_screen)
		map_screen.closed.connect(_on_map_closed)
	map_screen.open_map(rooms, room_id, player.global_position, [], map_marks())
	get_tree().paused = true
	feel.stop_rumble()
	hud.set_gear_shown(false)
	return true


## 地圖記號：這一夜的燈臺（點亮了沒）、頭目的位置（打倒後不標）
func map_marks() -> Array:
	var out: Array = []
	for stand in Night.LAMP_STANDS:
		out.append({"kind": "lamp", "pos": Vector2(float(stand.x), float(stand.get("y", G)) - 32.0), "lit": level.lit_lamps.has(stand.id)})
	if boss != null and boss.defeated_at < 0.0:
		out.append({"kind": "boss", "pos": Vector2(boss.position.x, G - 32.0)})
	return out


func _on_map_closed() -> void:
	get_tree().paused = false
	for action in MenuFlow.RESUME_GUARD_ACTIONS + ["map"]:
		Input.action_release(action)
	hud.set_gear_shown(MenuFlow.gear_shown(_pause_ctx()))


## ---- 暫停選單 ----

## 現在的狀況（MenuFlow.can_pause、gear_shown 用）
func _pause_ctx() -> Dictionary:
	return {"transition": fade_from_ms >= 0.0, "paused": get_tree().paused, "smoke": smoke_total > 0,
		"pause_check": pause_check}


## 叫出暫停：世界、敵人、頭目、對話、字幕計時全部停住（get_tree().paused），畫面壓暗一半，選單蓋在上面
func _open_pause() -> bool:
	if not MenuFlow.can_pause(_pause_ctx()):
		return false
	if pause_layer == null:
		pause_layer = CanvasLayer.new()
		pause_layer.layer = 20
		pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(pause_layer)
		pause_menu = MenuScreen.new()
		pause_menu.instant = pause_check
		pause_layer.add_child(pause_menu)
		pause_menu.closed.connect(_on_pause_closed)
		pause_menu.chosen.connect(_on_pause_chosen)
		pause_menu.page_changed.connect(_on_pause_page)
		pause_menu.sound_requested.connect(_on_sfx_cue)
	pause_menu.setup_pause("%s・%s" % [Night.def.ordinal, Night.def.area], Night.index, checkpoint_x)
	get_tree().paused = true
	feel.stop_rumble()
	dark_before_pause = dark.color
	dark.color = Color(dark.color.r * 0.5, dark.color.g * 0.5, dark.color.b * 0.5, 1.0)
	hud.set_dim(0.45)
	hud.set_texts_hidden(true)
	# 對話框先收起來（面板和暫停的標題牌疊在一起很亂）；對話停在同一句、同一個選項，關掉暫停後原樣出現
	dialogue_box.visible = false
	hud.set_gear_shown(false)
	touch_controls.set_mode("hidden")
	sfx.play("menu")
	return true


## 暫停的子頁（設定、操作說明）蓋滿大半個畫面，HUD 整個收起來；回到暫停根頁再淡淡顯示
func _on_pause_page(page_kind: String) -> void:
	hud.visible = page_kind == "root"


## 繼續旅程：世界接著走；關選單那一下還按著的跳躍、攻擊、確認不算數（不會一回來就跳、一回來就跳過一句對話）
func _on_pause_closed() -> void:
	get_tree().paused = false
	dark.color = dark_before_pause
	hud.visible = true
	hud.set_dim(1.0)
	hud.set_texts_hidden(false)
	dialogue_box.visible = true
	_update_touch_mode()
	for action in MenuFlow.RESUME_GUARD_ACTIONS:
		Input.action_release(action)
	dialogue_box.swallow_held()
	hud.set_gear_shown(MenuFlow.gear_shown(_pause_ctx()))


## 回到主選單（確認後）：記憶體換回存檔（沒存到的旗標不帶回去），回標題；「繼續旅程」從最近點亮的燈臺接著走
func _on_pause_chosen(id: String) -> void:
	if id != "title":
		return
	MenuFlow.reload_saved()
	get_tree().paused = false
	TitleScreen.skip_intro_once = true
	get_tree().change_scene_to_file(TITLE_SCENE)


func _on_gear_pressed() -> void:
	_open_pause()


func _on_joy_changed(_device: int, connected: bool) -> void:
	if not connected:
		_auto_pause()


## 自動暫停：視窗失去焦點、手把拔掉、網頁版退出全螢幕（自動試玩不會）
func _auto_pause() -> void:
	if smoke_total > 0:
		return
	_open_pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree() and hud != null:
		# 視窗通知仍在走訪子節點，此時直接建立暫停層會失敗。
		_auto_pause.call_deferred()


func _dim_layer(layer: CanvasLayer, k: float) -> void:
	for child in layer.get_children():
		if child is CanvasItem:
			(child as CanvasItem).modulate = Color(k, k, k, (child as CanvasItem).modulate.a)


## 從標題進來的淡入：世界、HUD、對話框一起從底色亮起來
func _set_fade(k: float) -> void:
	modulate = Color(k, k, k, 1.0)
	hud.set_dim(k)
	if dialogue_box != null:
		_dim_layer(dialogue_box, k)


func _step_fade_and_display() -> void:
	if fade_from_ms >= 0.0:
		var k := clampf((float(Time.get_ticks_msec()) - fade_from_ms) / FADE_IN_MS, 0.0, 1.0)
		_set_fade(k)
		if k >= 1.0:
			fade_from_ms = -1.0
	# 網頁版按 Esc 退出全螢幕：瀏覽器把 Esc 吃掉，遊戲收不到，改成偵測全螢幕被關掉時自動暫停（menus.md 2.1）
	var fs := GameSettings.is_fullscreen()
	if OS.has_feature("web") and was_fullscreen and not fs:
		_auto_pause()
	was_fullscreen = fs
	if not get_tree().paused:
		hud.set_gear_shown(MenuFlow.gear_shown(_pause_ctx()))


## ---- 暫停檢查（--pause-check） ----

## 每一格遊戲（自動試玩）看要不要叫出暫停：一般遊玩、對話中、頭目戰中各一次
func _pause_check_trigger(frame: int) -> void:
	if dialogue_box.is_open():
		pc_dialogue_frame = frame
	# 上一次關掉後還在等「時間接著走」的檢查：先不開下一次
	if not pause_check or pc_stage != "" or pc_closed_frame >= 0 or get_tree().paused:
		return
	pc_frame = frame
	var stage := ""
	if dialogue_box.is_open() and pause_trace.dialogue == "" and now - dialogue_box.node_at > 200.0:
		stage = "dialogue"
	elif boss.active() and boss_rebuild_at < 0.0 and pause_trace.boss == "" and boss.brain.mode != "awakening":
		stage = "boss"
	elif frame >= 60 and frame - pc_dialogue_frame >= 90 and pause_trace.plain == "" and not dialogue_box.is_open() \
			and not boss.active() and not player.dying:
		stage = "plain"
	if stage == "":
		return
	pc_snap = _pause_snapshot()
	if _open_pause():
		pc_stage = stage
		pc_ticks = 0
		pause_trace.opened += 1


func _pause_snapshot() -> Dictionary:
	var dolls: Array = []
	for d in enemies:
		dolls.append([d.position, d.brain.health])
	return {"now": now, "p": player.global_position, "v": player.velocity, "hp": player.health,
		"boss_mode": boss.brain.mode, "boss_hp": boss.brain.health, "boss_tel": boss.telegraph_until,
		"boss_p": boss.position, "dlg": dialogue_box.dialogue.node_id if dialogue_box.is_open() else "",
		"dlg_sel": dialogue_box.selected, "line_until": hud.line_until, "dolls": dolls, "clock": hitstop.clock_ms}


## 暫停中每一格（SceneTree.process_frame 照樣發）：拍選單、翻設定和操作說明，最後確認世界沒動再關掉
func _pause_check_tick() -> void:
	if pc_stage == "":
		if pc_closed_frame >= 0 and pc_frame - pc_closed_frame >= 30:
			# 關掉 30 格後：遊戲時間要接著走
			if now > pc_closed_now + 300.0:
				pause_trace.resumed += 1
			pc_closed_frame = -1
		return
	if not get_tree().paused:
		return
	pc_ticks += 1
	var tag := "" if pc_stage == "plain" else "_" + pc_stage
	if pc_stage == "plain":
		match pc_ticks:
			20:
				_pause_shot("menu_pause")
				pause_menu.handle("down")
				pause_menu.handle("accept")
			36:
				_pause_shot("menu_settings_pause")
				pause_menu.handle("cancel")
			44:
				pause_menu.sel = MenuFlow.PAUSE_ITEMS.find("controls")
				pause_menu.handle("accept")
			60:
				_pause_shot("menu_controls")
				pause_menu.handle("cancel")
			68:
				pause_menu.sel = MenuFlow.PAUSE_ITEMS.find("title")
				pause_menu.handle("accept")
			84:
				_pause_shot("menu_pause_confirm")
				pause_menu.handle("cancel")
			100:
				_pause_check_close()
	else:
		if pc_ticks == 20:
			_pause_shot("menu_pause" + tag)
		elif pc_ticks == 40:
			_pause_check_close()


func _pause_check_close() -> void:
	var after := _pause_snapshot()
	var diff: Array = []
	for key in pc_snap:
		if str(pc_snap[key]) != str(after[key]):
			diff.append(key)
	pause_trace[pc_stage] = "ok" if diff.is_empty() else "moved:" + ",".join(diff)
	if pause_menu.kind() != "root":
		pause_trace[pc_stage] += ";page=" + pause_menu.kind()
	pc_stage = ""
	pc_closed_frame = pc_frame
	pc_closed_now = now
	pause_menu.handle("cancel")


func _pause_shot(shot: String) -> void:
	if shot_dir == "":
		return
	var image := get_viewport().get_texture().get_image()
	if image != null:
		image.save_png("%s/%s.png" % [shot_dir, shot])
		print("MENU_SHOT ", shot)


static func pause_trace_ok(tr: Dictionary) -> bool:
	return tr.plain == "ok" and tr.dialogue == "ok" and tr.boss == "ok" and int(tr.resumed) >= 3


## 回到站得住的地面（不會回到坑上、石塊裡、深流沙或荊棘上）；same_segment 時只在 x 那段地面裡找
func _safe_x(x: float, same_segment: bool = false) -> float:
	return Traversal.safe_ground_x(x, Night.GROUND_SEGMENTS, Night.BLOCKS, Night.QUICKSAND, 70.0, Night.THORN_ROWS, same_segment)


## 星火、E 互動、開對話現在鎖住了嗎（倒下中、重生後前 350 ms）
func _actions_locked() -> bool:
	return PlayerDeath.actions_locked(player.dying, player.input_locked, now - player.respawned_at)


## 鈴心（月下鳴鐘機制 3/6）：碰到就撿，前兩枚回生命，第三枚上限提高並回滿；撿了馬上存檔（死掉也保留）
func _check_bellhearts(p: Vector2) -> void:
	var h := BellHeart.touching(Night.index, p)
	if h.is_empty():
		return
	var kind := BellHeart.collect(String(h.id))
	if kind == "":
		return
	bellheart_count += 1
	if kind == "max":
		player.health = Sins.max_health()
		hud.show_banner("三枚鈴心齊聚　・　生命上限提升", now)
	else:
		player.health = mini(Sins.max_health(), player.health + BellHeart.heal())
		hud.show_banner("拾得鈴心　・　%d／%d" % [BellHeart.count(), BellHeart.total()], now)
		if BellHeart.count() == 1:
			hud.say(["高處藏著古鐘遺落的鈴心。集滿三枚，生命上限會提高。"], now)
	sfx.play("shard", 1.0)
	sparks.append({"pos": Vector2(float(h.x), float(h.y) - BellHeart.float_px()), "at": now, "rot": now * 0.01})
	SaveGame.save(Night.index, SaveGame.active_path, checkpoint_x)
	level.queue_redraw()


## 腳邊有沒有還沒點亮的燈臺（和 _check_lamps 同一個距離、同一層樓）
func _unlit_lamp_near(p: Vector2) -> bool:
	for stand in Night.LAMP_STANDS:
		if absf(p.x - stand.x) <= Tuning.ACTION.lamp_reach_px and CityNight.same_floor(stand, p) and not level.lit_lamps.has(stand.id):
			return true
	return false


func _check_lamps(p: Vector2, locked: bool = false) -> void:
	var x := p.x
	for stand in Night.LAMP_STANDS:
		# 城市的燈臺有 y：要在同一層樓
		if absf(x - stand.x) > Tuning.ACTION.lamp_reach_px or not CityNight.same_floor(stand, p):
			if lamp_pending == String(stand.id):
				lamp_pending = ""
			continue
		# 燈臺要站在地上才點（Kai 12/18）：在空中按 E 記下來，落地再點
		var want := Input.is_action_just_pressed("interact") and not locked
		if want and not player.is_on_floor():
			lamp_pending = String(stand.id)
			want = false
		elif lamp_pending == String(stand.id) and player.is_on_floor() and not locked:
			lamp_pending = ""
			want = true
		if level.lit_lamps.has(stand.id) and spirits:
			hud.show_hint("互動　・　燈臺休息" if _touch_enabled() else "E　・　燈臺休息", now, 300.0)
		if not level.lit_lamps.has(stand.id):
			hud.show_hint("互動　・　點亮燈臺" if _touch_enabled() else "E 點亮燈臺", now, 300.0)
			if want:
				level.light_lamp(stand.id)
				sfx.play("lamp")
				if city:
					(city_trace.lamps as Array).append(String(stand.id))
				checkpoint_x = stand.x
				SaveGame.save(Night.index, SaveGame.active_path, checkpoint_x)
				_rest_at_lamp()
				_passive_fired(passive.feed("lamp", now))
				wrath_gain_at_lamp = Sins.night_gain("wrath", Night.index)
				var changes := Sins.refresh_levels()
				player.health = Sins.max_health()
				player.energy = Tuning.ACTION.max_energy
				hud.show_banner(stand.name, now)
				hud.say(stand.lines + _sin_change_lines(changes) + _lamp_sin_hints(String(stand.id)), now)
		elif want:
			if not RunProfile.active.is_empty():
				checkpoint_x = stand.x
				SaveGame.save(Night.index, SaveGame.active_path, checkpoint_x)
			_rest_at_lamp()
			sfx.play("recover")
			var rest := _lamp_rest(String(stand.id))
			var changes := Sins.refresh_levels()
			player.health = Sins.max_health()
			var extra := rest + _sin_change_lines(changes) + _lamp_sin_hints(String(stand.id))
			if extra.is_empty():
				hud.advance_dialogue(now)
			else:
				hud.say(extra, now)


func _check_thorns(p: Vector2) -> void:
	if not Night.thorns_out(now) or p.y < G - 40.0:
		return
	for row in Night.THORN_ROWS:
		if p.x >= row.x - 10.0 and p.x <= row.x + row.width + 10.0:
			_hurt_player(Night.THORN_CYCLE.damage, p.x - player.facing * 10.0)


func _lit(target: Vector2, extra: float = 0.0) -> bool:
	return player.raised and player.lantern_point().distance_to(target) <= player.light_radius() + extra


func _update_enemies(delta_ms: float) -> void:
	var body := Rect2(player.global_position.x - 15.0, player.global_position.y - 64.0, 30.0, 64.0)
	_teach_shell()
	for doll in enemies:
		if not doll.alive():
			doll.tick_dead(now)
			continue
		if doll.brain.shell_intact:
			var result: Dictionary = doll.brain.expose_shell(_lit(Vector2(doll.position.x, doll.position.y - 60.0)), delta_ms, now, Tuning.ACTION.shell_break_light_ms)
			doll.shell_progress = result.progress
			if result.broke:
				hud.show_banner("夜殼碎了　・　趁現在攻擊", now, 1400.0)
				sfx.play("shellBreak")
				shell_taught = true
		for event in doll.tick(now, delta_ms, player):
			if event.type == "telegraph":
				sfx.play("telegraph")
			elif event.type == "strike":
				var dx: float = player.global_position.x - doll.position.x
				var in_front: bool = signf(dx) == float(event.direction) or absf(dx) < 20.0
				var same_floor := absf(player.global_position.y - doll.position.y) < 150.0
				if in_front and absf(dx) <= float(event.reach) and same_floor:
					_hurt_player(int(event.damage), doll.position.x)
		if doll.hurt_box().intersects(body):
			_hurt_player(int(doll.brain.arch.contact_damage), doll.position.x)


## 夜殼教學：最近一隻有殼、活著、同一層的敵人在 SHELL_TEACH_RANGE 內，就持續顯示怎麼破殼＋照亮進度
func _teach_shell() -> void:
	if shell_taught or dialogue_box.is_open():
		return
	var best: StrawDoll = null
	var best_d := SHELL_TEACH_RANGE
	for doll in enemies:
		if not doll.alive() or not doll.brain.shell_intact:
			continue
		var d := absf(doll.position.x - player.global_position.x)
		if d < best_d and absf(doll.position.y - player.global_position.y) < 150.0:
			best = doll
			best_d = d
	if best == null:
		return
	hud.show_hint(shell_hint_text(best.shell_progress, _touch_enabled()), now, 250.0)


## 夜殼提示的字：還沒照時教按鍵，照的時候顯示進度（百分比），純計算給測試用
static func shell_hint_text(progress: float, touch: bool) -> String:
	var key := "按住「舉燈」" if touch else "按住 V 舉燈"
	if progress <= 0.0:
		return "藍色的夜殼擋住攻擊　・　%s照它" % key
	# 用字顯示百分比（不畫方塊之類的程式幾何圖形，美術硬性規定）；殼本身也會越照越亮
	return "照亮夜殼　%d%%　撐住別放開" % clampi(int(round(progress * 100.0)), 1, 100)


func _update_moths(delta_ms: float) -> void:
	var body := Rect2(player.global_position.x - 15.0, player.global_position.y - 64.0, 30.0, 64.0)
	for moth in moths:
		if not moth.alive():
			moth.tick_dead(now)
			continue
		moth.tick(now, delta_ms, player)
		if moth.hurt_box().intersects(body) and _hurt_player(Night.MOTH.contact_damage, moth.position.x):
			moth.position = moth.home + Vector2(0, -80)


func _update_boss(delta_ms: float) -> void:
	# 城市：頭目區下面還有暗渠（G19），要站在地面那一層才算進頭目區
	if not arena_locked and not boss_peaceful and boss.brain.mode == "dormant" and player.global_position.x > Night.ARENA_GATE_X \
			and (not city or absf(player.global_position.y - G) < CityNight.SAME_FLOOR):
		arena_locked = true
		level.lock_arena(true)
		boss.awaken(now)
		# 開場白只在第一次進頭目區說（試玩回報 #11：每次重來都重播，又蓋住地面）
		if not boss_intro_said:
			boss_intro_said = true
			hud.say(Night.BOSS_LINES.intro, now)
	if boss.brain.mode == "dormant":
		return
	if boss.brain.shell_intact:
		var raised_radius := Tuning.lantern_light_radius(player.energy, true)
		var lit := player.raised and player.lantern_point().distance_to(boss.heart_point()) <= raised_radius + 40.0
		boss.expose(lit, delta_ms, now)
	boss.tick(now, delta_ms, player)
	# 結尾對話也要白貓站在地上才開（Kai 12/18）
	if boss_fall_done_at > 0.0 and now >= boss_fall_done_at and player.is_on_floor():
		boss_fall_done_at = -1.0
		_after_boss_fall()


func _on_sfx_cue(id: String) -> void:
	if sfx != null:
		sfx.play(id)


func _on_player_swing(step: int) -> void:
	_passive_fired(passive.action("attack", now))
	sfx.play("swing", 1.2 if Combo.is_finisher(step) else 1.0)


func _on_player_dashed() -> void:
	_passive_fired(passive.action("dash", now))
	sfx.play("dash")


func _on_player_jumped() -> void:
	_passive_fired(passive.action("jump", now))
	sfx.play("jump")


func _on_hit_window(step: int) -> void:
	var reach: float = Tuning.FEEL.melee_reach_px
	var height: float = Tuning.FEEL.melee_height_px
	var p := player.global_position
	var box := Rect2(p.x if player.facing > 0 else p.x - reach, p.y - height, reach, height)
	var strike := passive.strike_mult()
	var damage := Parry.counter_damage(int(round(Combo.damage_for(step) * strike)), player.counter_until, now)
	var counter := now < player.counter_until
	player.counter_until = -100000.0
	if counter:
		strike = maxf(strike, 1.01)
	var finisher := Combo.is_finisher(step)
	var heavy := finisher or strike > 1.0
	# 打擊感事件：連段 1–2 段 light、第 3 段（或看穿弱點）finisher；打倒小怪 kill；打中頭目 boss_hit；被夜殼彈開 boss_shell
	var ev := "finisher" if heavy else "light"
	if finisher and spirits:
		spirits.finisher(now)
	var landed := false
	var killed := false
	var boss_dealt := false
	var shell_bounce := false
	for doll in enemies:
		if doll.alive() and doll.hurt_box().intersects(box):
			if _hit_doll(doll, damage, ev):
				_spark(box, doll.hurt_box(), "kill" if not doll.alive() else ev)
				landed = true
				killed = killed or not doll.alive()
	for moth in moths:
		if moth.alive() and moth.hurt_box().intersects(box):
			moth.damage(damage, now)
			_spark(box, moth.hurt_box(), ev)
			landed = true
			killed = killed or not moth.alive()
	_strike_npcs(box)
	_provoke_boss(box)
	if boss.active() and boss.hurt_box().intersects(box):
		var result := boss.take_hit(damage, now)
		if result.dealt > 0:
			_spark(box, boss.hurt_box(), "boss_hit")
			boss_dealt = true
		landed = landed or result.dealt > 0
		if result.blocked_by_shell:
			hud.show_banner("打不動　・　舉燈照門心的夜殼", now, 1200.0)
			shell_bounce = true
	if not landed and shell_bounce:
		_spark(box, boss.hurt_box(), "boss_shell")
		hitstop.request(feel.hit("boss_shell", now).stop)
	if landed:
		sfx.play("finisher" if finisher else "hit")
		player.energy = minf(Tuning.ACTION.max_energy, player.energy + Tuning.FEEL.hit_energy)
		if killed:
			ev = "kill"
		elif boss_dealt and not heavy:
			ev = "boss_hit"
		hitstop.request(feel.hit(ev, now).stop)
		if strike > 1.0:
			passive.consume_strike()
			hud.show_banner(_passive_label("看穿了弱點"), now, 900.0)
		_passive_fired(passive.feed("hit", now))
		if finisher:
			_passive_fired(passive.feed("finisher", now))


## ev 是打擊感事件（light／finisher／starfire）；打倒時照 kill 的擊退和閃白
func _hit_doll(doll: StrawDoll, damage: int, ev: String) -> bool:
	var result: Dictionary = doll.brain.damage(damage, now)
	if result.blocked_by_shell:
		hud.show_banner("打不動　・　舉燈照它 %s 秒" % str(Tuning.ACTION.shell_break_light_ms / 1000.0), now, 1200.0)
		return false
	var fe := "kill" if result.killed else ev
	var fl: Array = HitFeel.flash_of(fe)
	var kn: Array = HitFeel.knock_of(fe)
	doll.feel_hit(now, now + float(fl[1]), float(fl[2]), float(fl[1]), HitFeel.local_freeze(fe))
	doll.on_hurt(now)
	doll.knock(signf(doll.position.x - player.global_position.x), float(kn[0]), float(kn[1]), float(kn[2]))
	if result.killed:
		_passive_fired(passive.feed("kill", now))
		player.energy = minf(Tuning.ACTION.max_energy, player.energy + Tuning.FEEL.lamp_shard_energy * doll.brain.arch.lamp_shards)
		doll.die(now, signf(doll.position.x - player.global_position.x))
	return true


## 命中那一刻在攻擊框和受擊框交會的地方冒一下火花
func _spark(attack_box: Rect2, target_box: Rect2, ev: String = "light") -> void:
	var at := attack_box.intersection(target_box)
	var pos := at.get_center() if at.has_area() else target_box.get_center()
	sparks.append({"pos": pos, "at": now, "rot": fmod(now * 0.37 + pos.x, TAU)})
	# 打擊感：沿揮擊方向再散幾顆小火花（顆數照事件），320 ms 內淡完
	var dir := signf(target_box.get_center().x - player.global_position.x)
	var burst := HitFeel.spark_burst(ev, dir if dir != 0.0 else float(player.facing), int(now) + int(pos.x))
	for i in range(1, burst.size()):
		var b: Dictionary = burst[i]
		var off: Vector2 = b.dir * float(b.speed) * 0.12
		sparks.append({"pos": pos + off, "at": now, "rot": fmod(now * 0.37 + pos.x + i, TAU), "ms": float(b.ms),
			"scale": SPARK_SCALE * 0.45 * float(b.scale)})


func _draw_sparks(layer: CanvasItem) -> void:
	for sp in sparks:
		var t := clampf((now - float(sp.at)) / float(sp.get("ms", SPARK_MS)), 0.0, 1.0)
		var tint: Color = sp.get("color", Color.WHITE)
		FxArt.draw_at(layer, "hit_spark", "hot_spot", sp.pos, float(sp.get("scale", SPARK_SCALE)) * lerpf(0.85, 1.0, t), Color(tint, 1.0 - t * t), false, float(sp.rot))


func _try_starfire() -> void:
	# 憤怒（七罪 v1）：星火消耗 20／25／33、3 級冷卻 ×1.5（和瞬息本能的 ×0.5 相乘）
	var cost := Sins.starfire_cost()
	if now < next_starfire_at or player.energy < cost:
		return
	player.energy -= cost
	next_starfire_at = now + Tuning.FEEL.starfire_cooldown_ms * Sins.starfire_cooldown_mult() * passive.cooldown_mult(now)
	sfx.play("shard", 0.7)
	_passive_fired(passive.action("starfire", now))
	starfires_fired += 1
	var shot := Starfire.new()
	shot.position = player.lantern_point()
	shot.dir = float(player.facing)
	add_child(shot)
	starfires.append({"node": shot, "vx": player.facing * Tuning.FEEL.starfire_speed, "born": now})


func _update_starfires(delta_ms: float) -> void:
	var keep: Array = []
	for shot in starfires:
		var node: Starfire = shot.node
		node.position.x += float(shot.vx) * delta_ms / 1000.0
		if node.light != null:
			node.light.energy = Lighting.starfire_energy(node.position, level.lit_lamp_points(), player.lantern_point())
		var radius: float = Tuning.FEEL.starfire_radius_px
		var box := Rect2(node.position - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
		var hit := false
		for doll in enemies:
			if not hit and doll.alive() and doll.hurt_box().intersects(box):
				if _hit_doll(doll, Tuning.FEEL.starfire_damage, "starfire"):
					_spark(box, doll.hurt_box(), "starfire")
					# 遠程不卡主角：打倒也只震鏡頭、手把，不全場頓幀
					feel.hit("kill" if not doll.alive() else "starfire", now)
				hit = true
		for moth in moths:
			if not hit and moth.alive() and moth.hurt_box().intersects(box):
				moth.damage(Tuning.FEEL.starfire_damage, now)
				_spark(box, moth.hurt_box(), "starfire")
				feel.hit("starfire", now)
				hit = true
		if not hit and _strike_npcs(box):
			hit = true
		if not hit:
			_provoke_boss(box)
		if not hit and boss.active() and boss.hurt_box().intersects(box):
			if boss.take_hit(Tuning.FEEL.starfire_damage, now).dealt > 0:
				_spark(box, boss.hurt_box(), "starfire")
				feel.hit("starfire", now)
			hit = true
		if hit or now - float(shot.born) > Tuning.FEEL.starfire_lifetime_ms:
			node.queue_free()
		else:
			keep.append(shot)
	starfires = keep


## attacker：1 有攻擊者（敵人、頭目、荊棘），0 沒有（掉坑、流沙），-1 照 ignore_invulnerable 判斷（無視無敵的是掉坑這種）
func _hurt_player(amount: int, from_x: float, ignore_invulnerable: bool = false, attacker: int = -1) -> bool:
	var attacked := (not ignore_invulnerable) if attacker < 0 else attacker == 1
	# 頭目崩落的 1.8 秒裡主角不受傷（任務 #14）
	if BossOutro.protects_player(boss.defeated_at, now):
		return false
	# 倒下中、重生後 3 秒（遊戲總監）：敵人、頭目、荊棘、掉坑、深流沙一律不扣血
	if player_damage_blocked(player.dying, now, player.respawned_at):
		if not player.dying:
			death_trace.guard_blocked += 1
			if attacked:
				_deflect(from_x)
		return false
	if not ignore_invulnerable and player.is_invulnerable(now):
		# 閃避途中躲掉的攻擊：星辰被動算一次「精準閃避」
		if player.is_dashing(now):
			_passive_fired(passive.dodge(player.dash_until, now))
		return false
	# 完美格擋（月下鳴鐘）：按下格擋鍵 0.19 秒內被打到不扣血、對方僵直、接著可以追擊；按住格擋只減半
	if attacked:
		match Parry.outcome(player.guard_pressed_at, player.guard_held(), now):
			"perfect":
				_parry(from_x)
				return false
			"block":
				amount = Parry.blocked_amount(amount)
				if not block_hint_shown:
					block_hint_shown = true
					hud.show_hint("格擋減傷　・　刀落前一瞬間再按 %s 可以無傷化解" % _guard_key(), now, 2600.0)
	var taken := passive.incoming(amount, now)
	if taken.absorbed:
		player.invulnerable_until = now + 700.0
		hud.show_banner(_passive_label("擋下了這一擊"), now, 1200.0)
		return false
	if not player.hurt(int(taken.amount), from_x, now, ignore_invulnerable, taken.knockback):
		return false
	sfx.play("fall" if is_nan(from_x) else "hurt")
	_passive_fired(passive.feed("hurt", now))
	var heavy := amount >= int(Tuning.FEEL.heavy_hurt_damage)
	hitstop.request(Tuning.FEEL.heavy_hurt_hit_stop_ms if heavy else Tuning.FEEL.hurt_hit_stop_ms)
	# 打擊感：受傷震動和手把（沒有攻擊者的掉坑只閃色，不震）
	if attacked:
		feel.hit("hurt_heavy" if heavy else "hurt", now)
	_hurt_fx(from_x, attacked, heavy and taken.knockback, taken.knockback)
	if PlayerDeath.guarded(now, player.respawned_at + Tuning.FEEL.respawn_invulnerable_ms):
		death_trace.hurt_after_guard += 1
	if player.health <= 0:
		_on_player_down()
	return true


## 主角被打到（A9）：淡玫瑰火花在胸口往攻擊者那側 10 px（閃色在 player.hurt 裡）；
## 重擊（≥15、有擊退）後腳揚塵、震鏡頭 3 px；堅定守序擋下擊退那一下火花小一號；掉坑沒有攻擊者，只閃色
func _hurt_fx(from_x: float, attacked: bool, heavy: bool, knockback: bool) -> void:
	if attacked:
		var side := signf(from_x - player.global_position.x)
		var pos := player.global_position + Vector2(side * 10.0, -58.0)
		sparks.append({"pos": pos, "at": now, "rot": randf() * TAU, "ms": HURT_SPARK_MS, "color": HURT_SPARK_COLOR,
			"scale": HURT_SPARK_SCALE if knockback else STEADFAST_SPARK_SCALE})
	if heavy:
		var dir := signf(player.hurt_v0) if player.hurt_v0 != 0.0 else -float(player.facing)
		var foot := player.global_position + Vector2(player.rig.bone_local("bootB").x if player.rig else 0.0, 2.0)
		hurt_dusts.append({"pos": foot + Vector2(dir * 8.0, 0.0), "at": now, "dir": dir})


## 完美格擋：火花、頓幀、離最近的那隻（範圍內）僵直往後彈，接著 COUNTER_MS 內下一刀是追擊
func _parry(from_x: float) -> void:
	parry_count += 1
	player.counter_until = now + Parry.COUNTER_MS
	player.lunar = Parry.gain_lunar(player.lunar)
	player.guard_ready_at = now
	player.invulnerable_until = maxf(player.invulnerable_until, now + 250.0)
	var side := signf(from_x - player.global_position.x) if not is_nan(from_x) else float(player.facing)
	deflects.append({"pos": player.global_position + Vector2(side * 18.0, -54.0), "at": now})
	hitstop.request(feel.hit("block", now).stop)
	sfx.play("hit")
	var px := player.global_position.x
	var nearest: StrawDoll = null
	for doll in enemies:
		if doll.alive() and absf(doll.position.x - px) < Parry.STAGGER_RANGE_PX:
			if nearest == null or absf(doll.position.x - px) < absf(nearest.position.x - px):
				nearest = doll
	if nearest != null and nearest.brain.parried(now, Parry.DOLL_STAGGER_MS):
		var kn: Array = HitFeel.knock_of("block")
		nearest.knock(signf(nearest.position.x - px), float(kn[0]) * 1.6, float(kn[1]))
	elif boss.active() and absf(boss.position.x - px) < Parry.STAGGER_RANGE_PX + 120.0:
		boss.brain.parried(now, Parry.BOSS_STAGGER_MS)
	hud.show_banner("完美格擋　・　按 %s 追擊" % _attack_key(), now, 1240.0)


## 月華斬：月華滿三格才放得出來，前後 230 px 內的敵人、頭目都挨 BURST_DAMAGE 並僵直；月華歸零
func _try_burst() -> bool:
	if not Parry.can_burst(player.lunar):
		hud.show_hint("完美格擋三次、蓄滿三格月華才能放月華斬", now, 2000.0)
		return false
	player.lunar = 0
	burst_count += 1
	var box := Parry.burst_box(player.global_position)
	var killed := false
	for doll in enemies:
		if doll.alive() and doll.hurt_box().intersects(box):
			_hit_doll(doll, Parry.BURST_DAMAGE, "finisher")
			_spark(box, doll.hurt_box(), "kill" if not doll.alive() else "finisher")
			killed = killed or not doll.alive()
			if doll.alive():
				doll.brain.parried(now, Parry.DOLL_STAGGER_MS)
	for moth in moths:
		if moth.alive() and moth.hurt_box().intersects(box):
			moth.damage(Parry.BURST_DAMAGE, now)
			_spark(box, moth.hurt_box(), "finisher")
	_provoke_boss(box)
	if boss.active() and boss.hurt_box().intersects(box):
		var result := boss.take_hit(Parry.BURST_DAMAGE, now)
		if result.dealt > 0:
			_spark(box, boss.hurt_box(), "boss_hit")
			boss.brain.parried(now, Parry.BOSS_STAGGER_MS)
	sfx.play("finisher")
	hitstop.request(feel.hit("kill" if killed else "finisher", now).stop)
	hud.show_banner("月華斬", now, 900.0)
	return true


func _guard_key() -> String:
	return "格擋" if hud.touch_mode else "R"


func _attack_key() -> String:
	return "攻擊" if hud.touch_mode else "X"


## 復活無敵中擋下攻擊：接觸點閃一下、光環亮一下；300 ms 內最多一次
func _deflect(from_x: float) -> void:
	if not PlayerDeath.deflect_ready(now, last_deflect_at):
		return
	last_deflect_at = now
	death_trace.deflects += 1
	var side := signf(from_x - player.global_position.x)
	deflects.append({"pos": player.global_position + Vector2(side * 14.0, -50.0), "at": now})
	# 打擊感：格擋成功。主角只停 45 ms，打過來的那隻多停、往後彈開
	hitstop.request(feel.hit("block", now).stop)
	var nearest: StrawDoll = null
	for doll in enemies:
		if doll.alive() and absf(doll.position.x - from_x) < 120.0:
			if nearest == null or absf(doll.position.x - from_x) < absf(nearest.position.x - from_x):
				nearest = doll
	if nearest != null:
		var kn: Array = HitFeel.knock_of("block")
		nearest.freeze_until = maxf(nearest.freeze_until, now + HitFeel.local_freeze("block"))
		nearest.knock(signf(nearest.position.x - player.global_position.x), float(kn[0]), float(kn[1]))


## 光環、微光、擋下的閃光每格更新（頓幀中也畫）
func _ward_presentation() -> void:
	var rt := now - player.respawned_at
	var on := not player.dying and PlayerDeath.ward_on(rt)
	ward_glow.visible = on
	if on:
		ward_glow.energy = PlayerDeath.WARD_GLOW_ENERGY * PlayerDeath.ward_glow_k(rt)
		ward_glow.texture_scale = lantern_light.texture_scale * PlayerDeath.WARD_GLOW_SCALE
	deflects = deflects.filter(func(d): return now - float(d.at) < PlayerDeath.DEFLECT_MS)
	if force_death and not player.dying and player.rig:
		# 檢查跑：成形後到無敵結束主角不閃（A11）；一般受傷的無敵不低於 0.6（A10）
		if rt >= PlayerDeath.WARD_FROM and rt < Tuning.FEEL.respawn_invulnerable_ms:
			death_trace.guard_alpha_min = minf(float(death_trace.guard_alpha_min), player.rig.modulate.a)
		elif now - player.hurt_at < Tuning.FEEL.hurt_invulnerable_ms:
			death_trace.hurt_alpha_min = minf(float(death_trace.hurt_alpha_min), player.rig.modulate.a)
	hurt_dusts = hurt_dusts.filter(func(d): return now - float(d.at) < HURT_DUST_MS)
	ward_back_layer.queue_redraw()
	ward_front_layer.queue_redraw()


func _ward_bump_age() -> float:
	return now - last_deflect_at if now - last_deflect_at < PlayerDeath.DEFLECT_BUMP_MS else -1.0


## 光環的後半圈（骨架後面）：B11 有圖就畫 aura、ring_back；沒有就畫暫代星芒的後半圈
func _draw_ward_back(layer: CanvasItem) -> void:
	_draw_ward(layer, true)


func _draw_ward_front(layer: CanvasItem) -> void:
	_draw_ward(layer, false)
	# 擋下的閃光（世界座標換成主角的區域座標）
	for d in deflects:
		var u := clampf((now - float(d.at)) / PlayerDeath.DEFLECT_MS, 0.0, 1.0)
		var at: Vector2 = (d.pos as Vector2) - player.global_position
		var piece := PlayerDeath.ward_piece("deflect")
		if piece.has_area():
			FxArt.draw_region(layer, PlayerDeath.WARD_KEY, piece, at, PlayerDeath.WARD_ART_SCALE * 0.5, Color(1, 1, 1, 1.0 - u * u))
		else:
			FxArt.draw_at(layer, "star_spark", "hot_spot", at, PlayerDeath.DEFLECT_SCALE * lerpf(0.8, 1.0, u), Color(PlayerDeath.WARD_COLOR, 1.0 - u * u), false, -PI / 2.0)


func _draw_ward(layer: CanvasItem, back: bool) -> void:
	if player.dying:
		return
	var rt := now - player.respawned_at
	if not PlayerDeath.ward_on(rt) and PlayerDeath.ward_burst(rt).is_empty():
		return
	var bump := _ward_bump_age()
	var alpha := PlayerDeath.ward_alpha(rt, bump)
	var ring := PlayerDeath.ward_piece("ring_back" if back else "ring_front")
	if ring.has_area():
		var k := PlayerDeath.WARD_ART_SCALE * PlayerDeath.ward_size(rt)
		var center := FxArt.anchor(PlayerDeath.WARD_KEY, "ring_center")
		# ring_center 是兩件共同的中心（原圖座標）；換成這一件自己的中心偏移
		var at := PlayerDeath.WARD_CENTER + (ring.get_center() - center) * k if center != Vector2.ZERO else PlayerDeath.WARD_CENTER
		FxArt.draw_region(layer, PlayerDeath.WARD_KEY, ring, at, k, Color(1, 1, 1, alpha))
		if back:
			var aura := PlayerDeath.ward_piece("aura")
			if aura.has_area():
				FxArt.draw_region(layer, PlayerDeath.WARD_KEY, aura, Vector2(0.0, PlayerDeath.WARD_GLOW_DY), PlayerDeath.WARD_ART_SCALE,
					Color(1, 1, 1, PlayerDeath.WARD_AURA_ALPHA * PlayerDeath.ward_glow_k(rt)))
	else:
		for sp in PlayerDeath.ward_sparks(rt, bump):
			if bool(sp.back) == back:
				FxArt.draw_at(layer, "star_spark", "hot_spot", sp.pos, PlayerDeath.WARD_SPARK_SCALE, Color(PlayerDeath.WARD_COLOR, float(sp.alpha)), false, -PI / 2.0)
	if back:
		return
	for m in PlayerDeath.ward_motes(rt) + PlayerDeath.ward_burst(rt):
		_draw_mote(layer, "mote", m.pos, PlayerDeath.WARD_MOTE_SCALE, Color(PlayerDeath.WARD_COLOR, float(m.alpha)))


func _on_boss_hurt_player(amount: int, from_x: float) -> void:
	_hurt_player(amount, from_x)


func _on_boss_phase(phase: int) -> void:
	# 打擊感：轉階段全場凝住 110 ms、往下砸的震動、手把前強後弱
	if phase >= 2:
		hitstop.request(feel.hit("boss_phase", now).stop)
	if phase == 2:
		hud.show_banner(Night.BOSS_LINES.phase_two, now, 2600.0)
	elif phase == 3:
		hud.say([Night.BOSS_LINES.phase_three], now)


## 半血狂怒：和轉階段一樣全場凝住一下（字幕由頭目的 announce 出）
func _on_boss_enraged() -> void:
	hitstop.request(feel.hit("boss_phase", now).stop)
	boss_enraged_count += 1


func _on_boss_defeated() -> void:
	# 倒下當下就存勝利：崩落動畫和結尾對話途中關掉遊戲也不會丟掉（任務 #14）
	sfx.play("bossDown")
	# 回頭再打一次（rematch）不存檔：存檔照舊停在玩家走到的最遠那一夜
	if not rematch:
		BossOutro.save_victory(Night.index, Night.count())
	# 城市：頭目倒下，頭目門的旗標打開（RoomView 下一格開門，往 G14 的出口能走）
	if city:
		city_flags["boss_down"] = true
	arena_locked = false
	level.lock_arena(false)
	level.gate_lit_at = now
	hud.boss_ratio = -1.0
	boss_fall_done_at = now + EnemyFx.BOSS_FALL_MS
	# 打倒那一下頓 120 ms（比終結技 90 重一點，A1）
	hitstop.request(EnemyFx.BOSS_DEFEAT_HITSTOP_MS)


## 守像倒下落地：頓幀、震鏡頭（A1：560 ms 頓 60、震 8 px／250 ms）
func _on_boss_fall_impact(hitstop_ms: float, px: float, ms: float) -> void:
	if hitstop_ms > 0.0:
		hitstop.request(hitstop_ms)
	feel.request_shake(now, px, ms, "linear", 1.0, 0.5)


func _after_boss_fall() -> void:
	if rematch:
		# 回頭再打一次：結尾對話和結算上次已經走過，不再重播；門照樣能走
		hud.say(["%s又倒下了。門還開著。" % String(Night.def.boss.def.name)], now)
		return
	var talk := BossOutro.outro_talk(story)
	if talk != "" and not finale_done:
		# 打倒守門的守像後，先面對這一夜的核心選擇，再結算（選擇旗標和人格分數在選的時候才寫入，結算時存檔）
		_open_dialogue(Dialogue.new(talk, story.talks[talk]))
		return
	_finish_night()


func _finish_night() -> void:
	finished = true
	finished_at = now
	var ending: Array = Night.BOSS_LINES.ending.duplicate()
	if not story.is_empty():
		ending = Dialogue.summary_lines(story) + ending
	ending = _sin_summary_lines() + ending
	# 能力在頭目倒下時已經給了（存勝利那一刻），這裡只顯示
	var reward := BossOutro.reward_of(Night.index)
	if reward != "":
		ending.append("獲得能力　" + Journey.ABILITIES[reward].hint)
		sfx.play("ability")
	hud.say(ending, now)
	# 結尾走完：記下本夜完成、存成下一夜（含剛剛的選擇旗標、人格分數）
	BossOutro.save_finished(Night.index, Night.count())
	if Night.index < Night.count() - 1:
		# 不停住、不按 Space：白貓自己走進頭目身後的門（Kai 12/19）
		hud.show_banner("%s　完" % Night.def.ordinal, now, 3000.0)
	elif EveBell.here(Night.index) and not bell_rung:
		# 敲鐘結局（月下鳴鐘機制 6/6，Kai 12/21）：還沒結束，白貓要自己走去敲暮鐘
		finished = false
		bell_waiting = true
		hud.show_banner("封印已解　・　向右走，敲響暮鐘", now, 4000.0)
	else:
		var title_prompt := "點右下「繼續」回到標題" if _touch_enabled() else "按 Space 回到標題"
		var closing: String = RunProfile.active.get("ending", "千夜旅人走完了七夜")
		hud.show_center("%s　完\n\n%s　・　%s" % [Night.def.ordinal, closing, title_prompt])


## 暮鐘前：提示按 E，站在地上按下就敲鐘
func _check_bell(p: Vector2, locked: bool) -> void:
	if not bell_waiting or player.dying or not EveBell.near(p, G):
		return
	hud.show_hint("互動　・　敲響暮鐘" if _touch_enabled() else "E　敲響暮鐘", now, 300.0)
	if player.is_on_floor() and not locked and Input.is_action_just_pressed("interact"):
		_ring_bell()


## 敲鐘：鐘聲、震一下，出結局卡（文字來自 Arrow 劇本；集滿三枚鈴心是另一句）
func _ring_bell() -> void:
	bell_waiting = false
	bell_rung = true
	sfx.play("bell")
	feel.request_shake(now, 6.0, 420.0, "linear", 1.0, 0.5)
	finished = true
	finished_at = now
	var e := EveBell.ending(BellHeart.count(), BellHeart.total())
	var title_prompt := "點右下「繼續」回到標題" if _touch_enabled() else "按 Space 回到標題"
	var closing: String = RunProfile.active.get("ending", "千夜旅人走完了七夜")
	# 「封印已解」橫幅和提示列收掉，不和結局卡疊在一起
	hud.show_banner("", now, 0.0)
	hud.show_hint("", now, 0.0)
	hud.show_center("%s\n\n%s\n%s　・　%s\n%s" % [e.title, "\n".join(e.body), e.score, closing, title_prompt])


func _on_player_down() -> void:
	if spirits:
		spirits.clear_casts()
	smoke_stats["downs"] += 1
	feel.stop_rumble()
	# 致命那一下頓 140 ms（一般受傷 80），讓玩家知道這是最後一下（A1）
	hitstop.request(Tuning.FEEL.fatal_hit_stop_ms, Tuning.FEEL.fatal_hit_stop_ms)
	player.start_death(now)
	death_bones = {}
	death_motes = PlayerDeath.mote_spawns(player.death_sheet != null)
	death_banner_shown = false
	death_trace.deaths += 1
	death_trace.min_alpha = 1.0
	death_trace.air = not player.is_on_floor()
	death_trace.air_drop = -1.0


## 倒下中每一格（頓幀時不呼叫）：A1–A4
func _step_death(delta: float) -> void:
	player.death_step(now, delta)
	var t := player.death_t(now)
	# 橫幅在燈熄那一刻才出現（A3）
	if not death_banner_shown and t >= PlayerDeath.BANNER_AT:
		death_banner_shown = true
		hud.show_banner(DEATH_BANNER, now, PlayerDeath.BANNER_MS, PlayerDeath.BANNER_FADE_MS)
	hud.lantern_out = PlayerDeath.lamp_out(t)
	# 化成星砂：開始那一格記下每根骨頭的位置，星砂從這些點出生
	if death_bones.is_empty() and t >= PlayerDeath.dissolve_from(player.death_sheet != null):
		for bone in PlayerDeath.MOTE_BONES:
			death_bones[bone] = player.global_position + Vector2(0.0, player.rig.position.y) + player.rig.bone_local(bone)
	_aim_camera()
	lantern_light.position = player.lantern_glow_point()
	lantern_light.energy = LANTERN_ENERGY * Lighting.lantern_exposure(lantern_light.position, level.lit_lamp_points()) * PlayerDeath.lantern_light_k(t)
	dark.color = Color(dark_base * PlayerDeath.world_dim(t), 1.0)
	death_trace.min_alpha = minf(float(death_trace.min_alpha), player.rig.modulate.a)
	# 化成星砂之前骨架一直不透明（舊的受傷閃爍 0.45 不能出現在死亡裡）
	if t < PlayerDeath.dissolve_from(player.death_sheet != null) and player.rig.modulate.a < 0.99:
		death_trace.half_alpha += 1
	if death_trace.air and player.is_on_floor() and death_trace.air_drop < 0.0:
		death_trace.air_drop = player.global_position.y - player.death_from.y
	death_glow_layer.queue_redraw()
	death_dust_layer.queue_redraw()
	if t >= PlayerDeath.DEATH_MS:
		_respawn_now()


const DEATH_BANNER := "燈火熄了……"


## 1500 ms：在燈臺前重生（A5）。頭目戰中倒下：競技場先解鎖，頭目等鏡頭平移完再重建
func _respawn_now() -> void:
	respawn_cam_from = camera.get_screen_center_position()
	if smoke_total > 0:
		smoke_path.respawn_x.append(int(_safe_x(checkpoint_x)))
	if arena_locked:
		arena_locked = false
		level.lock_arena(false)
		boss_rebuild_at = PlayerDeath.boss_rebuild_at(now)
	Sins.refresh_levels()
	player.respawn(_safe_x(checkpoint_x), now)
	if spirits:
		spirits.refill()
	respawned_at = now
	# 保險：空中倒下等很久時也一樣，重生那一刻「燈火熄了……」一定已經收起來（QA3-11）
	if hud.banner_text() == DEATH_BANNER:
		death_trace.banner_left = maxf(float(death_trace.banner_left), Hud.banner_alpha(now, hud.banner_until, hud.banner_fade_ms))
		hud.banner_until = minf(hud.banner_until, now)
	respawn_panning = true
	camera.position_smoothing_enabled = false
	hud.lantern_out = true
	death_trace.respawns += 1
	if not death_tip_shown:
		death_tip_shown = true
		hud.show_hint(DEATH_TIP, now, 5000.0)


## 平移結束（競技場已經不在畫面裡）：把倒下時那一隻頭目換成新的、沉睡的
func _rebuild_boss() -> void:
	boss_rebuild_at = -1.0
	boss.queue_free()
	boss = StoneGate.new()
	add_child(boss)
	boss.hurt_player.connect(_on_boss_hurt_player)
	boss.announce.connect(func(text): hud.show_banner(text, now))
	boss.phase_changed.connect(_on_boss_phase)
	boss.enraged.connect(_on_boss_enraged)
	boss.defeated.connect(_on_boss_defeated)
	boss.fall_impact.connect(_on_boss_fall_impact)
	boss.cue.connect(_on_sfx_cue)
	_shell_was = false
	death_trace.rebuilt = boss.brain.mode
	camera.limit_left = 0


## 重生後的畫面：鏡頭平移、世界亮回來、徽章的燈亮回來（_update_presentation 每格呼叫）
func _respawn_presentation() -> void:
	var rt := now - respawned_at
	if respawn_panning:
		if PlayerDeath.panning(rt):
			camera.position = PlayerDeath.camera_pan(rt, respawn_cam_from, camera.position)
		else:
			respawn_panning = false
			camera.position_smoothing_enabled = not city
			camera.reset_smoothing()
			if city:
				view.cam_center = camera.position
	if rt >= 0.0 and rt < PlayerDeath.LIGHT_BACK_AT + PlayerDeath.LIGHT_BACK_MS + 100.0:
		dark.color = Color(dark_base * PlayerDeath.respawn_world_dim(rt), 1.0)
		hud.lantern_out = rt < PlayerDeath.LIGHT_BACK_AT
	# 聚回來的星砂、燈臺亮一下、死亡那邊最後幾顆星砂飄完（畫完最後一格也要清掉，所以每格都重畫）
	death_glow_layer.queue_redraw()
	death_dust_layer.queue_redraw()


## 倒下的地方：觸地灰塵（一般混色）
func _draw_death_dust(layer: CanvasItem) -> void:
	# 重擊受傷的揚塵（A9）：0.12 倍、不透明 0.45，260 ms ease-out 淡出、往擊退方向移 12 px
	for d in hurt_dusts:
		var u := clampf((now - float(d.at)) / HURT_DUST_MS, 0.0, 1.0)
		var e := PlayerDeath.ease_out(u)
		FxArt.draw_at(layer, "impact_dust", "base_center", (d.pos as Vector2) + Vector2(float(d.dir) * HURT_DUST_DRIFT * e, 0.0),
			HURT_DUST_SCALE, Color(1, 1, 1, HURT_DUST_ALPHA * (1.0 - e)), float(d.dir) < 0.0)
	if not player.dying:
		return
	var d := PlayerDeath.dust(player.death_t(now))
	if d.on:
		FxArt.draw_at(layer, "impact_dust", "base_center", player.global_position + Vector2(0.0, 4.0), PlayerDeath.DUST_SCALE, Color(1, 1, 1, float(d.alpha)))


## 相加層：熄燈的煙、化成的星砂、燈臺亮一下、聚回來的星砂（有 B8 cat_motes 就用新圖）
func _draw_death_glow(layer: CanvasItem) -> void:
	var t := player.death_t(now) if player.dying else now - player.died_at - player.death_air_wait
	if player.dying:
		var sm := PlayerDeath.smoke(t)
		if sm.on:
			var at := player.global_position + Vector2(0.0, player.rig.position.y) + player.rig.bone_local("lantern") + Vector2(0.0, -PlayerDeath.SMOKE_ABOVE_LANTERN + float(sm.dy))
			_draw_mote(layer, "smoke", at, PlayerDeath.SMOKE_SCALE, Color(PlayerDeath.SMOKE_COLOR, float(sm.alpha)))
	if not death_bones.is_empty():
		var drift := -player.death_knock_dir
		for spawn in death_motes:
			var st := PlayerDeath.mote_state(spawn, t, death_bones.get(spawn.bone, player.death_from), drift)
			if not st.is_empty():
				_draw_mote(layer, "mote" if spawn.kind == "star" else "mote_trail", st.pos, float(st.scale), Color(PlayerDeath.MOTE_COLOR, float(st.alpha)))
	var rt := now - respawned_at
	if rt < 0.0 or rt > PlayerDeath.FLARE_AT + PlayerDeath.FLARE_UP_MS + PlayerDeath.FLARE_DOWN_MS + 50.0:
		return
	var lamp := _checkpoint_lamp_point()
	var target := player.global_position + Vector2(0.0, PlayerDeath.BODY_CENTER_DY)
	for spawn in gather_motes:
		var st := PlayerDeath.gather_state(spawn, rt, lamp, target)
		if not st.is_empty():
			_draw_mote(layer, "mote", st.pos, float(st.scale), Color(PlayerDeath.MOTE_COLOR, float(st.alpha)))
	var flare := PlayerDeath.lamp_flare_k(rt)
	if flare > 0.0 and _checkpoint_has_lamp():
		FxArt.draw_at(layer, "star_spark", "hot_spot", lamp, PlayerDeath.lamp_flare_scale(rt), Color(1.0, 0.85, 0.6, 0.8 * flare), false, -PI / 2.0)


## 一顆星砂／一縷煙：有 B8 的那一件就用，沒有就用 star_spark（星砂）、moth_dust（散的星砂、煙）
func _draw_mote(layer: CanvasItem, kind: String, at: Vector2, scale_k: float, color: Color) -> void:
	var piece := PlayerDeath.mote_piece(kind)
	if piece.has_area():
		# 新圖的一件縮到和現有 star_spark 同樣的顯示寬度
		var want_px := scale_k * float(FxArt.meta("star_spark").get("w", 439))
		FxArt.draw_region(layer, PlayerDeath.MOTES_KEY, piece, at, want_px / maxf(piece.size.x, 1.0), color)
	elif kind == "mote":
		FxArt.draw_at(layer, "star_spark", "hot_spot", at, scale_k, color, false, -PI / 2.0)
	else:
		FxArt.draw_at(layer, "moth_dust", "hot_spot", at, scale_k, color)


## 重生的燈臺：存檔點是燈臺就用燈頭，起點沒有燈臺就用主角頭上
func _checkpoint_has_lamp() -> bool:
	for stand in Night.LAMP_STANDS:
		if absf(float(stand.x) - checkpoint_x) < 1.0:
			return true
	return false


func _checkpoint_lamp_point() -> Vector2:
	if _checkpoint_has_lamp():
		return level.lamp_glow_point(checkpoint_x)
	return player.global_position + Vector2(0.0, -110.0)


## 倒下中、重生無敵中不扣血（純判斷，測試用）
static func player_damage_blocked(dying: bool, at: float, respawned: float) -> bool:
	return dying or PlayerDeath.guarded(at, respawned)


## 自動測試用：沒有人玩的時候，假裝按鍵走完第一夜，讓每條程式路徑都真的跑過一次。
## 只在帶 --smoke-frames 參數時啟用。
func _autopilot(frame: int) -> void:
	for action in ["jump", "attack", "starfire", "dash", "interact"]:
		# 爬石台時跳躍鍵要按住（每格放開會觸發「放開削減」，跳不到一半高）
		if action == "jump" and (climb_stage == 1 or climb_stage == 3):
			continue
		Input.action_release(action)
	if terrain_tour:
		_terrain_tour(frame)
		return
	var x := player.global_position.x
	smoke_stats["max_x"] = maxf(smoke_stats.max_x, x)
	if finished:
		Input.action_release("move_right")
		return
	if bell_waiting:
		# 第七夜結尾：走到暮鐘前敲鐘
		if EveBell.near(player.global_position, G):
			Input.action_release("move_right")
			if frame % 20 == 0 and player.is_on_floor():
				Input.action_press("interact")
		else:
			Input.action_press("move_right")
		return
	if force_death:
		_death_autopilot(frame)
		return
	if npc_check:
		_npc_autopilot(frame)
		return
	if talk_check:
		_talk_autopilot(frame)
		return
	# 對話只認 Enter（Kai 12/18）：自動試玩直接叫對話框「按一下 Enter」（原本每 20 格按 E）
	if dialogue_box.is_open() and frame % 20 == 0:
		dialogue_box.press_confirm()
	if city:
		_city_autopilot(frame)
		return
	Input.action_press("move_right")
	var near_gap := x > 2450.0 and x < 3300.0
	if near_gap:
		Input.action_press("raise_lantern")
	else:
		Input.action_release("raise_lantern")
	_autopilot_climb(x)
	if climb_stage == 0 and (frame % 37 == 0 or (near_gap and player.is_on_floor() and x > 2600.0)):
		Input.action_press("jump")
	if frame % 9 == 0:
		Input.action_press("attack")
	if frame % 120 == 0:
		Input.action_press("starfire")
	if frame % 200 == 0:
		Input.action_press("dash")
	if frame % 20 == 0:
		Input.action_press("interact")
	# 截圖時先送到第一隻稻草傀儡前面，讓它入鏡
	if shot_dir != "" and frame == 100:
		var feature_x := _first_feature_x()
		if feature_x > 0.0:
			player.global_position = Vector2(feature_x - 220.0, G - 4.0)
		elif not Night.THORN_ROWS.is_empty():
			# 沒有地形機關的夜晚（第一夜）改送到第一排荊棘前，拍荊棘和村裡的擺設
			player.global_position = Vector2(_safe_x(float(Night.THORN_ROWS[0].x) - 200.0), G - 4.0)
	if shot_dir != "" and frame == 220 and not Night.ENEMY_SPAWNS.is_empty():
		player.global_position = Vector2(float(Night.ENEMY_SPAWNS[0].x) - 270.0, G - 4.0)
	# 截圖那一輪：第一隻小怪出手（拍完出手第 80 毫秒）後把它打倒，拍死亡中段（#34）；沒等到出手就在 285 格打倒
	if shot_dir != "" and not shot_kill_done and frame >= 240 and frame < smoke_total / 3:
		for doll in enemies:
			if doll.alive() and absf(doll.position.x - player.global_position.x) < 420.0:
				var since_strike: float = now - doll._strike_at
				if (since_strike >= 140.0 and since_strike < 3000.0) or frame >= 285:
					shot_kill_done = true
					doll.brain.shell_intact = false
					_hit_doll(doll, doll.brain.health + 999, "finisher")
				break
	# 走得太慢就往前送，確保頭目戰也跑得到。倒下中不送（倒下要走完 1.5 秒，重生會回到燈臺，
	# 送過去等於白送；第四夜大缺口前常在倒下中，之前在這一格送過去又被重生拉回來，頭目戰沒跑到）
	if not smoke_skip_done and frame >= smoke_total / 3 and not player.dying:
		smoke_skip_done = true
		smoke_skip_at = now
		if x < Night.ARENA_LEFT:
			player.global_position = Vector2(Night.ARENA_LEFT - 200.0, G - 4.0)
			smoke_path.skips.append(int(Night.ARENA_LEFT - 200.0))
	elif smoke_skip_done and not smoke_reskip_done and player.respawned_at > smoke_skip_at and not player.dying \
			and now - player.respawned_at > Tuning.FEEL.respawn_invulnerable_ms and x < Night.ARENA_LEFT - 600.0:
		smoke_reskip_done = true
		var to := smoke_reskip_x(Night.LAMP_STANDS, Night.ARENA_LEFT)
		player.global_position = Vector2(_safe_x(to), G - 4.0)
		smoke_path.skips.append(int(to))
	_autopilot_boss(frame)


## 自動試玩打頭目：站著不動、夜殼在就舉燈；每 30 格照碎夜殼、打 40
func _autopilot_boss(frame: int) -> void:
	if boss.active():
		Input.action_release("move_right")
		if boss.brain.shell_intact:
			Input.action_press("raise_lantern")
		if frame % 30 == 0 and boss.brain.mode != "awakening":
			# 截圖那一輪：夜殼長出來還沒拍到 nightshell 前先不強制照碎，不然夜殼剛好在
			# 自動試玩出手前幾格長出來時，150 毫秒還沒到就被照碎，拍不到（#28，第一夜）
			if hold_shell_for_shot(shot_dir != "", boss.brain.shell_intact, nightshell_shot_done, now - shell_grown_at):
				shell_trace.append("等拍照不照碎 f%d（長出後 %d 毫秒）" % [frame, int(now - shell_grown_at)])
			else:
				for i in 13:
					boss.expose(true, 100.0, now)
			boss.take_hit(40.0, now)
			smoke_stats["boss_hits"] += 1


## 城市自動試玩（第三夜進城）：依序送到城市資料的停靠點（都站在地上），
## 每站至少待 90 格：同一層 500 px 內有活著的影偶就走過去打（有夜殼先舉燈）、每 20 格按互動（點燈、開對話）；
## 對話中、走去站位、倒下時原地等。停靠點走完往右走進頭目區，頭目醒了就交給 _autopilot_boss
func _city_autopilot(frame: int) -> void:
	var p := player.global_position
	smoke_stats["max_x"] = maxf(smoke_stats.max_x, p.x)
	for move in ["move_left", "move_right", "raise_lantern"]:
		Input.action_release(move)
	if finished or player.dying or talk_pending != "" or dialogue_box.is_open():
		return
	if boss.active() or arena_locked:
		_autopilot_boss(frame)
		if frame % 9 == 0:
			Input.action_press("attack")
		return
	var stops: Array = CityNight.cast_for(city_map, Night.index).get("stops", [])
	if city_stop >= stops.size():
		# 停靠點走完：往右走進頭目區（最後一站在頭目區左邊）
		Input.action_press("move_right")
		return
	if not city_stop_arrived:
		var stop: Array = stops[city_stop]
		player.global_position = Vector2(float(stop[0]), float(stop[1]) - 4.0)
		player.velocity = Vector2.ZERO
		city_stop_arrived = true
		city_stop_frame = frame
		return
	var target: StrawDoll = city_target(enemies, p, 500.0)
	if target != null:
		var dx := target.position.x - p.x
		if absf(dx) > 90.0:
			Input.action_press("move_right" if dx > 0.0 else "move_left")
		else:
			player.facing = 1 if dx >= 0.0 else -1
		if target.brain.shell_intact:
			Input.action_press("raise_lantern")
		if frame % 9 == 0:
			Input.action_press("attack")
	if frame % 20 == 0:
		Input.action_press("interact")
	var stayed := frame - city_stop_frame
	if stayed >= 90 and (target == null or stayed >= 900):
		city_stop += 1
		city_stop_arrived = false


## 同一層（上下 150 px 內）、左右 reach 以內最近的活影偶；沒有就 null
static func city_target(dolls: Array, p: Vector2, reach: float) -> StrawDoll:
	var best: StrawDoll = null
	var best_d := reach
	for doll in dolls:
		if not doll.alive() or absf(doll.position.y - p.y) >= CityNight.SAME_FLOOR:
			continue
		var d := absf(doll.position.x - p.x)
		if d <= best_d:
			best_d = d
			best = doll
	return best


## 城市試玩驗收：停靠點全走完、走過 10 間以上、頭目倒下開了頭目門
static func city_trace_ok(trace: Dictionary, stops_done: int, stops_total: int, boss_down: bool) -> bool:
	return stops_done >= stops_total and (trace.rooms as Array).size() >= 10 and boss_down \
		and (trace.opened as Array).has("boss_door")


func _print_city_trace(killed: int) -> void:
	var stops: Array = CityNight.cast_for(city_map, Night.index).get("stops", [])
	var down := bool(city_flags.get("boss_down", false))
	var ok := city_trace_ok(city_trace, city_stop, stops.size(), down)
	print("CITY_TRACE %s stops %d/%d rooms %d [%s] lamps [%s] talks [%s] triggers [%s] opened [%s] hazards %d dolls_down %d/%d boss_down %s" % [
		"ok" if ok else "bad", city_stop, stops.size(), (city_trace.rooms as Array).size(), ",".join(city_trace.rooms),
		",".join(city_trace.lamps), ",".join(city_trace.talks), ",".join(city_trace.triggers), ",".join(city_trace.opened),
		int(city_trace.hazards), killed, enemies.size(), down])


## 第二次送到哪：頭目區左邊 900 以內有燈臺就送到燈臺左邊 40（走過去會點亮、之後倒下重生在這裡），沒有就頭目區前 200
static func smoke_reskip_x(lamps: Array, arena_left: float) -> float:
	var best := -1.0
	for stand in lamps:
		var lx := float(stand.x)
		if lx < arena_left and lx > arena_left - 900.0 and lx > best:
			best = lx
	return best - 40.0 if best > 0.0 else arena_left - 200.0


## 前面 90 px 內有不可破的石台，而且站在地上：按住跳、快到頂放開、再按二段跳，按住到落地。
## 照設計規格懶惰只影響地面走速，不影響跳躍高度；單跳約 142、二段跳再 113，合計約 255，過得了 230 的蓮花石台
func _autopilot_climb(x: float) -> void:
	match climb_stage:
		0:
			var i := block_ahead(Night.BLOCKS, level.broken_blocks, x, 90.0)
			if i >= 0 and player.is_on_floor():
				climb_stage = 1
				climb_block = i
				climb_at = now
				Input.action_press("jump")
		1:
			if not player.is_on_floor() and player.velocity.y > -60.0:
				Input.action_release("jump")
				climb_stage = 2
			elif player.is_on_floor() and now - climb_at > 250.0:
				# 這一下沒跳起來（上一格剛好按著跳）：放開，下一格重來
				Input.action_release("jump")
				climb_stage = 0
		2:
			Input.action_press("jump")
			climb_stage = 3
		3:
			if player.is_on_floor():
				var b: Dictionary = Night.BLOCKS[climb_block]
				if x > float(b.x) and not smoke_path.climbed.has(int(b.x)):
					smoke_path.climbed.append(int(b.x))
				climb_stage = 0
				climb_block = -1


## 前面 reach 以內第一個不可破的石台的索引，沒有回傳 -1（純計算，測試用）
static func block_ahead(blocks: Array, broken: Variant, x: float, reach: float) -> int:
	for i in blocks.size():
		var b: Dictionary = blocks[i]
		var dx := float(b.x) - x
		if dx < 0.0 or dx > reach:
			continue
		# 裂牆照舊靠閃避撞碎（自動試玩每 200 格閃避一次），不爬
		if bool(b.get("breakable", false)):
			continue
		return i
	return -1


## 自動試玩 --force-death（主角死亡重生的檢查跑）：
## 40 格送到起點右邊 500 px 的地面，60 格在地上倒下（截圖 death_600、death_1200、respawn_300）；
## 重生那一刻把一隻小怪擺到主角旁邊 40 px，3 秒無敵要擋得住它的出手和碰撞；
## 重生 3.3 秒後走進競技場叫醒頭目，叫醒 50 格後跳起來、在半空中倒下：要先往下掉再跪、頭目在鏡頭平移完重建且回到沉睡
var death_stage := 0
var death_stage_frame := 0


func _death_autopilot(frame: int) -> void:
	Input.action_release("move_right")
	Input.action_release("raise_lantern")
	# 村民對話：每 6 格按一下確認鍵走完（對話開著時世界和死亡時間表都不走）
	if dialogue_box.is_open():
		if frame % 6 == 0:
			dialogue_box.press_confirm()
		return
	_lock_probe_press()
	match death_stage:
		0:
			if frame >= 40:
				player.global_position = Vector2(_safe_x(Night.HERO_START_X + 500.0), G - 4.0)
				death_stage = 1
		1:
			if frame >= 60 and player.is_on_floor() and not player.dying:
				_force_down()
				if player.dying:
					death_trace.ground_deaths += 1
					death_stage = 2
		2:
			if death_trace.respawns >= 1:
				# 一隻小怪搬到主角旁邊，巡邏範圍也跟著搬（不然牠會走回原本的地方，不出手）
				for doll in enemies:
					if doll.alive():
						var px := player.global_position.x
						doll.home_left = px - 300.0
						doll.home_right = px + 300.0
						doll.position.x = px + 60.0
						break
				death_stage = 3
		3:
			# 無敵結束 300 ms 後：從正面挨一下重擊（18），拍受傷 0 ms（頓幀中）和 140 ms，量衝擊姿勢
			if now - respawned_at > Tuning.FEEL.respawn_invulnerable_ms + 300.0 and player.is_on_floor():
				if _hurt_player(18, player.global_position.x + player.facing * 40.0, true, 1):
					death_trace.hurts += 1
					death_trace.impact_torso = rad_to_deg(player.rig.bone_transform("torso").get_rotation())
				death_stage = 7
				death_stage_frame = frame
		7:
			if frame - death_stage_frame >= 40:
				player.global_position = Vector2(Night.ARENA_GATE_X + 60.0, G - 4.0)
				death_stage = 4
				death_stage_frame = frame
		4:
			if boss.brain.mode != "dormant" and frame - death_stage_frame >= 50 and player.is_on_floor():
				Input.action_press("jump")
				death_stage = 5
		5:
			if not player.is_on_floor() and player.velocity.y < 0.0 and not player.dying:
				_force_down()
				if player.dying:
					death_trace.air_deaths += 1
					death_stage = 6


## 重生鎖輸入的檢查（QA3-05）：第一次重生後，鎖住的 350 ms 裡每格都按星火和 E（能量、冷卻補滿），
## 隔一格按一次，一發都不能放出去；解鎖後朝左（小怪在右邊）按一次，要放得出去（證明這個檢查真的按得到）
var lock_probe_stage := 0   # 0 還沒開始／鎖住中，1 解鎖後等一發，2 做完
var lock_probe_frames := 0


func _lock_probe_press() -> void:
	if death_trace.respawns != 1 or player.dying or lock_probe_stage >= 2:
		return
	var rt := now - player.respawned_at
	player.energy = Tuning.ACTION.max_energy
	next_starfire_at = 0.0
	if PlayerDeath.input_locked(rt):
		# 隔一格按一次（每格放開再按，同一格放開又按下不算「剛按下」）
		lock_probe_frames += 1
		if lock_probe_frames % 2 == 1:
			Input.action_press("starfire")
			Input.action_press("interact")
		return
	if lock_probe_stage == 0:
		lock_probe_stage = 1
		lock_probe_frames = 0
		player.facing = -1
	lock_probe_frames += 1
	if death_trace.unlock_shots > 0 or lock_probe_frames > 30:
		lock_probe_stage = 2
		player.facing = 1
		return
	if lock_probe_frames % 2 == 1:
		Input.action_press("starfire")


func _probe_lock(locked: bool) -> void:
	if locked and not player.dying and (Input.is_action_just_pressed("starfire") or Input.is_action_just_pressed("interact")):
		death_trace.lock_presses += 1


func _force_down() -> void:
	player.health = 1
	_hurt_player(999, player.global_position.x - player.facing * 30.0, true)


## DEATH_TRACE 判定：地上、空中各倒下一次都重生了；半空中倒下有往下掉；死亡中沒有出現受傷閃爍的 0.45；
## 骨架最後淡到 0；無敵期間擋下過小怪、放過擋下的閃光；頭目在平移後重建、回到沉睡；
## 成形後到無敵結束主角不閃（A11，respawn_blink 打開時改成不低於 0.7）；一般受傷不低於 0.6（A10）；被打那一格就是後仰（A7）
static func death_trace_ok(tr: Dictionary) -> bool:
	var guard_floor := PlayerDeath.BLINK_LOW - 0.01 if bool(Tuning.FEEL.respawn_blink) else 0.99
	return int(tr.deaths) >= 2 and int(tr.respawns) >= 2 and int(tr.ground_deaths) >= 1 and int(tr.air_deaths) >= 1 \
		and float(tr.air_drop) > 0.0 and int(tr.half_alpha) == 0 and float(tr.min_alpha) <= 0.05 \
		and int(tr.guard_blocked) > 0 and int(tr.get("deflects", 0)) > 0 and String(tr.rebuilt) == "dormant" \
		and float(tr.get("guard_alpha_min", 0.0)) >= guard_floor and int(tr.get("hurts", 0)) >= 1 \
		and float(tr.get("hurt_alpha_min", 0.0)) >= 0.59 and float(tr.get("impact_torso", 0.0)) <= -15.0 \
		and int(tr.get("lock_presses", 0)) >= 5 and int(tr.get("lock_leaks", 1)) == 0 and int(tr.get("unlock_shots", 0)) >= 1 \
		and float(tr.get("banner_left", 1.0)) <= 0.0


func _process(_delta: float) -> void:
	_step_fade_and_display()
	if shot_dir == "" or smoke_total <= 0:
		return
	var frame := smoke_total - smoke_frames
	if terrain_tour:
		_terrain_tour_shot(frame)
		return
	if npc_check:
		_npc_check_shot(frame)
		return
	if talk_check:
		_talk_check_shot(frame)
		return
	# 夜殼藍光：頭目的夜殼長出來一下子（150 毫秒）後另外存一張 nightshell.png，檢查頭目條的藍光看得到、沒過曝（驗收 P3）
	if _nightshell_in_view():
		shell_trace.append("拍 nightshell f%d（長出後 %d 毫秒）" % [frame, int(now - shell_grown_at)])
		var shell_image := get_viewport().get_texture().get_image()
		if shell_image != null:
			shell_image.save_png("%s/nightshell.png" % shot_dir)
	# 對話框長句換行（#32）：第一次出現換成兩行以上的台詞，那句出現 100 毫秒後（面板畫好了）存一張原尺寸 dialogue.png
	if not dialogue_shot_done and dialogue_box.is_open() and dialogue_box.text_lines() >= 2 and now - dialogue_box.node_at >= 100.0:
		dialogue_shot_done = true
		var dialogue_image := get_viewport().get_texture().get_image()
		if dialogue_image != null:
			dialogue_image.save_png("%s/dialogue.png" % shot_dir)
	var fx_name := _fx_in_view()
	# 頭目倒下、小怪出手和死亡（#33 #34 #35 第二輪）另存原尺寸 fx_<名字>.png，shots_montage.py 印成各自一張
	if fx_name in NAMED_FX_SHOTS:
		var named := get_viewport().get_texture().get_image()
		if named != null:
			named.save_png("%s/fx_%s.png" % [shot_dir, fx_name])
	if frame in SHOT_FRAMES or _doll_in_view() or fx_name != "":
		if shots_taken.has(frame):
			return
		shots_taken[frame] = true
		var image := get_viewport().get_texture().get_image()
		if image != null:
			image.save_png("%s/f_%04d.png" % [shot_dir, frame])


## 截圖用：第一次有稻草傀儡走進鏡頭時多截一張，確認它的圖有載入
var doll_shot_done := false
var dialogue_shot_done := false
## 截圖用：夜殼這次長出來的時間（-1 = 現在沒有夜殼）、拍過了沒
var shell_seen_at := -1.0
var nightshell_shot_done := false


## 自動試玩記下夜殼長出、碎掉的時間，結束時印成 SHELL_TRACE 一行（查 #28 用）
var shell_trace: Array = []
var shell_grown_at := -1.0
var _shell_was := false


func _trace_shell(frame: int, by: String) -> void:
	var intact: bool = boss.brain.shell_intact
	if intact == _shell_was:
		return
	_shell_was = intact
	if intact:
		shell_grown_at = now
		shell_trace.append("長出 f%d（%s，第 %d 階段 hp %d）" % [frame, by, boss.brain.phase, boss.brain.health])
	else:
		shell_trace.append("碎了 f%d（%s，長出後 %d 毫秒）" % [frame, by, int(now - shell_grown_at)])


## 截圖那一輪的自動試玩要不要先別強制照碎夜殼：夜殼在、還沒拍到 nightshell、長出來還不到 1 秒。
## 拍照要等夜殼長出 150 毫秒（_nightshell_in_view）；過了 1 秒還沒拍到（例如被對話擋住）就照常照碎，免得頭目戰拖住
const SHELL_SHOT_HOLD_MS := 1000.0
## 夜殼長出來多久才拍 nightshell（等藍光亮起來）
const NIGHTSHELL_SHOT_DELAY_MS := 150.0


static func hold_shell_for_shot(shot_mode: bool, shell_intact: bool, shot_done: bool, shell_age_ms: float) -> bool:
	return shot_mode and shell_intact and not shot_done and shell_age_ms < SHELL_SHOT_HOLD_MS


func _nightshell_in_view() -> bool:
	if nightshell_shot_done or not boss.active() or not hud.boss_shell or dialogue_box.is_open():
		shell_seen_at = -1.0
		return false
	if shell_seen_at < 0.0:
		shell_seen_at = now
		return false
	if now - shell_seen_at < NIGHTSHELL_SHOT_DELAY_MS:
		return false
	nightshell_shot_done = true
	return true


## 截圖用：草偶出手、倒地到一半，頭目倒下 0.6／1.5／1.8 秒各截一張
var fx_shots := {}
## 這幾張另外存原尺寸（看斜切、壓扁、拖影、面具有沒有裂開）
const NAMED_FX_SHOTS := ["doll_strike", "doll", "boss_600", "boss_1500", "boss_1800", "death_600", "death_1200", "respawn_300",
	"hurt_0", "hurt_140", "respawn_1500", "guard_2700"]
## 受傷 0 ms（頓幀中）那張：被打後畫了兩格再拍，確定拍到的是頓幀停住的那一格
var hurt_shot_wait := 0
## 截圖那一輪已經把第一隻小怪打倒了沒（拍死亡中段用）
var shot_kill_done := false


## 這一格要不要拍特效截圖，回傳名字（"" 不拍）
func _fx_in_view() -> String:
	var cx := camera.position.x
	# 主角死亡：600 ms（跪定）、1200 ms（化成星砂）；重生後 300 ms（星砂聚回來）（sprint3-art-round2 驗收）
	if player.dying:
		var t := player.death_t(now)
		for mark in [[600.0, "death_600"], [1200.0, "death_1200"]]:
			if t >= float(mark[0]) and t < float(mark[0]) + 150.0 and not fx_shots.has(mark[1]):
				fx_shots[mark[1]] = true
				return String(mark[1])
	var rt := now - respawned_at
	for mark in [[300.0, "respawn_300"], [1500.0, "respawn_1500"], [Tuning.FEEL.respawn_invulnerable_ms - 300.0, "guard_2700"]]:
		if rt >= float(mark[0]) and rt < float(mark[0]) + 150.0 and not fx_shots.has(mark[1]):
			fx_shots[mark[1]] = true
			return String(mark[1])
	# 主角受傷（A7–A9）：頓幀停住的那一格、140 ms（踉蹌）
	if not player.dying and now - player.hurt_at < 1000.0:
		var ht := now - player.hurt_at
		if not fx_shots.has("hurt_0") and ht <= 0.01 and hitstop.is_frozen():
			hurt_shot_wait += 1
			if hurt_shot_wait >= 2:
				fx_shots["hurt_0"] = true
				return "hurt_0"
		if not fx_shots.has("hurt_140") and ht >= 140.0 and ht < 200.0:
			fx_shots["hurt_140"] = true
			return "hurt_140"
	# 荊棘伸出、存檔燈臺還沒點亮、草偶出手預備（#35 起是後仰停住的姿勢，沒有地面預警）、頭目招式預備：各拍一張
	if not fx_shots.has("thorns") and Night.thorns_out(now):
		for row in Night.THORN_ROWS:
			if absf(float(row.x) - cx) < 300.0:
				fx_shots["thorns"] = true
				return "thorns"
	if not fx_shots.has("lamp") and not dialogue_box.is_open():
		for stand in Night.LAMP_STANDS:
			if not level.lit_lamps.has(stand.id) and absf(float(stand.x) - player.global_position.x) < 200.0:
				fx_shots["lamp"] = true
				return "lamp"
	if not fx_shots.has("doll_warn"):
		for doll in enemies:
			if doll.alive() and now < doll.telegraph_until and now - doll.telegraph_start > 250.0:
				fx_shots["doll_warn"] = true
				return "doll_warn"
	if boss.telegraph_attack != "" and not fx_shots.has("boss_" + boss.telegraph_attack) and boss._telegraph_progress() > 0.6:
		fx_shots["boss_" + boss.telegraph_attack] = true
		return "boss_" + boss.telegraph_attack
	# 小怪出手第 80 毫秒（撲擊補間剛走完、前傾定住，A6）
	if not fx_shots.has("doll_strike"):
		for doll in enemies:
			if doll.alive() and now - doll._strike_at >= 80.0 and now - doll._strike_at < 200.0 and absf(doll.position.x - cx) < 420.0:
				fx_shots["doll_strike"] = true
				return "doll_strike"
	# 小怪死亡中段：面具碎片飛在空中、稻草剛噴出、身體淡到一半（A4）
	if not fx_shots.has("doll"):
		for doll in enemies:
			if doll.died_at >= 0.0 and now - doll.died_at > 320.0 and doll.visible:
				fx_shots["doll"] = true
				return "doll"
	# 頭目倒下：600（剛砸到地面、灰塵和第一波碎石）、1500（靜止、碎石落地停住）、1780（對話前最後一格，殘骸留著）
	if boss.defeated_at >= 0.0 and not dialogue_box.is_open():
		var since := now - boss.defeated_at
		for mark in [[600.0, "boss_600"], [1500.0, "boss_1500"], [1760.0, "boss_1800"]]:
			if since >= float(mark[0]) and since < EnemyFx.BOSS_FALL_MS and not fx_shots.has(mark[1]):
				fx_shots[mark[1]] = true
				return String(mark[1])
	return ""


func _doll_in_view() -> bool:
	if doll_shot_done:
		return false
	for doll in enemies:
		if doll.alive() and absf(doll.position.x - camera.position.x) < 260.0:
			doll_shot_done = true
			return true
	return false


## 流沙、裂牆、墨鉤（第二夜起）
var sand_hint_shown := false


func _update_traversal(delta_ms: float) -> void:
	var p := player.global_position
	var grounded := player.is_on_floor()
	var zone = Traversal.quicksand_at(Night.QUICKSAND, p.x) if grounded or player.sink > 0.0 else null
	var effect := Traversal.quicksand_effect(zone, Journey.has("sandWalk"))
	player.speed_mult = effect.speed
	player.jump_mult = effect.jump
	if zone == null:
		player.sink = 0.0
	else:
		player.sink += float(effect.sink_per_second) * delta_ms / 1000.0
		if not Journey.has("sandWalk") and not sand_hint_shown and zone.deep:
			sand_hint_shown = true
			hud.show_hint("深流沙　・　會把你吞下去，快跳出來", now)
		if player.sink >= Traversal.QUICKSAND_SINK_LIMIT_PX:
			player.sink = 0.0
			player.global_position = Vector2(_safe_x(Traversal.sink_exit_x(zone, player.last_safe_x)), G - 4.0)
			player.velocity = Vector2.ZERO
			_hurt_player(Tuning.ACTION.fall_damage, NAN, true)
	# 影偶：閃避撞上裂牆就撞碎
	for i in Night.BLOCKS.size():
		var block: Dictionary = Night.BLOCKS[i]
		if not block.breakable or level.broken_blocks.has(i):
			continue
		var face := float(block.x) if player.facing > 0 else float(block.x) + float(block.width)
		var front := p.x + player.facing * 15.0
		if Traversal.puppet_breaks_wall(player.is_dashing(now), Journey.has("puppetThrust"), front, face, player.facing):
			level.break_block(i)
			sfx.play("wallBreak")
			hitstop.request(70.0)
			hud.show_banner("裂牆碎了", now, 1200.0)
		elif absf(front - face) < 30.0 and not Journey.has("puppetThrust"):
			hud.show_hint("有裂縫的牆　・　要有「影偶」的閃避才撞得碎", now)
	# 墨線：空中按 E 把自己甩向墨鉤
	if not player.is_on_floor() and Input.is_action_just_pressed("interact") and not _actions_locked():
		var hook = Traversal.nearest_ink_hook(Night.HOOKS, p.x, p.y - 40.0, Journey.has("inkLine"))
		if hook != null:
			player.velocity = Traversal.ink_line_launch(p + Vector2(0, -40), hook)
			sfx.play("zip")
			player.air_dash_used = false
			player.fling_until = now + 380.0
			level.flash_hook(Night.HOOKS.find(hook))


## 截圖用：這一夜第一個地形機關（墨鉤、水池、石牆、流沙）的位置，沒有就回傳 -1
## 地形巡禮的站：[站名, 主角站的 x, 鏡頭 x]；主角站在安全的地面上，鏡頭對準要看的東西
func _tour_stops() -> Array:
	var stops: Array = []
	var away := Night.ARENA_LEFT - 220.0
	if not Night.QUICKSAND.is_empty():
		var z: Dictionary = Night.QUICKSAND[0]
		stops.append(["quicksand", float(z.from) - 160.0, (float(z.from) + float(z.to)) / 2.0])
	for b in Night.BLOCKS:
		var kind: String = "crack" if b.breakable else "lotus"
		if not stops.any(func(st): return st[0] == kind):
			stops.append([kind, float(b.x) - 240.0, float(b.x) + float(b.width) / 2.0])
	if not Night.POOLS.is_empty():
		var pool: Dictionary = Night.POOLS[0]
		stops.append(["pool", float(pool.from) - 200.0, (float(pool.from) + float(pool.to)) / 2.0])
	if not Night.HOOKS.is_empty():
		var hx := (float(Night.HOOKS[0].x) + float(Night.HOOKS[Night.HOOKS.size() - 1].x)) / 2.0
		stops.append(["hook", float(Night.HOOKS[0].x) - 200.0, hx])
	# 離頭目場最近的那排荊棘（第七夜是棧板下 x 5085 那排），荊棘畫成伸出的樣子（美術總監 sprint3-art-review-qafix 待補 2）
	if not Night.THORN_ROWS.is_empty():
		var row: Dictionary = Night.THORN_ROWS[0]
		for r in Night.THORN_ROWS:
			if float(r.x) > float(row.x):
				row = r
		stops.append(["thorns", float(row.x) - 200.0, float(row.x) + float(row.width) / 2.0])
	stops.append(["arena_rock_early", away, Night.ARENA_LEFT + 160.0])
	stops.append(["arena_rock_late", away, Night.ARENA_LEFT + 160.0])
	# 鎖場時頭目場前那座燈臺點亮後（美術總監待補 1：看燈臺的光和石柱、貓提燈疊起來會不會太亮）；燈臺不在畫面裡就把鏡頭往左挪到看得到
	var lamp := _arena_lamp()
	if not lamp.is_empty():
		stops.append(["arena_lamp_lit", away, minf(Night.ARENA_LEFT + 160.0, float(lamp.x) + 560.0), String(lamp.id)])
	var gate_x := NightLevel.gate_center_x(Night.STONE_GATE_X, Night.WIDTH)
	stops.append(["gate", away, gate_x - 120.0])
	stops.append(["gate_lit", away, gate_x - 120.0])
	return stops


## 頭目場左邊最近的燈臺（沒有就回傳空的）
func _arena_lamp() -> Dictionary:
	var best := {}
	for stand in Night.LAMP_STANDS:
		if float(stand.x) < Night.ARENA_LEFT and (best.is_empty() or float(stand.x) > float(best.x)):
			best = stand
	return best


## 巡禮：每 TOUR_STEP_FRAMES 格換一站。主角不進競技場（不叫醒頭目）；石柱是把競技場的牆畫出來看，落石陰影是直接放三顆
func _terrain_tour(frame: int) -> void:
	if tour_stops.is_empty():
		tour_stops = _tour_stops()
	var i := frame / TOUR_STEP_FRAMES
	if dialogue_box.is_open() and frame % 6 == 0:
		dialogue_box.press_confirm()
	if i >= tour_stops.size():
		return
	var stop: Array = tour_stops[i]
	var stop_name: String = stop[0]
	tour_cam_x = float(stop[2])
	if frame % TOUR_STEP_FRAMES == 1:
		player.global_position = Vector2(_safe_x(float(stop[1])), G - 4.0)
		player.velocity = Vector2.ZERO
		level.lock_arena(stop_name.begins_with("arena"))
		boss.rocks.clear()
		boss.telegraph_attack = ""
		if stop_name == "gate_lit":
			level.gate_lit_at = now - NightLevel.GATE_LIT_FADE_MS - 100.0
		elif stop_name == "gate":
			level.gate_lit_at = -1.0
		level.force_thorns_out = stop_name == "thorns"
		# 燈臺只在 arena_lamp_lit 這一站點亮（拍的時候點亮約 0.5 秒），下一站熄掉，後面石門的截圖和以前一樣
		if tour_lit_lamp != "":
			level.lit_lamps.erase(tour_lit_lamp)
			(level.lamp_lights[tour_lit_lamp] as PointLight2D).enabled = false
			level.queue_redraw()
			tour_lit_lamp = ""
		if stop_name == "arena_lamp_lit":
			tour_lit_lamp = String(stop[3])
			level.light_lamp(tour_lit_lamp)
	if stop_name.begins_with("arena_rock"):
		# 三顆落石的陰影：預備 15%（最小那格）或 85%（最大那格）
		var p := 0.15 if stop_name == "arena_rock_early" else 0.85
		boss.rocks.clear()
		for dx in [90.0, 250.0, 420.0]:
			boss.rocks.append({"x": Night.ARENA_LEFT + dx, "state": "shadow", "y": -60.0, "damage": 0, "done": false})
		boss.telegraph_attack = "rockfall"
		boss.telegraph_start = now - p * 1000.0
		boss.telegraph_until = now + (1.0 - p) * 1000.0
		boss.tick(now, 0.0, player)


func _terrain_tour_shot(frame: int) -> void:
	if tour_cam_x >= 0.0:
		camera.position.x = tour_cam_x
		camera.reset_smoothing()
	var i := frame / TOUR_STEP_FRAMES
	if i >= tour_stops.size() or frame % TOUR_STEP_FRAMES != TOUR_SHOT_AT:
		return
	var image := get_viewport().get_texture().get_image()
	if image != null:
		image.save_png("%s/fx_t_%s.png" % [shot_dir, tour_stops[i][0]])
		image.save_png("%s/f_%04d.png" % [shot_dir, frame])


func _first_feature_x() -> float:
	var xs := []
	for hook in Night.HOOKS:
		xs.append(float(hook.x))
	for pool in Night.POOLS:
		xs.append(float(pool.from))
	for block in Night.BLOCKS:
		xs.append(float(block.x))
	for zone in Night.QUICKSAND:
		xs.append(float(zone.from))
	return xs.min() if not xs.is_empty() else -1.0


## 群組只在對話選完後變（安全的時候）；星辰解鎖後才說出名字
func _sync_passive_group() -> void:
	var g := Personality.group()
	if g == passive.group:
		return
	var had := passive.group != ""
	passive.set_group(g)
	if had and g != "" and Personality.unlocked():
		hud.show_banner("星辰轉向　・　%s" % Personality.GROUPS[g].passive, now, 2600.0)


func _passive_fired(triggered: bool) -> void:
	if not triggered:
		return
	var extra := passive.energy_on_trigger()
	if extra > 0.0:
		player.energy = minf(Tuning.ACTION.max_energy, player.energy + extra)
	hud.show_banner(passive.trigger_text(), now, 1400.0)


func _passive_label(what: String) -> String:
	return ("%s　・　%s" % [passive.trigger_text(), what]) if Personality.unlocked() else "星光%s" % what


# ───────────── NPC（七罪 v1 第 4 節）：站位、被打、逃走 ─────────────

## 劇本裡的人站到關卡上：npcs 表（第三夜起）或舊的「每段對話站一位」（第一夜）。被打跑的人這一夜不出現，死了的人不再出現
func _spawn_cast() -> void:
	DialogueBox.portrait_aliases = Dialogue.portrait_aliases(story)
	NpcState.define_cast(story.get("npcs", {}))
	for spot in Dialogue.cast_spots(story):
		var nid := String(spot.id)
		if String(spot.talk) != "":
			talk_npc[String(spot.talk)] = nid
		# 第一夜沒有 npcs 表：用對話 id 建狀態，一樣打得到（Kai 12/19：所有 NPC 都能被打）
		NpcState.ensure_cast(nid, String(_cast_entry(nid).get("role", "adult")))
		if not NpcState.present(nid, Night.index):
			continue
		var npc := Npc.new()
		npc.setup(nid, float(spot.x), G, String(spot.art), float(spot.h))
		# 沒有自己對話的人（葛三、老秤、小禾）頭上不掛「…」
		npc.talked = String(spot.talk) == ""
		add_child(npc)
		npcs[nid] = npc
	talk_spots = TalkSpot.spots(story, Night.index)


func _cast_entry(nid: String) -> Dictionary:
	var cast: Variant = story.get("npcs", {})
	if cast is Dictionary and cast.get(nid, null) is Dictionary:
		return cast[nid]
	return {}


## NPC 的名字：npcs 表的 name；第一夜用那段對話第一句的說話人
static func npc_name(st: Dictionary, nid: String) -> String:
	var cast: Variant = st.get("npcs", {})
	if cast is Dictionary and cast.get(nid, null) is Dictionary and String(cast[nid].get("name", "")) != "":
		return String(cast[nid].name)
	var talk: Variant = st.get("talks", {}).get(nid, {})
	if talk is Dictionary:
		var first: Variant = talk.get("nodes", {}).get(String(talk.get("start", "")), {})
		if first is Dictionary and String(first.get("speaker", "")) != "":
			return String(first.speaker)
	return "村民"


## 第 stage 下的反應台詞：劇本的 warn_lines，沒有就用規則的通用台詞（帶名字）
static func npc_warn_line(entry: Dictionary, who: String, stage: int) -> String:
	var warn: Array = entry.get("warn_lines", [])
	if stage >= 1 and stage - 1 < warn.size():
		return String(warn[stage - 1])
	var generic: Array = NpcState.rules.get("default_warn_lines", [])
	if stage >= 1 and stage - 1 < generic.size():
		return String(generic[stage - 1]) % who
	return ""


## 最近的敵人（活著的小怪、飛蛾、醒著的頭目）離主角多遠
func _nearest_threat_dist() -> float:
	var px := player.global_position.x
	var best := INF
	for doll in enemies:
		if doll.alive():
			best = minf(best, absf(doll.position.x - px))
	for moth in moths:
		if moth.alive():
			best = minf(best, absf(moth.position.x - px))
	if boss.active():
		best = minf(best, absf(boss.hurt_box().get_center().x - px))
	return best


## 爪擊或星火的攻擊框碰到 NPC。防誤打擋下時直接穿過（回傳 false）；打到可攻擊的人回傳 true
func _strike_npcs(box: Rect2) -> bool:
	if npcs.is_empty():
		return false
	var touched: Array = []
	for nid in npcs:
		var npc: Npc = npcs[nid]
		var r: Dictionary = NpcState.rules.get("hurt_box", {})
		if not npc.dying() and npc.hurt_box(float(r.get("half_w", 22.0)), float(r.get("h_k", 0.9))).intersects(box):
			touched.append(nid)
	if touched.is_empty():
		return false
	var blocked := NpcState.hits_blocked(_nearest_threat_dist(), arena_locked, dialogue_box.is_open(), now - player.respawned_at)
	var struck := false
	var lines: Array = []
	for nid in touched:
		if not NpcState.can_take_hit(nid):
			continue
		if blocked:
			npc_trace.blocked_hits += 1
			continue
		struck = true
		lines.append_array(_npc_hit(nid))
	# 一下掃到好幾個人：台詞一起講（不然後面的蓋掉前面的，例如倒下那句）
	if not lines.is_empty():
		hud.say(lines, now)
	return struck


## 打到一位 NPC：記事件、做動作，回傳要講的台詞
func _npc_hit(nid: String) -> Array:
	var hit := NpcState.register_hit(nid, now)
	if not bool(hit.get("counted", false)):
		return []
	var npc: Npc = npcs[nid]
	var entry := _cast_entry(nid)
	var group := String(entry.get("scene", entry.get("talk", "field")))
	var scene := "n%d_%s_%s" % [Night.index + 1, group, nid]
	var ev := NpcState.hit_event(nid, hit, Night.index, scene, entry)
	ev["witnesses"] = _npc_witnesses(nid)
	var res := EventLog.dispatch(ev, {}, Night.index)
	if not bool(res.get("recorded", false)):
		return []
	var r: Dictionary = NpcState.rules
	var stage := int(hit.stage)
	var who := npc_name(story, nid)
	var lines: Array = []
	if bool(hit.get("kill", false)):
		# 血扣完：往遠離白貓的方向倒下、淡出，之後每一夜都不再出現
		npc.die(now, player.global_position.x, float(r.get("die_ms", 650.0)))
		npc_trace.kills += 1
		lines.append(String(r.get("death_line", "%s倒下了。")) % who)
	else:
		npc.flinch(now, player.global_position.x, float(r.get("flinch_px", 6.0)), float(r.get("flinch_ms", 120.0)))
		var line := npc_warn_line(entry, who, stage)
		if line != "":
			lines.append(line)
		# 旁人的反應（說話的人就是被打的人時不講）
		var by := String(story.get("npc_attack", {}).get("bystander", {}).get(str(stage), ""))
		if by != "" and not by.begins_with(who + "："):
			lines.append(by)
		if stage >= NpcState.harm_stage():
			# 受傷：一跛一跛慢慢走開（追得上，Kai 12/19：連打會死）
			npc.flee(player.global_position.x, float(r.get("hurt_flee_speed", 90.0)), true)
	return lines


## 劇本的位置觸發（藥袋、期限點、回營地補救、借燈扣燈火）。發生了就當作安全點：換罪的等級
func _check_triggers(x: float) -> void:
	var fired := StoryTriggers.check(story, x, Night.index, room_id if city else "")
	if fired.is_empty():
		return
	var lines: Array = []
	for t in fired:
		lines.append_array(t.get("lines", []))
		if city:
			(city_trace.triggers as Array).append(String(t.get("id", "")))
		if t.has("energy"):
			player.energy = clampf(player.energy + float(t.energy), 0.0, Tuning.ACTION.max_energy)
	var changes := Sins.refresh_levels()
	player.health = mini(player.health, Sins.max_health())
	lines += _sin_change_lines(changes)
	if not lines.is_empty():
		hud.say(lines, now)


## 在場、離被打的人 witness_px 以內的其他 NPC
func _npc_witnesses(nid: String) -> Array:
	var out: Array = []
	var x0: float = npcs[nid].global_position.x
	for other in npcs:
		if other != nid and absf(npcs[other].global_position.x - x0) <= float(NpcState.rules.get("witness_px", 600)):
			out.append(other)
	return out


## 每格：抖一下、逃走、倒下；逃出鏡頭很遠、或倒下的動畫播完，就從這一夜拿掉
func _update_npcs(delta_ms: float) -> void:
	var gone: Array = []
	for nid in npcs:
		var npc: Npc = npcs[nid]
		npc.step(now, delta_ms)
		if npc.died(now) or (npc.flee_speed > 0.0 and absf(npc.global_position.x - player.global_position.x) > 1500.0):
			gone.append(nid)
	for nid in gone:
		npcs[nid].queue_free()
		npcs.erase(nid)


# ───────────── 自動試玩 --npc-check（第三夜） ─────────────
## 30 格：敵人還在 600 px 內時打營地的人（要被擋下）；40 格把小怪都打倒；
## 60／70 格（同一下）、140、220、300 格打葛三（反應、反應、受傷跛走、倒下）；320 格往左打小禾（孩子也有反應，Kai 12/19）
const NPC_CHECK_SHOTS := {75: "npc_warn1", 150: "npc_warn2", 250: "npc_hurt", 312: "npc_fall", 350: "npc_after"}


func _npc_autopilot(frame: int) -> void:
	Input.action_release("move_right")
	if frame == 5:
		# 營地對話先當作講過了，免得站上去就開對話
		for tid in story.get("talks", {}):
			Story.set_flag(_talk_flag(tid))
	if not npcs.has("gesan") and frame < 300:
		return
	if frame == 30:
		_npc_check_place("gesan", 1)
		_on_hit_window(1)
	if frame == 40:
		for doll in enemies:
			if doll.alive():
				doll.brain.shell_intact = false
				_hit_doll(doll, doll.brain.health + 999, "light")
		for moth in moths:
			if moth.alive():
				moth.damage(99999, now)
	if frame in [60, 70, 140, 220, 300] and npcs.has("gesan"):
		_npc_check_place("gesan", 1)
		_on_hit_window(1)
	if frame == 330 and npcs.has("xiaohe"):
		_npc_check_place("xiaohe", -1)
		_on_hit_window(1)
		_try_starfire()


func _npc_check_place(nid: String, facing: int) -> void:
	if not npcs.has(nid):
		return
	var x: float = npcs[nid].global_position.x - 60.0 * facing
	player.global_position = Vector2(x, G - 4.0)
	player.velocity = Vector2.ZERO
	player.facing = facing


func _npc_check_shot(frame: int) -> void:
	if not NPC_CHECK_SHOTS.has(frame) or shots_taken.has(frame):
		return
	shots_taken[frame] = true
	var image := get_viewport().get_texture().get_image()
	if image != null:
		image.save_png("%s/fx_%s.png" % [shot_dir, NPC_CHECK_SHOTS[frame]])
		image.save_png("%s/f_%04d.png" % [shot_dir, frame])


func _print_npc_trace() -> void:
	# 只數葛三的（受傷後他往右跛，最後一下可能順便掃到旁邊的老秤）
	var warns := 0
	var harms := 0
	for e in EventLog.night_events:
		if String(e.get("target", "")) == "gesan":
			warns += 1 if String(e.type) == "npc_attack" else 0
			harms += 1 if String(e.type) == "npc_harm" else 0
	var g: Dictionary = NpcState.get_npc("gesan")
	var child_events := 0
	for e in EventLog.night_events:
		if String(e.get("target", "")) == "xiaohe":
			child_events += 1
	var wrath := Sins.night_gain("wrath", Night.index)
	var kills := EventLog.count_tonight("npc_kill")
	# 葛三：反應 2 次、受傷 1 次、第 4 下倒下（動畫播完從關卡拿掉）；小禾：孩子也有反應（1 次）
	var ok: bool = warns == 2 and harms == 1 and kills == 1 and npc_trace.kills == 1 and npc_trace.blocked_hits >= 1 \
		and child_events == 1 and String(g.get("state", "")) == "dead" and not bool(g.get("alive", true)) \
		and not npcs.has("gesan") and not NpcState.present("gesan", Night.index + 1) and wrath > 0
	print("NPC_TRACE ", "ok" if ok else "bad", " warns=%d harms=%d kills=%d blocked=%d child_events=%d gesan=%s/%s wrath_tonight=%d" % [
		warns, harms, kills, npc_trace.blocked_hits, child_events, String(g.get("state", "?")), String(g.get("condition", "?")), wrath])


# ───────────── 自動試玩 --talk-check（對話站位，Kai 12/18） ─────────────
## 依站位由左到右：把白貓放在站位右邊 40、離地 220 的半空中，第 6 格按 E；要等落地、自己走回站位、
## 面向 NPC 才打開。打開時記下：在不在地上、離站位多遠、面朝哪邊、白貓圖邊離 NPC 圖邊多遠。小怪先全部打倒（不干擾）
var talk_queue: Array = []
var talk_stage := 0
var talk_stage_frame := 0
var talk_cur := ""
var talk_open_frame := -1
var talk_pressed_in_air := {}
var talk_shot_done := {}


func _talk_autopilot(frame: int) -> void:
	Input.action_release("move_right")
	if talk_stage == 0:
		for doll in enemies:
			if doll.alive():
				doll.brain.shell_intact = false
				_hit_doll(doll, doll.brain.health + 999, "finisher")
		var ids: Array = talk_spots.keys()
		ids.sort_custom(func(a, b): return float(talk_spots[a].x) < float(talk_spots[b].x))
		talk_queue = ids
		talk_stage = 1
		talk_stage_frame = frame
		return
	if dialogue_box.is_open():
		if talk_open_frame < 0:
			talk_open_frame = frame
		# 開著的前 30 格不按（截圖要等面板畫好）
		if frame - talk_open_frame > 30 and frame % 6 == 0:
			dialogue_box.press_confirm()
		return
	talk_open_frame = -1
	match talk_stage:
		1:
			if frame - talk_stage_frame < 20:
				return
			if talk_queue.is_empty():
				talk_stage = 9
				return
			talk_cur = String(talk_queue.pop_front())
			var spot: Dictionary = talk_spots[talk_cur]
			player.global_position = Vector2(float(spot.x) + 40.0, G - 220.0)
			player.velocity = Vector2.ZERO
			talk_stage = 2
			talk_stage_frame = frame
		2:
			if frame - talk_stage_frame == 6:
				talk_pressed_in_air[talk_cur] = not player.is_on_floor()
				Input.action_press("interact")
			elif frame - talk_stage_frame > 360:
				talk_trace.append("%s 沒有開始" % talk_cur)
				talk_stage = 1
				talk_stage_frame = frame
			elif Story.has(_talk_flag(talk_cur)):
				talk_stage = 1
				talk_stage_frame = frame


## 對話真的打開的那一刻（_update_talk_pending 叫）：記下白貓站在哪裡
func _record_talk(id: String, spot: Dictionary) -> void:
	var p := player.global_position
	var half := float(Tuning.TALK.cat_half_w)
	var gap := -1.0
	if not spot.is_empty():
		var l := float(spot.npc_x) - float(spot.half_w)
		var r := float(spot.npc_x) + float(spot.half_w)
		gap = maxf(l - (p.x + half), (p.x - half) - r)
	talk_trace.append({"id": id, "floor": player.is_on_floor(), "dx": absf(p.x - float(spot.get("x", p.x))),
		"face": player.facing, "want_face": int(spot.get("face", player.facing)), "gap": gap,
		"air_press": bool(talk_pressed_in_air.get(id, false)), "strict": bool(spot.get("strict", true))})


## TALK_TRACE ok：每段有人的對話都開過，開的時候白貓在地上、就在站位、面向 NPC、離 NPC 圖邊 ≥ npc_gap
func _print_talk_trace() -> void:
	print("TALK_TRACE ", "ok" if talk_trace_ok(talk_trace, talk_spots.size(), float(Tuning.TALK.npc_gap)) else "bad", " ", talk_trace)


static func talk_trace_ok(trace: Array, expected: int, need_gap: float) -> bool:
	var opened := 0
	for t in trace:
		if not t is Dictionary:
			return false
		opened += 1
		if not t.floor or float(t.dx) > 0.5 or int(t.face) != int(t.want_face) or float(t.gap) < need_gap - 0.5:
			return false
	return opened == expected and expected > 0


func _talk_check_shot(frame: int) -> void:
	if dialogue_box.is_open() and talk_open_frame >= 0 and frame - talk_open_frame == 20 and not talk_shot_done.has(talk_cur):
		talk_shot_done[talk_cur] = true
		var image := get_viewport().get_texture().get_image()
		if image != null:
			image.save_png("%s/fx_talk_%s.png" % [shot_dir, talk_cur])
			image.save_png("%s/f_%04d.png" % [shot_dir, frame])


## ---- 頭目門（Kai 12/19） ----

## 這一夜結尾已經走完（Story 旗標 night_NN_done）
static func night_cleared_flag(index: int) -> bool:
	return bool(Story.flag(BossOutro.done_flag(index)))


## 門的 x：直線版是頭目身後那扇門的門縫（畫面右緣切不到的位置）；城裡是頭目門
static func door_x() -> float:
	if CityNight.active:
		return Night.STONE_GATE_X
	return NightLevel.gate_center_x(Night.STONE_GATE_X, Night.WIDTH)


## 純邏輯：門開了沒（本夜打完；最後一夜沒有下一夜）
static func door_open(index: int, count: int, finished_now: bool, cleared_before: bool) -> bool:
	return index < count - 1 and (finished_now or cleared_before)


## 純邏輯：站在門前（左右 DOOR_REACH 內）
static func at_door(x: float, gate_x: float) -> bool:
	return absf(x - gate_x) <= DOOR_REACH


## 純邏輯：走到一夜最左邊（起點左邊 BACK_EDGE 以內）、還按著左：回上一夜（第一夜沒有上一夜）
static func wants_back(index: int, x: float, start_x: float, pressing_left: bool) -> bool:
	return index > 0 and pressing_left and x <= start_x - BACK_EDGE


static func door_hint_text(next_index: int, touch: bool) -> String:
	var n: Dictionary = Night.all[next_index]
	return ("互動　・　進門　%s「%s」" if touch else "E 進門　→　%s「%s」") % [n.ordinal, n.area]


static func back_hint_text(prev_index: int) -> String:
	var n: Dictionary = Night.all[prev_index]
	return "←　回到%s「%s」" % [n.ordinal, n.area]


func _check_doors(p: Vector2, locked: bool) -> void:
	if travel_started or arena_locked or player.dying:
		return
	var cleared := door_open(Night.index, Night.count(), finished, night_cleared_flag(Night.index))
	if cleared:
		var in_g14 := city and room_id == "G14"
		if at_door(p.x, door_x()) and absf(p.y - G) < 40.0:
			door_hint_at = now
			hud.show_hint(door_hint_text(Night.index + 1, _touch_enabled()), now, 300.0)
			if player.is_on_floor() and not locked and Input.is_action_just_pressed("interact"):
				_travel(1)
				return
		elif in_g14:
			# 城裡的頭目門是真的門洞：走過去就到下一夜
			_travel(1)
			return
	if Night.index > 0 and p.x <= Night.HERO_START_X - BACK_EDGE + BACK_HINT_REACH and absf(p.y - G) < 40.0 \
			and (not city or room_id == String(city_map.start.room)):
		hud.show_hint(back_hint_text(Night.index - 1), now, 300.0)
		if wants_back(Night.index, p.x, Night.HERO_START_X, Input.is_action_pressed("move_left")):
			_travel(-1)


## 換夜：往右進門到下一夜的起點；往左回上一夜的門前。自動試玩不換（換場景會重開試玩計數）
func _travel(dir: int) -> void:
	if smoke_frames >= 0 and not door_check:
		return
	if door_check:
		door_trace.went.append("%d→%d" % [Night.index + 1, Night.index + 1 + dir])
		door_trace.stage = int(door_trace.stage) + 1
	travel_started = true
	sfx.play("lamp")
	arrive_from_next = dir < 0
	MenuFlow.from_title = true
	Night.load_night(Night.index + dir)
	get_tree().reload_current_scene()


## 打完的夜晚頭目不主動打：白貓先打到牠（爪擊或星火）才醒來開戰（Kai 12/19）
func _provoke_boss(box: Rect2) -> void:
	if not boss_peaceful or boss.brain.mode != "dormant" or not boss.hurt_box().intersects(box):
		return
	boss_peaceful = false
	rematch = true
	arena_locked = true
	level.lock_arena(true)
	boss.awaken(now)
	hud.show_banner("%s醒了過來" % String(Night.def.boss.def.name), now, 1800.0)


## --door-check 每一格；回傳 true 表示已經印完結果要結束
## 完美格擋檢查：找最近一隻活著的稻草人，站到牠旁邊、按格擋，馬上被牠打 → 檢查不扣血、牠僵直；
## 接著按住格擋過了完美時機再被打 → 只扣一半；最後揮第一刀看追擊加重
## --bellheart-check：把主角放到這一夜鈴心旁的平台上（截圖），再走過去撿，印 BELLHEART_TRACE
func _bellheart_check_step(frame: int) -> void:
	var wait := BellHeart.waiting(Night.index)
	if frame == 60:
		BellHeart.reset()
		wait = BellHeart.waiting(Night.index)
		if wait.is_empty():
			print("BELLHEART_TRACE none night %d" % (Night.index + 1))
			return
		var h: Dictionary = wait[0]
		bellheart_trace = {"id": String(h.id), "hp_before": 0, "count_before": BellHeart.count()}
		player.global_position = Vector2(float(h.x) - 160.0, float(h.y) - 4.0)
		player.velocity = Vector2.ZERO
		player.health = 50
	elif frame == 90 and not bellheart_trace.is_empty():
		_pause_shot("bellheart")
		bellheart_trace.hp_before = player.health
		var h: Dictionary = BellHeart.waiting(Night.index)[0] if not BellHeart.waiting(Night.index).is_empty() else {}
		if not h.is_empty():
			player.global_position = Vector2(float(h.x), float(h.y) - 4.0)
			player.velocity = Vector2.ZERO
	elif frame == 110 and not bellheart_trace.is_empty():
		var ok := BellHeart.count() == int(bellheart_trace.count_before) + 1 and player.health == mini(Sins.max_health(), int(bellheart_trace.hp_before) + BellHeart.heal()) \
			and BellHeart.waiting(Night.index).filter(func(x): return String(x.id) == String(bellheart_trace.id)).is_empty()
		print("BELLHEART_TRACE %s id %s count %d hp %d->%d" % ["ok" if ok else "bad", bellheart_trace.id, BellHeart.count(), bellheart_trace.hp_before, player.health])
		_pause_shot("bellheart_got")


## --bell-check（第七夜）：當作頭目已打倒、結尾走完，把白貓放到暮鐘左邊，自動走過去敲，印 BELL_TRACE
func _bell_check_step(frame: int) -> void:
	if frame == 30:
		if not EveBell.here(Night.index):
			print("BELL_TRACE none night %d" % (Night.index + 1))
			return
		arena_locked = false
		player.global_position = Vector2(EveBell.x() - 420.0, G - 4.0)
		player.velocity = Vector2.ZERO
		_finish_night()
		print("BELL_TRACE waiting %s finished %s" % [bell_waiting, finished])
		_pause_shot("bell_start")
	elif frame > 30 and not bell_rung:
		_autopilot(frame)
	elif bell_rung and frame % 60 == 0:
		var ok := finished and String(hud.center_text()).contains("暮鐘已響") and String(hud.center_text()).contains("鈴心")
		print("BELL_TRACE %s rung %s text %s" % ["ok" if ok else "bad", bell_rung, String(hud.center_text()).replace("\n", " / ")])
		_pause_shot("bell_end")
		bell_check = false


func _parry_check() -> void:
	var doll: StrawDoll = null
	for d in enemies:
		if d.alive() and (doll == null or absf(d.position.x - player.global_position.x) < absf(doll.position.x - player.global_position.x)):
			doll = d
	if doll == null:
		return
	parry_checked = true
	player.global_position = Vector2(doll.position.x - 60.0, player.global_position.y)
	player.invulnerable_until = 0.0
	player.respawned_at = -100000.0
	player.dash_until = 0.0
	player.guard_ready_at = 0.0
	player.hurt_until = 0.0
	var hp := player.health
	var guarded := player.try_guard(now)
	var took := _hurt_player(10, doll.position.x, false, 1)
	var staggered := doll.brain.mode == "stagger"
	var counter_on := now < player.counter_until
	var base := Combo.damage_for(0)
	var counter_dmg := Parry.counter_damage(base, player.counter_until, now)
	# 過了完美時機：只算普通格擋（這裡直接用 outcome 判斷，不用真的按住鍵）
	var late := Parry.outcome(now - Parry.WINDOW_MS - 50.0, true, now)
	# 月華：這次格擋加了一格；補到三格放月華斬，月華歸零、範圍內的稻草人挨打
	var lunar_after_parry := player.lunar
	player.lunar = Parry.LUNAR_MAX
	var hp_before_burst := doll.brain.health
	var burst_ok := _try_burst() and player.lunar == 0 and (doll.brain.health < hp_before_burst or not doll.alive())
	var empty_refused := not _try_burst()
	var ok := guarded and not took and player.health == hp and staggered and counter_on and counter_dmg > base and late == "block" and parry_count == 1 \
		and lunar_after_parry == 1 and burst_ok and empty_refused
	print("PARRY_TRACE %s guarded %s took %s hp %d→%d doll %s counter %s dmg %d→%d late %s lunar %d burst %s empty_refused %s" % [
		"ok" if ok else "bad", guarded, took, hp, player.health, doll.brain.mode, counter_on, base, counter_dmg, late,
		lunar_after_parry, burst_ok, empty_refused])


func _door_check_step(frame: int) -> bool:
	var tr := door_trace
	if int(tr.stage) == 0:
		# 第 N 夜：當作打完了，站到門前按 E
		if frame == 5:
			# 頭目已倒（不跑崩落演出）、結尾走完
			boss.mark_gone()
			finished = true
			Story.set_flag(BossOutro.done_flag(Night.index))
			player.global_position = Vector2(door_x(), G - 4.0)
		elif frame == 29:
			_door_shot("door_hint")
		elif frame == 30:
			Input.action_press("interact")
		elif frame == 31:
			Input.action_release("interact")
	elif int(tr.stage) == 1:
		# 下一夜：走到最左邊按住左
		if dialogue_box.is_open():
			dialogue_box.press_confirm()
		elif frame >= 5:
			if frame == 5 or player.global_position.x > player.x_min + 40.0:
				player.global_position = Vector2(player.x_min + 1.0, G - 4.0)
			Input.action_press("move_left")
		if frame == 600:
			print("DOOR_TRACE bad stuck in stage 1 ", tr, " x ", player.global_position, " room ", room_id)
			get_tree().quit(1)
			return true
	elif int(tr.stage) == 2:
		Input.action_release("move_left")
		if frame == 5:
			tr.back_x = player.global_position.x
			tr.peaceful = boss_peaceful and boss.brain.mode == "dormant"
			# 走進頭目區也不開戰
			player.global_position = Vector2(Night.BOSS_X - 120.0, G - 4.0)
		elif frame == 39:
			_door_shot("door_back_peaceful")
		elif frame == 40:
			tr.peaceful = bool(tr.peaceful) and not arena_locked and boss.brain.mode == "dormant"
			_provoke_boss(boss.hurt_box())
			tr.woke = rematch and arena_locked and boss.brain.mode != "dormant"
		elif frame == 60:
			var ok := Array(tr.went) == ["%d→%d" % [Night.index + 1, Night.index + 2], "%d→%d" % [Night.index + 2, Night.index + 1]] and absf(float(tr.back_x) - (door_x() - DOOR_REACH - 10.0)) < 30.0 \
				and bool(tr.peaceful) and bool(tr.woke)
			print("DOOR_TRACE ", "ok" if ok else "bad", " ", tr)
			print("SMOKE_OK door-check night ", Night.index + 1)
			get_tree().quit(0)
			return true
	return false


func _door_shot(shot_name: String) -> void:
	if shot_dir == "" or DisplayServer.get_name() == "headless":
		return
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [shot_dir, shot_name], 0.85)
