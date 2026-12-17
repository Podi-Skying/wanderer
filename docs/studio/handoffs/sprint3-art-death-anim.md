# 千夜旅人 Sprint 3 美術：頭目倒下、小怪死亡、小怪攻擊（#33、#34、#35）

**寫的人：** 美術總監，2026-12-17
**給：** 程式部（A 部分）、遊戲總監 Kai（B 部分，貼給 ChatGPT）、技術美術（新圖切圖規格）
**依據：** 總監試玩截圖 `qianye/screens/kai-1217-boss-death.png`、CI 截圖 `qianye/screens/sprint2-hud-round2/montage.jpg`、
`godot/scripts/boss/stone_gate.gd`、`scripts/systems/enemy_fx.gd`、`fx_art.gd`、`scripts/enemies/straw_doll.gd`、`lantern_moth.gd`、`scripts/systems/enemy_brain.gd`、`scripts/main.gd`、
`godot/assets/bosses/night1-cast/`、`assets/enemies/`、`assets/fx/`（json 與圖都看過）
**提示詞另存：** `qianye/art/prompts-sprint3.md`（只有標題和提示詞，方便複製）

> 程式部同時在改小怪攻擊預警和對話框。這份文件只講「畫面看起來怎樣」：預備多長、判定什麼時候出、傷害數值都不動，仍照 `nights.json` 與 `tuning.gd`。A 部分寫的秒數是畫面分段，全部放在現有的 `windup_ms`／`recover_ms`／`BOSS_FALL_MS` 裡面。

---

## 〇、一句話結論

三個問題的根源一樣：**沒有動作圖，程式拿一張靜態圖去轉、壓、滑、貼**。整張圖旋轉會出現一條斜的直線底邊（像剪紙被斜切）；非等比壓扁讓石頭和稻草像被擠扁的照片；碎片是整張「一堆碎石」圖被當成一顆碎片，落地後還繼續橫滑，就成了拖影；倒下用的是先快後慢的緩動，重物看起來是「滑下去」不是「砸下去」，也沒有落地那一下的停頓和震動。

修法分兩步：先用現有圖把明顯錯的拿掉、加上重量感（A，7 項），再補真正的動作圖（B，6 張新圖）。

| 問題 | 現在的主因 | A 類（現有圖） | B 類（新圖） |
|---|---|---|---|
| #33 頭目倒下 | 跪地姿勢被旋轉 7°、壓扁 16%、變暗到 55%；碎石是整張碎石堆圖、落地後橫滑；緩動先快後慢；沒有落地衝擊 | A1–A3 | boss-fall-a.png、boss-fall-b.png |
| #34 小怪死亡 | 一張「碎面具＋稻草」整圖貼在完好的草偶身上往下滑；身體像木板往後倒 75°、沉進地面 | A4–A5 | straw-doll-death.png、straw-doll-mask-shards.png |
| #35 小怪攻擊 | 沒有攻擊格；預備只是整張圖往後傾，出手是一格瞬移 46 px，鐮刀從頭到尾沒動；收招 650 ms 裡只有前 220 ms 有動作 | A6–A7 | straw-doll-attack.png、sickle-slash.png |

---

## 一、診斷：現在怎麼做、為什麼不自然

### #33 頭目（石門守像）倒下

現在的做法（`stone_gate.gd` 第 116–118、208–216、530–544 行，`enemy_fx.gd` `boss_fall`、`debris`）：

1. 被打倒時 `cast_frame` 回傳 `pose_5`（跪地，這張本來是硬直用的）。
2. 1.8 秒內：前 600 ms 左右晃 10 px；450 ms 起整張圖**以腳底為軸轉 -0.12 弧度（約 7°）**、**垂直壓到 84%**、再用 `tilt_lift` 把翹起那一側抬回地面；顏色從灰 `#909492` 再乘到 55%。
3. 碎石：`debris()` 算 6 個點，每個點畫**一整張 `rock_chips.png`**（那張圖本身是 4 顆大石＋十幾顆小石＋煙霧的一團）縮 0.2 倍；落到地面時只把 y 夾住，**x 繼續照速度跑**，所以碎石落地後一路橫滑到 1.8 秒。
4. 1.8 秒後直接開對話框，守像停在壓扁、傾斜、變暗的那一格，一直留在對話框後面。

為什麼不自然（對照總監截圖）：

- **斜切感**：`pose_5` 的底部是一條平的碎石邊，整張圖轉 7° 後，地面上出現一條斜的直線邊，一邊腳懸空、一邊吃進地面，看起來像一張剪下來的紙被斜放。真正的重物倒下是**身體部件各自動**，腳和膝蓋始終貼地，不會整塊斜。
- **拉扯／壓扁感**：只壓 y 不壓 x，石塊從方的變成扁的長方形，雕花和臉都變形。石頭不會被壓扁，這是「把一張圖縮小」的感覺，不是「垮下來」。
- **碎片像拖影**：每顆「碎片」其實是一整團碎石＋煙霧，形狀模糊；落地後橫滑、還在轉，在地上拉出一道道深色條紋（截圖白貓腳邊那幾條）。
- **沒有重量**：沉落用 `_ease_out`（先快後慢），等於一開始就最快、最後輕輕停下，像滑下去。重物應該先頓一下（預備），再越來越快（ease-in），最後砸地停住、震一下。也沒有頓幀、鏡頭震動、落地灰塵的時機點。
- **變暗太多**：乘到 55% 加上場景本來就暗，守像變成一團深棕色剪影，手繪細節全沒了，更像一張被調暗的貼圖。
- **動作本身缺格**：從站姿（或任何姿勢）一格跳到跪姿，中間沒有失衡、倒、碎、殘骸，只靠程式變形撐 1.8 秒。

### #34 小怪（霧林草偶）死亡、面具破裂

現在的做法（`straw_doll.gd` 第 201–229、237–245 行，`enemy_fx.gd` `doll_death`）：

1. 身體：走路第 0 格整張圖往後轉到 **-1.38 弧度（約 79°）**、往下沉 18 px（沉進地面）、壓到 88%，55% 之後淡出，共 760 ms。
2. 面具破裂：在身體中心畫**一整張 `straw_scraps.png`**（正面、帶紅色紋路的大面具碎片＋周圍一圈稻草，全部畫在同一張圖裡），縮 0.25 倍，760 ms 內往下滑 40 px、淡出。

為什麼不自然：

- **面具根本沒破**：草偶身上的側面圓面具從頭到尾都在，旁邊另外疊了一張「已經碎好的正面面具」。兩個面具同時出現，而且一個是側面灰木圓盤、一個是正面米色帶紅紋，造型對不上。
- **碎片不會飛**：那張圖裡的稻草、碎片已經畫成「散開」的樣子，但整張一起平移，所有碎片速度一樣、方向一樣，像一張貼紙往下滑，沒有「爆開→各自落下→落地」。
- **木板式倒地**：一張圖以腳底為軸轉 79°，稻草身體像一塊硬板倒下；又往下沉 18 px，腳掉到地面以下。稻草人應該是**膝蓋一軟、整個塌成一堆**。
- **其他夜的敵人也用這張**：`_draw()` 不分敵人種類都畫 `straw_scraps`，所以第二到七夜的駝鈴盜、井影獵犬、墨字書僮死掉時也會噴出稻草面具。

### #35 小怪攻擊

現在的做法（`straw_doll.gd` `pose()`、`tick()`，`enemy_brain.gd`）：

- 預備（草偶 520 ms、霧殼 640 ms）：停在走路第 0 格，整張圖往後傾 0.14 弧度、拉高 8%，線性一路傾到出手。
- 出手：**同一格瞬移 `lunge_px`（46／60 px）**，往前傾 0.2 弧度、壓扁 10%，220 ms 內回正。
- 收招 650 ms：220 ms 之後就回到待機呼吸，剩下 430 ms 沒有任何姿勢。

為什麼不自然：

- **鐮刀沒有揮**：判定距離 130 px，但鐮刀一直掛在手上、位置固定。玩家看到的是「整隻草偶往前跳一下」，看不到是被什麼打中、從哪裡打過來。
- **預備沒有「蓄」**：整張圖線性傾斜，沒有收縮、沒有停頓；動畫上最清楚的預備是「往後拉 → 停住一拍 → 爆發」，停住那一拍玩家最好讀。
- **出手沒有過程**：瞬移 46 px 加上同一張圖，一格之內就到位，看起來像畫面跳格，不像撲擊。
- **收招沒有破綻**：收招是玩家反擊的窗口，畫面上卻馬上回待機，玩家看不出「現在可以打」。
- 走路格裡有現成的大跨步（第 0、4 格，兩腳距離 116 px）和雙腳併攏（第 3、7 格）可以先借用，但真正要解決需要預備、出手、收招三格和一張刀光（B）。

---

## 二、A 類：程式部用現有圖就能改的（7 項）

緩動名稱說明：ease-in ＝ t²（越來越快），ease-out ＝ 1-(1-t)²（越來越慢），ease-in-out ＝ 前半 ease-in、後半 ease-out，back-out ＝ 衝過頭一點再回來（Godot `Tween.TRANS_BACK, EASE_OUT`）。時間都是遊戲時鐘（`now`，頓幀時不走）。

### A1｜頭目倒下：拿掉旋轉、壓扁、斜抬，改成「換姿勢＋落地重量」

- **拿掉**：倒下時的 `sprite.rotation = fall.rot`、`sprite.scale.y *= fall.sy`、`tilt_lift`（`stone_gate.gd` 211–214 行）。倒下全程 `sprite.scale` 等比、`rotation = 0`。
- **用圖**：`pose_1`／當下姿勢 → `pose_5`（跪地）。有 B 的新圖後換成 `fall_1`–`fall_4`（見 B 的時間表）。
- **時間表（總長維持 `BOSS_FALL_MS = 1800`，結尾對話時機不變）**：

| 時間（ms） | 畫面 | 動法 | 緩動 |
|---|---|---|---|
| 0–120 | 停在被打倒那一格 | 頓幀 120 ms（`hitstop.request(120)`，比終結技 90 再重一點）；門心 `star_spark` 放大到 0.3 倍、不透明 1.0，`hit_spark` 在門心畫一張 0.35 倍 | — |
| 120–450 | 同一格 | 只左右晃（x），幅度 6 px → 0，頻率約 18 Hz；**不轉、不壓**；門心光 0.3 → 0.12 倍、慢慢暗 | 幅度 ease-out 衰減 |
| 450–560 | 換 `pose_5` | 換圖當下把 `pose_5` 往上抬 28 px，110 ms 內落到地面線 | **ease-in**（越掉越快） |
| 560 | 落地 | 頓幀 60 ms；鏡頭震 8 px、250 ms 衰減（目前沒有鏡頭震動，建議加在 camera.offset）；兩側 `impact_dust` 各一張（0.5 倍，見 A3）；碎石第一波（A2） | — |
| 560–700 | `pose_5` | 落地反彈：y 往上 4 px 再回 0 | back-out |
| 700–1800 | `pose_5` 靜止 | 碎石第二波在 900 ms 從頭頂拱門掉下；灰塵散開淡出；顏色見下一點 | — |
| 1800 之後（對話中） | `pose_5` 靜止 | **留在原地當殘骸**，不要再變形、不要藏起來 | — |

- **顏色**：拿掉 `dim` 乘到 0.55。改成 450–1300 ms 從原色漸變到 `Color(0.74, 0.76, 0.75)`（偏冷灰、略降飽和，ease-in-out），最暗不低於 0.72；門心在 450 ms 時熄滅（現在 `_draw_glow` 用 500 ms 淡出，改成 450–600 ms 內熄）。守像要看得出石頭紋理。
- **測試要跟著改**（程式部）：`tests/run_tests.gd` 第 747 行要求 `sy < 0.9`、`dim < 0.6`，第 1341 行要求「崩落還是會傾斜」，這兩條是在鎖住現在的錯誤效果，請改成：倒下全程 `rotation == 0`、`sx == sy`、最暗 ≥ 0.72、腳底貼地。

### A2｜頭目碎石：拆成單顆石頭，落地彈一次就停

- **拿掉**：每顆碎片畫整張 `rock_chips.png`；落地後繼續橫滑。
- **用圖**：`rock_chips.png`（405×277）用 `draw_texture_rect_region` 只取單顆石頭的區塊，當成粒子貼圖。框（原圖像素，x, y, w, h）：

| 編號 | 區塊 | 用途 |
|---|---|---|
| R1 | (155, 21, 104, 95) | 大塊帶苔蘚 |
| R2 | (262, 124, 86, 82) | 大塊帶苔蘚 |
| R3 | (110, 134, 65, 68) | 中塊 |
| R4 | (198, 199, 57, 53) | 中塊 |
| R5 | (86, 90, 41, 47) | 小塊 |
| R6 | (68, 184, 38, 38) | 小塊 |

  框邊緣可能帶到一點原圖的煙霧，縮到 0.45 倍以下看不太出來；若還看得到，上下左右各內縮 4 px。建議技術美術之後把這組框寫進 `fx.json` 的 `rock_chips.pieces`，程式就不用寫死。
- **兩波**：
  - 第一波（560 ms 落地時）：6 顆，從膝蓋和手掌著地點（守像中心左右各 0.3 倍框寬、地面上 20–60 px）往外上方噴：水平速度 ±120–260 px/s、向上 220–380 px/s、重力 1400 px/s²、自轉 ±3–6 rad/s。大塊 R1、R2 縮 0.42，中塊 0.32，小塊 0.25。
  - 第二波（900 ms）：4 顆，從拱門高度（`-look_height * 0.9`）往下掉，幾乎沒有水平速度（±40 px/s），重力同上。
- **落地**：碰到地面線時 y 速度乘 -0.25（彈一次），x 速度乘 0.3、自轉乘 0.3；第二次碰地就**完全停住**（速度、自轉歸零），躺在地上 500 ms 後 300 ms 淡出。不要沿地面滑。
- 碎石畫在一般混色層，顏色 `Color(0.86, 0.86, 0.82)`，不要相加混色。

### A3｜頭目落地灰塵

- 用 `impact_dust`（現有），`base_center` 對地面線。
- 560 ms 時左右各一張，起始 0.42 倍、往外移 60 px、放大到 0.55 倍，700 ms 內完成；不透明度 0.7 → 0，ease-out。顏色維持 `DUST_TINT`。
- 拿掉現在 `_draw_fall` 裡隨 `dust` 一路長大的那組（450–1800 ms 慢慢變大、跟著整段時間跑，沒有「砸一下揚起」的瞬間）。
- 第二波碎石落地（約 1050 ms）再補一張置中、0.3 倍、0.4 不透明度的小灰塵。

### A4｜草偶死亡：拿掉整張面具貼圖和木板式倒地

- **拿掉**：`straw_doll.gd` `_draw()` 裡整張 `straw_scraps` 的繪製；`doll_death` 的 79° 後倒、`sink` 18 px、`sy` 壓扁。
- **用圖**：身體用走路第 3 格（雙腳併攏，最「僵住」的一格）；碎片用 `straw_scraps.png`（487×344）切出的區塊當粒子，**不用中間那塊大面具**（正面、紅紋，和草偶的側面灰木圓面具對不上）：

| 編號 | 區塊（x, y, w, h） | 是什麼 | 縮放 |
|---|---|---|---|
| S1 | (156, 190, 81, 70) | 三角形面具碎片 | 0.25 |
| S2 | (17, 235, 129, 85) | 一束稻草 | 0.3 |
| S3 | (134, 21, 88, 86) | 一束稻草 | 0.28 |
| S4 | (52, 155, 113, 48) | 長稻草 | 0.28 |
| S5 | (141, 266, 86, 53) | 短稻草 | 0.26 |
| S6 | (134, 117, 84, 42) | 長稻草 | 0.26 |

- **時間表**（`DOLL_DEATH_MS` 從 760 改成 1100，碎片要躺在地上一下；節點播完才藏）：

| 時間（ms） | 身體 | 碎片 |
|---|---|---|
| 0–90 | 頓幀（終結一擊沿用 `finisher_hit_stop_ms` 90） | — |
| 90–220 | 換第 3 格；往被打的反方向退 10 px（ease-out），後仰最多 0.12 弧度（約 7°），之後停住 | 120 ms：S1 從面具位置（頭部前緣，身高 78% 處）往後上方彈出：水平 140–200 px/s（背對主角）、向上 260 px/s、重力 1100、自轉 6 rad/s |
| 220–420 | 不透明度 1 → 0（ease-in），**不轉、不沉、不壓**；腳底貼地 | 240 ms：S2–S6 從身體中心（身高 50%）往四周噴：水平 ±60–160 px/s、向上 120–220 px/s、重力 600、水平阻力每秒剩 40%、左右飄 ±6 px（sin，週期 300 ms）、自轉 ±2 rad/s |
| 300 | — | 腳邊 `impact_dust` 一張，0.16 倍，不透明 0.45 → 0，400 ms |
| 落地後 | — | 碰地就停（稻草不彈），躺 400 ms 後 250 ms 淡出 |

  說明：只有一張走路圖時，「後仰定格 → 身體化開成稻草」比「整張圖倒下」自然得多，是常見的過渡做法。有 B 的三格死亡圖後改成換格（見 B 時間表）。
- **測試要跟著改**：`tests/run_tests.gd` 第 740 行要求 `rot < -0.8` 而且 `sink > 5`，請改成：後仰不超過 0.15 弧度、腳底不低於地面。

### A5｜其他夜的敵人死亡不要噴稻草面具

- `texture_path != TEXTURE_PATH`（有自己側面圖的敵人：駝鈴盜、影偶、換臉的人、井影獵犬、墨字書僮、未眠衛士）：不畫任何 `straw_scraps` 區塊。
- 改成：同 A4 的身體動法（退 10 px、後仰 ≤ 0.12 弧度、220–420 ms 淡出），加 `hit_spark` 0.22 倍一閃（120 ms）和腳邊 `impact_dust` 0.18 倍。各敵人自己的死亡圖等第一夜規格驗證完再照 `docs/art-asset-spec.md` 補。

### A6｜草偶攻擊：借走路格做預備、出手、收招

只改畫面，不改 `windup_ms`、`recover_ms`、`lunge_px`、判定時機。

| 階段 | 用哪一格 | 動法 | 緩動 |
|---|---|---|---|
| 預備前 60% | 第 3 格（雙腳併攏） | 往後傾 0 → -0.18 弧度；往後退 8 px（重心移到後腳）；`sy` 最多 1.04、`sx` 0.98（拿掉現在的 1.08 拉高） | ease-out |
| 預備後 40% | 第 3 格 | **停住不動**（這一拍最好讀）；只在最後 100 ms 抖 1.5 px | — |
| 出手 0–70 ms | 第 4 格（大跨步） | `lunge_px` 不再一格瞬移，改 70 ms 補完；往前傾一格內跳到 +0.22 弧度；`sx` 1.06、`sy` 0.95 | 位移 ease-out |
| 出手 70–220 ms | 第 4 格 | 定住（跟隨動作），傾角維持 | — |
| 收招 220–450 ms | 第 4 格 | 傾角 0.22 → 0.12，`sy` 0.97（垂頭喘一下） | ease-in-out |
| 收招 450–650 ms | 第 0 格 | 傾角 0.12 → 0，回待機 | ease-in-out |

- 出手瞬間：預備時的 `ground_warn` 不要直接消失，改成亮到 1.0、80 ms 內淡掉，讓玩家看到「就是這裡打下來」。
- 注意：碰撞判定照舊在出手那一刻（程式部決定），畫面上的 70 ms 位移是視覺補間。
- 走路圖第 3、7 格頂端碰到圖框（bbox y = 0），違反四邊留 16 px 的規定；目前顯示沒被切到，下次重切走路圖時一起修（P3）。

### A7｜受擊與攻擊不要疊在一起變形

- 現在 `_animate()` 把受擊的 `sx`、`sy` 乘進攻擊的 `sx`、`sy`，最大會疊到 1.16 × 0.88。規則：**同一時間只取一組變形**，受擊優先；壓扁、拉長任何時候都控制在 ±6% 以內。
- 頭目同理：`stone_gate.gd` 第 207 行把施法變形和受擊變形相乘，有姿勢圖時（第一夜）施法的 `sx`、`sy` 也請乘 0.3（現在只有位移和傾斜乘 0.3）。

不在這次範圍：燈蛾的死亡（打轉往下掉）讀得出來，沒列為問題；燈蛾沒有攻擊動作（只有碰撞傷害），照設計。

---

## 三、B 類：需要 ChatGPT 新圖（6 張）

### 用法
1. 一則提示詞＝一張圖，整段英文直接貼，不要另外加字。
2. **B1、B2 在同一個 ChatGPT 對話連續生成**，生 B1 前先上傳 `qianye/art/incoming/A14-gate-cast.png`（石門守像五個姿勢的原圖）當造型參考，並說一句「Use the attached image only as the character design reference」。B2 接著在同一個對話生，造型、比例才會和 B1 對得上。
3. **B3、B4、B5、B6 在另一個對話連續生成**，生 B3 前上傳 `qianye/art/incoming/A13-straw-walk.png`（草偶走路原圖）當參考，說法同上。
4. 產出後檢查：純灰背景、四周留白、沒有文字、各格沒有黏在一起、同一張裡每格角色大小一致、腳底在同一條線上。不合格就在同一個對話說「Regenerate with the same design, more empty grey space between the cells」之類的話重畫。
5. 原圖照檔名放進 `qianye/art/incoming/`。

### 總表

| 編號 | 檔名 | 用途 | 格數 | 尺寸 | 對應 |
|---|---|---|---|---|---|
| B1 | boss-fall-a.png | 石門守像倒下第 1–2 格：失衡後仰、跪倒 | 2 | 1536×1024 | #33 |
| B2 | boss-fall-b.png | 石門守像倒下第 3–4 格：崩碎、殘骸 | 2 | 1536×1024 | #33 |
| B3 | straw-doll-death.png | 草偶死亡：面具裂開、塌下、稻草堆 | 3 | 1536×1024 | #34 |
| B4 | straw-doll-mask-shards.png | 草偶面具碎片、稻草束（粒子貼圖） | 8 件 | 1536×1024 | #34 |
| B5 | straw-doll-attack.png | 草偶攻擊：預備、出手、收招 | 3 | 1536×1024 | #35 |
| B6 | sickle-slash.png | 鐮刀刀光：起、滿、散 | 3 | 1536×1024 | #35 |

為什麼頭目分兩張：倒下的殘骸很寬，四格擠在一張 1536 寬的圖裡，每格只剩 384 寬，守像只能畫到約 350 px 高，遊戲裡要顯示 400 px 高就得放大（違反規定）。兩格一張，每格 768 寬，守像可以畫到約 760 px 高，縮小顯示才清楚。

為什麼面具碎片另外一張：碎片要在遊戲裡各自飛、各自落地，畫在動作格裡就跟著身體不會動。死亡三格本身不畫面具（第 2、3 格），面具由 B4 的碎片在第 2 格開始時噴出去。

### 新圖上線後的時間表

**石門守像（總長 1800 ms 不變）**

| 時間（ms） | 格 | 備註 |
|---|---|---|
| 0–100 | 被打倒那一格 | 頓幀 120 ms、門心爆光（A1） |
| 100–450 | fall_1 失衡後仰 | 換格當下 x 往後退 12 px（ease-out）；晃 4 px → 0 |
| 450–550 | fall_2 跪倒 | 換格時抬 28 px、110 ms ease-in 落地（同 A1） |
| 550 | — | 頓幀 60 ms、鏡頭震 8 px／250 ms、灰塵（A3）、碎石第一波（A2） |
| 550–950 | fall_2 | 門心熄滅、顏色開始轉冷灰 |
| 950 | fall_3 崩碎 | 換格；碎石第二波從拱門、手臂位置噴出（A2 的區塊，5 顆） |
| 1250 | fall_4 殘骸 | 換格；中央灰塵 0.45 倍、鏡頭震 4 px／180 ms |
| 1250–1800 以後 | fall_4 | 灰塵散開；對話中一直留著，不再動 |

**草偶死亡（約 1180 ms）**

| 時間（ms） | 格 | 備註 |
|---|---|---|
| 0–90 | 被打倒那一格 | 頓幀 |
| 90–230 | death_1 僵住、面具裂開 | 退 10 px，ease-out |
| 230–430 | death_2 塌下（無面具） | 換格當下從頭部位置噴出 B4 的面具兩半＋小碎片（A4 的參數），稻草束從身體中心噴 |
| 430–880 | death_3 稻草堆 | 碎片落地停住 |
| 880–1180 | death_3 | 整堆和碎片一起淡出 |

**草偶攻擊（照 `windup_ms`／`recover_ms`，草偶 520／650、霧殼 640／650）**

| 階段 | 格 | 刀光 |
|---|---|---|
| 預備全程 | attack_1 預備 | 前 60% 往後退 8 px（ease-out），後 40% 停住，最後 100 ms 抖 1.5 px |
| 出手 0–220 ms | attack_2 出手 | `lunge_px` 70 ms ease-out；刀光 slash_1（0–50 ms）→ slash_2（50–130 ms）→ slash_3（130–220 ms），相加混色 |
| 收招 220–650 ms | attack_3 收招 | 最後 150 ms 換回走路第 0 格 |

霧殼草偶共用同一套圖（照現在一樣乘夜殼的藍灰色）。

### 切圖規格（技術美術）

- **石門守像倒下**：切成 `godot/assets/bosses/night1-fall/fall_1.png`–`fall_4.png`，附 `fall.json`，欄位和 `night1-cast/poses.json` 一樣（`w`、`h`、`base_x`、`base_y`，錨點＝腳底／膝蓋著地點的中心）。四格用**同一個縮放比例**，比例取「`fall_2` 跪姿高度 ≈ `pose_5` 的 `base_y` 379 px」，這樣和施法姿勢共用 `base_scale`，換格不會忽大忽小。`fall_4` 殘骸的錨點取殘骸底邊中心。
- **草偶死亡、攻擊**：分別切成橫排分格圖 `godot/assets/enemies/straw-doll-death.png`、`straw-doll-attack.png`，每格同寬同高，附 json（`frames`、`w`、`h`、`base_y`、`foot_x`，和 `straw-doll-walk.json` 同格式）。縮放讓站姿身高和走路格一致（走路格裡身高約 213 px）。錨點：攻擊用**後腳腳底**（出手時不動的那隻腳），死亡用身體正下方地面中心。攻擊格的寬度要放得下出手時伸出去的鐮刀，四邊仍要留 16 px。
- **面具碎片**：`godot/assets/fx/doll_pieces.png`，或切成一張圖＋`fx.json` 的 `doll_pieces.pieces` 框列表（每件一個 `[x, y, w, h]`，再加 `kind`: `mask_front`、`mask_back`、`mask_chip`、`straw`、`ribbon`）。
- **刀光**：`godot/assets/fx/sickle_slash.png` 三格，`mode: "glow"`（相加混色），錨點 `hot_spot` 對鐮刀揮出的起點（每格同一點）。
- 去背後檢查：稻草細絲不要被吃掉，刀光的半透明邊不要切成硬邊。

### 提示詞

（與 `qianye/art/prompts-sprint3.md` 內容相同）

## B1｜boss-fall-a.png｜石門守像倒下第 1–2 格（失衡後仰、跪倒）｜#33

```
Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork with visible weathered stone texture, no black outlines, not flat vector art, no cel shading; muted palette of misty grey-teal, ash grey and faded ochre, gold only as a tiny accent; soft cool moonlight from the upper left, warm faded-ochre highlights on the upper-left edges, gentle shading toward the lower right. The character is a colossal stone gate guardian: a hulking humanoid statue built from stacked, weathered ash-grey and ochre stone blocks with moss in the seams and strands of ivy hanging down; on top of its head and shoulders it carries a small ruined stone archway with a carved star-flower in the middle of the lintel; under the arch sits a calm pale stone face framed by a carved petal halo, with faintly glowing amber eyes; a carved star-flower heart emblem sits at the center of its chest; a ragged skirt of dry leaves and bark strips hangs from its waist; it has massive blocky stone forearms with heavy square fists and thick block feet. Three-quarter front view, turned slightly toward the viewer's left, with exactly the same design, proportions and colours in both cells. Two animation frames of this guardian being defeated, arranged in one horizontal row of two equal cells, each cell 768 pixels wide, left cell first. Draw the guardian at exactly the same scale in both cells: standing upright it would be about 760 pixels tall. Both figures rest on the same invisible horizontal ground line about 90 pixels above the bottom edge of the image; do not draw the ground. Keep at least 140 pixels of empty grey between the two figures and at least 80 pixels between any part of a figure and the image edges; nothing overlaps and nothing crosses into the other cell. Cell 1, losing its balance: the final blow has just landed; the guardian staggers backward with its weight on its back foot and the front foot lifting slightly off the ground, the upper body arching back, both arms swinging out loosely and heavily but staying within about 540 pixels of total width, the archway on its head tipping back; warm amber light bursts out of a fresh deep crack running through the chest emblem, and a few small stone chips break away from the shoulders. Cell 2, dropping to its knees: the guardian has fallen heavily onto both knees, torso slumped forward, head and archway bowed low, one fist planted on the ground to hold itself up and the other arm hanging limp; the chest emblem is cracked open and its light is almost out, only a dim ember; the eyes are dark; cracks spread across the chest and arms, and a little dust puffs out around the knees. Only the guardian and the small chips breaking off it; no ground plane, no cast shadow, no background scenery, no motion lines. No text, no letters, no numbers, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Landscape canvas 1536x1024. Save the image as boss-fall-a.png
```

## B2｜boss-fall-b.png｜石門守像倒下第 3–4 格（崩碎、殘骸）｜#33

```
Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork with visible weathered stone texture, no black outlines, not flat vector art, no cel shading; muted palette of misty grey-teal, ash grey and faded ochre, gold only as a tiny accent; soft cool moonlight from the upper left, warm faded-ochre highlights on the upper-left edges, gentle shading toward the lower right. The character is the same colossal stone gate guardian as in the previous image: a hulking humanoid statue of stacked, weathered ash-grey and ochre stone blocks with moss and hanging ivy, a small ruined stone archway with a carved star-flower on its head and shoulders, a calm pale stone face in a carved petal halo, a carved star-flower emblem on its chest, a ragged skirt of dry leaves and bark strips, massive blocky forearms with square fists. Three-quarter front view, turned slightly toward the viewer's left. Two animation frames that continue directly after the guardian has fallen to its knees, arranged in one horizontal row of two equal cells, each cell 768 pixels wide, left cell first. Same scale as before: standing upright the guardian would be about 760 pixels tall. Both drawings rest on the same invisible horizontal ground line about 90 pixels above the bottom edge of the image; do not draw the ground. Keep at least 140 pixels of empty grey between the two drawings and at least 80 pixels between any part of a drawing and the image edges; nothing overlaps and nothing crosses into the other cell. Cell 1, crumbling apart: still on its knees but coming apart; the archway on its head has snapped in the middle and both halves are sliding off its shoulders; the upper torso is splitting into large separate carved blocks that are sinking and toppling forward; one forearm has broken off at the elbow and dropped beside the knee; dust pours from the gaps between the blocks; the chest emblem is now dark grey stone; the pale face is cracked across and tilting down; nothing glows. Cell 2, the remains: a settled, low and wide heap of rubble where the guardian fell, about 600 pixels wide and about 2.2 times wider than it is tall; large and medium carved stone blocks piled together, the two broken halves of the small archway leaning against the top of the pile, the cracked pale stone face lying on its side near the front with dark empty eyes, the dark star-flower emblem half buried, one big square stone fist resting at the edge, dry leaf strips and ivy draped over the blocks, a thin haze of settling dust low around the base; everything rests on the ground, nothing floats and nothing glows. No ground plane, no cast shadow, no background scenery, no motion lines. No text, no letters, no numbers, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Landscape canvas 1536x1024. Save the image as boss-fall-b.png
```

## B3｜straw-doll-death.png｜草偶死亡 3 格（面具裂開、塌下、稻草堆）｜#34

```
Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork with visible straw and cloth texture, no black outlines, not flat vector art, no cel shading; muted palette of misty grey-teal, ash grey and faded ochre, gold only as a tiny accent; soft cool moonlight from the upper left, warm faded-ochre highlights on the upper-left edges, gentle shading toward the lower right. The character is a small straw doll creature from a misty forest, shown in strict side view facing right: a body and limbs made of bundled pale ochre straw tied with brown cord at the wrists, waist and ankles; a large shaggy straw head gathered into a spiky tuft at the top and tied with cord, with a long faded red-brown cloth ribbon trailing from the knot; a round, flat, pale grey weathered wooden mask covering the front of its head, seen edge-on in profile, with fine cracks and one round eye hole that glows soft amber; a ragged hooded grey-teal cloth cape over its shoulders and back; small woven straw feet; a small rusty iron sickle with a long hooked blade in its front hand. Same design, proportions and colours in every cell. Three animation frames of the doll being destroyed, arranged in one horizontal row of three equal cells, each cell 512 pixels wide, from left to right. Draw the doll at exactly the same scale in all three cells: standing upright it would be about 360 pixels tall. All three rest on the same invisible horizontal ground line about 110 pixels above the bottom edge of the image; do not draw the ground. Each drawing is centered in its own cell, with at least 100 pixels of empty grey between neighbouring drawings and at least 60 pixels from the image edges; nothing overlaps and nothing crosses into another cell. Cell 1, stunned and cracking: jolted backward by a blow, body stiff and leaning back slightly, feet still on the ground, the sickle slipping from its loosening fingers, a jagged crack splitting the round mask from top to bottom with faint amber light leaking through the crack, a few straws springing loose from the head. Cell 2, collapsing: the mask is gone completely, with no mask and no mask pieces anywhere in this cell, leaving the bare shaggy straw head bursting open; the knees buckle and fold, the body crumples downward and slightly backward to about half its standing height, arms limp, the sickle dropped on the ground beside the feet, the cape sliding off one shoulder, a few loose straws scattering close to the body. Cell 3, the remains: a low flattened heap of loose straw lying on the ground with the grey-teal cape draped over it, the cord bindings undone, the red-brown ribbon trailing out of the heap, the small sickle lying flat on the ground in front of it; about three times wider than it is tall; no mask, no glow, nothing floating. No ground plane, no cast shadow, no background, no motion lines, no effects. No text, no letters, no numbers, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Landscape canvas 1536x1024. Save the image as straw-doll-death.png
```

## B4｜straw-doll-mask-shards.png｜草偶面具碎片＋稻草束 8 件（粒子貼圖）｜#34

```
Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork with visible wood grain and straw texture, no black outlines, not flat vector art, no cel shading; muted palette of misty grey-teal, ash grey and faded ochre, gold only as a tiny accent; soft cool moonlight from the upper left, warm faded-ochre highlights on the upper-left edges, gentle shading toward the lower right. A set of eight separate loose pieces for a particle effect, all broken off a small straw doll whose face was covered by a round, flat, pale grey weathered wooden mask with one round eye hole. Arrange the pieces in two rows of four, each piece centered in its own space, with at least 120 pixels of empty grey between neighbouring pieces and at least 100 pixels from the image edges; nothing overlaps or touches. Top row, from left to right: (1) the front half of the broken round wooden mask, containing the round eye hole, split along a jagged vertical crack, with a faint dying amber glow inside the eye hole; (2) the back half of the same broken mask, plain, with a matching jagged edge; (3) a small curved splinter of the mask; (4) a tiny triangular chip of the mask. Bottom row, from left to right: (5) a loose bundle of pale ochre straw stalks bent in the middle; (6) a short tuft of straw with a frayed brown cord around it; (7) three or four single long straw stalks lying loosely together; (8) a short torn piece of faded red-brown cloth ribbon. Each mask half is about 240 pixels across and about 25 pixels thick at the broken edge, shown from a slight three-quarter angle so the curved outer surface and the edge thickness are both visible; the straw pieces are about 200 to 260 pixels long. No doll, no body, no ground, no cast shadows, no motion lines. No text, no letters, no numbers, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Landscape canvas 1536x1024. Save the image as straw-doll-mask-shards.png
```

## B5｜straw-doll-attack.png｜草偶攻擊 3 格（預備、出手、收招）｜#35

```
Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork with visible straw and cloth texture, no black outlines, not flat vector art, no cel shading; muted palette of misty grey-teal, ash grey and faded ochre, gold only as a tiny accent; soft cool moonlight from the upper left, warm faded-ochre highlights on the upper-left edges, gentle shading toward the lower right. The character is a small straw doll creature from a misty forest, shown in strict side view facing right: a body and limbs made of bundled pale ochre straw tied with brown cord at the wrists, waist and ankles; a large shaggy straw head gathered into a spiky tuft at the top and tied with cord, with a long faded red-brown cloth ribbon trailing from the knot; a round, flat, pale grey weathered wooden mask covering the front of its head, seen edge-on in profile, with fine cracks and one round eye hole that glows soft amber; a ragged hooded grey-teal cloth cape over its shoulders and back; small woven straw feet; a small rusty iron sickle with a long hooked blade held in its front hand. Same design, proportions and colours in every cell. Three animation frames of one sickle attack, arranged in one horizontal row of three equal cells, each cell 512 pixels wide, from left to right. Draw the doll at exactly the same scale in all three cells: standing upright it would be about 360 pixels tall. All three stand on the same invisible horizontal ground line about 110 pixels above the bottom edge of the image; do not draw the ground. Each pose is centered in its own cell, with at least 100 pixels of empty grey between neighbouring poses and at least 60 pixels from the image edges; nothing overlaps and nothing crosses into another cell. Cell 1, wind-up: the doll crouches a little and coils backward, weight on the back foot, torso leaning back and twisted away, the sickle raised high behind its head with the blade pointing backward, the free arm reaching forward for balance, the cape lifting, the amber eye glowing a little brighter. Cell 2, strike: the doll lunges forward into a wide stride with the front foot planted far ahead, torso leaning forward and low, the sickle arm fully extended in a low sweeping cut in front of its body with the blade at knee-to-waist height and its tip about 170 pixels in front of the front foot, the cape and ribbon whipping backward. Cell 3, recovery: right after the swing, off-balance and open to a counterattack: torso hunched forward, the sickle hanging low near the ground beside the front foot, the free arm dangling, head and mask drooping a little, weight still on the front foot, the cape settling down. No slash trail, no motion lines, no speed lines, no effects of any kind. No ground plane, no cast shadow, no background. No text, no letters, no numbers, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Landscape canvas 1536x1024. Save the image as straw-doll-attack.png
```

## B6｜sickle-slash.png｜鐮刀刀光 3 格（起、滿、散）｜#35

```
Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted palette of misty grey-teal, ash grey and faded ochre, no gold. Three animation frames of a soft swinging-blade trail effect, for a small sickle swung from high behind down to low in front by a character facing right, arranged in one horizontal row of three equal cells, each cell 512 pixels wide, from left to right. Each trail is centered in its own cell, with at least 100 pixels of empty grey between neighbouring trails and at least 60 pixels from the image edges; nothing overlaps. Cell 1, starting: a thin, short crescent streak in the upper left part of its cell, just beginning to curve downward. Cell 2, full slash: a wide crescent arc sweeping from the upper left down to the lower right, about 380 pixels across, thickest in the middle and tapering to sharp points at both ends. Cell 3, fading: the same arc breaking apart and thinning into wisps of pale mist with a few tiny bits of straw drifting off it. The trail looks like a brushed streak of translucent pale ash-white mist with a faint faded-ochre edge, slightly brighter along its leading edge; not bright gold, not neon, no sparkles, no stars, no hard outline. No sickle, no character, no ground, no cast shadow. No text, no letters, no numbers, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Landscape canvas 1536x1024. Save the image as sickle-slash.png
```

所有提示詞都沒有引用任何現有遊戲、作品、角色或品牌名稱。

---

## 四、驗收（美術總監審 CI 截圖時看）

- [ ] 頭目倒下全程沒有整張旋轉、沒有非等比壓扁；腳、膝蓋、殘骸底邊貼地，沒有斜的直線底邊
- [ ] 落地那一下有頓幀、震動、灰塵，看得出「砸」下去
- [ ] 碎石一顆一顆，落地彈一次就停，地上沒有拖影條紋
- [ ] 守像倒下後還看得出石頭紋理，不是深色剪影；對話中殘骸留著
- [ ] 草偶死亡沒有兩個面具同時出現；碎片各自飛、各自落地；身體不沉進地面
- [ ] 第二到七夜的敵人死亡不噴稻草面具
- [ ] 草偶攻擊看得出「往後拉 → 停一拍 → 出手 → 收招喘一下」；出手沒有瞬移跳格
- [ ] CI 加一張「草偶出手第 80 ms」和「頭目倒下第 600 ms、1500 ms」截圖（目前只截倒下 900 ms 一張，看不出落地瞬間）

## 五、素材清單要更新的地方（交 B 圖、整合後由技術美術改 `docs/art-asset-spec.md`）

- 霧林草偶：攻擊前搖（B5）、死亡（B3、B4）：待製作 → 圖到後改待整合；受擊仍缺
- 石門守像：倒下演出（B1、B2）：待製作 → 圖到後改待整合
- 本次依指示只寫文件，`qianye/chatgpt-queue.md` 沒有動，請總監或技術美術把 B1–B6 登記進去
