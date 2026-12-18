# 千夜旅人 Sprint 3 程式部：提燈放大＋主選單／暫停選單／設定

**分支：** `claude/sprint3`（commit `dd05c78`、`0fd280b`、`c9b8b0a`）
**CI：** Godot build run `50102184049`（success：邏輯測試 84 項全過、PAUSE_TRACE ok、經過標題的自動試玩 TITLE_CHOSEN new、七夜 SMOKE_OK finished true）
**依據：** 美術總監 `sprint3-art-lantern-menu.md`（一 1.3–1.6、二 M1–M8）、設計部 `design/menus.md`
**截圖：** `/mnt/project-files/qianye/screens/sprint3-menu/`

---

## 一、白貓提燈放大

| 項目 | 改了什麼 |
|---|---|
| `cat-rig.json` | 照美術示意 `cat-rig-lantern.json`：lantern 骨 `scale` 0.5→0.8、`pivot` [80,12]→[80,34]（掛環收進爪心）、`at` [70,42]→[78,52]；dash、hurt、hurt_back、down 的燈籠擺角照示意收小 |
| 光心 | `CatRigView.lantern_flame_local()`（燈芯 = lantern 部件 (0,106)）、`Player.lantern_glow_point()`；`main.gd` 的 `lantern_light` 位置和曝光補償改用光心。**光半徑、亮度不變** |
| 玩法上的燈點 | `Player.lantern_point()`（照燈臺、照夜殼、蛾子）**沒動**：美術交接單 1.5 留給設計部決定 |
| 測試 | 「白貓提燈放大」：燈高 / 頭高 0.65–0.78、遊戲大小燈高 ≥ 20 px；12 個動作各取 31 格，燈的像素不碰頭部像素、不低於地面（倒下跪地可到地面、其他動作離地 70 rig px 以上）；站姿光心在主角前方、胸口高度 |
| 截圖 | `cat_pose_sheet.gd` 多拍 down 0.5、jump 0、attack2 0.18，共 22 格（CI 的 `cat-poses1–4`） |

截圖看過：站、跑、跳、攻擊、施法、受傷、跪地倒下都不擋臉、不拖地、不穿進身體。hurt 0 和 down 0.22（往上甩燈）燈籠離嘴邊最近，沒碰到，是示意圖的數值；若總監覺得太近，把這兩格的 lantern 擺角再收 5° 就好。

## 二、主選單、暫停選單、設定

### 2.1 入口

- `project.godot` 的 `run/main_scene` 改成 `res://title.tscn`：一般開啟、網頁版（`deploy-pages.yml` 匯出照主場景）都先出現標題。
- 測試參數（`--smoke-frames=`、`--night=`、`--resume-outro`、`--terrain-tour`、`--force-death`、`--pause-check`）在標題直接換到 `main.tscn`，行為和以前一樣，CI 舊的冒煙都不用改。
- 新參數：`--via-title`（從標題自動選「新的旅程」，有存檔時在確認框選「開始新的旅程」）、`--menu-shot=title`（配 `--shot-dir=`，拍標題、確認框、設定三分頁、製作名單後結束）、`--pause-check`（見第三節）。

### 2.2 標題（menus.md 1）

- 選項：有存檔「繼續旅程／新的旅程／設定／製作名單」，沒有或讀不出來時不顯示「繼續旅程」。存檔摘要「第N夜・地區　燈臺名」（沒點燈臺「這一夜的開頭」、頭目已倒「某某已經倒下」）。
- 「新的旅程」有存檔（或壞檔）時先確認，預設選「取消」；確認後清存檔（設定檔不動）。
- 「繼續旅程」：`MenuFlow.start_continue()` 讀檔、`main.gd` 從存檔的燈臺接著走。
- 從標題進夜晚：選單淡出 300 ms → 夜晚從底色淡入 300 ms（書頁轉場圖 `page_turn` 還沒有，先用淡入淡出）。
- 製作名單：照 1.7，含 Godot 授權全文、文泉驛正黑授權說明，40 px／秒捲動，按住確認 3 倍。
- 第七夜走完按 Space：回到標題（存檔在 `save_finished` 已清掉，標題只剩「新的旅程」）。**夜晚裡的 Backspace 重來拿掉了**，從頭開始改走標題的「新的旅程」。

### 2.3 暫停（menus.md 2）

- 叫出：Esc、P、手把 Start、HUD 右上設定按鈕；自動暫停：視窗失去焦點、手把拔掉、網頁版退出全螢幕（自動試玩不會）。
- 做法：`get_tree().paused = true`，選單在 `PROCESS_MODE_ALWAYS` 的 CanvasLayer（layer 20）。世界 `dark` ×0.5、HUD 子節點 modulate 0.45、齒輪隱藏。
- 和規格不同的兩點（截圖後調的）：暫停時**對話框整個收起來**（它的面板和暫停標題牌疊在一起很亂；對話停在同一句、同一個選項，關掉暫停原樣出現）、**HUD 地面那行字（提示、字幕、橫幅、中央字）暫時透明**（不和暫停的操作提示疊在一起）。另外進到暫停的子頁（設定、操作說明、確認框）時 **HUD 整個收起來**（暫代標題牌會蓋到左上生命框、「〈 返回」靠近技能欄），回到暫停根頁再顯示。設計部若要改回規格，改 `main.gd` 的 `_open_pause`、`_on_pause_page`。
- 對話中、頭目戰中、倒下中、本夜結束畫面都能暫停；淡入轉場中不行。
- 關掉時防誤觸：放開跳躍／攻擊／互動／確認等動作（`MenuFlow.RESUME_GUARD_ACTIONS`），對話框把還按著的確認鍵、數字鍵、W／S 當成早就按著（`DialogueBox.swallow_held()`）。
- 回到主選單（確認框寫出會從哪個燈臺繼續）：`MenuFlow.reload_saved()` 把記憶體換回存檔，**沒存到的旗標不帶回去**；之後「繼續旅程」從存檔的燈臺接著走。

### 2.4 設定（menus.md 3）

- 存在 `user://settings.cfg`（ConfigFile，版本 1；網頁版在瀏覽器儲存），和存檔分開，下次開啟記得。壞檔、版本不對、沒有檔：全部預設；單一欄位超出範圍夾回、型別不對用預設。
- 分頁：畫面（全螢幕、畫面震動、受擊閃爍）、文字（字幕速度）、操作（按鍵表）。離開設定頁或改完 1 秒後存檔。
  - 畫面震動 關／弱／標準 = 鏡頭晃動 ×0／0.5／1。
  - 受擊閃爍 關／弱／標準 = 敵人、頭目、主角被打中的閃光 ×0／0.5／1，主角受傷無敵的透明度深淺也跟著；**敵人出招前的預警閃（`EnemyRhythm.tell_flash`）不受影響**。重生閃爍（`respawn_blink`，預設關）沒接。
  - 字幕速度 慢／標準／快 = 字幕停留 4.4／3.4／2.6 秒。
  - 全螢幕：電腦版記得；網頁版不存（瀏覽器只准按鍵那一刻進全螢幕），iPhone Safari 不顯示這一列。
- **聲音分頁先藏起來**（`MenuScreen.AUDIO_TAB_SHOWN = false`）：Godot 版還沒有音效。音量、匯流排（Master／SFX／Music）和存讀都做好了，有音效後改成 true。
- 暫停的「操作說明」：兩頁（按鍵表、已得到的能力），LB／RB、Q／E、←／→ 換頁。

### 2.5 操作

鍵盤（↑↓←→、WASD、Enter／Space／E 確認、Esc／Backspace 返回、Q／E 換分頁、P 關暫停）、手把（十字鍵／左搖桿、A、B、LB／RB、Start）、滑鼠和觸控（移上去選中，按下放開在同一處才執行；設定的 ◀ ▶、滑桿可拖）。按住方向鍵 0.4 秒後每 0.12 秒移一格，游標到頭停住不繞回。開啟的前 0.25 秒（標題）／0.15 秒（暫停）不吃確認，免得連按跳過。

### 2.6 HUD 設定按鈕

- 圖示 (1204, 22, 48, 48)，點擊區 (1180, 0, 100, 96)，平常透明度 0.8，滑過變亮、按下縮 0.94。角落小字照設計部 4.3 搬到 (876, 20, 300, 24)（目前沒有使用者）。
- 測試算過七夜（一到六個能力）：不和生命燈火框、星辰圓章、能力圓章、技能欄、頭目條、角落小字、對話框（上／下）相交，和同一列的物件至少隔 40 px（角落小字是設計部指定的位置，不算）。CI 的 `hud` 拼圖多了右上一欄，七夜截圖都看得到齒輪、沒有重疊。

## 三、測試與 CI

| 項目 | 內容 |
|---|---|
| 邏輯測試（新增 7 項，共 84 項） | 設定存讀（含壞檔、超出範圍、版本）、震動／閃爍／字幕係數；標題選項、存檔摘要、確認框、游標與按住連續移動、暫停選單翻頁和確認框預設取消；可以暫停的情境；回主選單再繼續的存檔位置；齒輪版面；主場景是標題、pause 動作、按鍵表的鍵都綁上；選單字型不缺字 |
| 新 CI 步驟「標題畫面、經過標題的自動試玩、暫停檢查」 | 不帶參數開 240 格要印 `TITLE_READY`；`--via-title --smoke-frames=900` 要 `TITLE_CHOSEN new`、`SMOKE_OK`；`--pause-check --smoke-frames=3000` 要 `PAUSE_TRACE ok` |
| `--pause-check` | 第一夜自動試玩：對話中、一般遊玩（對話關掉 90 格後）、頭目戰中各叫出暫停一次。暫停中世界的時鐘、主角位置速度血量、頭目狀態血量預警、小怪、對話節點和選項、字幕計時都要沒變；關掉 30 格後時鐘要接著走。一般遊玩那次還翻設定、操作說明、回主選單確認框 |
| 截圖 | `menu_shots.py` 印原尺寸：`menu-menu_title`、`_confirm_new`、`_settings_video／text／controls`、`_credits`、`_pause`、`_settings_pause`、`_controls`、`_pause_confirm`、`_pause_dialogue`、`_pause_boss` |
| 七夜冒煙 | 第一夜 5400 格、第二到七夜 4200 格都 `SMOKE_OK … finished true` |

## 四、暫代美術與換圖接口

選單美術 M1–M8 還沒生成。**沒有用程式畫的幾何圖形**，全部借現有的圖，標題字用程式字型：

| 新圖 | 現在用什麼暫代 | 新圖放哪裡就會換上（`MenuArt.PATHS`，依序找） |
|---|---|---|
| M1 `title_bg` | 沙城夜景 `environment/far/night3.jpg` 左邊 16:9 壓暗 | `assets/ui/menu/title_bg.jpg`（或 `.png`、`ui/title/title_bg.jpg`） |
| M2 `page_turn` | 沒有可借的圖：改成淡出淡入 | `assets/ui/menu/page_turn.png`（或 `ui/title/`）；**翻頁動畫程式還沒寫**，圖到了要補 |
| M3 `menu_panel` | 對話框面板縮小當「標題牌」，不拉高；選項列排在下面暗掉的世界上 | `assets/ui/menu/menu_panel.png`，`menu.json` 記 `top_h`、`bottom_h`（原圖像素）；換上後版面自動改成設計部的座標 |
| M4 `settings_panel` | 同上（標題牌） | `assets/ui/menu/settings_panel.png` |
| M5 `slider_knob` | 選項高亮條左邊的菱形（目前聲音分頁藏著，看不到） | `assets/ui/menu/slider_knob.png` |
| M6 `selector_arrow` | `bar_short.png` 左端的尖角（右箭頭程式翻轉） | `assets/ui/menu/selector_arrow.png` |
| M7 `settings_icon` | 能力圓章外環＋石板底（和影偶、星潛暫代圓章同一套 shader）＋程式字型「‖」 | `assets/ui/menu/settings_icon.png`（或 `ui/hud/settings_icon.png`） |
| M8 `title_flourish` | `bar_short.png` 360 寬 | `assets/ui/menu/title_flourish.png`（或 `ui/title/`） |

`assets/ui/menu/menu.json`（可選）：每個鍵一個物件，`menu_panel`／`settings_panel` 用 `top_h`、`bottom_h`，其他照美術交接單 2.3 記的欄位（`center`、`slate_rect` 等）。只縮小不放大：程式照美術交接單的顯示大小畫。

## 五、還沒做

- 「選擇夜晚」和 `records.json`（menus.md P3）。
- 聲音分頁（等有音效）。
- 書頁翻頁轉場（等 M2）、標題背景微動（P4）、第一次走完七夜自動播製作名單（第二階段）。
- 「重溫」夜名前綴（跟著選擇夜晚一起做）。
- 重生閃爍 `respawn_blink` 沒接受擊閃爍設定（預設關）。
