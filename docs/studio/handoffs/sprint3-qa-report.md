# Sprint 3 QA 驗收報告

- 分支：`claude/sprint3`，HEAD `a7c70cc`（只有交接文件）；最後一個程式 commit `c9b8b0a`
- 依據：GitHub Actions「Godot build」run `50102184049`（`c9b8b0a`，success）。`a7c70cc` 只動 docs，工作流程只在 `godot/**` 變動時跑，所以這次 run 就是最新可用的結果。
- 方法：先獨立看截圖、log、程式碼與測試，判定完之後才讀 `sprint3-eng-round1/round2/round3a/round3b/cat/menu.md` 比對。本機沒有 Godot，沒有實際手玩。
- 截圖：本輪看過的關鍵截圖已存到 `/mnt/project-files/qianye/screens/sprint3-qa/`（`qa-` 開頭是 CI 原圖，`qa-comp-` 開頭是 QA 自己拼的對照圖）。
- 不改程式、不 commit、不開 PR。

## 一句話結論

**有條件通過**：沒有 P0／P1；九項中 4 項通過、5 項有條件通過、0 項不通過。剩下的是視覺和打磨問題（P2 一件、P3 多件），加上美術總監尚未審過選單與新圖（DoD 未滿足）。可以交給遊戲總監試玩；正式合併上線要等美術審過並補齊下面列的截圖。

## CI 結果摘要

| 檢查 | 結果 |
|---|---|
| 邏輯測試 `tests/run_tests.gd` | 84 passed / 0 failed |
| 標題 `--menu-shot=title` | `TITLE_READY` options `["new","settings","credits"]`（CI 無存檔，所以沒有「繼續」，正確） |
| 從標題進遊戲 `--via-title` | `TITLE_CHOSEN new`，`SMOKE_OK` |
| 暫停 `--pause-check` | `PAUSE_TRACE ok`：plain／dialogue／boss 三種情境都 ok，opened 3、resumed 3 |
| 第一夜 5400 格、`--resume-outro` | `SMOKE_OK finished true` |
| 死亡 `--force-death` | `DEATH_TRACE ok`：deaths 2、respawns 2、guard_blocked 150、hurt_after_guard 5、空中死亡 ok、頭目重建 dormant |
| 第二～七夜 4200 格 | 全部 `SMOKE_OK finished true` |
| 地形巡覽第一～七夜 | 全部 `SMOKE_OK` |
| 損壞設定檔測試 | log 有預期的 `ConfigFile parse error at user://test_settings.cfg`，測試通過（讀回預設值） |

## 各項判定

### 1. 對話選項不自動跳、長句換行：通過

- 根因已修：`dialogue_box.gd` 的確認鍵只剩 interact／attack／ui_accept 與 Space／Enter，jump（W／↑）不再算確認；選項上下到頭會停住，不循環；選項出現 250 ms 內（`CHOICE_GUARD_MS`，第 70 行）確認鍵和數字鍵都不算；按鍵改成邊緣觸發。
- 換行：逐字換行，有避頭尾和英數字不拆。測試「最長台詞 37 字 → 2 行」通過。`qa-dialogue.jpg`、`qa-r1-dialogue.jpg` 兩行都在框內；總監 kai-1217 的超框問題已經看不到。
- 風險（P3）：一直連按 E／Space 的人，過了 250 ms 還是會選到第一個選項。這符合 #31 的驗收（只有確認鍵會選），但 250 ms 偏短，建議試玩時確認手感。

### 2. 小怪攻擊節奏、頭目預警：有條件通過

- 程式：小怪的地面範圍提示已移除（`enemy_rhythm.gd`、`straw_doll.gd` 沒有 ground_warn），節奏是 coil→hold→strike→settle→return；地面預警只留在頭目（`stone_gate.gd`）和燈臺呼吸光（`night_level.gd:259`，不是攻擊提示）。測試有涵蓋「頭目大招預警還在」。
- 畫面：`qa-fx_doll_strike.jpg`、`qa-n3-fx_doll_strike.jpg` 出手那格地面沒有範圍；七夜 `fx_doll_strike` 都一樣。
- 條件：CI 沒有單獨輸出「預備／停頓／收招」三格和頭目預警的具名截圖（`doll_warn`、`boss_<attack>` 只存在 f_XXXX 流水格，沒有上傳），截圖不夠判斷「預備→出手→收招」看起來自不自然。請程式部補（見「請程式部補」）。

### 3. 頭目倒下、小怪死亡：有條件通過

- 第一夜石門守像：`qa-fx_boss_600/1500/1800.jpg` 是跪倒（pose_5），旋轉 0、等比例縮放，沒有斜切、壓扁、橫滑；碎石是一顆一顆的。#33 的問題已經看不到。
- 第二～七夜頭目：只有一張圖（`FALL_SINGLE`，`stone_gate.gd:72`），倒下時站著不動，只有震動、變灰、灰塵和碎石（`qa-comp-n2_boss_strip.jpg`、`qa-comp-n4_boss_strip.jpg`）。沒有斜切、壓扁、拖影，所以不違反要求，但「倒下」讀不出來；而且非石頭的頭目也噴碎石。
- 小怪死亡：`qa-fx_doll.jpg`、`qa-comp-doll_zoom.jpg`：半透明後仰、稻草片，面具裂痕只有一片碎片，幾乎看不出「裂開」（#34 只算部分達成）。
- 其他夜：`qa-n3-fx_doll.jpg`、`n4-fx_doll` 沒有稻草，`sheds_straw()` 只對稻草人圖生效，通過。

### 4. 主角死亡與復活：有條件通過

- 流程：死亡 1500 ms，545 ms 跪、700 ms 燈熄並出現「燈火熄了……」，900–1400 ms 化成星砂（`qa-d-fx_death_600.jpg`、`qa-d-fx_death_1200.jpg`、`qa-comp-death_zoom.jpg`）。燈熄、變暗、星砂粒都看得到。
- 無敵 3 秒：所有傷害都走 `main.gd:1045 _hurt_player()`，先過 `player_damage_blocked()`（倒下中或復活後 3000 ms 內一律擋），`player.gd:245` 再擋一次。敵人攻擊、碰撞、頭目訊號、荊棘、飛蛾、掉坑、深流沙都經過這裡，pit 和流沙雖然帶 `ignore_invulnerable=true`，仍然會被復活保護擋下。`DEATH_TRACE guard_blocked 150 / hurt_after_guard 5` 佐證。計時用遊戲時鐘，暫停時不會消耗無敵時間。通過。
- 350 ms 鎖輸入：移動、跳、衝刺、攻擊、舉燈在 `player.physics_step` 被鎖。但**星火（`main.gd:519`）和 E 互動（燈臺、對話、墨線，`main.gd:861` 一帶）沒有經過這個鎖**，見缺陷 QA3-05。
- 條件：
  - 跪地在遊戲比例下讀起來像蹲（貓只矮約 8%），程式部也承認頭只低約 6 px，等美術 B7。
  - 復活截圖是在第一夜起點（還沒點燈臺）拍的，看不到「在燈臺前聚回來」；沒有頭目戰中死亡後復活的截圖。
  - `qa-d-fx_respawn_300.jpg` 復活 300 ms 時「燈火熄了……」橫幅還在。

### 5. HUD：通過

- 血條（紅）和能量（金色分段）在同一個框（`qa-hud.jpg`），總監 kai-1218-hud-bars 的兩個框問題已修。
- 徽章 1／2／4／6 個時都排在框下、不亂；第七夜 6 個（`qa-n7-hud.jpg`、`qa-comp-n7_hudzoom.jpg`）不和右上設定齒輪（`GEAR_RECT 1204,22,48,48`）重疊。測試有涵蓋。
- 星辰護符只在有性格群組時畫（設計如此）。

### 6. 白貓骨架：通過（附 P3 備註）

- `qa-cat-poses1～4.jpg`、`qa-cat-game_x2.jpg`、`qa-comp-cat_face.jpg`：兜帽包住頭、四肢和靴子接上、靴子貼地；放大後的提燈不擋臉、不拖地。總監 kai-1218-cat-rig 的問題看不到了。
- 備註（P3）：下劈收招 0.22 和受擊第 0 格，手掌碰到口鼻尖（程式部交接寫「不碰」，見比對）。裙擺硬、袖子是已知 A 類限制。

### 7. 主選單／暫停／設定：有條件通過

- 標題是入口；有存檔時「繼續」＋「新的旅程」，覆蓋前確認、預設停在「取消」（`qa-menu-menu_confirm_new.jpg`）；存檔損壞時隱藏「繼續」。
- 設定分頁「畫面／文字／操作」（聲音頁隱藏），存讀與損壞檔處理有測試；暫停時 `get_tree().paused`，世界停住（`PAUSE_TRACE ok`，包括對話中、頭目戰中）；回主選單走 `MenuFlow.reload_saved()`，從燈臺存檔點繼續。
- 鍵盤：有測試。觸控：只靠滑鼠模擬（`InputEventScreenTouch` 只設定 device），按鈕熱區 380×76、240×76、76×68、880×68、180×56，都大於 44 px，夠大；但沒有任何自動化觸控測試，遊戲內也沒有觸控操作鈕。
- 條件：
  - 暫停選單和「操作說明」表格直接疊在遊戲畫面上，沒有底板，字和貓、草人、草人血條重疊（`qa-menu-menu_pause.jpg`、`qa-menu-menu_controls.jpg`、`qa-comp-menu_grid.jpg`）。原因是選單美術 M1–M8 還沒生成（`menu_panel` 不存在就不畫框）。
  - 「新的旅程」確認框半透明，標題選單的「旅程」字透出來（`qa-menu-menu_confirm_new.jpg`）。
  - 美術總監還沒審選單（DoD）。

### 8. 地形與門新圖：有條件通過

- 第二、三、五、六夜新門看得到（`qa-t3-fx_t_gate.jpg`、`qa-t5-fx_t_gate.jpg`、`qa-t6-fx_t_gate.jpg`、`qa-comp-gate_grid.jpg`）；第一、四、七夜沿用石門（10 市集門、13 宮殿門美術退件）。
- 點亮後的光很淡，沒有過曝（`qa-t2-fx_t_gate_lit.jpg`）；放大看沒有灰邊（`qa-comp-gate_edge.jpg`）。
- 重疊：第二夜、第七夜燈臺和頭目場地左側石柱重疊（`qa-t7-fx_t_arena_rock_early.jpg`、`qa-t2-fx_t_arena_rock_early.jpg`、`qa-comp-arena_grid.jpg`），見 QA3-03。第七夜背景拱門／王座道具也壓到石柱；第七夜水池左岸和巡邏敵人（程式部已記，待設計）。

### 9. 回歸：通過

- 七夜都 `finished true`；存讀檔、每夜能力取得有測試，徽章數量對得上。

## 缺陷清單

格式：嚴重度｜檔案:行號或截圖｜問題｜重現步驟｜預期｜實際｜建議負責部門

**P0：無。P1：無。**

### P2

- **QA3-01**｜P2｜`qa-fx_doll.jpg`、`qa-comp-doll_zoom.jpg`；`enemy_fx.gd`（小怪死亡）｜小怪面具「裂開」讀不出來（#34 未完全達成）｜第一夜打倒任一草人，看死亡約 150–320 ms｜面具明顯裂成兩半以上再掉落｜只有一小片碎片，整體像淡出後仰｜美術部（B3／B4 裂面具圖）→ 程式部接入

### P3

- **QA3-02**｜P3｜`qa-comp-n2_boss_strip.jpg`、`qa-comp-n4_boss_strip.jpg`；`stone_gate.gd:72`、`:495`｜第二～七夜頭目「倒下」時站著不動，非石頭頭目也噴碎石｜第二～七夜打倒頭目｜看得出倒下，碎片符合材質｜只震動、變灰、出灰塵和碎石｜美術部（各夜倒下圖）、程式部（碎片依材質）
- **QA3-03**｜P3｜`qa-t7-fx_t_arena_rock_early.jpg`、`qa-t2-fx_t_arena_rock_early.jpg`；`night_level.gd:182`、`:192`；`data/nights.json` 燈臺 x｜燈臺和場地石柱重疊（第二夜燈臺 4580／場地 4720，第七夜 5400／5520；石柱可見範圍約 ARENA_LEFT−120～+10）｜第二或第七夜進頭目場地，鎖場後往左看｜燈臺和石柱間距 ≥40 px｜燈臺貼著或壓在石柱上｜關卡設計（挪燈臺）＋程式部（重疊測試加入燈臺對石柱）
- **QA3-04**｜P3｜`player.gd:258`；`main.gd:507`、`main.gd:1756`｜掉坑和深流沙的擊退方向永遠往右（`from_x` 等於自己的 x，`away` 恆為 1.0）｜在缺口在右邊的坑掉下去｜被推離缺口或不擊退｜回到離邊緣 70 px 處後被往右推約 60 px，推向缺口（70>60 所以不會再掉，屬推測，未實機驗證）｜程式部（pit／流沙改 `knockback=false` 或用缺口方向）
- **QA3-05**｜P3｜`main.gd:519`（星火）、`main.gd:861` 一帶（E 互動：燈臺、對話、墨線）｜復活前 350 ms 鎖輸入沒有涵蓋星火和 E 互動｜死亡時一直按住／連按星火或 E，復活瞬間｜350 ms 內所有操作無效｜移動攻擊被鎖，星火、E 仍會觸發（程式碼判讀，CI 沒有這個情境）｜程式部（在 `_update_world` 的星火與互動判斷加 `PlayerDeath.input_locked`）
- **QA3-06**｜P3｜`qa-d-fx_death_600.jpg`、`qa-comp-death_zoom.jpg`｜死亡跪地在遊戲比例下像蹲｜任一夜被打死｜一看就是跪倒｜身高只低約 8%｜美術部（B7）
- **QA3-07**｜P3｜`qa-menu-menu_pause.jpg`、`qa-menu-menu_controls.jpg`；`menu_screen.gd:785–791`｜暫停選單與操作說明沒有底板，字壓在角色和血條上｜關卡中有敵人時按 Esc，再進「操作說明」｜有底板或背景足夠暗、字清楚｜字和貓、草人、草人血條重疊｜美術部（M3 選單底板）；程式部可先把無底板時的變暗加深
- **QA3-08**｜P3｜`qa-menu-menu_confirm_new.jpg`｜「新的旅程」覆蓋確認框半透明，後面的標題選單字透出來｜有存檔時在標題選「新的旅程」｜確認框不透出後面的字｜看得到「旅程」殘影｜美術部（menu_panel）／程式部（無圖時底色不透明）
- **QA3-09**｜P3｜`qa-cat-poses*.jpg`、`qa-comp-cat_face.jpg`｜下劈收招 0.22、受擊第 0 格手掌碰到口鼻尖｜看骨架姿勢表｜手不碰臉｜碰到｜程式部（骨架角度）
- **QA3-10**｜P3｜第七夜背景（`qa-comp-arena_grid.jpg`）｜背景拱門、王座道具和場地石柱重疊｜第七夜頭目場地鎖場｜背景道具不壓石柱｜重疊｜美術部／關卡設計

### P4

- **QA3-11**｜P4｜`qa-d-fx_respawn_300.jpg`；`main.gd:1261`、`player_death.gd` BANNER_MS｜復活後 300 ms「燈火熄了……」橫幅還在｜被打死後看復活｜復活時橫幅已淡出｜仍顯示｜程式部
- **QA3-12**｜P4｜`dialogue_box.gd:70`｜連按確認鍵超過 250 ms 仍會選到第一個選項｜對話中連按 E／Space 進入選項｜手感待總監判定｜250 ms 後第一下就選定｜企劃（手感）／程式部

## 和程式部交接單比對（說了但沒做到／沒說的）

- 「七夜 SMOKE_OK finished true」「84 測試全過」「暫停世界停住」「無敵 3 秒擋所有來源」：屬實。
- `sprint3-eng-cat.md` 寫手掌「不碰」臉：截圖上下劈收招 0.22、受擊第 0 格有碰到口鼻尖（QA3-09）。
- 「前 350 ms 鎖輸入」：交接寫成全部輸入，實際只鎖 `physics_step` 內的動作，星火、E 互動沒鎖（QA3-05）。
- 燈臺和場地石柱重疊（QA3-03）：交接沒有提到，重疊測試也沒涵蓋燈臺對石柱。
- 掉坑擊退方向（QA3-04）：round3a 自己記了，還沒修。
- 面具裂開偏弱、跪地讀不出、非石頭頭目噴碎石、第七夜水池：交接都有自己承認，等美術。
- 交接寫「頭目大招預警還在」：測試有，但沒有具名截圖可看。

## 請程式部補（截圖不夠判斷的）

1. 小怪「預備（coil）／停頓（hold）／出手／收招（settle）」各一張具名截圖，至少第一、三、七夜。
2. 小怪死亡約 150 ms（面具碎片最明顯那格）具名截圖。
3. 頭目每種大招的預警具名截圖（`boss_<attack>` 上傳成單張）。
4. 點亮第二座燈臺後死亡、在燈臺前復活的 300／1500 ms 截圖；頭目戰中死亡後復活截圖。
5. 掉坑（缺口在右）回來後 200 ms 的截圖，確認擊退方向。
6. 觸控：一個用 `InputEventScreenTouch` 點標題、設定、暫停的自動測試。
7. Web 匯出版的中文換行（長句）實際截圖。

## 建議新增的回歸測試

- 重疊測試加入「燈臺 x 和場地石柱可見範圍間距 ≥40 px」，七夜都跑。
- 掉坑／深流沙受傷後，不會被推向缺口。
- 復活後 350 ms 內按星火、E：不發射、不互動。
- 對話：連按確認鍵進入選項，250 ms 內不選；選項上下到頭不循環（已有，保留）。

## 未測風險

- 沒有實機手玩：打擊頓幀、震動、鎖輸入的手感都沒驗。
- Web 匯出版、真實觸控裝置沒有測。
- 聲音頁隱藏，音效／音樂未驗收。
- 存檔是直接覆寫（非原子寫入），寫到一半關掉可能留下壞檔；壞檔時會隱藏「繼續」，不會當機，但進度會沒了。
- 選單美術 M1–M8、各夜頭目倒下圖、B3／B4／B7 尚未交件，美術總監還沒審（DoD 未滿足）。

## 能不能合併上線

QA 判定有條件通過（P0／P1 為 0）。建議先給遊戲總監試玩；合併與上線由總監決定，前提是美術總監審過選單與新圖，並補上面 1–4 項截圖。QA3-03、QA3-05 改動小，建議合併前一起修。
