# Sprint 3 程式部：白貓主角的頭部與四肢（美術 A 類）

- 分支：`claude/sprint3`，commit `a8f5e04`
- 依據：`docs/studio/handoffs/sprint3-art-cat.md` 第二節 A1–A12（美術總監），數值起點 `/mnt/project-files/qianye/art/mockups/cat-rig/cat-rig-proposed.json`；遊戲總監截圖 `qianye/screens/kai-1218-cat-rig.png`
- 交給：美術總監（第 3 節截圖、第 2 節和美術數值不同處）、技術美術（第 5 節新部件接口、A13 擦袖子還沒做）、QA
- 範圍：只改骨架資料、骨架繪製的一個常數、測試和截圖工具。沒有動美術圖檔（`cat-parts.png` 沒改）、關卡、攻擊判定和傷害數值（攻擊判定在 `tuning.gd`，不受出爪的手影響）。
- 注意：`docs/studio/handoffs/sprint3-art-cat.md`、`sprint3-art-round2.md` 在工作目錄裡但還沒 commit（美術部的檔案，程式部沒動）。

## CI

| run id | commit | 結果 |
|---|---|---|
| **50086390331** | **a8f5e04** | **成功：邏輯測試 76／76（新加 1 項）；第一夜、讀檔接結尾、第二到第七夜 SMOKE_OK 都 finished true；死亡檢查跑 `DEATH_TRACE ok`（被打那一格身體 -16.2 度，條件 ≤ -15）；新截圖 `CAT_POSES ok 19`** |

## 1. 改了什麼

| 檔案 | 內容 |
|---|---|
| `godot/assets/characters/cat/cat-rig.json` | 以 `cat-rig-proposed.json` 為底（A1–A10 全部），再加第 2 節的補修 |
| `godot/scripts/player/cat_rig_view.gd` | `BACK_TINT` `#A4A4B2` → `#C2C2CC`（A6）；新增 `show_pose(clip, t01)`（直接擺到某一格，截圖工具用，遊戲照舊用 `play()`） |
| `godot/scripts/systems/cat_rig.gd` | 新增 `part_bottom()`：用部件圖的不透明像素算某部件在某姿勢下最低點（骨頭關節點量不到靴底外形） |
| `godot/tests/run_tests.gd` | 新測試 `_test_cat_rig_art`（見下） |
| `godot/tools/cat_pose_sheet.gd`、`.github/scripts/cat_sheet.py`、`.github/workflows/godot.yml` | CI 截圖加「白貓動作」一組（第 3 節）。`tools/*` 不會匯出到網頁版 |

骨架資料重點（數值照美術 A1–A10）：
- **A1 疊放**：`hood`、`head` 移到 `cloak` 前畫，披肩高領蓋住頸下的毛。
- **A2 兜帽**：`scale` 1.0 → 1.22、`at` [118,128] → [130,154]，兜帽金邊繞在臉後面。
- **A3 頭的世界角度**（身體＋頭）：hurt、hurt_back、down 前三格、dash、attack3 收到 ±25 度內（改前最多 -57 度朝天）。
- **A4 站姿**：idle 兩靴錯開 9.2 px（改前 3.5 px），呼吸時膝蓋微彎。
- **A5、A7、A9 後手臂與跑跳**：手臂部件 0 度時手肘已彎 90 度，所以「垂下的前臂」要給 `foreB` +60～+90；跑步步幅收小、觸地格貼地。
- **A8 三段爪擊**：改由後手出爪、前手提燈；燈籠世界角度最大 24 度（改前 185 度倒立）。
- **A10**：hurt、hurt_back 最後一格等於新的 idle 第一格。

### 新測試 `_test_cat_rig_art`（每一條對應美術文件第一節的問題編號）
- 疊放：`hood` < `head` < `cloak` < `upperF`（問題 1、2）
- 12 個動作每 1/60 取樣：頭的世界角度在 -26～36 度（問題 3）；燈籠世界角度 |≤ 70| 度（問題 8）
- idle、cast、hurt、hurt_back、jump 的後前臂世界角度 30～120 度，不從胸前冒出灰爪（問題 9a）
- idle 兩靴錯開 ≥ 6 px（問題 10）
- 用 `cat-parts.png` 的不透明像素量靴底：idle 兩格、run 觸地格、cast、hurt 踉蹌和最後一格、attack1 起手、down 後仰和跪定，靴底離地都在 ±8 原圖像素（約 ±1.2 px）內（問題 10、10b）
- `BACK_TINT` 乘數 ≥ 0.74、偏冷（問題 9b）

原有的死亡、受傷測試（`_test_player_death_timeline`、`_test_player_hurt`）照常通過：down 0→600 ms 身體轉 ≥ 25 度、頭低 ≥ 5 px、跪地兩靴貼地；hurt 第一格後仰 ≥ 15 度、踉蹌格兩靴貼地、最後一格接回 idle。

## 2. 和美術數值不同的地方

本機用美術的 `compose_rig.py` 合成器（和 Godot 截圖一致）把 proposed 全部動作每格看過、量過靴底，補了這幾處：

1. **施法 `cast` 的後手臂**（美術註明 cast 沒改）：t0 原本沒有 `upperB／foreB`（= 0，前臂水平往前），提燈手下面冒出一隻灰爪（問題 9a 同一個原因）。照 A5 的規則補：t0 `upperB 8, foreB 70`；t0.35、t1 `foreB 60`（`upperB` 30／24 不變）。
2. **hurt、hurt_back 前三格（t0、t0.2、t0.55）的後手臂**：同上，補 `upperB 8, foreB 70`；t0.8 照美術的 `6／60`。
3. **後靴腳跟陷地約 2 px**（改前就有，不是 proposed 造成的）：小腿往後斜時靴跟朝下。靴子往前平放，靴底落在 0 到 -2 原圖像素：
   - attack1 t0、t0.18：`bootB -14`（原 0，靴底 +12／+14 → 0）
   - down t0、t0.22、t0.42：`bootB -16`（原 0，+16／+14／+14 → 0／-2／0）。只改靴子角度，down 的關節位置、時間表、死亡測試都不受影響
   - cast t0.35、t1：`bootB -12`（+12 → 0）
4. 其餘數值和 `cat-rig-proposed.json` 一樣。

沒改、但看到的：
- attack1 t0／t0.18 前靴浮空約 12～20 原圖像素（約 2～3 px）、attack2 t1 前靴浮空約 12：前腳在跨步，改前就是這樣，沒動。
- hurt_back t0.55 後靴陷地 8 原圖像素（約 1 px），在 ±8 邊界上，沒動。

## 3. 截圖檢查

新截圖點（CI「畫面截圖」最後一段）：`tools/cat_pose_sheet.gd` 用遊戲同一個 `CatRigView`（同部件圖、同 `cat-rig.json`、同後側顏色）擺 19 格，部件圖原始像素 1:1（骨架 0.5 倍，不放大），中灰底（和美術示意圖同底色）：idle 0、idle 0.5、run 0／0.25／0.5、jump 1、fall 0、dash 1、attack1 0.18／0.36、attack2 0.36、attack3 0.18／0.36、cast 0.35、hurt 0、hurt 0.55、hurt_back 0、down 0.22、down 1（跪定）；另外一排遊戲大小（0.145）。記錄裡是 `cat-poses1`～`cat-poses4`、`cat-game_x2`（遊戲大小放大 2 倍只是給人看）。

給美術總監的檔案：`/mnt/project-files/qianye/screens/sprint3-cat/`
- `01`～`04`：19 格 1:1；`05`：遊戲大小 ×2；`06`：遊戲裡 `fx_death_600`（跪定）、`fx_death_1200`（星砂）×2；`07`：第一夜遊戲內特寫；`08`：遊戲內 `fx_hurt_0` 原圖

逐格看過（run 50086390331），和美術改後示意圖 `02`–`06` 下排一致：
- **頭、兜帽**：所有格兜帽都包在頭後，金邊從額頭上方繞到臉頰後，不再像貝雷帽或頭冠；耳朵在兜帽前面。
- **脖子、披肩**：頸下的毛被披肩高領蓋住，頭從領口出來；hurt 0、down 0.22 後仰時臉朝斜上方，不是朝天。
- **手臂**：idle、跑步、跳、施法、受傷不再有灰爪從胸前冒出；attack1 0.36、attack2 0.36、attack3 0.36 出爪的是淡灰藍的後手，從胸前／兜帽後伸出，沒有蓋到臉；前手燈籠一直朝下，不倒立。
- **腿、靴子**：idle 兩隻靴子前後錯開、平貼地面；run 0／0.5 觸地靴底貼線；down 1 跪定裙擺和靴子貼地。
- **後側顏色**：後手後腳是淡灰藍、後靴仍是棕色，不再是近黑。
- **遊戲內**：看了第一夜特寫（站、跑、跳、受傷）、`fx_death_600` 跪定、`fx_death_1200` 星砂淡出、`fx_hurt_0`，主角大小、腳底位置和改前一樣；其他夜晚、HUD 截圖這一輪沒逐張看（這次沒動那些程式）。

A 類改不掉的（和美術文件結論一致，畫面上還看得到）：上衣是 3/4 正面而頭是正側面；裙子跟身體一起像硬板轉（dash 1、attack3 0.36、hurt 最明顯）；dash 1、attack3 0.36 身體後側還看得到一段米色袖子（應是上衣部件自帶的袖子，問題 5，等技術美術 A13 擦掉後再確認）；手臂轉大角度時袖口平切口看得到（attack1 0.36、dash 1 的後臂）；尾巴整片轉。

## 4. 剩下的

- **A13（技術美術）**：`cat-parts.png` 的 `torso` 擦掉背後那條袖子。程式不用改（同尺寸同位置，`cat-parts.json` 不變）；換圖後 CI 的 `cat-poses` 會直接看到。
- **C1–C3 新部件圖**還沒生成，見第 5 節。
- 美術審截圖（DoD「美術總監審過畫面」）。

## 5. B 類新部件（C1–C3）到了以後怎麼接

程式現在完全照 `cat-rig.json`（骨頭、樞紐點、疊放、動作）和 `cat-parts.json`／`cat-parts.png`（部件切圖）畫，加骨頭、換部件不用改繪製程式；要改的是資料、少數寫死骨頭名的地方和兩個小功能。

### 5.1 技術美術：切圖
- 原圖放 `qianye/art/incoming/`（`cat-side-model.png`、`cat-parts-body.png`、`cat-parts-limbs.png`）。
- 比例以 C1 為準：C2、C3 每件先縮放到和 C1 同大小，再切。
- 輸出 **新的** `godot/assets/characters/cat/cat-parts.png`＋`cat-parts.json`（舊的先改名 `cat-parts-v1.*` 留著，方便對照）。格式和現在一樣（TexturePacker hash：`frames[名字].frame {x,y,w,h}`，`rotated` false、不 trim），整張縮成原圖 0.5 倍（`atlasScale` 0.5）。每件四邊留 ≥ 16 px 透明（品質標準第四條）。
- 部件名（程式和美術用同一組）：`head`（戴兜帽、睜眼）、`head_closed`（閉眼，同輪廓同大小）、`chest`、`skirtF`、`skirtB`、`cloakBack`、`mantle`、`upperarm`、`forearm`、`paw_relax`、`paw_grip`、`paw_claw`、`thigh`、`shin`、`boot`、`tail1`、`tail2`、`tail3`、`lantern`（沿用）。前後手腳**用同一張圖**，後側由 `back: true` 染色。
- 每件交一個 **pivot**（原圖像素、部件左上為原點）：**關節圓心**，不是部件邊緣。手腳部件都是「直直往下」畫，pivot 在上端圓心；另外交 **子骨頭接點 `at`**（例如 `upperarm` 的肘圓心、`thigh` 的膝圓心、`shin` 的踝圓心、`chest` 的兩肩和頸、`hips` 的兩髖和尾根）。寫成一張表（部件、pivot、各接點）給程式部，或直接填進 `cat-rig.json` 的 `bones`。
- 檢查：每件放到 Godot 前先用 `python3 /mnt/project-files/qianye/art/mockups/cat-rig/compose_rig.py` 那套合成看 idle。

### 5.2 程式部：骨架資料
- 新 `bones`（照美術第二節 B 類）：`hips`（根，腰帶高度）→ `chest` → `head`、`mantle`、`cloakBack`、`upperF／B` → `foreF／B` → `pawF／B` → `lantern`（hang）；`hips` → `skirtF`、`skirtB`、`thighF／B` → `shinF／B` → `bootF／B`；`hips` → `tail1` → `tail2` → `tail3`。`hipHeight` 照新圖量。
- `drawOrder`：`cloakBack, upperB, foreB, pawB, tail1, tail2, tail3, thighB, shinB, bootB, skirtB, thighF, shinF, bootF, hips, chest, skirtF, head, upperF, foreF, pawF, lantern, mantle`。
- 12 個動作重寫（0 度＝直臂直腿，彎肘彎膝是正的小角度）；第 1 節的測試條件照用（頭角度、燈籠、靴底貼地、兩靴錯開），骨頭名換掉即可。`hurt`／`down` 的測試條件（第一格後仰 ≥ 15 度、down 600 ms 轉 ≥ 25 度、跪地貼地）照舊。
- 要新加的程式（約 1 天）：
  1. **跟隨骨頭**：`skirtF` 跟 `thighF`、`skirtB` 跟 `thighB` 的角度 ×0.35。做法：`bones` 加 `"follow": {"bone": "thighF", "k": 0.35}`，`CatRig.solve()` 和 `CatRigView.bake_clip()` 在算角度時加上 `k ×` 被跟隨骨頭的動作角度；加測試。
  2. **換爪的圖**：`pawF` 平常 `paw_grip`（提燈）、`pawB` 平常 `paw_relax`，出爪那段換 `paw_claw`；`head` 受傷、眨眼換 `head_closed`。做法：動作 key 加 `"parts": {"pawB": "paw_claw"}`，烘焙成 AnimationPlayer 的 `texture:region` 軌道（`set_lantern()` 換貼圖的同一種方法）。
- 寫死骨頭名、要一起改的地方：`PlayerDeath.MOTE_BONES`（`head, hood, cloak, torso, tail, bootF, bootB` → `head, mantle, cloakBack, chest, tail2, bootF, bootB`）；`main.gd` 819 行（`bootB` 揚塵，不變）、1082 行（`lantern` 煙，不變）、1253 行（`torso` → `hips` 或 `chest`，死亡檢查跑量被打那一格的身體角度）；`CatRigView` 的 `lantern`（不變）；`_test_rig_data` 的骨頭數 18 → 新數字。
- 截圖：`tools/cat_pose_sheet.gd` 不用改（只用動作名），換完直接看 CI 的 `cat-poses`。
