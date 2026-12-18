# Sprint 3 程式部：QA 缺陷修正（QA3-03／04／05／07／08／09／11）

- 分支：`claude/sprint3`；依據 `sprint3-qa-report.md`
- 程式 commit：`31cc02b`（主要修正）、`d1c0397`（測試變數名）、`d14bd40`（自動檢查按法）、`8560c29`（CI 時限）
- CI：GitHub Actions「Godot build」run **`50114863751`**（`8560c29`，success）
  - 邏輯測試 85 項通過、0 失敗
  - 第一夜 5400 格、`--resume-outro`、第二～七夜 4200 格：全部 `SMOKE_OK … finished true`
  - `DEATH_TRACE ok`（新欄位 `lock_presses 10`、`lock_leaks 0`、`unlock_shots 1`、`banner_left 0.0`）
  - `PAUSE_TRACE ok`（plain／dialogue／boss，opened 3、resumed 3）
  - 地形巡覽七夜 `SMOKE_OK`；`MENU_SHOTS_FOUND 12`；`CAT_POSES ok 22`
  - 中間失敗過的 run：`50110560296`（測試檔變數名打錯，Parse Error）、`50110964195`（`lock_presses 0`，自動檢查每格放開又按下不算剛按下）、`50111516906`（測試全過，截圖步驟在慢 runner 上跑到 15 分鐘時限被取消；時限改成 25 分鐘）
- 截圖：`/mnt/project-files/qianye/screens/sprint3-qafix/`（`qf-` 開頭，都是 run 50114863751 的原圖）

## 各缺陷怎麼修

### QA3-03 燈臺和頭目場地石柱重疊（第二、七夜）

燈臺要往左挪 ≥ 90 px 才離得開石柱，挪過去會撞到原本的設計規則（燈臺 ±80 沒有敵人巡邏、荊棘），所以連帶挪了幾樣東西（`data/nights.json`）：

| 夜 | 物件 | 原本 | 改成 | 理由 |
|---|---|---|---|---|
| 二 | 沙丘上的燈臺 | x 4580 | x 4490 | 和石柱隔 46.8 px |
| 二 | 沙殼草偶 | x 4350，home 4285–4415 | x 4305，home 4285–4325 | 巡邏不進燈臺 ±80；左邊是坑（4240），只能縮巡邏範圍 |
| 七 | 王座前的燈臺 | x 5400 | x 5290 | 和石柱隔 44.1 px |
| 七 | 荊棘 | x 5200（寬 90） | x 5085 | 燈臺 ±80 不能有荊棘；現在荊棘在棧板（5000–5160）下方 |
| 七 | 未眠衛士（第 4 隻） | x 5100，home 4940–5235 | x 5000，home 4940–5120 | 不生在荊棘上、巡邏不進燈臺 ±80 |
| 七 | 提燈蛾（第 3 隻） | x 5200 | x 5150 | 燈臺 ±80 不能有提燈蛾 |

- 測試：`_test_seven_nights_layout` 加「1b」：七夜每座燈臺（亮、暗兩張圖的寬度都算）和場地石柱（`NightLevel.pillar_x()`、`arena_pillar` 圖寬 × `PILLAR_SCALE`）間距 ≥ 40。其他七條規則照舊全過。
- 截圖：`qf-t2-fx_t_arena_rock_early.jpg`、`qf-t7-fx_t_arena_rock_early.jpg`（及 `_late`）：燈臺和石柱分開。
- **請設計部確認**：這是關卡位置，照規章應由設計部定；第七夜荊棘移到棧板下、第二夜草偶巡邏只剩 40 px，若不合意圖請給新座標。

### QA3-04 掉坑、深流沙擊退方向恆往右

- `main.gd` 兩處 `_hurt_player(fall_damage, …)` 的 `from_x` 改傳 `NAN`（沒有攻擊者）。
- `Player.knock_away(x, from_x)`：`from_x` 是 NAN 時回 0 → `hurt_v0 = 0`，只閃色、小跳、播受擊，不水平推，不會被推回缺口。
- 測試：`knock_away` 三種情況；`Player.hurt(10, NAN, …)` 後 `hurt_v0`、`velocity.x`、硬直中 `knock_vx` 都是 0，閃色照舊；原始碼裡掉坑、深流沙都用 NAN。

### QA3-05 重生前 350 ms 沒鎖星火、E 互動

- `PlayerDeath.actions_locked(dying, player_locked, rt)`；`main._actions_locked()`。
- 鎖住時：星火不發射、燈臺的兩個 E（點燈、燈臺台詞）不吃、墨線的 E 不吃、走到村民面前不開對話（解鎖後才開）。
- 測試：`actions_locked` 邊界（0、349、350 ms、倒下中、主角被鎖）；原始碼檢查四個地方都有接鎖。
- 實測：`--force-death` 第一次重生後，鎖住的 350 ms 內隔一格按一次星火和 E（能量、冷卻補滿）→ 沒有一發星火（`lock_leaks 0`，按了 10 次）；解鎖後朝左按一次 → 放得出去（`unlock_shots 1`，證明檢查真的按得到）。寫進 `death_trace_ok`。
- 沒做到的：E 點燈臺那一條沒有實測（自動試玩的重生點旁沒有燈臺），只有單元測試和原始碼檢查。

### QA3-07 暫停選單、操作說明沒有底

- M3 `menu_panel`／M4 `settings_panel` 還沒到時，暫停的每一頁（根頁、確認框看 M3；設定、操作說明看 M4）先鋪 `MenuArt.draw_pause_backdrop`：標題畫面同一張沙城夜景（`night3.jpg`）× 0.55（約 0.34／0.34／0.37），整張不透明，蓋住遊戲畫面和 HUD（HUD 在 layer 10、暫停在 layer 20）。新圖到了 `MenuScreen.needs_pause_backdrop` 回 false，就不畫這張。
- 沒有新增程式畫的幾何圖形（測試檢查選單兩個檔案沒有 `draw_rect／draw_line／…`）。
- 測試 `_test_menu_backing`：哪幾頁要鋪、顏色倍率 ≤ 0.4 且比標題畫面暗、低飽和（RGB 差 ≤ 0.06）、用不透明 jpg。
- 截圖：`qf-menu-menu_pause.jpg`、`qf-menu-menu_controls.jpg`、`qf-menu-menu_settings_pause.jpg`、`qf-menu-menu_pause_confirm.jpg`：字不再壓在貓、草人、血條上。
- 副作用：暫停時看不到遊戲畫面，`menu_pause`、`menu_pause_dialogue`、`menu_pause_boss` 三張截圖長得一樣（世界有沒有停住仍由 `PAUSE_TRACE` 檢查）。第一夜暫停也會看到沙城夜景。**請美術總監看過**；M3 到了會換掉。

### QA3-08 「新的旅程」確認框半透明、透出後面的字

- 暫代標題牌（對話框面板石板只有 0.87 不透明）在確認框時同一張圖疊 3 次（約 0.998 不透明），顏色就是原本石板色。
- 標題畫面的確認框打開時不畫選項列（「繼續旅程／新的旅程／設定…」），只留 0.35 的「千夜旅人」標題（在框上方，不重疊）。M3 到了恢復原本做法。
- 測試：疊 1 次 < 0.9、疊 3 次 ≥ 0.995；確認框範圍蓋住第一列（所以不能畫）；原始碼檢查。
- 截圖：`qf-menu-menu_confirm_new.jpg`：框內看不到「旅程」殘影。

### QA3-09 倒下 0.22、受擊第 0 格手掌碰到口鼻

- QA 寫的「下劈收招 0.22」對應姿勢表的 `down 0.22 recoil`（倒下的第一段後仰）。
- `cat-rig.json`：前手臂放平、手掌往前遠離臉。
  - `down` 0／0.22／0.42：`upperF` −40／−52／−50、`foreF` −20／−15／−14；後手臂也一起放下 `upperB −40`、`foreB 10`（原本藏在前手掌後面，前手移開後會露出來貼著鼻子）
  - `hurt` 0／0.2：`upperF` −45／−52、`foreF` −12／−15
  - `hurt_back` 0／0.2：`upperF −40`、`foreF −5`（QA 沒列，但量到手掌在下巴下方只差 11 原圖像素，一起修）
- 測試（`_test_lantern_size` 裡）：每個動作每 1/30 取樣，前手掌和頭的距離（8 原圖像素一格）`hurt／hurt_back／down` ≥ 8 格，其他動作 ≥ 4 格（原本最近的是 `fall` 4 格，手在下巴下方，沒有碰）。修前 `down` 3 格、`hurt` 4 格，修後 10、10、9 格。燈籠不碰頭、燈底離地、頭和燈籠角度、靴底貼地、`hurt` 第一格後仰都照舊通過。
- 截圖：`qf-cat-poses3.jpg`（hurt 0、hurt_back 0、down 0.22）、`qf-cat-poses4.jpg`（down 0.5、1）、`qf-cat-game_x2.jpg`。

### QA3-11 復活時「燈火熄了……」還在

- `PlayerDeath.BANNER_MS` 1300 → 700，`BANNER_FADE_MS 300`：700 ms 出現、1100 ms 起淡出、1400 ms 消失，重生（1500 ms）時已經不在。`Hud.show_banner` 加 `fade_ms`（其他橫幅不傳，照舊）。
- 保險：重生那一刻如果橫幅還是這句，立刻收起，並把當時的透明度記成 `DEATH_TRACE banner_left`（要 0）。
- 測試：`BANNER_AT + BANNER_MS ≤ DEATH_MS − 50`、`Hud.banner_alpha` 在重生時是 0、燈熄後 200 ms 還是 1。
- 截圖：`qf-d-fx_death_1200.jpg`（淡出中）、`qf-d-fx_respawn_300.jpg`、`qf-d-fx_respawn_1500.jpg`（沒有橫幅）。

## 其他改動

- `.github/workflows/godot.yml`：工作時限 15 → 25 分鐘（慢 runner 上截圖步驟要 13–14 分鐘）。

## 還沒修的

- QA3-01、02、06、10：等美術（面具裂開、各夜頭目倒下圖、跪地 B7、第七夜背景道具壓石柱——`qf-t7-fx_t_arena_rock_early.jpg` 還看得到拱門、王座在石柱後面）。
- QA3-12：等企劃（對話選項 250 ms 手感）。
- QA「請程式部補」的具名截圖（小怪預備／停頓／收招、頭目大招預警、燈臺前復活、掉坑後 200 ms、觸控測試、Web 換行）本輪沒做。
- 第二、七夜挪動的關卡位置待設計部確認；暫停暫代底待美術總監看過。

## 合併前修正（美術總監 `sprint3-art-review-qafix.md` A–D）

- 提交 `2f2761e`，CI run `50119401441` 成功：邏輯測試 86 組全過（含新的 `_test_menu_premerge`），七夜 SMOKE_OK finished true、讀檔接結尾 finished true、DEATH_TRACE ok、PAUSE_TRACE ok，沒有 SCRIPT ERROR。
- 截圖：`/mnt/project-files/qianye/screens/sprint3-premerge/pm-*.jpg`。

### 修了什麼

- **A 暫代標題牌都不透明**：`menu_screen.gd` 暫停根頁、確認框、設定、操作說明四處 `MenuArt.draw_plaque(..., a, true)`。`pm-menu-menu_settings_video.jpg`：從標題進設定，牌內不再透出月亮。
- **B 設定分頁置中**：`tab_center(i, count, y)` 依看得到的分頁數對 x 640 置中，Q／E 提示跟著第一、最後一頁走。三頁現在是 480／640／800（原本 400／560／720）；聲音頁打開時四頁仍是 400–880。點擊範圍（`hit_areas`）一起改。
- **C 確認框「取消」離框**：暫代確認框按鈕列 y 404 → 392。內文（含各夜各燈臺的回主選單句）都在高亮條上方，不重疊。`pm-menu-menu_confirm_new.jpg`、`pm-menu-menu_pause_confirm.jpg`：高亮條下緣離內框約 10 px。
- **D 設定頁高亮條不橫向放大**：`MenuArt.draw_highlight` 中段比原圖中段（512 px）寬時，改成同一段重複貼，每段不超過原圖（`highlight_mid_pieces`）。設定頁 960 寬：原本一段拉 1.52 倍，現在兩段各 390 px（0.76 倍，和高度的 0.75 一致）。其他畫面的高亮條中段都比原圖窄，照舊一段，畫面不變。
- 沒做：C 的暫停根頁選項列往下 16 px、E 月亮被標題牌咬一口（可選）、第二夜斷木樁在哪一層的確認。QA3-10（第七夜拱門壓石柱）沒有動。

### 補拍（美術總監待補 1、2）

- 地形巡禮多兩站（`main.gd` `_tour_stops`）：
  - `thorns`：最靠近頭目場的那排荊棘，強制畫成伸出（`NightLevel.force_thorns_out`，只有這一站）；第七夜就是棧板下 x 5085 那排，鏡頭對準這排中心 x 5130。
  - `arena_lamp_lit`：鎖場時把頭目場左邊最近的燈臺點亮，點亮後約 0.5 秒拍（燈臺沒有漸亮，0.5 和 0.6 秒畫面一樣）；下一站熄掉，石門的截圖和以前一樣。
  - CI 巡禮 380 → 480 格（最多 11 站 × 40 格）。
- 量測（灰階平均、≥240 的比例）：
  - 第二夜點燈 65.7、0.11%（未點 63.5、0.08%）
  - 第七夜點燈 57.3、0.08%（未點 55.0、0.014%）
  - 第七夜荊棘 49.1、0.01%
  - 光沒有過亮；燈臺的光、石柱、貓提燈沒有疊成一團亮。
- 看到的（給美術總監判斷）：
  - `pm-t7-fx_t_thorns.jpg`：棧板（y≈425）沒有蓋到荊棘，但荊棘又細又暗，和背景的王座、雜物混在一起，不容易看出是危險。
  - 這一格未眠衛士剛好站在荊棘上面。它會走動，只是這一格。
  - 主角這一站被安全位置移到畫面外。
  - `pm-t2-fx_t_arena_lamp_lit.jpg`、`pm-t7-fx_t_arena_lamp_lit.jpg`：燈臺亮的燈籠在貓旁邊，石柱沒有被照亮過頭。

### 改了哪些檔案

- `godot/scripts/ui/menu_screen.gd`、`menu_art.gd`
- `godot/scripts/main.gd`、`godot/scripts/level/night_level.gd`
- `godot/tests/run_tests.gd`
- `.github/workflows/godot.yml`
- `docs/studio/handoffs/sprint3-art-review-qafix.md`（美術總監審核，一起提交）
