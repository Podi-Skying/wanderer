# Sprint 1 程式部第二輪交接單

**交件：** 程式部，2026-12-17
**分支：** `claude/enemy-anim`（從 7215caf 開始）
**commit：** bcd2b39（主體）、7458481（測試型別修正）、2481673（對話框多行台詞版面）
**沒有改美術圖檔**（只新增 `assets/ui/panels/*.png.import`），**沒有改 `godot/data/`**。

## CI 結果

| run id | commit | 結果 |
|---|---|---|
| 49990304438 | bcd2b39 | 失敗：`run_tests.gd` 型別推斷 Parse Error（`lowest` 變數），已在 7458481 修正 |
| 49990637284 | 7458481 | 成功：54 個測試全過、0 失敗；七夜 SMOKE_OK、finished true |
| 49992026839 | 2481673 | 成功：54 個測試全過、0 失敗；七夜 SMOKE_OK、finished true |

截圖都看過：對話框面板圖正常、選中選項深色字、對話時技能列隱藏、Boss 戰提示在上方、字幕在主角腳下、門比較暗冷和 Boss 分得開、Boss 崩落貼地、裂牆柱拿掉暗底沒有破洞、鉤點光暈有出現。

匯入步驟裡的 `No loader found for resource: res://assets/fonts/ui-font.ttf` 是之前就有的（49988472033 也有），不是這輪造成的。

---

## 一、P0＋P1 存檔（QA #1、#5）

**改了什麼**
- 打倒 Boss 當下：存檔留在**本夜**，記 `night_XX_boss_down` 旗標，發本夜能力，存檔。不再直接跳下一夜。
- 讀檔時若本夜 Boss 已倒、但 `night_XX_done` 還沒有：主角放在 Boss 場地（門內、Boss 原位左邊 200，落在安全地面），不生 Boss，門的燈直接亮，接著播本夜結尾對話（第一夜＝墨崙的選擇）。
- 選擇旗標和個性值**只有在真的選了之後**才寫入。
- 結尾對話結束才記 `night_XX_done`、存成下一夜。結尾對話最後多一行「獲得能力：…」。
- 舊存檔相容：讀檔時把「這一夜之前該有的能力」補發（`Journey.abilities_before(night)`）。

**檔案**：`scripts/systems/boss_outro.gd`（`boss_down_flag`、`done_flag`、`reward_of`、`save_victory`、`save_finished`、`pending_outro`、`resume_plan`、`resume_x`、`outro_talk`）、`scripts/systems/save_game.gd`、`scripts/main.gd`（`_resume_outro`、`_finish_night`）、`scripts/boss/stone_gate.gd`（`mark_gone`）。

**新測試**：`_test_victory_saves_ability`（QA1：打倒 Boss 存檔仍在本夜、能力已存）、`_test_outro_resume`（QA5：讀檔要播結尾、不生 Boss、位置在場地安全地面；選完才有旗標和個性值；結束後才進下一夜）、`_test_old_save_compat`。`_test_boss_outro` 改成預期存在本夜＋boss_down 旗標。

**限制**：已經在舊版踩過這個 bug、跳過第一夜選擇的存檔，墨崙的選擇補不回來（能力會補）。

## 二、QA P3

- **深流沙看起跳側**：`Traversal.sink_exit_x(zone, entered_x)` 從左邊進就送回左邊外 60，右邊進送回右邊外 60；只有出生就在裡面才用中線。
- **掉坑回到最後踩過的地面**：新增 `Traversal.track_footing`（在流沙上、空中、下沉中不更新安全點；地面點只在真正站地上更新）和 `Traversal.pit_return_x`（用最後地面點找安全地面）。`player.gd` 用 track_footing 更新，`main.gd` 掉坑用 pit_return_x。
- **新測試**：`_test_pit_uses_ground_x`（QA2，並且把實作改回 `last_safe_x` 這個測試會失敗——用第一夜最右邊的隱形平台當反例）、`_test_quicksand_entry_side`（QA3）、`_test_boss_clear_of_gate`（QA4：每一夜 Boss 待機受擊框離門的圖至少 40px，設計部改過 boss_x 後全過）。

## 三、對話框美術（#18）

照 `sprint1-ui-art-to-eng.md` 做：
- `dialogue_box.gd` 全改：面板用五段式（橫向兩段可拉、正中裝飾固定；縱向中間一段可拉），k＝0.6；頭像用 TextureRect＋圓形遮罩 shader 放進框的洞裡；頭像框圖 0.36；選中選項用 `choice_highlight.png` 三段式，字改深色 `Color(0.16,0.1,0.05)`；拿掉所有 draw_rect／draw_circle。沒頭像時只畫框加名字第一個字。
- 台詞兩三行時：有選項就把選項往下推、面板往上長，台詞不會壓到選項（2481673）。
- `hud.gd`：星辰被動改用 `star_charm.png`（暗底、依星辰比例由下往上填、發動時發亮）；四張圖的 .import 都開 mipmap，畫的節點設 `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS`。
- **對話框和技能列**：選「**對話時隱藏技能列**」（`hud.dialogue_open`）。原因：對話時技能不能用；把面板往上移會蓋到主角；隱藏後面板可以維持美術給的對稱位置。對話時提示和字幕也一起隱藏。
- **字幕不壓主角**：字幕行在 y 582，主角腳在螢幕 y ≤ 576 以內。
- **Boss 名字不壓提示**：Boss 戰時提示移到上方 y 196，Boss 名字和血條在下方 y 672。
- **新測試**：`_test_dialogue_layout`（四張圖存在且開 mipmap、版面在螢幕內、不壓血條、五段式不變形、選項條寬 ≤692、多行台詞推開選項、技能列和面板重疊→必須隱藏、字幕在腳下、提示／字幕／Boss 名字互不重疊）。

## 四、美術總監的程式項目

| 項目 | 做法 | 檔案 |
|---|---|---|
| 門的色調 | `GATE_TINT` 0.64 → `Color(0.44,0.48,0.54)`，偏冷 | `night_level.gd` |
| 受擊閃光 | 新 `HitFlash` shader，暖白 `Color(1,0.94,0.82)`、峰值 0.6、90ms；Boss、稻草人、燈蛾都改用 | `hit_flash.gd`、`stone_gate.gd`、`straw_doll.gd`、`lantern_moth.gd` |
| Boss 倒下貼地 | 拿掉往下沉，改成依傾斜角把圖往上抬 `tilt_lift`，底部一直貼地 | `enemy_fx.gd`、`stone_gate.gd` |
| 霧波 | `MIST_TINT (0.6,0.74,0.88)`、alpha 最高 0.55 | `stone_gate.gd` |
| 鉤點光 | 改用 `star_spark` 加亮混合 | `night_level.gd` |
| 碎牆 | 半透明方塊改成 `rock_chips` 碎石＋`impact_dust`，600ms | `night_level.gd` |
| 方塊後的暗底 | 刪掉。裂牆和蓮花方塊改裁完全不透明的部分（CRACK_SRC、LOTUS_SRC，PIL 檢查過），疊起來**沒有破洞** | `night_level.gd` |

**新測試**：`_test_art_director_fixes`、`_test_terrain_art`；`_test_enemy_fx` 的 Boss 倒下檢查改成看縮放與晃動。

## 五、其他 draw_* 幾何

- 流沙：拿掉底色 draw_rect 和沙粒 draw_line，只用圖。
- 鉤索：拿掉 draw_line 的繩子和沒圖時的幾何。
- 下面幾項**暫留或需要美術**（見第六節）。

---

## 六、要美術部處理的

1. **墨池**：底色 draw_rect 和水紋 draw_line 還留著；墨池圖被放大約 1.7 倍（違反「不放大」規定）。需要 `ink-pool-wide.png`（寬版墨池）和 `terrain-particles.png`（水紋、沙粒小粒子）。
2. **流沙**：圖小放大約 1.18 倍以內，沙粒動畫拿掉了。需要 `terrain-particles.png`。
3. **鉤索**：繩子拿掉了，現在只有鉤點。需要 `hook-chain.png`。
4. **裂牆、蓮花方塊疊高**：疊接處看得出接縫。需要 `crack-wall-tall.png`、`lotus-block-tall.png`。
5. 每一夜各自的門圖；`arena-pillar`、`rock-shadow` 還沒有。
6. 頭像在框裡比較小（直徑約 108）；3–4 個選項時石板縱向拉約 2 倍，美術說可接受，若要更好需要高版面板。
7. HUD 其他幾何（血條 draw_rect、徽章光 draw_circle、Boss 血條線）這輪沒做。

## 七、要設計部決定的

1. **對話框會蓋到主角**：主角在螢幕 y 約 486–576，面板 447–715，對話時主角下半身在面板後面。可以選：對話時鏡頭往上偏、主角走位、或接受。程式不動數值。
2. 門的 `exit_x` 和門圖中心 `gate_center_x` 不一致，這輪沒動，留給設計部確認。
3. 第一夜舊存檔已經跳過墨崙選擇的玩家，要不要補一個入口（例如之後的夜晚再問一次）。

## 最終 CI

run 49992026839（2481673）：**成功**。測試「通過 54 項，失敗 0 項」；七夜 smoke 都是 SMOKE_OK、boss defeated、finished true。截圖確認第一夜阿絨兩行台詞＋三個選項不再重疊，第三個選項貼近面板下緣但在框內。
