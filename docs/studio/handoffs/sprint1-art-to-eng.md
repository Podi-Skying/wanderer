# Sprint 1 美術→程式交接單：荊棘、石門、競技場牆、頭目特效、小特效（任務 #5–#8）

**交件：** 美術與動畫部（技術美術），2026-12-17
**原圖：** `qianye/art/incoming/` 的 thorn-bramble.png、stone-gate-backdrop.png、boss-vfx.png、small-vfx.png
**輸出：** `godot/assets/fx/`（特效、荊棘）＋ `fx.json`；`godot/assets/environment/gate/`（石門、石柱）＋ `gate.json`
**美術部沒有改任何 .gd、data/ 檔案，沒有 commit。**

## 一、共通說明

- 所有座標都是**原圖像素**，左上角為 (0,0)。程式顯示時乘上建議的縮放比例。
- 每張圖四邊都留 24 像素透明（規定 ≥16）。例外：`thorns_*_tile.png` 是左右無縫拼接用，故意碰到左右邊，只有上下留空。
- 所有建議顯示尺寸都**小於原圖**（沒有放大）。縮小到 0.5 倍以下的圖（荊棘、星火、命中火花、燈蛾粉、光球）請開 mipmap：匯入設定 `mipmaps/generate = true`，節點 `texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS`，不然會閃爍、鋸齒。
- 去背方式：
  - **實體**（石頭、荊棘、面具、石門）：照 `tools/key_background.py` 的規則硬去背，邊緣有 1–2 像素柔邊。
  - **發光、霧、煙**：用「最小 alpha 反混色」從灰底還原出半透明的光，光暈是柔和漸層，不是硬邊；邊緣顏色已經往外推離灰色，**沒有灰邊**（在 #1d2a2e、黑底、深青灰底上檢查過）。
  - 落石、碎石的速度線和薄塵是半透明，石頭本體不透明。
- 混色方式：「一般」＝ Godot 預設 Mix；「相加」＝ `CanvasItemMaterial.blend_mode = BLEND_MODE_ADD`。相加的圖靠近點亮的燈臺時請一起算進 `lighting.gd` 的減光，避免過曝（任務 #9）。
- json 欄位：`w`、`h` 圖片寬高；`center` 圖片中心；`base_center` 底部中心（不透明部分最下緣那一列的水平中心）；`mass_center` alpha 加權重心；`hot_spot` 最亮的點；其他特殊欄位見各項。

## 二、檔案清單

### 荊棘（任務 #5，取代 night_level.gd 的荊棘三角形）

| 檔案 | 尺寸 | 錨點 | 建議顯示 | 混色 |
|---|---|---|---|---|
| `assets/fx/thorns_down.png` | 1052×507 | 地面線 `ground_y` 482，`base_center` (526,482)；畫面內圖案範圍 x 40–1012 | 縮放 k = 荊棘列寬 ÷ 1004（90–110 寬的列約 0.09–0.11）。收起時圖案高約 15 px | 一般 |
| `assets/fx/thorns_up.png` | 1052×507 | 同上；圖案範圍 x 24–1028 | 同一個 k；伸出時圖案高約 45–50 px（主角 120 px 的 40%） | 一般 |
| `assets/fx/thorns_down_tile.png` | 719×507 | `ground_y` 482；左右可無縫重複 | 要固定縮放（例如 0.12）鋪滿較寬的列時用，`draw_texture_rect` 開 tile 或用 region 重複 | 一般 |
| `assets/fx/thorns_up_tile.png` | 757×507 | 同上 | 同上 | 一般 |

- **收起和伸出兩張是同一個畫布、同一條地面線**，換圖時 `Rect2` 完全不用變：`Rect2(row.x + row.width/2 - 526*k, G - 482*k, 1052*k, 507*k)`。
- 不用 tile 版時，兩端是自然收尖的草葉，相鄰兩列並排也不會有明顯的縫；若要接成更長一排，建議每段重疊約 40×k 像素。
- tile 版接縫處是兩端交叉淡入，伸出版在原尺寸看會有一點點重影，縮到 0.12 以下看不出來。

### 石門與競技場牆（任務 #6，取代 `_draw_stone_gate()` 的方塊和 `draw_rect` 石牆）

| 檔案 | 尺寸 | 錨點 | 建議顯示 | 混色 |
|---|---|---|---|---|
| `assets/environment/gate/stone_gate.png` | 960×964 | `base_center` (480,937) 對地面 G；門縫 x = 481 | 0.5 倍 → 480×482，石門圖案約 456 寬、458 高，比守像（約 400 高）高一截 | 一般，建議 `modulate` 約 (0.7,0.72,0.72)，讓背景石門比守像暗、守像才跳得出來 |
| `assets/environment/gate/stone_gate_lit.png` | 960×964 | 完全同上 | 同上，同一個 Rect 疊在 stone_gate 上面，打倒頭目後 alpha 0→1 淡入約 1.5 秒 | 一般（同樣的 modulate；發光的符文、門縫本身就夠亮） |
| `assets/environment/gate/arena_pillar.png` | 287×771 | `base_center` (143,745) 對地面；柱身朝競技場那一側的邊 `inner_edge_x` 227 | 0.58 倍 → 166×447，石柱圖案約 420 高，和現在 420 高的牆一樣；把 `inner_edge_x*0.58` 對齊碰撞牆內側。右邊牆用水平翻轉 | 一般，同石門的 modulate |

- `stone_gate` 和 `stone_gate_lit` **尺寸、對位一模一樣**：門外的石頭、藤蔓、柱子是同一份像素，只有門板（符文、門縫、門縫底下的光）換成發光版，交界處羽化過。
- 石門是頭目**身後的背景層**，z 要比守像低。

### 頭目招式特效（任務 #7，boss/stone_gate.gd）

| 檔案 | 尺寸 | 錨點 | 建議顯示 | 混色 | 取代 |
|---|---|---|---|---|---|
| `assets/fx/fall_rock.png` | 321×509 | 石塊本體中心 `rock_center` (167,328)，本體約 213×272；上方是半透明速度線 | 0.33 倍 → 106×168（石塊約 70×90）。`rock_center` 對 `(rock.x, rock.y)` | 一般 | 頭目落石五角形 |
| `assets/fx/rock_chips.png` | 405×277 | `center` (202,138) | 0.4–0.5 倍（162–203 寬），可翻轉、旋轉、淡出 | 一般 | 頭目崩落時 `_draw_fall()` 的五角形碎塊；落石落地時也可以放一團 |
| `assets/fx/mist_wave.png` | 680×316 | `base_center` (340,287) 對地面 | 往外推的霧波：0.3 倍 → 204×95，右邊用原圖、左邊水平翻轉；預備（telegraph）時從 0.3 長到 0.6，alpha 0.35→0.8 | 一般 | 霧波橢圓（預備和推出的兩顆） |
| `assets/fx/slam_crack.png` | 545×153 | 裂縫線 `line_y` 76；錨點用 (272,76) 對 G−4 | 砸地範圍左右各一張：0.72 倍 → 392×110（圖案約 358 寬，剛好蓋 reach 360），左邊水平翻轉；alpha 從 0.5 漸到 1.0（驗收要求預警 ≥0.5） | 相加 | 砸地預警矩形和斜線 |
| `assets/fx/gold_orb.png` | 412×187 | 光球頭 `hot_spot` (349,105)；圖朝右飛，尾巴在左 | 0.4 倍 → 165×75，光球頭約 40 px；依飛行方向旋轉，`hot_spot` 對光球位置 | 相加 | 頭目光球（兩個圓圈） |
| `assets/fx/impact_dust.png` | 492×314 | `base_center` (246,282) 對地面 | 落石、光球落地：0.35–0.45 倍；頭目崩落左右各一團 0.5–0.6 倍，左邊翻轉，alpha 照現在的 `sin(dust*PI)` 曲線 | 一般 | 灰塵橢圓（`_draw_fall` 兩側的灰塵） |

- **落石陰影橢圓沒有對應素材**（素材表裡沒有畫）。暫時用 `ground_warn.png`（見下）當落點預警：0.2→0.3 倍隨 progress 變大，alpha 0.5→1.0，相加。正式的陰影圖請 Kai 生成，提示詞在第四節。
- 光球落點的橢圓、`volley_marks` 的落點橢圓也用 `ground_warn.png`，0.2–0.25 倍。
- 衝撞（charge）預警的大矩形不在這次清單裡：建議沿衝撞路線並排 2–3 張 `ground_warn.png`（0.3 倍、間距約 130 px），不要拉寬單張。

### 小特效（任務 #8）

| 檔案 | 尺寸 | 錨點 | 建議顯示 | 混色 | 取代 |
|---|---|---|---|---|---|
| `assets/fx/star_spark.png` | 439×272 | 星芒中心 `hot_spot` (313,137)；尾巴在左 | 0.18 倍 → 79×49（星芒約 45 px），依飛行方向旋轉；保留原本的 PointLight2D | 相加 | 星火圓圈（level/starfire.gd） |
| `assets/fx/straw_scraps.png` | 487×344 | `center` (243,172) | 0.25×size_scale → 約 122×86；死亡時從身體中心放大到 1.1 倍、往下飄、淡出（DOLL_DEATH_MS） | 一般 | 草偶死亡碎屑線（straw_doll.gd） |
| `assets/fx/night_shell.png` | 531×502 | 環心 `ring_center` (263,270)，環半徑 `ring_radius` 182 | 縮放 = 想要的半徑 ÷ 182：草偶 62×size_scale → 0.34（180×171）；頭目門心 40 → 0.22；alpha 0.35→0.95 跟著 shell_progress | 一般（想要更亮可改相加） | 夜殼環（straw_doll.gd、stone_gate.gd 的 `draw_arc`） |
| `assets/fx/ground_warn.png` | 488×174 | 光條 `line_y` 126，錨點 (244,126) 對地面 | 草偶出手預警：0.3 倍 → 146×52（光條約 130 寬 = hit_reach 130），朝向那一側；alpha 0.5→1.0 | 相加 | 草偶預警矩形；另外兼任落石、光球落點預警 |
| `assets/fx/hit_spark.png` | 412×350 | 爆點 `hot_spot` (240,178) | 0.2 倍 → 82×70，命中瞬間 80–120 ms，隨機旋轉 | 相加 | 命中火花（main.gd 打到敵人那一刻） |
| `assets/fx/moth_dust.png` | 530×358 | `center` (265,179) | 0.22 倍 → 117×79，燈蛾死亡時放在身體位置，往下飄、淡出 | 相加 | 燈蛾死亡的光圈和小點（lantern_moth.gd `_draw_falling`） |

## 三、在遊戲畫面上的檢查

用上面的縮放比例，在 1280×720、背景 #1d2a2e、地面 y=600 的假畫面上擺過一次：
- 荊棘、石門、石柱、落石、碎石、面具碎片在深色背景上都看得清楚，沒有灰邊。
- 石門和石柱的石頭偏亮，不壓暗會比守像還搶眼，所以建議 modulate 約 0.7。
- 相加的特效（砸地裂縫、光球、星火、命中火花）亮度夠，不會一整片白；靠近點亮燈臺時要納入減光。
- `ground_warn` 在 0.3 倍時比較細，若 QA 覺得看不清楚，可以加到 0.35 或把 alpha 拉滿，不要放大到超過 1 倍。

## 四、有問題的素材和重畫提示詞

| 素材 | 問題 | 嚴重度 | 處理 |
|---|---|---|---|
| `arena_pillar.png` | 原圖的柱子和門框、拱頂連在一起，**切不乾淨**：朝競技場那一側是手動沿柱身直切，線腳和底座的苔蘚被切成直邊；頂部切在柱頭上緣，左上角帶一小塊拱頂殘塊。縮到 0.58 倍還算能用，近看看得出切邊 | P3 | 先用這張；請 Kai 用提示詞 A 生成 arena-pillar.png，美術部再切一次 |
| 落石陰影 | 素材表沒有這一項 | P2（驗收要求看不到程式橢圓） | 先用 `ground_warn.png` 代替；請 Kai 用提示詞 B 生成 rock-shadow.png |
| `stone_gate_lit.png` | 發光版門板來自 ChatGPT 另畫的右半張，符文筆畫和未亮版有細微差異（右排幾個符文的筆畫不完全一樣），淡入時會輕微變形 | P4 | 1.5 秒淡入時看不出來，不處理 |
| `thorns_*_tile.png` | 接縫處交叉淡入，伸出版原尺寸有輕微重影；且故意碰到左右邊 | P4 | 縮小後看不出；只在需要鋪長排時用 |

四張原圖本身**沒有任何一件被圖邊切到**，六＋六項特效、兩種荊棘、兩張石門都完整。

### 提示詞 A：arena-pillar.png

```
Hand-painted dark fairy-tale storybook style, soft painterly brushwork, no black outlines, not flat vector art; palette of misty grey-teal, ash grey and faded ochre, gold only as a tiny accent. A single freestanding ancient stone pillar for a 2D side-scrolling game, matching a mossy ruined stone gate: a square base of stacked weathered stone blocks with moss, a tall octagonal shaft with two carved ring moldings, one carved four-pointed star-flower relief and one diamond relief, a squared capital with a flat top, a few ivy vines hanging down the left side only. Straight front view, no perspective tilt. The pillar is complete and stands alone: nothing attached on either side, no arch, no wall or door behind it, no ground plane, no cast shadow. One pillar only, centered, filling about 80% of the image height, with at least 80 pixels of empty background on every side. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Portrait canvas 1024x1536. Save the image as arena-pillar.png
```

### 提示詞 B：rock-shadow.png

```
Hand-painted dark fairy-tale storybook style, soft painterly brushwork, no black outlines, not flat vector art; palette of misty grey-teal, ash grey and faded ochre, no gold. Three ground shadow decals for a falling boulder in a 2D side-scrolling game, arranged in one horizontal row of three cells, left to right, with wide empty space between them and nothing overlapping: (1) a small, faint, very flat oval shadow; (2) a medium, darker flat oval shadow with a few tiny pebbles and a little dust at its rim; (3) a large, dark flat oval shadow with a thin ring of kicked-up dust. Seen from the side at ground level, so each oval is about five times wider than it is tall. Dark ash-teal shadows with soft feathered edges, no hard outline, no ground line, nothing else in the image. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Landscape canvas 1536x1024. Save the image as rock-shadow.png
```

## 五、程式部驗收時請注意

- 換完後截圖裡不應該再有：荊棘三角形、石門方塊、競技場牆方塊、落石五角形、灰塵／霧波橢圓、砸地預警矩形、光球圓圈、星火圓圈、草偶碎屑線、夜殼 `draw_arc`、草偶預警矩形。落石陰影在新圖到之前改用 `ground_warn.png`。
- 任何一張圖的顯示寬高都不要超過 json 裡的 `w`、`h`（不准放大）。
- 頭目心核的圓（`draw_circle(heart, 14.0, ...)`）、頭目受擊外圈 `draw_arc`、施法光環 `_draw_cast_aura` 不在這次素材裡，之後要另出圖；這輪可以先用 `star_spark.png`（心核，相加，0.12 倍）和 `night_shell.png`（外圈）頂著。
