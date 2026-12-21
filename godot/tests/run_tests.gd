extends SceneTree
## 純邏輯測試。執行：godot --headless --path godot -s res://tests/run_tests.gd

var failures := 0
var passes := 0
var current := ""


func _init() -> void:
	_run("試玩：資料驗證、原版隔離、角色情境", _test_profile)
	_run("試玩：燈靈切換、冷卻、打斷與次數", _test_spirit_kit)
	_run("試玩：頭目生命改為奇數時仍能破殼", _test_boss_rounding)
	_run("連擊：連按三下打出三段", _test_combo_chain)
	_run("連擊：太晚按從第一段重來", _test_combo_late)
	_run("連擊傷害 10/10/16", _test_combo_damage)
	_run("敵人：預備時間不短於 350 毫秒", _test_enemy_telegraph)
	_run("敵人：出手後進入收招", _test_enemy_strike)
	_run("敵人：夜殼擋傷害，照 1.2 秒碎殼並兩倍傷害", _test_enemy_shell)
	_run("敵人：預備中被輕攻擊不會打斷", _test_enemy_windup_not_interrupted)
	_run("提燈蛾：舉燈時撲向燈", _test_moth)
	_run("頭目：第一階段傷害停在 60%", _test_boss_phase_clamp)
	_run("頭目：第二階段長夜殼，照碎後僵直", _test_boss_shell)
	_run("頭目：招式依序並有預警", _test_boss_pattern)
	_run("頭目：第三階段大招後跪下", _test_boss_kneel)
	_run("頭目：打倒", _test_boss_defeat)
	_run("頭目：半血狂怒（月下鳴鐘 12/20）：預警變短但不低於最短預警、近身招連斬兩刀、被格擋就不補刀", _test_boss_enrage)
	_run("跳躍：土狼時間、緩衝、放開削減", _test_jump_helpers)
	_run("燈火半徑", _test_lantern_radius)
	_run("荊棘與沙文平台", _test_level_rules)
	_run("關卡：小坑跳得過、斷路跳不過", _test_level_gaps)
	_run("骨架：十個動作都在，部件都切得到", _test_rig_data)
	_run("骨架：取樣與正向運算", _test_rig_solve)
	_run("素材都載得到", _test_assets)
	_run("打擊停頓：時鐘暫停、重疊取長、有上限", _test_hit_stop)
	_run("骨架：原生骨架動畫和舊計算一致", _test_rig_native_bake)
	_run("七夜資料：都讀得到，第一夜和原本一樣", _test_nights_data)
	_run("頭目：衝撞判定與彈幕落點", _test_charge_volley)
	_run("探索能力：流沙、裂牆、墨鉤、二段跳、空中閃避", _test_traversal)
	_run("旅程：從第幾夜開始就有前面幾夜的能力", _test_journey)
	_run("背景零件散放：固定種子、不出界、不連續重複", _test_prop_scatter)
	_run("敵人走路和頭目施法有動作", _test_poses)
	_run("故事旗標：設定、讀寫、壞資料", _test_story_flags)
	_run("星辰人格：累積、穩定門檻、群組", _test_personality)
	_run("存檔：存了再讀回來一樣", _test_save_game)
	_run("第一夜劇情：節點都接得上、選擇寫旗標", _test_night1_story)
	_run("星辰被動：集氣、發動、四個群組的效果", _test_star_passive)
	_run("第一夜村莊、村民、頭像圖都在", _test_night1_art)
	_run("敵人受擊、倒地、頭目崩落動作", _test_enemy_fx)
	_run("掉坑後回到站得住的地面", _test_safe_ground)
	_run("燈光疊加不會爆白", _test_lighting)
	_run("七夜物件不重疊、燈臺和起點附近沒有危險", _test_seven_nights_layout)
	_run("特效圖：都載得到、不放大、有 mipmap", _test_fx_art)
	_run("荊棘、石門、石柱的擺法", _test_level_art)
	_run("頭目受擊往後仰（#13）、衝撞預警張數", _test_boss_hurt_back)
	_run("星火燈光納入減光、偏琥珀（#9）", _test_starfire_light)
	_run("掉坑回到起跳那一側（#1）", _test_pit_same_side)
	_run("重生點避開荊棘、流沙沉沒走安全點（#2）", _test_respawn_avoids_hazards)
	_run("頭目崩落：先存勝利、鎖鏡頭、不受傷（#14）", _test_boss_outro)
	_run("存勝利：七夜逐一存檔後讀回，本夜能力在存檔裡（QA 回歸 1）", _test_victory_saves_ability)
	_run("打倒頭目後讀檔接結尾對話，選完才寫旗標和人格（QA 回歸 5）", _test_outro_resume)
	_run("舊存檔相容：讀到第 N 夜補上前面幾夜的能力", _test_old_save_compat)
	_run("霧中平台右段掉坑回左段、換回 last_safe_x 會失敗（QA 回歸 2、#1）", _test_pit_uses_ground_x)
	_run("深流沙過了中線的落點回到走進來那一側（QA 回歸 3）", _test_quicksand_entry_side)
	_run("七夜頭目待機受擊框離石門圖案至少 40 px（QA 回歸 4）", _test_boss_clear_of_gate)
	_run("對話框美術：五段式不變形、不蓋 HUD、字幕不壓主角（#18）", _test_dialogue_layout)
	_run("美術總監：石門偏冷壓暗、暖白受擊閃、崩落貼地、霧波偏冷", _test_art_director_fixes)
	_run("地形機關：裂牆碎石、墨鉤光暈、石塊取不透明的段", _test_terrain_art)
	_run("頭目戰提示、橫幅、字幕都在技能欄上方那一行，鏡頭 y 固定，不壓頭目和主角（QA 複驗 P2）", _test_boss_fight_text_row)
	_run("對話框依主角位置放上方或下方，不蓋主角；角落小字在對話框另一邊（QA 複驗 P2、P3）", _test_dialogue_placement)
	_run("第七夜通關：最終畫面那一刻就清空、從第一夜重來，和按 Space 一樣（QA 複驗 P2）", _test_final_night_reset)
	_run("受擊閃光降到 0.35、第七夜字幕淡深色底用面板圖（QA 複驗 P3）", _test_flash_and_subtitle_backing)
	_run("稻草人血條用 bar_short 圖，不用 draw_rect（QA 複驗 P2）", _test_doll_health_bar)
	_run("HUD 不用程式幾何：條的底和填色取框圖橫桿、刻度是細縫、冷卻是調暗＋從下往上恢復（#19）", _test_hud_art_only)
	_run("HUD 每一夜顯示的能力數量等於擁有的能力數量，影偶、星潛用暫代圓章（驗收 P2）", _test_hud_abilities_each_night)
	_run("截圖那一輪夜殼拍到前不被自動試玩照碎（#28 第一夜沒有 nightshell）", _test_nightshell_shot_hold)
	_run("對話選項：只有確認鍵才選定，↑↓ 到底停住不前進，選項剛出現 0.25 秒內確認無效（#31）", _test_dialogue_choice_input)
	_run("對話台詞以字換行，劇本每句台詞和選項都不超出面板（#32）", _test_dialogue_wrap)
	_run("小怪攻擊三段節奏（預備停住閃白→出手→收招），不畫地面預警；頭目大招預警保留（#35）", _test_enemy_attack_rhythm)
	_run("頭目倒下：停住→晃→換跪地抬起 ease-in 砸地→彈一下→靜止；不轉不壓、最暗 0.72、落地頓幀震鏡頭（#33 A1、A3）", _test_boss_fall_timeline)
	_run("頭目碎石：rock_chips 切單顆、兩波、落地彈一次就停不橫滑、躺一下淡出（#33 A2）", _test_boss_debris)
	_run("小怪死亡：後仰定格淡出、面具碎片和稻草各自飛落地；其他夜有自己圖的敵人不噴稻草（#34 A4、A5）", _test_doll_death_pieces)
	_run("小怪攻擊借走路格、出手 70 毫秒補間不瞬移、收招動到 650、變形不疊加且在 ±6%（#35 A6、A7）", _test_attack_frames_and_squash)
	_run("B 類新圖接口：倒下四格、草偶攻擊／死亡分格圖、面具碎片、刀光（圖到了自動換）", _test_new_art_hooks)
	_run("主角死亡：down 動作跪地貼地、燈熄、星砂淡出、鏡頭平移、閃爍只有 1.0／0.7（sprint3 美術 A1–A6）", _test_player_death_timeline)
	_run("復活無敵 3 秒：敵人、頭目、陷阱都傷不到，前 350 毫秒鎖輸入，3 秒後恢復（遊戲總監）", _test_respawn_guard)
	_run("死亡新圖接口：B7 倒地分格圖、B8 星砂和燈熄圖（圖到了自動換）", _test_death_art_hooks)
	_run("主角受傷：第一格就後仰、擊退減速 60 px、淡玫瑰閃色、無敵不閃到半透明（美術 A7–A10）", _test_player_hurt)
	_run("復活無敵光環：主角不閃、腰間星砂光環呼吸、最後 600 ms 變快變淡、結束散開、擋下閃光（美術 A11）", _test_respawn_ward)
	_run("白貓骨架：頭和兜帽畫在披肩前、頭不朝天、燈籠不倒立、站姿兩腳分開、後手臂垂下、靴底貼地、後側顏色（美術 sprint3-art-cat A1–A10）", _test_cat_rig_art)
	_run("白貓提燈放大：燈高約頭高 0.7 倍、所有動作不蓋臉不拖地、光心在燈芯（美術 sprint3-art-lantern-menu 1.3、1.4）", _test_lantern_size)
	_run("設定：存在 user://、讀回來一樣、壞檔和超出範圍用預設、震動閃爍字幕係數（menus.md 3）", _test_settings_store)
	_run("音效：25 組即時合成（12/21 加暮鐘）、16 位元單聲道、輸出非空且決定性一致，音訊匯流排可用", _test_sfx)
	_run("觸控：76 px 命中區在畫面內、照安全區整組內縮、不蓋 HUD／對話面板、動作與字型齊全", _test_touch_controls)
	_run("觸控確認：一次觸控只推進一句，不綁 ui_accept", _test_touch_confirm_once)
	_run("音量試聽：聲音分頁已開放、音效滑桿 160 ms 內只響一次", _test_volume_preview)
	_run("素材政策：原稿 PNG 留在 art/source、遊戲只用 WebP、匯入預設不開有損、WebP 工具不刪不搬原稿", _test_webp_policy)
	_run("主選單：選項、預設選中、存檔摘要、確認框文字、游標與按住連續移動（menus.md 1）", _test_menu_flow)
	_run("暫停：一般遊玩、對話中、頭目戰中、倒下中都能叫出；自動試玩、轉場、已暫停時不行（menus.md 2.1）", _test_pause_rules)
	_run("選單滑鼠／觸控：滑過亮起、點了執行、和鍵盤一樣（Kai 12/18）", _test_menu_mouse)
	_run("對話站位：七夜每段有人的對話都有站位，不壓到 NPC 和道具，「…」不碰物件（Kai 12/18）", _test_talk_spots)
	_run("地面岩體鋪到畫面底、坑邊參差（Kai 12/18）", _test_ground_fill)
	_run("自動試玩：爬不可破的石台、倒下後再送一次（第六夜三罪沒走完，Kai 12/18）", _test_smoke_climb)
	_run("回到主選單再繼續：沒存到的旗標不帶回去，從存檔的燈臺接著走；新的旅程清掉存檔（menus.md 2.4、1.4）", _test_menu_resume_point)
	_run("HUD 設定按鈕：七夜、六個能力都拿到時不和生命燈火框、星護符、能力徽章、技能欄、頭目條、角落小字、對話框重疊（menus.md 4）", _test_gear_layout)
	_run("選單入口與按鍵：主場景是標題、pause 動作、操作說明表寫的鍵都真的綁上（menus.md 2.1、3.4）", _test_menu_entry_keys)
	_run("選單字型：選單、設定、確認框、製作名單用到的字都在字型裡", _test_menu_font)
	_run("選單暫代底（QA3-07、QA3-08）：M3／M4 沒到時暫停各頁鋪不透明的暗夜景、確認框不透出後面的字", _test_menu_backing)
	_run("選單合併前修正（美術總監 A–D）：暫代牌都不透明、分頁置中、確認框按鈕離框、高亮條不拉長", _test_menu_premerge)
	_run("七罪 v1 事件記錄：同一個 key 只分派一次、沒有其他選項不加分、壞 key 不收（E1）", _test_event_log)
	_run("七罪 v1 公式：第三夜切片表裡每個數字（11、9、18、20、18、24、18、23、5、12、14）、單夜上限 50（E4）", _test_sins_numbers)
	_run("七罪 v1 等級與效果：安全點才換級、規則檔寫錯也有下限、平靜一夜、補救（E4、E5）", _test_sins_effects)
	_run("七罪 v1 第一夜：12 個選項都有事件 key、各記一筆、答應阿絨又什麼都不改變補懶惰 14（E3）", _test_night1_events)
	_run("存檔第 2 版：第 1 版讀得進來（繼續旅程還在、旗標人格不變、懶惰 14、事件 key 對得上、備份、再存是第 2 版）；較新的版本不讀不改（E2）", _test_save_v2_migration)
	_run("NPC 名單：第三夜 npcs 表檢查、attack 選項指向名單裡的人、沒寫警告台詞的人用帶名字的通用台詞", _test_npc_cast)
	_run("打 NPC（Kai 12/19）：所有人都打得到、連按＝1 下、前兩下只有反應、第 3 下受傷、第 4 下死亡、死了每夜都不出現、讀檔不復活、附近有敵人時打不到", _test_npc_hits)
	_run("七罪 v1 第三夜劇本：照最壞的玩家走一遍，罪的數字和規格 6.3 一樣（憤怒 50、傲慢 35、懶惰 51）；藥袋、期限點、遲來兌現、補救（E10）", _test_night3_story)
	_run("七罪 v1 懲罰不卡關：三罪 3 級時七夜每個缺口跳得過、荊棘收回時走得過、空中速度和閃避不變（E5）", _test_sins_traversal)
	_run("房間資料：灰盒 5 間（豎井、往下的路）資料檢查全過、從入口走得到每一間也走得回來、自動路線每一跳跳得上去", _test_rooms_graybox)
	_run("房間相容層：七夜包成一列房間，接得剛好、每間不比畫面窄、鏡頭範圍和以前一樣（0..寬 × 0..720）", _test_rooms_compat)
	_run("房間鏡頭：夾在房間裡、垂直跟隨、看上看下、滑動換房、淡出淡入只變暗、房間暗度不比七夜亮", _test_room_camera)
	_run("探索記錄、存檔第 3 版：進房記一次、存讀一樣；第 2 版、第 1 版舊檔轉得過來、繼續旅程還在、備份", _test_explore_save_v3)
	_run("往下穿平台、貼牆判定、地圖畫面排版（不重疊、在框裡）、新檔不用程式畫的幾何圖形、操作說明放得下、字型不缺字", _test_rooms_ui)
	_run("全城切片資料：城門區 17 間＋鏡市 2 間、資料檢查全過、走得到每一間也都走得回營地（不卡死）、沒有影偶突進只差倉庫和鏡市", _test_city_slice_data)
	_run("全城地圖檢查器（地圖手法分析模組 1）：沒有回頭路的出口一定標單向、每間房離燈臺不超過 2 間（水道已知例外 G08/G10/G18 等模組 2 清掉）", _test_city_map_checker)
	_run("全城切片路線：main 走過 19 間、low 走活門那條；每一跳跳得上去、往下的洞至少 240 寬、燈臺和起點離危險區 80 px 以上", _test_city_slice_routes)
	_run("危險區和機關：深流沙有沙行不算、水有星潛不算、扣 18；機關打開給旗標、條件 a+b、壞資料抓得到；鐵柵站對邊夠近才開；圖的擺法", _test_city_hazards_mechs)
	_run("打擊感規格（Gemini WO-001）：8 種事件頓幀、主角停多久敵人多停多久、頓幀中按攻擊不丟、震動範圍和取最大值、閃白 ≤ 0.40、擊退距離和微浮空、音效各播一次、手把參數夾住、設定關掉歸零", _test_hit_feel_spec)
	_run("打擊感接線：main 命中、受傷、格擋、頭目轉階段都走 HitFeel；鏡頭震動走同一個；暫停和倒下停手把；影偶單獨多停、微浮空、照時間擊退", _test_hit_feel_wiring)
	_run("第三夜進城資料：6 隻影偶都站在房間的地上、頭目區在 G13 街上、三盞燈有名字、劇情換位置加房間條件、只有城裡的那一間觸發", _test_city_night_cast)
	_run("滑鼠點技能欄：四格對應 attack／starfire／dash／raise_lantern，點擊區在畫面內、不碰齒輪", _test_mouse_skill_bar)
	_run("網址參數：?city&night=3 換成 --city、--night=3，壞參數不理", _test_web_query_args)
	_run("角色圖庫資料（character-gallery.md 4、5、9）：讀全部角色、類別＋順序排好、壞檔跳過、沒圖的分頁不出現、被打反應只有居民、圖不放大", _test_gallery_data)
	_run("角色圖庫畫面（character-gallery.md 1、3）：標題入口、清單切類別、進詳細頁換分頁換角色、放大、返回游標停在圖庫、滑鼠、不用程式畫幾何、字型不缺字", _test_gallery_screen)
	_run("試玩回報修正（12/19）：夜殼教學、選項回顯、地圖記號與提示、E 先點燈、頭目開場白一次、第三夜頭目第一階段預備較長", _test_playtest_fixes)
	_run("暫停選單、地圖掛在 CanvasLayer 底下也要有整個畫面的大小（不然滑鼠點不到）", _test_overlay_screens_fill_viewport)
	_run("對話要玩家按 E 才開始（有 NPC 站位的）；沒有站位的旁白式對話走到就開", _test_talk_by_e)
	_run("第三夜預設進城（Kai 12/18）：沒加參數就進城、--line 和量直線座標的檢查走直線、其他夜晚照舊；直線版舊存檔的燈臺換到城裡同一盞", _test_city_night_default)
	_run("頭目門（Kai 12/19）：打完不停住、門開了才能進、最後一夜沒有門、走到最左邊回上一夜、第一夜回不去、打完的夜晚頭目不主動打、提示字", _test_boss_door)
	_run("技能欄（apple-design 12/19）：按鍵字不被畫面底切、小字描邊、按下那格立刻縮小提亮", _test_skill_bar_feel)
	_run("設定頁（apple-design 12/19）：操作分頁有欄名、換分頁鍵看得清楚", _test_settings_legibility)
	_run("角色圖庫（Kai 12/19）：選取條兩端不蓋名字、不碰隔壁、主視覺貼格子下緣", _test_gallery_name_highlight)
	_run("能力圓章標名字（Kai 12/19）：每個圓章下有能力名、名字不互相碰、不碰技能欄和頭目條", _test_ability_labels)
	_run("完美格擋（月下鳴鐘 12/20）：0.19 秒內被打不扣血、按住只減半、冷卻、追擊加重、對方僵直、R／LT 綁定、按鍵表", _test_parry)
	_run("掉坑提示（月下鳴鐘 12/20）：教長按跳高，有霧行才提空中閃避，觸控不寫鍵名", _test_fall_hint)
	_run("敲鐘結局（月下鳴鐘 12/21）：只在第七夜、Arrow 劇本照鈴心數分支、鐘不出世界也不壓頭目", _test_evebell)
	_run("鈴心（月下鳴鐘 12/20）：三枚放在平台上、前兩枚回血、集滿上限提高、不重複撿、存讀檔保留、舊存檔沒這欄當空的", _test_bellheart)
	_run("月華（月下鳴鐘 12/20）：完美格擋得一格、最多三格、滿了才能放月華斬、前後都打、G／右搖桿、HUD 三顆星不碰其他元件", _test_lunar)
	_run("第三夜進城接線：--city 才進城、地形換 CityNightLevel、危險區和機關走 RoomView、頭目倒下開頭目門、自動試玩走停靠點、CITY_TRACE 驗收", _test_city_night_wiring)
	print("")
	print("通過 %d 項，失敗 %d 項" % [passes, failures])
	quit(1 if failures > 0 else 0)


func _run(name: String, test: Callable) -> void:
	current = name
	var before := failures
	test.call()
	if failures == before:
		passes += 1
		print("  ✓ ", name)


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("FAIL [%s] %s" % [current, message])
		print("  ✗ ", current, "：", message)


func near(a: float, b: float, message: String, eps: float = 0.01) -> void:
	check(absf(a - b) <= eps, "%s（得到 %s，應為 %s）" % [message, a, b])


func _types(events: Array) -> Array:
	return events.map(func(e): return e.type)


func _test_combo_chain() -> void:
	var c := Combo.new()
	var swings: Array = []
	for e in c.press(0.0):
		swings.append(e.step)
	var t := 0.0
	while t <= 2000.0:
		if t == 100.0 or t == 400.0:
			c.press(t)
		for e in c.advance(t):
			if e.type == "swing":
				swings.append(e.step)
		t += 10.0
	check(swings == [1, 2, 3], "應該依序揮出 1、2、3 段，得到 %s" % [swings])
	check(c.phase == "idle", "打完應回到 idle")


func _test_combo_late() -> void:
	var c := Combo.new()
	c.press(0.0)
	c.advance(1000.0)
	check(c.phase == "idle", "收招後沒按應回到 idle")
	var events := c.press(1001.0)
	check(events.size() == 1 and events[0].step == 1, "太晚按應從第一段開始")


func _test_combo_damage() -> void:
	check(Combo.damage_for(1) == 10 and Combo.damage_for(2) == 10 and Combo.damage_for(3) == 16, "傷害表")
	check(Combo.is_finisher(3) and not Combo.is_finisher(2), "第三段是終結技")


func _enemy_input(now: float, x: float, player_x: float) -> Dictionary:
	return {"now": now, "x": x, "player_x": player_x, "player_y": 600.0, "enemy_y": 600.0, "home_left": 0.0, "home_right": 2000.0}


func _test_enemy_telegraph() -> void:
	var fast := Night.STRAW_DOLL.duplicate()
	fast.windup_ms = 100.0
	var brain := EnemyBrain.new(fast)
	var result := brain.step(_enemy_input(0.0, 500.0, 560.0))
	check(_types(result.events) == ["telegraph"], "靠近時先預警")
	near(result.events[0].duration_ms, 350.0, "預備時間下限")
	check(EnemyBrain.new(Night.STRAW_DOLL).telegraph_ms() == 520.0, "草偶預備 520 毫秒")


func _test_enemy_strike() -> void:
	var brain := EnemyBrain.new(Night.STRAW_DOLL)
	brain.step(_enemy_input(0.0, 500.0, 560.0))
	var mid := brain.step(_enemy_input(300.0, 500.0, 560.0))
	check(mid.events.is_empty() and brain.mode == "windup", "預備中不出手")
	var hit := brain.step(_enemy_input(520.0, 500.0, 560.0))
	check(_types(hit.events) == ["strike"], "預備結束出手")
	check(hit.events[0].damage == 10 and hit.events[0].reach == 130.0, "傷害與距離")
	check(brain.mode == "recover", "出手後收招")


func _test_enemy_shell() -> void:
	var brain := EnemyBrain.new(Night.SHELLED_STRAW_DOLL)
	var blocked := brain.damage(10, 0.0)
	check(blocked.blocked_by_shell and brain.health == 70, "夜殼擋下傷害")
	var t := 0.0
	var broke := false
	while t < 1300.0 and not broke:
		t += 16.0
		broke = brain.expose_shell(true, 16.0, t, 1200.0).broke
	check(broke, "照 1.2 秒會碎")
	check(t >= 1200.0 and t <= 1220.0, "碎殼時間約 1.2 秒，實際 %s" % t)
	check(brain.mode == "stagger", "碎殼後僵直")
	var hit := brain.damage(10, t + 10.0)
	check(hit.dealt == 20, "弱點時兩倍傷害，得到 %s" % hit.dealt)
	var dark := EnemyBrain.new(Night.SHELLED_STRAW_DOLL)
	dark.expose_shell(true, 100.0, 100.0, 1200.0)
	dark.expose_shell(false, 16.0, 116.0, 1200.0)
	check(dark.shell_exposure_ms == 0.0, "放下燈照射時間歸零")


func _test_enemy_windup_not_interrupted() -> void:
	var brain := EnemyBrain.new(Night.STRAW_DOLL)
	brain.step(_enemy_input(0.0, 500.0, 560.0))
	brain.damage(10, 100.0)
	check(brain.mode == "windup", "預備中吃到攻擊仍維持預備")
	var idle := EnemyBrain.new(Night.STRAW_DOLL)
	idle.damage(10, 0.0)
	check(idle.mode == "stagger", "巡邏中被打會硬直")
	var dead := EnemyBrain.new(Night.STRAW_DOLL)
	check(dead.damage(100, 0.0).killed and dead.mode == "dead", "打到 0 會倒")


func _test_moth() -> void:
	var start := Vector2(0, 0)
	var moved := EnemyBrain.step_moth(start, start, Vector2(300, 0), true, 16.0, 0.0)
	check(moved.x > 0.0, "舉燈時往燈飛")
	var still := EnemyBrain.step_moth(start, start, Vector2(300, 0), false, 16.0, 0.0)
	check(still.distance_to(start) < 10.0, "不舉燈時在家附近")


func _awake_boss() -> BossBrain:
	var boss := BossBrain.new(Night.STONE_GATE_BOSS)
	boss.awaken(0.0)
	boss.step(1600.0)
	return boss


func _test_boss_phase_clamp() -> void:
	var boss := _awake_boss()
	check(boss.mode == "idle", "甦醒後待機")
	var result := boss.damage(400, 2000.0)
	check(result.dealt == 180, "一擊不能跳過門檻，得到 %s" % result.dealt)
	check(boss.health == 270 and boss.phase == 2, "停在 270 並進入第二階段")
	check(boss.shell_intact, "第二階段長夜殼")


func _test_boss_shell() -> void:
	var boss := _awake_boss()
	boss.damage(180, 2000.0)
	check(boss.damage(30, 2100.0).blocked_by_shell, "有殼打不動")
	var t := 2100.0
	var broke := false
	while t < 4000.0 and not broke:
		t += 16.0
		broke = boss.expose_shell(true, 16.0, t).broke
	check(broke and boss.mode == "stagger", "照碎後僵直")
	check(boss.damage(10, t + 10.0).dealt == 20, "僵直時兩倍傷害")
	near(boss.shell_regrow_at, t + 3000.0 + 5000.0, "夜殼 8 秒後長回來")


func _test_boss_pattern() -> void:
	var boss := _awake_boss()
	var seen: Array = []
	var t := 1600.0
	while t < 12000.0 and seen.size() < 4:
		t += 16.0
		for e in boss.step(t):
			if e.type == "telegraph":
				seen.append(e.attack)
				check(e.duration_ms >= 350.0, "每招都有預警")
	check(seen == ["slam", "rockfall", "slam", "rockfall"], "第一階段招式順序，得到 %s" % [seen])


func _test_boss_kneel() -> void:
	var boss := _awake_boss()
	boss.damage(180, 2000.0)
	boss.shell_intact = false
	boss.damage(140, 2100.0)
	check(boss.phase == 3, "進入第三階段，血量 %s" % boss.health)
	var t := 2100.0
	var knelt := false
	while t < 20000.0 and not knelt:
		t += 16.0
		for e in boss.step(t):
			if e.type == "kneel":
				knelt = true
	check(knelt, "大招後跪下")


func _test_boss_defeat() -> void:
	var boss := _awake_boss()
	boss.damage(180, 2000.0)
	boss.shell_intact = false
	var result := boss.damage(500, 2100.0)
	check(_types(result.events).has("defeated") and boss.mode == "defeated", "打倒")
	check(BossBrain.ground_slam_hits(100.0, 300.0, true, 360.0) and not BossBrain.ground_slam_hits(100.0, 300.0, false, 360.0), "震地只打地面")


func _test_jump_helpers() -> void:
	check(Tuning.can_jump_from_ground_grace(false, 0.0, 100.0), "離地 100 毫秒內還能跳")
	check(not Tuning.can_jump_from_ground_grace(false, 0.0, 101.0), "超過就不行")
	check(Tuning.has_buffered_jump(0.0, 120.0) and not Tuning.has_buffered_jump(0.0, 121.0), "跳躍緩衝 120 毫秒")
	near(Tuning.cut_jump_velocity(-500.0), -240.0, "上升時放開削減")
	near(Tuning.cut_jump_velocity(300.0), 300.0, "下落時不削")
	near(Tuning.dash_speed(), 468.75, "閃避速度 150px / 320ms")


func _test_lantern_radius() -> void:
	near(Tuning.lantern_light_radius(100.0, false), 260.0, "滿燈火")
	near(Tuning.lantern_light_radius(0.0, false), 90.0, "空燈火")
	near(Tuning.lantern_light_radius(100.0, true), 520.0, "舉燈兩倍")
	near(Tuning.lantern_light_radius(0.0, true), 90.0, "沒燈火舉了也沒用")


func _test_level_rules() -> void:
	check(Night.thorns_out(0.0) and not Night.thorns_out(1700.0) and Night.thorns_out(2300.0), "荊棘伸出 1.6 秒、收回 0.7 秒")
	check(Night.veiled_platform_solid(false, 0.0, 2000.0) and not Night.veiled_platform_solid(false, 0.0, 2001.0), "放開後 2 秒消失")


func _test_level_gaps() -> void:
	var up: float = -Tuning.ACTION.jump_velocity / Tuning.GRAVITY
	var max_gap: float = up * 2.0 * Tuning.ACTION.walk_speed
	var segs := Night.GROUND_SEGMENTS
	var small: float = segs[1].from - segs[0].to
	var big: float = segs[2].from - segs[1].to
	check(small < max_gap, "第一個坑 %s 要跳得過（最多 %s）" % [small, max_gap])
	check(big > max_gap + Tuning.FEEL.dash_distance_px, "斷路 %s 要跳不過，只能踩沙文平台" % big)
	var veiled := Night.VEILED_PLATFORMS
	check(veiled[0].x - segs[1].to < max_gap, "斷路邊到第一塊沙文平台跳得到")
	check(segs[2].from - (veiled[2].x + veiled[2].width) < max_gap, "最後一塊到對岸跳得到")


func _test_rig_data() -> void:
	var rig := CatRig.load_rig()
	check(not rig.is_empty(), "讀得到 cat-rig.json")
	for clip in ["idle", "run", "jump", "fall", "dash", "attack1", "attack2", "attack3", "cast", "hurt", "hurt_back", "down"]:
		check(rig.clips.has(clip), "缺動作 %s" % clip)
	check(rig.bones.size() == 18, "18 根骨頭，得到 %s" % rig.bones.size())
	var frames = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/cat/cat-parts.json"))
	for bone in rig.bones:
		check(frames.frames.has(bone.part), "拆件圖缺 %s" % bone.part)


func _test_rig_solve() -> void:
	var rig := CatRig.load_rig()
	var h := CatRig.height_px(rig)
	check(h > 60.0 and h < 140.0, "白貓高度合理，得到 %s" % h)
	var pose := CatRig.sample_clip(rig, "run", 0.0)
	var wrapped := CatRig.sample_clip(rig, "run", 1.0)
	near(float(pose.y), float(wrapped.y), "循環動作首尾相接")
	var world := CatRig.solve(rig, {"x": 0.0, "y": 0.0, "r": {}})
	near(float(world.torso.y), -float(rig.hipHeight), "身體在腰的高度")
	var turned := CatRig.solve(rig, {"x": 0.0, "y": 0.0, "r": {"torso": 30.0}})
	for bone in rig.bones:
		if bone.get("hang", false):
			near(float(turned[bone.name].rotation), 0.0, "提燈不跟身體轉")


func _test_assets() -> void:
	for path in [
		"res://assets/characters/cat/cat-parts.webp",
		"res://assets/enemies/straw-doll-side.webp",
		"res://assets/enemies/stone-gate-front.webp",
		"res://assets/environment/far.webp",
		"res://assets/environment/mid.webp",
		"res://assets/environment/fg.webp",
		"res://assets/fonts/ui-font.ttf",
		"res://assets/environment/forest/forest.json",
	]:
		check(ResourceLoader.exists(path) or FileAccess.file_exists(path), "缺素材 %s" % path)
	var meta = JSON.parse_string(FileAccess.get_file_as_string("res://assets/environment/forest/forest.json"))
	check(meta is Dictionary, "讀得到 forest.json")
	if meta is Dictionary:
		for key in ["plank_mid", "stone_left", "stone_mid", "stone_right", "lamp_lit", "lamp_unlit"]:
			check(meta.has(key) and ResourceLoader.exists("res://assets/environment/forest/%s.webp" % key), "霧林素材缺 %s" % key)
	check(ResourceLoader.exists("res://main.tscn"), "主場景")
	_test_font_covers_text()


func _test_font_covers_text() -> void:
	# 字型是切出來的，新字串沒重切就會變成方塊
	var font = load("res://assets/fonts/ui-font.ttf")
	check(font is FontFile, "讀得到字型")
	if not font is FontFile:
		return
	var text := FileAccess.get_file_as_string("res://data/nights.json") + FileAccess.get_file_as_string("res://data/story/night1.json")
	for extra in ["res://data/story/night3.json", "res://data/rules/sins.json"]:
		if FileAccess.file_exists(extra):
			text += FileAccess.get_file_as_string(extra)
	var missing := {}
	for i in text.length():
		var code := text.unicode_at(i)
		if code > 0x7F and not font.has_char(code):
			missing[text[i]] = true
	check(missing.is_empty(), "nights.json 和劇情的字字型都有：缺 %s" % "".join(missing.keys()))


func _test_hit_stop() -> void:
	var stop := HitStop.new()
	stop.advance(16.0)
	check(is_equal_approx(stop.clock_ms, 16.0), "沒停頓時時鐘照走")
	stop.request(60.0)
	stop.request(40.0)
	check(is_equal_approx(stop.frozen_left_ms, 60.0), "重疊時取比較長的，不疊加")
	var frozen_frames := 0
	for i in 10:
		if stop.advance(16.0):
			frozen_frames += 1
	check(frozen_frames == 4, "60 毫秒大約停 4 格，實際 %d" % frozen_frames)
	check(is_equal_approx(stop.clock_ms, 16.0 + 6 * 16.0), "停頓時時鐘不走")
	stop.request(999.0)
	check(is_equal_approx(stop.frozen_left_ms, HitStop.MAX_MS), "單次停頓有上限")


func _test_rig_native_bake() -> void:
	var rig := CatRig.load_rig()
	var lib := CatRigView.library(rig)
	for clip_name in rig.clips:
		check(lib.has_animation(clip_name), "烘焙後缺動作 %s" % clip_name)
	check(lib.get_animation("run").loop_mode == Animation.LOOP_LINEAR, "跑步要循環")
	check(lib.get_animation("attack1").loop_mode == Animation.LOOP_NONE, "攻擊不循環")
	var worst_pos := 0.0
	var worst_rot := 0.0
	for clip_name in rig.clips:
		var anim := lib.get_animation(clip_name)
		for t01 in [0.0, 0.37, 0.8]:
			var pose := CatRig.sample_clip(rig, clip_name, t01)
			var expected := CatRig.solve(rig, pose)
			var got := _compose_baked(rig, anim, t01 * anim.length)
			for bone_def in rig.bones:
				var e: Dictionary = expected[bone_def.name]
				var g: Transform2D = got[bone_def.name]
				worst_pos = maxf(worst_pos, g.origin.distance_to(Vector2(float(e.x), float(e.y))))
				worst_rot = maxf(worst_rot, absf(wrapf(rad_to_deg(g.get_rotation()) - float(e.rotation), -180.0, 180.0)))
	var screen_px := worst_pos * float(rig.scale)
	check(screen_px < 1.0, "部件位置誤差在畫面上不到 1 像素，最大 %.2f" % screen_px)
	check(worst_rot < 2.0, "部件角度誤差小於 2 度，最大 %.2f" % worst_rot)


## 不用場景樹，直接照烘焙出來的軌道把骨頭一路乘起來
func _compose_baked(rig: Dictionary, anim: Animation, time: float) -> Dictionary:
	var result := {}
	for bone_def in rig.bones:
		var rest := CatRigView.rest_transform(rig, bone_def)
		var path := CatRigView.bone_path(rig, bone_def.name)
		var rot_track := anim.find_track(NodePath(path + ":rotation"), Animation.TYPE_VALUE)
		var rot: float = anim.value_track_interpolate(rot_track, time)
		var origin := rest.origin
		if bone_def.parent == null:
			origin = anim.value_track_interpolate(anim.find_track(NodePath(path + ":position"), Animation.TYPE_VALUE), time)
		var local := Transform2D(rot, rest.get_scale(), 0.0, origin)
		result[bone_def.name] = local if bone_def.parent == null else (result[bone_def.parent] as Transform2D) * local
	return result


func _test_nights_data() -> void:
	Night.load_night(0)
	check(Night.color("far_tint") == Color.WHITE, "第一夜背景不上色，保持原圖")
	check(is_equal_approx(Night.darkness_scale(), 1.0), "第一夜夜色不變")
	Night.load_night(1)
	check(Night.color("far_tint") != Color.WHITE and Night.color("far_tint").a == 1.0, "第二夜背景有自己的色調")
	Night.load_night(6)
	check(Night.darkness_scale() < 1.0, "第七夜比第一夜暗")
	check(Night.color("nope", Color.RED) == Color.RED, "沒有的顏色用預設")
	Night.load_night(0)
	check(Night.count() == 7, "應該有七夜，得到 %d" % Night.count())
	Night.load_night(0)
	check(Night.WIDTH == 6400.0 and Night.ARENA_LEFT == 5120.0 and Night.STONE_GATE_X == 6250.0, "第一夜場地大小")
	check(Night.GROUND_SEGMENTS.size() == 3 and Night.LEDGES.size() == 4 and Night.VEILED_PLATFORMS.size() == 3, "第一夜地形")
	check(Night.ENEMY_SPAWNS.size() == 3 and Night.ENEMY_SPAWNS[2].archetype.shelled, "第一夜敵人，第三隻有殼")
	check(Night.ENEMY_SPAWNS[0].archetype.max_health is int, "整數欄位轉回 int")
	check(Night.STONE_GATE_BOSS.id == "stone-gate-sentinel" and Night.STONE_GATE_BOSS.attacks.has("mist_wave"), "第一夜頭目是石門守像")
	check(Night.BOSS_LINES.has("phase_two") and Night.BOSS_LINES.ending.size() == 3, "頭目台詞")
	check(Night.MOTH_SPAWNS[0] == Vector2(3610, 380), "提燈蛾位置（12/18 隨莫倫的燈臺右移）")
	for i in Night.count():
		Night.load_night(i)
		check(Night.GROUND_SEGMENTS.size() > 0 and Night.ARENA_LEFT < Night.BOSS_X and Night.BOSS_X < Night.ARENA_RIGHT, "第 %d 夜場地" % (i + 1))
		check(Night.STONE_GATE_BOSS.patterns.size() == 3, "第 %d 夜頭目有三段招式" % (i + 1))
		check(Night.GROUND_TOP == 600.0, "第 %d 夜地面高度和程式裡的 G 一樣" % (i + 1))
	Night.load_night(0)


func _test_charge_volley() -> void:
	check(BossBrain.charge_hits(5000.0, 5100.0, 5150.0, 0.0), "路徑右邊 60 內會被撞")
	check(not BossBrain.charge_hits(5000.0, 5100.0, 5170.0, 0.0), "超過放寬範圍不會被撞")
	check(not BossBrain.charge_hits(5000.0, 5100.0, 5050.0, 80.0), "跳起來超過 70 就躲過")
	var targets := BossBrain.volley_targets(4, 5600.0, 4720.0, 6000.0)
	check(targets.size() == 4 and targets[0] == 5600.0, "第一發瞄準主角")
	var inside := targets.all(func(x): return x >= 4780.0 and x <= 5940.0)
	check(inside, "落點都在競技場內：%s" % [targets])
	check(BossBrain.volley_targets(3, 100.0, 4720.0, 6000.0)[0] == 4780.0, "主角在場外時第一發夾回場內")


func _test_traversal() -> void:
	var zones := [{"from": 100.0, "to": 200.0, "deep": false}, {"from": 400.0, "to": 500.0, "deep": true}]
	check(Traversal.quicksand_at(zones, 150.0) == zones[0] and Traversal.quicksand_at(zones, 300.0) == null, "找得到腳下的流沙")
	check(Traversal.quicksand_effect(zones[0], false).speed == 0.55, "淺流沙變慢")
	check(Traversal.quicksand_effect(zones[1], false).sink_per_second == 60.0, "深流沙會下陷")
	check(Traversal.quicksand_effect(zones[1], true).speed == 1.0, "有沙行不受影響")
	check(Traversal.puppet_breaks_wall(true, true, 1570.0, 1600.0, 1), "閃避撞牆會碎")
	check(not Traversal.puppet_breaks_wall(false, true, 1570.0, 1600.0, 1), "沒閃避不會碎")
	check(not Traversal.puppet_breaks_wall(true, false, 1570.0, 1600.0, 1), "沒有影偶不會碎")
	var hooks := [{"x": 1820.0, "y": 380.0}, {"x": 2160.0, "y": 360.0}]
	check(Traversal.nearest_ink_hook(hooks, 1700.0, 480.0, true) == hooks[0], "抓到最近的墨鉤")
	check(Traversal.nearest_ink_hook(hooks, 1000.0, 480.0, true) == null, "太遠抓不到")
	check(Traversal.nearest_ink_hook(hooks, 1700.0, 480.0, false) == null, "沒有墨線抓不到")
	check(Traversal.ink_line_launch(Vector2(1700, 480), hooks[0]).y <= -380.0, "甩出去一定往上")
	check(Traversal.max_jumps(true) == 2 and Traversal.max_jumps(false) == 1, "紙鳶二段跳")
	check(Traversal.can_air_dash(false, false, true) and not Traversal.can_air_dash(false, true, true) and not Traversal.can_air_dash(false, false, false), "空中閃避一次")


func _test_journey() -> void:
	check(Journey.abilities_before(0).is_empty(), "第一夜沒有能力")
	check(Journey.abilities_before(3) == ["mistStep", "sandWalk", "puppetThrust"], "第四夜有前三夜的能力")
	check(Journey.abilities_before(7).size() == 6, "最後一夜前拿到全部六個能力")
	Journey.start_at(2)
	check(Journey.has("sandWalk") and not Journey.has("puppetThrust"), "從第三夜開始")
	Journey.start_at(0)


func _test_prop_scatter() -> void:
	var names := ["trunk_1", "trunk_2", "trunk_3"]
	var a := PropScatter.place(names, 3000.0, 7, 200.0, 400.0, 0.8, 1.2)
	var b := PropScatter.place(names, 3000.0, 7, 200.0, 400.0, 0.8, 1.2)
	check(a.size() >= 7 and a.size() <= 16, "3000px 排 7 到 16 棵：%d" % a.size())
	check(str(a) == str(b), "同一個種子排出來一樣")
	var ok := true
	for i in a.size():
		ok = ok and a[i].x >= 0.0 and a[i].x < 3000.0 and a[i].scale >= 0.8 and a[i].scale <= 1.2
		if i > 0:
			ok = ok and a[i].name != a[i - 1].name and a[i].x - a[i - 1].x >= 200.0
	check(ok, "都在範圍內、間距夠、不連著重複")
	check(PropScatter.place([], 3000.0, 7, 200.0, 400.0, 1.0, 1.0).is_empty(), "沒零件就不排")
	check(StrawDoll.texture_for("") == StrawDoll.TEXTURE_PATH, "沒名字的敵人用草偶圖")
	check(StrawDoll.texture_for("bell-thief") == "res://assets/enemies/bell-thief-side.webp", "駝鈴盜用自己的圖")
	check(StoneGate.own_art_path(0) == "", "第一夜頭目還是石門守像")
	check(StoneGate.own_art_path(1) == "res://assets/bosses/night2-boss.webp", "第二夜頭目用鈴駝之主")
	for i in [2, 3, 4, 5, 6]:
		check(StoneGate.own_art_path(i) == "res://assets/bosses/night%d-boss.webp" % (i + 1), "第%d夜頭目用自己的圖" % (i + 1))
	for id in ["shadow-puppet", "mask-seller", "well-hound", "ink-scribe", "sleepless-guard"]:
		check(StrawDoll.texture_for(id) == "res://assets/enemies/%s-side.webp" % id, id + " 用自己的圖")
	check(NightLevel.ground_set_dir(0) == "" and NightLevel.ground_set_dir(1) != "", "第二夜換沙路平台，第一夜照舊")
	var desert = JSON.parse_string(FileAccess.get_file_as_string(NightLevel.ground_set_dir(1) + "desert.json"))
	for key in ["stone_left", "stone_mid", "stone_right", "plank_mid"]:
		check(desert is Dictionary and desert.has(key) and ResourceLoader.exists(NightLevel.ground_set_dir(1) + key + ".webp"), "沙路素材有 %s" % key)
	for i in range(1, 7):
		var dir := NightLevel.ground_set_dir(i)
		var set_name: String = NightLevel.GROUND_SETS[i]
		var meta = JSON.parse_string(FileAccess.get_file_as_string(dir + set_name + ".json")) if dir != "" else null
		var set_ok := meta is Dictionary
		for key in ["stone_left", "stone_mid", "stone_right", "plank_mid", "lamp_unlit", "lamp_lit"]:
			set_ok = set_ok and meta.has(key) and ResourceLoader.exists(dir + key + ".webp")
		check(set_ok and meta.lamp_lit.has("glow") and meta.lamp_lit.has("base_x"), "第%d夜有自己的平台和燈柱：%s" % [i + 1, set_name])
		check(ResourceLoader.exists("res://assets/environment/far/night%d.webp" % (i + 1)), "第%d夜有自己的遠景" % (i + 1))
	for set_name in ["caravan", "sandgate", "market", "well", "library", "palace"]:
		check(PropScatter.read_set("res://assets/environment/props/" + set_name, "prop").size() >= 4, "中景零件組 %s" % set_name)
	var mech_meta := NightLevel.read_mech_meta()
	for key in NightLevel.MECH_KEYS:
		check(mech_meta.has(key) and ResourceLoader.exists(NightLevel.MECH_DIR + key + ".webp"), "機關圖 %s" % key)
	check(StoneGate.cast_frame("idle", "", 9999.0, "") == "pose_1", "石門守像平常待機")
	check(StoneGate.cast_frame("idle", "slam", 9999.0, "") == "pose_2", "砸地蓄力舉拳")
	check(StoneGate.cast_frame("idle", "rockfall", 9999.0, "") == "pose_4", "落石蓄力石頭浮起")
	check(StoneGate.cast_frame("idle", "", 200.0, "slam") == "pose_3", "砸地出手")
	check(StoneGate.cast_frame("kneel", "", 9999.0, "") == "pose_5", "跪地")
	var cast_meta = JSON.parse_string(FileAccess.get_file_as_string(StoneGate.CAST_DIR + "poses.json"))
	var cast_ok := cast_meta is Dictionary
	for k in range(1, 6):
		cast_ok = cast_ok and cast_meta.has("pose_%d" % k) and ResourceLoader.exists(StoneGate.CAST_DIR + "pose_%d.webp" % k)
	check(cast_ok, "石門守像五個施法姿勢都有圖")
	var walk: Texture2D = load(StrawDoll.WALK_PATH)
	check(walk != null and walk.get_width() % StrawDoll.WALK_FRAMES == 0, "草偶走路八格等寬")
	var flap: Texture2D = load(LanternMoth.FLAP_PATH)
	check(flap != null and flap.get_width() % LanternMoth.FLAP_FRAMES == 0, "燈蛾振翅六格等寬")
	var frames = JSON.parse_string(FileAccess.get_file_as_string(Hud.UI_DIR + "frames.json"))
	var frames_ok := frames is Dictionary
	for key in ["medallion", "bar_long", "bar_short", "boss_frame", "slot"]:
		frames_ok = frames_ok and frames.has(key) and ResourceLoader.exists(Hud.UI_DIR + key + ".webp")
	for key in ["bar_long", "bar_short", "boss_frame"]:
		frames_ok = frames_ok and frames[key].gap is Array and frames[key].inner is Array
	check(frames_ok, "介面框五件，長條框有上下空隙和左右邊界")
	for icon in Hud.SKILL_ICONS:
		check(ResourceLoader.exists(Hud.UI_DIR + "skill_%d.webp" % Hud.SKILL_ICONS[icon]), "技能圖示 %s" % icon)
	for id in Hud.ABILITY_ICONS:
		check(Journey.ABILITIES.has(id) and ResourceLoader.exists(Hud.UI_DIR + "ability_%d.webp" % Hud.ABILITY_ICONS[id]), "能力圖示 %s" % id)
	var trunks := PropScatter.read_set("res://assets/environment/forest/props", "trunk")
	check(trunks.size() == 7, "樹幹組 7 根：%d" % trunks.size())
	check(StrawDoll.texture_for("no-such-enemy") == StrawDoll.TEXTURE_PATH, "還沒有圖的敵人借草偶圖")
	check(PropScatter.read_set("res://assets/environment/forest/props", "none").is_empty(), "沒有零件組就回空的，照舊用整張圖")


func _test_poses() -> void:
	var walk := StrawDoll.pose("chase", 0.0, PI / 2.0)
	check(float(walk.lift) > 5.0 and float(walk.lean) > 0.0, "追人時身體彈起、往前傾")
	var idle := StrawDoll.pose("idle", 0.0, 0.0)
	check(float(idle.lift) == 0.0, "待機時不彈")
	var windup := StrawDoll.pose("windup", 0.0, 0.0, EnemyRhythm.phase("windup", 400.0, 520.0, 99999.0))
	check(float(windup.lean) < 0.0, "出手前往後拉")
	check(float(StrawDoll.pose("recover", 0.0, 0.0, EnemyRhythm.phase("recover", 99999.0, 520.0, 90.0)).lean) > 0.1, "出手瞬間往前撲")
	var slam := StoneGate.cast_pose("windup", "slam", 1.0, 9999.0, "", 0.0)
	check(float(slam.lift) > 15.0 and float(slam.lean) < 0.0, "砸地前舉高往後仰")
	var charge := StoneGate.cast_pose("windup", "charge", 1.0, 9999.0, "", 0.0)
	check(float(charge.lean) > 0.1, "衝撞前前傾")
	var hit := StoneGate.cast_pose("active", "", 0.0, 100.0, "slam", 0.0)
	check(float(hit.lean) > 0.0 and float(hit.sx) > 1.0, "出手時往前撲、壓扁")


func _test_story_flags() -> void:
	Story.reset()
	check(not Story.has("night_01_truth_revealed"), "一開始沒有旗標")
	Story.set_flag("night_01_truth_revealed")
	check(Story.has("night_01_truth_revealed"), "設了就有")
	Story.set_flag("night_01_truth_revealed", false)
	check(not Story.has("night_01_truth_revealed"), "設成 false 等於沒有")
	Story.from_dict({"a": true, "": true, "b": 3})
	check(Story.has("a") and int(Story.flag("b")) == 3 and not Story.flags.has(""), "讀回來、空名字丟掉")
	Story.from_dict("壞掉")
	check(Story.flags.is_empty(), "壞資料變成空的")
	Story.reset()


func _test_personality() -> void:
	Personality.reset()
	Personality.apply({"ei": -2, "sn": -2, "tf": 2, "jp": 2})
	check(Personality.current == "INTJ", "第一次選擇就有類型：%s" % Personality.current)
	check(Personality.group() == "analyst", "INTJ 是解析之星")
	var r := Personality.apply({"tf": -5})
	check(Personality.current == "INTJ" and not r.changed, "一次相反的選擇不會換類型")
	r = Personality.apply({"tf": -1})
	check(Personality.current == "INFJ" and r.changed and r.group_changed, "連續兩次才換，INFJ 換到共鳴之星")
	Personality.apply({"ei": 0.5})
	check(Personality.current == "INFJ", "靠近 0 的軸維持原本字母")
	check(Personality.group_of("ESTP") == "explorer" and Personality.group_of("ISFJ") == "sentinel", "守序和本能的分法")
	check(Personality.apply({}).changed == false and Personality.apply({"xx": 3}).changed == false, "沒有影響的選擇不算")
	Personality.from_dict({"scores": {"ei": 3, "sn": 3, "tf": 3, "jp": -3}, "current": "壞掉", "events": 4})
	check(Personality.current == "ESTP", "存檔的類型壞掉時從分數重算：%s" % Personality.current)
	check(not Personality.unlocked(), "第三夜前看不到人格")
	Personality.reset()


func _test_save_game() -> void:
	var path := "user://test_save.json"
	Story.reset()
	Personality.reset()
	Journey.abilities = ["mistStep"]
	Story.set_flag("night_01_keeper_spared")
	Personality.apply({"ei": 2, "sn": -2, "tf": -2, "jp": -2})
	check(SaveGame.save(1, path), "寫得進去")
	Story.reset()
	Personality.reset()
	Journey.abilities = []
	check(SaveGame.load_save(path) == 1, "讀回第二夜")
	check(Journey.has("mistStep") and Story.has("night_01_keeper_spared"), "能力和旗標都回來了")
	check(Personality.current == "ENFP" and is_equal_approx(float(Personality.scores.ei), 2.0), "人格分數和類型都回來了")
	check(SaveGame.apply({"version": 99}) == -1, "版本不對不讀")
	SaveGame.erase(path)
	check(not SaveGame.exists(path), "刪得掉")
	Story.reset()
	Personality.reset()
	Journey.abilities = []


func _test_night1_story() -> void:
	var story := Dialogue.story_for(0)
	check(story.get("title", "") == "被偷走的夢", "第一夜劇情讀得到")
	var talks: Dictionary = story.get("talks", {})
	check(talks.has("village") and talks.has("arong") and talks.has("moren") and talks.has("finale"), "四段對話都在")
	for tid in talks:
		var nodes: Dictionary = talks[tid].nodes
		check(nodes.has(talks[tid].start), "%s 的開頭節點存在" % tid)
		for nid in nodes:
			var n: Dictionary = nodes[nid]
			var nexts := [String(n.get("next", ""))]
			for c in n.get("choices", []):
				nexts.append(String(c.next))
			for nx in nexts:
				check(nx == "" or nodes.has(nx), "%s/%s 接到不存在的 %s" % [tid, nid, nx])
	Story.reset()
	Personality.reset()
	var finale := Dialogue.new("finale", talks.finale)
	finale.start()
	while finale.choices().is_empty() and not finale.is_done():
		finale.advance()
	check(finale.choices().size() == 3, "沒有證據時不能揭露真相，只剩三個選項")
	var arong := Dialogue.new("arong", talks.arong)
	arong.start()
	arong.advance()
	arong.choose(1)
	check(Story.has("night_01_dream_evidence"), "問清楚夢就拿到證據")
	check(Personality.current != "", "選擇有累積人格")
	var moren := Dialogue.new("moren", talks.moren)
	moren.start()
	moren.advance()
	moren.advance()
	check(moren.choices().size() == 3 and String(moren.choices()[0].text).contains("阿絨"), "有證據時可以當面問莫倫")
	finale.start()
	while finale.choices().is_empty() and not finale.is_done():
		finale.advance()
	check(finale.choices().size() == 4, "有證據時四個結局都能選")
	finale.choose(2)
	check(Story.has("night_01_nightmare_shared") and Story.has("night_01_traveler_carries_nightmare"), "平分噩夢寫進旗標")
	while not finale.is_done():
		finale.advance()
	var lines := Dialogue.summary_lines(story)
	check(lines.size() == 1 and String(lines[0]).contains("燈"), "結算列出平分噩夢的後果：%s" % [lines])
	Story.reset()
	Personality.reset()



func _test_star_passive() -> void:
	var p := StarPassive.new()
	check(not p.feed("hit", 0.0) and p.ratio() == 0.0, "還沒有群組時不集氣")
	p.set_group("analyst")
	p.dodge(100.0, 0.0)
	check(absf(p.charge - 34.0) < 0.01, "閃避集氣")
	check(not p.dodge(100.0, 10.0) and absf(p.charge - 34.0) < 0.01, "同一次閃避只算一次")
	p.dodge(200.0, 20.0)
	var fired := p.dodge(300.0, 30.0)
	check(fired and p.strike_mult() > 1.5, "解析集滿：下一擊加倍")
	p.consume_strike()
	check(p.strike_mult() == 1.0, "打中後用掉")
	p.set_group("diplomat")
	check(p.ratio() == 0.0, "換群組時集氣歸零")
	p.feed("lamp", 0.0)
	check(p.feed("lamp", 0.0) and p.energy_on_trigger() > 0.0, "共鳴：點兩盞燈就發動、回燈火")
	var t := p.incoming(20, 0.0)
	check(t.absorbed and t.amount == 0, "共鳴擋下一次傷害")
	check(not p.incoming(20, 0.0).absorbed, "護盾只擋一次")
	p.set_group("sentinel")
	p.feed("hurt", 0.0)
	p.feed("finisher", 1000.0)
	check(absf(p.charge) < 0.01, "剛受傷不久的收尾不算穩定")
	p.feed("finisher", 3000.0)
	p.feed("finisher", 3100.0)
	p.feed("finisher", 3200.0)
	p.feed("finisher", 3250.0)
	var hit := p.incoming(20, 3300.0)
	check(p.is_active(3300.0) and hit.amount == 10 and not hit.knockback, "守序：減半、不被打退")
	check(p.incoming(20, 9000.0).amount == 20, "守序時間過了就恢復")
	p.set_group("explorer")
	p.action("attack", 0.0)
	p.action("dash", 300.0)
	check(absf(p.charge - 16.0) < 0.01, "本能：換招集氣")
	p.action("dash", 400.0)
	check(absf(p.charge - 16.0) < 0.01, "同一招連用不算")
	p.action("attack", 5000.0)
	check(absf(p.charge - 16.0) < 0.01, "隔太久不算")
	for i in 6:
		p.action("dash" if i % 2 == 0 else "attack", 5100.0 + i * 100.0)
	check(p.speed_mult(5700.0) > 1.0 and p.cooldown_mult(5700.0) < 1.0, "本能發動：跑快、冷卻短")
	check(p.speed_mult(20000.0) == 1.0, "本能時間過了就恢復")


func _test_night1_art() -> void:
	for key in ["cat", "cat_surprised", "moren", "moren_pained", "rabbit", "rabbit_happy", "badger", "owl", "fox"]:
		check(ResourceLoader.exists("res://assets/portraits/%s.webp" % key), "頭像 %s" % key)
	for key in ["badger", "rabbit", "moren", "owl", "fox"]:
		check(ResourceLoader.exists("res://assets/npc/%s.webp" % key), "村民圖 %s" % key)
	check(PropScatter.read_set("res://assets/environment/props/village", "prop").size() == 9, "村莊零件 9 個")
	check(ResourceLoader.exists("res://assets/environment/far/night1-village.webp"), "村莊遠景")
	var story := Dialogue.story_for(0)
	for talk in story.talks.values():
		for node in talk.nodes.values():
			var key := String(node.get("portrait", "cat"))
			var base := key.get_slice("_", 0)
			check(ResourceLoader.exists("res://assets/portraits/%s.webp" % key) or ResourceLoader.exists("res://assets/portraits/%s.webp" % base), "對話用到的頭像都有圖：%s" % key)


func _test_enemy_fx() -> void:
	var h0 := EnemyFx.hurt_pose(0.0)
	check(float(h0.lean) < 0.0 and float(h0.shift) < 0.0, "剛被打時往後仰")
	var h1 := EnemyFx.hurt_pose(EnemyFx.HURT_MS + 1.0)
	check(float(h1.lean) == 0.0 and float(h1.sx) == 1.0, "後仰 180 毫秒後回正")
	var d0 := EnemyFx.doll_death(0.0)
	check(not d0.done and float(d0.alpha) == 1.0, "草偶剛倒時看得見")
	# Sprint 3 第二輪（美術總監 A4）：不再往後倒 79°、不沉進地面——後仰不超過 0.15 弧度、腳底不低於地面
	for t in range(0, int(EnemyFx.DOLL_DEATH_MS) + 1, 10):
		var d := EnemyFx.doll_death(float(t))
		check(absf(float(d.lean)) <= 0.15 and not d.has("rot"), "草偶倒地 %d 毫秒後仰 %.2f ≤ 0.15" % [t, float(d.lean)])
		check(float(d.sink) <= 0.0, "草偶倒地 %d 毫秒腳底不低於地面" % t)
		check(float(d.sx) == 1.0 and float(d.sy) == 1.0, "草偶倒地 %d 毫秒不壓扁" % t)
	check(EnemyFx.doll_death(EnemyFx.DOLL_DEATH_MS).done, "草偶倒地動畫會播完")
	var m := EnemyFx.moth_death(EnemyFx.MOTH_DEATH_MS * 0.5)
	check(float(m.drop) > 20.0 and float(m.spin) > 1.0, "提燈蛾打轉往下掉")
	check(EnemyFx.moth_death(EnemyFx.MOTH_DEATH_MS).done, "提燈蛾墜落會播完")
	# Sprint 3 第二輪（美術總監 A1）：之前這裡鎖住「壓扁到 0.9 以下、變暗到 0.6 以下」，正是要拿掉的效果。
	# 改成：先停住再晃，倒下全程等比、不轉、最暗 ≥ 0.72，播完
	var b0 := EnemyFx.boss_fall(60.0)
	var b1 := EnemyFx.boss_fall(300.0)
	var b2 := EnemyFx.boss_fall(EnemyFx.BOSS_FALL_MS)
	check(float(b0.shake) == 0.0 and absf(float(b1.shake)) > 0.0 and not b1.done, "頭目先停住（頓幀）再晃")
	check(float(b2.sx) == float(b2.sy) and float(b2.rot) == 0.0 and b2.done, "頭目倒下等比、不轉，會播完")
	var grey := EnemyFx.boss_fall_tint(Color.WHITE, float(b2.grey))
	check(minf(grey.r, minf(grey.g, grey.b)) >= 0.72, "頭目倒下最暗 ≥ 0.72（%s）" % grey)
	var bits := EnemyFx.debris(3, 8, 900.0, 100.0, 150.0, 1000.0)
	check(bits.size() == 8, "碎屑數量對")
	for bit in bits:
		check(float(bit.pos.y) <= 0.0, "碎屑不會掉到地面以下")


func _test_safe_ground() -> void:
	var ground := [{"from": 0, "to": 900}, {"from": 1040, "to": 2620}, {"from": 3220, "to": 6400}]
	var blocks := [{"x": 1600, "width": 60}]
	var sands := [{"from": 4600, "to": 4950, "deep": true}]
	# 站過霧中平台（坑上）再掉下去，要回到坑邊的地面，不是坑上
	var x := Traversal.safe_ground_x(2750.0, ground, blocks, sands)
	check(x <= 2550.0 or x >= 3290.0, "霧中平台上掉下去不會被放回坑上：%s" % x)
	check(Traversal.safe_ground_x(880.0, ground, blocks, sands) <= 830.0, "坑邊往裡退")
	check(Traversal.safe_ground_x(500.0, ground, blocks, sands) == 500.0, "安全的地方不動")
	var b := Traversal.safe_ground_x(1630.0, ground, blocks, sands)
	check(b <= 1530.0 or b >= 1730.0, "不會放進石塊裡")
	var q := Traversal.safe_ground_x(4700.0, ground, blocks, sands)
	check(q <= 4530.0 or q >= 5020.0, "不會放進深流沙")
	# 七夜的燈臺和起點都站得住
	for i in Night.count():
		Night.load_night(i)
		for stand in Night.LAMP_STANDS:
			var sx := Traversal.safe_ground_x(float(stand.x), Night.GROUND_SEGMENTS, Night.BLOCKS, Night.QUICKSAND)
			check(absf(sx - float(stand.x)) < 400.0, "第 %d 夜燈臺附近有地面" % (i + 1))
	Night.load_night(0)


func _test_lighting() -> void:
	check(Lighting.lantern_exposure(Vector2.ZERO, []) == 1.0, "沒有點亮的燈臺時提燈全亮")
	check(is_equal_approx(Lighting.lantern_exposure(Vector2.ZERO, [Vector2.ZERO]), Lighting.MIN_LANTERN), "站在燈臺下提燈收到最小")
	check(Lighting.lantern_exposure(Vector2.ZERO, [Vector2(1000, 0)]) == 1.0, "離燈臺很遠不受影響")
	check(Lighting.LAMP_ENERGY + 0.9 * Lighting.MIN_LANTERN <= 1.2, "燈臺加提燈在燈下不超過 1.2 倍")


## 兩個區間的距離（重疊時是負的）
func _gap(a: Vector2, b: Vector2) -> float:
	return maxf(b.x - a.y, a.x - b.y)


## 點到區間的距離（在區間裡是 0）
func _dist(p: float, iv: Vector2) -> float:
	if p >= iv.x and p <= iv.y:
		return 0.0
	return minf(absf(p - iv.x), absf(p - iv.y))


func _overlaps(a: Vector2, b: Vector2) -> bool:
	return a.x < b.y and b.x < a.y


## 區間整個在同一段地面上（slack：可以超出兩端多少）
func _on_one_segment(iv: Vector2, slack: float = 0.0) -> bool:
	for seg in Night.GROUND_SEGMENTS:
		if iv.x >= float(seg.from) - slack and iv.y <= float(seg.to) + slack:
			return true
	return false


## 這一夜的地面組美術（燈柱、棧板），第一夜是霧林
func _night_art_meta(i: int) -> Dictionary:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/environment/forest/forest.json"))
	var dir := NightLevel.ground_set_dir(i)
	if dir != "":
		var extra: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + NightLevel.GROUND_SETS[i] + ".json"))
		for key in extra:
			meta[key] = extra[key]
	return meta


## 設計部交接單（docs/studio/handoffs/sprint1-design.md）第四節的七條規則，七夜都檢查。
## 區間：[名字, 左右 Vector2, 頂端 y]
func _test_seven_nights_layout() -> void:
	for i in Night.count():
		Night.load_night(i)
		var n := i + 1
		var meta := _night_art_meta(i)
		var lamp_meta: Dictionary = meta.lamp_lit
		var plank: Dictionary = meta.plank_mid
		var k := NightLevel.LAMP_ART_SCALE
		var props: Array = []   # 村莊道具和村民
		if i == 0:
			var pieces := PropScatter.read_set("res://assets/environment/props/village", "prop")
			for spot in Village.LAYOUT:
				var tex: Texture2D = pieces[spot[1]]
				var w := float(tex.get_width()) * float(spot[2]) / float(tex.get_height())
				props.append([String(spot[1]), Vector2(float(spot[0]) - w / 2.0, float(spot[0]) + w / 2.0), Night.GROUND_TOP + 6.0 - float(spot[2])])
		var story := Dialogue.story_for(i)
		var talks: Dictionary = story.get("talks", {})
		for id in talks:
			var talk: Dictionary = talks[id]
			if talk.has("x"):
				check(Traversal.segment_at(float(talk.x), Night.GROUND_SEGMENTS) >= 0, "第 %d 夜對話點 %s 在地面上" % [n, id])
		# 劇本裡站在關卡上的人（第一夜：每段對話一位；第三夜起：npcs 表）。還沒有自己的圖時量暫代的那張
		var cast_spans: Array = []
		for spot in Dialogue.cast_spots(story):
			var own := "res://assets/npc/%s.webp" % String(spot.id)
			var path := own if ResourceLoader.exists(own) else "res://assets/npc/%s.webp" % String(spot.art)
			check(ResourceLoader.exists(path), "第 %d 夜 %s 有站姿圖（或暫代）" % [n, spot.id])
			if not ResourceLoader.exists(path):
				continue
			var tex: Texture2D = load(path)
			var h := float(spot.h)
			var w := float(tex.get_width()) * h / float(tex.get_height())
			var cx := float(spot.x)
			props.append(["村民 " + String(spot.id), Vector2(cx - w / 2.0, cx + w / 2.0), Night.GROUND_TOP - h])
			cast_spans.append(["村民 " + String(spot.id), cx])
		# 七罪 v1 6.2：npcs 表的人（站位）離敵人巡邏範圍（home_left–home_right）至少 150（打 NPC 的防誤打要分得開）
		if story.get("npcs", {}) is Dictionary and not story.get("npcs", {}).is_empty():
			for e in Night.ENEMY_SPAWNS:
				for cs in cast_spans:
					var hd := _dist(float(cs[1]), Vector2(float(e.home_left), float(e.home_right)))
					check(hd >= 150.0, "第 %d 夜 %s 離敵人 %d 的巡邏至少 150（%.1f）" % [n, cs[0], int(e.x), hd])
		var lamps: Array = []
		for stand in Night.LAMP_STANDS:
			var x := float(stand.x)
			lamps.append(["燈臺 " + String(stand.id), Vector2(x - float(lamp_meta.base_x) * k, x + (float(lamp_meta.w) - float(lamp_meta.base_x)) * k), Night.GROUND_TOP + 4.0 - float(lamp_meta.base_y) * k, x])
		var thorns: Array = []
		var thorn_hurt: Array = []
		for row in Night.THORN_ROWS:
			thorns.append(["荊棘 %d" % int(row.x), Vector2(float(row.x), float(row.x) + float(row.width))])
			thorn_hurt.append(Vector2(float(row.x) - 10.0, float(row.x) + float(row.width) + 10.0))
		var enemies: Array = []
		for e in Night.ENEMY_SPAWNS:
			var s := float(e.scale)
			enemies.append(["敵人 %d" % int(e.x), Vector2(float(e.x) - 35.0 * s, float(e.x) + 35.0 * s), e])
		var blocks: Array = []
		for b in Night.BLOCKS:
			blocks.append(["石塊 %d" % int(b.x), Vector2(float(b.x), float(b.x) + float(b.width))])
		var deep: Array = []
		for q in Night.QUICKSAND:
			if q.deep:
				deep.append(Vector2(float(q.from), float(q.to)))
		# 1. 40 px 間距
		var items: Array = []
		for group in [props, lamps, thorns, enemies, blocks]:
			for it in group:
				items.append([it[0], it[1]])
		for a in items.size():
			for b in range(a + 1, items.size()):
				var g := _gap(items[a][1], items[b][1])
				check(g >= 40.0, "第 %d 夜 %s 和 %s 至少隔 40（%.1f）" % [n, items[a][0], items[b][0], g])
		# 1b. 燈臺（亮、暗兩張圖都算）和頭目場地左邊的石柱至少隔 40（QA3-03：第二、七夜原本壓在石柱上）
		var pillar_base := FxArt.anchor("arena_pillar", "base_center").x
		var pillar_w := float(FxArt.meta("arena_pillar").get("w", 0))
		check(pillar_w > 0.0, "第 %d 夜讀得到石柱尺寸" % n)
		var pillar_at := NightLevel.pillar_x()
		var pillar := Vector2(pillar_at - pillar_base * NightLevel.PILLAR_SCALE, pillar_at + (pillar_w - pillar_base) * NightLevel.PILLAR_SCALE)
		for stand in Night.LAMP_STANDS:
			for lamp_key in ["lamp_lit", "lamp_unlit"]:
				var lm: Dictionary = meta[lamp_key]
				var sx := float(stand.x)
				var span := Vector2(sx - float(lm.base_x) * k, sx + (float(lm.w) - float(lm.base_x)) * k)
				var pg := _gap(span, pillar)
				check(pg >= 40.0, "第 %d 夜燈臺 %s（%s）和場地石柱至少隔 40（%.1f）" % [n, stand.id, lamp_key, pg])
		# 2. 燈臺和起點 ±80 沒有荊棘、敵人、提燈蛾、深流沙
		var points: Array = [["起點", Night.HERO_START_X]]
		for l in lamps:
			points.append([l[0], l[3]])
		for pt in points:
			var px: float = pt[1]
			for iv in thorn_hurt:
				check(_dist(px, iv) >= 80.0, "第 %d 夜 %s ±80 沒有荊棘" % [n, pt[0]])
			for e in enemies:
				check(_dist(px, e[1]) >= 80.0, "第 %d 夜 %s ±80 沒有%s出生" % [n, pt[0], e[0]])
			for m in Night.MOTH_SPAWNS:
				check(_dist(px, Vector2(m.x - 18.0, m.x + 18.0)) >= 80.0, "第 %d 夜 %s ±80 沒有提燈蛾" % [n, pt[0]])
			for iv in deep:
				check(_dist(px, iv) >= 80.0, "第 %d 夜 %s ±80 沒有深流沙" % [n, pt[0]])
		# 3. 敵人出生點；4. 巡邏範圍
		for e in enemies:
			var d: Dictionary = e[2]
			var s := float(d.scale)
			var body: Vector2 = e[1]
			check(_on_one_segment(body), "第 %d 夜 %s 生在地面上" % [n, e[0]])
			var bad: Array = deep + thorn_hurt
			for l in lamps:
				bad.append(l[1])
			for b in blocks:
				bad.append(b[1])
			for iv in bad:
				check(not _overlaps(body, iv), "第 %d 夜 %s 不生在流沙、荊棘、燈臺、石塊上" % [n, e[0]])
			check(float(d.home_left) <= float(d.x) and float(d.x) <= float(d.home_right), "第 %d 夜 %s 出生點在巡邏範圍裡" % [n, e[0]])
			check(_on_one_segment(Vector2(float(d.home_left) - 35.0 * s, float(d.home_right) + 35.0 * s)), "第 %d 夜 %s 巡邏不走到坑上" % [n, e[0]])
			var reach := Vector2(float(d.home_left) - 40.0 - 35.0 * s, float(d.home_right) + 40.0 + 35.0 * s)
			for p in props:
				check(_gap(reach, p[1]) >= 40.0, "第 %d 夜 %s 巡邏離 %s 至少 40" % [n, e[0], p[0]])
			for b in blocks:
				check(not _overlaps(Vector2(float(d.home_left) - 40.0, float(d.home_right) + 40.0), b[1]), "第 %d 夜 %s 巡邏不碰石塊" % [n, e[0]])
			check(reach.y < Night.ARENA_LEFT - 30.0, "第 %d 夜 %s 巡邏不進頭目區" % [n, e[0]])
			for pt in points:
				check(_dist(pt[1], reach) >= 80.0, "第 %d 夜 %s 巡邏離%s至少 80" % [n, e[0], pt[0]])
		# 5. 站在地面上
		for l in lamps:
			check(_on_one_segment(l[1]), "第 %d 夜 %s 整個在地面上" % [n, l[0]])
			for q in Night.QUICKSAND:
				check(not _overlaps(l[1], Vector2(float(q.from), float(q.to))), "第 %d 夜 %s 不在流沙上" % [n, l[0]])
			check(l[3] < Night.ARENA_LEFT, "第 %d 夜 %s 在頭目區外" % [n, l[0]])
			var sx := Traversal.safe_ground_x(l[3], Night.GROUND_SEGMENTS, Night.BLOCKS, Night.QUICKSAND, 70.0, Night.THORN_ROWS)
			check(sx == l[3], "第 %d 夜 %s 的重生點就是燈臺（得到 %s）" % [n, l[0], sx])
		for t in thorns:
			check(_on_one_segment(t[1]), "第 %d 夜 %s 整個在地面上" % [n, t[0]])
		for p in props:
			check(_on_one_segment(p[1], 25.0), "第 %d 夜 %s 站在地面上" % [n, p[0]])
		# 6. 不在棧板下
		var under: Array = props + lamps
		for ledge in Night.LEDGES:
			var bottom := float(ledge.y) + (float(plank.h) - float(plank.surface_y)) * NightLevel.LEDGE_ART_SCALE
			var span := Vector2(float(ledge.x), float(ledge.x) + float(ledge.width))
			for p in under:
				if float(p[2]) < bottom:
					check(_gap(span, p[1]) >= 40.0, "第 %d 夜 %s 不在棧板 %d 底下" % [n, p[0], int(ledge.x)])
	Night.load_night(0)


func _test_fx_art() -> void:
	var keys := ["fall_rock", "rock_chips", "mist_wave", "slam_crack", "gold_orb", "impact_dust", "star_spark", "straw_scraps",
		"night_shell", "ground_warn", "hit_spark", "moth_dust", "thorns_down", "thorns_up", "stone_gate", "stone_gate_lit", "arena_pillar",
		"rock_shadow_1", "rock_shadow_2", "rock_shadow_3", "terrain_sand_1", "terrain_sand_2", "terrain_sand_3",
		"terrain_ripple_1", "terrain_ripple_2", "terrain_ripple_3",
		"gate_desert", "gate_desert_lit", "gate_sandgate", "gate_sandgate_lit", "gate_well", "gate_well_lit", "gate_library", "gate_library_lit"]
	var mip_checked := 0
	for key in keys:
		check(FxArt.has(key), "載得到 %s" % key)
		var tex := FxArt.texture(key)
		if tex == null:
			continue
		var m := FxArt.meta(key)
		check(tex.get_width() == int(m.w) and tex.get_height() == int(m.h), "%s 尺寸和 json 一樣" % key)
		var img := tex.get_image()
		# 無頭模式的算圖器可能拿不到圖素，拿不到就不檢查（截圖那一步才看得到）
		if img != null and not img.is_empty():
			mip_checked += 1
			check(img.has_mipmaps(), "%s 有 mipmap（縮很小不會閃）" % key)
	print("    （檢查了 %d 張圖的 mipmap）" % mip_checked)
	check(FxArt.fit_scale(1.7) == 1.0 and FxArt.fit_scale(0.3) == 0.3, "顯示縮放不超過 1 倍")
	check(FxArt.display_size("stone_gate", 2.0) == Vector2(960, 964), "放大的要求被夾回原尺寸")
	check(FxArt.anchor("gold_orb", "hot_spot") == Vector2(349, 105), "錨點讀 json")
	check(FxArt.anchor("rock_chips", "沒有的欄位") == Vector2(202, 138), "沒有的欄位用圖中心")


func _test_level_art() -> void:
	for i in Night.count():
		Night.load_night(i)
		for row in Night.THORN_ROWS:
			var k := NightLevel.thorn_scale(float(row.width))
			check(k > 0.0 and k <= 1.0, "第 %d 夜荊棘不放大" % (i + 1))
			near(1004.0 * k, float(row.width), "第 %d 夜荊棘圖案寬度等於荊棘列" % (i + 1), 0.5)
		var gx := NightLevel.gate_center_x(Night.STONE_GATE_X, Night.WIDTH)
		check(gx <= Night.STONE_GATE_X, "第 %d 夜石門不往右移" % (i + 1))
		check(NightLevel.gate_art_span(Night.STONE_GATE_X, Night.WIDTH).y <= Night.WIDTH + 0.01, "第 %d 夜石門右邊門柱不被畫面右緣切掉" % (i + 1))
		var pm := FxArt.meta("arena_pillar")
		var pillar_inner := NightLevel.pillar_x() + (float(pm.inner_edge_x) - FxArt.anchor("arena_pillar", "base_center").x) * NightLevel.PILLAR_SCALE
		near(pillar_inner, Night.ARENA_LEFT + 10.0, "第 %d 夜石柱內側對齊競技場牆" % (i + 1), 0.5)
	Night.load_night(0)
	check(NightLevel.lamp_breath_alpha(0.0) >= 0.35 and NightLevel.lamp_breath_alpha(800.0) <= 0.85, "呼吸光在 0.35 到 0.85 之間")


func _test_boss_hurt_back() -> void:
	for face: float in [1.0, -1.0]:
		var o := StoneGate.hurt_offset(0.0, face)
		check(float(o.x) * face < 0.0, "面向 %s 時被打往後退（得到 %s）" % [face, o.x])
		check(float(o.rot) * face < 0.0, "面向 %s 時被打往後仰（得到 %s）" % [face, o.rot])
		var done := StoneGate.hurt_offset(EnemyFx.HURT_MS + 1.0, face)
		check(float(done.x) == 0.0 and float(done.rot) == 0.0, "受擊後回正")
	var marks := StoneGate.charge_marks(0.0, -700.0)
	check(marks.size() >= 2 and marks.size() <= 6, "衝撞預警 2 到 6 張")
	check(marks.all(func(x): return x <= 0.0 and x >= -700.0), "預警都在衝撞路線上")
	check(StoneGate.charge_marks(0.0, 40.0).size() == 2, "很短也至少兩張")


func _test_starfire_light() -> void:
	check(Lighting.starfire_energy(Vector2(5000, 0), [], Vector2.ZERO) == Lighting.STARFIRE_ENERGY, "遠離其他光時是原本的亮度")
	check(Lighting.starfire_energy(Vector2.ZERO, [Vector2.ZERO], Vector2(9000, 0)) <= Lighting.STARFIRE_ENERGY * Lighting.MIN_STARFIRE + 0.001, "在點亮的燈臺旁收小")
	check(Lighting.starfire_energy(Vector2.ZERO, [], Vector2.ZERO) <= Lighting.STARFIRE_ENERGY * Lighting.MIN_STARFIRE + 0.001, "剛射出時在提燈旁收小")
	# 燈臺＋收小的提燈＋收小的星火疊在一起，不超過 1.2 倍
	check(Lighting.LAMP_ENERGY + 0.9 * Lighting.MIN_LANTERN + Lighting.STARFIRE_ENERGY * Lighting.MIN_STARFIRE <= 1.35, "三盞光疊在一起不爆白")
	var c := Lighting.STARFIRE_COLOR
	check(c.r > c.g and c.g > c.b and c.b < 0.5, "星火光色偏琥珀，不是青白")


## 掉坑：每一夜的每個坑，從左邊起跳掉下去回左邊、從右邊回右邊；霧中平台上掉下去也一樣
func _test_pit_same_side() -> void:
	for i in Night.count():
		Night.load_night(i)
		var segs := Night.GROUND_SEGMENTS
		for j in range(segs.size() - 1):
			var left: Dictionary = segs[j]
			var right: Dictionary = segs[j + 1]
			var pit := "第 %d 夜 %d–%d 的坑" % [i + 1, int(left.to), int(right.from)]
			for take_off in [float(left.to) - 5.0, float(left.to) - 150.0]:
				var x := Traversal.safe_ground_x(take_off, segs, Night.BLOCKS, Night.QUICKSAND, 70.0, Night.THORN_ROWS, true)
				check(x >= float(left.from) and x <= float(left.to), "%s：從左邊起跳回左邊（得到 %s）" % [pit, x])
			for take_off in [float(right.from) + 5.0, float(right.from) + 150.0]:
				var x := Traversal.safe_ground_x(take_off, segs, Night.BLOCKS, Night.QUICKSAND, 70.0, Night.THORN_ROWS, true)
				check(x >= float(right.from) and x <= float(right.to), "%s：從右邊起跳回右邊（得到 %s）" % [pit, x])
		# 站在霧中平台、棧板上時不算「地面」，掉坑回的是最後踩過的地面那一側
		for platform in Night.VEILED_PLATFORMS + Night.LEDGES:
			check(not Traversal.on_ground(Vector2(float(platform.x) + 10.0, float(platform.y)), segs, Night.GROUND_TOP), "第 %d 夜平台 %d 不算地面" % [i + 1, int(platform.x)])
	# 第一夜霧中平台：從左邊走上去、在 2750 掉下去，要回到坑左邊；舊的「離最近」會放到右邊
	Night.load_night(0)
	var back := Traversal.safe_ground_x(2600.0, Night.GROUND_SEGMENTS, Night.BLOCKS, Night.QUICKSAND, 70.0, Night.THORN_ROWS, true)
	check(back <= 2620.0, "第一夜霧中平台掉下去回左邊（得到 %s）" % back)
	var from_right := Traversal.safe_ground_x(3230.0, Night.GROUND_SEGMENTS, Night.BLOCKS, Night.QUICKSAND, 70.0, Night.THORN_ROWS, true)
	check(from_right >= 3220.0, "第一夜從右邊起跳回右邊（得到 %s）" % from_right)
	check(Traversal.on_ground(Vector2(500, 600), Night.GROUND_SEGMENTS, 600.0), "站在地面上")
	check(not Traversal.on_ground(Vector2(2700, 600), Night.GROUND_SEGMENTS, 600.0), "坑上不算地面")


## 重生點：七夜的燈臺和起點就是重生點；荊棘上的點會被推出荊棘的傷害範圍；深流沙吞下去後回到走進來那一側的安全地面
func _test_respawn_avoids_hazards() -> void:
	for i in Night.count():
		Night.load_night(i)
		var segs := Night.GROUND_SEGMENTS
		var spots: Array = [Night.HERO_START_X]
		for stand in Night.LAMP_STANDS:
			spots.append(float(stand.x))
		for x in spots:
			var sx := Traversal.safe_ground_x(x, segs, Night.BLOCKS, Night.QUICKSAND, 70.0, Night.THORN_ROWS)
			check(sx == x, "第 %d 夜 %s 的重生點不被推開（得到 %s）" % [i + 1, x, sx])
		for row in Night.THORN_ROWS:
			for x in [float(row.x) + 5.0, float(row.x) + float(row.width) / 2.0, float(row.x) + float(row.width) + 5.0]:
				var sx := Traversal.safe_ground_x(x, segs, Night.BLOCKS, Night.QUICKSAND, 70.0, Night.THORN_ROWS)
				check(sx < float(row.x) - 10.0 or sx > float(row.x) + float(row.width) + 10.0, "第 %d 夜荊棘 %d 上的點被推出傷害範圍（得到 %s）" % [i + 1, int(row.x), sx])
		for zone in Night.QUICKSAND:
			if not zone.deep:
				continue
			# entered 是走進流沙前最後站穩的 x（track_footing 的 safe，在流沙外面）
			for entered in [float(zone.from) - 20.0, float(zone.to) + 20.0]:
				var sx := Traversal.safe_ground_x(Traversal.sink_exit_x(zone, entered), segs, Night.BLOCKS, Night.QUICKSAND, 70.0, Night.THORN_ROWS)
				check(sx < float(zone.from) or sx > float(zone.to), "第 %d 夜深流沙吞下去後不在流沙裡（得到 %s）" % [i + 1, sx])
				var same_side := sx < float(zone.from) if entered < float(zone.from) else sx > float(zone.to)
				check(same_side, "第 %d 夜深流沙回到走進來那一側（從 %s 進去，得到 %s）" % [i + 1, entered, sx])
				for row in Night.THORN_ROWS:
					check(sx < float(row.x) - 10.0 or sx > float(row.x) + float(row.width) + 10.0, "第 %d 夜深流沙吞下去後不在荊棘上" % (i + 1))
	Night.load_night(0)
	var zone := {"from": 1400.0, "to": 1900.0, "deep": true}
	check(Traversal.sink_exit_x(zone, 1370.0) < 1400.0, "從左邊走進流沙，回左邊")
	check(Traversal.sink_exit_x(zone, 1930.0) > 1900.0, "從右邊走進流沙，回右邊")


func _test_boss_outro() -> void:
	check(BossOutro.victory_night(0, 7) == 1 and BossOutro.victory_night(5, 7) == 6 and BossOutro.victory_night(6, 7) == 0, "勝利存下一夜，第七夜存回第一夜")
	check(not BossOutro.falling(-1.0, 1000.0), "還沒打倒不算崩落")
	check(BossOutro.falling(1000.0, 1000.0) and BossOutro.falling(1000.0, 1000.0 + EnemyFx.BOSS_FALL_MS - 1.0), "崩落 1.8 秒內")
	check(not BossOutro.falling(1000.0, 1000.0 + EnemyFx.BOSS_FALL_MS), "1.8 秒後結束")
	check(BossOutro.protects_player(1000.0, 1500.0) and not BossOutro.protects_player(-1.0, 1500.0), "崩落中主角不受傷，戰鬥中照常")
	check(BossOutro.camera_left(false, 1000.0, 1500.0, 5120.0) == 5120, "崩落中鏡頭左邊界鎖在競技場")
	check(BossOutro.camera_left(true, -1.0, 1500.0, 5120.0) == 5120, "頭目戰中鎖住")
	check(BossOutro.camera_left(false, 1000.0, 1000.0 + EnemyFx.BOSS_FALL_MS + 1.0, 5120.0) == 0, "崩落完放開")
	# 倒下當下存檔：還沒播完崩落、還沒進結尾對話就關遊戲，讀檔留在本夜、頭目已打倒（QA P0、P1）
	var path := "user://test_victory.json"
	Story.reset()
	check(BossOutro.save_victory(0, Night.count(), path), "倒下當下寫得進存檔")
	Story.reset()
	check(SaveGame.load_save(path) == 0, "讀回來還是第一夜（要先走完結尾）")
	check(Story.has(BossOutro.boss_down_flag(0)) and not Story.has("night_01_done"), "記下頭目已打倒，還沒記完成")
	SaveGame.erase(path)
	Story.reset()
	Personality.reset()
	Journey.abilities = []


func _reset_journey() -> void:
	Story.reset()
	Personality.reset()
	Journey.abilities = []


## QA 回歸 1：七夜逐一在頭目倒下時存勝利，讀檔後本夜能力在存檔裡（之前要到結局才給，P0 卡關）
func _test_victory_saves_ability() -> void:
	var path := "user://test_victory_each.json"
	for i in Night.count():
		Night.load_night(i)
		_reset_journey()
		Journey.start_at(i)
		var reward := BossOutro.reward_of(i)
		check(BossOutro.save_victory(i, Night.count(), path), "第 %d 夜勝利寫得進去" % (i + 1))
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		check(raw is Dictionary and int(raw.night) == i, "第 %d 夜存檔留在本夜" % (i + 1))
		if reward != "":
			check(raw is Dictionary and (raw.abilities as Array).has(reward), "第 %d 夜存檔裡有本夜能力 %s" % [i + 1, reward])
		_reset_journey()
		check(SaveGame.load_save(path) == i, "第 %d 夜讀回本夜" % (i + 1))
		if reward != "":
			check(Journey.has(reward), "第 %d 夜讀檔後有 %s" % [i + 1, reward])
		for before in Journey.abilities_before(i):
			check(Journey.has(before), "第 %d 夜讀檔後前面幾夜的 %s 也在" % [i + 1, before])
		check(BossOutro.pending_outro(i), "第 %d 夜讀檔後要接結尾" % (i + 1))
		# 走完結尾才存成下一夜
		check(BossOutro.save_finished(i, Night.count(), path), "第 %d 夜結尾存得進去" % (i + 1))
		_reset_journey()
		var next := SaveGame.load_save(path)
		if i == Night.count() - 1:
			# 第七夜走完：存檔清掉，下次開遊戲從第一夜重新開始（和按 Space 一樣）
			check(next == -1, "第七夜走完存檔清空（得到 %s）" % next)
		else:
			check(next == BossOutro.victory_night(i, Night.count()), "第 %d 夜走完存成下一夜（得到 %s）" % [i + 1, next])
		check(not BossOutro.pending_outro(i), "第 %d 夜走完不再接結尾" % (i + 1))
		if reward != "":
			check(Journey.has(reward), "第 %d 夜走完後能力還在" % (i + 1))
	SaveGame.erase(path)
	Night.load_night(0)
	_reset_journey()


## QA 回歸 5：打倒頭目後讀檔，主角回頭目區、不生成頭目，接著播結尾對話；第一夜莫倫的選擇在選完時才寫入
func _test_outro_resume() -> void:
	var path := "user://test_outro.json"
	Night.load_night(0)
	_reset_journey()
	Story.set_flag("night_01_comforted_arong")
	check(BossOutro.resume_plan(0).outro == false, "還沒打倒頭目照常開始")
	BossOutro.save_victory(0, Night.count(), path)
	_reset_journey()
	check(SaveGame.load_save(path) == 0, "讀回第一夜")
	var plan := BossOutro.resume_plan(0)
	check(plan.outro and not plan.spawn_boss, "接結尾、不生成頭目")
	var x := float(plan.x)
	check(x > Night.ARENA_GATE_X and x < Night.ARENA_RIGHT, "主角放回頭目區（得到 %s）" % x)
	check(Traversal.safe_ground_x(x, Night.GROUND_SEGMENTS, Night.BLOCKS, Night.QUICKSAND, 70.0, Night.THORN_ROWS) == x, "站得住")
	check(Story.has("night_01_comforted_arong"), "之前的旗標還在")
	var story := Dialogue.story_for(0)
	var talk := BossOutro.outro_talk(story)
	check(talk == "finale", "第一夜接莫倫那段（得到 %s）" % talk)
	check(BossOutro.outro_talk(Dialogue.story_for(1)) == "", "沒有劇情的夜晚直接結算")
	# 選擇之前：旗標和人格都還沒寫
	var d := Dialogue.new(talk, story.talks[talk])
	d.start()
	var guard := 0
	while not d.is_done() and d.choices().is_empty() and guard < 20:
		d.advance()
		guard += 1
	check(not d.choices().is_empty(), "走到莫倫的選擇")
	check(not Story.has("night_01_keeper_spared"), "選之前沒有選擇旗標")
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(raw is Dictionary and not (raw.story as Dictionary).has("night_01_keeper_spared"), "存檔裡也沒有")
	var before := Personality.to_dict()
	d.choose(0)
	check(Story.has("night_01_keeper_spared") and Story.has("night_01_nightmare_transfer_stopped"), "選完才寫旗標")
	check(Personality.to_dict() != before, "選完才寫人格分數")
	BossOutro.save_finished(0, Night.count(), path)
	_reset_journey()
	check(SaveGame.load_save(path) == 1, "走完結尾存成第二夜")
	check(Story.has("night_01_keeper_spared") and Story.has("night_01_done"), "選擇和完成都存了")
	check(not BossOutro.resume_plan(0).outro, "之後不再接結尾")
	SaveGame.erase(path)
	_reset_journey()


## 舊存檔：之前勝利一倒下就存成下一夜、能力沒給（P0）。讀到第 N 夜時補上前面幾夜的能力
func _test_old_save_compat() -> void:
	_reset_journey()
	var night := SaveGame.apply({"version": 1, "night": 3, "checkpoint_x": -1, "abilities": ["mistStep"], "story": {"night_03_done": true}, "personality": {}})
	check(night == 3, "讀回第四夜")
	for id in ["mistStep", "sandWalk", "puppetThrust"]:
		check(Journey.has(id), "補上 %s" % id)
	check(not Journey.has("paperKite"), "第四夜自己的能力不會先給")
	check(not BossOutro.pending_outro(3), "舊存檔不會誤接結尾")
	_reset_journey()


## 霧中平台右段：last_safe_x 在右邊（坑上），last_ground_x 在左段。掉坑要回到左段。
## pit_return_x 改用 safe_x（舊寫法）的話會回到右段，這條會失敗（QA：#1 舊測試抓不到）
func _test_pit_uses_ground_x() -> void:
	Night.load_night(0)
	var segs := Night.GROUND_SEGMENTS
	var right_plank: Dictionary = Night.VEILED_PLATFORMS[Night.VEILED_PLATFORMS.size() - 1]
	var on_plank := Vector2(float(right_plank.x) + float(right_plank.width) - 20.0, float(right_plank.y))
	# 從左段走上去：先站在左段 2500，再站上最右邊那片霧中平台
	var f := Traversal.track_footing(0.0, 0.0, Vector2(2500, Night.GROUND_TOP), true, 0.0, segs, Night.GROUND_TOP, Night.QUICKSAND)
	f = Traversal.track_footing(f.safe, f.ground, on_plank, true, 0.0, segs, Night.GROUND_TOP, Night.QUICKSAND)
	check(f.safe == on_plank.x and f.ground == 2500.0, "平台上 safe 跟著走、ground 留在左段（safe %s、ground %s）" % [f.safe, f.ground])
	var mid := (float(segs[1].to) + float(segs[2].from)) / 2.0
	check(f.safe > mid, "last_safe_x 在坑的右半邊（%s）" % f.safe)
	var back := Traversal.pit_return_x(f.safe, f.ground, segs, Night.BLOCKS, Night.QUICKSAND, Night.THORN_ROWS)
	check(back >= float(segs[1].from) and back <= float(segs[1].to), "掉下去回左段（得到 %s）" % back)
	# 對照：用 safe_x 會被放到右段，所以上面那條換回 last_safe_x 就會失敗
	var wrong := Traversal.safe_ground_x(f.safe, segs, Night.BLOCKS, Night.QUICKSAND, 70.0, Night.THORN_ROWS, true)
	check(wrong >= float(segs[2].from), "（對照）用 last_safe_x 會回到右段：%s" % wrong)
	# 從右段走上去：回右段
	var g := Traversal.track_footing(0.0, 0.0, Vector2(3400, Night.GROUND_TOP), true, 0.0, segs, Night.GROUND_TOP, Night.QUICKSAND)
	var left_plank: Dictionary = Night.VEILED_PLATFORMS[0]
	g = Traversal.track_footing(g.safe, g.ground, Vector2(float(left_plank.x) + 10.0, float(left_plank.y)), true, 0.0, segs, Night.GROUND_TOP, Night.QUICKSAND)
	var back2 := Traversal.pit_return_x(g.safe, g.ground, segs, Night.BLOCKS, Night.QUICKSAND, Night.THORN_ROWS)
	check(back2 >= float(segs[2].from), "從右段上去、在左邊平台掉下去回右段（得到 %s）" % back2)
	# 空中不更新
	var air := Traversal.track_footing(1.0, 2.0, Vector2(2700, 400), false, 0.0, segs, Night.GROUND_TOP, Night.QUICKSAND)
	check(air.safe == 1.0 and air.ground == 2.0, "空中不更新")


## 深流沙：從左邊空中閃避跳進去、落在中線右邊，被吞下去要回左邊（之前用中線判斷會送到對岸）
func _test_quicksand_entry_side() -> void:
	for i in Night.count():
		Night.load_night(i)
		for zone in Night.QUICKSAND:
			if not zone.deep:
				continue
			var from := float(zone.from)
			var to := float(zone.to)
			var mid := (from + to) / 2.0
			var segs := Night.GROUND_SEGMENTS
			# 從左邊：最後站穩在流沙左邊外面，跳進去落在過了中線的地方
			var f := Traversal.track_footing(0.0, 0.0, Vector2(from - 30.0, Night.GROUND_TOP), true, 0.0, segs, Night.GROUND_TOP, Night.QUICKSAND)
			f = Traversal.track_footing(f.safe, f.ground, Vector2(mid + 60.0, Night.GROUND_TOP), true, 0.0, segs, Night.GROUND_TOP, Night.QUICKSAND)
			check(f.safe == from - 30.0, "第 %d 夜落進流沙不更新 safe（得到 %s）" % [i + 1, f.safe])
			var out := Traversal.safe_ground_x(Traversal.sink_exit_x(zone, f.safe), segs, Night.BLOCKS, Night.QUICKSAND, 70.0, Night.THORN_ROWS)
			check(out < from, "第 %d 夜從左邊跳過中線，回左邊（得到 %s）" % [i + 1, out])
			# 從右邊：落在中線左邊，回右邊
			var g := Traversal.track_footing(0.0, 0.0, Vector2(to + 30.0, Night.GROUND_TOP), true, 0.0, segs, Night.GROUND_TOP, Night.QUICKSAND)
			g = Traversal.track_footing(g.safe, g.ground, Vector2(mid - 60.0, Night.GROUND_TOP), true, 0.0, segs, Night.GROUND_TOP, Night.QUICKSAND)
			var out2 := Traversal.safe_ground_x(Traversal.sink_exit_x(zone, g.safe), segs, Night.BLOCKS, Night.QUICKSAND, 70.0, Night.THORN_ROWS)
			check(out2 > to, "第 %d 夜從右邊跳過中線，回右邊（得到 %s）" % [i + 1, out2])
	Night.load_night(0)
	# 下陷中也不更新
	var sinking := Traversal.track_footing(5.0, 6.0, Vector2(100, 600), true, 3.0, [{"from": 0, "to": 900}], 600.0, [])
	check(sinking.safe == 5.0 and sinking.ground == 6.0, "下陷中不更新")


## QA 回歸 4：七夜頭目站在 boss_x 待機時，受擊框和石門圖案（扣掉透明邊）相距至少 40 px（設計部改了 boss_x）
func _test_boss_clear_of_gate() -> void:
	for i in Night.count():
		Night.load_night(i)
		var boss := StoneGate.idle_hurt_span(i, Night.BOSS_X)
		var gate := NightLevel.gate_art_span(Night.STONE_GATE_X, Night.WIDTH)
		# 第五夜井門比較窄（圖案寬約 386），門寬下限從 400 改 340
		check(gate.y - gate.x > 340.0, "第 %d 夜石門圖案寬度合理（%s）" % [i + 1, gate])
		check(gate.x - boss.y >= 40.0, "第 %d 夜頭目受擊框右緣 %s 離石門圖案左緣 %s 至少 40" % [i + 1, boss.y, gate.x])
		check(boss.x > Night.ARENA_LEFT, "第 %d 夜頭目在頭目區裡" % (i + 1))
	Night.load_night(0)
	near(NightLevel.gate_art_span(6250.0, 6400.0).x, 5944.0, "第一夜石門圖案左緣 5944（設計部量的）", 0.5)


func _test_dialogue_layout() -> void:
	var meta := DialogueBox.panel_meta()
	for key in ["dialogue_panel", "portrait_ring", "star_charm", "choice_highlight"]:
		var path := "res://assets/ui/panels/%s.webp" % key
		check(ResourceLoader.exists(path) and meta.has(key), "對話框素材 %s" % key)
		if not ResourceLoader.exists(path):
			continue
		var tex: Texture2D = load(path)
		check(tex.get_width() == int(meta[key].w) and tex.get_height() == int(meta[key].h), "%s 尺寸和 panels.json 一樣" % key)
		var img := tex.get_image()
		if img != null and not img.is_empty():
			check(img.has_mipmaps(), "%s 有 mipmap" % key)
	var pm: Dictionary = meta.get("dialogue_panel", {})
	var vitals := Rect2(0, 0, 490, 130)
	var skills := Hud.skill_bar_rect()
	for n in 5:
		var lay := DialogueBox.layout(n)
		var frame: Rect2 = lay.frame
		check(Rect2(0, 0, 1280, 720).encloses(frame), "%d 個選項：面板在畫面裡" % n)
		check(not frame.intersects(vitals), "%d 個選項：面板不蓋左上的生命和燈火" % n)
		var text: Rect2 = lay.text
		check(frame.encloses(text), "%d 個選項：文字區在框裡" % n)
		check(text.has_point(lay.name) and text.has_point(lay.line), "%d 個選項：名字和台詞在文字區" % n)
		check(text.encloses(lay.ring.grow(-20.0)) or frame.encloses(lay.ring), "%d 個選項：頭像框在面板裡" % n)
		for row in lay.rows:
			check(row > text.position.y and row < text.end.y, "%d 個選項：選項列在文字區" % n)
			var bar := DialogueBox.choice_bar(float(row))
			check(bar.size.x <= 692.0, "高亮條不放大（寬 %s）" % bar.size.x)
		if n <= 2:
			check(lay.panel.position.y + lay.panel.size.y <= 720.0, "面板底邊在畫面裡")
		if not pm.is_empty():
			var cells := DialogueBox.five_slice_cells(pm, lay.panel, DialogueBox.PANEL_K)
			check(cells.size() == 15, "五段式 15 格")
			var right := 0.0
			var bottom := 0.0
			for ci in cells.size():
				var cell: Dictionary = cells[ci]
				right = maxf(right, cell.dest.end.x)
				bottom = maxf(bottom, cell.dest.end.y)
				var col := ci % 5
				var row := int(ci / 5.0)
				# 角、正中裝飾、上下兩排：照 k 等比例，不變形
				if col % 2 == 0:
					near(cell.dest.size.x, cell.src.size.x * DialogueBox.PANEL_K, "五段式固定欄不變形", 0.01)
				if row != 1:
					near(cell.dest.size.y, cell.src.size.y * DialogueBox.PANEL_K, "五段式固定列不變形", 0.01)
				if col % 2 == 1:
					check(cell.dest.size.x <= cell.src.size.x, "可拉欄不放大（%s → %s）" % [cell.src.size.x, cell.dest.size.x])
			near(right, lay.panel.end.x, "五段式寬度剛好", 0.01)
			near(bottom, lay.panel.end.y, "五段式高度剛好", 0.01)
	# 台詞兩三行時選項往下讓、面板往上長，台詞最後一行不壓到第一個選項（之前第二行壓到選項）
	for n in [1, 2, 3, 4]:
		for lines in [1, 2, 3]:
			var lay := DialogueBox.layout(n, lines)
			var last_line_bottom: float = lay.line.y + (lines - 1) * DialogueBox.LINE_H + 8.0
			check(float(lay.rows[0]) - 14.0 >= last_line_bottom, "%d 個選項、台詞 %d 行：選項不壓台詞" % [n, lines])
			check(float(lay.rows[n - 1]) + 17.0 <= lay.text.end.y, "%d 個選項、台詞 %d 行：最後一列在文字區" % [n, lines])
			near(lay.panel.end.y, DialogueBox.PANEL_BASE.end.y, "面板底邊不動", 0.01)
			check(lay.frame.position.y >= 130.0, "面板不頂到左上 HUD")
	# 技能欄在面板範圍裡，所以對話時隱藏（Hud.dialogue_open），面板不往上移（往上會蓋到主角）
	check(skills.intersects(DialogueBox.layout(0).frame), "（對照）技能欄和面板同一區，對話時要隱藏")
	# 字幕不壓主角、頭目名字不壓提示（美術總監 P2）
	near(360.0 + (Night.GROUND_TOP - 420.0) * 1.2, Hud.HERO_FEET_SCREEN_MAX, "主角腳底在畫面上最低 576")
	# 沒有頭目時字幕、提示、橫幅各一行（頭目戰見 _test_boss_fight_text_row）
	var rows := Hud.text_rows(false)
	var sub := Vector2(float(rows.dialogue), float(rows.dialogue) + Hud.DIALOGUE_SIZE * Hud.LINE_HEIGHT_K)
	var hint := Vector2(float(rows.hint), float(rows.hint) + Hud.HINT_SIZE * Hud.LINE_HEIGHT_K)
	check(sub.x >= Hud.HERO_FEET_SCREEN_MAX + 4.0, "字幕在主角腳底下面")
	check(sub.y <= hint.x or hint.y <= sub.x, "字幕和提示不重疊")
	check(hint.x >= float(rows.banner) + Hud.BANNER_SIZE * Hud.LINE_HEIGHT_K, "提示不蓋橫幅")


func _test_art_director_fixes() -> void:
	var g := NightLevel.GATE_TINT
	check(g.get_luminance() <= 0.5 and g.b > g.r, "石門壓暗到約 0.48 並偏冷（%s）" % g)
	var f := HitFlash.FLASH_COLOR
	check(f.r >= f.g and f.g >= f.b and f.b >= 0.75, "受擊閃是暖白，不是正紅（%s）" % f)
	near(HitFlash.amount(1000.0, 1000.0 + HitFlash.MS), HitFlash.PEAK, "剛被打最亮")
	check(HitFlash.amount(1090.0, 1090.0) == 0.0 and HitFlash.amount(2000.0, 1090.0) == 0.0, "閃完回原色")
	check(HitFlash.PEAK < 1.0, "不整隻變成純色")
	check(HitFlash.material() is ShaderMaterial, "閃光材質建得出來")
	# 崩落：腳底一直貼著地面（之前沉進地面約 45 px）。
	# Sprint 3 第二輪（美術總監 A1）：之前這裡要求「崩落還是會傾斜」，整張圖轉 7° 就是總監截圖的斜切；
	# 改成倒下全程 rotation == 0、sx == sy、腳底不低於地面（lift ≥ 0，只會抬起再落下）
	for mode in [EnemyFx.FALL_SINGLE, EnemyFx.FALL_POSE, EnemyFx.FALL_ART]:
		for t in [0.0, 400.0, 900.0, 1400.0, EnemyFx.BOSS_FALL_MS, 3000.0]:
			var fall := EnemyFx.boss_fall(t, mode)
			check(not fall.has("sink") and not fall.has("dim"), "崩落不再往下沉、不再乘暗")
			check(float(fall.rot) == 0.0, "%s 崩落 %s 毫秒不旋轉" % [mode, t])
			check(float(fall.sx) == 1.0 and float(fall.sy) == 1.0, "%s 崩落 %s 毫秒等比" % [mode, t])
			check(float(fall.lift) >= 0.0, "%s 崩落 %s 毫秒腳底不低於地面" % [mode, t])
	var gate_src := FileAccess.get_file_as_string("res://scripts/boss/stone_gate.gd")
	check(gate_src != "" and not gate_src.contains("tilt_lift") and not gate_src.contains("fall.dim"), "石門守像不再斜抬、不再乘暗")
	var m := StoneGate.MIST_TINT
	check(m.b > m.r and StoneGate.MIST_ALPHA <= 0.6, "霧波偏冷、半透明，和白貓分開")


func _test_terrain_art() -> void:
	for key in ["star_spark", "rock_chips", "impact_dust"]:
		check(FxArt.has(key), "載得到 %s" % key)
	check(NightLevel.hook_glow_scale(true) > NightLevel.hook_glow_scale(false), "拉墨鉤時光暈變大")
	check(NightLevel.hook_glow_alpha(false, 0.0) < NightLevel.hook_glow_alpha(true, 0.0), "拉墨鉤時光暈變亮")
	check(NightLevel.hook_glow_scale(true) <= 1.0, "光暈不放大")
	_check_sprint2_terrain()


## Sprint 3 程式部第三輪 B：Sprint 2 新圖接進遊戲（美術總監 sprint3-art-round2 第一部分）
func _check_sprint2_terrain() -> void:
	var m := NightLevel.read_mech_meta()
	# 裂牆、蓮花石台：整張圖畫一次，不放大；裂牆圖案高等於牆高、本體置中；蓮花石台縱橫差不超過 7%、頂面對齊碰撞頂
	for i in Night.count():
		Night.load_night(i)
		for b in Night.BLOCKS:
			var rect := Rect2(float(b.x), NightLevel.G - float(b.height), float(b.width), float(b.height))
			var key: String = "crack_wall_tall" if b.breakable else "lotus_block_tall"
			var lay := NightLevel.block_layout(m[key], b.breakable, rect)
			var src: Rect2 = lay.src
			var dst: Rect2 = lay.dst
			var sx := dst.size.x / src.size.x
			var sy := dst.size.y / src.size.y
			check(sx <= 1.0 and sy <= 1.0, "第 %d 夜 %s 不放大（%.2f, %.2f）" % [i + 1, key, sx, sy])
			check(absf(sy / sx - 1.0) <= NightLevel.BLOCK_STRETCH_MAX + 0.001, "第 %d 夜 %s 縱橫差不超過 7%%（%.3f）" % [i + 1, key, sy / sx])
			near(dst.position.y, rect.position.y, "第 %d 夜 %s 頂對齊碰撞頂" % [i + 1, key], 0.5)
			near(dst.end.y, rect.end.y, "第 %d 夜 %s 底對齊地面" % [i + 1, key], 0.5)
			check(Rect2(0, 0, float(m[key].w), float(m[key].h)).encloses(src), "第 %d 夜 %s 取的範圍在圖裡" % [i + 1, key])
			if b.breakable:
				var body: Array = m[key].body_x
				var body_w := (float(body[1]) - float(body[0])) * sy
				check(body_w >= rect.size.x and body_w <= rect.size.x + 16.0, "第 %d 夜裂牆本體寬 %.1f 約等於碰撞寬 %s" % [i + 1, body_w, rect.size.x])
				near(dst.position.x + (float(body[0]) + float(body[1])) / 2.0 * sx, rect.get_center().x, "第 %d 夜裂牆本體置中" % (i + 1), 0.5)
		# 墨池：水寬等於池寬、水面在 G+18、池底大約在池深；不放大
		for pool in Night.POOLS:
			var lay := NightLevel.pool_layout(m.ink_pool, float(pool.from), float(pool.to))
			var k := float(lay.k)
			check(k <= 1.0, "第 %d 夜墨池不放大" % (i + 1))
			near(lay.pos.x + float(m.ink_pool.water_x[0]) * k, float(pool.from), "第 %d 夜墨池左岸內緣對齊池邊" % (i + 1), 0.5)
			near(lay.pos.x + float(m.ink_pool.water_x[1]) * k, float(pool.to), "第 %d 夜墨池右岸內緣對齊池邊" % (i + 1), 0.5)
			near(lay.pos.y + float(m.ink_pool.surface_y) * k, NightLevel.G + 18.0, "第 %d 夜水面在 G+18" % (i + 1), 0.5)
			var depth := (float(m.ink_pool.floor_y) - float(m.ink_pool.surface_y)) * k
			check(depth >= float(pool.depth) - 20.0 and depth <= float(pool.depth) + 20.0, "第 %d 夜墨池看起來的深度 %.0f 約等於池深 %s" % [i + 1, depth, pool.depth])
			# 兩岸不壓到燈臺、荊棘、石塊（物件至少隔 40）
			var span := NightLevel.pool_art_span(m.ink_pool, float(pool.from), float(pool.to))
			for stand in Night.LAMP_STANDS:
				check(_gap(span, Vector2(float(stand.x) - 70.0, float(stand.x) + 70.0)) >= 40.0, "第 %d 夜墨池岸離燈臺 %s 至少 40" % [i + 1, stand.id])
			for row in Night.THORN_ROWS:
				check(_gap(span, Vector2(float(row.x), float(row.x) + float(row.width))) >= 40.0, "第 %d 夜墨池岸離荊棘至少 40" % (i + 1))
			for b in Night.BLOCKS:
				check(_gap(span, Vector2(float(b.x), float(b.x) + float(b.width))) >= 40.0, "第 %d 夜墨池岸離石塊至少 40" % (i + 1))
		# 墨鉤：鏈子＋鉤不插進地面
		for hook in Night.HOOKS:
			var hl := NightLevel.hook_layout(m, float(hook.y))
			check(float(hl.bottom) <= NightLevel.G - NightLevel.HOOK_GROUND_GAP + 0.01, "第 %d 夜墨鉤底 %.0f 在地面上方" % [i + 1, hl.bottom])
			check(float(hl.bottom) - float(hook.y) >= 120.0, "第 %d 夜墨鉤有垂下的鏈和鉤（%.0f px）" % [i + 1, float(hl.bottom) - float(hook.y)])
		# 流沙：不放大、沙帶不壓扁到 52 px 以下、圖蓋滿流沙區
		for zone in Night.QUICKSAND:
			var w := float(zone.to) - float(zone.from)
			var lay := NightLevel.quicksand_layout(m.quicksand_wide, float(zone.from), w)
			var k := float(lay.k)
			check(k <= 1.0, "第 %d 夜流沙不放大" % (i + 1))
			var band_h := 2.0 * (float(m.quicksand_wide.mid_y) - float(m.quicksand_wide.top_y)) * k
			check(band_h >= NightLevel.QUICKSAND_MIN_BAND - 0.01, "第 %d 夜流沙沙帶高 %.0f 不小於 52" % [i + 1, band_h])
			var band: Array = m.quicksand_wide.band_x
			check(lay.pos.x + float(band[0]) * k <= float(zone.from) and lay.pos.x + float(band[1]) * k >= float(zone.to), "第 %d 夜流沙圖蓋滿流沙區" % (i + 1))
		# 各夜的門：第二、三、五、六夜用自己的門，第四、七夜（退回重畫）用第一夜石門；未亮／發亮同尺寸同錨點；圖案高約 458；壓暗
		var gkey := NightLevel.gate_key(i)
		var want: String = NightLevel.GATE_ART.get(i, "stone_gate")
		check(gkey == want, "第 %d 夜的門是 %s（得到 %s）" % [i + 1, want, gkey])
		var gm := FxArt.meta(gkey)
		var lm := FxArt.meta(gkey + "_lit")
		check(int(gm.w) == int(lm.w) and int(gm.h) == int(lm.h) and FxArt.anchor(gkey, "base_center") == FxArt.anchor(gkey + "_lit", "base_center"), "第 %d 夜門的兩格同尺寸同錨點" % (i + 1))
		var gk := NightLevel.gate_scale(gkey)
		check(gk <= 1.0, "第 %d 夜門不放大" % (i + 1))
		if gkey != "stone_gate":
			var pattern := (float(gm.ground_y) - float(gm.top_y)) * gk
			check(absf(pattern - 458.0) <= 6.0, "第 %d 夜門圖案高 %.0f 約 458" % [i + 1, pattern])
		check(NightLevel.gate_tint(gkey).get_luminance() <= 0.5, "第 %d 夜門壓暗（%s）" % [i + 1, NightLevel.gate_tint(gkey)])
	Night.load_night(0)
	# 落石陰影：由小到大三格、預備一開始 alpha 就有 0.8 以上
	check(StoneGate.rock_shadow_key(0.0) == "rock_shadow_1" and StoneGate.rock_shadow_key(0.5) == "rock_shadow_2" and StoneGate.rock_shadow_key(1.0) == "rock_shadow_3", "落石陰影由小到大")
	check(FxArt.meta("rock_shadow_1").w < FxArt.meta("rock_shadow_2").w and FxArt.meta("rock_shadow_2").w < FxArt.meta("rock_shadow_3").w, "陰影圖一格比一格大")
	check(StoneGate.rock_shadow_alpha(0.0) >= 0.5 and StoneGate.rock_shadow_alpha(1.0) <= 1.0, "陰影不透明度 0.5 以上")
	# 疊兩層後最大那格中心的不透明度要夠看得到（單層 0.63 在暗地面上只差十幾灰階）
	var core := 1.0 - pow(1.0 - float(FxArt.meta("rock_shadow_3").max_alpha) * StoneGate.rock_shadow_alpha(1.0), StoneGate.ROCK_SHADOW_LAYERS)
	check(core >= 0.8 and StoneGate.ROCK_SHADOW_SQUASH > 0.5 and StoneGate.ROCK_SHADOW_SQUASH <= 1.0 and StoneGate.ROCK_SHADOW_SCALE <= 1.0, "落石陰影疊層後夠濃（%.2f）、壓扁合理" % core)
	# 不准程式幾何圖形：關卡和頭目的畫圖程式裡沒有 draw_rect／draw_line／draw_circle／draw_polygon
	for path in ["res://scripts/level/night_level.gd", "res://scripts/boss/stone_gate.gd"]:
		var src := FileAccess.get_file_as_string(path)
		for fn in ["draw_rect(", "draw_line(", "draw_circle(", "draw_polygon(", "draw_colored_polygon("]:
			check(not src.contains(fn), "%s 不用 %s" % [path.get_file(), fn])


## QA 複驗 P2：頭目戰提示放上方 y 196 時壓在頭目頭上。改成提示、橫幅、字幕共用技能欄上方那一行，一次只顯示一個；
## 頭目戰鏡頭 y 固定，地面一直在畫面 576，頭目和主角都在這一行上面
func _test_boss_fight_text_row() -> void:
	var rows := Hud.text_rows(true)
	var name_band := Hud.boss_name_band()
	var skills := Hud.skill_bar_rect()
	var sizes := {"dialogue": Hud.DIALOGUE_SIZE, "hint": Hud.HINT_SIZE, "banner": Hud.BANNER_BOSS_SIZE}
	for key in sizes:
		var y := float(rows[key])
		var band := Vector2(y, y + float(sizes[key]) * Hud.LINE_HEIGHT_K)
		check(band.x >= Hud.HERO_FEET_SCREEN_MAX + 4.0, "頭目戰 %s 在主角和頭目的腳底下面（%s）" % [key, band.x])
		check(band.y <= name_band.x, "頭目戰 %s 不壓頭目名字（%s > %s）" % [key, band.y, name_band.x])
		check(not Rect2(80, band.x, 1120, band.y - band.x).intersects(skills), "頭目戰 %s 在技能欄上方" % key)
		check(y > 300.0, "頭目戰 %s 不在畫面上方（之前提示在 196）" % key)
	# 同一行一次只顯示一個：橫幅＞提示＞字幕
	check(Hud.ground_row_pick(true, true, true) == "banner", "三個都有時先顯示橫幅")
	check(Hud.ground_row_pick(false, true, true) == "hint", "沒有橫幅時先顯示提示")
	check(Hud.ground_row_pick(false, false, true) == "line", "只剩字幕")
	check(Hud.ground_row_pick(false, false, false) == "", "都沒有就空著")
	# 鏡頭：頭目戰 y 固定 420，主角跳多高地面都在畫面 576；平常照舊跟著主角
	for py in [598.0, 480.0, 360.0, 200.0]:
		var cy := BossOutro.camera_y(true, py)
		near(360.0 + (Night.GROUND_TOP - cy) * 1.2, Hud.HERO_FEET_SCREEN_MAX, "頭目戰主角在 y %s 時地面還在畫面 576" % py)
		check(360.0 + (py - cy) * 1.2 <= Hud.HERO_FEET_SCREEN_MAX, "頭目戰主角的腳不會低於 576")
	near(BossOutro.camera_y(false, 598.0), 420.0, "平常站在地面鏡頭 420")
	near(BossOutro.camera_y(false, 400.0), 310.0, "平常跳高鏡頭跟上去")


## QA 複驗 P2：對話框蓋住主角下半身。主角在畫面下半部時面板放上方（框離上緣約 24），否則放下方；
## 那一邊還是會壓到主角、另一邊不會就換邊。頭像框、選項跟著面板。P3：讀檔接結尾的 Backspace 小字在對話框另一邊
func _test_dialogue_placement() -> void:
	var screen := Rect2(0, 0, 1280, 720)
	# 主角腳底的世界座標 → 畫面：站在地面（鏡頭 420）腳底在 576
	var ground := DialogueBox.hero_screen_rect(Vector2(1000, Night.GROUND_TOP), Vector2(1000, 420), 1.2)
	near(ground.end.y, Hud.HERO_FEET_SCREEN_MAX, "站在地面的主角腳底在畫面 576")
	check(DialogueBox.prefer_top(ground), "主角在畫面下半部：面板放上方")
	# 站在高台上（鏡頭跟上去 360）：腳底在畫面 468
	var raised := DialogueBox.hero_screen_rect(Vector2(1000, 450), Vector2(1000, 360), 1.2)
	near(raised.end.y, 468.0, "站在高台的主角腳底在畫面 468")
	var high := DialogueBox.hero_screen_rect(Vector2(1000, 200), Vector2(1000, 300), 1.2)
	check(not DialogueBox.prefer_top(high), "主角在畫面上半部：面板放下方")
	check(not DialogueBox.prefer_top(Rect2()), "不知道主角在哪：照舊放下方")
	for hero: Rect2 in [ground, raised, high]:
		for n in 5:
			for lines in [1, 2, 3]:
				var t := DialogueBox.resolve_top(hero, n, lines)
				var lay := DialogueBox.layout(n, lines, DialogueBox.LINE_H, t)
				var frame: Rect2 = lay.frame
				check(screen.encloses(frame), "主角 %s、%d 個選項、%d 行：面板在畫面裡" % [hero.end.y, n, lines])
				var other: Rect2 = DialogueBox.layout(n, lines, DialogueBox.LINE_H, not t).frame
				check(not frame.intersects(hero) or other.intersects(hero), "主角 %s、%d 個選項、%d 行：有不壓主角的一邊就放那邊" % [hero.end.y, n, lines])
				# 站在地面（最常見）兩三個選項以內一定不壓主角
				if hero == ground and n <= 3:
					check(not frame.intersects(hero), "站在地面、%d 個選項、%d 行：面板不蓋主角" % [n, lines])
				if t:
					near(frame.position.y, DialogueBox.TOP_FRAME_Y, "放上方時框離上緣 24", 0.01)
				# 頭像框、名字、台詞、選項都跟著面板
				check(frame.encloses(lay.ring.grow(-20.0)) and lay.ring.position.y > frame.position.y, "頭像框跟著面板")
				check(lay.text.has_point(lay.name) and lay.text.has_point(lay.line), "名字和台詞跟著面板")
				for row in lay.rows:
					check(float(row) > lay.text.position.y and float(row) < lay.text.end.y, "選項跟著面板")
				var corner := Hud.corner_rect(true, t)
				check(screen.encloses(corner), "角落小字在畫面裡")
				check(not corner.intersects(frame), "角落小字不被對話框蓋住（%d 個選項，上方 %s）" % [n, t])
				check(not corner.intersects(hero), "角落小字不壓主角")
	# 面板放上方會經過左上的生命和燈火，所以這時 HUD 收起它們（Hud.dialogue_top）
	check(DialogueBox.layout(0, 1, DialogueBox.LINE_H, true).frame.intersects(Rect2(0, 0, 420, 130)), "（對照）上方面板和左上 HUD 同一區，要收起來")
	var bottom_corner := Hud.corner_rect(false, false)
	check(bottom_corner.position.y >= Hud.HERO_FEET_SCREEN_MAX + 4.0, "沒有對話時角落小字在地面帶")
	check(not bottom_corner.intersects(Hud.skill_bar_rect()), "角落小字不壓技能欄")
	near(Hud.corner_alpha(0.0, 0.0, 4000.0), 0.0, "淡入前看不到")
	near(Hud.corner_alpha(2000.0, 0.0, 4000.0), 1.0, "中間全亮")
	near(Hud.corner_alpha(4000.0, 0.0, 4000.0), 0.0, "4 秒後消失")
	check(Hud.corner_alpha(3700.0, 0.0, 4000.0) < 0.5, "最後淡出")


## QA 複驗 P2：第七夜打完不按 Space 就關遊戲，重開是第一夜但旗標和人格分數還在。改成顯示最終畫面那一刻就清空
func _test_final_night_reset() -> void:
	var path := "user://test_final_reset.json"
	var last := Night.count() - 1
	Night.load_night(last)
	_reset_journey()
	Journey.start_at(last)
	Story.set_flag("night_01_keeper_spared")
	Story.set_flag("night_01_talked_arong")
	Personality.apply({"ei": 2, "tf": -1})
	check(not Story.to_dict().is_empty() and Personality.to_dict() != _fresh_personality(), "（對照）通關前有旗標和人格分數")
	BossOutro.save_victory(last, Night.count(), path)
	check(SaveGame.exists(path), "（對照）頭目倒下時有存檔")
	check(BossOutro.save_finished(last, Night.count(), path), "第七夜結算成功")
	check(not SaveGame.exists(path), "第七夜結算後存檔清掉（下次開遊戲從第一夜開始）")
	check(Story.to_dict().is_empty(), "故事旗標清空（村民和莫倫的對話會再出現）")
	check(Personality.to_dict() == _fresh_personality(), "人格分數歸零（結尾再選不會重複加分）")
	check(Journey.abilities.is_empty(), "能力歸零")
	var after_finish := SaveGame.snapshot(0)
	# 按 Space 走的路（Night.load_night(0)＋new_journey）結果一樣
	Journey.start_at(last)
	Story.set_flag("night_07_done")
	Personality.apply({"sn": 1})
	SaveGame.save(0, path)
	BossOutro.new_journey(path)
	check(SaveGame.snapshot(0) == after_finish, "和按 Space 重來的狀態一樣")
	check(not SaveGame.exists(path), "按 Space 也清掉存檔")
	# 其他夜晚照舊：存成下一夜、旗標留著
	Night.load_night(2)
	_reset_journey()
	Story.set_flag("night_01_keeper_spared")
	BossOutro.save_finished(2, Night.count(), path)
	_reset_journey()
	check(SaveGame.load_save(path) == 3 and Story.has("night_01_keeper_spared"), "第三夜結算照舊存成第四夜、旗標還在")
	SaveGame.erase(path)
	Night.load_night(0)
	_reset_journey()


func _fresh_personality() -> Dictionary:
	var keep_scores := Personality.scores.duplicate()
	var keep_current := Personality.current
	var keep_pending := Personality.pending
	var keep_pe := Personality.pending_events
	var keep_events := Personality.events
	Personality.reset()
	var fresh := Personality.to_dict()
	Personality.scores = keep_scores
	Personality.current = keep_current
	Personality.pending = keep_pending
	Personality.pending_events = keep_pe
	Personality.events = keep_events
	return fresh


## QA 複驗 P3：受擊閃光 0.6 讓淺色頭目整隻洗白；第七夜字幕壓在淺色欄杆上看不清楚
func _test_flash_and_subtitle_backing() -> void:
	check(HitFlash.PEAK >= 0.3 and HitFlash.PEAK <= 0.4, "受擊閃光峰值約 0.35（%s）" % HitFlash.PEAK)
	# 淺色頭目（亮度 0.8）閃最亮時離暖白還有一段，不會整隻變成一片白
	var light := 0.8
	check(lerpf(light, HitFlash.FLASH_COLOR.b, HitFlash.PEAK) < 0.82 and lerpf(0.4, 1.0, HitFlash.PEAK) > 0.55, "淺色不洗白、深色還看得出閃")
	check(Hud.SUBTITLE_BACKING_NIGHTS.has(7), "第七夜字幕有底")
	check(ResourceLoader.exists("res://assets/ui/panels/dialogue_panel.webp"), "底用對話框面板圖")
	# 石板約 0.245 亮、透明度 0.87；疊在第七夜淺色欄杆（約 0.67）上要明顯壓暗（第一版只有 0.6 透明度、不壓暗，截圖看不出來）
	var a := Hud.BACKING_ALPHA * 0.87
	var over_light := lerpf(0.67, 0.245 * Hud.BACKING_TINT.get_luminance(), a)
	check(over_light < 0.35, "淺色欄杆上的底夠暗（%s）" % over_light)
	var meta: Dictionary = DialogueBox.panel_meta().get("dialogue_panel", {})
	var slate := Rect2(150, 104, 1400, 262)
	if meta.has("text_area"):
		var ta: Array = meta.text_area
		slate = Rect2(float(ta[0]), float(ta[1]), float(ta[2]), float(ta[3]))
	var name_band := Hud.boss_name_band()
	for w in [120.0, 400.0, 700.0, 1120.0]:
		var dest := Hud.subtitle_backing_rect(w)
		var src := Hud.subtitle_backing_src(dest)
		check(dest.size.x >= w, "底比字寬（%s）" % w)
		check(Rect2(0, 0, 1280, 720).encloses(dest), "底在畫面裡")
		check(dest.position.y >= Hud.HERO_FEET_SCREEN_MAX - 2.0, "底不壓主角的腳（%s）" % dest.position.y)
		check(dest.end.y <= name_band.x + 2.0, "底不壓頭目名字（%s）" % dest.end.y)
		check(slate.grow(1.0).encloses(src), "只取石板中間，不帶到藤葉框（%s）" % src)
		var kx := dest.size.x / src.size.x
		var ky := dest.size.y / src.size.y
		check(kx <= 1.001 and ky <= 1.001, "不放大（%s, %s）" % [kx, ky])
		near(kx, ky, "等比例，不變形", 0.01)
		# 切成淡邊格子：剛好鋪滿、中間最濃、最外圈很淡、每格取圖不放大
		var cells := Hud.backing_cells(dest, src)
		var area := 0.0
		var top_a := 0.0
		var edge_a := 1.0
		for cell in cells:
			var cd: Rect2 = cell.dest
			var cs: Rect2 = cell.src
			area += cd.get_area()
			check(dest.grow(0.01).encloses(cd), "格子在底的範圍裡")
			check(slate.grow(1.0).encloses(cs), "格子取圖在石板裡")
			check(cd.size.x <= cs.size.x + 0.01 and cd.size.y <= cs.size.y + 0.01, "格子不放大")
			top_a = maxf(top_a, float(cell.a))
			if is_equal_approx(cd.position.x, dest.position.x) or is_equal_approx(cd.position.y, dest.position.y):
				edge_a = minf(edge_a, float(cell.a))
		near(area, dest.get_area(), "格子剛好鋪滿", 1.0)
		near(top_a, 1.0, "中間最濃")
		check(edge_a < 0.2, "最外圈淡掉（%s）" % edge_a)
	# 沒有頭目時提示那一行（626）的底不蓋左下技能欄
	var hint_y := float(Hud.text_rows(false).hint)
	for w in [300.0, 900.0, 1120.0]:
		check(not Hud.subtitle_backing_rect(w, hint_y, Hud.HINT_SIZE).intersects(Hud.skill_bar_rect()), "提示的底不蓋技能欄（%s）" % w)


## QA 複驗 P2：稻草人血條是 draw_rect。改成 bar_short 框＋框上橫桿染色當填色
func _test_doll_health_bar() -> void:
	check(ResourceLoader.exists(StrawDoll.BAR_ART), "血條圖在")
	var src_code := FileAccess.get_file_as_string("res://scripts/enemies/straw_doll.gd")
	check(src_code.find("draw_rect(") < 0, "稻草人不再用 draw_rect")
	var h := 150.0
	for ratio in [1.0, 0.6, 0.25, 0.0]:
		var parts := StrawDoll.health_bar_parts(h, ratio)
		var fills := parts.filter(func(p): return p.color != Color.WHITE)
		check(parts.size() == 3 + fills.size(), "框三段＋填色")
		var frame_h := 0.0
		for part in parts:
			var d: Rect2 = part.dest
			var sr: Rect2 = part.src
			check(Rect2(0, 0, 395, 36).encloses(sr), "取圖範圍在圖裡")
			# 世界座標再乘鏡頭 1.2 也不放大
			check(d.size.x * 1.2 <= sr.size.x + 0.01 and d.size.y * 1.2 <= sr.size.y + 0.01, "血條不放大（%s ← %s）" % [d, sr])
			if part.color == Color.WHITE:
				frame_h = d.size.y
		if ratio > 0.0:
			check(fills.size() == 1, "有血就有填色")
			var f: Rect2 = fills[0].dest
			near(f.size.x, StrawDoll.BAR_W * ratio, "填色長度照血量")
			check(f.position.y >= -h - 17.0 and f.end.y <= -h - 16.0 + StrawDoll.BAR_H + 0.01, "填色在兩條橫桿中間")
		else:
			check(fills.is_empty(), "沒血不畫填色")
		check(frame_h > 0.0 and frame_h < 24.0, "框高度小（%s）" % frame_h)


## Issue #19：HUD 的生命條、燈火條、頭目血條、刻度、徽章光、冷卻遮罩原本是程式畫的幾何圖形，全部改成美術圖
func _test_hud_art_only() -> void:
	# 介面腳本裡沒有畫幾何圖形的呼叫
	var banned := ["draw_rect(", "draw_line(", "draw_circle(", "draw_polygon(", "draw_colored_polygon(", "draw_arc(", "draw_polyline(", "draw_multiline("]
	var files := DirAccess.get_files_at("res://scripts/ui")
	check(files.has("hud.gd") and files.has("dialogue_box.gd"), "介面腳本都在")
	for f in files:
		if not f.ends_with(".gd"):
			continue
		var code := FileAccess.get_file_as_string("res://scripts/ui/" + f)
		for word: String in banned:
			check(code.find(word) < 0, "%s 沒有 %s" % [f, word])
	var frames: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Hud.UI_DIR + "frames.json"))
	var boss := Hud.boss_bar_rect()
	# 生命條和燈火條都取 bar_long 的上橫桿（同一個框、同一套端飾）
	var bars := [["bar_long", Hud.HEALTH_BAR, []], ["bar_long", Hud.ENERGY_BAR, Hud.ENERGY_TICKS], ["boss_frame", boss, Hud.BOSS_TICKS]]
	for bar: Array in bars:
		var key: String = bar[0]
		var r: Rect2 = bar[1]
		var ticks: Array = bar[2]
		var art: Dictionary = Hud.BAR_ART[key]
		var rail := Rect2(float(art.straight[0]), float(art.rail[0]), float(art.straight[1]) - float(art.straight[0]), float(art.rail[1]))
		# 填色長度照數值，每段 1 倍取圖（不放大），只取橫桿直段
		for value in [1.0, 0.73, 0.5, 0.21, 0.05, 0.0]:
			var parts := Hud.fill_parts(key, r, 0.0, value, ticks)
			if value <= 0.0:
				check(parts.is_empty(), "%s 數值 0 不畫填色" % key)
				continue
			var row0 := 0.0
			var lo := INF
			var hi := -INF
			var col_h := 0.0
			for part in parts:
				var d: Rect2 = part.dest
				var sr: Rect2 = part.src
				check(rail.grow(0.01).encloses(sr), "%s 填色取圖在橫桿直段裡（%s）" % [key, sr])
				check(absf(d.size.x - sr.size.x) < 0.01 and absf(d.size.y - sr.size.y) < 0.01, "%s 填色 1 倍不放大（%s ← %s）" % [key, d, sr])
				check(r.grow(0.01).encloses(d), "%s 填色在條裡" % key)
				for t: float in ticks:
					var tx := r.position.x + r.size.x * t
					check(not (d.position.x < tx - 0.5 and d.end.x > tx + 0.5), "%s 刻度 %s 那裡斷開" % [key, t])
				if int(part.row) == 0:
					row0 += d.size.x
				if is_equal_approx(d.position.x, r.position.x):
					col_h += d.size.y
				lo = minf(lo, d.position.x)
				hi = maxf(hi, d.end.x)
			var gaps := 0.0
			for t: float in ticks:
				if t < value:
					gaps += Hud.TICK_GAP
			near(lo, r.position.x, "%s 填色從左端開始" % key)
			near(hi, r.position.x + r.size.x * value, "%s 填色右端照數值 %s" % [key, value], 0.05)
			near(row0, r.size.x * value - gaps, "%s 填色長度照數值 %s" % [key, value], 0.05)
			near(col_h, r.size.y, "%s 填色上下疊滿條高" % key)
		# 延遲白條只畫 value 到 trail 那一段
		var trail := Hud.fill_parts(key, r, 0.4, 0.55, [])
		var t_lo := INF
		var t_hi := -INF
		for part in trail:
			t_lo = minf(t_lo, part.dest.position.x)
			t_hi = maxf(t_hi, part.dest.end.x)
		near(t_lo, r.position.x + r.size.x * 0.4, "%s 白條起點" % key, 0.05)
		near(t_hi, r.position.x + r.size.x * 0.55, "%s 白條終點" % key, 0.05)
	# 框：倍率 ≤ 1、等比例、取圖在圖裡、各段接起來沒有空隙。左上整組只有一個框（bar_long 套在 VITALS_GAP）
	var extents := {}
	var frame_cases := [["vitals", "bar_long", Hud.vitals_frame_parts(frames.bar_long), Hud.VITALS_GAP], ["boss_frame", "boss_frame", Hud.frame_parts("boss_frame", frames.boss_frame, boss.grow(2.0)), boss]]
	for fc: Array in frame_cases:
		var name: String = fc[0]
		var key: String = fc[1]
		var fparts: Array = fc[2]
		var r: Rect2 = fc[3]
		var meta: Dictionary = frames[key]
		var img := Rect2(0, 0, float(meta.w), float(meta.h))
		var box := Rect2()
		var xs: Array = []
		for part in fparts:
			var d: Rect2 = part.dest
			var sr: Rect2 = part.src
			check(img.grow(0.01).encloses(sr), "%s 框取圖在圖裡（%s）" % [name, sr])
			check(d.size.x <= sr.size.x + 0.01 and d.size.y <= sr.size.y + 0.01, "%s 框不放大（%s ← %s）" % [name, d, sr])
			near(d.size.x / sr.size.x, d.size.y / sr.size.y, "%s 框不變形" % name, 0.001)
			box = d if box.size == Vector2.ZERO else box.merge(d)
			xs.append([d.position.x, d.end.x])
		xs.sort_custom(func(a, b): return a[0] < b[0])
		for i in range(1, xs.size()):
			check(float(xs[i][0]) <= float(xs[i - 1][1]) + 0.01, "%s 框各段接起來沒有空隙" % name)
		check(box.grow(0.01).encloses(r), "%s 框包住條" % name)
		check(Rect2(0, 0, 1280, 720).encloses(box), "%s 框在畫面裡" % name)
		extents[name] = box
	# 左上：生命和燈火同一個框，整組在左上一角
	check(Rect2(0, 0, 460, 130).encloses(extents.vitals), "生命和燈火在左上一角（%s）" % extents.vitals)
	var vk: float = extents.vitals.size.y / float(frames.bar_long.h)
	near(vk, 1.0, "左上框 1 倍不縮放", 0.02)
	# 兩條槽、分隔線都在框的槽裡，左右對齊，上下不重疊
	check(Hud.VITALS_GAP.encloses(Hud.HEALTH_BAR) and Hud.VITALS_GAP.encloses(Hud.ENERGY_BAR) and Hud.VITALS_GAP.encloses(Hud.VITALS_DIVIDER), "生命條、分隔線、燈火條都在框的槽裡")
	near(Hud.HEALTH_BAR.position.x, Hud.ENERGY_BAR.position.x, "兩條左端對齊")
	near(Hud.HEALTH_BAR.end.x, Hud.ENERGY_BAR.end.x, "兩條右端對齊")
	check(Hud.HEALTH_BAR.end.y <= Hud.VITALS_DIVIDER.position.y and Hud.VITALS_DIVIDER.end.y <= Hud.ENERGY_BAR.position.y, "生命條在上、分隔線、燈火條在下，不重疊")
	check(Hud.HEALTH_BAR.size.y > Hud.ENERGY_BAR.size.y * 2.0, "生命條比燈火條粗")
	# 分隔線：bar_long 橫桿最亮兩列，1 倍，橫跨整條
	var div := Hud.divider_parts()
	var d_lo := INF
	var d_hi := -INF
	for part in div:
		near(part.dest.size.x, part.src.size.x, "分隔線 1 倍")
		near(part.dest.size.y, Hud.VITALS_DIVIDER.size.y, "分隔線高 %s" % Hud.VITALS_DIVIDER.size.y)
		near(part.src.position.y, Hud.DIVIDER_RAIL.x, "分隔線取最亮那兩列")
		d_lo = minf(d_lo, part.dest.position.x)
		d_hi = maxf(d_hi, part.dest.end.x)
	near(d_lo, Hud.VITALS_DIVIDER.position.x, "分隔線從左端開始")
	near(d_hi, Hud.VITALS_DIVIDER.end.x, "分隔線到右端")
	# 星辰小圓章在右端菱形的右邊，看得到的外環（原圖 x 25 起）不碰框的不透明部分
	var vc := _frame_alpha_columns("bar_long", frames.bar_long, Hud.VITALS_GAP)
	var frame_right := -INF
	for x in vc:
		frame_right = maxf(frame_right, float(x) + 1.0)
	var charm_left := Hud.STAR_CHARM_AT.x - (Hud.STAR_CHARM_CENTER.x - 25.0) * Hud.STAR_CHARM_K
	check(charm_left >= frame_right + 2.0, "星辰圓章不疊在框上（%s ≥ %s + 2）" % [charm_left, frame_right])
	var charm_box := Rect2(Hud.STAR_CHARM_AT - Hud.STAR_CHARM_CENTER * Hud.STAR_CHARM_K, Hud.STAR_CHARM_SIZE * Hud.STAR_CHARM_K)
	check(Rect2(0, 0, 520, 130).encloses(charm_box), "星辰圓章在左上一角（%s）" % charm_box)
	near(charm_box.get_center().y, Hud.VITALS_GAP.get_center().y, "星辰圓章和框同高", 3.0)
	# 徽章和框連在一起：徽章中心和框同高、在框左邊
	near(Hud.MEDALLION_CENTER.y, Hud.VITALS_GAP.get_center().y, "徽章和框同高", 3.0)
	check(Hud.MEDALLION_CENTER.x < Hud.VITALS_GAP.position.x, "徽章在框左邊")
	# 倒下燈熄：徽章燈籠固定暗、燈火多少都一樣
	near(Hud.medallion_lit(1.0, true), PlayerDeath.MEDALLION_OUT, "燈熄時徽章暗到 %s" % PlayerDeath.MEDALLION_OUT)
	near(Hud.medallion_lit(0.2, true), PlayerDeath.MEDALLION_OUT, "燈熄時不看燈火量")
	check(Hud.medallion_lit(1.0, false) > Hud.medallion_lit(0.0, false), "平常燈火越多越亮")
	# 頭目條框不蓋名字、不蓋技能欄
	var band := Hud.boss_name_band()
	check(extents.boss_frame.position.y >= band.y - 0.5, "頭目條框在名字下面（%s ≥ %s）" % [extents.boss_frame.position.y, band.y])
	check(not extents.boss_frame.intersects(Hud.skill_bar_rect()), "頭目條框不蓋技能欄")
	# 冷卻：調暗＋從下往上恢復原色，取圖和畫面同比例
	var ir := Hud.skill_slot_rect(0).grow(-2.0)
	var ts := Vector2(128, 128)
	var done_cd := Hud.skill_icon_parts(ir, ts, 0.0, true)
	check(not done_cd.dim and done_cd.bright.dest == ir, "好了：整張原色")
	var just := Hud.skill_icon_parts(ir, ts, 1.0, true)
	check(just.dim and just.bright.is_empty(), "剛用掉：整張調暗")
	var mid := Hud.skill_icon_parts(ir, ts, 0.25, true)
	check(mid.dim and not mid.bright.is_empty(), "冷卻中：調暗＋恢復一段")
	near(mid.bright.dest.size.y, ir.size.y * 0.75, "恢復 75%")
	near(mid.bright.dest.end.y, ir.end.y, "從下往上恢復")
	near(mid.bright.src.end.y, ts.y, "取圖示下面那一段")
	near(mid.bright.dest.size.y / mid.bright.src.size.y, ir.size.x / ts.x, "恢復那段不變形")
	var no_energy := Hud.skill_icon_parts(ir, ts, 0.0, false)
	check(no_energy.dim and no_energy.bright.is_empty(), "燈火不夠：整張調暗")
	check(ir.size.x <= ts.x, "技能圖示不放大")
	# 技能格暗底取石板中間、縮小；徽章燈光取 star_spark 星芒中心、縮小
	check(Hud.BACKING_SRC.encloses(Hud.SLOT_BACK_SRC) and Hud.SLOT_BACK_SRC.size.x >= 52.0, "技能格暗底取石板、不放大")
	check(FxArt.has(Hud.GLOW_FX), "徽章燈光圖在")
	var glow := Hud.medallion_glow(Vector2(58, 56))
	var fx_size := Vector2(float(FxArt.meta(Hud.GLOW_FX).w), float(FxArt.meta(Hud.GLOW_FX).h))
	check(Rect2(Vector2.ZERO, fx_size).encloses(glow.src), "徽章燈光取圖在圖裡")
	check(glow.dest.size.x <= glow.src.size.x and glow.dest.size.y <= glow.src.size.y, "徽章燈光不放大")
	_test_hud_round2(frames, extents)


## Sprint 2 HUD 驗收第二輪（P3、P4）：數值接錯會抓到、框不重疊、空的燈火段看得到刻度、按鍵字不壓圖示
func _test_hud_round2(frames: Dictionary, extents: Dictionary) -> void:
	# 1. 用 Hud 實例（不加進場景樹）設不同的數值，畫圖用的層要照各自的數值；接錯欄位、傳錯數值長度就會錯
	var hud := Hud.new()
	var hb := Hud.HEALTH_BAR
	var eb := Hud.ENERGY_BAR
	var cases := [[0.73, 0.9, 0.41], [0.2, 0.2, 0.95], [1.4, 1.4, -0.3], [0.5, 0.3, 1.0]]
	for cs: Array in cases:
		hud.health_ratio = float(cs[0])
		hud._health_trail = float(cs[1])
		hud.energy_ratio = float(cs[2])
		var h := clampf(float(cs[0]), 0.0, 1.0)
		var tr := clampf(float(cs[1]), h, 1.0)
		var en := clampf(float(cs[2]), 0.0, 1.0)
		var vl: Dictionary = hud.vitals_layers()
		var tag := "生命 %s、白條 %s、燈火 %s" % cs
		_check_layer(vl.health, "fill", hb.position.x, hb.position.x + hb.size.x * h, "生命填色（%s）" % tag)
		_check_layer(vl.health, "trail", hb.position.x + hb.size.x * h, hb.position.x + hb.size.x * tr, "生命白條（%s）" % tag)
		check(_layer(vl.health, "empty").is_empty(), "生命條沒有空段底（%s）" % tag)
		_check_layer(vl.energy, "fill", eb.position.x, eb.position.x + eb.size.x * en, "燈火填色（%s）" % tag)
		_check_layer(vl.energy, "empty", eb.position.x + eb.size.x * en, eb.end.x, "燈火空段（%s）" % tag)
		check(_layer(vl.energy, "trail").is_empty(), "燈火條沒有白條（%s）" % tag)
		check(_layer_names(vl.health)[0] == "trough" and _layer_names(vl.energy)[0] == "trough", "深底最先畫（%s）" % tag)
	# 頭目條：數值、白條、夜殼藍光（藍光和填色同一段）
	var br := Hud.boss_bar_rect()
	hud.boss_ratio = 0.45
	hud._boss_trail = 0.6
	hud.boss_shell = true
	var bl: Array = hud.boss_layers()
	_check_layer(bl, "fill", br.position.x, br.position.x + br.size.x * 0.45, "頭目填色 0.45")
	_check_layer(bl, "trail", br.position.x + br.size.x * 0.45, br.position.x + br.size.x * 0.6, "頭目白條 0.45–0.6")
	var shell := _layer(bl, "shell")
	var fill := _layer(bl, "fill")
	check(shell.size() == fill.size() and not shell.is_empty(), "夜殼藍光蓋在整段填色上")
	check(_layer_names(bl).find("shell") > _layer_names(bl).find("fill"), "夜殼藍光畫在填色上面")
	hud.boss_shell = false
	check(_layer(hud.boss_layers(), "shell").is_empty(), "夜殼破了就沒有藍光")
	hud.free()
	# 2. 燈火條每一個刻度：不管燈火多少，細縫那裡只有深底，兩邊都有填色或空段底（空段也看得到刻度）
	for value in [0.0, 0.1, 0.3, 0.5, 0.79, 1.0]:
		var layers := Hud.bar_layers("bar_long", eb, value, value, Hud.ENERGY_TICKS, true)
		for t: float in Hud.ENERGY_TICKS:
			var tx := eb.position.x + eb.size.x * t
			var in_slit := false
			var left_lit := false
			var right_lit := false
			for layer: Dictionary in layers:
				if String(layer.layer) == "trough":
					continue
				for part in layer.parts:
					var d: Rect2 = part.dest
					if d.position.x < tx + Hud.TICK_GAP / 2.0 - 0.05 and d.end.x > tx - Hud.TICK_GAP / 2.0 + 0.05:
						in_slit = true
					if d.position.x <= tx - Hud.TICK_GAP / 2.0 - 0.5 and d.end.x >= tx - Hud.TICK_GAP / 2.0 - 0.05:
						left_lit = true
					if d.position.x <= tx + Hud.TICK_GAP / 2.0 + 0.05 and d.end.x >= tx + Hud.TICK_GAP / 2.0 + 0.5:
						right_lit = true
			check(not in_slit and left_lit and right_lit, "燈火 %s 時刻度 %s 看得到（細縫露出深底，兩邊有底色）" % [value, t])
	# 3. 左上只有一個框：用圖的透明度逐欄量，能力圓章在框下面，至少隔 2 像素
	var ec := _frame_alpha_columns("bar_long", frames.bar_long, Hud.VITALS_GAP)
	check(ec.size() > 250, "量得到框的透明度（%d 欄）" % ec.size())
	for badge in Hud.ability_badges_for(Journey.ABILITIES.keys()):
		var d: Rect2 = badge.dest
		for x in range(int(floor(d.position.x)), int(ceil(d.end.x))):
			if ec.has(x):
				var ev: Vector2 = ec[x]
				check(ev.y + 2.0 <= d.position.y, "能力圓章 %s 不碰框（%s ≤ %s）" % [badge.id, ev.y + 2.0, d.position.y])
				break
		check(d.position.y >= extents.vitals.end.y + 2.0 or d.end.x <= extents.vitals.position.x, "能力圓章 %s 在框下面" % badge.id)
	# 4. 技能欄外框：等比例縮小、不放大；用圖的透明度逐列量，相鄰兩格的外框不重疊
	var slot_img := Image.load_from_file(ProjectSettings.globalize_path(Hud.UI_DIR + "slot.webp"))
	check(slot_img != null and not slot_img.is_empty(), "讀得到 slot.webp 的圖素")
	var slot_size := Vector2(float(frames.slot.w), float(frames.slot.h))
	var src := Hud.skill_frame_src(slot_size)
	var rows: Array = []
	for i in 4:
		var fr := Hud.skill_frame_rect(i, slot_size)
		check(fr.size.x <= src.size.x and fr.size.y <= src.size.y, "技能外框不放大")
		near(fr.size.x / src.size.x, fr.size.y / src.size.y, "技能外框不變形", 0.001)
		check(Rect2(Vector2.ZERO, slot_size).encloses(src), "技能外框取圖在圖裡")
		check(fr.encloses(Hud.skill_slot_rect(i)), "外框包住第 %d 格" % i)
		if slot_img != null and not slot_img.is_empty():
			rows.append(_slot_alpha_rows(slot_img, src, fr))
		# 按鍵字在外框下面、不壓圖示，也不出畫面
		var base := Hud.skill_key_baseline(i)
		var key_top := base - Hud.SKILL_KEY_SIZE * Hud.SKILL_KEY_CAP
		check(key_top >= fr.end.y - 0.01, "第 %d 格按鍵字在外框下面（字頂 %s ≥ %s）" % [i, key_top, fr.end.y])
		check(base <= 720.0 - 6.0, "第 %d 格按鍵字不貼畫面底被切（基線 %s）" % [i, base])
		check(base <= 720.0, "第 %d 格按鍵字在畫面裡" % i)
		check(Hud.skill_bar_rect().has_point(Vector2(fr.get_center().x, base - 1.0)), "按鍵字在技能欄範圍裡")
	for i in range(1, rows.size()):
		var left: Dictionary = rows[i - 1]
		var right: Dictionary = rows[i]
		var gap := INF
		for y in left:
			if right.has(y):
				var lv: Vector2 = left[y]
				var rv: Vector2 = right[y]
				gap = minf(gap, rv.x - lv.y)
		check(gap >= 1.0, "第 %d、%d 格外框不重疊（最近 %s）" % [i - 1, i, gap])
	check(not extents.boss_frame.intersects(Hud.skill_bar_rect()), "技能欄拉開後還是不碰頭目條框")


## sprint3 美術第二輪 A1–A6：主角倒下的時間表
func _test_player_death_timeline() -> void:
	var rig := CatRig.load_rig()
	check(rig.clips.has("down"), "骨架有 down 動作")
	if not rig.clips.has("down"):
		return
	var clip: Dictionary = rig.clips.down
	check(not bool(clip.get("loop", true)), "down 不循環")
	var ms := float(clip.ms)
	check(ms >= PlayerDeath.KNEEL_AT, "down 動作在跪地前不會播完（%s ≥ %s）" % [ms, PlayerDeath.KNEEL_AT])
	var k := float(rig.scale)
	var w0 := CatRig.solve(rig, CatRig.sample_clip(rig, "down", 0.0))
	var w600 := CatRig.solve(rig, CatRig.sample_clip(rig, "down", minf(600.0 / ms, 1.0)))
	# 美術文件 A6 寫「頭 y 至少差 10 px」，是照跪姿 y 100 估的；骨架的裙子是硬的一整片，y 100 裙擺會陷地 7 px，
	# 改成 y 52（裙擺貼地）後頭只低 5–6 px，所以這裡量頭低 ≥ 5 px、身體轉了 ≥ 25 度（不是凍結的）
	var drop := (float(w600.head.y) - float(w0.head.y)) * k
	check(drop >= 5.0, "0 和 600 毫秒頭的高度差 ≥ 5 px（%s）" % drop)
	var turn := absf(float(w600.torso.rotation) - float(w0.torso.rotation))
	check(turn >= 25.0, "0 和 600 毫秒身體轉了 ≥ 25 度（%s）" % turn)
	# 跪地後：腰往下沉、兩隻靴子的關節貼近地面（不浮空、不陷地；部件外形另外看截圖）
	var idle := CatRig.solve(rig, CatRig.sample_clip(rig, "idle", 0.0))
	for t01 in [PlayerDeath.KNEEL_AT / ms + 0.2, 1.0]:
		var w := CatRig.solve(rig, CatRig.sample_clip(rig, "down", minf(t01, 1.0)))
		check(float(w.torso.y) > float(idle.torso.y) + 20.0, "跪下時腰比站著低（%s）" % t01)
		for boot in ["bootF", "bootB"]:
			var dy := (float(w[boot].y) - float(idle[boot].y)) * k
			check(absf(dy) <= 6.0, "跪下時 %s 和站著一樣貼地（差 %s px）" % [boot, dy])
	# 燈熄、世界停住變暗、骨架淡出
	near(PlayerDeath.lantern_light_k(0.0), 1.0, "倒下時燈還亮")
	near(PlayerDeath.lantern_light_k(PlayerDeath.LAMP_OUT_AT - 1.0), 1.0, "700 毫秒前燈還亮")
	check(PlayerDeath.lantern_light_k(1000.0) <= 0.05, "1000 毫秒燈熄（%s）" % PlayerDeath.lantern_light_k(1000.0))
	check(not PlayerDeath.lamp_out(600.0) and PlayerDeath.lamp_out(700.0), "700 毫秒燈熄")
	near(PlayerDeath.world_dim(0.0), 1.0, "倒下時世界不變暗")
	near(PlayerDeath.world_dim(1200.0), PlayerDeath.WORLD_DIM, "燈熄後世界暗到 %s" % PlayerDeath.WORLD_DIM)
	near(PlayerDeath.rig_alpha(800.0), 1.0, "900 毫秒前骨架不透明")
	check(PlayerDeath.rig_alpha(1400.0) <= 0.05, "1400 毫秒骨架淡完（%s）" % PlayerDeath.rig_alpha(1400.0))
	var last := 2.0
	for t in range(0, 1501, 25):
		var a := PlayerDeath.rig_alpha(float(t))
		check(a <= last + 0.0001, "骨架透明度只降不升（%s）" % t)
		last = a
	# 星砂：16 顆、從身上各處冒出、往上飄
	var spawns := PlayerDeath.mote_spawns(false)
	check(spawns.size() == PlayerDeath.MOTE_COUNT, "星砂 %d 顆" % PlayerDeath.MOTE_COUNT)
	for sp: Dictionary in spawns:
		check(float(sp.at) >= PlayerDeath.DISSOLVE_FROM and float(sp.at) < PlayerDeath.DISSOLVE_TO, "星砂在淡出時冒出（%s）" % sp.at)
		check(PlayerDeath.MOTE_BONES.has(String(sp.bone)), "星砂從身上冒出（%s）" % sp.bone)
		var a := PlayerDeath.mote_state(sp, float(sp.at) + 50.0, Vector2.ZERO, 1.0)
		var b := PlayerDeath.mote_state(sp, float(sp.at) + 400.0, Vector2.ZERO, 1.0)
		check(not a.is_empty() and not b.is_empty() and (b.pos as Vector2).y < (a.pos as Vector2).y, "星砂往上飄")
		check(PlayerDeath.mote_state(sp, float(sp.at) + float(sp.life) + 1.0, Vector2.ZERO, 1.0).is_empty(), "星砂飄完就不見")
	# 鏡頭平移 450 毫秒
	var from := Vector2(100, 50)
	var to := Vector2(900, 50)
	check(PlayerDeath.camera_pan(0.0, from, to).distance_to(from) < 0.01, "平移從倒下處開始")
	check(PlayerDeath.camera_pan(PlayerDeath.PAN_MS, from, to).distance_to(to) < 0.01, "%s 毫秒到燈臺" % PlayerDeath.PAN_MS)
	var mid := PlayerDeath.camera_pan(PlayerDeath.PAN_MS / 2.0, from, to)
	check(mid.x > from.x and mid.x < to.x, "平移中間")
	check(PlayerDeath.panning(0.0) and not PlayerDeath.panning(PlayerDeath.PAN_MS), "平移時間")
	# 重生後：150–350 淡入；預設（美術 A11）成形後一直是 1.0，不閃
	check(PlayerDeath.respawn_alpha(0.0) <= 0.01, "剛重生還看不到")
	var guard := float(Tuning.FEEL.respawn_invulnerable_ms)
	check(not bool(Tuning.FEEL.respawn_blink), "預設照美術 A11：主角不閃，用光環")
	var steady := true
	for rt in range(int(PlayerDeath.APPEAR_TO), int(guard) + 200, 5):
		if not is_equal_approx(PlayerDeath.respawn_alpha(float(rt)), 1.0):
			steady = false
	check(steady, "成形（350 ms）之後主角一直是不透明的")
	# 總監原本的閃爍留著（respawn_blink 打開）：只在 1.0／0.7 交替，最後 600 毫秒加快，3 秒後恢復；沒有舊的 0.45 閃
	var flips_slow := 0
	var flips_fast := 0
	var prev := 1.0
	for rt in range(int(PlayerDeath.BLINK_FROM), int(guard), 5):
		var a := PlayerDeath.respawn_alpha(float(rt), -1.0, true)
		check(is_equal_approx(a, 1.0) or is_equal_approx(a, PlayerDeath.BLINK_LOW), "閃爍只有 1.0 和 0.7（%s：%s）" % [rt, a])
		if not is_equal_approx(a, prev):
			if guard - float(rt) <= PlayerDeath.BLINK_FAST_LAST:
				flips_fast += 1
			else:
				flips_slow += 1
		prev = a
	near(PlayerDeath.BLINK_LOW, 0.7, "閃爍低點 0.7")
	near(PlayerDeath.BLINK_PERIOD, 200.0, "閃爍週期 200 毫秒")
	var slow_span := guard - PlayerDeath.BLINK_FAST_LAST - PlayerDeath.BLINK_FROM
	check(absf(flips_slow - slow_span / 100.0) <= 2.0, "前段每 100 毫秒換一次（%d 次）" % flips_slow)
	check(flips_fast >= int(PlayerDeath.BLINK_FAST_LAST / (PlayerDeath.BLINK_FAST_PERIOD / 2.0)) - 1, "最後 600 毫秒加快（%d 次）" % flips_fast)
	near(PlayerDeath.respawn_alpha(guard, -1.0, true), 1.0, "3 秒後不閃")
	check(PlayerDeath.casting(300.0) and not PlayerDeath.casting(100.0) and not PlayerDeath.casting(700.0), "重生後舉一次燈")
	check(PlayerDeath.light_back_k(340.0) <= 0.01 and PlayerDeath.light_back_k(800.0) >= 0.99, "提燈的光 350 毫秒（成形）起回來")
	near(PlayerDeath.APPEAR_TO, float(Tuning.FEEL.respawn_input_lock_ms), "成形那一刻就是解鎖那一刻（A11）")
	for sp: Dictionary in PlayerDeath.gather_spawns():
		check(float(sp.start) + float(sp.dur) <= PlayerDeath.GATHER_END + 0.01, "聚回來的星砂 300 ms 前到")
	# 頭目戰中倒下：平移完才重建頭目，比無敵結束早
	check(PlayerDeath.boss_rebuild_at(1000.0) >= 1000.0 + PlayerDeath.PAN_MS - 0.01, "平移完才重建頭目")
	check(PlayerDeath.boss_rebuild_at(1000.0) < 1000.0 + guard, "重建頭目在無敵時間裡")
	# 致命一擊的停頓 140 毫秒（上限放寬只給這一下）
	check(float(Tuning.FEEL.fatal_hit_stop_ms) > HitStop.MAX_MS, "致命停頓比一般上限長")
	# 自動試玩的死亡紀錄：條件寫錯會抓到
	var main_script: GDScript = load("res://scripts/main.gd")
	var ok := {"deaths": 2, "respawns": 2, "ground_deaths": 1, "air_deaths": 1, "air_drop": 40.0, "half_alpha": 0, "min_alpha": 0.0, "guard_blocked": 3, "rebuilt": "dormant",
		"deflects": 1, "guard_alpha_min": 1.0, "hurts": 1, "hurt_alpha_min": 0.62, "impact_torso": -21.0,
		"lock_presses": 20, "lock_leaks": 0, "unlock_shots": 1, "banner_left": 0.0}
	check(main_script.death_trace_ok(ok), "死亡紀錄齊全時算過")
	for bad_case in [["guard_alpha_min", 0.7], ["hurt_alpha_min", 0.45], ["impact_torso", 0.0],
			["lock_leaks", 1], ["lock_presses", 0], ["unlock_shots", 0], ["banner_left", 0.4]]:
		var bad := ok.duplicate()
		bad[bad_case[0]] = bad_case[1]
		check(not main_script.death_trace_ok(bad), "死亡紀錄 %s = %s 時不算過" % bad_case)
	for key in ["deaths", "air_deaths", "guard_blocked", "deflects", "hurts"]:
		var bad := ok.duplicate()
		bad[key] = 0
		check(not main_script.death_trace_ok(bad), "死亡紀錄 %s 是 0 時不算過" % key)
	var half := ok.duplicate()
	half.half_alpha = 1
	check(not main_script.death_trace_ok(half), "出現舊的 0.45 閃時不算過")


## 遊戲總監：復活後 3 秒無敵（從重生那一刻算），每一夜每一個重生點周圍的敵人、頭目、陷阱都傷不到
func _test_respawn_guard() -> void:
	var guard := float(Tuning.FEEL.respawn_invulnerable_ms)
	near(guard, 3000.0, "重生無敵 3000 毫秒")
	near(float(Tuning.FEEL.respawn_input_lock_ms), 350.0, "重生鎖輸入 350 毫秒")
	check(PlayerDeath.input_locked(0.0) and PlayerDeath.input_locked(349.0) and not PlayerDeath.input_locked(350.0), "前 350 毫秒鎖輸入")
	check(not PlayerDeath.input_locked(-100000.0), "沒重生過不鎖")
	# QA3-05：星火、E（燈臺、燈臺台詞、墨線）、走到村民面前開對話也吃同一個鎖
	check(PlayerDeath.actions_locked(false, false, 0.0) and PlayerDeath.actions_locked(false, false, 349.0), "重生後 350 毫秒內星火、E 不能用")
	check(not PlayerDeath.actions_locked(false, false, 350.0) and not PlayerDeath.actions_locked(false, false, -100000.0), "解鎖後、沒重生過時能用")
	check(PlayerDeath.actions_locked(true, false, 5000.0) and PlayerDeath.actions_locked(false, true, 5000.0), "倒下中、主角被鎖住時也不能用")
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	check(main_src.contains("Input.is_action_just_pressed(\"starfire\") and not locked"), "星火的按鍵判斷有接重生鎖")
	check(main_src.count("Input.is_action_just_pressed(\"interact\") and not locked") == 1, "燈臺的 E 判斷（點亮、休息共用一個）有接重生鎖")
	check(main_src.contains("Input.is_action_just_pressed(\"interact\") and not _actions_locked()"), "墨線的 E 有接重生鎖")
	check(main_src.contains("if not locked:\n\t\t_check_talks("), "鎖住時不開村民對話")
	# QA3-11：「燈火熄了……」在重生（DEATH_MS）前淡完
	check(PlayerDeath.BANNER_AT + PlayerDeath.BANNER_MS <= PlayerDeath.DEATH_MS - 50.0, "倒下橫幅在重生前至少 50 毫秒消失")
	check(PlayerDeath.BANNER_FADE_MS > 0.0 and PlayerDeath.BANNER_FADE_MS < PlayerDeath.BANNER_MS, "倒下橫幅有淡出")
	near(Hud.banner_alpha(PlayerDeath.DEATH_MS, PlayerDeath.BANNER_AT + PlayerDeath.BANNER_MS, PlayerDeath.BANNER_FADE_MS), 0.0, "重生那一刻橫幅透明度 0")
	near(Hud.banner_alpha(900.0, PlayerDeath.BANNER_AT + PlayerDeath.BANNER_MS, PlayerDeath.BANNER_FADE_MS), 1.0, "燈熄後 200 毫秒橫幅還是全亮")
	near(Hud.banner_alpha(100.0, 2600.0, 0.0), 1.0, "沒有淡出的橫幅照舊全亮")
	near(Hud.banner_alpha(2600.0, 2600.0, 0.0), 0.0, "時間到就消失")
	# QA3-04：掉坑、深流沙沒有攻擊者，不水平擊退（以前用自己的 x，恆往右推，推回缺口）
	near(Player.knock_away(500.0, NAN), 0.0, "沒有攻擊者時不水平擊退")
	near(Player.knock_away(500.0, 540.0), -1.0, "攻擊者在右邊往左退")
	near(Player.knock_away(500.0, 460.0), 1.0, "攻擊者在左邊往右退")
	check(main_src.count("_hurt_player(Tuning.ACTION.fall_damage, NAN, true)") == 2, "掉坑和深流沙都不給攻擊者位置")
	check(not main_src.contains("_hurt_player(Tuning.ACTION.fall_damage, player.global_position.x"), "沒有用自己的 x 當攻擊者")
	check(not PlayerDeath.guarded(500.0, -100000.0), "沒重生過不算無敵")
	# 主角本身：重生後 0–2990 毫秒怎麼打都不扣血（連無視無敵的陷阱傷害也一樣），3000 毫秒起照常
	var p := Player.new()
	p.respawn(800.0, 1000.0)
	var full := p.health
	var blocked := true
	for t in range(0, int(guard), 10):
		if p.hurt(10, 700.0, 1000.0 + float(t), true, false) or p.hurt(10, 700.0, 1000.0 + float(t), false, false):
			blocked = false
	check(blocked and p.health == full, "重生後 3 秒內不扣血")
	check(p.is_invulnerable(1000.0 + guard - 1.0), "無敵到 3 秒")
	check(not p.is_invulnerable(1000.0 + guard), "3 秒後不無敵")
	check(p.hurt(10, 700.0, 1000.0 + guard, false, false) and p.health == full - 10, "3 秒後照常受傷")
	p.start_death(9000.0)
	check(not p.hurt(10, 700.0, 9100.0, true, false), "倒下中不再受傷")
	p.free()
	var main_script: GDScript = load("res://scripts/main.gd")
	check(main_script.player_damage_blocked(true, 50.0, -100000.0), "倒下中擋傷害")
	check(not main_script.player_damage_blocked(false, 50.0, -100000.0), "平常不擋")
	# 每一夜、每一個重生點：附近的敵人照 AI 跑 3 秒，出手時都被擋；頭目重建後不動
	var code := FileAccess.get_file_as_string("res://scripts/main.gd")
	check(code.count("player.hurt(") == 1, "主角扣血只有 _hurt_player 一個入口（敵人、頭目、荊棘、掉坑、流沙都走這裡）")
	for n in Night.count():
		Night.load_night(n)
		var spots: Array = [Night.HERO_START_X]
		for stand in Night.LAMP_STANDS:
			spots.append(float(stand.x))
		var strikes := 0
		for x: float in spots:
			var r := 10000.0
			var sx := Traversal.safe_ground_x(x, Night.GROUND_SEGMENTS, Night.BLOCKS, Night.QUICKSAND, 70.0, Night.THORN_ROWS)
			check(is_equal_approx(sx, x), "第 %d 夜重生點 %s 不在荊棘、流沙、坑上" % [n + 1, x])
			for spawn in Night.ENEMY_SPAWNS:
				var lo := float(spawn.home_left)
				var hi := float(spawn.home_right)
				if x < lo - 600.0 or x > hi + 600.0:
					continue
				# 最壞的情況：敵人就站在重生點旁邊
				var arch: Dictionary = spawn.archetype if spawn.has("archetype") else Night.archetype(spawn.get("kind", "straw"))
				var brain := EnemyBrain.new(arch)
				var ex := clampf(x + 60.0, lo, hi)
				var t := r
				while t < r + guard + 500.0:
					var out := brain.step({"now": t, "x": ex, "player_x": x, "player_y": Night.GROUND_TOP, "enemy_y": Night.GROUND_TOP, "home_left": lo, "home_right": hi})
					ex = clampf(ex + float(out.velocity_x) * 0.016, lo, hi)
					for ev: Dictionary in out.events:
						if String(ev.type) == "strike" and absf(ex - x) <= float(ev.get("reach", 130.0)):
							strikes += 1
							if t < r + guard:
								check(main_script.player_damage_blocked(false, t, r), "第 %d 夜 %s 重生後 %d 毫秒的出手被擋" % [n + 1, x, int(t - r)])
					t += 16.0
			# 頭目戰中倒下：重建的頭目是 dormant，重生點在競技場門外就不會醒，3 秒內沒有任何招式
			var boss := BossBrain.new(Night.STONE_GATE_BOSS)
			var rebuild := PlayerDeath.boss_rebuild_at(r)
			if x > Night.ARENA_GATE_X:
				boss.awaken(rebuild)
			var t2 := rebuild
			while t2 < r + guard:
				for ev: Dictionary in boss.step(t2):
					if String(ev.get("type", "")) in ["strike", "charge", "volley", "slam", "hit"]:
						check(main_script.player_damage_blocked(false, t2, r), "第 %d 夜頭目重建後 %d 毫秒的招式被擋" % [n + 1, int(t2 - r)])
				t2 += 16.0
			if x <= Night.ARENA_GATE_X:
				check(boss.mode == "dormant", "第 %d 夜 %s 重生後頭目沒醒" % [n + 1, x])
		check(strikes >= 0, "第 %d 夜模擬了 %d 次出手" % [n + 1, strikes])
	Night.load_night(0)


## B7、B8 新圖接口：圖還沒到時走骨架和 star_spark，到了自動換；資料寫錯不會壞
func _test_death_art_hooks() -> void:
	check(not PlayerDeath.valid_sheet_meta(null), "沒有分格圖資料")
	check(not PlayerDeath.valid_sheet_meta({"frames": 3, "w": 100, "h": 100, "base_y": 90, "foot_x": 50}), "少於 4 格不用")
	check(not PlayerDeath.valid_sheet_meta({"frames": 4, "w": 100, "h": 100, "foot_x": 50}), "缺 base_y 不用")
	check(PlayerDeath.valid_sheet_meta({"frames": 4, "w": 100, "h": 100, "base_y": 90, "foot_x": [50, 52, 54, 56]}), "四格、每格腳底錨點")
	near(PlayerDeath.sheet_foot_x({"foot_x": [50, 52, 54, 56]}, 2), 54.0, "每格各自的錨點")
	near(PlayerDeath.sheet_foot_x({"foot_x": 48}, 3), 48.0, "共用錨點")
	check(int(PlayerDeath.sheet_frame(100.0).frame) == -1, "295 毫秒前還是骨架")
	var frames_seen: Array = []
	for t in range(0, 1500, 10):
		var f: Dictionary = PlayerDeath.sheet_frame(float(t))
		if int(f.frame) >= 0 and not frames_seen.has(int(f.frame)):
			frames_seen.append(int(f.frame))
	check(frames_seen == [0, 1, 2, 3], "四格依序（%s）" % [frames_seen])
	check(float(PlayerDeath.sheet_frame(1449.0).alpha) < 0.2 and float(PlayerDeath.sheet_frame(1100.0).alpha) > 0.9, "第四格 1100 起淡出")
	check(PlayerDeath.rig_alpha(400.0, true) == 0.0 and PlayerDeath.rig_alpha(400.0, false) == 1.0, "有分格圖時骨架藏起來")
	check(PlayerDeath.dissolve_from(true) > PlayerDeath.dissolve_from(false), "分格圖的星砂晚一點冒")
	if not PlayerDeath.has_sheet():
		check(not ResourceLoader.exists(PlayerDeath.SHEET_PATH) or not PlayerDeath.valid_sheet_meta(PlayerDeath.sheet_meta()), "B7 還沒到：走骨架")
	if not FxArt.has(PlayerDeath.MOTES_KEY):
		check(PlayerDeath.mote_piece("mote_big") == Rect2(), "B8 星砂圖還沒到：用 star_spark")
	check(FxArt.has("star_spark"), "星砂暫代用的 star_spark 在")


## 美術總監第四部分 A7–A10：主角被打中的那一下
func _test_player_hurt() -> void:
	var rig := CatRig.load_rig()
	for clip in ["hurt", "hurt_back"]:
		check(rig.clips.has(clip), "骨架有 %s 動作" % clip)
	if not rig.clips.has("hurt") or not rig.clips.has("hurt_back"):
		return
	near(float(rig.clips.hurt.ms), float(Tuning.FEEL.hurt_anim_ms), "hurt 動作 260 ms")
	check(not bool(rig.clips.hurt.get("loop", true)), "hurt 不循環")
	# 第一格就是衝擊姿勢：身體往後仰 ≥ 15 度（背後被打的 hurt_back 往前撲）
	var w0 := CatRig.solve(rig, CatRig.sample_clip(rig, "hurt", 0.0))
	check(float(w0.torso.rotation) <= -15.0, "hurt 第一格就後仰（%s 度）" % w0.torso.rotation)
	var b0 := CatRig.solve(rig, CatRig.sample_clip(rig, "hurt_back", 0.0))
	check(float(b0.torso.rotation) >= 15.0, "hurt_back 第一格往前撲（%s 度）" % b0.torso.rotation)
	# 最後一格等於待機第一格，接回去不跳
	var end := CatRig.solve(rig, CatRig.sample_clip(rig, "hurt", 1.0))
	var idle := CatRig.solve(rig, CatRig.sample_clip(rig, "idle", 0.0))
	var worst := 0.0
	for bone in rig.bones:
		worst = maxf(worst, Vector2(float(end[bone.name].x), float(end[bone.name].y)).distance_to(Vector2(float(idle[bone.name].x), float(idle[bone.name].y))))
	check(worst * float(rig.scale) < 0.5, "hurt 最後一格接回待機（差 %s px）" % (worst * float(rig.scale)))
	# 踉蹌那一格兩腳還在地上：靴子關節和待機差不到 4 px
	var w55 := CatRig.solve(rig, CatRig.sample_clip(rig, "hurt", 0.55))
	for boot in ["bootF", "bootB"]:
		var dy := (float(w55[boot].y) - float(idle[boot].y)) * float(rig.scale)
		check(absf(dy) <= 4.0, "踉蹌時 %s 貼地（差 %s px）" % [boot, dy])
	# 正面被打播 hurt、背後被打播 hurt_back（不改朝向）
	check(Player.hurt_clip(-1.0, 1) == "hurt" and Player.hurt_clip(1.0, -1) == "hurt", "面向攻擊者被打退：後仰")
	check(Player.hurt_clip(1.0, 1) == "hurt_back" and Player.hurt_clip(-1.0, -1) == "hurt_back", "背後被打：往前撲")
	# 擊退：60 fps 一格一格走，180 ms 總距離 58–62 px，前 60 ms 比後 60 ms 走得多（減速）
	var v0 := 2.0 * float(Tuning.FEEL.hurt_knockback_px) / 0.18
	var dt := 1000.0 / 60.0
	var dist := 0.0
	var early := 0.0
	var late := 0.0
	var ms := dt
	while ms <= Player.KNOCK_MS:
		var step := Player.knock_vx(v0, ms - dt / 2.0) * dt / 1000.0
		dist += step
		if ms <= 60.0:
			early += step
		elif ms > Player.KNOCK_MS - 60.0:
			late += step
		ms += dt
	check(dist >= 58.0 and dist <= 62.0, "擊退總距離 58–62 px（%s）" % dist)
	check(early > late * 2.0, "一開始快、最後停穩（前 60 ms %s、後 60 ms %s）" % [early, late])
	near(Player.knock_vx(v0, Player.KNOCK_MS), 0.0, "180 ms 停住")
	# 一般受傷的無敵：0–180 ms 不透明，之後在 0.6–1.0 柔和起伏，不出現 0.45
	var lowest := 1.0
	var changes := 0
	var prev := 1.0
	for t in range(0, int(Tuning.FEEL.hurt_invulnerable_ms), 5):
		var a := Player.hurt_alpha(float(t))
		if float(t) < Player.HURT_STEADY_MS:
			check(is_equal_approx(a, 1.0), "硬直中不透明（%s ms）" % t)
		lowest = minf(lowest, a)
		if (a < 0.8) != (prev < 0.8):
			changes += 1
		prev = a
	check(lowest >= 0.6 - 0.001, "受傷無敵不低於 0.6（最低 %s）" % lowest)
	check(changes <= 6, "起伏每秒不到 3 次（%d 次穿過 0.8）" % changes)
	# 閃色：淡玫瑰、峰值 0.4，120 ms 退到 0；堅定守序 0.3
	near(Player.hurt_flash(0.0, Player.HURT_FLASH_PEAK), 0.4, "閃色峰值 0.4")
	near(Player.hurt_flash(60.0, Player.HURT_FLASH_PEAK), 0.2, "60 ms 退一半")
	near(Player.hurt_flash(120.0, Player.HURT_FLASH_PEAK), 0.0, "120 ms 退完")
	check(Player.HURT_FLASH_COLOR.r > Player.HURT_FLASH_COLOR.g and Player.HURT_FLASH_COLOR.g > 0.6, "閃色偏淡玫瑰，不是正紅")
	near(Player.STEADFAST_FLASH_PEAK, 0.3, "堅定守序擋下擊退閃 0.3")
	# 主角本身（不加進場景樹）：被打那一刻記下擊退初速和動作時間；堅定守序不擊退
	var p := Player.new()
	p.global_position = Vector2(500.0, 600.0)
	check(p.hurt(10, 460.0, 1000.0), "被打到")
	near(p.hurt_v0, v0, "擊退初速往攻擊者反方向 %s" % v0, 0.5)
	near(p.hurt_until, 1000.0 + Player.KNOCK_MS, "硬直 180 ms")
	near(p.hurt_anim_until, 1000.0 + float(Tuning.FEEL.hurt_anim_ms), "受傷動作 260 ms")
	near(p.velocity.x, v0, "被打那一刻往右飛", 0.5)
	var q := Player.new()
	q.global_position = Vector2(500.0, 600.0)
	check(q.hurt(10, 540.0, 1000.0, false, false), "堅定守序也扣血")
	check(q.hurt_until <= 0.0 and is_equal_approx(q.velocity.x, 0.0), "堅定守序不被打退")
	near(q.hurt_flash_peak, Player.STEADFAST_FLASH_PEAK, "堅定守序閃 0.3")
	# 掉坑、深流沙（QA3-04）：沒有攻擊者，扣血、閃色，但不往任何一邊推
	var r := Player.new()
	r.global_position = Vector2(500.0, 600.0)
	check(r.hurt(10, NAN, 1000.0, true), "掉坑扣血")
	check(is_equal_approx(r.hurt_v0, 0.0) and is_equal_approx(r.velocity.x, 0.0), "掉坑後不被水平推（推回缺口）")
	near(Player.knock_vx(r.hurt_v0, 60.0), 0.0, "硬直中也不水平移動")
	near(r.hurt_flash_peak, Player.HURT_FLASH_PEAK, "掉坑照樣閃受傷色")
	p.free()
	q.free()
	r.free()
	# 重擊門檻 15：頓幀 110（在上限 120 內）
	check(int(Tuning.FEEL.heavy_hurt_damage) == 15, "重擊門檻 15")
	check(float(Tuning.FEEL.heavy_hurt_hit_stop_ms) > float(Tuning.FEEL.hurt_hit_stop_ms) and float(Tuning.FEEL.heavy_hurt_hit_stop_ms) <= HitStop.MAX_MS, "重擊頓幀 110 ms")


## 美術總監第四部分 A11：復活無敵 3 秒的光環（主角不閃）
func _test_respawn_ward() -> void:
	var guard := float(Tuning.FEEL.respawn_invulnerable_ms)
	check(PlayerDeath.ward_alpha(300.0) == 0.0 and not PlayerDeath.ward_on(300.0), "成形前沒有光環")
	near(PlayerDeath.WARD_FROM, float(Tuning.FEEL.respawn_input_lock_ms), "光環在解鎖那一刻出現")
	check(PlayerDeath.ward_alpha(PlayerDeath.WARD_FROM + PlayerDeath.WARD_IN_MS + 10.0) > 0.4, "250 ms 內亮到 0.55 左右")
	# 呼吸 0.55 ± 0.1；最後 600 ms 變快變淡
	var lo := 1.0
	var hi := 0.0
	for rt in range(int(PlayerDeath.WARD_FROM + PlayerDeath.WARD_IN_MS), int(guard - PlayerDeath.WARD_FAST_LAST), 10):
		var a := PlayerDeath.ward_alpha(float(rt))
		lo = minf(lo, a)
		hi = maxf(hi, a)
	check(lo >= 0.44 and hi <= 0.66 and hi - lo >= 0.15, "前段呼吸 0.45–0.65（%s–%s）" % [lo, hi])
	var tail_hi := 0.0
	for rt in range(int(guard - 200.0), int(guard), 5):
		tail_hi = maxf(tail_hi, PlayerDeath.ward_alpha(float(rt)))
	check(tail_hi < 0.4, "最後 200 ms 淡到 0.4 以下（%s）" % tail_hi)
	var slow_d := PlayerDeath.ward_phase(1500.0) - PlayerDeath.ward_phase(1400.0)
	var fast_d := PlayerDeath.ward_phase(guard - 100.0) - PlayerDeath.ward_phase(guard - 200.0)
	check(fast_d > slow_d * 3.0, "最後 600 ms 呼吸變快（%s > %s）" % [fast_d, slow_d])
	near(PlayerDeath.ward_phase(guard - PlayerDeath.WARD_FAST_LAST + 0.01), PlayerDeath.ward_phase(guard - PlayerDeath.WARD_FAST_LAST - 0.01), "變快那一刻相位不跳", 0.01)
	# 結束：150 ms 收掉、6 顆散開 300 ms
	check(PlayerDeath.ward_on(guard + 100.0) and not PlayerDeath.ward_on(guard + 300.0), "無敵結束後 150 ms 收掉，300 ms 後沒畫")
	check(PlayerDeath.ward_alpha(guard + 300.0) == 0.0 and PlayerDeath.ward_glow_k(guard + 300.0) == 0.0, "300 ms 後光環和微光都沒了")
	check(PlayerDeath.ward_burst(guard + 50.0).size() == PlayerDeath.WARD_BURST, "結束時散開 6 顆")
	check(PlayerDeath.ward_burst(guard + PlayerDeath.WARD_BURST_MS).is_empty() and PlayerDeath.ward_burst(guard - 10.0).is_empty(), "散開只有 300 ms")
	for m: Dictionary in PlayerDeath.ward_burst(guard + 200.0):
		check((m.pos as Vector2).y < PlayerDeath.WARD_CENTER.y + 1.0, "散開往上")
	# 暫代光環：8 顆，後半圈在骨架後面、不透明減半，2000 ms 一圈
	var sparks := PlayerDeath.ward_sparks(1000.0)
	check(sparks.size() == 8, "光環 8 顆")
	var backs := 0
	for sp: Dictionary in sparks:
		var rel: Vector2 = (sp.pos as Vector2) - PlayerDeath.WARD_CENTER
		check(absf(rel.x) <= PlayerDeath.WARD_RX * 1.04 and absf(rel.y) <= PlayerDeath.WARD_RY * 1.04, "星芒在腰間的橢圓上")
		if bool(sp.back):
			backs += 1
			check(rel.y <= 0.01, "後半圈是橢圓上半")
	check(backs >= 3 and backs <= 5, "大約一半在後面（%d）" % backs)
	# 飄星砂：350–2400 每 250 ms 一顆，往上飄，最後 600 ms 不再放
	check(not PlayerDeath.ward_motes(1200.0).is_empty(), "中段有飄星砂")
	check(PlayerDeath.ward_motes(guard - 10.0).size() < PlayerDeath.ward_motes(1500.0).size() or PlayerDeath.ward_motes(guard - 10.0).is_empty(), "最後 600 ms 不再放新的")
	check(PlayerDeath.ward_motes(guard - PlayerDeath.WARD_FAST_LAST + PlayerDeath.WARD_MOTE_LIFE + 10.0).is_empty(), "最後一顆飄完就沒了")
	# 擋下攻擊：300 ms 內最多一次，光環亮一下 150 ms 退回
	check(PlayerDeath.deflect_ready(1000.0, -100000.0) and not PlayerDeath.deflect_ready(1200.0, 1000.0) and PlayerDeath.deflect_ready(1300.0, 1000.0), "擋下的閃光 300 ms 最多一次")
	check(PlayerDeath.ward_alpha(1000.0, 0.0) > PlayerDeath.ward_alpha(1000.0) + 0.25, "擋下那一刻光環亮 +0.3")
	near(PlayerDeath.ward_alpha(1000.0, PlayerDeath.DEFLECT_BUMP_MS), PlayerDeath.ward_alpha(1000.0), "150 ms 退回")
	# B11 還沒到：用 star_spark 暫代
	if not FxArt.has(PlayerDeath.WARD_KEY):
		check(PlayerDeath.ward_piece("ring_back") == Rect2(), "B11 還沒到：用暫代星芒")
	check(FxArt.has("star_spark") and FxArt.has("hit_spark") and FxArt.has("impact_dust"), "受傷、光環暫代用的特效圖都在")
	# 主角在無敵中：被打不扣血、不播受傷、不閃色
	var p := Player.new()
	p.respawn(800.0, 1000.0)
	check(not p.hurt(14, 760.0, 1500.0) and p.hurt_at < 0.0 and p.hurt_flash_peak == 0.0, "無敵中被打：不扣血、不受傷、不閃色")
	p.free()


func _layer(layers: Array, name: String) -> Array:
	for layer: Dictionary in layers:
		if String(layer.layer) == name:
			return layer.parts
	return []


func _layer_names(layers: Array) -> Array:
	return layers.map(func(l): return String(l.layer))


## 這一層的各段從 lo 開始、到 hi 結束（hi ≤ lo 時這一層不該有）
func _check_layer(layers: Array, name: String, lo: float, hi: float, message: String) -> void:
	var parts := _layer(layers, name)
	if hi - lo <= 0.01:
		check(parts.is_empty(), "%s：不畫" % message)
		return
	check(not parts.is_empty(), "%s：有畫" % message)
	var a := INF
	var b := -INF
	for part in parts:
		var d: Rect2 = part.dest
		a = minf(a, d.position.x)
		b = maxf(b, d.end.x)
	near(a, lo, "%s：起點" % message, 0.05)
	near(b, hi, "%s：終點" % message, 0.05)


## 框圖不透明的部分（透明度 > Hud.FRAME_ALPHA_MIN）在畫面上每一欄的上下範圍：{欄 x: Vector2(上, 下)}
func _frame_alpha_columns(key: String, meta: Dictionary, inner: Rect2) -> Dictionary:
	var out := {}
	var img := Image.load_from_file(ProjectSettings.globalize_path(Hud.UI_DIR + key + ".webp"))
	check(img != null and not img.is_empty(), "讀得到 %s 的圖素" % key)
	if img == null or img.is_empty():
		return out
	var cache := {}
	for part in Hud.frame_parts(key, meta, inner):
		var d: Rect2 = part.dest
		var s: Rect2 = part.src
		var k := d.size.x / s.size.x
		for x in range(int(ceil(d.position.x)), int(floor(d.end.x))):
			var sx := clampi(int(s.position.x + (x + 0.5 - d.position.x) / k), 0, img.get_width() - 1)
			if not cache.has(sx):
				var first := -1
				var last := -1
				for y in img.get_height():
					if img.get_pixel(sx, y).a > Hud.FRAME_ALPHA_MIN:
						if first < 0:
							first = y
						last = y
				cache[sx] = Vector2(first, last + 1)
			var span: Vector2 = cache[sx]
			if span.x < 0.0:
				continue
			var top := d.position.y + span.x * k
			var bottom := d.position.y + span.y * k
			if out.has(x):
				var old: Vector2 = out[x]
				out[x] = Vector2(minf(old.x, top), maxf(old.y, bottom))
			else:
				out[x] = Vector2(top, bottom)
	return out


## 技能外框不透明的部分在畫面上每一列的左右範圍：{列 y: Vector2(左, 右)}
func _slot_alpha_rows(img: Image, src: Rect2, dest: Rect2) -> Dictionary:
	var out := {}
	var k := dest.size.y / src.size.y
	for y in range(int(ceil(dest.position.y)), int(floor(dest.end.y))):
		var sy := clampi(int(src.position.y + (y + 0.5 - dest.position.y) / k), 0, img.get_height() - 1)
		var first := -1
		var last := -1
		for sx in range(int(src.position.x), int(src.end.x)):
			if img.get_pixel(sx, sy).a > Hud.FRAME_ALPHA_MIN:
				if first < 0:
					first = sx
				last = sx
		if first >= 0:
			out[y] = Vector2(dest.position.x + (first - src.position.x) * k, dest.position.x + (last + 1 - src.position.x) * k)
	return out


## 驗收 P2：第七夜能力圓章 6 → 4（影偶、星潛沒有圖示就被跳過）。每一夜開始時擁有幾個能力，HUD 就要顯示幾個
func _test_hud_abilities_each_night() -> void:
	var hud := Hud.new()
	var all_ids: Array = Journey.ABILITIES.keys()
	for n in Night.count() + 1:
		var owned := Journey.abilities_before(n)
		hud.abilities = owned
		var badges: Array = hud.ability_badges()
		var label := "第 %d 夜開始" % (n + 1) if n < Night.count() else "第七夜通關後"
		check(badges.size() == owned.size(), "%s：擁有 %d 個能力，HUD 顯示 %d 個" % [label, owned.size(), badges.size()])
		for i in badges.size():
			var badge: Dictionary = badges[i]
			check(String(badge.id) == String(owned[i]), "%s：第 %d 個圓章是 %s" % [label, i + 1, owned[i]])
			check(badge.kind != "none", "%s：%s 有圖可以畫" % [label, badge.id])
			check(Rect2(0, 0, 440, 130).encloses(badge.dest), "%s：%s 在左上一角" % [label, badge.id])
			if i > 0:
				check(not badges[i - 1].dest.intersects(badge.dest), "%s：圓章不互疊" % label)
	check(Journey.abilities_before(6).size() == 6, "第七夜開始時有六個能力")
	# 每一個能力都有圖：專用圖示，或暫代圓章（外環圖、圓心美術都在，不放大）
	var ring_path := Hud.UI_DIR + "ability_%d.webp" % Hud.ABILITY_RING_BASE
	check(ResourceLoader.exists(ring_path), "暫代圓章的外環圖在")
	for id in all_ids:
		check(Hud.ABILITY_ICONS.has(id) or Hud.ABILITY_STAND_INS.has(id), "%s 有圖示或暫代圓章" % id)
		if Hud.ABILITY_ICONS.has(id):
			check(ResourceLoader.exists(Hud.UI_DIR + "ability_%d.webp" % Hud.ABILITY_ICONS[id]), "%s 的圖示在" % id)
		if Hud.ABILITY_STAND_INS.has(id):
			var def: Dictionary = Hud.ABILITY_STAND_INS[id]
			check(not Hud.ABILITY_ICONS.has(id), "%s 有正式圖示就不用暫代" % id)
			check(ResourceLoader.exists(String(def.art)), "%s 暫代用的美術在" % id)
			if not ResourceLoader.exists(String(def.art)):
				continue
			var tex: Texture2D = load(String(def.art))
			var region: Rect2 = def.region
			check(Rect2(Vector2.ZERO, tex.get_size()).encloses(region), "%s 暫代取圖在圖裡（%s）" % [id, region])
			near(region.size.x, region.size.y, "%s 暫代取正方形" % id)
			var shown := Hud.ABILITY_SIZE * Hud.STAND_IN_ART_HALF * 2.0
			check(shown <= region.size.x, "%s 暫代美術縮小、不放大（%s ≤ %s）" % [id, shown, region.size.x])
			var uv := Hud.stand_in_uv(region, tex.get_size())
			check(uv.x >= 0.0 and uv.y >= 0.0 and uv.x + uv.z <= 1.0001 and uv.y + uv.w <= 1.0001, "%s 暫代 UV 在 0–1" % id)
	check(Hud.STAND_IN_ART_HALF >= Hud.STAND_IN_INNER_R, "暫代美術比圓心大，四角由圓形遮掉")
	hud.free()


## #28：第一夜截圖那一輪，主角爪擊把守像打進第二階段、夜殼長出來後幾格，自動試玩每 30 格一次的
## 「舉燈照 13 下」就把夜殼照碎，150 毫秒的拍照等待還沒到，nightshell 沒拍到。
## 這裡檢查：照 13 下真的會當場照碎（所以要擋）；截圖那一輪拍到前會擋、一般試玩和拍到之後不擋、最多擋 1 秒
func _test_nightshell_shot_hold() -> void:
	var main_script: GDScript = load("res://scripts/main.gd")
	var consts := main_script.get_script_constant_map()
	var hold_ms: float = consts.SHELL_SHOT_HOLD_MS
	var delay_ms: float = consts.NIGHTSHELL_SHOT_DELAY_MS
	Night.load_night(0)
	var boss := _awake_boss()
	var two := roundi(boss.boss_def.max_health * boss.boss_def.phase_two_at)
	boss.damage(boss.health - two, 3000.0)
	check(boss.phase == 2 and boss.shell_intact, "第一夜守像打到 60% 進第二階段長夜殼")
	var broke := false
	for i in 13:
		broke = boss.expose_shell(true, 100.0, 3020.0).broke or broke
	check(broke and not boss.shell_intact, "自動試玩照 13 下（1300 毫秒）會當場照碎夜殼")
	# 夜殼長出 20 毫秒（約一格）時自動試玩出手：截圖那一輪要先擋下
	check(main_script.call("hold_shell_for_shot", true, true, false, 20.0), "截圖那一輪、夜殼剛長出、還沒拍到：先不照碎")
	check(main_script.call("hold_shell_for_shot", true, true, false, delay_ms + 50.0), "等拍照的時間內都不照碎")
	check(not main_script.call("hold_shell_for_shot", false, true, false, 20.0), "一般自動試玩（不截圖）照常照碎，七夜試玩流程不變")
	check(not main_script.call("hold_shell_for_shot", true, true, true, 20.0), "nightshell 拍到之後照常照碎")
	check(not main_script.call("hold_shell_for_shot", true, false, false, 20.0), "沒有夜殼時不用擋")
	check(not main_script.call("hold_shell_for_shot", true, true, false, hold_ms), "擋超過 1 秒還沒拍到就照常照碎，頭目戰不會卡住")
	check(hold_ms >= delay_ms + 500.0, "最多擋的時間比拍照等待長得多（%d > %d 毫秒）" % [int(hold_ms), int(delay_ms)])


## #31：對話有選項時，玩家沒選、一直按往下（或連按下一句）不會自動跳到下一步
func _test_dialogue_choice_input() -> void:
	# 純邏輯：↑↓ 只移動，到頭到底停住
	var r := DialogueBox.choice_input(0, 3, false, true, false, -1, 1000.0)
	check(int(r.selected) == 1 and int(r.choose) == -1, "按下只移動、不選定")
	r = DialogueBox.choice_input(2, 3, false, true, false, -1, 1000.0)
	check(int(r.selected) == 2 and int(r.choose) == -1, "最後一個再按下：停住，不循環、不前進")
	r = DialogueBox.choice_input(0, 3, true, false, false, -1, 1000.0)
	check(int(r.selected) == 0 and int(r.choose) == -1, "第一個再按上：停住")
	# 選項剛出現 0.25 秒內確認、數字鍵都不算
	r = DialogueBox.choice_input(1, 3, false, false, true, -1, 100.0)
	check(int(r.choose) == -1, "選項出現 0.1 秒就按確認：不選")
	r = DialogueBox.choice_input(1, 3, false, false, true, -1, 249.0)
	check(int(r.choose) == -1, "選項出現 0.249 秒按確認：不選")
	r = DialogueBox.choice_input(1, 3, false, false, true, -1, 250.0)
	check(int(r.choose) == 1, "0.25 秒後按確認：選定目前這個")
	r = DialogueBox.choice_input(0, 3, false, false, false, 2, 100.0)
	check(int(r.choose) == -1, "選項剛出現按數字鍵：不選")
	r = DialogueBox.choice_input(0, 3, false, false, false, 2, 300.0)
	check(int(r.choose) == -1 and int(r.selected) == 2, "按 3：游標移到第三個，但不選定（只有 Enter 或點擊才選，Kai 12/18）")
	# 滑鼠點選項：和 Enter 一樣受 0.25 秒防連按保護
	r = DialogueBox.choice_input(0, 3, false, false, false, -1, 100.0, 1)
	check(int(r.choose) == -1 and int(r.selected) == 1, "選項剛出現就點：只移過去、不選")
	r = DialogueBox.choice_input(0, 3, false, false, false, -1, 300.0, 1)
	check(int(r.choose) == 1, "0.25 秒後點第二個：選第二個")
	r = DialogueBox.choice_input(0, 3, false, false, false, -1, 300.0, 5)
	check(int(r.choose) == -1, "點到不存在的選項：不選")
	var lay := DialogueBox.layout(3)
	for i in 3:
		var at := Vector2(DialogueBox.TEXT_X + 40.0, float(lay.rows[i]))
		check(DialogueBox.choice_at(lay, at) == i, "點第 %d 個選項的字：對到第 %d 個" % [i + 1, i + 1])
	check(DialogueBox.choice_at(lay, Vector2(DialogueBox.TEXT_X + 40.0, float(lay.rows[0]) - 40.0)) == -1, "點選項上面的台詞：不算選項")
	near(DialogueBox.CHOICE_GUARD_MS, 250.0, "防連按 0.25 秒")
	# 確認鍵只有 Enter（和手把 A）：E 是開始對話、Space 是跳躍、X/J 是攻擊，都不推進台詞（Kai 12/18）
	check(DialogueBox.CONFIRM_KEYS == [KEY_ENTER, KEY_KP_ENTER] and DialogueBox.CONFIRM_PAD_BUTTON == JOY_BUTTON_A, "對話確認：Enter、數字鍵盤 Enter、手把 A")
	for code in [KEY_E, KEY_SPACE, KEY_X, KEY_J, KEY_UP, KEY_DOWN, KEY_W, KEY_S]:
		check(not DialogueBox.CONFIRM_KEYS.has(code), "%s 不推進對話" % OS.get_keycode_string(code))
	check(DialogueBox.CONTINUE_HINT.begins_with("Enter 繼續"), "提示寫「Enter 繼續」")
	var src := FileAccess.get_file_as_string("res://scripts/ui/dialogue_box.gd")
	check(not src.contains("\"E 繼續") and not src.contains("is_action_just_pressed(\"interact"), "對話框不再用 E 推進")
	# 整段走一次（不放進場景，只走邏輯）：第一句 → 三個選項 → 結尾
	var talk := {"start": "a", "nodes": {
		"a": {"speaker": "白貓", "text": "第一句", "next": "b"},
		"b": {"speaker": "白貓", "text": "要怎麼做？", "choices": [
			{"text": "甲", "next": "c"}, {"text": "乙", "next": "c"}, {"text": "丙", "next": "c"}]},
		"c": {"speaker": "白貓", "text": "好。"},
	}}
	var box := DialogueBox.new()
	box.open(Dialogue.new("test", talk), 0.0)
	var idle := {"up": false, "down": false, "confirm": false, "number": -1}
	var down := idle.duplicate()
	down.down = true
	var ok := idle.duplicate()
	ok.confirm = true
	box.step_with(300.0, ok)
	check(box.dialogue.node_id == "b", "按確認：第一句走到選項")
	# 連按「下一句」的人：選項才出現 0.16 秒又按一次
	box.step_with(460.0, ok)
	check(box.dialogue.node_id == "b", "選項剛出現就再按確認：不會選第一個")
	for i in 12:
		box.step_with(500.0 + i * 40.0, down)
	check(box.dialogue.node_id == "b", "一直按往下：停在選項，不自動前進")
	check(box.selected == 2, "一直按往下：停在最後一個（選中 %d）" % box.selected)
	for i in 5:
		box.step_with(1000.0 + i * 40.0, idle)
	check(box.dialogue.node_id == "b", "不按確認就一直等")
	box.step_with(1300.0, ok)
	# 試玩回報 #9：選定後先把白貓說的那句顯示出來，再按一次才往下走
	check(box.dialogue.node().get("text", "") == "丙" and box.dialogue.node().get("speaker", "") == "白貓" and box.dialogue.choices().is_empty(),
		"按確認選定：先顯示白貓說的「丙」")
	box.step_with(1700.0, ok)
	check(box.dialogue.node_id == "c", "按確認才選定、往下走")
	box.free()
	# 觸控確認鍵：press_confirm() 只讓下一格算一次確認，之後放開不會連跳
	var tbox := DialogueBox.new()
	tbox.open(Dialogue.new("test", talk), 0.0)
	tbox.press_confirm()
	tbox.step(300.0)
	check(tbox.dialogue.node_id == "b", "press_confirm() 推進對話（觸控確認鍵）")
	tbox.step(500.0)
	check(tbox.dialogue.node_id == "b", "press_confirm() 只生效一次")
	tbox.free()


## #32：台詞以字為單位換行，不超出對話框；掃 data/story/*.json 每一句
func _test_dialogue_wrap() -> void:
	var font := DialogueBox.ui_font()
	var size := DialogueBox.LINE_SIZE
	var width := DialogueBox.TEXT_W
	var line_h := font.get_height(size)
	var screen := Rect2(0, 0, 1280, 720)
	# 總監截圖那句（白貓旁白）
	var cat := "（石門倒下，後面是一條噩夢織成的河，流向村子最邊上那幾扇窗。）"
	var lines := DialogueBox.wrap_text(cat, font, size, width)
	check(lines.size() >= 2, "白貓那句換成 %d 行（之前一行衝出去）" % lines.size())
	check("".join(lines) == cat, "換行不吃字、不多字")
	for i in range(1, lines.size()):
		check(not DialogueBox.NO_LINE_START.contains(lines[i].left(1)), "第 %d 行開頭不是標點（%s）" % [i + 1, lines[i]])
	# 沒有空白的中文長句也會斷（不靠斷詞）
	var longline := "一".repeat(80)
	var cut := DialogueBox.wrap_text(longline, font, size, width)
	check(cut.size() >= 3, "八十個字斷成 %d 行" % cut.size())
	for l in cut:
		check(font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= width, "每行不超過寬度")
	# 文字區右邊界在面板文字區裡（藤葉以內）
	check(DialogueBox.TEXT_X + width <= DialogueBox.layout(0).text.end.x + 0.01, "台詞寬度在面板文字區裡")
	# 劇本每句
	var dir := DirAccess.open("res://data/story")
	check(dir != null, "讀得到 data/story")
	if dir == null:
		return
	var count := 0
	var longest := ""
	for file in dir.get_files():
		if not file.ends_with(".json"):
			continue
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/" + file))
		if not data is Dictionary:
			check(false, "%s 讀不到" % file)
			continue
		var talks: Dictionary = data.get("talks", {})
		for tid in talks:
			var nodes: Dictionary = talks[tid].get("nodes", {})
			for nid in nodes:
				var node: Dictionary = nodes[nid]
				var text := String(node.get("text", ""))
				if text == "":
					continue
				count += 1
				if text.length() > longest.length():
					longest = text
				var w := DialogueBox.wrap_text(text, font, size, width)
				var where := "%s %s/%s" % [file, tid, nid]
				check(w.size() <= DialogueBox.MAX_LINES, "%s 換成 %d 行，不超過 %d 行" % [where, w.size(), DialogueBox.MAX_LINES])
				check("".join(w).replace(" ", "") == text.replace(" ", "").replace("\n", ""), "%s 換行不吃字" % where)
				for l in w:
					var lw := font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
					check(lw <= width, "%s 每行寬 %d 不超過 %d" % [where, lw, width])
				var choices: Array = node.get("choices", [])
				for at_top in [false, true]:
					var lay := DialogueBox.layout(choices.size(), w.size(), line_h, at_top)
					check(screen.encloses(lay.frame), "%s 面板在畫面裡" % where)
					var bottom: float = lay.line.y + (w.size() - 1) * line_h + font.get_descent(size)
					check(bottom <= lay.text.end.y, "%s 最後一行在文字區裡" % where)
					if choices.is_empty():
						check(lay.more.y - 18.0 >= bottom, "%s 「繼續」不壓台詞" % where)
					else:
						check(float(lay.rows[0]) - 14.0 >= bottom, "%s 選項不壓台詞" % where)
				for ci in choices.size():
					var label := DialogueBox.choice_label(ci, String(choices[ci].text))
					var cs := DialogueBox.choice_font_size(font, label)
					var cw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, cs).x
					check(cw <= DialogueBox.CHOICE_TEXT_W, "%s 選項 %d 寬 %d 放得進（字級 %d）" % [where, ci + 1, cw, cs])
					# 高亮條右邊的菱形從 (752-640)*0.75 = 84 開始，字不能壓上去
					var bar := DialogueBox.choice_bar(400.0)
					check(DialogueBox.TEXT_X + cw <= bar.end.x - 84.0, "%s 選項 %d 不壓高亮條右邊的菱形" % [where, ci + 1])
	check(count > 20, "掃到 %d 句台詞" % count)
	print("  最長台詞 %d 字：%s → %d 行" % [longest.length(), longest, DialogueBox.wrap_text(longest, font, size, width).size()])


## #35：小怪普通攻擊不顯示地面範圍預警，改用預備（後仰停住、閃白）→出手→收招讓玩家讀出來
func _test_enemy_attack_rhythm() -> void:
	var doll_src := FileAccess.get_file_as_string("res://scripts/enemies/straw_doll.gd")
	check(doll_src != "" and not doll_src.contains("\"ground_warn\""), "小怪不畫 ground_warn")
	check(FileAccess.get_file_as_string("res://scripts/boss/stone_gate.gd").contains("\"ground_warn\""), "頭目大招預警保留")
	# 每一夜每一種小怪：預備裡停住的時間 0.3–0.4 秒，後仰至少 0.12 秒
	var seen := {}
	for def in Night.all:
		for spawn in def.get("enemies", []):
			var arch: Dictionary = spawn.get("archetype", {})
			if not arch.has("windup_ms"):
				continue
			var wt := EnemyBrain.new(arch).telegraph_ms()
			if seen.has(wt):
				continue
			seen[wt] = true
			var hold := EnemyRhythm.hold_ms(wt)
			check(hold >= 300.0 and hold <= 400.0, "預備 %d 毫秒：停住 %d 毫秒在 300–400" % [wt, hold])
			check(EnemyRhythm.coil_ms(wt) >= 120.0, "預備 %d 毫秒：後仰至少 120" % wt)
			near(EnemyRhythm.coil_ms(wt) + hold, wt, "後仰＋停住＝預備總長（不改資料的長度）")
	check(seen.size() >= 3, "檢查了 %d 種預備長度" % seen.size())
	var total := 520.0
	var coil := EnemyRhythm.coil_ms(total)
	# 後仰：越來越往後
	var c0 := EnemyRhythm.phase("windup", 10.0, total, 99999.0)
	var c1 := EnemyRhythm.phase("windup", coil - 10.0, total, 99999.0)
	check(c0.name == "coil" and c1.name == "coil", "預備一開始是後仰")
	check(float(EnemyRhythm.pose(c1, 0.0).lean) < float(EnemyRhythm.pose(c0, 0.0).lean) - 0.08, "後仰越來越往後")
	# 停住：幾乎不動，一開始閃一下白（比受擊閃光淡），之後不閃
	var h0 := EnemyRhythm.phase("windup", coil + 1.0, total, 99999.0)
	var h1 := EnemyRhythm.phase("windup", total - 5.0, total, 99999.0)
	check(h0.name == "hold" and h1.name == "hold", "後仰完停住到出手")
	check(absf(float(EnemyRhythm.pose(h0, 0.0).lean) - float(EnemyRhythm.pose(h1, 333.0).lean)) < 0.03, "停住時身體幾乎不動")
	var flash := EnemyRhythm.tell_flash(h0)
	check(flash > 0.15 and flash < HitFlash.PEAK, "停住那一刻閃白 %.2f（比受擊 %.2f 淡）" % [flash, HitFlash.PEAK])
	near(EnemyRhythm.tell_flash(h1), 0.0, "停住後段不閃")
	near(EnemyRhythm.tell_flash(c1), 0.0, "後仰時不閃")
	# 出手：一下子撲到前面
	var s0 := EnemyRhythm.phase("recover", 99999.0, total, 10.0)
	var s1 := EnemyRhythm.phase("recover", 99999.0, total, 80.0)
	check(s0.name == "strike" and s1.name == "strike", "出手那一刻")
	check(float(EnemyRhythm.pose(s1, 0.0).lean) > 0.15, "出手往前撲")
	# 收招：垂頭（settle）再慢慢回待機（return），一直動到 recover_ms 結束（第二輪 A6：之前 420 毫秒後就沒有動作）
	var r0 := EnemyRhythm.phase("recover", 99999.0, total, 260.0)
	var r1 := EnemyRhythm.phase("recover", 99999.0, total, 440.0)
	var r2 := EnemyRhythm.phase("recover", 99999.0, total, 600.0)
	check(r0.name == "settle" and r1.name == "settle" and r2.name == "return", "出手後收招：垂頭再回待機")
	check(float(EnemyRhythm.pose(r1, 0.0).lean) < float(EnemyRhythm.pose(r0, 0.0).lean), "收招慢慢回正")
	check(float(EnemyRhythm.pose(r2, 0.0).lean) < float(EnemyRhythm.pose(r1, 0.0).lean), "回待機繼續回正")
	check(EnemyRhythm.phase("recover", 99999.0, total, 650.0).name == "", "收招完站好")
	check(EnemyRhythm.phase("stagger", 99999.0, total, 50.0).name == "", "出手時被打成硬直：不再擺出手姿勢")
	# 草偶真的用這套姿勢；預備中的硬直照舊抖
	near(float(StrawDoll.pose("windup", 0.0, 0.0, h0).lean), float(EnemyRhythm.pose(h0, 0.0).lean), "草偶預備姿勢照節奏", 0.001)
	# 照實際的大腦跑一次：預備 → 出手事件 → 收招，節奏照時間走
	var brain := EnemyBrain.new(Night.STRAW_DOLL)
	var events: Array = brain.step(_enemy_input(0.0, 100.0, 140.0)).events
	check(_types(events) == ["telegraph"], "靠近先預備")
	var dur := float(events[0].duration_ms)
	check(EnemyRhythm.phase(brain.mode, dur - 1.0, dur, 99999.0).name == "hold", "出手前最後一刻還停著")
	events = brain.step(_enemy_input(dur, 100.0, 140.0)).events
	check(_types(events) == ["strike"], "預備完出手")
	check(EnemyRhythm.phase(brain.mode, 99999.0, dur, 0.0).name == "strike", "出手後進入撲擊姿勢")



func _test_boss_fall_timeline() -> void:
	var m := EnemyFx.FALL_POSE
	# 0–120 停住（頓幀那一格），門心放大到 0.3、全亮，hit_spark 一閃
	var f0 := EnemyFx.boss_fall(0.0, m)
	check(String(f0.frame) == "" and float(f0.shake) == 0.0 and float(f0.lift) == 0.0, "0 毫秒停在被打倒那一格")
	near(float(f0.heart_k), 0.3, "門心放大到 0.3 倍")
	check(float(f0.heart_a) == 1.0 and float(f0.spark_a) > 0.9, "門心全亮、hit_spark 一閃")
	near(EnemyFx.boss_fall(119.0, m).shake, 0.0, "120 毫秒前不晃")
	# 120–450 只左右晃（≤ 6 px，越晃越小），不轉、不壓
	var max_early := 0.0
	var max_late := 0.0
	for t in range(120, 450, 5):
		var f := EnemyFx.boss_fall(float(t), m)
		check(absf(float(f.shake)) <= 6.0, "晃動 ≤ 6 px（%d 毫秒）" % t)
		if t < 250:
			max_early = maxf(max_early, absf(float(f.shake)))
		elif t > 350:
			max_late = maxf(max_late, absf(float(f.shake)))
	check(max_early > 2.0 and max_late < max_early * 0.5, "晃動幅度衰減（前段 %.1f、後段 %.1f）" % [max_early, max_late])
	check(String(EnemyFx.boss_fall(449.0, m).frame) == "", "450 前還是被打倒那一格")
	# 450 換跪地、抬 28 px，110 ms ease-in 落到地面（越掉越快）
	var f450 := EnemyFx.boss_fall(450.0, m)
	check(String(f450.frame) == "pose_5" and float(f450.shake) == 0.0, "450 換跪地、不再晃")
	near(float(f450.lift), 28.0, "換圖當下抬 28 px")
	var a := float(EnemyFx.boss_fall(450.0, m).lift) - float(EnemyFx.boss_fall(505.0, m).lift)
	var b := float(EnemyFx.boss_fall(505.0, m).lift) - float(EnemyFx.boss_fall(559.0, m).lift)
	check(a < b, "落下越掉越快（ease-in：前半掉 %.1f、後半掉 %.1f）" % [a, b])
	near(float(EnemyFx.boss_fall(560.0, m).lift), 0.0, "560 落到地面")
	check(float(EnemyFx.boss_fall(630.0, m).lift) > 2.0, "落地彈一下")
	for t in [700.0, 900.0, 1500.0, 1799.0, 1800.0, 5000.0]:
		var f := EnemyFx.boss_fall(t, m)
		check(String(f.frame) == "pose_5" and float(f.lift) == 0.0 and float(f.shake) == 0.0, "%d 毫秒靜止跪地（對話中留著當殘骸）" % t)
	# 顏色：450 前原色，450–1300 漸變到冷灰，最暗 ≥ 0.72（不再乘到 55%）
	near(float(EnemyFx.boss_fall(400.0, m).grey), 0.0, "450 前不變色")
	near(float(EnemyFx.boss_fall(1300.0, m).grey), 1.0, "1300 變到冷灰")
	var cold := EnemyFx.boss_fall_tint(Color.WHITE, 1.0)
	check(cold.b >= cold.r and minf(cold.r, minf(cold.g, cold.b)) >= 0.72, "冷灰 %s 最暗 ≥ 0.72" % cold)
	# 門心 450–600 熄
	check(float(EnemyFx.boss_fall(450.0, m).heart_a) > 0.3 and float(EnemyFx.boss_fall(600.0, m).heart_a) == 0.0, "門心 450–600 熄滅")
	# 落地衝擊：560 頓 60、震 8 px／250 ms，只觸發一次
	var hits := EnemyFx.boss_fall_impacts(m)
	check(hits.size() == 1 and float(hits[0].at) == 560.0 and float(hits[0].hitstop) == 60.0, "560 落地頓幀 60")
	check(float(hits[0].shake_px) == 8.0 and float(hits[0].shake_ms) == 250.0, "落地鏡頭震 8 px、250 毫秒")
	check(EnemyFx.crossed(550.0, 566.0, 560.0) and not EnemyFx.crossed(560.0, 576.0, 560.0), "落地只觸發一次")
	check(EnemyFx.BOSS_DEFEAT_HITSTOP_MS == 120.0 and EnemyFx.BOSS_DEFEAT_HITSTOP_MS <= HitStop.MAX_MS, "打倒頓幀 120（不超過上限）")
	check(EnemyFx.BOSS_FALL_MS == 1800.0, "總長維持 1.8 秒，結尾對話時機不變")
	# 鏡頭震動衰減到 0
	var c0 := EnemyFx.camera_shake(5.0, 8.0, 250.0)
	check(c0.length() > 0.0 and absf(c0.x) <= 8.0 and absf(c0.y) <= 4.0, "鏡頭震 ≤ 8 px")
	check(EnemyFx.camera_shake(250.0, 8.0, 250.0) == Vector2.ZERO and EnemyFx.camera_shake(-1.0, 8.0, 250.0) == Vector2.ZERO, "震完回原位")
	check(EnemyFx.camera_shake(200.0, 8.0, 250.0).length() <= 8.0 * 0.2 * 1.2, "震動越來越小")
	# 只有一張圖的頭目（第二到七夜）：不換圖、不抬，但晃、變灰、落地衝擊照樣
	var single := EnemyFx.boss_fall(500.0, EnemyFx.FALL_SINGLE)
	check(String(single.frame) == "" and float(single.lift) == 0.0, "只有一張圖：不換圖、不抬")
	# A3：灰塵 560 左右各一張，0.42 倍、0.7 不透明，往外移、放大、淡出
	var d0 := EnemyFx.boss_dust(560.0, 120.0, 400.0, m)
	check(d0.size() == 2 and absf(float(d0[0].scale) - 0.42) < 0.01 and absf(float(d0[0].alpha) - 0.7) < 0.01, "落地兩側灰塵 0.42 倍、0.7")
	check(float(d0[0].x) < 0.0 and float(d0[1].x) > 0.0, "左右各一張")
	var d1 := EnemyFx.boss_dust(1000.0, 120.0, 400.0, m)
	check(absf(float(d1[1].x)) > absf(float(d0[1].x)) + 40.0 and float(d1[1].scale) > 0.5 and float(d1[1].alpha) < 0.2, "灰塵往外移 60 px、放大到 0.55、淡出")
	check(EnemyFx.boss_dust(400.0, 120.0, 400.0, m).is_empty(), "落地前沒有灰塵（拿掉一路長大的那組）")
	var land := EnemyFx.boss_wave2_land_ms(120.0, 400.0, m)
	var d2 := EnemyFx.boss_dust(land + 10.0, 120.0, 400.0, m)
	check(d2.size() >= 1 and float(d2[d2.size() - 1].x) == 0.0 and float(d2[d2.size() - 1].scale) < 0.4, "第二波碎石落地補一張置中小灰塵（約 %d 毫秒）" % int(land))
	# 守像程式：倒下時 rotation、scale 都照 boss_fall（0、等比），換圖照 frame
	var gate_src := FileAccess.get_file_as_string("res://scripts/boss/stone_gate.gd")
	check(gate_src.contains("sprite.rotation = float(fall.rot)") and gate_src.contains("base_scale * float(fall.sx), base_scale * float(fall.sy)"), "守像倒下照 boss_fall 擺（不轉、等比）")
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	check(main_src.contains("hitstop.request(EnemyFx.BOSS_DEFEAT_HITSTOP_MS)") and main_src.contains("camera.offset = feel.offset(now)"), "main 接上打倒頓幀和鏡頭震動")


func _test_boss_debris() -> void:
	var rock := Rect2(0, 0, 405, 277)
	for r in EnemyFx.ROCK_PIECES:
		check(rock.encloses(r) and r.size.x < 120.0 and r.size.y < 120.0, "碎石框 %s 在 rock_chips 裡、是單顆不是整團" % r)
	check(FxArt.meta("rock_chips").get("w", 0) == 405 and FxArt.meta("rock_chips").get("h", 0) == 277, "rock_chips 尺寸 405×277（框照這張圖量的）")
	for mode in [EnemyFx.FALL_POSE, EnemyFx.FALL_ART]:
		var pieces := EnemyFx.boss_pieces(120.0, 400.0, mode)
		check(pieces.size() == (11 if mode == EnemyFx.FALL_ART else 10), "%s 碎石兩波 %d 顆" % [mode, pieces.size()])
		for i in pieces.size():
			var pc: Dictionary = pieces[i]
			check(float(pc.scale) <= 0.42, "碎石縮放 ≤ 0.42")
			if i < 6:
				check(float(pc.start) == 560.0 and float(pc.v0.y) < -200.0, "第一波 560 毫秒往上噴")
				check(signf(float(pc.v0.x)) == signf(float(pc.p0.x)) and absf(float(pc.v0.x)) >= 120.0, "第一波往外噴")
			else:
				check(float(pc.start) >= 900.0 and absf(float(pc.v0.x)) <= 40.0 and float(pc.p0.y) <= -300.0, "第二波從拱門高度往下掉")
	# 每顆：不掉到地面下、落地彈一次、第二次碰地停住、停了以後不滑、躺 500 毫秒後 300 毫秒淡出
	var pieces := EnemyFx.boss_pieces(120.0, 400.0, EnemyFx.FALL_POSE)
	for i in pieces.size():
		var pc: Dictionary = pieces[i]
		var r := float(pc.r)
		var stop := EnemyFx.piece_stop_ms(pc)
		var landings := 0
		var was_low := false
		for t in range(0, int(stop) + 40, 4):
			var st := EnemyFx.piece_state(pc, float(t))
			check(float(st.pos.y) <= -r + 0.01, "碎石 %d 在 %d 毫秒沒掉到地面下" % [i, t])
			var low := absf(float(st.pos.y) + r) < 0.5
			if low and not was_low:
				landings += 1
			was_low = low
		check(landings >= 1 and landings <= 2, "碎石 %d 落地彈一次（碰地 %d 次）" % [i, landings])
		var s0 := EnemyFx.piece_state(pc, stop + 20.0)
		var s1 := EnemyFx.piece_state(pc, stop + 450.0)
		check(s0.stopped and s0.pos == s1.pos and float(s0.rot) == float(s1.rot), "碎石 %d 停住後不橫滑、不轉" % i)
		check(float(s1.alpha) == 1.0 and float(EnemyFx.piece_state(pc, stop + 650.0).alpha) < 1.0, "躺 500 毫秒才淡")
		near(float(EnemyFx.piece_state(pc, stop + 801.0).alpha), 0.0, "300 毫秒淡完")
	# 第一波彈起來那一下真的離地
	var pc0: Dictionary = pieces[0]
	var mid := (EnemyFx.piece_stop_ms(pc0) + 380.0) / 2.0
	var hop := false
	for t in range(0, int(EnemyFx.piece_stop_ms(pc0)), 4):
		var st := EnemyFx.piece_state(pc0, float(t))
		if st.landed and float(st.pos.y) < -float(pc0.r) - 1.0:
			hop = true
	check(hop, "碰地後彈起來一次（%d）" % int(mid))
	# 守像程式不再把整張 rock_chips 當一顆碎片畫
	var gate_src := FileAccess.get_file_as_string("res://scripts/boss/stone_gate.gd")
	check(gate_src.contains("draw_region(layer, \"rock_chips\"") and not gate_src.contains("EnemyFx.debris("), "碎石用 draw_region 切單顆")


func _test_doll_death_pieces() -> void:
	# 身體：0–90 停住；90–220 換走路第 3 格、退 10 px、後仰到 0.12 後停住；220–420 淡出
	var d0 := EnemyFx.doll_death(50.0)
	check(int(d0.frame) == -1 and float(d0.alpha) == 1.0, "頓幀時停在被打倒那一格")
	var d1 := EnemyFx.doll_death(220.0)
	check(int(d1.frame) == 3 and absf(float(d1.shift) - 10.0) < 0.01 and absf(float(d1.lean) - 0.12) < 0.001, "220 毫秒：第 3 格、退 10 px、後仰 0.12")
	near(float(EnemyFx.doll_death(300.0).lean), 0.12, "之後停住不再倒")
	check(float(EnemyFx.doll_death(320.0).alpha) > 0.5 and float(EnemyFx.doll_death(420.0).alpha) == 0.0, "220–420 淡出")
	# 碎片：不用中間那塊正面大面具；S1 面具碎片 120 毫秒從頭部往後上方彈出，S2–S6 稻草 240 毫秒從身體中心噴
	var big_mask := Rect2(255, 40, 220, 260)
	for r in EnemyFx.STRAW_PIECES:
		check(Rect2(0, 0, 487, 344).encloses(r) and not r.intersects(big_mask), "稻草框 %s 不含中間的大面具" % r)
	var pieces := EnemyFx.doll_pieces(150.0, 1.0)
	check(pieces.size() == 6, "六塊碎片")
	check(float(pieces[0].start) == 120.0 and float(pieces[0].p0.y) < -100.0 and float(pieces[0].v0.x) > 0.0, "面具碎片 120 毫秒從頭部往背對主角的方向彈出")
	for i in range(1, 6):
		check(float(pieces[i].start) == 240.0 and absf(float(pieces[i].p0.y) + 75.0) < 0.1, "稻草 240 毫秒從身體中心噴")
	# 各自飛：同一時間速度、方向不一樣（不是一張貼紙一起平移）
	var at := EnemyFx.pieces_at(pieces, 420.0)
	var dirs := {}
	for st in at:
		dirs[signf(float(st.pos.x))] = true
	check(at.size() == 6 and dirs.size() == 2, "碎片往左右兩邊各自飛")
	check(Vector2(at[1].pos - at[2].pos).length() > 10.0, "碎片位置各不相同")
	# 落地就停（稻草不彈），不掉到地面下；所有碎片在 DOLL_DEATH_MS 前淡完
	for k in [1.0, 1.25]:
		for pc in EnemyFx.doll_pieces(150.0 * k, k):
			var stop := EnemyFx.piece_stop_ms(pc)
			for t in range(0, int(stop) + 20, 5):
				check(float(EnemyFx.piece_state(pc, float(t)).pos.y) <= -float(pc.r) + 0.01, "碎片不掉到地面下")
			var s0 := EnemyFx.piece_state(pc, stop + 10.0)
			check(s0.stopped and s0.pos == EnemyFx.piece_state(pc, stop + 300.0).pos, "碎片落地就停")
			check(float(pc.start) + stop + 650.0 < EnemyFx.DOLL_DEATH_MS, "碎片在倒地動畫播完前淡完（大小 %.2f）" % k)
	# 灰塵、火花
	check(float(EnemyFx.doll_dust(200.0, true).alpha) == 0.0 and absf(float(EnemyFx.doll_dust(300.0, true).alpha) - 0.45) < 0.01, "300 毫秒腳邊灰塵 0.45")
	check(float(EnemyFx.doll_dust(300.0, true).scale) == 0.16 and float(EnemyFx.doll_dust(300.0, false).scale) == 0.18, "草偶灰塵 0.16、其他 0.18")
	check(EnemyFx.death_spark(0.0) == 1.0 and EnemyFx.death_spark(120.0) == 0.0, "其他敵人倒下 hit_spark 一閃 120 毫秒")
	# A5：分種類——有自己側面圖的敵人不噴稻草；用草偶圖（含借圖染色）的才噴
	var own := 0
	var straw := 0
	for def in Night.all:
		for spawn in def.get("enemies", []):
			var arch: Dictionary = spawn.get("archetype", {})
			var path := StrawDoll.texture_for(str(arch.get("id", "")))
			if path == StrawDoll.TEXTURE_PATH:
				straw += 1
				check(StrawDoll.sheds_straw(path), "%s 用草偶圖：噴稻草" % arch.get("id", ""))
			else:
				own += 1
				check(not StrawDoll.sheds_straw(path), "%s 有自己的圖：不噴稻草面具" % arch.get("id", ""))
	check(own > 0 and straw > 0, "七夜裡兩種都有（自己圖 %d、草偶圖 %d）" % [own, straw])
	check(not StrawDoll.sheds_straw("res://assets/enemies/bell-thief-side.webp"), "駝鈴盜不噴稻草")
	var doll_src := FileAccess.get_file_as_string("res://scripts/enemies/straw_doll.gd")
	check(not doll_src.contains("draw_at(self, \"straw_scraps\""), "不再整張 straw_scraps 貼在身上")
	check(doll_src.contains("if straw():") and doll_src.contains("not straw()"), "死亡碎片照種類分")


func _test_attack_frames_and_squash() -> void:
	var total := 520.0
	var coil := EnemyRhythm.coil_ms(total)
	# 借走路格：預備第 3 格、出手和垂頭第 4 格、回待機第 0 格
	check(int(EnemyRhythm.pose(EnemyRhythm.phase("windup", 10.0, total, 99999.0), 0.0).frame) == 3, "預備第 3 格（雙腳併攏）")
	check(int(EnemyRhythm.pose(EnemyRhythm.phase("windup", total - 1.0, total, 99999.0), 0.0).frame) == 3, "停住第 3 格")
	check(int(EnemyRhythm.pose(EnemyRhythm.phase("recover", 99999.0, total, 10.0), 0.0).frame) == 4, "出手第 4 格（大跨步）")
	check(int(EnemyRhythm.pose(EnemyRhythm.phase("recover", 99999.0, total, 300.0), 0.0).frame) == 4, "垂頭第 4 格")
	check(int(EnemyRhythm.pose(EnemyRhythm.phase("recover", 99999.0, total, 500.0), 0.0).frame) == 0, "回待機第 0 格")
	# 預備：往後傾到 -0.18、退 8 px，拿掉 1.08 拉高（sy ≤ 1.04）
	var hold := EnemyRhythm.pose(EnemyRhythm.phase("windup", coil + 20.0, total, 99999.0), 0.0)
	near(float(hold.lean), -0.18, "後仰到 -0.18")
	near(float(hold.shift), -8.0, "重心往後退 8 px")
	check(float(hold.sy) <= 1.04 and float(hold.sx) >= 0.98, "預備拉高 ≤ 4%")
	# 停住：前段完全不動，只有最後 100 毫秒抖 ≤ 1.5 px
	var still := true
	for t in range(int(coil) + 1, int(total) - 100, 10):
		var p := EnemyRhythm.pose(EnemyRhythm.phase("windup", float(t), total, 99999.0), float(t) * 3.1)
		still = still and absf(float(p.shift) + 8.0) < 0.001 and float(p.lean) == -0.18
	check(still, "停住前段完全不動（這一拍最好讀）")
	var shook := 0.0
	for t in range(int(total) - 99, int(total), 3):
		var p := EnemyRhythm.pose(EnemyRhythm.phase("windup", float(t), total, 99999.0), float(t) * 7.0)
		shook = maxf(shook, absf(float(p.shift) + 8.0))
	check(shook > 0.2 and shook <= 1.5, "最後 100 毫秒抖 %.2f px（≤ 1.5）" % shook)
	# 出手：一格內前傾 0.22；撲擊距離 70 毫秒內補間走完（不再一格瞬移），之後定住到 220
	var s0 := EnemyRhythm.pose(EnemyRhythm.phase("recover", 99999.0, total, 0.0), 0.0)
	check(float(s0.lean) == 0.22 and float(s0.lag) == 1.0, "出手那一格前傾 0.22，圖還在原地（撲擊距離還沒走）")
	var s35 := EnemyRhythm.pose(EnemyRhythm.phase("recover", 99999.0, total, 35.0), 0.0)
	check(float(s35.lag) > 0.0 and float(s35.lag) < 0.5, "35 毫秒走了一大半（ease-out）")
	var s70 := EnemyRhythm.pose(EnemyRhythm.phase("recover", 99999.0, total, 70.0), 0.0)
	var s200 := EnemyRhythm.pose(EnemyRhythm.phase("recover", 99999.0, total, 200.0), 0.0)
	check(float(s70.lag) == 0.0 and float(s200.lag) == 0.0 and float(s200.lean) == 0.22, "70 毫秒走完、定住到 220")
	var prev := 2.0
	var mono := true
	for t in range(0, 71, 5):
		var lag := float(EnemyRhythm.pose(EnemyRhythm.phase("recover", 99999.0, total, float(t)), 0.0).lag)
		mono = mono and lag <= prev
		prev = lag
	check(mono, "撲擊補間一路往前，不倒退")
	check(Tuning.FEEL.enemy_strike_ms == 220.0 and Tuning.FEEL.enemy_lunge_ms == 70.0, "出手 220、撲擊補間 70")
	# 收招：垂頭 0.22 → 0.12、sy 0.97，再回待機；一直動到 recover_ms（650）
	var e450 := EnemyRhythm.pose(EnemyRhythm.phase("recover", 99999.0, total, 449.0), 0.0)
	check(absf(float(e450.lean) - 0.12) < 0.01 and absf(float(e450.sy) - 0.97) < 0.01, "垂頭到 0.12、sy 0.97")
	var e640 := EnemyRhythm.pose(EnemyRhythm.phase("recover", 99999.0, total, 640.0), 0.0)
	check(float(e640.lean) < 0.01 and float(e640.lean) >= 0.0, "650 前回到待機")
	# 判定時機、預備總長、資料都沒動（第一輪的切法保留）
	check(Tuning.FEEL.enemy_hold_ms == 350.0 and EnemyRhythm.hold_ms(total) == 350.0, "停住時間照第一輪（350）")
	var doll_src := FileAccess.get_file_as_string("res://scripts/enemies/straw_doll.gd")
	check(doll_src.contains("position.x += float(event.direction) * float(event.lunge_px)"), "判定照舊用出手那一刻撲擊後的位置")
	check(not doll_src.contains("\"ground_warn\""), "小怪還是不畫地面預警（第一輪 #35，總監決定）")
	# A7：每一段、每一種模式的壓扁拉長都在 ±6%；受擊時只取受擊那一組，不和攻擊相乘
	for nm in ["coil", "hold", "strike", "settle", "return"]:
		for p in [0.0, 0.5, 1.0]:
			var pz := EnemyRhythm.pose({"name": nm, "p": p, "t": p * 200.0, "dur": 200.0}, 0.0)
			check(absf(float(pz.sx) - 1.0) <= 0.0601 and absf(float(pz.sy) - 1.0) <= 0.0601, "%s 變形在 ±6%%" % nm)
	for mode in ["patrol", "chase", "idle", "stagger", "windup"]:
		for ph in [0.0, PI / 2.0, PI]:
			var pz := StrawDoll.pose(mode, 100.0, ph, EnemyRhythm.phase(mode, 300.0, total, 99999.0))
			for hs in [-1.0, 0.0, 45.0, 90.0, 179.0]:
				var b := StrawDoll.blend(pz, EnemyFx.hurt_pose(hs), 1.0)
				check(absf(float(b.sx) - 1.0) <= 0.0601 and absf(float(b.sy) - 1.0) <= 0.0601, "%s 疊受擊 %s 毫秒仍在 ±6%%" % [mode, hs])
	var strike_pz := StrawDoll.pose("recover", 0.0, 0.0, EnemyRhythm.phase("recover", 99999.0, total, 100.0))
	var hurt := EnemyFx.hurt_pose(90.0)
	var mixed := StrawDoll.blend(strike_pz, hurt, 1.0)
	near(float(mixed.sx), float(hurt.sx), "受擊優先：只用受擊的 sx（不乘攻擊的 1.06）", 0.0001)
	near(float(mixed.lean), float(hurt.lean), "受擊優先：只用受擊的傾斜", 0.0001)
	var calm := StrawDoll.blend(strike_pz, EnemyFx.hurt_pose(-1.0), 1.25)
	near(float(calm.shift), float(strike_pz.shift) * 1.25, "沒被打時用攻擊姿勢（位移乘大小）", 0.0001)
	# 頭目：施法變形和受擊不相乘，有姿勢圖時施法壓扁只留三成，夾在 ±6%
	var cast := StoneGate.cast_pose("active", "", 0.0, 100.0, "slam", 0.0)
	var bs := StoneGate.body_scale(cast, EnemyFx.hurt_pose(-1.0), 0.3)
	near(bs.x, 1.0 + (float(cast.sx) - 1.0) * 0.3, "有姿勢圖時施法 sx 乘 0.3", 0.0001)
	var bh := StoneGate.body_scale(cast, EnemyFx.hurt_pose(90.0), 1.0)
	near(bh.x, 1.0 + (float(EnemyFx.hurt_pose(90.0).sx) - 1.0) * 0.5, "頭目受擊優先，不乘施法", 0.0001)
	for attack in ["slam", "rockfall", "mist_wave", "charge", "volley", ""]:
		for p in [0.0, 1.0]:
			var pz := StoneGate.cast_pose("windup", attack, p, 100.0, "slam", 0.0)
			var v := StoneGate.body_scale(pz, EnemyFx.hurt_pose(45.0 if p > 0.5 else -1.0), 1.0)
			check(absf(v.x - 1.0) <= 0.0601 and absf(v.y - 1.0) <= 0.0601, "頭目 %s 變形在 ±6%%" % attack)


func _test_new_art_hooks() -> void:
	# 頭目倒下四格（B1、B2）：100 fall_1 → 450 fall_2 → 950 fall_3 → 1250 fall_4，對話中留著
	var art := EnemyFx.FALL_ART
	check(String(EnemyFx.boss_fall(50.0, art).frame) == "", "B 圖：一開始停在被打倒那一格")
	check(String(EnemyFx.boss_fall(200.0, art).frame) == "fall_1", "B 圖：100 起 fall_1 失衡後仰")
	check(String(EnemyFx.boss_fall(600.0, art).frame) == "fall_2", "B 圖：450 起 fall_2 跪倒")
	check(String(EnemyFx.boss_fall(1000.0, art).frame) == "fall_3", "B 圖：950 起 fall_3 崩碎")
	check(String(EnemyFx.boss_fall(1300.0, art).frame) == "fall_4" and String(EnemyFx.boss_fall(9000.0, art).frame) == "fall_4", "B 圖：1250 起 fall_4 殘骸，一直留著")
	near(float(EnemyFx.boss_fall(450.0, art).recoil), -12.0, "B 圖：fall_1 往後退 12 px")
	check(absf(float(EnemyFx.boss_fall(300.0, art).shake)) <= 4.0, "B 圖：晃 ≤ 4 px")
	var hits := EnemyFx.boss_fall_impacts(art)
	check(hits.size() == 2 and float(hits[1].at) == 1250.0 and float(hits[1].shake_px) == 4.0, "B 圖：1250 殘骸再震 4 px")
	check(EnemyFx.boss_dust(1260.0, 120.0, 400.0, art).size() >= 1, "B 圖：1250 中央灰塵")
	var good := {}
	for i in range(1, 5):
		good["fall_%d" % i] = {"w": 700, "h": 760, "base_x": 350, "base_y": 740}
	check(StoneGate.has_fall_frames(good), "fall.json 四格齊全才換")
	good.erase("fall_3")
	check(not StoneGate.has_fall_frames(good), "少一格就照舊用 pose_5")
	var gate_src := FileAccess.get_file_as_string("res://scripts/boss/stone_gate.gd")
	check(gate_src.contains("res://assets/bosses/night1-fall/") and gate_src.contains("fall_mode = EnemyFx.FALL_ART"), "守像會找 night1-fall/fall.json")
	check(not ResourceLoader.exists("res://assets/bosses/night1-fall/fall_1.webp") or FileAccess.file_exists("res://assets/bosses/night1-fall/fall.json"), "倒下四格有圖就有 json")
	# 草偶死亡三格（B3）：90 death_1 → 230 death_2 → 430 death_3 → 880–1180 淡出
	check(String(EnemyFx.doll_death(100.0, true).sheet) == "death" and int(EnemyFx.doll_death(100.0, true).frame) == 0, "B 圖：death_1")
	check(int(EnemyFx.doll_death(300.0, true).frame) == 1 and int(EnemyFx.doll_death(500.0, true).frame) == 2, "B 圖：death_2、death_3")
	check(float(EnemyFx.doll_death(870.0, true).alpha) == 1.0 and float(EnemyFx.doll_death(1180.0, true).alpha) == 0.0, "B 圖：880–1180 淡出")
	check(float(EnemyFx.doll_death(500.0, true).lean) == 0.0, "B 圖：不再程式後仰（圖自己會塌）")
	# 面具碎片（B4）：fx.json 的 doll_pieces.pieces，mask 開頭的從頭部彈、其他從身體中心噴，230 起
	var custom := [{"rect": Rect2(10, 10, 200, 40), "kind": "mask_front"}, {"rect": Rect2(300, 10, 200, 40), "kind": "straw"}]
	var cp := EnemyFx.doll_pieces(150.0, 1.0, custom)
	check(cp.size() == 2 and float(cp[0].start) == 230.0 and float(cp[0].p0.y) < -100.0 and absf(float(cp[1].p0.y) + 75.0) < 0.1, "B4 碎片：面具從頭、稻草從身體")
	# 草偶攻擊三格（B5）：預備 attack_1、出手 attack_2、收招 attack_3，最後 150 毫秒換回走路第 0 格
	var total := 520.0
	var f1 := EnemyRhythm.frame_for(EnemyRhythm.phase("windup", 100.0, total, 99999.0), true)
	var f2 := EnemyRhythm.frame_for(EnemyRhythm.phase("recover", 99999.0, total, 50.0), true)
	var f3 := EnemyRhythm.frame_for(EnemyRhythm.phase("recover", 99999.0, total, 300.0), true)
	var f4 := EnemyRhythm.frame_for(EnemyRhythm.phase("recover", 99999.0, total, 600.0), true)
	check(f1.sheet == "attack" and int(f1.frame) == 0 and int(f2.frame) == 1 and int(f3.frame) == 2, "B 圖：預備、出手、收招三格")
	check(f4.sheet == "walk" and int(f4.frame) == 0, "B 圖：收招最後 150 毫秒換回走路第 0 格")
	var w := EnemyRhythm.frame_for(EnemyRhythm.phase("recover", 99999.0, total, 50.0), false)
	check(w.sheet == "walk" and int(w.frame) == 4, "沒有攻擊圖：借走路第 4 格")
	check(EnemyRhythm.frame_for(EnemyRhythm.phase("patrol", 99999.0, total, 99999.0), true).frame == -1, "不在攻擊：不換格")
	# 刀光（B6）：0–50 第 0 格、50–130 第 1 格、130–220 第 2 格
	var sf := []
	for t in [10.0, 60.0, 150.0, 260.0]:
		sf.append(EnemyRhythm.slash_frame(EnemyRhythm.phase("recover", 99999.0, total, t)))
	check(sf == [0, 1, 2, -1], "刀光三格時間（%s）" % [sf])
	var doll_src := FileAccess.get_file_as_string("res://scripts/enemies/straw_doll.gd")
	check(doll_src.contains("straw-doll-attack.webp") and doll_src.contains("straw-doll-death.webp") and doll_src.contains("sickle_slash"), "草偶會找攻擊、死亡分格圖和刀光")
	# 現在還沒有 B 類圖：程式照 A 類跑（有了也不會壞）
	print("    （B 類圖：倒下四格 %s、草偶攻擊 %s、草偶死亡 %s、面具碎片 %s、刀光 %s）" % [
		ResourceLoader.exists("res://assets/bosses/night1-fall/fall_1.webp"), ResourceLoader.exists(StrawDoll.ATTACK_PATH),
		ResourceLoader.exists(StrawDoll.DEATH_PATH), FxArt.has("doll_pieces"), FxArt.has("sickle_slash")])


## 美術總監 sprint3-art-cat 第二節 A 類：每一條都是總監截圖裡看得到的問題（問題編號照美術文件第一節）
func _test_cat_rig_art() -> void:
	var rig := CatRig.load_rig()
	var order: Array = rig.drawOrder
	# 問題 1、2：兜帽、頭畫在披肩之前（披肩高領蓋住頸下那撮毛），兜帽在頭後面；前手臂還是畫在披肩上面
	check(order.find("hood") < order.find("head"), "兜帽畫在頭後面")
	check(order.find("head") < order.find("cloak"), "頭畫在披肩之前（脖子埋進領口）")
	check(order.find("cloak") < order.find("upperF"), "前手臂畫在披肩上面")
	var scale := float(rig.scale)
	for clip_name in rig.clips:
		var clip: Dictionary = rig.clips[clip_name]
		for i in 61:
			var t01 := float(i) / 60.0
			var w := CatRig.solve(rig, CatRig.sample_clip(rig, clip_name, minf(t01, 0.999999) if clip["loop"] else t01))
			# 問題 3：頭的世界角度（身體＋頭）不超過約 25 度往上仰，垂頭最多 36 度（down 跪定 34）
			var head := float(w.head.rotation)
			check(head >= -26.0 and head <= 36.0, "%s %.2f 頭的世界角度 %.1f 在 -26..36" % [clip_name, t01, head])
			# 問題 8：燈籠（hang，世界角度）不倒立
			var lantern := float(w.lantern.rotation)
			check(absf(lantern) <= 70.0, "%s %.2f 燈籠 %.1f 度不倒立" % [clip_name, t01, lantern])
			# 問題 9a：沒事做的後手臂垂下（前臂世界角度 30–120，0 = 水平往前會從胸前冒出一隻爪）
			if clip_name in ["idle", "cast", "hurt", "hurt_back", "jump"]:
				var fore := float(w.foreB.rotation)
				check(fore >= 30.0 and fore <= 120.0, "%s %.2f 後前臂往下垂（%.1f 度）" % [clip_name, t01, fore])
			# 問題 10：站著兩隻靴子前後錯開（原本 3.5 px，幾乎疊在一起）
			if clip_name == "idle":
				var sep := absf(float(w.bootF.x) - float(w.bootB.x)) * scale
				check(sep >= 6.0, "idle %.2f 兩靴錯開 %.1f px（≥ 6）" % [t01, sep])
	# 問題 10、10b：該踩在地上的靴底貼地（用部件圖的不透明像素量，±8 原圖像素 ≈ ±1.2 px）
	var image := (load("res://assets/characters/cat/cat-parts.webp") as Texture2D).get_image()
	var frames: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/cat/cat-parts.json")).frames
	var by_name := {}
	for b in rig.bones:
		by_name[b.name] = b
	var planted := [["idle", 0.0, ["bootF", "bootB"]], ["idle", 0.5, ["bootF", "bootB"]], ["run", 0.0, ["bootF"]], ["run", 0.5, ["bootB"]],
		["cast", 0.0, ["bootF", "bootB"]], ["cast", 0.35, ["bootB"]], ["hurt", 0.55, ["bootF", "bootB"]], ["hurt", 1.0, ["bootF", "bootB"]],
		["attack1", 0.0, ["bootB"]], ["down", 0.0, ["bootB"]], ["down", 1.0, ["bootF", "bootB"]]]
	for item in planted:
		var w := CatRig.solve(rig, CatRig.sample_clip(rig, item[0], minf(float(item[1]), 0.999999) if rig.clips[item[0]]["loop"] else float(item[1])))
		for boot: String in item[2]:
			var bottom := CatRig.part_bottom(rig, w, boot, image, frames[by_name[boot].part].frame, 1)
			check(absf(bottom) <= 8.0, "%s %s %s 靴底貼地（%.1f 原圖像素，+ 陷地、- 浮空）" % [item[0], item[1], boot, bottom])
	# 問題 9b：後側手腳只暗一點（乘 0.76），不是近黑
	check(CatRigView.BACK_TINT.r >= 0.74 and CatRigView.BACK_TINT.b >= CatRigView.BACK_TINT.r, "後側顏色乘 ≥ 0.74、偏冷（%s）" % CatRigView.BACK_TINT)


## 提燈放大（總監：燈太小）：燈高 ÷ 頭高 0.65–0.78（防止以後又被改小）；
## 每個動作每 1/30 秒取樣：燈籠不透明像素不碰頭（臉）、燈底離地（跪地 ≥ 0，其他 ≥ 70 原圖像素 ≈ 10 遊戲 px）
func _test_lantern_size() -> void:
	var rig := CatRig.load_rig()
	var image := (load("res://assets/characters/cat/cat-parts.webp") as Texture2D).get_image()
	var frames: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/cat/cat-parts.json")).frames
	var lantern_frame: Dictionary = frames.lantern.frame
	var head_frame: Dictionary = frames.head.frame
	var paw_frame: Dictionary = frames.pawA.frame
	var rest := CatRig.solve(rig, {"x": 0.0, "y": 0.0, "r": {}})
	var lantern_h := CatRig.part_opaque_height(rig, image, lantern_frame) * float(rest.lantern.scale)
	var head_h := CatRig.part_opaque_height(rig, image, head_frame) * float(rest.head.scale)
	var ratio := lantern_h / maxf(head_h, 1.0)
	check(ratio >= 0.65 and ratio <= 0.78, "燈高 ÷ 頭高 %.2f 在 0.65–0.78（燈 %.0f、頭 %.0f 原圖像素）" % [ratio, lantern_h, head_h])
	# 遊戲大小：燈至少 20 px 高（改前 14）
	check(lantern_h * float(rig.scale) >= 20.0, "遊戲裡燈高 %.1f px（≥ 20）" % (lantern_h * float(rig.scale)))
	const CELL := 8.0
	for clip_name in rig.clips:
		var clip: Dictionary = rig.clips[clip_name]
		var lowest := -INF
		var touched := 0
		var paw_gap := 999
		for i in 31:
			var t01 := float(i) / 30.0
			var w := CatRig.solve(rig, CatRig.sample_clip(rig, clip_name, minf(t01, 0.999999) if clip["loop"] else t01))
			var cells := {}
			for p in CatRig.part_points(rig, w, "head", image, head_frame, 2):
				cells[Vector2i(floori(p.x / CELL), floori(p.y / CELL))] = true
			for p in CatRig.part_points(rig, w, "lantern", image, lantern_frame, 2):
				if cells.has(Vector2i(floori(p.x / CELL), floori(p.y / CELL))):
					touched += 1
					break
			lowest = maxf(lowest, CatRig.part_bottom(rig, w, "lantern", image, lantern_frame, 2))
			# 前手掌（畫在最前面）和頭（臉）隔幾格（8 原圖像素一格，取橫、直較大的那個）
			var paw_cells := {}
			for p in CatRig.part_points(rig, w, "pawF", image, paw_frame, 2):
				paw_cells[Vector2i(floori(p.x / CELL), floori(p.y / CELL))] = true
			for pc: Vector2i in paw_cells:
				for hc: Vector2i in cells:
					paw_gap = mini(paw_gap, maxi(absi(pc.x - hc.x), absi(pc.y - hc.y)))
		check(touched == 0, "%s：燈籠有 %d 格碰到頭" % [clip_name, touched])
		# QA3-09：倒下（down 0.22）、受擊（hurt 0）手掌碰到口鼻尖。受擊、倒下這三個動作手掌離臉至少 8 格（64 原圖像素 ≈ 9 遊戲 px），
		# 其他動作至少 4 格（不退步：原本最近的是 fall 的 4 格，手在下巴下方）
		var need := 8 if clip_name in ["hurt", "hurt_back", "down"] else 4
		check(paw_gap >= need, "%s：前手掌離臉 %d 格（應 ≥ %d）" % [clip_name, paw_gap, need])
		var limit := 0.0 if clip_name == "down" else -70.0
		check(lowest <= limit, "%s：燈底最低 %.0f 原圖像素（應 ≤ %.0f，負的是離地）" % [clip_name, lowest, limit])
	# 光心在燈芯：燈芯點 = 燈籠骨頭 × (0, 106)，站著時在腳底前方、腰的高度（不在頭上）
	var idle := CatRig.solve(rig, CatRig.sample_clip(rig, "idle", 0.0))
	var lw: Dictionary = idle.lantern
	var rad := deg_to_rad(float(lw.rotation))
	var wick := Vector2(float(lw.x), float(lw.y)) + Vector2(-sin(rad), cos(rad)) * CatRigView.LANTERN_WICK.y * float(lw.scale)
	var game := wick * float(rig.scale)
	check(game.x > 10.0 and game.y > -55.0 and game.y < -20.0, "站著時燈芯在 (%.1f, %.1f) 遊戲 px：前方、腰高" % [game.x, game.y])


func _test_settings_store() -> void:
	var path := "user://test_settings.cfg"
	GameSettings.reset()
	check(GameSettings.value("shake") == 2 and GameSettings.value("flash") == 2 and GameSettings.value("subtitle_speed") == 1, "預設：震動、閃爍標準，字幕標準")
	near(GameSettings.shake_k(), 1.0, "預設震動係數 1")
	near(GameSettings.flash_k(), 1.0, "預設閃爍係數 1")
	near(GameSettings.subtitle_ms(), 3400.0, "預設字幕停留 3.4 秒")
	GameSettings.set_value("shake", 0)
	GameSettings.set_value("flash", 1)
	GameSettings.set_value("subtitle_speed", 0)
	GameSettings.set_value("master", 43)
	GameSettings.set_value("fullscreen", true)
	check(GameSettings.save_to(path), "設定寫得進去")
	GameSettings.reset()
	check(GameSettings.load_from(path), "讀得回來")
	check(GameSettings.value("shake") == 0 and GameSettings.value("flash") == 1 and GameSettings.value("subtitle_speed") == 0, "震動關、閃爍弱、字幕慢都記得")
	check(GameSettings.value("master") == 40, "音量照每格 10 存（43 → 40）：%s" % GameSettings.value("master"))
	check(GameSettings.value("fullscreen") == true, "全螢幕記得")
	near(GameSettings.shake_k(), 0.0, "震動關：係數 0")
	near(GameSettings.flash_k(), 0.5, "閃爍弱：係數 0.5")
	near(GameSettings.subtitle_ms(), 4400.0, "字幕慢：4.4 秒")
	# 受擊閃爍：只調被打中的閃光（HitFlash、主角閃色深淺），k = 1 時和原本一樣
	near(HitFlash.amount(0.0, HitFlash.MS), HitFlash.PEAK * 0.5, "閃爍弱：受擊閃光減半")
	near(Player.hurt_alpha(Player.HURT_STEADY_MS + Player.HURT_WAVE_MS / 2.0, 0.0), 1.0, "閃爍關：主角受傷無敵不變透明")
	near(Player.hurt_alpha(Player.HURT_STEADY_MS + Player.HURT_WAVE_MS / 2.0, 1.0), 0.6, "閃爍標準：最淡 0.6（和原本一樣）")
	# 超出範圍、型別不對
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", GameSettings.VERSION)
	cfg.set_value("video", "shake", 9)
	cfg.set_value("video", "flash", "很亮")
	cfg.set_value("audio", "master", -30)
	cfg.save(path)
	check(GameSettings.load_from(path), "欄位壞掉的檔仍然讀得到")
	check(GameSettings.value("shake") == 2, "震動 9 夾回 2")
	check(GameSettings.value("flash") == 2, "閃爍型別不對用預設")
	check(GameSettings.value("master") == 0, "音量 -30 夾回 0")
	# 版本不對、壞檔、沒有檔：全部預設
	cfg = ConfigFile.new()
	cfg.set_value("meta", "version", 99)
	cfg.set_value("video", "shake", 0)
	cfg.save(path)
	check(not GameSettings.load_from(path) and GameSettings.value("shake") == 2, "版本不對：全部預設")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("[video\nshake=\"")
	f.close()
	check(not GameSettings.load_from(path) and GameSettings.values == GameSettings.defaults(), "壞檔：全部預設")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	check(not GameSettings.load_from(path) and GameSettings.values == GameSettings.defaults(), "沒有檔：全部預設")
	check(GameSettings.PATH.begins_with("user://") and GameSettings.PATH != SaveGame.PATH, "設定存在 user://，和存檔分開")
	GameSettings.reset()


func _test_menu_flow() -> void:
	check(MenuFlow.title_options("none") == ["new", "gallery", "settings"], "沒存檔：新的旅程／角色圖庫／設定（製作名單已拿掉）")
	check(MenuFlow.title_options("bad") == ["new", "gallery", "settings"], "存檔讀不出來：不顯示繼續")
	check(MenuFlow.title_options("ok") == ["continue", "new", "gallery", "settings"], "有存檔：繼續旅程在最上面、角色圖庫在新的旅程和設定中間")
	var bare := MenuScreen.new()
	check(not MenuFlow.TITLE_LABELS.has("credits") and not bare.has_method("open_credits"), "遊戲裡沒有製作名單的入口")
	bare.free()
	check(MenuFlow.title_default(MenuFlow.title_options("ok")) == 0, "有存檔預設選繼續旅程")
	check(MenuFlow.title_default(MenuFlow.title_options("none")) == 0, "沒存檔預設選新的旅程")
	check(not MenuFlow.new_needs_confirm("none") and MenuFlow.new_needs_confirm("ok") and MenuFlow.new_needs_confirm("bad"), "有存檔（或壞檔）時新的旅程要先確認")
	var lamp: Dictionary = Night.all[1].lamps[0]
	var at_lamp := MenuFlow.save_summary({"state": "ok", "night": 1, "checkpoint_x": float(lamp.x), "flags": {}})
	check(at_lamp == "%s・%s　%s" % [Night.all[1].ordinal, Night.all[1].area, lamp.name], "存檔摘要：夜・地區　燈臺名（得到 %s）" % at_lamp)
	var start := MenuFlow.save_summary({"state": "ok", "night": 2, "checkpoint_x": -1.0, "flags": {}})
	check(start.ends_with("這一夜的開頭"), "沒點過燈臺：這一夜的開頭（%s）" % start)
	var down := MenuFlow.save_summary({"state": "ok", "night": 0, "checkpoint_x": -1.0, "flags": {BossOutro.boss_down_flag(0): true}})
	check(down.ends_with("已經倒下"), "頭目已倒、結尾沒走完：某某已經倒下（%s）" % down)
	check(MenuFlow.save_summary({"state": "none"}) == "", "沒存檔沒有摘要")
	var c_new := MenuFlow.confirm_text("new", 3)
	check(c_new.title == "開始新的旅程？" and c_new.body.contains(Night.all[3].area) and c_new.ok == "開始新的旅程", "新的旅程確認框寫出會被覆蓋的那一夜")
	var c_title := MenuFlow.confirm_text("title", 1, float(lamp.x))
	check(c_title.body.contains(String(lamp.name)), "回主選單確認框寫出會從哪個燈臺繼續：%s" % c_title.body)
	check(MenuFlow.confirm_text("title", 4, -1.0).body.contains(Night.all[4].ordinal), "沒點燈臺：從那一夜的開頭")
	check(MenuFlow.move_cursor(0, 4, -1) == 0 and MenuFlow.move_cursor(3, 4, 1) == 3, "游標到頭停住、不繞回")
	check(MenuFlow.move_cursor(1, 4, 1) == 2, "游標往下一格")
	check(not MenuFlow.repeat_fires(0.0, 390.0), "按住 0.4 秒內不連續移動")
	check(MenuFlow.repeat_fires(390.0, 410.0), "按住滿 0.4 秒動一格")
	check(not MenuFlow.repeat_fires(410.0, 500.0), "之後 0.12 秒內不再動")
	check(MenuFlow.repeat_fires(500.0, 530.0), "每 0.12 秒動一格")
	var m := MenuScreen.new()
	m.instant = true
	m.setup_pause("第一夜・霧林", 0, -1.0)
	check(m.kind() == "root" and m.items == MenuFlow.PAUSE_ITEMS, "暫停選單：繼續旅程／設定／操作說明／回到主選單")
	m.handle("down")
	m.handle("accept")
	check(m.kind() == "settings", "選設定進設定頁")
	m.handle("cancel")
	check(m.kind() == "root", "Esc 退回暫停選單")
	var closed := [false]
	m.closed.connect(func(): closed[0] = true)
	m.handle("pause")
	check(closed[0], "暫停選單按 P／Start 關掉")
	m.setup_pause("第一夜・霧林", 0, -1.0)
	m.sel = MenuFlow.PAUSE_ITEMS.find("title")
	m.handle("accept")
	check(m.kind() == "confirm", "回到主選單先確認")
	var picked := [""]
	m.chosen.connect(func(id): picked[0] = id)
	m.handle("accept")
	check(m.kind() == "root" and picked[0] == "", "確認框預設選「取消」：直接按確認不會回主選單")
	m.handle("accept")
	m.handle("right")
	m.handle("accept")
	check(picked[0] == "title", "選「回到主選單」才回去")
	m.free()


func _mouse_move(m: MenuScreen, at: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = at
	m._gui_input(ev)


func _mouse_click(m: MenuScreen, at: Vector2) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.position = at
		m._gui_input(ev)


func _hit_center(m: MenuScreen, id: String) -> Vector2:
	for hit in m.hit_areas():
		if String(hit.id) == id:
			return (hit.rect as Rect2).get_center()
	return Vector2(-1000, -1000)


func _test_menu_mouse() -> void:
	GameSettings.reset()
	var m := MenuScreen.new()
	m.instant = true
	m.setup_pause("第一夜・霧林", 0, -1.0)
	var settings_i := MenuFlow.PAUSE_ITEMS.find("settings")
	_mouse_move(m, MenuScreen.root_row_center("pause", settings_i))
	check(m.sel == settings_i, "滑過暫停選單的「設定」：和按↓一樣選中")
	_mouse_click(m, MenuScreen.root_row_center("pause", settings_i))
	check(m.kind() == "settings", "點「設定」進設定頁（和 Enter 一樣）")
	m.select_tab("video")
	var tab0 := int(m.page().tab)
	var other := "tab:%d" % (tab0 + 1)
	_mouse_move(m, _hit_center(m, other))
	check(int(m.page().tab) == tab0 and m.is_hovered(other), "滑過別的分頁只亮起、不切換")
	# 點畫面列（不是箭頭）：和選中後按 Enter 一樣往下一個值
	# 沒有全螢幕的環境（headless、部分網頁）全螢幕那一列不顯示，畫面震動的列號要現算
	var shake_row: int = m._rows_of(MenuScreen.visible_tabs()[int(m.page().tab)]).find("shake")
	var shake_before := int(GameSettings.value("shake"))
	_mouse_click(m, Vector2(300, MenuScreen.setting_row_y(shake_row)))
	var shake_after := int(GameSettings.value("shake"))
	check(int(m.page().row) == shake_row and shake_after != shake_before, "點「畫面震動」那一列：選中並換下一個值（%d → %d）" % [shake_before, shake_after])
	_mouse_click(m, _hit_center(m, "arrow:shake:-1"))
	check(int(GameSettings.value("shake")) == maxi(shake_after - 1, 0), "點左箭頭：往前一個值")
	_mouse_move(m, _hit_center(m, "arrow:shake:1"))
	check(m.is_hovered("arrow:shake:1"), "箭頭滑過會亮")
	_mouse_click(m, _hit_center(m, other))
	check(int(m.page().tab) == tab0 + 1, "點分頁就切過去")
	_mouse_move(m, _hit_center(m, "btn:0"))
	check(int(m.page().row) == m._rows_of(MenuScreen.visible_tabs()[int(m.page().tab)]).size() and int(m.page().btn) == 0, "滑過「返回」：焦點移到返回")
	_mouse_click(m, _hit_center(m, "btn:0"))
	check(m.kind() == "root", "點「返回」回暫停選單")
	m.sel = MenuFlow.PAUSE_ITEMS.find("title")
	m.handle("accept")
	_mouse_move(m, _hit_center(m, "ok"))
	check(int(m.page().sel) == 1, "確認框：滑過確定就選中確定")
	var picked := [""]
	m.chosen.connect(func(id): picked[0] = id)
	_mouse_move(m, _hit_center(m, "cancel"))
	_mouse_click(m, _hit_center(m, "cancel"))
	check(m.kind() == "root" and picked[0] == "", "點取消：關掉確認框")
	m.handle("accept")
	_mouse_click(m, _hit_center(m, "ok"))
	check(picked[0] == "title", "點確定：和選確定按 Enter 一樣")
	# 選中和沒選中的字外框一致（選中有亮條，所以不加外框）；設定列、操作表共用左邊界
	check(MenuScreen.TABLE_COLS[0] == MenuScreen.LEFT_X, "操作表第一欄和設定列名同一條左邊界")
	var src := FileAccess.get_file_as_string("res://scripts/ui/menu_screen.gd")
	check(not src.contains("0 if on else 5") and not src.contains("credits"), "選單字外框用常數、沒有製作名單")
	m.free()
	GameSettings.reset()


func _test_pause_rules() -> void:
	check(MenuFlow.can_pause({}), "一般遊玩可以暫停")
	check(MenuFlow.can_pause({"dialogue": true}), "對話中可以暫停")
	check(MenuFlow.can_pause({"boss": true}), "頭目戰中可以暫停")
	check(MenuFlow.can_pause({"dying": true}), "倒下中可以暫停")
	check(not MenuFlow.can_pause({"paused": true}), "已經在暫停中不再開一次")
	check(not MenuFlow.can_pause({"transition": true}), "淡入轉場中不行")
	check(not MenuFlow.can_pause({"title": true}), "標題畫面不行")
	check(not MenuFlow.can_pause({"smoke": true}), "自動試玩不會自己暫停（失去焦點也不會）")
	check(MenuFlow.can_pause({"smoke": true, "pause_check": true}), "暫停檢查（--pause-check）可以")
	check(MenuFlow.gear_shown({}) and not MenuFlow.gear_shown({"paused": true}) and not MenuFlow.gear_shown({"transition": true}), "齒輪：暫停、轉場時收起來")
	check(MenuFlow.PAUSE_GUARD_MS < MenuFlow.RESUME_GUARD_MS and "jump" in MenuFlow.RESUME_GUARD_ACTIONS and "attack" in MenuFlow.RESUME_GUARD_ACTIONS, "關暫停時跳躍、攻擊不會跟著觸發")
	# 選單在暫停中也要動、世界要停：選單節點 PROCESS_MODE_ALWAYS 由 main.gd 的 CanvasLayer 設；這裡確認 main 沒把自己設成 ALWAYS
	var main_scene: PackedScene = load("res://main.tscn")
	var state := main_scene.get_state()
	var always := false
	for i in state.get_node_property_count(0):
		if state.get_node_property_name(0, i) == "process_mode" and int(state.get_node_property_value(0, i)) == Node.PROCESS_MODE_ALWAYS:
			always = true
	check(not always, "main.tscn 照預設（會被暫停）")


func _test_menu_resume_point() -> void:
	var path := "user://test_menu_resume.json"
	Story.reset()
	Personality.reset()
	Journey.start_at(1)
	var lamp: Dictionary = Night.all[1].lamps[0]
	Story.set_flag("night_02_saved_flag")
	check(SaveGame.save(1, path, float(lamp.x)), "在第二夜第一座燈臺存檔")
	# 之後又走了一段：多了沒存的旗標、跑到第三夜的記憶體狀態
	Story.set_flag("night_02_unsaved_flag")
	Night.load_night(2)
	SaveGame.last_checkpoint = -1.0
	var peek := SaveGame.peek(path)
	check(peek.state == "ok" and int(peek.night) == 1 and is_equal_approx(float(peek.checkpoint_x), float(lamp.x)), "peek 看得到夜和燈臺，不套用")
	check(Story.has("night_02_unsaved_flag"), "peek 不動記憶體")
	check(MenuFlow.reload_saved(path) == 1, "回到主選單：換回存檔的第二夜")
	check(Night.index == 1, "夜晚換回第二夜")
	check(Story.has("night_02_saved_flag") and not Story.has("night_02_unsaved_flag"), "沒存到的旗標不帶回去")
	near(SaveGame.last_checkpoint, float(lamp.x), "從存檔的燈臺接著走")
	MenuFlow.resume_requested = false
	check(MenuFlow.start_continue(path), "標題按繼續旅程")
	check(MenuFlow.from_title and MenuFlow.take_resume(), "main 讀到要照存檔接著走")
	check(not MenuFlow.take_resume(), "只讀一次（下一夜重開場景不會再讀檔）")
	near(SaveGame.last_checkpoint, float(lamp.x), "繼續旅程的位置是存檔的燈臺")
	MenuFlow.start_new(path)
	check(not SaveGame.exists(path) and Night.index == 0 and Journey.abilities.is_empty() and not Story.has("night_02_saved_flag"), "新的旅程：存檔清掉、第一夜、能力旗標歸零")
	check(not MenuFlow.take_resume(), "新的旅程不讀檔")
	check(MenuFlow.reload_saved(path) == -1 and Night.index == 0, "沒存檔時回主選單：全部清空")
	MenuFlow.from_title = false
	SaveGame.last_checkpoint = -1.0
	SaveGame.erase(path)
	Story.reset()
	Personality.reset()
	Journey.start_at(0)
	Night.load_night(0)


func _test_gear_layout() -> void:
	var r := MenuFlow.GEAR_RECT
	check(MenuFlow.GEAR_HIT.encloses(r), "點擊區包住圖示")
	check(r.end.x <= 1280.0 - 16.0 and r.position.y >= 16.0, "圖示離畫面邊至少 16 px")
	check(MenuFlow.GEAR_HIT.size.x >= 48.0 and MenuFlow.GEAR_HIT.size.y >= 48.0, "觸控點擊區至少 48 px")
	var all_abilities: Array = Journey.ABILITIES.keys()
	for n in Night.count():
		var rects := {
			"生命燈火框": Rect2(0, 0, 450, 80),
			"星護符": Rect2(Hud.STAR_CHARM_AT - Hud.STAR_CHARM_SIZE * Hud.STAR_CHARM_K / 2.0, Hud.STAR_CHARM_SIZE * Hud.STAR_CHARM_K),
			"技能欄": Hud.skill_bar_rect(),
			"頭目條": Hud.boss_bar_rect(),
			"角落小字（平常）": Hud.corner_rect(false, false),
			"角落小字（對話在下）": Hud.corner_rect(true, false),
			"角落小字（對話在上）": Hud.corner_rect(true, true),
			"對話框（在上）": DialogueBox.layout(4, 3, DialogueBox.LINE_H, true).frame,
			"對話框（在下）": DialogueBox.layout(4, 3, DialogueBox.LINE_H, false).frame,
		}
		# 第 n 夜時已經拿到的能力（最多六個都拿到）
		var ids: Array = all_abilities.slice(0, mini(n + 1, all_abilities.size())) if n < Night.count() - 1 else all_abilities
		for b in Hud.ability_badges_for(ids):
			rects["能力徽章 " + String(b.id)] = b.dest
		var hit := MenuFlow.gear_overlaps(rects)
		check(hit.is_empty(), "第 %d 夜齒輪和這些重疊：%s" % [n + 1, hit])
		for key in rects:
			# 角落小字是靠右的一行字的範圍（設計部 4.3 指定 (876, 20)，離圖示 28 px），不算物件間距
			if String(key).begins_with("角落小字"):
				continue
			var gap: float = (rects[key] as Rect2).end.x
			if (rects[key] as Rect2).position.y < MenuFlow.GEAR_RECT.end.y and (rects[key] as Rect2).end.y > MenuFlow.GEAR_RECT.position.y:
				check(MenuFlow.GEAR_RECT.position.x - gap >= 40.0 or (rects[key] as Rect2).position.x > MenuFlow.GEAR_RECT.end.x, "第 %d 夜 %s 和齒輪同一列時至少隔 40 px" % [n + 1, key])
	# 暫代齒輪：外環圖不放大（原圖至少 48 px）
	var ring: Texture2D = load(Hud.UI_DIR + "ability_%d.webp" % Hud.ABILITY_RING_BASE)
	check(ring != null and ring.get_width() >= int(r.size.x) and ring.get_height() >= int(r.size.y), "齒輪外環原圖不小於 48 px")


func _test_menu_entry_keys() -> void:
	check(String(ProjectSettings.get_setting("application/run/main_scene")) == "res://title.tscn", "主場景是標題（網頁版也從標題開始）")
	check(ResourceLoader.exists("res://title.tscn") and ResourceLoader.exists("res://main.tscn"), "標題和夜晚場景都在")
	check(InputMap.has_action("pause"), "有 pause 動作")
	var has_start := false
	for e in InputMap.action_get_events("pause"):
		if e is InputEventJoypadButton and e.button_index == JOY_BUTTON_START:
			has_start = true
	check(has_start, "手把 Start 叫出暫停")
	for action in MenuFlow.CONTROL_KEYS:
		check(InputMap.has_action(action), "動作 %s 存在" % action)
		var bound: Array = []
		for e in InputMap.action_get_events(action):
			if e is InputEventKey:
				bound.append(e.physical_keycode if e.physical_keycode != 0 else e.keycode)
		for key in MenuFlow.CONTROL_KEYS[action]:
			check(key in bound, "操作說明寫 %s 是 %s，但沒綁上" % [OS.get_keycode_string(key), action])
	for row in MenuFlow.CONTROLS:
		if String(row[3]) != "":
			check(MenuFlow.CONTROL_KEYS.has(row[3]), "操作說明 %s 有對照鍵" % row[0])
	for arg in TitleScreen.TEST_ARGS:
		check(String(arg).begins_with("--"), "測試參數 %s" % arg)
	check("--smoke-frames=" in TitleScreen.TEST_ARGS and "--pause-check" in TitleScreen.TEST_ARGS, "自動試玩、暫停檢查跳過標題直接進夜晚")


func _test_menu_font() -> void:
	var font := DialogueBox.ui_font()
	check(font != null, "有字型")
	if font == null:
		return
	var strings: Array = []
	strings += MenuFlow.TITLE_LABELS.values() + MenuFlow.PAUSE_LABELS.values()
	strings += MenuScreen.ROW_NAMES.values() + MenuScreen.ROW_HELP.values() + MenuScreen.LEVELS + MenuScreen.SPEEDS
	for t in MenuScreen.TABS:
		strings.append(t.name)
	for row in MenuFlow.CONTROLS:
		strings += [row[0], row[1], row[2]]
	for k in ["new", "new_bad", "title", "reset"]:
		var c := MenuFlow.confirm_text(k, 0, -1.0)
		strings += [c.title, c.body, c.ok]
	for n in Night.count():
		strings.append(MenuFlow.save_summary({"state": "ok", "night": n, "checkpoint_x": -1.0, "flags": {}}))
		for lamp in Night.all[n].get("lamps", []):
			strings.append(MenuFlow.confirm_text("title", n, float(lamp.x)).body)
	strings += MenuScreen.UI_STRINGS
	var missing := {}
	for text in strings:
		for ch in String(text):
			if ch.unicode_at(0) >= 0x20 and not font.has_char(ch.unicode_at(0)):
				missing[ch] = true
	check(missing.is_empty(), "字型缺字：%s" % "".join(missing.keys()))


## QA3-07、QA3-08：選單美術 M3／M4 還沒來時，暫停選單、操作說明、確認框有不透明的暫用底；畫面不過亮；不畫幾何圖形
func _test_menu_backing() -> void:
	var no_m3 := not MenuArt.has("menu_panel")
	var no_m4 := not MenuArt.has("settings_panel")
	check(MenuScreen.needs_pause_backdrop("root") == no_m3 and MenuScreen.needs_pause_backdrop("confirm") == no_m3, "暫停根頁、確認框：M3 沒到才鋪暫代底")
	check(MenuScreen.needs_pause_backdrop("settings") == no_m4 and MenuScreen.needs_pause_backdrop("controls") == no_m4, "設定、操作說明：M4 沒到才鋪暫代底")
	# 暗：暫代底的亮度倍率比標題畫面暗，也不超過 0.4（低飽和的夜景再壓暗）
	var tint := MenuArt.pause_backdrop_tint()
	check(maxf(tint.r, maxf(tint.g, tint.b)) <= 0.4, "暫停暫代底夠暗（%s）" % tint)
	check(tint.get_luminance() < MenuArt.STAND_IN_BG_TINT.get_luminance(), "比標題畫面暗")
	check(absf(tint.r - tint.b) <= 0.06 and absf(tint.g - tint.b) <= 0.06, "顏色低飽和（%s）" % tint)
	# 不透明：暫代底是整張不透明的 jpg；確認框的石板疊三次
	check(ResourceLoader.exists(MenuArt.STAND_IN_BG) and MenuArt.STAND_IN_BG.ends_with(".webp"), "暫代底用不透明的 webp 夜景")
	var slate := float(DialogueBox.panel_meta().dialogue_panel.get("slate_alpha", 0.87))
	check(MenuArt.stacked_alpha(slate, 1) < 0.9, "原本的石板只有 %.2f 不透明（會透字）" % slate)
	check(MenuArt.stacked_alpha(slate, MenuArt.OPAQUE_PASSES) >= 0.995, "疊 %d 次後 ≥ 0.995" % MenuArt.OPAQUE_PASSES)
	var screen_src := FileAccess.get_file_as_string("res://scripts/ui/menu_screen.gd")
	check(screen_src.contains("MenuArt.draw_plaque(self, lay.plaque, float(lay.plaque_k), a, true)"), "確認框的暫代標題牌畫成不透明")
	check(screen_src.contains("_draw_title_root(t, 0.35, MenuArt.has(\"menu_panel\"))"), "標題確認框後面不畫選項列")
	check(screen_src.contains("elif needs_pause_backdrop(kind()):\n\t\tMenuArt.draw_pause_backdrop(self, a)"), "暫停時先鋪暫代底")
	# 確認框的暫代標題牌蓋住標題選項列原本的位置；選項列在確認框打開時不畫
	var lay := MenuScreen.confirm_layout(false)
	var plaque: Rect2 = lay.plaque
	var first := MenuScreen.root_row_center("title", 0)
	check(plaque.has_point(first), "第一列在確認框範圍內（所以不能畫）")
	# 暫停選單的字（標題、夜名、四列、提示）都在畫面裡；HUD（layer 10）在暫停層（20）底下被暫代底蓋住
	for i in MenuFlow.PAUSE_ITEMS.size():
		var c := MenuScreen.root_row_center("pause", i)
		check(c.y + MenuScreen.ROW_H / 2.0 <= 640.0, "暫停第 %d 列在提示上方" % i)
	# 不畫幾何圖形
	var art_src := FileAccess.get_file_as_string("res://scripts/ui/menu_art.gd")
	for fn in ["draw_rect(", "draw_line(", "draw_circle(", "draw_polygon(", "draw_colored_polygon(", "draw_arc(", "draw_polyline("]:
		check(not screen_src.contains(fn) and not art_src.contains(fn), "選單沒有 %s" % fn)


## 美術總監 sprint3-art-review-qafix：A 暫代標題牌都不透明、B 設定分頁置中、C 確認框按鈕離框、D 設定頁高亮條不橫向拉長
func _test_menu_premerge() -> void:
	# A：menu_screen 每一處 draw_plaque 都傳 opaque=true（暫停根頁、確認框、設定、操作說明）
	var screen_src := FileAccess.get_file_as_string("res://scripts/ui/menu_screen.gd")
	var calls := screen_src.split("MenuArt.draw_plaque(").size() - 1
	var opaque := 0
	for line in screen_src.split("\n"):
		if line.contains("MenuArt.draw_plaque(") and line.strip_edges().ends_with(", a, true)"):
			opaque += 1
	check(calls >= 4 and opaque == calls, "暫代標題牌 %d 處都不透明（%d）" % [calls, opaque])
	# B：分頁組的中心在 x 640（三頁、四頁都一樣），四頁時位置和原本一樣
	for n in [3, 4]:
		var mid := (MenuScreen.tab_center(0, n, 0).x + MenuScreen.tab_center(n - 1, n, 0).x) / 2.0
		check(absf(mid - 640.0) < 0.01, "%d 個分頁置中（中心 %.1f）" % [n, mid])
	check(MenuScreen.tab_center(0, 4, 0).x == 400.0 and MenuScreen.tab_center(3, 4, 0).x == 880.0, "四頁排法不變")
	var shown := MenuScreen.visible_tabs().size()
	var vmid := (MenuScreen.tab_center(0, shown, 0).x + MenuScreen.tab_center(shown - 1, shown, 0).x) / 2.0
	check(absf(vmid - 640.0) < 0.01, "現在看得到的 %d 頁置中" % shown)
	# C：確認框按鈕列往上 12 px；高亮條上緣不碰內文（單行，字高 20）
	var lay := MenuScreen.confirm_layout(false)
	check(float(lay.btn_y) <= 392.0, "確認框按鈕列在 y ≤ 392（原本 404 貼框）")
	var hl_top := float(lay.btn_y) - 122.0 * 0.6 / 2.0 + 4.0 * 0.6 + 44.0 * 0.6
	var bodies: Array = []
	for k in ["new", "new_bad", "title", "reset"]:
		bodies.append(String(MenuFlow.confirm_text(k, 6, -1.0).body))
	for n in Night.count():
		for lamp in Night.all[n].get("lamps", []):
			bodies.append(String(MenuFlow.confirm_text("title", n, float(lamp.x)).body))
	var lowest := 0.0
	for body in bodies:
		var lines := DialogueBox.wrap_text(body, MenuArt.font(), 20, float(lay.body_w))
		lowest = maxf(lowest, float(lay.body_y) + 28.0 * mini(lines.size() - 1, 2) + 12.0)
	check(lowest < hl_top, "確認框內文最低到 %.0f，在按鈕高亮條（%.0f）上面" % [lowest, hl_top])
	# D：中間段每段都不比原圖中段（512 px）寬；設定頁 960 寬 → 兩段各 390
	var src_mid := 752.0 - MenuArt.HIGHLIGHT_EDGE * 2.0
	var pieces := MenuArt.highlight_mid_pieces(960.0 - MenuArt.HIGHLIGHT_EDGE * 0.75 * 2.0, src_mid)
	check(pieces.size() == 2 and absf(float(pieces[0]) - 390.0) < 0.01, "設定頁高亮條中段分兩段（%s）" % [pieces])
	for w in [200.0, 380.0, 960.0, 1200.0]:
		var total := 0.0
		for pw in MenuArt.highlight_mid_pieces(w, src_mid):
			check(float(pw) <= src_mid, "寬 %.0f：每段 %.0f ≤ 原圖 %.0f" % [w, pw, src_mid])
			total += float(pw)
		check(absf(total - w) < 0.01, "寬 %.0f：各段加起來剛好" % w)
	check(MenuArt.highlight_mid_pieces(168.0, src_mid).size() == 1, "其他畫面（中段比原圖窄）照舊一段")



## ---------------- 七罪 v1（Sprint 4 程式部） ----------------

func _set_sin(sk: String, v: int) -> void:
	Sins.state[sk].value = v
	Sins.refresh_levels()


func _sin_ev(scene: String, severity: int, vulnerable: bool, weight: String, sk: String) -> Dictionary:
	return {"key": "t_" + scene, "scene": scene, "severity": severity,
		"context": {"warned": true, "had_alternative": true, "target_vulnerable": vulnerable}, "sins": {sk: weight}}


func _test_event_log() -> void:
	SaveGame.clear_progress()
	var ev := {"key": "t_test_one", "scene": "t_s", "severity": 1, "context": {"warned": true, "had_alternative": true}, "sins": {"wrath": "standard"}}
	var r := EventLog.dispatch(ev, {"tf": 1}, 2)
	check(bool(r.recorded) and Story.has("ev_t_test_one"), "第一次記下、設旗標 ev_<key>")
	var wrath := Sins.value("wrath")
	check(wrath == 9, "一般 12 × 0.75 = 9（得到 %d）" % wrath)
	var p := Personality.to_dict()
	var r2 := EventLog.dispatch(ev, {"tf": 1}, 2)
	check(not bool(r2.recorded), "同一個 key 第二次不記")
	check(Sins.value("wrath") == wrath and Personality.to_dict() == p, "第二次罪和人格都沒動")
	check(EventLog.night_events.size() == 1 and String(EventLog.night_events[0].id) == "e3_0001", "本夜事件一筆，id e3_0001")
	check(int(EventLog.night_events[0].results.get("wrath", 0)) == 9, "結果記在 results")
	EventLog.dispatch({"key": "t_test_noalt", "scene": "t_s2", "context": {"had_alternative": false, "warned": true}, "sins": {"pride": "heavy"}}, {}, 2)
	check(Sins.value("pride") == 0, "沒有其他選項不加分")
	check((EventLog.night_events[1].tags as Array).has("no_alternative"), "標 no_alternative")
	check(not bool(EventLog.dispatch({"key": "Bad Key"}).recorded) and not bool(EventLog.dispatch({}).recorded), "壞 key、沒 key 不收")
	# 存檔來回：讀檔不重播（罪的數值直接讀回來，不會再加一次）
	var snap := SaveGame.snapshot(2)
	SaveGame.clear_progress()
	SaveGame.apply(snap)
	check(EventLog.is_done("t_test_one") and Sins.value("wrath") == wrath, "讀檔後 key 還在、罪不重算")
	check(not bool(EventLog.dispatch(ev, {"tf": 1}, 2).recorded) and Sins.value("wrath") == wrath, "讀檔後再走一次同一個選項不加分")
	SaveGame.clear_progress()


func _test_sins_numbers() -> void:
	SaveGame.clear_progress()
	# 第一夜違背對阿絨的承諾：懶惰 14
	check(Sins.add("sloth", "standard", _sin_ev("n1_finale", 2, true, "standard", "sloth"), 0) == 14, "第一夜答應阿絨又什麼都不改變 = 14")
	# 營地：再教訓葛三 11，之後打第三下同場景減半 9；老秤 20
	check(Sins.add("wrath", "standard", _sin_ev("n3_camp_gesan", 1, true, "standard", "wrath"), 2) == 11, "再教訓他一頓 = 11")
	check(Sins.add("wrath", "heavy", _sin_ev("n3_camp_gesan", 2, true, "heavy", "wrath"), 2) == 9, "打葛三第 3 下（同場景）= 9")
	check(Sins.add("wrath", "heavy", _sin_ev("n3_camp_laocheng", 2, false, "heavy", "wrath"), 2) == 20, "打老秤第 3 下 = 20")
	var strike := _sin_ev("n3_finale", 1, true, "standard", "wrath")
	check(int(Sins.raw_gain("wrath", "standard", strike)) == 18, "結局再打一次 = 18（還沒算單夜上限）")
	check(Sins.add("wrath", "standard", strike, 2) == 10, "單夜上限：11＋9＋20 之後只能再加 10")
	check(Sins.value("wrath") == 50 and Sins.night_gain("wrath", 2) == 50, "憤怒一夜最多 +50")
	check(Sins.add("pride", "heavy", _sin_ev("n3_ross_drain", 2, true, "heavy", "pride"), 2) == 18, "叫阿梭先爬進排水道 = 18")
	check(Sins.add("pride", "standard", _sin_ev("n3_ross_drain", 1, true, "standard", "pride"), 2) == 5, "「是他自己要去的」同場景 = 5")
	check(Sins.add("pride", "standard", _sin_ev("n3_desk", 1, false, "standard", "pride"), 2) == 12, "「他擋了我的路」= 12")
	var saved := Sins.to_dict()
	check(Sins.add("sloth", "heavy", _sin_ev("n3_ross_pouch", 2, true, "heavy", "sloth"), 2) == 24, "藥袋交給阿梭 = 24")
	check(Sins.add("sloth", "standard", _sin_ev("n3_finale", 2, true, "standard", "sloth"), 2) == 23, "天快亮了先走吧 = 23")
	check(Sins.value("sloth") == 61, "懶惰 14＋24＋23 = 61")
	Sins.from_dict(saved)
	check(Sins.add("sloth", "standard", _sin_ev("n3_ross_pouch", 2, true, "standard", "sloth"), 2) == 18, "藥袋帶過期限點 = 18")
	# 同場景上限 30、事件上限 30
	Sins.reset()
	Sins.add("wrath", "heavy", _sin_ev("s_a", 3, true, "heavy", "wrath"), 1)
	var first := Sins.value("wrath")
	for i in 6:
		Sins.add("wrath", "heavy", _sin_ev("s_a", 3, true, "heavy", "wrath"), 1)
	check(Sins.value("wrath") <= 30 and first <= 30, "同一場景最多 +30（得到 %d）" % Sins.value("wrath"))
	SaveGame.clear_progress()


func _test_sins_effects() -> void:
	SaveGame.clear_progress()
	check(Sins.max_health() == 100 and is_equal_approx(Sins.ground_speed_mult(), 1.0) and is_equal_approx(Sins.starfire_cost(), 20.0), "0 級沒有效果")
	Sins.state.pride.value = 80
	check(Sins.max_health() == 100, "數值變了但還沒到安全點：效果不變")
	var ch := Sins.refresh_levels()
	check(ch.size() == 1 and int(ch[0].to) == 3 and Sins.max_health() == 60, "安全點換到 3 級：生命上限 60")
	check(Sins.change_lines(ch[0]).size() == 2 and String(Sins.change_lines(ch[0])[1]).contains("60"), "升到 3 級有說書人的句子和規則說明")
	_set_sin("pride", 55)
	check(Sins.max_health() == 80, "2 級 80")
	_set_sin("wrath", 60)
	check(is_equal_approx(Sins.starfire_cost(), 25.0) and is_equal_approx(Sins.starfire_cooldown_mult(), 1.0), "憤怒 2 級：消耗 25、冷卻不變")
	_set_sin("wrath", 90)
	check(is_equal_approx(Sins.starfire_cost(), 33.0) and is_equal_approx(Sins.starfire_cooldown_mult(), 1.5), "憤怒 3 級：消耗 33、冷卻 ×1.5")
	_set_sin("sloth", 50)
	check(is_equal_approx(Sins.ground_speed_mult(), 0.85), "懶惰 2 級 ×0.85")
	_set_sin("sloth", 100)
	check(is_equal_approx(Sins.ground_speed_mult(), 0.75), "懶惰 3 級 ×0.75")
	_set_sin("envy", 100)
	check(Sins.level("envy") == 0, "嫉妒 v1 只記不罰")
	# 規則檔寫錯也有下限
	var saved_rules := Sins.rules.duplicate(true)
	Sins.rules.effects.pride.max_health = [10, 10, 10, 10]
	Sins.rules.effects.sloth.ground_speed_mult = [0.1, 0.1, 0.1, 0.1]
	Sins.rules.effects.wrath.starfire_cost = [90, 90, 90, 90]
	Sins.rules.floors.max_health = 10
	check(Sins.max_health() == 60, "規則檔寫 max_health 10 時實際仍是 60")
	check(is_equal_approx(Sins.ground_speed_mult(), 0.75), "地面倍率不低於 0.75")
	check(is_equal_approx(Sins.starfire_cost(), 33.0), "星火消耗不高於 33")
	check(Sins.ground_combined(0.55) >= 0.4 - 0.0001, "和流沙相乘不低於 0.4")
	Sins.rules = saved_rules
	# 補救、平靜的一夜
	SaveGame.clear_progress()
	_set_sin("sloth", 61)
	Sins.apply_event({"key": "t_r", "remedy": {"sloth": 20}}, 2)
	check(Sins.value("sloth") == 41, "補救 −20")
	check(Sins.level("sloth") == 2, "補救後到安全點前等級不變")
	Sins.refresh_levels()
	check(Sins.level("sloth") == 1, "安全點後降到 1 級")
	Sins.state.wrath.value = 30
	Sins.add("pride", "heavy", _sin_ev("x", 2, true, "heavy", "pride"), 3)
	var calm := Sins.end_night(3)
	check(Sins.value("wrath") == 20 and Sins.value("sloth") == 31 and not calm.has("pride"), "平靜的一夜 −10；本夜有加分的不減")
	check(Sins.night_gain("pride", 3) == 0, "換夜單夜累計歸零")
	SaveGame.clear_progress()


func _test_night1_events() -> void:
	SaveGame.clear_progress()
	var story := Dialogue.story_for(0)
	var all_keys := []
	var by_node := []
	for tid in story.talks:
		var nodes: Dictionary = story.talks[tid].nodes
		for nid in nodes:
			var cs: Array = nodes[nid].get("choices", [])
			if not cs.is_empty():
				by_node.append(cs)
			for c in cs:
				var ev: Variant = c.get("event", {})
				check(ev is Dictionary and EventLog.valid_key(ev.get("key", "")), "%s/%s 的選項有事件 key" % [tid, nid])
				if ev is Dictionary:
					all_keys.append(String(ev.get("key", "")))
	check(all_keys.size() == 12, "第一夜 12 個選項（得到 %d）" % all_keys.size())
	var uniq := {}
	for k in all_keys:
		uniq[k] = true
	check(uniq.size() == 12, "key 都不重複")
	for cs in by_node:
		for c in cs:
			check(bool(Dialogue.dispatch_choice(c, cs).get("recorded", false)), "%s 記下一筆" % c.event.key)
	check(EventLog.done_keys.size() == 12 and Sins.value("sloth") == 0, "沒答應阿絨時只有 12 筆、不加懶惰")
	# 答應阿絨、結局什麼都不改變
	SaveGame.clear_progress()
	var arong := Dialogue.new("arong", story.talks.arong)
	arong.start()
	arong.advance()
	arong.choose(2)
	check(Story.has("night_01_promised_arong") and EventLog.is_done("n1_arong_promise"), "答應阿絨記下承諾")
	var finale := Dialogue.new("finale", story.talks.finale)
	finale.start()
	while finale.choices().is_empty() and not finale.is_done():
		finale.advance()
	var keep := -1
	for i in finale.choices().size():
		if String(finale.choices()[i].event.key) == "n1_finale_keep":
			keep = i
	finale.choose(keep)
	check(EventLog.is_done("n1_finale_promise_broken") and Sins.value("sloth") == 14, "違背承諾：懶惰 14（得到 %d）" % Sins.value("sloth"))
	check((story.talks.moren.nodes.c2.choices[2].get("set", {}) as Dictionary).has("night_01_moren_silent"), "不說破補旗標 night_01_moren_silent")
	SaveGame.clear_progress()


func _test_save_v2_migration() -> void:
	var path := "user://test_v1_save.json"
	var bak := SaveGame.backup_path(path)
	SaveGame.erase(path)
	SaveGame.erase(bak)
	var v1 := {"version": 1, "night": 1, "checkpoint_x": -1, "abilities": ["mistStep"],
		"story": {"night_01_asked_badger": true, "night_01_promised_arong": true, "night_01_talked_moren": true,
			"night_01_transfer_continues": true, "night_01_keeper_spared": true, "night_01_boss_down": true, "night_01_done": true},
		"personality": {"scores": {"ei": 1.0, "sn": 2.0, "tf": -1.0, "jp": 1.0}, "current": "ESFJ", "pending": "", "pending_events": 0, "events": 4}}
	var original := JSON.stringify(v1, "\t")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(original)
	f.close()
	var pk := SaveGame.peek(path)
	check(String(pk.state) == "ok" and int(pk.night) == 1, "第 1 版存檔 peek 是 ok")
	check(MenuFlow.title_options(String(pk.state)).has("continue"), "標題的「繼續旅程」還在")
	SaveGame.clear_progress()
	check(SaveGame.load_save(path) == 1, "讀回第二夜")
	check(Story.to_dict() == v1.story, "旗標一個都沒變")
	check(Personality.current == "ESFJ" and is_equal_approx(float(Personality.scores.sn), 2.0) and Personality.events == 4, "人格分數不變、不重算")
	check(Sins.value("sloth") == 14 and Sins.level("sloth") == 0, "懶惰補 14（得到 %d）" % Sins.value("sloth"))
	var want := ["n1_arong_promise", "n1_finale_keep", "n1_finale_promise_broken", "n1_moren_silent", "n1_village_ask"]
	var got := EventLog.done_keys.duplicate()
	got.sort()
	check(got == want, "events_done 剛好是回放表對應的 key：%s" % [got])
	check(FileAccess.get_file_as_string(path) == original, "讀檔不改原檔")
	check(SaveGame.save(1, path), "再存")
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(raw is Dictionary and int(raw.version) == SaveGame.VERSION and raw.has("sins") and raw.has("events_done") and raw.has("explore"), "再存是現在的版本（第 3 版）")
	check(FileAccess.file_exists(bak) and FileAccess.get_file_as_string(bak) == original, "原檔備份成 .v1.bak.json")
	SaveGame.save(1, path)
	check(FileAccess.get_file_as_string(bak) == original, "備份不被覆蓋")
	SaveGame.clear_progress()
	check(SaveGame.load_save(path) == 1 and Sins.value("sloth") == 14 and EventLog.is_done("n1_finale_keep"), "新版讀回來一樣")
	# 讀檔後再走一次結局：不重複加分
	var story := Dialogue.story_for(0)
	for c in story.talks.finale.nodes.e2.choices:
		if String(c.event.key) == "n1_finale_keep":
			Dialogue.dispatch_choice(c, story.talks.finale.nodes.e2.choices)
	check(Sins.value("sloth") == 14 and Personality.events == 4, "讀檔後再選一次不加懶惰、不加人格")
	# 比現在新的版本：不讀、不改、不刪
	var newer := JSON.stringify({"version": 99, "night": 3, "story": {}})
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(newer)
	f.close()
	check(String(SaveGame.peek(path).state) == "newer", "version 99 → newer")
	check(not MenuFlow.title_options("newer").has("continue"), "較新的存檔不給繼續")
	check(SaveGame.load_save(path) == -1 and FileAccess.get_file_as_string(path) == newer, "不讀、檔案沒被改")
	check(MenuFlow.confirm_text("new_newer").body.contains("較新的版本"), "確認框說是較新的版本")
	SaveGame.erase(path)
	SaveGame.erase(bak)
	SaveGame.clear_progress()


## 一次起跳在空中能走多遠：單跳、紙鳶二段跳（在最高點再跳），霧行再加一次空中閃避
func _air_reach(v_air: float, mist: bool, kite: bool) -> float:
	var g := Tuning.GRAVITY
	var j := -float(Tuning.ACTION.jump_velocity)
	var t := 2.0 * j / g
	if kite:
		var dj := -float(Tuning.ACTION.double_jump_velocity)
		var h := j * j / (2.0 * g) + dj * dj / (2.0 * g)
		t = j / g + dj / g + sqrt(2.0 * h / g)
	return v_air * t + (float(Tuning.FEEL.dash_distance_px) if mist else 0.0)


func _test_sins_traversal() -> void:
	SaveGame.clear_progress()
	var air0 := Player.move_speed(false, 1.0, 1.0, false)
	var ground0 := Player.move_speed(true, 1.0, 1.0, false)
	var dash0 := Tuning.dash_speed()
	for sk in ["pride", "wrath", "sloth"]:
		_set_sin(sk, 100)
	var air3 := Player.move_speed(false, 1.0, 1.0, false)
	var ground3 := Player.move_speed(true, 1.0, 1.0, false)
	near(air3, air0, "懶惰 3 級：空中水平速度不變")
	near(ground3, ground0 * 0.75, "懶惰 3 級：地面 ×0.75")
	near(Tuning.dash_speed(), dash0, "閃避速度不變")
	near(Player.move_speed(true, 0.55, 1.0, false), 255.0 * 0.55 * 0.75, "淺流沙 × 懶惰")
	check(Player.move_speed(true, 0.5, 1.0, false) >= 255.0 * 0.4 - 0.01, "地面組合倍率不低於 0.4")
	near(Player.move_speed(false, 1.0, 1.25, false), 255.0 * 1.25, "瞬息本能在空中照舊")
	for i in Night.count():
		Night.load_night(i)
		var n := i + 1
		var abil := Journey.abilities_before(i)
		var reach := _air_reach(air3, abil.has("mistStep"), abil.has("paperKite"))
		var single := _air_reach(air3, false, false)
		near(reach, _air_reach(air0, abil.has("mistStep"), abil.has("paperKite")), "第 %d 夜跳躍距離和沒有懶惰時一樣" % n)
		var segs := Night.GROUND_SEGMENTS
		for k in range(segs.size() - 1):
			var a := float(segs[k].to)
			var b := float(segs[k + 1].from)
			var pooled := false
			for pool in Night.POOLS:
				if float(pool.from) <= a + 1.0 and float(pool.to) >= b - 1.0:
					pooled = true
			var hooked := false
			for hook in Night.HOOKS:
				if float(hook.x) > a and float(hook.x) < b:
					hooked = true
			var plats := []
			for v in Night.VEILED_PLATFORMS:
				if float(v.x) >= a and float(v.x) <= b:
					plats.append(v)
			if pooled or hooked:
				continue
			if plats.is_empty():
				check(b - a < reach, "第 %d 夜缺口 %d→%d（%d）懲罰下跳得過（最遠 %.0f）" % [n, int(a), int(b), int(b - a), reach])
			else:
				var edge := a
				for v in plats:
					check(float(v.x) - edge < single, "第 %d 夜沙文平台間距 %.0f 跳得過" % [n, float(v.x) - edge])
					edge = float(v.x) + float(v.width)
				check(b - edge < single, "第 %d 夜最後一塊沙文平台到對岸跳得過" % n)
		# 不可破的石台（第五到七夜的蓮花石台 220–230 高）：三罪最重時也跳得上去（Kai 12/18：第六夜沒走完是自動試玩的走法，不是懲罰）
		var g := Tuning.GRAVITY
		var rise := pow(Tuning.ACTION.jump_velocity, 2) / (2.0 * g)
		if abil.has("paperKite"):
			rise += pow(Tuning.ACTION.double_jump_velocity, 2) / (2.0 * g)
		for b in Night.BLOCKS:
			if not bool(b.get("breakable", false)):
				check(rise > float(b.height) + 10.0, "第 %d 夜石台 %d（%d 高）懲罰下跳得上去（最高 %.0f）" % [n, int(b.x), int(b.height), rise])
		# 荊棘收回的 700 ms 內走過整個傷害範圍（寬＋20）
		for row in Night.THORN_ROWS:
			var span := float(row.width) + 20.0
			check(span / ground3 < Night.THORN_CYCLE.in_ms / 1000.0, "第 %d 夜荊棘 %d 懲罰下收回時走得過（%.2f 秒）" % [n, int(row.x), span / ground3])
	Night.load_night(0)
	SaveGame.clear_progress()


func _test_npc_cast() -> void:
	var story := Dialogue.story_for(2)
	var cast: Dictionary = story.get("npcs", {})
	check(cast.size() == 7, "第三夜七位 NPC（%d）" % cast.size())
	check(NpcState.validate_cast(cast).is_empty(), "第三夜 npcs 表沒有錯（%s）" % [NpcState.validate_cast(cast)])
	check(NpcState.attack_choice_errors(story).is_empty(), "第三夜對話的 attack 都指向 npcs 表裡的人")
	check(NpcState.validate_cast({"x": {"role": "monk"}}).size() == 1, "不認得的 role 要被擋下")
	var bad_story := {"npcs": {"xiaohe": {"role": "child"}}, "talks": {"t": {"nodes": {"a": {"choices": [{"event": {"key": "k", "action": "attack", "target": "nobody"}}]}}}}}
	check(NpcState.attack_choice_errors(bad_story).size() == 1, "attack 寫到不存在的人要被擋下")
	# 頭像 key 不能有底線（找不到圖時會退回底線前的字）
	for id in cast:
		check(not String(id).contains("_"), "NPC id %s 沒有底線" % id)
	# 每段有 x 的對話都有人站著；可攻擊的人都有三句警告
	var spots := Dialogue.cast_spots(story)
	for tid in story.talks:
		if story.talks[tid].has("x"):
			check(spots.any(func(sp): return String(sp.talk) == tid), "對話 %s 有人站著" % tid)
	for id in cast:
		if cast[id].has("warn_lines"):
			check((cast[id].get("warn_lines", []) as Array).size() == NpcState.harm_stage(), "%s 有 %d 句警告" % [id, NpcState.harm_stage()])
	var MainScript: GDScript = load("res://scripts/main.gd")
	# 沒寫警告台詞的人（孩子、第一夜的人）用通用台詞，帶名字（Kai 12/19：每個 NPC 被打都有反應）
	for stage in range(1, NpcState.harm_stage() + 1):
		var line := String(MainScript.npc_warn_line(cast.xiaohe, MainScript.npc_name(story, "xiaohe"), stage))
		check(line.begins_with("小禾："), "小禾第 %d 下有反應台詞（%s）" % [stage, line])
	check(String(MainScript.npc_name(Dialogue.story_for(0), "village")) == "老斑", "第一夜的人用對話第一句的說話人當名字")


## 照 main 的做法打一下：算不算新的一下 → 事件 → 分派
func _npc_hit_at(id: String, at: float, cast: Dictionary) -> Dictionary:
	var hit := NpcState.register_hit(id, at)
	if not bool(hit.get("counted", false)):
		return {}
	var entry: Dictionary = cast.get(id, {})
	var ev := NpcState.hit_event(id, hit, 2, "n3_%s_%s" % [String(entry.get("scene", "field")), id], entry)
	return EventLog.dispatch(ev, {}, 2)


func _test_npc_hits() -> void:
	SaveGame.clear_progress()
	var story := Dialogue.story_for(2)
	var cast: Dictionary = story.npcs
	NpcState.define_cast(cast)
	# Kai 12/19：所有 NPC 都打得到，孩子也是（遊戲裡沒有人類小孩，都是奇幻獸人）
	for id in cast:
		check(NpcState.can_take_hit(id) and NpcState.has_hurtbox(id), "%s 有受擊判定" % id)
	check(NpcState.kill_stage() == 4, "預設第 3 下受傷、第 4 下死亡（%d）" % NpcState.kill_stage())
	# 防誤打
	check(NpcState.hits_blocked(599.0, false, false, 5000.0), "600 px 內有敵人：打不到")
	check(not NpcState.hits_blocked(601.0, false, false, 5000.0), "敵人在 600 px 外：打得到")
	check(NpcState.hits_blocked(INF, true, false, 5000.0), "競技場鎖住：打不到")
	check(NpcState.hits_blocked(INF, false, true, 5000.0), "對話中：打不到")
	check(NpcState.hits_blocked(INF, false, false, 200.0), "重生後 350 ms 內：打不到")
	# 三段連擊（0、250、500 ms）只算 1 下
	Story.set_flag("night_03_gesan_returned_water")
	var first := _npc_hit_at("gesan", 10000.0, cast)
	check(bool(first.get("recorded", false)), "第 1 下記一筆")
	check(_npc_hit_at("gesan", 10250.0, cast).is_empty() and _npc_hit_at("gesan", 10500.0, cast).is_empty(), "連按三段攻擊＝1 下")
	check(String(NpcState.get_npc("gesan").state) == "wary" and int(NpcState.get_npc("gesan").warn_stage) == 1, "第 1 下：警戒")
	check(Sins.value("wrath") == 0, "警告的兩下不加罪")
	_npc_hit_at("gesan", 11300.0, cast)
	check(int(NpcState.get_npc("gesan").warn_stage) == 2 and String(NpcState.get_npc("gesan").state) == "afraid", "第 2 下：害怕")
	var third := _npc_hit_at("gesan", 12600.0, cast)
	var g := NpcState.get_npc("gesan")
	check(String(g.state) == "fled" and String(g.condition) == "hurt" and int(g.left_night) == 2, "第 3 下：受傷、這一夜離開")
	check(bool(g.alive) and int(g.health) == 1, "第 3 下還活著，血剩 1（%s）" % [g.get("health")])
	check(int(third.get("sins", {}).get("wrath", 0)) == 18, "打葛三第 3 下（他已經投降）憤怒 18（得到 %s）" % [third.get("sins", {})])
	check(NpcState.has_hurtbox("gesan"), "受傷走開的人還打得到")
	# 第 4 下：死亡，憤怒（重），之後再打不算
	var fourth := _npc_hit_at("gesan", 14000.0, cast)
	g = NpcState.get_npc("gesan")
	check(String(fourth.get("event", {}).get("type", "")) == "npc_kill", "第 4 下：記成殺死 NPC")
	check(not bool(g.alive) and String(g.state) == "dead" and String(g.condition) == "dead" and int(g.health) == 0, "第 4 下：葛三死亡")
	check(int(fourth.get("sins", {}).get("wrath", 0)) > 0, "殺死 NPC 加憤怒（%s）" % [fourth.get("sins", {})])
	check(not NpcState.has_hurtbox("gesan") and _npc_hit_at("gesan", 16000.0, cast).is_empty(), "死了之後打不到、不再記事件")
	check(not NpcState.present("gesan", 2) and not NpcState.present("gesan", 3) and not NpcState.present("gesan", 6), "死了的人之後每一夜都不出現")
	# 孩子也一樣：第 1 下有反應事件
	check(String(_npc_hit_at("xiaohe", 20000.0, cast).get("event", {}).get("type", "")) == "npc_attack", "打小禾第 1 下：有反應事件")
	# 老秤第 3 下：旗標 night_03_camp_water_spilled
	for i in 3:
		_npc_hit_at("laocheng", 30000.0 + 1500.0 * i, cast)
	check(Story.has("night_03_camp_water_spilled"), "打老秤第 3 下：水倒了")
	check(EventLog.count_tonight("npc_harm") == 2 and EventLog.count_tonight("npc_attack") == 5, "兩位各 2 次反應、1 次受傷，小禾 1 次反應")
	# 存檔讀回：死了的人還是死的（企劃書 14：讀檔後狀態不重置）
	var saved := NpcState.to_dict()
	NpcState.from_dict(saved)
	check(not NpcState.alive("gesan") and not NpcState.present("gesan", 4), "讀檔後葛三還是死的")
	check(NpcState.alive("laocheng") and int(NpcState.get_npc("laocheng").health) == 1, "讀檔後老秤還是受傷（血 1）")
	# 讀檔後同一下不再加分
	var before := Sins.value("wrath")
	var again := NpcState.hit_event("laocheng", {"stage": 3}, 2, "n3_camp_laocheng", cast.laocheng)
	check(not bool(EventLog.dispatch(again, {}, 2).get("recorded", true)) and Sins.value("wrath") == before, "同一個打人事件不加兩次")
	# 換夜：害怕減一、逃走的人回到警戒
	NpcState.end_night()
	var lc := NpcState.get_npc("laocheng")
	check(String(lc.state) == "wary" and int(lc.warn_stage) == 0 and int(lc.health) == NpcState.npc_health(), "換夜：老秤回到警戒、血補滿")
	check(String(NpcState.get_npc("gesan").state) == "dead", "換夜：死了的人不會復活")
	NpcState.define_cast(cast)
	check(not NpcState.alive("gesan"), "重新進這一夜的名單也不會讓死人復活")
	SaveGame.clear_progress()


## 第三夜劇本裡找 event key 的選項，照 Dialogue.choose 的做法選它（設旗標、分派事件）。回傳罪的變化
func _n3_choose(story: Dictionary, key: String) -> Dictionary:
	for tid in story.talks:
		var nodes: Dictionary = story.talks[tid].get("nodes", {})
		for nid in nodes:
			var list: Array = nodes[nid].get("choices", [])
			for c in list:
				if String(c.get("event", {}).get("key", "")) == key:
					check(Dialogue.available(c), "選項 %s 選得到" % key)
					Dialogue._apply_set(nodes[nid].get("set", {}))
					Dialogue._apply_set(c.get("set", {}))
					return Dialogue.dispatch_choice(c, list).get("sins", {})
	check(false, "第三夜劇本有選項 %s" % key)
	return {}


func _test_night3_story() -> void:
	SaveGame.clear_progress()
	Night.load_night(2)
	var story := Dialogue.story_for(2)
	NpcState.define_cast(story.npcs)
	# 第一夜違背對阿絨的承諾（懶惰 14），第二夜平靜（−10）：進第三夜時 4
	EventLog.dispatch(SaveGame.promise_broken_n1(), {}, 0)
	Sins.end_night(0)
	Sins.end_night(1)
	check(Sins.value("sloth") == 4, "進第三夜時懶惰 4（%d）" % Sins.value("sloth"))
	# 營地
	check(_n3_choose(story, "n3_camp_find_doctor").is_empty(), "我去找醫生：不加罪")
	_n3_choose(story, "n3_camp_promise_med")
	check(Story.has("night_03_promised_med"), "答應帶藥回來")
	check(int(_n3_choose(story, "n3_camp_punish_gesan").get("wrath", 0)) == 11, "再教訓他一頓：憤怒 11")
	var harm := {}
	for i in 3:
		harm = _npc_hit_at("gesan", 5000.0 + 1500.0 * i, story.npcs)
	check(int(harm.get("sins", {}).get("wrath", 0)) == 9, "打葛三第 3 下（同場景）：憤怒 9")
	for i in 3:
		harm = _npc_hit_at("laocheng", 20000.0 + 1500.0 * i, story.npcs)
	check(int(harm.get("sins", {}).get("wrath", 0)) == 20, "打老秤第 3 下：憤怒 20")
	# 離開營地
	check(StoryTriggers.check(story, 1400.0, 2).size() == 1 and Story.has("night_03_left_camp"), "走過 1300：離開營地")
	# 哨站
	_n3_choose(story, "n3_ross_ask_count")
	Story.set_flag("night_03_ross_warned_drain")
	check(int(_n3_choose(story, "n3_ross_send_asuo").get("pride", 0)) == 18, "叫阿梭爬排水道：傲慢 18")
	check(int(_n3_choose(story, "n3_ross_deny_blame").get("pride", 0)) == 5, "是他自己要去的：傲慢 5")
	check(int(_n3_choose(story, "n3_ross_pouch_asuo").get("sloth", 0)) == 24, "藥袋交給阿梭：懶惰 24")
	check(Story.has("night_03_asuo_hurt_by_pouch") and not Story.has("night_03_has_pouch"), "阿梭帶著藥袋走了")
	# 期限點：藥袋不在身上就不罰
	StoryTriggers.check(story, 4200.0, 2)
	check(not EventLog.is_done("n3_deadline_camp_promise_med"), "藥袋給了阿梭：期限點不罰")
	# 登記桌
	_n3_choose(story, "n3_desk_promise_city")
	check(Dialogue.next_of(story.talks.desk.nodes.d3) == "d4", "打傷過人：艾德倫提起")
	check(int(_n3_choose(story, "n3_desk_deny_harm").get("pride", 0)) == 12, "他擋了我的路：傲慢 12")
	# 結局
	var strike := _n3_choose(story, "n3_finale_strike")
	check(int(strike.get("wrath", 0)) == 10, "再打一次：18 但只剩單夜上限的 10（%s）" % [strike])
	check(int(_n3_choose(story, "n3_finale_leave_xiaohe").get("sloth", 0)) == 23, "天快亮了，先走吧：懶惰 23")
	check(Sins.value("wrath") == 50 and Sins.value("pride") == 35 and Sins.value("sloth") == 51,
		"最壞的玩家：憤怒 50、傲慢 35、懶惰 51（%d、%d、%d）" % [Sins.value("wrath"), Sins.value("pride"), Sins.value("sloth")])
	var changes := Sins.refresh_levels()
	check(Sins.level("wrath") == 2 and Sins.level("pride") == 1 and Sins.level("sloth") == 2 and changes.size() == 3, "等級：憤怒 2、傲慢 1、懶惰 2")
	check(EventLog.count_tonight("promise") == 2 and EventLog.count_tonight("promise_kept") == 0, "答應 2 次、做到 0 次")
	# 回營地：遲來兌現（登記桌之後）＋補救
	Story.set_flag("night_03_talked_desk")
	var fired := StoryTriggers.check(story, 400.0, 2)
	check(fired.size() == 2, "回營地：遲來兌現和補救都發生（%d）" % fired.size())
	check(Sins.value("sloth") == 31 and Sins.value("wrath") == 30, "懶惰 −20、憤怒 −20（%d、%d）" % [Sins.value("sloth"), Sins.value("wrath")])
	check(StoryTriggers.check(story, 400.0, 2).is_empty(), "每個觸發一夜一次")
	var lines := Dialogue.summary_lines(story)
	check(lines.has("老秤的水倒進了沙裡。那一晚，營地沒有人喝到水。") and lines.size() == 3, "結算句：水倒了、阿梭擦傷、小禾上藥（%s）" % [lines])

	# 另一條路：答應帶藥、先放著、走過戲台燈 → 懶惰 18；答應過時藥袋送回去是兌現
	SaveGame.clear_progress()
	NpcState.define_cast(story.npcs)
	EventLog.dispatch(SaveGame.promise_broken_n1(), {}, 0)
	Sins.end_night(0)
	_n3_choose(story, "n3_camp_look_foot")
	var lent := StoryTriggers.check(story, 300.0, 2)
	check(lent.size() == 1 and float(lent[0].get("energy", 0)) == -40.0, "先讓我看看他的腳：燈火 −40")
	_n3_choose(story, "n3_camp_find_doctor")
	_n3_choose(story, "n3_camp_promise_med")
	_n3_choose(story, "n3_ross_pouch_hold")
	check(Story.has("night_03_has_pouch"), "藥袋在身上")
	StoryTriggers.check(story, 4190.0, 2)
	check(EventLog.is_done("n3_deadline_camp_promise_med") and Sins.night_gain("sloth", 2) == 18, "帶著藥袋走過戲台燈：懶惰 18（%d）" % Sins.night_gain("sloth", 2))
	SaveGame.clear_progress()
	_n3_choose(story, "n3_camp_find_doctor")
	_n3_choose(story, "n3_camp_promise_med")
	_n3_choose(story, "n3_ross_pouch_self")
	StoryTriggers.check(story, 1400.0, 2)
	check(StoryTriggers.check(story, 2400.0, 2).is_empty(), "還沒回營地：沒有交")
	StoryTriggers.check(story, 420.0, 2)
	check(EventLog.is_done("n3_camp_pouch_kept") and EventLog.count_tonight("promise_kept") == 1 and Story.has("night_03_med_delivered"), "走回營地：藥交給禾嫂（兌現）")
	StoryTriggers.check(story, 4300.0, 2)
	check(not EventLog.is_done("n3_deadline_camp_promise_med") and Sins.value("sloth") == 0, "交了藥：期限點不罰")
	# 一般玩家：三罪都 0
	check(Sins.value("wrath") == 0 and Sins.value("pride") == 0, "沒打人、沒推責任：憤怒、傲慢 0")
	SaveGame.clear_progress()
	Night.load_night(0)


## Kai 12/18：開始對話時白貓停在 NPC 前方固定距離，不重疊 NPC 或道具；落地才開；頭上「…」不和其他物件重疊
func _test_talk_spots() -> void:
	var t: Dictionary = Tuning.TALK
	var half := float(t.cat_half_w)
	for i in Night.count():
		Night.load_night(i)
		var n := i + 1
		var story := Dialogue.story_for(i)
		var obs := TalkSpot.obstacles(story, i)
		var spots := TalkSpot.spots(story, i)
		var cast := TalkSpot.cast(story)
		for c in cast:
			var tid := String(c.talk)
			if tid == "":
				continue
			check(spots.has(tid), "第 %d 夜 %s（%s）有站位" % [n, tid, c.id])
			if not spots.has(tid):
				continue
			var sp: Dictionary = spots[tid]
			var x := float(sp.x)
			var l := float(c.x) - float(c.half_w)
			var r := float(c.x) + float(c.half_w)
			var gap := maxf(l - (x + half), (x - half) - r)
			check(gap >= float(t.npc_gap) - 0.01, "第 %d 夜 %s：白貓離 NPC 圖邊 %.1f（≥ %d）" % [n, tid, gap, int(t.npc_gap)])
			check(int(sp.face) == (1 if x < float(c.x) else -1), "第 %d 夜 %s：白貓面向 NPC" % [n, tid])
			check(TalkSpot.blocked_by(x, obs, String(c.id), false) == "", "第 %d 夜 %s：站位在地面上、不碰 NPC、燈臺、荊棘、石台、流沙" % [n, tid])
			check(TalkSpot.npc_between(x, float(c.x), String(c.id), obs) == "", "第 %d 夜 %s：白貓和 NPC 中間沒有隔著別的 NPC（%s）" % [n, tid, TalkSpot.npc_between(x, float(c.x), String(c.id), obs)])
			# 只有第一夜的阿絨（晾衣繩、神龕和荊棘之間太擠）准許壓在村莊背景道具前面；其他都要完全不壓
			if not (i == 0 and tid == "arong"):
				check(bool(sp.strict), "第 %d 夜 %s：站位不壓背景道具（%s）" % [n, tid, TalkSpot.blocked_by(x, obs, String(c.id), true)])
			check(int(sp.face) == 1, "第 %d 夜 %s：從 NPC 面朝的那一邊（左邊）走過去" % [n, tid])
			var talk: Dictionary = story.talks[tid]
			check(TalkSpot.trigger_x(float(talk.x), sp) <= x, "第 %d 夜 %s：走到站位以前就會開始（劇本 x %d）" % [n, tid, int(talk.x)])
		# 「…」置中在頭上，不和燈臺、道具、其他 NPC、棧板重疊
		for c in cast:
			if String(c.talk) == "":
				continue
			var mark := TalkSpot.mark_rect(float(c.x), float(c.h), Night.GROUND_TOP)
			for o in obs:
				if o.kind == "npc" and String(o.id) == String(c.id):
					continue
				var span: Vector2 = o.span
				var box := Rect2(span.x, float(o.top), span.y - span.x, float(o.bottom) - float(o.top))
				check(not mark.intersects(box), "第 %d 夜 %s 頭上的「…」不碰 %s" % [n, c.id, o.name])
	Night.load_night(0)
	# 抓原本的 bug：第一夜莫倫原本站在坑邊和燈臺之間，白貓走到對話點就開、和莫倫的手杖疊在一起
	Night.load_night(0)
	var moren: Dictionary = TalkSpot.spots(Dialogue.story_for(0), 0).get("moren", {})
	check(not moren.is_empty() and float(moren.x) > 3220.0 + float(t.body_half_w) + float(t.edge), "莫倫的站位在坑邊右邊、站得住（%s）" % [moren])
	# 純邏輯：沒有空間就找不到（不硬開）
	var crowd := [{"name": "牆", "kind": "lamp", "id": "", "span": Vector2(0, 10000), "top": 0.0, "bottom": 600.0}]
	check(TalkSpot.find(3500.0, 40.0, "x", crowd).is_empty(), "四周都被擋住：沒有站位，不開始")
	# 抓 12/18 截圖的問題：第三夜營地白貓站在阿梭左邊、隔著阿梭跟禾嫂說話
	var line := [{"name": "NPC 前", "kind": "npc", "id": "front", "span": Vector2(230, 290), "top": 500.0, "bottom": 600.0},
		{"name": "NPC 後", "kind": "npc", "id": "back", "span": Vector2(340, 400), "top": 500.0, "bottom": 600.0}]
	var behind := TalkSpot.find(370.0, 30.0, "back", line)
	check(behind.is_empty() or (TalkSpot.npc_between(float(behind.x), 370.0, "back", line) == ""), "不隔著別的 NPC 說話（%s）" % [behind])
	var hesao: Dictionary = {}
	Night.load_night(2)
	hesao = TalkSpot.spots(Dialogue.story_for(2), 2).get("camp", {})
	check(not hesao.is_empty() and TalkSpot.npc_between(float(hesao.x), float(hesao.npc_x), "hesao", TalkSpot.obstacles(Dialogue.story_for(2), 2)) == "", "第三夜營地：白貓直接站在禾嫂前面（%s）" % [hesao])
	check(not hesao.is_empty() and float(hesao.x) > Night.HERO_START_X, "第三夜營地：站位在出生點右邊，不會一出生就往回走、開對話（%s）" % [hesao])
	Night.load_night(0)
	check(TalkSpot.in_reach(float(moren.x) - 100.0, moren) and not TalkSpot.in_reach(float(moren.x) - 400.0, moren), "站位左邊 160 以內按 E 才算")
	# 自動走去站位：到了就停
	check(Player.auto_walk_axis(100.0, 200.0, 4.0) == 1.0 and Player.auto_walk_axis(300.0, 200.0, 4.0) == -1.0 and Player.auto_walk_axis(198.0, 200.0, 4.0) == 0.0, "自動走路往站位走、到了就停")
	# 主程式：空中不開對話（等落地）、對話紀錄的判斷
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	check(main_src.contains("if not player.is_on_floor():\n\t\tplayer.auto_walk_x = NAN\n\t\treturn"), "在空中：等落地才走去站位、才開對話")
	check(main_src.contains("now >= boss_fall_done_at and player.is_on_floor()"), "結尾對話也等落地")
	var main_script: GDScript = load("res://scripts/main.gd")
	var good := {"id": "a", "floor": true, "dx": 0.0, "face": 1, "want_face": 1, "gap": 40.0, "air_press": true, "strict": true}
	check(main_script.talk_trace_ok([good], 1, 40.0), "站位紀錄齊全時算過")
	for bad_case in [["floor", false], ["dx", 30.0], ["face", -1], ["gap", 10.0]]:
		var bad := good.duplicate()
		bad[bad_case[0]] = bad_case[1]
		check(not main_script.talk_trace_ok([bad], 1, 40.0), "站位紀錄 %s = %s 時不算過" % bad_case)
	check(not main_script.talk_trace_ok([good, "b 沒有開始"], 2, 40.0), "有一段沒開始就不算過")


## Kai 12/18：地面下半像被切掉（坑邊下面是筆直的邊和方形暗磚）。岩體要鋪到畫面底，坑邊每列錯開
func _test_ground_fill() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/level/night_level.gd")
	for i in Night.count():
		Night.load_night(i)
		var meta := TalkSpot.art_meta(i)
		var mid: Dictionary = meta.stone_mid
		var k := NightLevel.GROUND_ART_SCALE
		var rows := NightLevel.fill_rows(float(mid.h), k)
		var tile_h := float(mid.h) * (1.0 - NightLevel.FILL_SKIP) * k
		check(rows.size() >= 3, "第 %d 夜岩體至少三列（%d）" % [i + 1, rows.size()])
		# 第一列從頂排石塊裡面開始（頂排底下不留縫）
		check(float(rows[0]) < Night.GROUND_TOP + float(mid.h - mid.surface_y) * k, "第 %d 夜第一列岩體塞在頂排石塊底下" % (i + 1))
		# 最後一列的下緣蓋過鏡頭下限 720
		check(float(rows[-1]) + tile_h >= 720.0 + 10.0, "第 %d 夜岩體一路鋪到畫面底（到 %.0f）" % [i + 1, float(rows[-1]) + tile_h])
		# 相鄰兩列有重疊（上一列蓋住下一列的上緣）
		for r in range(1, rows.size()):
			check(float(rows[r]) - float(rows[r - 1]) < tile_h * 0.6, "第 %d 夜第 %d 列和上一列疊起來" % [i + 1, r])
		for key in ["stone_left", "stone_right", "stone_mid"]:
			check(meta.has(key), "第 %d 夜有 %s（坑邊用它的下半段，不另外畫）" % [i + 1, key])
	Night.load_night(0)
	check(NightLevel.fill_shade(0) <= 0.58 and NightLevel.fill_shade(20) >= 0.4, "岩體壓暗，不過亮")
	var jag: Array = NightLevel.FILL_JAG
	check(jag.size() >= 3 and jag.min() != jag.max(), "坑邊每列錯開，不是一條直線")
	check(not src.contains("draw_rect(") and not src.contains("draw_colored_polygon("), "地面不用程式畫的幾何圖形")
	check(not src.contains("var y := G + h * 0.55 + row * (h - 14.0)"), "舊的兩排整片填充拿掉了")


## Kai 12/18：上一輪三罪最重的第六夜 finished false——送到 4920 正好在小怪巡邏裡被打倒，重生回 1300 的燈臺，
## 自動試玩走到 2800 的蓮花石台前跳不上去（每格放開跳躍鍵，跳一半就被削減）。懲罰本身不影響跳躍
func _test_smoke_climb() -> void:
	var main_script: GDScript = load("res://scripts/main.gd")
	Night.load_night(5)
	near(main_script.smoke_reskip_x(Night.LAMP_STANDS, Night.ARENA_LEFT), 4590.0 - 40.0, "第六夜再送一次：送到頭目區前的燈臺旁（4550）")
	var b: int = main_script.block_ahead(Night.BLOCKS, {}, 2750.0, 90.0)
	check(b >= 0 and int(Night.BLOCKS[b].x) == 2800, "第六夜 2750：前面是 2800 的蓮花石台")
	check(main_script.block_ahead(Night.BLOCKS, {}, 2600.0, 90.0) == -1, "離石台還遠：不爬")
	check(main_script.block_ahead(Night.BLOCKS, {}, 4380.0, 90.0) == -1, "裂牆不爬（照舊撞碎）")
	Night.load_night(0)
	check(main_script.smoke_reskip_x([], 5120.0) == 4920.0, "沒有燈臺：照舊送到頭目區前 200")
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	check(main_src.contains("if action == \"jump\" and (climb_stage == 1 or climb_stage == 3):"), "爬石台時跳躍鍵按住，不被每格放開削減")


## ---- sprint4 房間制（整座城一張大地圖的底層）----

func _test_rooms_graybox() -> void:
	var m := RoomMap.load_file("res://data/rooms/graybox.json")
	check(m.load_errors.is_empty(), "讀得進來：%s" % [m.load_errors])
	var errors := m.validate()
	check(errors.is_empty(), "資料檢查全過：%s" % [errors])
	check(m.rooms.size() >= 3 and m.rooms.size() <= 5, "3–5 間（%d）" % m.rooms.size())
	var tall := false
	var down := false
	for r in m.rooms:
		if (r.size as Vector2).y >= 2.0 and (r.size as Vector2).x <= 1.0:
			tall = true
		for e in r.exits:
			if String(e.side) == "bottom":
				down = true
	check(tall, "有一間豎井（一格寬、兩格高以上）")
	check(down, "有一條往下的路（下方出口）")
	var all := m.reachable(String(m.start.room), Journey.ABILITIES.keys())
	check(all.size() == m.rooms.size(), "從入口走得到每一間（%d／%d）" % [all.size(), m.rooms.size()])
	for r in m.rooms:
		check(m.reachable(String(r.id), Journey.ABILITIES.keys()).has(m.start.room), "%s 走得回入口" % r.id)
	check(RoomMap.requirement_met("", []) and not RoomMap.requirement_met("paperKite", []) and RoomMap.requirement_met("flag:x", [], {"x": true}), "能力、旗標條件")
	# 自動路線：每一跳跳得上去（單跳 ≤ 110 px、二段跳 ≤ 230 px），水平距離跳得到
	var y := float((m.start.pos as Vector2).y)
	var x := float((m.start.pos as Vector2).x)
	var visited := {String(m.start.room): true}
	for step in m.autoroute:
		var act := String(step.get("act", "walk"))
		var ty := float(step.get("y", y))
		var tx := float(step.get("x", x))
		var fx := float(step.get("from_x", x))
		if act == "jump":
			check(y - ty <= 110.0 and absf(tx - fx) <= 200.0, "單跳 %s：高 %d 寬 %d" % [step.get("note", ""), y - ty, absf(tx - fx)])
		elif act == "double":
			check(y - ty <= 230.0, "二段跳 %s：高 %d" % [step.get("note", ""), y - ty])
		elif act == "drop" or act == "fall":
			check(ty > y, "往下 %s" % step.get("note", ""))
		check(not m.point_in_solid(Vector2(tx, ty - 10.0)), "路點不在牆裡：%s" % [step])
		var rid := m.room_at(Vector2(tx, ty - 32.0))
		check(rid != "", "路點在房間裡：%s" % [step])
		visited[rid] = true
		x = tx
		y = ty
	check(visited.size() == m.rooms.size(), "自動路線走過每一間（%d）" % visited.size())
	check(String(m.autoroute[m.autoroute.size() - 1].get("act", "")) == "map", "最後一站打開地圖")
	# 換房的判定：出口兩邊的房間 room_at 有遲滯（站在邊界上不會一直換來換去）
	var hall: Rect2 = m.get_room("gb_hall").rect
	check(m.room_at(Vector2(hall.position.x + 1.0, 560.0), "gb_entry") == "gb_hall" and m.room_at(Vector2(hall.position.x - 1.0, 560.0), "gb_hall") == "gb_entry", "邊界兩側各屬一間")
	check(m.room_at(Vector2(-5000.0, -5000.0), "gb_hall") == "gb_hall", "跑出所有房間時留在原來那間")
	check(m.exit_between("gb_roof", "gb_cellar").get("transition", "") == "fade" and m.exit_between("gb_entry", "gb_hall").get("transition", "") == "slide", "往下掉進地窖是淡出淡入、走過去是滑動")
	check(ResourceLoader.exists("res://rooms.tscn"), "灰盒場景在")
	# 壞資料：檢查抓得到
	var bad := RoomMap.from_dict({"format": 1, "area": "bad", "rooms": [
		{"id": "a", "cell": [0, 0], "size": [1, 1], "exits": [{"side": "right", "to": "b", "span": [120, 600]}]},
		{"id": "a", "cell": [0, 0], "size": [0.5, 1]}]})
	check(bad.validate().size() >= 3, "重複 id、太小、重疊、出口接不到都抓得到（%d）" % bad.validate().size())


func _test_rooms_compat() -> void:
	for i in Night.count():
		var d: Dictionary = Night.all[i]
		var m := RoomMap.from_night(d, i)
		var w := float(d.width)
		check(m.validate().is_empty(), "第 %d 夜資料檢查：%s" % [i + 1, m.validate()])
		check(m.area == "n%d" % (i + 1) and m.rooms.size() >= 2, "第 %d 夜是一列房間（%d 間）" % [i + 1, m.rooms.size()])
		var x := 0.0
		for r in m.rooms:
			var rr: Rect2 = r.rect
			near(rr.position.x, x, "第 %d 夜 %s 接在前一間後面" % [i + 1, r.id])
			check(rr.size.x >= RoomMap.VIEW.x - 0.5, "第 %d 夜 %s 不比畫面窄" % [i + 1, r.id])
			check(String(r.camera) == "legacy" and m.camera_bounds(String(r.id)) == Rect2(0, 0, w, 720), "第 %d 夜 %s 鏡頭範圍不變" % [i + 1, r.id])
			x = rr.end.x
		near(x, w, "第 %d 夜接到最右邊" % (i + 1))
		check(m.room_at(Vector2(float(d.hero_start_x), 560.0)) == String(m.start.room), "第 %d 夜起點在第一間" % (i + 1))
		check(m.room_at(Vector2(float(d.boss_x), 560.0)).ends_with("arena") or float(d.arena_left) >= w - RoomMap.VIEW.x, "第 %d 夜頭目在頭目場" % (i + 1))
		check(m.reachable(String(m.start.room), []).size() == m.rooms.size(), "第 %d 夜一路走得到底" % (i + 1))
		check(RoomMap.for_night(i).rooms.size() == m.rooms.size(), "for_night 沒有資料檔時用相容層")


func _test_room_camera() -> void:
	var b := Rect2(2160, -480, 1080, 1200)
	var c := RoomCamera.clamp_center(Vector2(0, 0), b)
	var view := Rect2(c - RoomCamera.VIEW / 2.0, RoomCamera.VIEW)
	check(b.grow(0.01).encloses(view), "鏡頭夾在豎井裡")
	near(RoomCamera.clamp_center(Vector2(9999, 9999), Rect2(0, 0, 500, 300)).x, 250.0, "比畫面小的那一軸置中")
	# 垂直跟隨：腳在畫面 140..470 之間
	for foot: float in [-400.0, 0.0, 300.0, 600.0, 1100.0]:
		for anchor: float in [foot, foot - 300.0, foot + 300.0]:
			var cy := RoomCamera.follow_y(foot, anchor)
			var on_screen := foot - (cy - RoomCamera.VIEW.y / 2.0)
			check(on_screen >= RoomCamera.BAND_TOP - 0.5 and on_screen <= RoomCamera.BAND_BOTTOM + 0.5, "腳在畫面裡（%d、%d → %d）" % [foot, anchor, on_screen])
	near(RoomCamera.look_offset(100.0, 1), 0.0, "按一下不看下方")
	near(RoomCamera.look_offset(400.0, 1), RoomCamera.LOOK_DOWN_PX, "按住看下方")
	near(RoomCamera.look_offset(400.0, -1), -RoomCamera.LOOK_UP_PX, "舉燈看上方")
	var lock := RoomCamera.target(Vector2(100, 100), 1, Rect2(0, 0, 1080, 600), "lock", 100.0, 0.0)
	near(lock.x, 540.0, "鎖定房間在中心")
	# 站在房間頂端附近看下方：鏡頭真的往下移（不被邊界吃掉）；到房間底就停
	var cellar := Rect2(3240, 120, 1080, 1200)
	var plain := RoomCamera.target(Vector2(3940, 400), 1, cellar, "follow", 400.0, 0.0)
	var down := RoomCamera.target(Vector2(3940, 400), 1, cellar, "follow", 400.0, RoomCamera.LOOK_DOWN_PX)
	near(down.y - plain.y, RoomCamera.LOOK_DOWN_PX, "房間頂端看下方移 180")
	var floor_down := RoomCamera.target(Vector2(3940, 1200), 1, cellar, "follow", 1200.0, RoomCamera.LOOK_DOWN_PX)
	near(floor_down.y, cellar.end.y - RoomCamera.VIEW.y / 2.0, "房間底看下方不超出房間")
	near(RoomCamera.slide(0.0, Vector2.ZERO, Vector2(100, 0)).x, 0.0, "滑動從起點開始")
	near(RoomCamera.slide(RoomCamera.SLIDE_MS, Vector2.ZERO, Vector2(100, 0)).x, 100.0, "滑動停在終點")
	check(RoomCamera.SLIDE_MS <= 400.0 and RoomCamera.FADE_MS <= 500.0, "換房過渡很短")
	var lowest := 1.0
	for t in range(-20, 420, 10):
		var k := RoomCamera.fade_k(float(t))
		check(k <= 1.0 and k >= RoomCamera.FADE_MIN - 0.001, "淡出淡入只變暗、不閃白（t %d → %.2f）" % [t, k])
		lowest = minf(lowest, k)
	near(lowest, RoomCamera.FADE_MIN, "最暗那一刻", 0.02)
	check(not RoomCamera.fade_cut(100.0) and RoomCamera.fade_cut(RoomCamera.FADE_MS / 2.0), "最暗時才切鏡頭")
	for dk: float in [0.4, 0.58, 0.66, 0.7, 0.9]:
		var col := RoomCamera.dark_color(dk)
		check(col.r <= RoomCamera.DARK_BASE.r * 1.1 + 0.001 and col.b <= RoomCamera.DARK_BASE.b * 1.1 + 0.001, "房間暗度 %.2f 不比七夜亮" % dk)
	near(RoomCamera.dark_color(0.58).r, RoomCamera.DARK_BASE.r, "第一夜的暗度一樣")
	var mid := RoomCamera.dark_blend(200.0, Color(0.4, 0.4, 0.4), Color(0.2, 0.2, 0.2))
	near(mid.r, 0.3, "換房暗度漸變")


func _test_explore_save_v3() -> void:
	Explore.reset()
	check(Explore.see("graybox", "gb_entry") and not Explore.see("graybox", "gb_entry") and Explore.see("graybox", "gb_hall"), "同一間只記一次")
	check(Explore.seen("graybox") == ["gb_entry", "gb_hall"] and Explore.has_seen("graybox", "gb_hall") and not Explore.has_seen("graybox", "gb_roof"), "照順序記")
	var d := Explore.to_dict()
	Explore.reset()
	Explore.from_dict(JSON.parse_string(JSON.stringify(d)))
	check(Explore.seen("graybox") == ["gb_entry", "gb_hall"], "存讀一樣")
	Explore.from_dict({"rooms_seen": {"x": "壞", "y": [1, "ok"]}})
	check(Explore.seen("x").is_empty() and Explore.seen("y") == ["ok"], "壞資料跳過")
	Explore.from_dict(d)
	var inf := Explore.infer(2, -1.0)
	check(Explore.seen("graybox") == ["gb_entry", "gb_hall"], "推算不動到目前的記錄")
	var rs: Dictionary = inf.rooms_seen
	check(rs.has("n1") and rs.has("n2") and (rs.n1 as Array).size() == RoomMap.for_night(0).rooms.size(), "前兩夜的房間都算走過")
	check(rs.has("n3") and (rs.n3 as Array).size() == 1, "第三夜只算開頭那間")
	var lamp_x := float(Night.all[2].width) - 10.0
	check((Explore.infer(2, lamp_x).rooms_seen.n3 as Array).size() == RoomMap.for_night(2).rooms.size(), "燈臺在最後：整夜都算走過")
	SaveGame.clear_progress()
	check(Explore.rooms_seen.is_empty(), "清進度也清探索")
	# 第 2 版 → 第 3 版
	var path := "user://test_v2_save.json"
	var bak := SaveGame.backup_path(path, 2)
	SaveGame.erase(path)
	SaveGame.erase(bak)
	var v2 := {"version": 2, "night": 2, "checkpoint_x": 1500, "abilities": ["mistStep", "sandWalk"],
		"story": {"night_01_done": true, "night_02_done": true}, "personality": {"scores": {"ei": 0.0, "sn": 0.0, "tf": 0.0, "jp": 0.0}, "current": "", "pending": "", "pending_events": 0, "events": 0},
		"sins": {}, "events_done": []}
	var original := JSON.stringify(v2, "\t")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(original)
	f.close()
	var pk := SaveGame.peek(path)
	check(String(pk.state) == "ok" and int(pk.night) == 2, "第 2 版 peek 是 ok（%s）" % [pk])
	check(MenuFlow.title_options(String(pk.state)).has("continue"), "第 2 版的「繼續旅程」還在")
	check(SaveGame.load_save(path) == 2, "讀回第三夜")
	check(Journey.has("sandWalk") and Story.has("night_02_done"), "能力、旗標不變")
	check(Explore.seen("n1").size() == RoomMap.for_night(0).rooms.size() and Explore.seen("n3").size() >= 1, "探索照進度補上（第三夜 %s）" % [Explore.seen("n3")])
	check(FileAccess.get_file_as_string(path) == original, "讀檔不改原檔")
	check(SaveGame.save(2, path, 1500.0), "再存")
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(raw is Dictionary and int(raw.version) == 3 and raw.has("explore"), "再存是第 3 版")
	check(FileAccess.file_exists(bak) and FileAccess.get_file_as_string(bak) == original, "原檔備份成 .v2.bak.json")
	SaveGame.clear_progress()
	check(SaveGame.load_save(path) == 2 and Explore.seen("n1").size() == RoomMap.for_night(0).rooms.size(), "第 3 版讀回來一樣")
	# 第 1 版一路轉到第 3 版
	var v1 := {"version": 1, "night": 1, "checkpoint_x": -1, "abilities": ["mistStep"], "story": {"night_01_done": true},
		"personality": {"scores": {"ei": 0.0, "sn": 0.0, "tf": 0.0, "jp": 0.0}, "current": "", "pending": "", "pending_events": 0, "events": 0}}
	var m1 := SaveGame.migrate(v1)
	check(int(m1.version) == 3 and m1.has("sins") and m1.has("explore") and (m1.explore.rooms_seen as Dictionary).has("n1"), "第 1 版一路轉到第 3 版")
	SaveGame.erase(path)
	SaveGame.erase(bak)
	SaveGame.erase(SaveGame.backup_path(path, 1))
	SaveGame.clear_progress()


func _test_rooms_ui() -> void:
	check(Player.wants_drop(true, true, true) and not Player.wants_drop(true, false, true) and not Player.wants_drop(false, true, true) and not Player.wants_drop(true, true, false), "站在單向平台上按住下再跳才往下穿")
	check(Player.contact_side(-1.0) == 1 and Player.contact_side(1.0) == -1 and Player.contact_side(0.2) == 0, "貼牆：牆在右 1、在左 -1、地板不算")
	check(Player.pushing_wall(1, 1) and not Player.pushing_wall(1, -1) and not Player.pushing_wall(0, 1), "往牆推")
	check(InputMap.has_action("look_down") and InputMap.has_action("map"), "有 look_down、map 動作")
	# 地圖排版：框不重疊、都在地圖區裡；縮放、平移後點得到同一間
	var m := RoomMap.load_file("res://data/rooms/graybox.json")
	var ids := m.ids()
	for z: float in [1.0, 0.5]:
		var rects := MapScreen.layout(m, ids, MapScreen.AREA, z, Vector2.ZERO)
		check(rects.size() == ids.size(), "每間都排上")
		for a in rects:
			check(MapScreen.AREA.grow(1.0).encloses(rects[a]), "%s 在地圖框裡（縮放 %.1f）" % [a, z])
			for bb in rects:
				if a < bb:
					check(not (rects[a] as Rect2).intersects(rects[bb]), "%s 和 %s 不重疊" % [a, bb])
		var shaft: Rect2 = rects["gb_shaft"]
		check(MapScreen.room_under(rects, shaft.get_center()) == "gb_shaft", "滑鼠指到豎井")
		var at := MapScreen.world_to_map(m, ids, MapScreen.AREA, z, Vector2.ZERO, (m.get_room("gb_cellar").rect as Rect2).get_center())
		check((rects["gb_cellar"] as Rect2).has_point(at), "主角標記畫在所在房間上")
	check(MapScreen.layout(m, ["gb_entry"], MapScreen.AREA, 1.0, Vector2.ZERO).size() == 1, "沒去過的房間不畫")
	check(MapScreen.layout(m, [], MapScreen.AREA, 1.0, Vector2.ZERO).is_empty(), "一間都沒去過：空的")
	var cells := MapScreen.frame_cells(Rect2(0, 0, 100, 60), Vector2(128, 128), 36.0, 15.0)
	check(cells.size() == 8, "九宮格框八塊（中間不畫）")
	var n1 := RoomMap.for_night(0)
	var r1 := MapScreen.layout(n1, n1.ids(), MapScreen.AREA, 1.0, Vector2.ZERO)
	for a in r1:
		for bb in r1:
			if a < bb:
				check(not (r1[a] as Rect2).intersects(r1[bb]), "第一夜 %s 和 %s 不重疊" % [a, bb])
	for path in ["res://assets/ui/slot.webp", "res://assets/ui/panels/star_charm.webp"]:
		check(ResourceLoader.exists(path), "地圖用現有的圖 %s" % path)
	# 新檔不用程式畫的幾何圖形
	var banned := ["draw_rect(", "draw_line(", "draw_circle(", "draw_polygon(", "draw_colored_polygon(", "draw_arc(", "draw_polyline(", "draw_multiline("]
	for path in ["res://scripts/level/room_level.gd", "res://scripts/ui/map_screen.gd", "res://scripts/room_world.gd", "res://scripts/systems/room_camera.gd",
			"res://scripts/systems/room_view.gd", "res://scripts/level/city_night_level.gd", "res://scripts/data/city_night.gd"]:
		var src := FileAccess.get_file_as_string(path)
		check(src.length() > 0, "%s 在" % path)
		for fn in banned:
			check(not src.contains(fn), "%s 不用 %s" % [path.get_file(), fn])
	# 地形一塊一塊鋪在牆裡面（不超出）
	for row in RoomLevel.fill_rows(Rect2(0, 0, 200, 130), 40.0):
		check(float(row[0]) >= 0.0 and float(row[0]) + float(row[1]) <= 130.01 and float(row[2]) <= RoomLevel.SHADE_TOP, "石塊一列在範圍裡、不比表面亮")
	for piece in RoomLevel.row_pieces(10.0, 250.0, 64.0, 20.0):
		check(float(piece[0]) >= 10.0 - 0.01 and float(piece[0]) + float(piece[1]) <= 250.0 + 0.01, "一塊石塊在範圍裡")
	# 操作說明多兩列，最後一列放得下（不壓到返回）
	for y0: float in [196.0, 236.0]:
		var step := MenuFlow.control_row_step(y0)
		check(y0 + step * (MenuFlow.CONTROLS.size() - 1) <= 580.0 and step >= 28.0, "操作說明 %d 列放得下（從 %d、行距 %.1f）" % [MenuFlow.CONTROLS.size(), y0, step])
	# 字型不缺字：地圖畫面、房間名
	var font := DialogueBox.ui_font()
	var strings: Array = ["地圖　・　", "目前　", "已探索 0／5", "〈 返回", "Tab、M 關閉　拖曳移動　滾輪縮放", m.title]
	for r in m.rooms:
		strings.append(r.name)
	for i in Night.count():
		var nm := RoomMap.for_night(i)
		strings.append(nm.title)
		for r in nm.rooms:
			strings.append(r.name)
	var missing := {}
	for text in strings:
		for ch in String(text):
			if ch.unicode_at(0) >= 0x20 and font != null and not font.has_char(ch.unicode_at(0)):
				missing[ch] = true
	check(font != null and missing.is_empty(), "地圖字型缺字：%s" % "".join(missing.keys()))


## ---- sprint4 全城切片（城門區 17 間＋鏡市 2 間）----

const CITY_IDS := ["G01", "G02", "G03", "G04", "G05", "G06", "G07", "G08", "G09", "G10", "G11", "G12", "G13", "G14", "G15",
	"G18", "G19", "M01", "M12"]
const CITY_START_ABILITIES := ["mistStep", "sandWalk"]


func _test_city_slice_data() -> void:
	var m := RoomMap.load_file("res://data/rooms/city.json")
	check(m.load_errors.is_empty(), "讀得進來：%s" % [m.load_errors])
	var errors := m.validate()
	check(errors.is_empty(), "資料檢查全過：%s" % [errors])
	check(m.area == "city" and m.rooms.size() == 19, "19 間（%d）" % m.rooms.size())
	for id in CITY_IDS:
		check(m.by_id.has(id), "有 %s" % id)
	for id in ["G16", "G17", "W11", "M02", "M13"]:
		check(not m.by_id.has(id), "%s 這次不開" % id)
	# 不卡死：開機關、拿事件旗標之後，從營地走得到每一間，每一間也都走得回營地
	var full: Array = CITY_START_ABILITIES + ["puppetThrust"]
	var c := m.closure("G01", full)
	check((c.rooms as Dictionary).size() == 19, "從營地走得到每一間（%d）" % (c.rooms as Dictionary).size())
	for id in CITY_IDS:
		check(m.reachable(id, full, c.flags).has("G01"), "%s 走得回營地" % id)
	for f in ["S1", "S2", "hatch", "g04_crack", "g14_crack", "boss_door", "boss_down", "ross_warned"]:
		check((c.flags as Dictionary).has(f), "拿得到旗標 %s" % f)
	# 還沒有影偶突進（第三夜頭目前）：只差倉庫和鏡市兩間；從走得到的每一間也都回得去
	var c2 := m.closure("G01", CITY_START_ABILITIES)
	var missing: Array = []
	for id in CITY_IDS:
		if not (c2.rooms as Dictionary).has(id):
			missing.append(id)
	missing.sort()
	check(missing == ["G15", "M01", "M12"], "沒有影偶突進時走不到的：%s" % [missing])
	for id in c2.rooms:
		check(m.reachable(String(id), CITY_START_ABILITIES, c2.flags).has("G01"), "沒有影偶突進時 %s 也回得去" % id)
	# 沒有霧行上不了城牆
	check(not m.closure("G01", ["sandWalk", "puppetThrust"]).rooms.has("G05"), "沒有霧行上不了城牆頂")
	# 單向：跳下落沙井回不去（要墨線）；活門往下掉回不去
	check(String(m.exit_between("G05", "G06").kind) == "one_way" and String(m.exit_between("G06", "G05").requires) == "inkLine", "落沙井單向，回去要墨線")
	check(String(m.exit_between("G03", "G08").kind) == "one_way_down" and m.exit_between("G08", "G03").is_empty(), "活門往下掉回不去")
	check(String(m.exit_between("G14", "M01").transition) == "fade", "進鏡市淡出淡入")
	# 字型不缺字
	var font := DialogueBox.ui_font()
	var miss := {}
	for text in [m.title] + m.rooms.map(func(r): return String(r.name)):
		for ch in String(text):
			if ch.unicode_at(0) >= 0x20 and font != null and not font.has_char(ch.unicode_at(0)):
				miss[ch] = true
	check(font != null and miss.is_empty(), "房間名字型缺字：%s" % "".join(miss.keys()))


func _test_city_map_checker() -> void:
	var m := RoomMap.load_file("res://data/rooms/city.json")
	# 1. 出口沒有對面回來的出口：一定要標單向（kind 以 one_way 開頭），不然玩家會被關在裡面
	var lonely: Array = []
	for r in m.rooms:
		for e in r.exits:
			var back := m.exit_between(String(e.to), String(r.id))
			if back.is_empty() and not String(e.get("kind", "")).begins_with("one_way"):
				lonely.append("%s→%s" % [r.id, e.to])
	check(lonely.is_empty(), "沒有回頭路又沒標單向的出口：%s" % [lonely])
	# 2. 每間房到最近的燈臺不超過 MAX 間（照出口連線算，不管能力條件）
	var max_gap := 2
	var lamp_rooms: Array = []
	for r in m.rooms:
		if not (r.get("lamps", []) as Array).is_empty():
			lamp_rooms.append(String(r.id))
	check(not lamp_rooms.is_empty(), "城裡有燈臺")
	var far: Array = []
	for r in m.rooms:
		var dist := {String(r.id): 0}
		var todo: Array = [String(r.id)]
		var found := lamp_rooms.has(String(r.id))
		while not todo.is_empty() and not found:
			var id: String = todo.pop_front()
			for e in m.by_id[id].exits:
				var to := String(e.to)
				if not dist.has(to) and m.by_id.has(to):
					dist[to] = int(dist[id]) + 1
					if lamp_rooms.has(to):
						found = true
						break
					todo.append(to)
		var d := 0
		for id in dist:
			if lamp_rooms.has(String(id)):
				d = int(dist[id])
		if not found or d > max_gap:
			far.append(String(r.id))
	far.sort()
	# 已知太遠的房間（地圖手法模組 2 加水道燈臺後這串要清空，同時把這個檢查改成必須為空）
	check(far == ["G08", "G10", "G18"], "離燈臺超過 %d 間的房間：%s" % [max_gap, far])


func _test_city_slice_routes() -> void:
	var m := RoomMap.load_file("res://data/rooms/city.json")
	check(m.routes.has("main") and m.routes.has("low"), "有 main、low 兩條路線")
	for key in m.routes:
		var rd: Dictionary = m.routes[key]
		var x := float((rd.start.pos as Vector2).x)
		var y := float((rd.start.pos as Vector2).y)
		var visited := {String(rd.start.room): true}
		for step in rd.steps:
			var act := String(step.get("act", "walk"))
			var tx := float(step.get("x", x))
			var ty := float(step.get("y", y))
			var fx := float(step.get("from_x", x))
			if act == "jump":
				check(y - ty <= 110.0 and absf(tx - fx) <= 200.0, "%s 單跳 %s：高 %d 寬 %d" % [key, step.get("note", ""), y - ty, absf(tx - fx)])
			elif act == "jump_dash":
				check(y - ty <= 110.0 and absf(tx - fx) <= 400.0, "%s 跳起閃避 %s：高 %d 寬 %d" % [key, step.get("note", ""), y - ty, absf(tx - fx)])
			elif act == "drop" or act == "fall":
				check(ty > y, "%s 往下 %s" % [key, step.get("note", "")])
			elif act in ["interact", "dash"]:
				var found := false
				for mm in m.all_mechs():
					found = found or String(mm.id) == String(step.get("mech", ""))
				check(found, "%s 的 %s 指到存在的機關 %s" % [key, act, step.get("mech", "")])
			if act in ["walk", "fall", "jump", "jump_dash", "drop", "interact", "dash", "hazard"]:
				check(not m.point_in_solid(Vector2(tx, ty - 10.0)), "%s 路點不在牆裡：%s" % [key, step])
				var rid := m.room_at(Vector2(tx, ty - 32.0))
				check(rid != "", "%s 路點在房間裡：%s" % [key, step])
				visited[rid] = true
				x = tx
				y = ty
		if key == "main":
			check(visited.size() == 19, "main 走過 19 間（%d）" % visited.size())
			check(String(rd.steps[rd.steps.size() - 1].get("act", "")) == "map", "main 最後打開地圖")
		var checks: Dictionary = rd.checks
		check(checks.has("hazard_resets"), "%s 有寫要碰幾次危險區" % key)
	# 往下的洞（上下出口）至少 240 寬：掉得下去、從下面爬得上來
	for r in m.rooms:
		for e in r.exits:
			if String(e.side) in ["top", "bottom"]:
				check((e.span as Vector2).y - (e.span as Vector2).x >= 240.0, "%s → %s 的洞寬 %d" % [r.id, e.to, (e.span as Vector2).y - (e.span as Vector2).x])
	# 燈臺、起點離危險區 80 px 以上（validate 也檢查；這裡再算一次）
	for lamp in m.all_lamps():
		check(not m.near_hazard(lamp.pos, RoomMap.HAZARD_CLEAR), "燈臺 %s 附近沒有危險區" % lamp.id)
	for key in m.routes:
		check(not m.near_hazard(m.routes[key].start.pos, RoomMap.HAZARD_CLEAR), "%s 起點附近沒有危險區" % key)
	# 豎井爬得上去：每間豎井（城牆、西水道、豎坑、地窖）相鄰兩階高差 ≤ 110
	for id in ["G04", "G09", "G11", "M12"]:
		var ys: Array = []
		for l in m.get_room(id).ledges:
			if not ys.has((l as Rect2).position.y):
				ys.append((l as Rect2).position.y)
		ys.sort()
		for i in range(1, ys.size()):
			check(float(ys[i]) - float(ys[i - 1]) <= 110.0, "%s 平台高差 %d" % [id, float(ys[i]) - float(ys[i - 1])])


func _test_city_hazards_mechs() -> void:
	check(RoomMap.HAZARD_DAMAGE == 18, "碰到危險區扣 18")
	check(not RoomMap.hazard_active("deep_sand", ["sandWalk"]) and RoomMap.hazard_active("deep_sand", []), "深流沙：有沙行不算")
	check(not RoomMap.hazard_active("water", ["starDive"]) and RoomMap.hazard_active("water", ["sandWalk"]), "積水：有星潛不算")
	check(RoomMap.hazard_active("spikes", Journey.ABILITIES.keys()) and RoomMap.hazard_active("pit", Journey.ABILITIES.keys()), "荊棘、坑什麼能力都算")
	check(RoomMap.requirement_met("puppetThrust+flag:x", ["puppetThrust"], {"x": true}) and not RoomMap.requirement_met("puppetThrust+flag:x", ["puppetThrust"]), "條件 a+b 要全部滿足")
	var m := RoomMap.load_file("res://data/rooms/city.json")
	var by := {}
	for mm in m.all_mechs():
		by[String(mm.id)] = mm
	check(String(by.S1.from) == "G09" and String(by.S1.side) == "below", "S1 從西水道下面開")
	check(String(by.S2.from) == "M12" and String(by.S2.side) == "right", "S2 從鏡市地窖那一側開")
	check(String(by.g04_crack.requires) == "puppetThrust" and String(by.g14_crack.requires) == "puppetThrust", "裂牆要影偶突進")
	check(String(by.hatch.requires) == "flag:ross_warned", "活門要先聽過羅斯提醒")
	check(String(by.boss_door.requires) == "flag:boss_down", "頭目門打倒頭目才開")
	# 機關沒打開前擋路（是實心的）：出口條件寫著那個機關的旗標
	check(String(m.exit_between("G04", "G15").requires) == "flag:g04_crack" and String(m.exit_between("G19", "M12").requires) == "flag:S2", "出口要機關打開")
	# 壞資料抓得到：危險區超出房間、機關種類不認得、旗標沒有來源、燈臺貼著危險區
	var bad := RoomMap.from_dict({"format": 1, "area": "bad", "rooms": [
		{"id": "a", "cell": [0, 0], "size": [1, 1], "solids": [[0, 600, 1080, 120]],
			"hazards": [{"kind": "spikes", "rect": [1000, 570, 200, 30]}, {"kind": "lava", "rect": [100, 570, 50, 30]}],
			"lamps": [{"id": "l", "x": 90, "y": 600}],
			"mechanisms": [{"id": "x", "kind": "door_of_doom", "rect": [500, 400, 40, 230]}],
			"exits": [{"side": "right", "to": "b", "span": [360, 600], "requires": "flag:nobody"}]},
		{"id": "b", "cell": [1, 0], "size": [1, 1], "solids": [[1080, 600, 1080, 120]],
			"exits": [{"side": "left", "to": "a", "span": [360, 600]}]}]})
	var errs := bad.validate()
	var text := "\n".join(errs)
	check(text.contains("危險區") and text.contains("超出房間"), "危險區超出房間抓得到：%s" % [errs])
	check(text.contains("種類不認得：lava") and text.contains("door_of_doom"), "不認得的種類抓得到")
	check(text.contains("沒有機關或事件給"), "旗標沒有來源抓得到")
	check(text.contains("燈臺 l 離危險區"), "燈臺貼著危險區抓得到")
	check(text.contains("壓到地形"), "機關壓到地形抓得到")
	# 鐵柵、活門：站在對的那一側、夠近
	var reach := RoomView.INTERACT_RANGE
	var grate := Rect2(2300, 600, 240, 20)
	check(RoomView.side_ok("below", Vector2(2500, 668), grate) and not RoomView.side_ok("below", Vector2(2500, 568), grate), "S1 要在下面")
	check(RoomView.dist_to_rect(Vector2(2500, 668), grate) <= reach and RoomView.dist_to_rect(Vector2(2500, 900), grate) > reach, "要站得夠近")
	# 圖的擺法：深流沙的沙帶蓋過危險區、積水的水寬等於危險區、燈光在燈頭（地面上方）
	var qm := NightLevel.read_mech_meta()
	var sand := Rect2(3400, 590, 500, 10)
	var sl := RoomLevel.sand_layout(qm.quicksand_wide, sand)
	var band: Array = qm.quicksand_wide.band_x
	check(sl.pos.x + float(band[0]) * float(sl.k) <= sand.position.x and sl.pos.x + float(band[1]) * float(sl.k) >= sand.end.x, "沙帶蓋過整段深流沙")
	check(float(sl.k) <= 1.0, "沙圖不放大")
	var water := Rect2(15220, 1210, 300, 50)
	var wl := RoomLevel.water_layout(qm.ink_pool, water)
	var wx: Array = qm.ink_pool.water_x
	check(absf(wl.pos.x + float(wx[0]) * float(wl.k) - water.position.x) < 1.0 and absf(wl.pos.x + float(wx[1]) * float(wl.k) - water.end.x) < 1.0, "水寬對齊坑寬")
	var lamp_meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/environment/sandgate/sandgate.json")).lamp_lit
	var gp := RoomLevel.lamp_glow_point(lamp_meta, Vector2(1300, 600))
	check(gp.y < 600.0 - 60.0 and absf(gp.x - 1300.0) < 80.0, "燈光在燈頭（%s）" % gp)
	check(RoomLevel.LAMP_ENERGY <= 0.6, "燈臺的燈不過亮")


func _test_sfx() -> void:
	var ids := Sfx.ids()
	check(ids.size() == 25, "應有 25 組音效，得到 %d" % ids.size())
	for needed in ["jump", "swing", "hit", "lamp", "telegraph", "slam", "bossDown", "menu", "sand", "splash"]:
		check(ids.has(needed), "缺少音效 %s" % needed)
	for id in ids:
		var stream := Sfx.synthesize(String(id))
		check(stream != null, "%s 應合成成功" % id)
		if stream != null:
			check(stream.mix_rate == Sfx.SAMPLE_RATE and stream.format == AudioStreamWAV.FORMAT_16_BITS and not stream.stereo,
				"%s 格式應為 44.1 kHz／16 位元／單聲道" % id)
			check(stream.data.size() > 512, "%s 音訊不可為空" % id)
			var non_zero := false
			for i in range(0, stream.data.size(), 64):
				if stream.data[i] != 0 or stream.data[i + 1] != 0:
					non_zero = true
					break
			check(non_zero, "%s 不可只有靜音" % id)
	check(Sfx.synthesize("missing") == null, "未知音效應回傳 null")
	var a := Sfx.synthesize("finisher")
	var b := Sfx.synthesize("finisher")
	check(a != null and b != null and a.data == b.data, "同一組參數每次合成結果應一致")
	GameSettings.apply_audio()
	for bus in GameSettings.BUSES:
		check(AudioServer.get_bus_index(bus) >= 0, "應有 %s 音訊匯流排" % bus)


func _test_touch_controls() -> void:
	check(ResourceLoader.exists(TouchControls.SLOT_PATH), "觸控鍵背景圖存在")
	for k in TouchControls.SKILL_ICONS:
		check(ResourceLoader.exists(String(TouchControls.SKILL_ICONS[k])), "觸控技能圖 %s 存在" % k)
	for group in ["game", "dialogue", "ending"]:
		var rects := TouchControls.rects_for(group)
		var visuals := TouchControls.visual_rects_for(group)
		check(not rects.is_empty(), "%s 觸控群不可為空" % group)
		for i in rects.size():
			var r: Rect2 = rects[i]
			check(r.size.x >= 76.0 and r.size.y >= 76.0, "%s 第 %d 鍵命中區至少 76 px" % [group, i])
			check(Rect2(Vector2.ZERO, TouchControls.VIEWPORT).encloses(r), "%s 第 %d 鍵在畫面內" % [group, i])
			check(r.encloses(visuals[i]), "%s 第 %d 鍵命中區包住圖案" % [group, i])
			check(r.position.x <= visuals[i].position.x and r.end.x >= visuals[i].end.x, "%s 第 %d 鍵左右置中" % [group, i])
			for j in range(i + 1, rects.size()):
				check(not r.intersects(rects[j]), "%s 第 %d、%d 鍵重疊" % [group, i, j])
		for def in TouchControls.buttons_for(group):
			if String(def.action) != "":
				check(InputMap.has_action(String(def.action)), "%s 的動作 %s 存在" % [group, def.action])
	var blocked := {
		"vitals": Rect2(0, 0, 490, 130),
		"gear": MenuFlow.GEAR_HIT,
		"skills": Hud.skill_bar_rect(),
		"boss": Rect2(Hud.boss_bar_rect().position.x - 10.0, 630.0, Hud.boss_bar_rect().size.x + 20.0, 70.0),
	}
	for r in TouchControls.rects_for("game"):
		for key in blocked:
			check(not (r as Rect2).intersects(blocked[key]), "遊玩觸控鍵 %s 和 HUD %s 重疊" % [r, key])
	var lay_dialogue: Dictionary = DialogueBox.layout(4, 4, 30.0, false)
	var panel_end: float = (lay_dialogue.frame as Rect2).end.x
	for r in TouchControls.rects_for("dialogue"):
		check((r as Rect2).position.x > panel_end + 24.0, "對話觸控鍵應在面板右側，留 24 px 以上")
	var move_rect: Rect2 = TouchControls.rects_for("game")[0]
	check(move_rect.end.y + 40.0 <= Hud.skill_bar_rect().position.y, "移動鍵和技能欄至少留 40 px")
	var font := DialogueBox.ui_font()
	check(font != null, "有字型")
	if font != null:
		for text in TouchControls.LABELS + ["點「確認」繼續 ▶", "互動　繼續 ▶"]:
			for ch in text:
				check(font.has_char(ch.unicode_at(0)), "觸控字型缺少「%s」" % ch)
		for text in TouchControls.LABELS:
			var size := TouchControls.label_font_size(text)
			var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			check(width <= TouchControls.LABEL_FIT_WIDTH, "觸控標籤「%s」不可超出石板內框" % text)
		for hint_def in Night.TUTORIAL_HINTS:
			if hint_def.has("text"):
				var touch_text := TouchControls.touch_hint_text(String(hint_def.text))
				for key_word in ["Space", "Shift", "按住 V", "按 E", "按 A"]:
					check(not touch_text.contains(key_word), "觸控提示不應留下鍵盤字「%s」：%s" % [key_word, touch_text])
				if font != null:
					for ch in touch_text:
						if not font.has_char(ch.unicode_at(0)):
							check(false, "觸控提示字型缺少「%s」：%s" % [ch, touch_text])
	check(TouchControls.touch_hint_text("Space 跳躍　・　按久一點跳得更高").begins_with("跳躍"), "Space 提示改成觸控用語")
	var src := FileAccess.get_file_as_string("res://scripts/ui/touch_controls.gd")
	for fn in ["draw_rect(", "draw_circle(", "draw_polygon(", "draw_line("]:
		check(not src.contains(fn), "觸控介面不畫程式幾何 %s" % fn)
	# 安全區：四邊都有內縮時，整組按鍵移進安全區，組內不重疊
	var insets := TouchControls.safe_insets(Rect2i(120, 200, 1760, 520), Rect2i(0, 0, 2000, 1000), Vector2(1280, 720))
	check(float(insets.left) > 0.0 and float(insets.right) > 0.0 and float(insets.top) > 0.0 and float(insets.bottom) > 0.0, "四邊內縮都算得出來")
	var area := TouchControls.safe_rect(insets)
	for group in ["game", "dialogue", "ending"]:
		var safe_rects := TouchControls.rects_for(group, insets)
		for i in safe_rects.size():
			var r: Rect2 = safe_rects[i]
			check(area.encloses(r), "%s 第 %d 鍵照安全區內縮後仍在安全區內" % [group, i])
			for j in range(i + 1, safe_rects.size()):
				check(not r.intersects(safe_rects[j]), "%s 安全區內第 %d、%d 鍵不重疊" % [group, i, j])
	# 一般手機瀏海（2400×1080 螢幕上下各 60 px）：安全區算成 1280×720 座標的上下 40 px
	var notch := TouchControls.safe_insets(Rect2i(0, 60, 2400, 960), Rect2i(0, 0, 2400, 1080), Vector2(1280, 720))
	near(float(notch.top), 40.0, "上安全區換算成 40 遊戲 px")
	near(float(notch.bottom), 40.0, "下安全區換算成 40 遊戲 px")
	near(float(notch.left), 0.0, "左右沒有內縮")


func _test_touch_confirm_once() -> void:
	var talk := {"start": "a", "nodes": {
		"a": {"speaker": "白貓", "text": "第一句", "next": "b"},
		"b": {"speaker": "白貓", "text": "第二句", "next": "c"},
		"c": {"speaker": "白貓", "text": "第三句"},
	}}
	var box := DialogueBox.new()
	box.open(Dialogue.new("touch", talk), 0.0)
	var controls := TouchControls.new()
	controls._build_group("dialogue", TouchControls.DIALOGUE_BUTTONS)
	controls.confirm_requested.connect(box.press_confirm)
	var confirm_def: Dictionary = TouchControls.DIALOGUE_BUTTONS[2]
	check(String(confirm_def.get("action", "")) == "", "對話確認鍵不綁 ui_accept（免得同時觸發）")
	var confirm_button := controls.find_child("dialogue_confirm", true, false) as TouchScreenButton
	check(confirm_button != null, "找得到對話確認鍵")
	if confirm_button != null:
		check(String(confirm_button.action) == "", "確認按鈕的 action 是空的")
		box.step(300.0)
		check(box.dialogue.node_id == "a", "沒有觸控時停在第一句")
		confirm_button.pressed.emit()
		box.step(300.0)
		check(box.dialogue.node_id == "b", "一次觸控推進到下一句")
		box.step(360.0)
		check(box.dialogue.node_id == "b", "同一次觸控不會再推進第二句")
		confirm_button.pressed.emit()
		box.step(600.0)
		check(box.dialogue.node_id == "c", "再點一次才到第三句")
		box.step(660.0)
		check(box.dialogue.node_id == "c", "放開後不會自己前進")
	controls.free()
	box.free()


func _test_volume_preview() -> void:
	check(MenuScreen.AUDIO_TAB_SHOWN and MenuScreen.visible_tabs().size() == 4, "音效分頁已開放，共四個分頁")
	var audio_tab: Dictionary = MenuScreen.TABS[0]
	check(audio_tab.id == "audio" and "master" in audio_tab.rows and "sfx" in audio_tab.rows, "聲音分頁有主音量與音效滑桿")
	check(MenuScreen.preview_sound_for("sfx") == "lamp", "改音效滑桿時試聽燈臺音")
	check(MenuScreen.preview_sound_for("master") == "", "主音量滑桿不另外播音效")
	var m := MenuScreen.new()
	m._sfx_preview_ms = 1000.0
	check(m.preview_at("sfx", 1100.0) == "", "160 ms 內不重複播音效")
	check(m.preview_at("sfx", 1159.0) == "", "159 ms 還不播")
	check(m.preview_at("sfx", 1160.0) == "lamp", "滿 160 ms 再播一次")
	check(m.preview_at("sfx", 1200.0) == "", "播完後 160 ms 內不重播")
	check(m.preview_at("master", 1400.0) == "", "主音量不試聽")
	var played: Array = []
	m.sound_requested.connect(func(id: String): played.append(id))
	m._sfx_preview_ms = -100000.0
	var old_sfx := int(GameSettings.value("sfx"))
	m.set_slider("sfx", 50)
	check(played == ["lamp"], "拖動音效滑桿會發出一次試聽")
	GameSettings.set_value("sfx", old_sfx)
	GameSettings.apply_audio()
	m.free()


func _test_webp_policy() -> void:
	# Kai 12/19（PR #51）：原稿搬到 repo 的 art/source/godot-assets（不打包進遊戲），遊戲只用 .webp
	var source := ProjectSettings.globalize_path("res://").path_join("../art/source/godot-assets")
	for rel in ["characters/cat/cat-parts.png", "ui/slot.png", "environment/far.png"]:
		check(FileAccess.file_exists(source.path_join(rel)), "原稿還在 art/source（%s）" % rel)
		check(not FileAccess.file_exists("res://assets/" + rel), "遊戲資料夾沒有原稿 PNG（%s）" % rel)
		check(FileAccess.file_exists("res://assets/" + rel.get_basename() + ".webp"), "遊戲用的 WebP 在（%s）" % rel)
	var tool := FileAccess.get_file_as_string("res://tools/convert_assets_webp.py")
	check(tool != "", "讀得到 WebP 工具")
	check(not tool.contains("unlink()") and not tool.contains("shutil.move"), "WebP 工具不刪、不搬原稿")
	check(tool.contains("godot-assets"), "WebP 工具從 art/source/godot-assets 讀原稿")
	var touch := FileAccess.get_file_as_string("res://scripts/ui/touch_controls.gd")
	check(not touch.contains(".png\""), "觸控按鈕用 .webp")
	var project := FileAccess.get_file_as_string("res://project.godot")
	check(project.contains("[importer_defaults]") and project.contains("\"mipmaps/generate\": true") and not project.contains("\"compress/mode\": 1"), "project.godot 匯入預設開 mipmaps、不預設有損（有損等 Kai 決定）")
	check(bool(ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch", true)) and not project.contains("emulate_mouse_from_touch=false"), "觸控模擬滑鼠已開啟（預設值 true，編輯器不會寫進檔案）")


func _test_hit_feel_spec() -> void:
	GameSettings.reset()
	var events := ["light", "finisher", "starfire", "hurt", "hurt_heavy", "kill", "boss_hit", "boss_shell", "boss_phase", "block"]
	for e in events:
		check(not HitFeel.spec(e).is_empty(), "有 %s 這個事件" % e)
	# 1. 頓幀（60 FPS ±1 格）
	var hs := HitStop.new()
	hs.request(HitFeel.global_stop("light"))
	check(hs.frozen_left_ms >= 45.0 and hs.frozen_left_ms <= 55.0, "普通攻擊停 45–55 ms（%s）" % hs.frozen_left_ms)
	hs.reset()
	hs.request(HitFeel.global_stop("finisher"))
	check(hs.frozen_left_ms >= 80.0 and hs.frozen_left_ms <= 90.0, "終結技停 80–90 ms（%s）" % hs.frozen_left_ms)
	hs.reset()
	hs.request(HitFeel.global_stop("hurt_heavy"))
	check(hs.frozen_left_ms >= 105.0 and hs.frozen_left_ms <= 115.0, "主角重傷停 105–115 ms")
	near(float(Tuning.FEEL.fatal_hit_stop_ms), 140.0, "致命一擊停 140 ms", 5.0)
	near(HitFeel.global_stop("hurt"), float(Tuning.FEEL.hurt_hit_stop_ms), "一般受傷和 Tuning 一樣")
	near(HitFeel.global_stop("hurt_heavy"), float(Tuning.FEEL.heavy_hurt_hit_stop_ms), "重傷和 Tuning 一樣")
	near(HitFeel.global_stop("light"), float(Tuning.FEEL.hit_stop_ms), "普通攻擊和 Tuning 一樣")
	near(HitFeel.global_stop("finisher"), float(Tuning.FEEL.finisher_hit_stop_ms), "終結技和 Tuning 一樣")
	var block := HitFeel.global_stop("block")
	check(block >= 40.0 and block <= 50.0, "格擋：主角只停 40–50 ms")
	var enemy_total := block + HitFeel.local_freeze("block")
	check(enemy_total >= 105.0 and enemy_total <= 115.0, "格擋：敵人總共停 105–115 ms（%s）" % enemy_total)
	near(HitFeel.global_stop("starfire"), 0.0, "星火遠程不卡主角")
	near(HitFeel.local_freeze("starfire"), 55.0, "星火打中的敵人停 55 ms")
	near(HitFeel.local_freeze("light"), 15.0, "普通攻擊被打的多停 15 ms")
	near(HitFeel.local_freeze("hurt"), 0.0, "主角被打時敵人不多停")
	for e in events:
		check(HitFeel.global_stop(e) <= float(Tuning.FEEL.fatal_hit_stop_ms), "%s 頓幀不超過致命一擊" % e)
	# 2. 頓幀中按攻擊不丟
	var hs2 := HitStop.new()
	var combo := Combo.new()
	combo.press(hs2.clock_ms)
	while hs2.clock_ms < 250.0:
		hs2.advance(1000.0 / 60.0)
		combo.advance(hs2.clock_ms)
	check(combo.phase == "recovery" and combo.step == 1, "第 1 段收招中")
	hs2.request(HitFeel.global_stop("light"))
	var clock_before := hs2.clock_ms
	check(hs2.advance(1000.0 / 60.0) and hs2.is_frozen() and hs2.clock_ms == clock_before, "停頓中時鐘不走")
	combo.press(hs2.clock_ms)
	check(combo.queued, "停頓中按攻擊先記住")
	var swung := false
	var guard := 0
	while not swung and guard < 60:
		guard += 1
		if not hs2.advance(1000.0 / 60.0):
			for ev in combo.advance(hs2.clock_ms):
				if ev.type == "swing" and int(ev.step) == 2:
					swung = true
	check(swung, "解凍後接上第 2 段")
	# 3. 鏡頭震動
	var feel := HitFeel.new()
	feel.hit("light", 1000.0)
	var o := feel.offset(1016.0).length()
	check(o >= 0.5 and o <= 2.5, "普通攻擊命中後震 0.5–2.5 px（%.2f）" % o)
	check(feel.offset(1000.0 + 90.0 + 17.0) == Vector2.ZERO, "90 ms＋1 格後回到原位")
	var feel3 := HitFeel.new()
	var biggest := 0.0
	for i in 3:
		feel3.hit("finisher", 2000.0)
	for f in 12:
		biggest = maxf(biggest, feel3.offset(2000.0 + f * 16.0).length())
	check(biggest <= 4.5 * 1.05 and biggest <= HitFeel.SHAKE_CAP_PX, "同時打中 3 隻不疊加（最大 %.2f）" % biggest)
	var weak := HitFeel.new()
	weak.hit("finisher", 0.0)
	weak.hit("light", 10.0)
	near(weak.shake_px, 4.5, "小的不蓋掉大的")
	var cap := HitFeel.new()
	cap.request_shake(0.0, 30.0, 300.0)
	var cap_max := 0.0
	for f in 20:
		cap_max = maxf(cap_max, cap.offset(f * 16.0).length())
	check(cap_max <= HitFeel.SHAKE_CAP_PX * 1.01, "震動上限 8 px（%.2f）" % cap_max)
	near(HitFeel.shake_k("ease_out_quad", 0.5), 0.25, "ease_out_quad 曲線")
	check(HitFeel.shake_k("exp_decay", 0.5) < HitFeel.shake_k("linear", 0.5), "exp_decay 掉得比線性快")
	GameSettings.set_value("shake", 0)
	var off := HitFeel.new()
	var rumbles_before := int(off.trace.rumbles)
	for e in events:
		off.hit(e, 3000.0)
		check(off.offset(3016.0) == Vector2.ZERO, "畫面震動關：%s 不震" % e)
	check(int(off.trace.rumbles) == rumbles_before, "畫面震動關：手把也不震")
	GameSettings.reset()
	# 4. 閃白
	for e in events:
		var fl: Array = HitFeel.flash_of(e)
		check(float(fl[2]) <= HitFeel.FLASH_CAP, "%s 閃白 ≤ 0.40" % e)
		var c: Color = fl[0]
		check(not (c.r > 0.9 and c.g < 0.3 and c.b < 0.3), "%s 不用純紅閃光" % e)
		check(float(fl[1]) > 0.0 and float(fl[1]) <= 160.0, "%s 閃白長度合理" % e)
	near(HitFlash.amount(0.0, 80.0, 0.32, 80.0), 0.32, "閃白可以用事件自己的峰值和長度")
	check(HitFlash.amount(0.0, 200.0, 0.9, 200.0) <= HitFeel.FLASH_CAP, "閃白峰值夾在 0.40")
	GameSettings.set_value("flash", 0)
	near(HitFlash.amount(0.0, 80.0, 0.32, 80.0), 0.0, "受擊閃爍關：不閃")
	GameSettings.reset()
	# 5. 擊退與微浮空
	for pair in [["light", 24.0, 2.0], ["finisher", 52.0, 3.0], ["kill", 36.0, 2.0], ["starfire", 28.0, 2.0], ["block", 44.0, 2.0]]:
		var kn: Array = HitFeel.knock_of(String(pair[0]))
		var mo := HitFeel.knock_motion(float(kn[0]), float(kn[1]))
		var v := mo.x
		var moved := 0.0
		for f in 60:
			var st: Array = HitFeel.knock_step(v, mo.y, 1.0 / 60.0)
			moved += float(st[0])
			v = float(st[1])
		near(moved, float(pair[1]), "%s 擊退 %s px" % [pair[0], pair[1]], float(pair[2]))
		near(v, 0.0, "%s 擊退停住" % pair[0])
	near(float(HitFeel.knock_of("light")[2]), 0.0, "普通攻擊不浮空")
	near(float(HitFeel.knock_of("finisher")[2]), -150.0, "終結技往上初速 −150")
	var back: Array = HitFeel.knock_step(-300.0, 2000.0, 1.0 / 60.0)
	check(float(back[0]) < 0.0 and float(back[1]) < 0.0 and float(back[1]) > -300.0, "往左擊退也照樣減速")
	# 6. 音效各一次、手把參數夾住
	var sf := HitFeel.new()
	sf.hit("finisher", 1000.0)
	check(sf.due_cues(1000.0) == ["hit_heavy"], "命中那一格播重斬")
	check(sf.due_cues(1000.0).is_empty(), "同一個音效不重複")
	check(sf.due_cues(1025.0) == ["hit_heavy_tail"], "+25 ms 播尾音")
	sf.hit("light", 2000.0)
	check(sf.due_cues(2000.0) == ["hit_light"], "普通攻擊命中只播斬中音（揮空音在出手時播，不在命中時補）")
	check(HitFeel.pre_cues("light") == [["swing", -70.0]], "揮空音在命中前 70 ms")
	for e in events:
		var r: Array = HitFeel.rumble_args(e)
		check(float(r[0]) >= 0.0 and float(r[0]) <= 1.0 and float(r[1]) >= 0.0 and float(r[1]) <= 1.0, "%s 手把強度在 0–1" % e)
		check(float(r[2]) > 0.0 and float(r[2]) <= 0.4, "%s 手把震動 ≤ 0.4 秒" % e)
	var rf := HitFeel.new()
	rf.hit("block", 0.0)
	check(int(rf.trace.rumbles) == 1 and rf.trace.last_rumble.size() == 3, "格擋震手把一次")
	rf.stop_rumble()
	check(int(rf.trace.rumble_stops) == 1, "停手把")
	# 7. 火花
	for e in events:
		var sp: Array = HitFeel.spark_burst(e, 1.0, 3)
		check(sp.size() == int(HitFeel.spec(e).sparks[0]), "%s 火花顆數" % e)
		for one in sp:
			check(float(one.ms) <= HitFeel.SPARK_LIFE_MAX_MS, "%s 火花 320 ms 內淡完" % e)
	var right: Array = HitFeel.spark_burst("light", 1.0, 5)
	var left: Array = HitFeel.spark_burst("light", -1.0, 5)
	check(right.all(func(x): return x.dir.x > 0.0) and left.all(func(x): return x.dir.x < 0.0), "普通攻擊火花往揮擊方向散")


func _test_hit_feel_wiring() -> void:
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var doll_src := FileAccess.get_file_as_string("res://scripts/enemies/straw_doll.gd")
	check(main_src.contains("var feel := HitFeel.new()"), "main 有一個 HitFeel")
	check(main_src.contains("camera.offset = feel.offset(now)"), "鏡頭震動走 HitFeel")
	for e in ["\"light\"", "\"finisher\"", "\"starfire\"", "\"hurt_heavy\"", "\"kill\"", "\"boss_hit\"", "\"boss_shell\"", "\"boss_phase\"", "\"block\""]:
		check(main_src.contains(e), "main 用到 %s" % e)
	check(main_src.count("feel.stop_rumble()") >= 3, "暫停、地圖、倒下都停手把")
	check(not main_src.contains("Engine.time_scale"), "不用 Engine.time_scale 做頓幀")
	check(main_src.contains("feel.due_cues(now)"), "每格取出到時間的音效")
	check(doll_src.contains("freeze_until") and doll_src.contains("hop_vy") and doll_src.contains("HitFeel.knock_step("), "影偶會單獨多停、微浮空、照時間擊退")
	check(doll_src.contains("HitFlash.amount(now, hit_flash_until, flash_peak, flash_ms)"), "影偶閃白用事件的峰值和長度")


func _test_city_night_cast() -> void:
	var m := CityNight.load_map()
	var c := CityNight.cast_for(m, 2)
	check(not c.is_empty(), "城市資料有第三夜（casts 2）")
	check(CityNight.cast_for(m, 0).is_empty() and not CityNight.has_cast(6), "其他夜晚沒有城市資料（照舊一條直線）")
	Night.load_night(2)
	check(CityNight.apply(2) and CityNight.active, "第三夜進得了城")
	var by_room := {}
	for r in m.rooms:
		by_room[String(r.id)] = r
	check(Night.ENEMY_SPAWNS.size() == 6, "6 隻影偶（%d）" % Night.ENEMY_SPAWNS.size())
	for e in Night.ENEMY_SPAWNS:
		check([0.0, 600.0, 1200.0].has(float(e.y)), "影偶 %s 站在一層地上（y %s）" % [e.room, e.y])
		check(by_room.has(String(e.room)), "影偶的房間 %s 存在" % e.room)
		if by_room.has(String(e.room)):
			var rect: Rect2 = by_room[String(e.room)].rect
			check(rect.has_point(Vector2(float(e.x), float(e.y) - 10.0)), "影偶在自己的房間裡（%s x %s）" % [e.room, e.x])
			check(float(e.home_left) < float(e.x) and float(e.x) < float(e.home_right), "影偶 %s 站在巡邏範圍裡" % e.room)
	check(Night.MOTH_SPAWNS.size() == 3, "3 隻飛蛾")
	var g13: Rect2 = by_room["G13"].rect
	check(g13.has_point(Vector2(Night.ARENA_LEFT + 1.0, 590.0)) and Night.ARENA_RIGHT <= g13.end.x, "頭目區在 G13 裡")
	check(Night.ARENA_LEFT < Night.ARENA_GATE_X and Night.ARENA_GATE_X < Night.BOSS_X and Night.BOSS_X < Night.STONE_GATE_X \
		and Night.STONE_GATE_X < Night.ARENA_RIGHT, "頭目區左牆 < 鎖門 < 頭目 < 出口 < 右牆")
	var ids := {}
	for stand in Night.LAMP_STANDS:
		ids[String(stand.id)] = String(stand.name)
	for id in ["camp_fire", "gate-lamp-3", "stage-lamp"]:
		check(ids.has(id) and String(ids.get(id, "")) != "", "燈 %s 在城裡、有名字" % id)
	check(not Night.GROUND_SEGMENTS.is_empty(), "街上的地面段給對話站位用")
	check(Night.LEDGES.is_empty() and Night.THORN_ROWS.is_empty() and Night.BLOCKS.is_empty(), "直線的地形清掉（地形由房間蓋）")
	var story := CityNight.remap_story(Dialogue.story_for(2), c)
	check(is_equal_approx(float(story.npcs.ross.x), 4750.0), "羅斯站到 G03（x 4750）")
	check(String(story.talks.ross.get("room", "")) == "G03", "和羅斯的對話在 G03")
	var left: Dictionary = {}
	for t in story.triggers:
		if String(t.get("id", "")) == "left_camp":
			left = t
	check(String(left.get("room", "")) == "G02" and not left.has("x_gt"), "離開營地：在 G02 觸發、不看直線的 x")
	check(CityNight.in_room(left, "G02") and not CityNight.in_room(left, "G01") and CityNight.in_room({}, "G05"), "房間條件")
	check(CityNight.same_floor({"y": 600.0}, Vector2(0, 640)) and not CityNight.same_floor({"y": 600.0}, Vector2(0, 1200)) \
		and CityNight.same_floor({}, Vector2(0, 0)), "同一層樓判定")
	check(Dialogue.story_for(2).npcs.ross.x != story.npcs.ross.x, "remap 不改原本的劇情")
	Night.load_night(2)
	CityNight.active = false


func _test_city_night_wiring() -> void:
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var world_src := FileAccess.get_file_as_string("res://scripts/room_world.gd")
	check(main_src.contains("CITY_ARG := \"--city\"") and main_src.contains("wants_city(city_arg, line_arg,") \
		and main_src.contains("and CityNight.apply(Night.index)"), "這一夜有城市資料才進城（預設進城、--line 走直線）")
	check(main_src.contains("CityNightLevel.new()"), "城市地形用 CityNightLevel")
	check(main_src.contains("view.update_mechs(") and main_src.contains("view.check_hazards("), "危險區和機關走 RoomView")
	check(world_src.contains("RoomView.new(map)"), "全城切片（rooms.tscn）也用同一個 RoomView")
	check(main_src.contains("city_flags[\"boss_down\"] = true"), "頭目倒下開頭目門")
	check(main_src.contains("_city_autopilot(frame)") and main_src.contains("CITY_TRACE"), "自動試玩走停靠點、印 CITY_TRACE")
	# 驗收條件
	var main_script: GDScript = load("res://scripts/main.gd")
	var t := {"rooms": ["G01", "G02", "G03", "G04", "G05", "G06", "G07", "G08", "G09", "G12", "G13"], "opened": ["boss_door"]}
	check(main_script.city_trace_ok(t, 13, 13, true), "停靠點走完、11 間、頭目門開了：過")
	check(not main_script.city_trace_ok(t, 12, 13, true), "停靠點沒走完：不過")
	check(not main_script.city_trace_ok(t, 13, 13, false), "頭目沒倒：不過")
	check(not main_script.city_trace_ok({"rooms": ["G01"], "opened": ["boss_door"]}, 13, 13, true), "只走過一間：不過")


func _test_mouse_skill_bar() -> void:
	check(Hud.skill_action_for("claw") == "attack" and Hud.skill_action_for("star") == "starfire", "爪擊、星火")
	check(Hud.skill_action_for("dash") == "dash" and Hud.skill_action_for("lantern") == "raise_lantern", "閃避、舉燈")
	check(Hud.skill_action_for("nope") == "", "不認得的回傳空字串")
	for icon in Hud.SKILL_ACTIONS:
		check(InputMap.has_action(Hud.skill_action_for(icon)), "動作 %s 存在" % Hud.skill_action_for(icon))
	for i in Hud.SKILL_ACTIONS.size():
		var r := Hud.skill_frame_rect(i)
		check(Rect2(0, 0, 1280, 720).encloses(r), "第 %d 格點擊區在畫面內" % i)
		check(not r.intersects(MenuFlow.GEAR_HIT), "第 %d 格不碰齒輪" % i)
		if i > 0:
			check(not r.intersects(Hud.skill_frame_rect(i - 1)), "第 %d 格不跟前一格重疊" % i)


func _test_web_query_args() -> void:
	var MainScript: GDScript = load("res://scripts/main.gd")
	check(MainScript.parse_web_query("?city&night=3") == ["--city", "--night=3"], "?city&night=3")
	check(MainScript.parse_web_query("?night=3&city=1") == ["--night=3", "--city"], "?night=3&city=1")
	check(MainScript.parse_web_query("") == [], "沒參數")
	check(MainScript.parse_web_query("?night=9&night=x&smoke-frames=5&foo") == [], "壞參數、測試參數都不理")


func _test_playtest_fixes() -> void:
	var MainScript: GDScript = load("res://scripts/main.gd")
	# 夜殼教學：沒照時教按鍵，照的時候十格進度
	check(String(MainScript.shell_hint_text(0.0, false)).contains("按住 V"), "鍵盤：教按住 V")
	check(String(MainScript.shell_hint_text(0.0, true)).contains("按住「舉燈」"), "觸控：教按住舉燈鈕")
	check(String(MainScript.shell_hint_text(0.5, false)).contains("50%"), "照一半：50%")
	check(String(MainScript.shell_hint_text(1.0, false)).contains("100%"), "照滿：100%")
	check(not String(MainScript.shell_hint_text(0.5, false)).contains("■"), "不用方塊字當進度條")
	# 選項回顯：對話框裡選完先顯示白貓那句，最後一個選項沒有下一句也要先顯示再結束
	var talk := {"start": "a", "nodes": {"a": {"speaker": "禾嫂", "text": "要嗎？", "choices": [{"text": "好。", "next": ""}]}}}
	var d := Dialogue.new("t", talk)
	d.echo_choices = true
	d.start()
	d.choose(0)
	check(not d.is_done() and d.node().get("text", "") == "好。" and d.node().get("portrait", "") == "cat", "回顯：白貓說「好。」")
	d.advance()
	check(d.is_done(), "回顯後再按一次：對話結束")
	var plain := Dialogue.new("t", talk)
	plain.start()
	plain.choose(0)
	check(plain.is_done(), "沒開回顯（純邏輯）：照舊直接結束")
	# 地圖記號只畫在去過的房間
	var m := RoomMap.for_night(2)
	var ms := MapScreen.new()
	var first := String(m.rooms[0].id)
	ms.open_map(m, first, Vector2(100, 568), [first], [
		{"kind": "lamp", "pos": (m.rooms[0].rect as Rect2).get_center(), "lit": true},
		{"kind": "boss", "pos": (m.rooms[m.rooms.size() - 1].rect as Rect2).get_center()}])
	check(ms.visible_marks().size() == 1 and ms.visible_marks()[0].kind == "lamp", "沒去過的房間不標（頭目區還沒去）")
	ms.free()
	check(ResourceLoader.exists(MapScreen.LAMP_ICON), "燈臺記號用現有的舉燈圖示")
	# 暫停鈕下的「M 地圖」在齒輪點擊區裡、在技能欄和左上血條之外
	check(Hud.MAP_HINT_BASELINE <= MenuFlow.GEAR_HIT.end.y and Hud.MAP_HINT_BASELINE - Hud.MAP_HINT_SIZE >= MenuFlow.GEAR_RECT.end.y,
		"「M 地圖」在暫停鈕下方、齒輪點擊區內")
	check(Hud.MAP_HINT_SIZE >= 16 and Hud.MAP_HINT_ALPHA >= 0.85, "「M 地圖」夠大夠亮（Kai 12/19）")
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	check(src.contains("not _unlit_lamp_near(player.global_position)"), "旁邊有沒點的燈臺：E 不開對話")
	check(src.contains("if not boss_intro_said:"), "頭目開場白只說一次")
	check(src.contains("hud.map_hint = \"M 地圖\""), "有地圖的夜晚顯示「M 地圖」")
	# 第三夜哈希姆第一階段的預備時間至少 780 ms（第二、三階段不變）
	var nights: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/nights.json"))
	var atk: Dictionary = nights[2].boss.def.attacks
	for key in atk:
		check(float(atk[key].windup_ms[0]) >= 780.0, "哈希姆 %s 第一階段預備 ≥ 780 ms" % key)
	check(float(atk.volley.windup_ms[1]) == 560.0 and float(atk.volley.windup_ms[2]) == 500.0, "第二、三階段不變")


## Kai 12/19：暫停選單、設定頁、地圖都不能用滑鼠點。原因：掛在 CanvasLayer 底下的 Control 沒有父 Control 可以撐滿，大小是 0。
## 修正後 _ready 會呼叫 _fit_viewport 把大小設成整個畫面（本機用真的場景點過：暫停選單的列、設定頁分頁和返回、操作說明返回、地圖返回都點得到）
func _test_overlay_screens_fill_viewport() -> void:
	check(MenuScreen.fit_size(Vector2(1280, 720)) == Vector2(1280, 720), "有畫面大小就用畫面大小")
	check(MenuScreen.fit_size(Vector2.ZERO) == Vector2(1280, 720), "沒有畫面大小（無畫面）用專案設定 1280×720")
	check(MapScreen.fit_size(Vector2.ZERO) == Vector2(1280, 720), "地圖同樣")
	for path in ["res://scripts/ui/menu_screen.gd", "res://scripts/ui/map_screen.gd"]:
		var src := FileAccess.get_file_as_string(path)
		var ready := src.substr(src.find("func _ready()"), 400)
		check(ready.contains("_fit_viewport()") and not ready.contains("set_anchors_preset"), "%s 的 _ready 把大小設成整個畫面" % path.get_file())
	var menu := MenuScreen.new()
	menu.size = Vector2(1280, 720)
	menu.setup_pause("第三夜・沉沙門", 2, -1.0)
	check(Rect2(Vector2.ZERO, menu.size).has_point(MenuScreen.root_row_center("pause", 1)), "選單的列在可點範圍內")
	menu.free()



func _test_talk_by_e() -> void:
	var MainScript: GDScript = load("res://scripts/main.gd")
	var spot := {"x": 400.0, "npc_x": 520.0, "half_w": 30.0}
	check(not MainScript.talk_starts(450.0, 408.0, spot, false), "走進 NPC 站位範圍、沒按 E：不開始")
	check(not MainScript.talk_starts(900.0, 408.0, spot, false), "走過 NPC：不開始")
	check(MainScript.talk_starts(450.0, 408.0, spot, true), "在 NPC 前按 E：開始")
	check(not MainScript.talk_starts(100.0, 408.0, spot, true), "離太遠按 E：不開始")
	check(MainScript.talk_starts(500.0, 408.0, {}, false), "沒有站位的旁白式對話：走到就開")
	check(not MainScript.talk_starts(300.0, 408.0, {}, false), "還沒走到：不開")
	check(MainScript.TALK_HINT == "E 對話", "靠近 NPC 提示「E 對話」")


func _test_gallery_data() -> void:
	var all := GalleryData.load_all()
	var ids := all.map(func(c): return String(c.id))
	check(ids.size() >= 7 and ids[0] == "whitecat", "白貓排第一、至少 7 個角色（%s）" % ", ".join(ids))
	check(ids.slice(1, 7) == ["iris", "lia", "scribe", "soltina", "moddey", "rosalie"], "居民照 order 排（%s）" % ", ".join(ids.slice(1, 7)))
	for c in all:
		for block in (c.sheets as Dictionary).keys():
			check(GalleryData.has_sheet(c, block), "%s 的 %s 圖在 %s" % [c.id, block, GalleryData.sheet_path(c, block)])
		check(GalleryData.has_sheet(c, "keyart"), "%s 有主視覺" % c.id)
		var palette: Array = c.palette
		check(palette.size() == 5, "%s 有 5 個主色" % c.id)
	# 壞檔、缺欄位、類別不認得：跳過不當機
	check(GalleryData.parse("{not json").is_empty(), "壞 JSON 跳過")
	check(GalleryData.parse("[1, 2]").is_empty(), "不是物件跳過")
	check(GalleryData.parse('{"id": "x", "name": "某某", "group": "alien"}').is_empty(), "類別不認得跳過")
	check(GalleryData.parse('{"id": "", "name": "某某", "group": "hero"}').is_empty(), "沒有 id 跳過")
	var bare := GalleryData.parse('{"id": "x", "name": "某某", "group": "enemy", "sheets": 3}')
	check(not bare.is_empty() and bare.sheets is Dictionary and GalleryData.tabs_for(bare).is_empty(), "sheets 寫錯當成沒圖、沒有任何分頁")
	var dir := "user://gallery_test"
	DirAccess.make_dir_recursive_absolute(dir)
	for pair in [["a.json", '{"id": "b2", "name": "乙", "group": "resident", "order": 2}'], ["b.json", '{"id": "b1", "name": "甲", "group": "resident", "order": 1}'],
			["c.json", '{"id": "h", "name": "丙", "group": "boss", "order": 0}'], ["d.json", "{壞"], ["e.txt", "x"]]:
		var f := FileAccess.open(dir.path_join(pair[0]), FileAccess.WRITE)
		f.store_string(pair[1])
		f.close()
	var tmp := GalleryData.load_all(dir)
	check(tmp.map(func(c): return String(c.id)) == ["b1", "b2", "h"], "依類別再依 order 排、壞檔和非 json 跳過")
	check(GalleryData.groups_of(tmp) == ["resident", "boss"], "沒有角色的類別不出現")
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join(f)))
	# 分頁
	var cat: Dictionary = all[0]
	var cat_tabs := GalleryData.tabs_for(cat)
	check(cat_tabs == ["info", "turnaround", "expr", "palette", "parts", "props", "rig", "actions"], "白貓的分頁（%s）" % ", ".join(cat_tabs))
	var iris: Dictionary = all[1]
	check(GalleryData.tabs_for(iris).has("hitstates"), "居民有被打反應分頁")
	var no_art := cat.duplicate(true)
	no_art.sheets.erase("expr")
	no_art.sheets["parts"] = "CHR-whitecat-parts-v99"
	var t2 := GalleryData.tabs_for(no_art)
	check(not t2.has("expr") and not t2.has("parts"), "sheets 沒寫、或寫了但檔案不在：那個分頁不出現")
	var hero_hit := iris.duplicate(true)
	hero_hit.group = "hero"
	check(not GalleryData.tabs_for(hero_hit).has("hitstates"), "被打反應只有居民")
	var rows := GalleryData.info_rows(cat)
	check(rows.filter(func(r): return r[0] == "MBTI" or r[0] == "七罪").is_empty(), "MBTI、七罪空的時候不出現標題")
	check(GalleryData.subtitle(iris) == "山羊血脈獸娘・155 cm・5.5 頭身", "左欄種族那一行（%s）" % GalleryData.subtitle(iris))
	# 不放大
	var small := GalleryData.fit_rect(Vector2(400, 300), Rect2(420, 96, 840, 560))
	check(small.size == Vector2(400, 300) and small.get_center() == Rect2(420, 96, 840, 560).get_center(), "比框小的圖原尺寸置中，不放大")
	var big := GalleryData.fit_rect(Vector2(1536, 1024), Rect2(420, 96, 840, 560))
	check(is_equal_approx(big.size.x, 840.0) and big.size.y <= 560.0 and is_equal_approx(big.size.x / big.size.y, 1.5), "大圖等比縮進框裡")


func _gallery_click(g: GalleryScreen, id: String) -> bool:
	for hit in g.hit_areas():
		if String(hit.id) == id:
			var at := (hit.rect as Rect2).get_center()
			var mv := InputEventMouseMotion.new()
			mv.position = at
			g._gui_input(mv)
			for pressed in [true, false]:
				var ev := InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = pressed
				ev.position = at
				g._gui_input(ev)
			return true
	return false


func _test_gallery_screen() -> void:
	# 標題入口：選「角色圖庫」發出 gallery_requested，回來游標停在圖庫
	var m := MenuScreen.new()
	m.instant = true
	m.setup_title({"state": "ok", "night": 1, "checkpoint_x": -1.0, "flags": {}}, false)
	var gi := m.items.find("gallery")
	check(gi == m.items.find("new") + 1 and gi == m.items.find("settings") - 1, "角色圖庫在新的旅程和設定中間")
	check(MenuScreen.root_row_center("title", m.items.size() - 1).y + MenuScreen.ROW_H / 2.0 <= 560.0, "標題 4 列放得下（最後一列底 ≤ 560）")
	var asked := [0]
	m.gallery_requested.connect(func(): asked[0] += 1)
	m.sel = gi
	m.handle("accept")
	check(asked[0] == 1 and m.kind() == "root" and not m.locked, "選角色圖庫：請標題開圖庫，選單沒有鎖住")
	m.sel = 0
	m.resume_title("gallery")
	check(m.sel == gi and m.kind() == "root", "從圖庫回來：游標停在角色圖庫")
	m.free()
	var g := GalleryScreen.new()
	g.instant = true
	g.open()
	check(g.view == "list" and g.groups() == ["hero", "resident"], "清單頁分頁：主角、居民（沒有角色的頭目、敵人不出現）")
	check(g.cards().size() == 1 and String(g.cards()[0].id) == "whitecat", "主角分頁是白貓")
	g.handle("next_group")
	check(g.group_i == 1 and g.cards().size() == 6, "E／RB 換到居民：6 位")
	g.handle("down")
	check(g.card_i == 5, "↓ 到第二排")
	g.handle("down")
	check(g.card_i == 5, "下面沒有格子就不動")
	g.handle("up")
	for i in 4:
		g.handle("right")
	check(g.card_i == 4, "→ 走到第一排最後一格就停")
	g.handle("left")
	g.handle("accept")
	check(g.view == "detail" and String(g.current().id) == "soltina", "Enter 進詳細頁（%s）" % g.current().get("id", ""))
	check(g.tab() == "info", "詳細頁從資料分頁開始")
	g.handle("right")
	check(g.tab() == "turnaround", "→ 換到三視圖")
	g.handle("accept")
	check(g.view == "zoom", "有圖的分頁按 Enter 放大")
	g.handle("cancel")
	check(g.view == "detail", "放大後 Esc 回詳細頁")
	g.handle("down")
	check(String(g.current().id) == "moddey" and g.tab() == "turnaround", "↓／Tab 換下一個角色，停在同一種分頁")
	g.handle("cancel")
	check(g.view == "list" and String(g.cards()[g.card_i].id) == "moddey", "Esc 回清單，游標停在剛剛看的角色")
	var closed := [false]
	g.closed.connect(func(): closed[0] = true)
	g.handle("cancel")
	check(closed[0] and not g.visible, "清單頁 Esc 關掉圖庫")
	# 滑鼠：點分類、點格子進詳細頁、點分頁、點返回
	g.open()
	check(_gallery_click(g, "group:1") and g.group_i == 1, "點「居民」換分類")
	check(_gallery_click(g, "card:2") and g.view == "detail" and String(g.current().id) == "scribe", "點格子進詳細頁")
	var hit_tab := g.tabs().find("expr")
	check(_gallery_click(g, "tab:%d" % hit_tab) and g.tab() == "expr", "點分頁換分頁")
	check(_gallery_click(g, "next") and String(g.current().id) == "soltina", "點「下一個」換角色")
	check(_gallery_click(g, "back") and g.view == "list", "點返回回清單")
	for hit in g.hit_areas():
		var r: Rect2 = hit.rect
		check(Rect2(0, 0, 1280, 720).encloses(r), "點擊區 %s 在畫面內" % hit.id)
	# 所有角色、所有分頁的圖都在內容區裡、不放大
	for i in g.list.size():
		g.open_detail(i)
		for t in g.tabs().size():
			g.tab_i = t
			var block := g.tab_image_block()
			if block == "":
				continue
			var tex: Texture2D = load(GalleryData.sheet_path(g.current(), block))
			var r := GalleryData.fit_rect(tex.get_size(), g.image_box())
			check(GalleryScreen.CONTENT.encloses(r) and r.size.x <= tex.get_width() + 0.01, "%s %s 在內容區裡、不放大" % [g.current().id, g.tab()])
	g.free()
	var src := FileAccess.get_file_as_string("res://scripts/ui/gallery_screen.gd")
	for fn in ["draw_rect(", "draw_line(", "draw_circle(", "draw_polygon(", "draw_colored_polygon(", "draw_arc(", "draw_polyline("]:
		check(not src.contains(fn), "圖庫不用 %s" % fn)
	# 字型：圖庫的字、角色資料檔的字都在字型裡
	var font := DialogueBox.ui_font()
	var strings: Array = ["角色圖庫", "〈 返回", "〈 上一個", "下一個 〉", "掛點", "還沒有角色資料。",
		"方向鍵 選擇　Q／E 分類　Enter 查看　Esc 返回", "十字鍵 選擇　LB／RB 分類　A 查看　B 返回",
		"左右 換分頁　上下 換角色　Enter 放大　Esc 返回", "十字鍵左右 換分頁　上下 換角色　A 放大　B 返回"]
	strings += GalleryData.GROUP_LABELS.values() + GalleryData.TAB_LABELS.values()
	for c in GalleryData.load_all():
		strings += [c.name, c.get("name_en", ""), c.get("title", ""), GalleryData.subtitle(c), c.get("quote_en", "")]
		for row in GalleryData.info_rows(c):
			strings += [row[0], row[1]]
		for p in c.palette:
			strings += [p.get("name", ""), p.get("use", ""), p.get("rgb", "")]
		strings += c.rig_points
	var missing := {}
	for text in strings:
		for ch in String(text):
			if ch.unicode_at(0) >= 0x20 and not font.has_char(ch.unicode_at(0)):
				missing[ch] = true
	check(missing.is_empty(), "圖庫字型缺字：%s" % "".join(missing.keys()))


func _test_city_night_default() -> void:
	var main_script: GDScript = load("res://scripts/main.gd")
	check(main_script.wants_city(false, false, false), "沒加參數：進城")
	check(not main_script.wants_city(false, true, false), "--line：直線")
	check(not main_script.wants_city(true, true, false), "--line 比 --city 優先")
	check(not main_script.wants_city(false, false, true), "量直線座標的檢查：直線")
	check(main_script.wants_city(true, false, true), "量直線座標的檢查加 --city：進城")
	for i in Night.count():
		Night.load_night(i)
		check(CityNight.apply(i) == (i == 2), "第 %d 夜%s進城" % [i + 1, "" if i == 2 else "不"])
	Night.load_night(2)
	check(CityNight.apply(2), "第三夜進城")
	check(is_equal_approx(CityNight.checkpoint_x(2480.0), 4480.0), "直線版城門燈（2480）換到城裡的城門燈（4480）")
	check(is_equal_approx(CityNight.checkpoint_x(4180.0), 9880.0), "直線版舞台燈（4180）換到城裡的舞台燈（9880）")
	check(is_equal_approx(CityNight.checkpoint_x(4480.0), 4480.0) and is_equal_approx(CityNight.checkpoint_x(1300.0), 1300.0), "城裡的燈照用")
	check(is_nan(CityNight.checkpoint_x(777.0)) and is_nan(CityNight.checkpoint_x(-1.0)), "對不上的位置：從起點開始")
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	check(main_src.contains("CityNight.checkpoint_x(SaveGame.last_checkpoint) if city"), "讀檔的燈臺走 checkpoint_x")
	Night.load_night(2)
	CityNight.active = false


func _test_skill_bar_feel() -> void:
	var r := Hud.skill_slot_rect(0)
	check(Hud.skill_press_rect(r, false) == r, "沒按就是原尺寸")
	var p := Hud.skill_press_rect(r, true)
	check(p.size.x < r.size.x and p.size.x >= r.size.x * 0.9, "按下縮小一點點（%s）" % p.size.x)
	check(p.get_center().distance_to(r.get_center()) < 0.01, "以格子中心縮小，不跑位")
	check(Hud.SKILL_PRESS_TINT.r > 1.0, "按下外框提亮")
	check(Hud.SKILL_TEXT_OUTLINE >= 2 and Hud.SKILL_TEXT_OUTLINE_COLOR.v < 0.2, "小字有深色描邊")
	for i in 4:
		check(Hud.skill_key_baseline(i) <= 714.0, "第 %d 格按鍵字離畫面底至少 6 px" % i)
	check(Hud.skill_bar_rect().end.y <= 720.0, "技能欄在畫面裡")
	check(Hud.skill_action_for("claw") == "attack" and Hud.skill_action_for("lantern") == "raise_lantern", "四格對到動作")
	check(not Hud.skill_is_pressed("nothing"), "不認得的圖示不算按著")
	var src := FileAccess.get_file_as_string("res://scripts/ui/hud.gd")
	check(src.contains("skill_press_rect(r.grow(-2.0), pressed)"), "畫圖示時用按下的尺寸")


func _test_settings_legibility() -> void:
	check(MenuScreen.CONTROL_HEADERS == ["動作", "鍵盤", "手把"], "三欄欄名")
	var hy := MenuScreen.settings_table_y0() - MenuScreen.CONTROL_HEADER_DY
	var lay := MenuScreen.settings_layout(false)
	check(hy - 18.0 > float(lay.tab_y) + 30.0, "欄名在分頁列下面，不碰分頁字（%s）" % hy)
	check(MenuScreen.settings_table_y0() - hy >= 30.0, "欄名和第一列至少隔 30")
	check(hy - 9.0 >= 205.0, "欄名不貼分頁牌下緣（約 190）")
	check(MenuFlow.control_row_step(MenuScreen.settings_table_y0()) >= 26.0, "表格往下讓位後列距還夠（20 號字，至少 26）")
	check(MenuScreen.TAB_KEY_SIZE >= 18 and MenuScreen.TAB_KEY_ALPHA >= 0.85, "Q／E 換分頁鍵夠大夠亮")
	var src := FileAccess.get_file_as_string("res://scripts/ui/menu_screen.gd")
	check(src.count("_draw_control_header(") == 3, "設定頁和暫停操作說明共用同一個欄名函式")


func _test_gallery_name_highlight() -> void:
	var k := GalleryScreen.NAME_HIGHLIGHT_K
	var edge := MenuArt.HIGHLIGHT_EDGE * k
	for n: int in [3, 4, 5]:
		var tw := 20.0 * n
		var w := GalleryScreen.name_highlight_w(tw)
		check(w - edge * 2.0 >= tw, "%d 字名字在選取條中段裡（中段 %s ≥ 字 %s）" % [n, w - edge * 2.0, tw])
		var neighbor_text_left := GalleryScreen.CARD.x + GalleryScreen.CARD_GAP - tw / 2.0
		check(w / 2.0 <= neighbor_text_left, "%d 字選取條不碰隔壁的名字" % n)
	check(MenuArt.highlight_width(60.0, 0.45) - 2.0 * MenuArt.HIGHLIGHT_EDGE * 0.45 > 60.0, "分類頁籤的選取條也讓出兩端")
	var card := GalleryScreen.card_rect(0)
	var wide := GalleryScreen.card_image_rect(Vector2(1600, 900), card)
	check(absf(wide.end.y - (card.position.y + GalleryScreen.CARD.x)) < 0.5, "橫圖貼格子下緣")
	check(absf(wide.get_center().x - (card.position.x + GalleryScreen.CARD.x / 2.0)) < 0.5, "橫圖左右置中")
	var tall := GalleryScreen.card_image_rect(Vector2(900, 1600), card)
	check(tall.size.y <= GalleryScreen.CARD.x + 0.01 and tall.position.y >= card.position.y - 0.01, "直圖在正方形裡")

func _test_ability_labels() -> void:
	var ids: Array = Journey.ABILITIES.keys()
	var badges := Hud.ability_badges_for(ids)
	var font := ThemeDB.fallback_font
	var f := load("res://assets/fonts/ui-font.ttf") if ResourceLoader.exists("res://assets/fonts/ui-font.ttf") else null
	if f != null:
		font = f
	var prev_end := -1.0
	for b: Dictionary in badges:
		var nm := Hud.ability_label(String(b.id))
		check(nm != "", "%s 有名字" % b.id)
		var w := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, Hud.ABILITY_LABEL_SIZE).x
		var cx: float = (b.dest as Rect2).get_center().x
		check(w <= Hud.ABILITY_STEP - 6.0, "%s 名字比間隔窄（%s）" % [nm, w])
		check(cx - w / 2.0 > prev_end, "%s 名字不碰前一個" % nm)
		prev_end = cx + w / 2.0
		var lp := Hud.ability_label_pos(b.dest)
		check(lp.y - Hud.ABILITY_LABEL_SIZE >= (b.dest as Rect2).end.y - 0.01, "%s 名字在圓章下面" % nm)
		var r := Rect2(cx - w / 2.0, lp.y - Hud.ABILITY_LABEL_SIZE, w, Hud.ABILITY_LABEL_SIZE * 1.3)
		check(not r.intersects(Hud.skill_bar_rect()), "%s 名字不碰技能欄" % nm)
	check(Hud.ability_label("nothing") == "", "沒登記的能力不標")


func _test_parry() -> void:
	check(Parry.outcome(1000.0, false, 1000.0) == "perfect", "剛按下就被打：完美")
	check(Parry.outcome(1000.0, false, 1000.0 + Parry.WINDOW_MS) == "perfect", "0.19 秒邊界還算完美")
	check(Parry.outcome(1000.0, false, 1000.0 + Parry.WINDOW_MS + 1.0) == "none", "過了時機又沒按住：沒擋到")
	check(Parry.outcome(1000.0, true, 1500.0) == "block", "按住：普通格擋")
	check(Parry.outcome(-100000.0, false, 1000.0) == "none", "沒按過：沒擋到")
	check(Parry.blocked_amount(10) == 5 and Parry.blocked_amount(1) == 1 and Parry.blocked_amount(15) == 8, "普通格擋傷害減半、至少 1")
	check(Parry.counter_damage(10, 2000.0, 1999.0) == 25 and Parry.counter_damage(10, 2000.0, 2000.0) == 10, "追擊窗口內加重，過了就恢復")
	var p := Player.new()
	check(p.try_guard(1000.0) and p.guard_pressed_at == 1000.0, "按下格擋記時間")
	check(not p.try_guard(1000.0 + Parry.COOLDOWN_MS - 1.0), "冷卻中不能再按")
	check(p.try_guard(1000.0 + Parry.COOLDOWN_MS), "冷卻過了可以再按")
	p.hurt_until = 5000.0
	check(not p.try_guard(4000.0), "受傷硬直中不能格擋")
	p.free()
	var eb := EnemyBrain.new({"windup_ms": 600, "hit_stagger_ms": 200, "max_health": 30, "shelled": false})
	eb.mode = "windup"
	check(eb.parried(1000.0, Parry.DOLL_STAGGER_MS) and eb.mode == "stagger" and eb.mode_ends_at == 1000.0 + Parry.DOLL_STAGGER_MS, "稻草人預備中被格擋：打斷、僵直 1.12 秒")
	eb.mode = "dead"
	check(not eb.parried(1000.0, 500.0), "死掉的不會僵直")
	check(InputMap.has_action("guard"), "有格擋動作")
	var keys: Array = []
	var pad := false
	for ev in InputMap.action_get_events("guard"):
		if ev is InputEventKey:
			keys.append((ev as InputEventKey).physical_keycode)
		if ev is InputEventJoypadMotion and (ev as InputEventJoypadMotion).axis == JOY_AXIS_TRIGGER_LEFT:
			pad = true
	check(keys.has(KEY_R) and pad, "格擋綁 R 和手把 LT")
	for a in ["spirit_cast", "starfire", "attack", "dash", "interact"]:
		for ev in InputMap.action_get_events(a):
			check(not (ev is InputEventKey and (ev as InputEventKey).physical_keycode == KEY_R), "R 沒有和 %s 撞鍵" % a)
	var listed := false
	for row in MenuFlow.CONTROLS:
		listed = listed or String(row[3]) == "guard"
	check(listed, "操作說明有格擋這一列")
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	check(src.contains("Parry.outcome(player.guard_pressed_at, player.guard_held(), now)"), "受傷前先判斷格擋")
	check(src.contains("Parry.counter_damage("), "揮刀時算追擊")


func _test_lunar() -> void:
	check(Parry.gain_lunar(0) == 1 and Parry.gain_lunar(2) == 3 and Parry.gain_lunar(3) == 3, "完美格擋得一格，最多三格")
	check(not Parry.can_burst(2) and Parry.can_burst(3), "滿三格才能放")
	var box := Parry.burst_box(Vector2(1000, 600))
	check(box.has_point(Vector2(1000 - 200, 560)) and box.has_point(Vector2(1000 + 200, 560)), "月華斬前後都打得到")
	check(box.size.x > Tuning.FEEL.melee_reach_px * 4.0, "範圍比一般爪擊大很多")
	check(InputMap.has_action("burst"), "有月華斬動作")
	var has_g := false
	for ev in InputMap.action_get_events("burst"):
		has_g = has_g or (ev is InputEventKey and (ev as InputEventKey).physical_keycode == KEY_G)
	check(has_g, "月華斬綁 G")
	for a in ["spirit_cast", "spirit_cycle", "starfire", "attack", "dash", "interact", "guard", "map", "pause"]:
		for ev in InputMap.action_get_events(a):
			check(not (ev is InputEventKey and (ev as InputEventKey).physical_keycode == KEY_G), "G 沒有和 %s 撞鍵" % a)
	var prev := Rect2()
	for i in Parry.LUNAR_MAX:
		var r := Hud.lunar_rect(i)
		check(i == 0 or not r.intersects(prev), "第 %d 顆月華不和前一顆重疊" % i)
		check(r.position.y >= Hud.ENERGY_BAR.end.y, "月華在燈火條下面")
		for b: Dictionary in Hud.ability_badges_for(Journey.ABILITIES.keys()):
			check(not r.intersects(b.dest), "月華不碰能力圓章 %s" % b.id)
		prev = r
	var listed := false
	for row in MenuFlow.CONTROLS:
		listed = listed or String(row[3]) == "burst"
	check(listed, "操作說明有月華斬")
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	check(src.contains("player.lunar = Parry.gain_lunar(player.lunar)"), "完美格擋時加月華")


func _test_boss_door() -> void:
	var MainScript: GDScript = load("res://scripts/main.gd")
	var n := Night.count()
	check(not MainScript.door_open(0, n, false, false), "還沒打完：門不開")
	check(MainScript.door_open(0, n, true, false), "這一場剛打完：門開")
	check(MainScript.door_open(2, n, false, true), "以前打完、走回來：門開")
	check(not MainScript.door_open(n - 1, n, true, true), "最後一夜：沒有下一夜的門")
	check(MainScript.at_door(1000.0, 1000.0 + MainScript.DOOR_REACH) and not MainScript.at_door(1000.0, 1000.0 + MainScript.DOOR_REACH + 1.0), "門前左右 DOOR_REACH")
	check(MainScript.wants_back(1, 55.0, 160.0, true), "第二夜最左邊按左：回第一夜（城裡左牆擋在 55 也算）")
	check(not MainScript.wants_back(0, 55.0, 160.0, true), "第一夜沒有上一夜")
	check(not MainScript.wants_back(1, 55.0, 160.0, false), "沒按左不回去")
	check(not MainScript.wants_back(1, 160.0, 160.0, true), "站在起點按左不會馬上回去")
	check(String(MainScript.door_hint_text(1, false)).begins_with("E 進門") and String(MainScript.door_hint_text(1, false)).contains(String(Night.all[1].area)), "鍵盤提示：E 進門＋下一夜地名")
	check(String(MainScript.door_hint_text(1, true)).contains("進門"), "觸控提示")
	check(String(MainScript.back_hint_text(0)).contains(String(Night.all[0].area)), "回上一夜提示有地名")
	# 每一夜（直線版）的門都在世界裡、在頭目右邊、在競技場左牆右邊
	for i in n - 1:
		Night.load_night(i)
		var gx: float = MainScript.door_x()
		check(gx > Night.BOSS_X and gx > Night.ARENA_LEFT and gx < Night.WIDTH - 20.0, "第 %d 夜的門在頭目右邊、世界裡（%d）" % [i + 1, int(gx)])
		for stand in Night.LAMP_STANDS:
			check(absf(float(stand.x) - gx) > MainScript.DOOR_REACH + 70.0, "第 %d 夜：門前按 E 不會同時點到燈臺" % (i + 1))
	Night.load_night(0)
	# 打完的夜晚：Story 旗標 → 頭目和平
	Story.reset()
	check(not MainScript.night_cleared_flag(0), "沒旗標：沒打完")
	Story.set_flag(BossOutro.done_flag(0))
	check(MainScript.night_cleared_flag(0), "night_01_done：打完了")
	Story.reset()
	# 舊的「按 Space 前往下一夜」提示已經拿掉
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	check(not src.contains("前往%s「%s」"), "不再顯示按 Space 前往下一夜")


func _profile_data() -> Dictionary:
	var demo: TitleScreen = load("res://demo.tscn").instantiate()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(demo.profile_path))
	demo.free()
	return data


func _test_profile() -> void:
	check(TitleScreen.wants_lantern_demo("?demo=lantern") and TitleScreen.wants_lantern_demo("?v=1&demo=lantern"), "網頁試玩入口")
	for query in ["", "?city&night=3", "?notdemo=lantern", "?demo=../save", "?demo=lantern2"]:
		check(not TitleScreen.wants_lantern_demo(query), "保留正式旅程 " + query)
	var data := _profile_data()
	var original := Night.all.duplicate(true)
	var prepared := RunProfile.prepare(data, Night.all)
	check(not prepared.has("error"), str(prepared.get("error", "")))
	if prepared.has("error"):
		return
	check(prepared.nights.size() == 1 and prepared.nights[0].id == data.end_after, "到指定章節結束")
	check(prepared.nights[0].boss.def.max_health == data.encounters["stone-gate-sentinel"].max_health, "依頭目 id 換生命")
	check(prepared.nights[0].enemies[1].archetype.max_health == data.encounters["fog-straw-doll"].max_health, "同一原型的第二隻也套用")
	check(Night.all == original and Tuning.FEEL == Tuning.DEFAULT_FEEL and SaveGame.active_path == SaveGame.PATH, "驗證不影響正式旅程")
	var custom := data.duplicate(true)
	custom.action.max_health = 125
	custom.action.max_energy = 150
	custom.feel.starfire_cost = 12
	custom.feel.combo_damage = [13, 25]
	custom.end_after = Night.all[1].id
	var edited := RunProfile.prepare(custom, Night.all)
	check(edited.get("nights", []).size() == 2, "可以用設定開放後續夜晚")
	if edited.has("error"):
		return
	Tuning.ACTION = edited.action
	Tuning.FEEL = edited.feel
	var hero := Player.new()
	check(hero.energy == 150 and Sins.max_health() == 125 and Sins.starfire_cost() == 12, "開場能力、能量與消耗讀設定")
	check(Combo.damage_for(2) == 25 and Combo.is_finisher(2), "連擊長度讀設定")
	hero.free()
	Tuning.ACTION = Tuning.DEFAULT_ACTION
	Tuning.FEEL = Tuning.DEFAULT_FEEL
	for bad in [{"version": 0}, {"id": "../save"}, {"end_after": "unknown"}, {"action": {"walk_sped": 1}},
			{"feel": {"combo_damage": []}}, {"feel": {"dash_duration_ms": 0}}, {"feel": {"combo_damage": [1, 2, 3, 4]}},
			{"encounters": {"unknown": {}}}, {"encounters": {"stone-gate-sentinel": {"phase_two_at": 0.1}}},
			{"spirits": [data.spirits[0], data.spirits[0]]}, {"spirits": [{"effect": "missing"}]},
			{"combo_echo": {"spirit": "unknown", "power": 1}}, {"rest": {"respawn_enemies": 1}}]:
		check(RunProfile.prepare(data.merged(bad, true), Night.all).has("error"), "拒絕錯誤設定 " + str(bad))
	for binding in [["spirit_cast", KEY_F, JOY_BUTTON_RIGHT_SHOULDER], ["spirit_cycle", KEY_Q, JOY_BUTTON_DPAD_UP]]:
		var actions := InputMap.action_get_events(binding[0])
		check(actions.any(func(e): return e is InputEventKey and e.physical_keycode == binding[1]), "燈靈鍵盤 " + binding[0])
		check(actions.any(func(e): return e is InputEventJoypadButton and e.button_index == binding[2]), "燈靈手把 " + binding[0])
	var touch_rects: Array = TouchControls.rects_for("game")
	for button in TouchControls.SPIRIT_BUTTONS:
		var rect := Rect2(button.center - Vector2.ONE * TouchControls.HIT_SIZE / 2.0, Vector2.ONE * TouchControls.HIT_SIZE)
		for other in touch_rects:
			check(not rect.intersects(other), "額外觸控按鍵不重疊")
		touch_rects.append(rect)


func _test_spirit_kit() -> void:
	var data := _profile_data()
	var kit := SpiritKit.new(data.spirits, data.combo_echo)
	var first := kit.current()
	var initial := int(first.charges)
	check(kit.press(0, true, true).power == first.power, "追敵")
	kit.cycle()
	var heal := kit.current()
	check(kit.press(20, true, true).has("hint") and kit.channel_end < 0, "滿血不扣次數")
	kit.press(30, true, false)
	check(kit.advance(35, false).has("hint") and kit.remaining[heal.id] == heal.charges, "打斷不扣次數")
	kit.cycle()
	check(kit.press(40, true, true).is_empty() and kit.remaining[first.id] == initial - 1, "切換不會刷新冷卻")
	for i in range(1, initial):
		kit.press(i * first.cooldown_ms, true, true)
	check(kit.press(initial * first.cooldown_ms, true, true).has("hint"), "次數用完")
	check(kit.finisher().power == data.combo_echo.power and kit.remaining[first.id] == 0, "連擊追擊獨立")
	kit.cycle()
	kit.press(5000, true, false)
	check(kit.advance(5000 + heal.channel_ms, true).power == heal.power, "蓄滿才回復")
	check(kit.advance(6000, true).is_empty() and kit.remaining[heal.id] == heal.charges - 1, "一次只扣一個")
	kit.refill()
	check(kit.remaining[first.id] == first.charges and kit.remaining[heal.id] == heal.charges, "休息補滿")


func _test_boss_rounding() -> void:
	var spec := Night.STONE_GATE_BOSS.duplicate(true)
	spec.max_health = 451
	var boss := BossBrain.new(spec)
	boss.awaken(0)
	boss.step(spec.awakening_ms)
	boss.damage(999, 2000)
	check(boss.health == 271 and boss.phase == 2 and boss.shell_intact, "270.6 取整後仍然進入夜殼階段")


func _test_bellheart() -> void:
	var saved_got: Array = BellHeart.got.duplicate()
	BellHeart.reset()
	check(BellHeart.total() == 3, "一共三枚鈴心")
	var nights := {}
	for h in BellHeart.all():
		var ni := int(h.night) - 1
		nights[ni] = true
		var on_ledge := false
		Night.load_night(ni)
		for l in Night.LEDGES:
			on_ledge = on_ledge or (float(h.x) >= float(l.x) and float(h.x) <= float(l.x) + float(l.width) and is_equal_approx(float(h.y), float(l.y)))
		check(on_ledge, "鈴心 %s 放在第 %d 夜的平台上" % [h.id, ni + 1])
		check(float(h.y) < 600.0 - 100.0, "鈴心 %s 在高處" % h.id)
		check(BellHeart.touching(ni, Vector2(float(h.x), 600.0)).is_empty(), "站在地面上碰不到 %s" % h.id)
		check(BellHeart.touching(ni, Vector2(float(h.x), float(h.y))).get("id", "") == h.id, "站上平台就碰得到 %s" % h.id)
	Night.load_night(0)
	check(nights.size() == 3, "三枚分在三夜")
	var base := Sins.max_health()
	var ids: Array = BellHeart.all().map(func(h): return String(h.id))
	check(BellHeart.collect(ids[0]) == "heal" and BellHeart.collect(ids[0]) == "", "第一枚回血，撿過不能再撿")
	check(BellHeart.collect("nope") == "", "沒有的 id 不算")
	check(BellHeart.collect(ids[1]) == "heal" and Sins.max_health() == base, "前兩枚不加上限")
	var snap := SaveGame.snapshot(1)
	check((snap.bellhearts as Array).size() == 2, "存檔記下撿過的兩枚")
	check(BellHeart.collect(ids[2]) == "max" and Sins.max_health() == base + BellHeart.max_bonus(), "第三枚生命上限提高")
	check(BellHeart.waiting(int(BellHeart.all()[2].night) - 1).is_empty(), "撿過的不再出現")
	BellHeart.reset()
	BellHeart.from_dict(snap.bellhearts)
	check(BellHeart.count() == 2, "讀檔還原兩枚")
	BellHeart.from_dict(null)
	check(BellHeart.count() == 0, "舊存檔沒有這欄就是零枚")
	BellHeart.from_dict(["nope", ids[0], ids[0]])
	check(BellHeart.count() == 1, "壞掉、重複的 id 不算")
	var lunar_left := Hud.lunar_rect(0).position.x - 34.0 - 30.0
	check(Hud.bellheart_label_at().x + 80.0 < lunar_left, "鈴心字不碰月華字")
	BellHeart.got = saved_got


func _test_fall_hint() -> void:
	var k := Traversal.fall_hint(false, false)
	check(k.contains("長按") and k.contains("Space") and not k.contains("閃避"), "沒霧行：只教長按跳高")
	var km := Traversal.fall_hint(true, false)
	check(km.contains("Shift") and km.contains("閃避"), "有霧行：加空中閃避")
	var t := Traversal.fall_hint(true, true)
	check(not t.contains("Space") and not t.contains("Shift") and t.contains("閃避"), "觸控不寫鍵盤鍵名")
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	check(src.count("_fall_hint()") >= 3, "直線關卡掉坑和城市的坑都會提示")
func _test_boss_enrage() -> void:
	var boss := _awake_boss()
	var calm_slam := boss.windup_ms("slam", 2)
	boss.damage(180, 2000.0)
	boss.shell_intact = false
	var r: Dictionary = boss.damage(40, 2100.0)
	check(not boss.enraged and r.events.filter(func(e): return e.type == "enrage").is_empty(), "還沒到一半不狂怒（%d）" % boss.health)
	r = boss.damage(10, 2150.0)
	check(boss.enraged and not r.events.filter(func(e): return e.type == "enrage").is_empty(), "降到一半以下狂怒（%d）" % boss.health)
	r = boss.damage(10, 2160.0)
	check(r.events.filter(func(e): return e.type == "enrage").is_empty(), "狂怒只觸發一次")
	check(boss.windup_ms("slam", 2) < calm_slam and boss.windup_ms("slam", 2) >= Tuning.FEEL.minimum_telegraph_ms, "狂怒預警變短、不低於最短預警")
	var log: Array = []
	var t := 2200.0
	while t < 20000.0 and log.size() < 8:
		t += 16.0
		for e in boss.step(t):
			if e.type == "telegraph":
				check(float(e.duration_ms) >= Tuning.FEEL.minimum_telegraph_ms, "連斬也有預警")
				log.append(("again_" if e.get("followup", false) else "tele_") + String(e.attack))
			elif e.type == "strike":
				log.append("hit_" + String(e.attack))
	check(log.slice(0, 4) == ["tele_slam", "hit_slam", "again_slam", "hit_slam"], "震地連斬兩刀，得到 %s" % [log])
	check(log.size() > 4 and log[4] == "tele_mist_wave", "連斬只補一刀，接著照順序出下一招（%s）" % [log])
	check(not log.has("again_mist_wave") and not log.has("again_rockfall"), "遠程招不連斬")
	# 補刀預警時被完美格擋：不再補刀
	var b2 := _awake_boss()
	b2.damage(180, 2000.0)
	b2.shell_intact = false
	b2.damage(60, 2100.0)
	t = 2200.0
	var struck := false
	while t < 20000.0 and not struck:
		t += 16.0
		for e in b2.step(t):
			struck = struck or e.type == "strike"
	check(b2.followup == "slam", "第一刀後排好補刀")
	b2.parried(t, 800.0)
	var again := false
	var t_end := t + 3000.0
	while t < t_end:
		t += 16.0
		for e in b2.step(t):
			again = again or (e.type == "telegraph" and e.get("followup", false))
	check(not again, "被格擋就不補刀")


func _test_evebell() -> void:
	check(EveBell.here(6) and not EveBell.here(5) and not EveBell.here(0), "暮鐘只在第七夜")
	var proj := ArrowStory.load_project("res://data/story/arrow/evebell-ending.json")
	check(not proj.is_empty() and proj.has("resources") and proj.resources.has("scenes"), "Arrow 劇本讀得到（v3 專案格式）")
	var full := ArrowStory.play(proj, {"bellhearts": 3})
	var plain := ArrowStory.play(proj, {"bellhearts": 2})
	var none := ArrowStory.play(proj, {})
	check(full.size() == 1 and String(full[0].content).contains("鈴心"), "集滿三枚走鈴心結局")
	check(plain.size() == 1 and not String(plain[0].content).contains("鈴心") and plain == none, "不滿三枚、沒給值都走一般結局")
	var e := EveBell.ending(3, 3)
	check(e.title == "暮鐘已響" and e.score == "鈴心 3／3" and (e.body as Array).size() == 1, "結局卡標題、內文、鈴心數")
	Night.load_night(6)
	var k := NightLevel.EVEBELL_SCALE
	var w := float(FxArt.meta("evebell").w) * k
	var base := FxArt.anchor("evebell", "base_center") * k
	var left := EveBell.x() - base.x
	check(left + w <= Night.WIDTH and left >= 0.0, "暮鐘整座在世界裡")
	check(left - float(Night.def.boss_x) >= 200.0, "暮鐘離頭目夠遠（%.0f）" % (left - float(Night.def.boss_x)))
	check(FxArt.display_size("evebell", k).y > 250.0, "暮鐘比白貓高很多")
	Night.load_night(0)
