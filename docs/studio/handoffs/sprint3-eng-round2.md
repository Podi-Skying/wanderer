# Sprint 3 程式部第二輪交接單（#33、#34、#35：A1–A7）

- 分支：`claude/sprint3`（接在第一輪 `1560f31` 之後）
- 依據：`docs/studio/handoffs/sprint3-art-death-anim.md` 第二節 A 類 A1–A7；小怪攻擊建在第一輪 `sprint3-eng-round1.md` 的節奏上，沒有退回。
- 交給：美術總監（第 4 節的差異、第 5 節截圖要再看一次）、QA、技術美術（第 6 節 B 圖接口）。
- 範圍：只改程式。沒有動美術圖檔、`godot/data/` 的關卡數值和傷害數值、主角和 HUD 的程式。

## CI

| run id | commit | 結果 |
|---|---|---|
| 50067558547 | `4a95f0e` | 全過：邏輯測試「通過 70 項，失敗 0 項」（第一輪 65 項＋新 5 項）；第一夜 SMOKE_OK、讀檔接結尾 `finished true`；第二到第七夜 SMOKE_OK 都 `finished true`；沒有 SCRIPT ERROR、Parse Error（log 裡的字型、ALSA 錯誤上一輪就有，CI 機器沒有音效卡） |

截圖新增 `fx_doll_strike`（草偶出手 80–200 ms）、`fx_doll`（草偶死後 320 ms）、`fx_boss_600`、`fx_boss_1500`、`fx_boss_1800`（頭目被打倒後 0.6／1.5／1.8 秒）。第一夜截圖那一跑從 900 幀加到 1200 幀，不然頭目倒下 1.8 秒拍不到；截圖模式下自動駕駛會在 240 幀後把最近一隻草偶打倒一次，不然第一夜截圖一隻草偶都不會死（上一輪 `dolls_down 0`）。這只在 `--shot-dir` 模式生效，不影響一般跑和七夜冒煙測試。

## 1. 每一項改了什麼

### A1 頭目倒下：換姿勢＋落地重量（`enemy_fx.gd` `boss_fall()`、`stone_gate.gd` `_tick_fall()`）
- 拿掉旋轉、壓扁、斜抬（刪掉 `tilt_lift`、`_draw_fall`、被打倒時的整片 `#909492` 灰）。整個倒下過程 `rot = 0`、`sx = sy = 1`。
- 時間軸（遊戲時間）：0–120 ms 定住＋心核爆光（另外加真實時間 hitstop 120 ms）；120–450 ms 晃 6 px（約 18 Hz，越來越小）；450 ms 換 `pose_5`，同時抬 28 px；450–560 ms ease-in 落地；560 ms 砸地：hitstop 60 ms、鏡頭震 8 px／250 ms、灰塵、碎石第一波；560–700 ms 小彈 4 px 收住；450–1300 ms ease-in-out 轉冷灰（`BOSS_FALL_GREY`）；心核 0.6 秒內熄滅。
- 鏡頭震是 `Camera2D.offset`，由 `stone_gate` 發 `fall_impact(hitstop_ms, shake_px, shake_ms)` 給 `main.gd`，`EnemyFx.camera_shake()` 算位移。
- 第二到第七夜頭目只有單張圖：不換姿勢、不抬起，只晃、轉灰、砸地震動、灰塵、碎石（見第 4 節）。

### A2 頭目碎石（`enemy_fx.gd` `boss_pieces()`、`piece_state()`；`stone_gate.gd` `_draw_front()`）
- 不再用整張碎石圖，從 `rock_chips` 圖裁六顆單石（R1–R6），用 `FxArt.draw_region()` 一顆一顆畫，縮放 0.25–0.42，從不放大。
- 第一波 6 顆在 560 ms 從兩腳往外噴；第二波 4 顆在 900 ms 起從拱門高度往下掉。每顆落地彈一次（速度 ×-0.25、旋轉 ×0.3）就停，躺 500 ms、淡出 300 ms。沒有滑行、沒有拖影。
- 碎石和灰塵畫在新的前景層（`front_layer`，在守像前面），第二波才不會被身體擋住。

### A3 頭目落地灰塵（`enemy_fx.gd` `boss_dust()`）
- 560–1260 ms 兩側各一團 `impact_dust`，0.42 → 0.55 倍往外散、淡出；第二波碎石落地時中央再一團 0.3 倍、500 ms。

### A4 草偶死亡：拿掉整張面具和木板式倒地（`enemy_fx.gd` `doll_death()`、`doll_pieces()`；`straw_doll.gd`）
- 拿掉整張面具貼圖、整隻往後倒的旋轉和壓扁。現在：0–90 ms 定住；之後換走路第 3 格，往被打的方向退 10 px（ease-out 90–220 ms）、身體最多傾 0.12 弧度（旋轉中心在腳底，不會斜切）；220–420 ms 淡出。比例全程 1:1。
- 碎片：120 ms 面具碎片 S1 從頭部往後上方飛（重力 1100、轉）；240 ms 稻草 S2–S6 從身體中心散開，左右飄、落地不彈、躺 400 ms 淡出 250 ms。腳邊 300–700 ms 一團灰塵。
- 碎片都從 `straw_scraps` 圖裁出（緊框），用 `draw_region` 畫。

### A5 其他夜的小怪不噴稻草面具（`StrawDoll.sheds_straw()`）
- 只有用草偶圖（`straw-doll-walk`）的小怪噴面具和稻草；第二到第七夜的小怪死亡改成一顆 `hit_spark`（0.22 倍、120 ms）＋腳邊灰塵，身體照 A4 退、傾、淡出。截圖 `n2`–`n7-fx_doll` 確認沒有稻草。

### A6 草偶攻擊：借走路格（`enemy_rhythm.gd`、`straw_doll.gd`、`tuning.gd`）
- 保留第一輪的預備分段（coil 120–250 ms 往後縮＋hold ≈350 ms 停住）和白閃 0.22，hold 最後 100 ms 抖 1.5 px。
- 預備、停住用走路第 3 格（收腳）；出手 0–220 ms 換第 4 格（跨步），前傾 0.22，身體 70 ms ease-out 追上前衝位置（判定位置照舊一出手就到，畫面是殘留的位移收回，不會滑）；收招 230 ms 垂肩（前傾 0.22 → 0.12）；之後回正到 `recover_ms`（650 ms）。
- `Tuning.FEEL`：`enemy_strike_ms` 120 → 220、`enemy_settle_ms` 300 → 230，新增 `enemy_lunge_ms` 70、`enemy_hold_shake_ms` 100、`enemy_hold_shake_px` 1.5。傷害、出手時間、`windup_ms` 都沒動。

### A7 受擊和攻擊不疊在一起變形（`StrawDoll.blend()`、`StoneGate.body_scale()`）
- 受擊優先；兩邊的縮放疊起來最多 ±6%（`EnemyFx.SQUASH_LIMIT`），而且 x、y 一起限制，不會一邊扁一邊高。

## 2. 改了哪些檔
- `godot/scripts/systems/enemy_fx.gd`（重寫：倒下時間軸、碎石、草偶死亡、碎片、灰塵、鏡頭震）
- `godot/scripts/systems/enemy_rhythm.gd`（重寫：coil／hold／strike／settle／return 五段與姿勢）
- `godot/scripts/systems/fx_art.gd`（新增 `draw_region()`、`pieces()`）
- `godot/scripts/enemies/straw_doll.gd`、`godot/scripts/boss/stone_gate.gd`、`godot/scripts/main.gd`、`godot/scripts/data/tuning.gd`
- `godot/tests/run_tests.gd`
- `.github/workflows/godot.yml`（第一夜截圖 1200 幀）、`.github/scripts/shots_montage.py`（輸出 `fx_*.png`）

## 3. 測試
- 改掉鎖舊效果的斷言：`_test_enemy_fx`（草偶死亡不再有 `rot`、不下沉、`sx = sy = 1`、傾斜 ≤ 0.15；頭目 0–120 ms 不晃、300 ms 有晃、灰化最低 0.72）、`_test_art_director_fixes`（所有模式 `rot = 0`、`sx = sy`、`lift ≥ 0`；原始碼不能再有 `tilt_lift`）、`_test_enemy_attack_rhythm`（settle、return 的新時間點）。
- 新增：
  - `_test_boss_fall_timeline`：每 10 ms 檢查不旋轉、不壓扁；450 ms 換 `pose_5`；560 ms 落地與 hitstop／震動事件只觸發一次；單張圖頭目不換姿勢、不抬。
  - `_test_boss_debris`：碎石數量、兩波時間、落地只彈一次、停住後位置不變（沒有滑行）、最後淡到 0。
  - `_test_doll_death_pieces`：面具碎片 120 ms 出現並往上飛、稻草不彈、全部在 `DOLL_DEATH_MS` 內消失；只有草偶圖會掉稻草。
  - `_test_attack_frames_and_squash`：各段用的格、出手 70 ms 追上、受擊＋攻擊疊加不超過 ±6%。
  - `_test_new_art_hooks`：B 圖不存在時走現有圖；`fall.json` 欄位檢查；`fx.json` 碎片框讀法。

## 4. 和美術文件不一樣的地方（請美術總監確認）
1. **頓幀是真實時間**：hitstop 會凍住遊戲時鐘，所以文件的 0–120 ms（頭目）、0–90 ms（草偶）保留在遊戲時間，再加上 hitstop。頭目被打倒那一下實際停約 0.24 秒。覺得太長可以把 `BOSS_DEFEAT_HITSTOP_MS` 降到 60。
2. **第二波碎石比文件晚落地**：從拱門高度（0.9 倍身高）以重力 1400 掉下來約 1.6–1.7 秒才著地，不是文件寫的約 1050 ms。中央灰塵跟著放在實際落地時間。要提早就得把起點降低或重力加大，會看起來像飄或像被丟下來，所以先照物理。
3. **草偶死亡總長 2000 ms**（文件 1100）：稻草要落地、躺 400 ms、淡出 250 ms，最大的草偶（1.4 倍）最慢約 1.83 秒。身體本身 420 ms 就淡完，畫面上只剩碎片在落。
4. **A6 出手時的地面提示沒有恢復**：第一輪導演決定（#35）小怪不放 `ground_warn`，所以這輪只做動作。預備也沒改成文件的 60%／40%，沿用第一輪的 coil 120–250 ms＋hold ≈350 ms（效果相同：先縮、再停住、最後抖）。
5. **第二到第七夜頭目也噴石頭碎片**：這些頭目沒有倒下姿勢圖，目前一律用石頭碎片＋灰塵。駝鈴之主、瑪菈這類不是石頭的頭目噴石頭不太對，請美術決定要不要每夜一套碎片圖，或者非石頭頭目只留灰塵。
6. **面具碎片 S1 是米白帶紅**：照文件裁的框，和草偶身上灰色的面具顏色不完全一樣，沒有調色。現有圖裡草偶死亡時身上的面具還在（走路格本來就畫著），只是頭上飛出一塊碎片，「面具破掉」的感覺比較弱；要真正破掉得等 B3（死亡格不畫面具）＋B4（面具兩半）。
7. **碎石框比文件的框緊**：文件的 R1 下緣切到 5 px、R2 左上切到石頭，我改用每顆石頭實際輪廓外加 3 px（數值在 `ROCK_PIECES`）。R1 最下面兩列帶到一點旁邊石頭的邊，縮到 0.42 倍後看不出來。
8. 走路第 3、7 格頭頂貼到格子邊（美術文件 P3 提過），是圖的問題，程式沒處理。

## 5. 截圖檢查（run 50067558547）
- `fx_boss_600`：守像換成跪姿 `pose_5`，沒有斜切、沒有壓扁；兩腳邊灰塵和往外飛的小石頭，石頭是單顆、沒有拖影。
- `fx_boss_1500`、`fx_boss_1800`：跪姿穩住、偏冷灰；地上躺著幾顆碎石，沒有滑動痕跡。灰化偏淡，美術覺得不夠可以把 `BOSS_FALL_GREY` 調深。
- `fx_doll`（死後 320 ms）：草偶直立微傾、比例正常、正在淡出；頭頂有面具碎片、胸口有稻草束、腳邊灰塵。如第 4 節第 6 點，面具破掉的效果靠一塊碎片，比較不明顯。
- `fx_doll_strike`：出手格（走路第 4 格）前傾，整隻完整，沒有斜切、壓扁、殘影。
- `n2`–`n7-fx_doll`：其他夜的小怪死亡沒有稻草、面具。`n2`、`n4-fx_boss_*`：單張圖頭目直立、轉灰、有灰塵。

## 6. B 類新圖接口（技術美術照美術文件「切圖規格」放檔就會自動接上，不用改程式）
- **B1、B2 頭目倒下**：放 `godot/assets/bosses/night1-fall/fall_1.png`–`fall_4.png`＋`fall.json`（欄位和 `night1-cast/poses.json` 一樣：每格 `w`、`h`、`base_x`、`base_y`）。四格都在且欄位齊全時（`StoneGate.has_fall_frames()`）自動切到新時間表：100 ms `fall_1`（後退 12 px、晃 4 px）、450 ms `fall_2`（抬起落地）、950 ms `fall_3`（第二波碎石 5 顆）、1250 ms `fall_4`（中央灰塵 0.45 倍、鏡頭震 4 px／180 ms）。缺任何一格就退回 `pose_5`。
- **B3 草偶死亡**：`godot/assets/enemies/straw-doll-death.png`＋`.json`（`frames`、`w`、`h`、`base_y`、`foot_x`）。有這張就用 death_1／2／3 三格，淡出改到 880–1180 ms。
- **B4 面具碎片**：在 `fx.json` 加 `doll_pieces`，`pieces` 是 `[{"box": [x, y, w, h], "kind": "mask_front"}, …]` 列表；`kind` 開頭是 `mask` 的從頭部噴，其他從身體中心噴，230 ms 開始。有 B3 才會用 B4，沒有就繼續用現有 `straw_scraps` 裁的碎片。
- **B5 草偶攻擊**：`godot/assets/enemies/straw-doll-attack.png`＋`.json`（同上格式）。有這張就預備用 attack_1、出手 attack_2、收招 attack_3，收招最後 150 ms 換回走路第 0 格。
- **B6 鐮刀刀光**：`fx.json` 加 `sickle_slash`（三格等寬橫排、`mode: "glow"`、`hot_spot`），出手 0–50／50–130／130–220 ms 各一格，畫在相加混色層。目前位置是朝向 ×40 px、身高 0.45 處，縮放 0.35（`SLASH_SCALE`），圖進來後要再對一次。
- `fx.json` 的 `rock_chips` 也可以加 `pieces` 框列表（`FxArt.pieces()` 已經能讀），但目前 `stone_gate.gd` 還是用程式裡的 `ROCK_PIECES`；要改成讀 json 是一行的事，等美術確認框再改。

## 7. 還沒做／要別人決定的
- 第 4 節 1、2、5、6 點請美術總監決定。
- B1–B6 新圖等美術部產出；進來後需要再跑一次 CI 看截圖對位（特別是 B6 刀光位置）。
- 沒有本機 Godot，手感（震動強度、頓幀長度）只能從截圖和數值判斷，請 QA 實機玩第一夜確認。
