# Astra 全城大地圖美術方向與第一切片素材規格

- **對應工作單**：`docs/studio/inbox/gemini/WO-001-city-art-and-hitfeel.md`
- **撰寫**：設計與美術總監 Gemini
- **基準參考**：`docs/studio/quality.md`、`docs/studio/departments/art.md`、`docs/side-scroller-art-direction.md`、`godot/data/nights.json`、`godot/scripts/level/room_level.gd`
- **狀態**：待總監審核定稿（不改動現有程式與素材檔）

---

## 一、全城五區美術方向（含相鄰區過渡）

全城延續「**手繪暗黑童話繪本風、柔和筆觸、不描黑邊、不帶平面向量感**」基準，並依現有 `godot/data/nights.json` 色盤收斂出五區識別。全域共用兩條不可違背的色彩紀律：
- **危險紅（專用）**：`#9E3A36`（暗血朱紅）與邊緣高光 `#C9584E`，僅用於敵人預警、荊棘、尖刺、傷害火花，嚴禁作為城區裝飾色。
- **焦點金（節制）**：`#D8A85A`（琥珀燈火金）與 `#F2D28B`（星火亮核），僅用於提燈、燈臺、可互動物提示與核心敘事物件。

### 1. 城門區・沉沙門（`sandgate`）
- **主色色碼**：
- 遠景夜空 `#130F17`、遠景霧紫灰 `#B59AA8`、中景牆石 `#9D8494`
- 不可站牆體 `#1D161D`（暗層最深 `#120E13`）、可站地面上緣 `#B08AA0`、單向棧板面 `#C9A0B4`
- 織物點綴 `#6E5466`（褪色堇灰）與局部布籤暗赭 `#8E6A4E`
- **材質**：風化灰紫砂岩磚塊、被風沙磨鈍的木門閂、麻繩與殘破帆布帳篷、帶裂痕的戲台木板、鐵鏽燈架。
- **光源**：左上角冷灰月光穿透坍塌城垛（環境照度 0.35）；避難營地與燈臺處有局部暖琥珀油燈光（半徑限縮不洗白牆面）；影偶戲台處有從門縫滲出的冷薰衣草微光（`#B98AD0`，低強度）。
- **氣氛關鍵字**：風沙掩埋、難民營火、斷弦戲影、封閉壓抑。
- **相鄰區過渡**：
- **接城外「流沙古道」（`quicksand-road`）**：入口走廊地面由暖沙土 `#C69A5E` 逐間混入灰紫石板 `#B08AA0`，天空霧色從暖沙 `#E8C48E` 降飽和並轉冷至 `#C9A7B8`，城牆磚塊覆沙率由 70% 降至 20%。
- **接「鏡市」（`market`）**：東側過渡門廊與地窖通道中，灰紫砂岩塊開始夾雜磨損銅框碎片與霧面玻璃磚，環境霧氣從 `#C9A7B8` 逐漸滲入青灰水氣 `#B8DCE4`。

### 2. 鏡市（`market`）
- **主色色碼**：
- 遠景基底 `#0E1418`、遠景青霧 `#9FC4CF`、中景鏡架 `#8CB2BD`
- 不可站牆體 `#141C20`、可站地面上緣 `#8FC0CC`、單向棧板面 `#A6D2DC`
- 玻璃反光冷調 `#BFE6F0`、陳舊青銅邊 `#5E8692`
- **材質**：龜裂銀背鏡片、霧面毛玻璃隔間、潮濕石板路、漆面剝落的木質面具架、褪色絲絨帳簾、銅製天秤與貨箱。
- **光源**：多點反射的弱冷天光（從高窗與斜鏡折射，呈斜向冷青光帶，亮度封頂 0.55）；攤位偶有零星暖蠟燭點綴，但鏡面只反射霧化輪廓，不做刺眼白光。
- **氣氛關鍵字**：碎鏡迴廊、戴面具的人群、潮濕回聲、虛實難辨。
- **相鄰區過渡**：
- **接「城門區」**：從沉沙門東門進來後，地面水窪反射率增加、石磚縫出現青苔與銅屑；地下則經由「面具攤地窖」與城門區排沙暗道相連，地窖石材共用暗灰底 `#161A1E`，僅在鏡市側加上木製貨架與碎鏡箱。
- **接「星井」（`well`）**：往鏡市深井側下行時，青霧 `#9FC4CF` 深化為星夜靛 `#8F9ADF`，破碎鏡框轉為圓拱星紋石欄，空氣中出現靜止懸浮的水汽微塵。

### 3. 星井（`well`）
- **主色色碼**：
- 遠景深靛 `#0A0D1C`、遠景藍紫霧 `#8F9ADF`、中景井壁 `#7F88C9`
- 不可站牆體 `#12142A`、可站地面上緣 `#9AA6F0`、單向棧板面 `#B4BCFF`
- 濕滑藻石 `#5A63A8`、星水微光 `#DFE4FF`（極小面積高光）
- **材質**：長年滲水的深藍玄武岩環砌、覆滿濕苔的井壁凹龕、浮水木棧橋、浸泡發黑的沉船木樁、結晶鹽與細碎星砂沉積。
- **光源**：井口遠處投下的垂直幽冷星光柱（微弱藍白光束，照度 ≤ 0.5）；水底偶有微弱星砂螢光向上漫射，呈現水波焦散（caustics）但維持低對比，不遮蔽水中尖刺與墜落陷阱。
- **氣氛關鍵字**：深井迴響、潛水幽閉、星砂沉澱、孤寂歌聲。
- **相鄰區過渡**：
- **接「鏡市」**：水位線逐漸升高，鏡片改為濕潤反光的水坑與滴水石鐘乳。
- **接「墨塔書院」（`library`）**：井壁石階乾爽後，玄武岩上開始出現墨漬、石刻編號與垂吊的鐵鍊墨鉤，冷藍 `#8F9ADF` 褪為無彩碳墨灰 `#9A9A9A`。

### 4. 墨塔書院（`library`）
- **主色色碼**：
- 遠景碳黑 `#0D0D0F`、遠景墨霧 `#9A9A9A`、中景書架 `#7D7D80`
- 不可站牆體 `#121214`、可站地面上緣 `#C9C2B0`（舊羊皮紙灰米色）、單向棧板面 `#D6CDB4`
- 墨池與陰影 `#26262A`、乾涸朱砂印泥（僅限危險封印標記）`#9E3A36`
- **材質**：高聳至畫面頂端的黑檀木書架、層層堆疊的泛黃卷軸與紙頁、石膏斷柱、鐵製墨鉤鎖鏈、凝滯如鏡的黑墨池。
- **光源**：窄長高窗灑下的中性灰白散射光（`#B8B8BC`），書桌旁僅有極克制的黃銅油燈；整體幾乎去彩色化，靠「暗碳墨牆」與「灰米羊皮紙書頁頂面」拉出極高明暗邊界。
- **氣氛關鍵字**：無聲卷帙、垂吊墨線、灰白枯寂、舊紙塵埃。
- **相鄰區過渡**：
- **接「星井」**：滲水壁面變成乾燥墨痕，垂繩過渡為可勾附的鐵鏈墨鉤。
- **接「未眠宮」（`palace`）**：書塔上層穿過焚毀一半的禁書拱門後，灰白紙頁漸漸出現焦黑邊緣與微弱琥珀餘燼，色溫從冷灰 `#9A9A9A` 轉為焦褐 `#B98058`。

### 5. 未眠宮（`palace`）
- **主色色碼**：
- 遠景焦夜 `#120B08`、遠景殘銅霧 `#D69A6A`、中景殘柱 `#B98058`
- 不可站牆體 `#1E130D`、可站地面上緣 `#E0A060`、單向棧板面 `#EAB070`
- 焦木與燻黑石雕 `#3E2618`、王座餘燼亮點 `#FFB468`（嚴格限於王座背景低亮度微光）
- **材質**：龜裂的黑曜石地磚、氧化脫落的鎏金浮雕、燒焦的紅褐掛毯（降低飽和度為暗褐 `#5A3428`，絕不使用危險紅 `#9E3A36`）、碎裂鐘錶齒輪與空蕩燭台。
- **光源**：高處破穹頂落下的夕暮餘燼斜光，與大廳兩側熄滅只剩暗紅餘灰的巨型銅燭台；因為地面與牆色偏暖，**此區的危險物（尖刺、攻擊預警）必須加粗冷暗邊界再點亮朱紅，確保不與暖琥珀環境混淆**。
- **氣氛關鍵字**：失眠王庭、焦金殘燼、時間停滯、空洞威嚴。
- **相鄰區過渡**：
- **接「墨塔書院」**：由墨塔頂層的「焦頁迴廊」進入，牆面紙灰與殘柱交替出現，地面線由冷米白 `#D6CDB4` 漸變為焦金石線 `#E0A060`。

---

## 二、房間背景與地形視覺技術規格

### 1. 畫布與格網基準
- **單屏邏輯格（Cell）**：`1080 × 600` px（對應 `RoomMap` 的 `cell_w: 1080, cell_h: 600`、`origin_y: 120`；攝影機 `CAMERA_ZOOM = 1.2` 下實時可視為 `1066.7 × 600` px）。
- **多格房間倍數**：`[w, h]` 格對應 `(1080 * w) × (600 * h)` px（如 `[1, 2]` 豎井為 `1080 × 1200`；`[2, 1]` 長廊為 `2160 × 600`）。
- **原圖輸出與「不放大」紅線（`quality.md`）**：
- 單屏房間背景原圖：ChatGPT 生成 `1536 × 1024` 後，技術美術依 `16:9`／`9:5` 裁切保留 **`1296 × 720` px**（或保留 `1536 × 864` px，匯入壓縮為 WebP），在遊戲內縮放比約 `0.75–0.83`，嚴格符合 `display_size <= source_size`（永不放大變糊）。
- 雙格長廊房間（`2160 × 600`）：採用「左右可無縫接續背景 + 獨立前景遮罩/柱廊」拼合，或生成 `1792 × 1024` / `1536 × 1024` 可水平平鋪模組（`tile: "x"`）交錯疊加，**禁止將單張 `1536` 寬背景硬拉寬到 `2160` 顯示**。

### 2. 明暗與邊界硬規格（可站面 vs 牆面 vs 背景）
| 圖層 | Z 層與視差 | 明度範圍 (Value) | 邊緣與筆觸規範 |
|---|---|---|---|
| **遠景背景層** | `z: -20`, `scroll: [0.15, 0.08]` | `0.20 – 0.36` | 低對比柔和筆觸，大面積壓暗，**不可出現純白亮點或紅色裝飾**。 |
| **中景建築層** | `z: -19`, `scroll: [0.40, 0.20]` | `0.30 – 0.48` | 半透明霧化邊緣（alpha 0.65–0.85），用來提供建築縱深（拱門、書架、棚架）。 |
| **不可站牆體 / 天花板** | `z: 0`（`solids` 非頂面） | `0.34 – 0.50` | 使用專屬直立牆磚 `wall_mid` 鋪滿，`RoomLevel` 依列遞減亮度（`0.58 → 0.36`），切面收暗、無亮白高光邊，玩家一眼就能辨識「不可落腳的實心牆」。 |
| **可站地面頂緣** | `z: 0`（`solids` 頂面） | `0.68 – 0.86` | `stone_mid` 頂部取 36–48 px 實質厚邊，疊該區 `ground_line` 高光（左上冷月邊緣刷亮），接縫交錯疊 10 px。 |
| **單向可穿平台** | `z: 0`（`ledges`） | `0.72 – 0.88` | 使用 `plank_mid` / `prop_oneway_plank`，厚度顯著薄於實心磚（≤ 36 px），下緣有懸空陰影，暗示「可下+跳穿過」。 |

### 3. 垂直豎井（Shaft）與室內無縫背景規範
- **解決現況痛點**：目前 `graybox.json` 豎井借用橫向夜空 `far/night3.jpg` 且 `RoomWorld` 被迫鎖死垂直視差（`scroll.y = 0`），否則上下捲動會露出黑底。
- **無縫圖規格**：
- 所有豎井背景原圖尺寸設為 **`1080 × 1200`（遊戲內 1:1，原圖取 `1024 × 1536` 生成後裁整或等比不放大至 `1080` 寬以上—建議直接生成 `1536 × 1024` 轉兩段直拼或 `1024 × 1536` 後由技術美術保留原寬 `1024`？注意：`1024 < 1080` 會違反不放大原則！因此豎井背景必須以橫向 `1536 × 1024` 生成中央直井構圖，或生成兩張高解析拼接為 **`1280 × 1440` 無縫垂直循環圖**，顯示寬 `1080` 時縮放 `0.84` ≤ `1.0`，完美符合不放大規定）**。
- 上下接縫各留 `96 px` 重複對齊帶（左右牆影、垂掛藤條／鐵環與石縫上下貫通），設定 `texture_repeat = ENABLED`，供 `RoomWorld` 解鎖垂直視差 `scroll.y = 0.25`。
- **直立牆塊（`wall_mid`）**：現有 `stone_mid` 為橫向苔頂石塊，改用專用垂直石牆磚 `sandgate_wall_mid.png`（`tile: "y"`，兩側邊緣清楚、中間暗階磚縫）。

---

## 三、共用零件清單（8 項必備地形與機關）

> **去背與留白統一規則**：
> - `tile: "none"` 之獨立零件：四邊皆須留 **≥ 16 px** 純淨透明邊界（提示詞使用 `#808080` 純灰底，切圖去背保留留白）。
> - `tile: "x"` 之水平重複零件：上下留 **≥ 16 px** 透明邊；**左右兩端貼邊無縫銜接（不留左右透明邊，切圖於接縫處對齊）**，端點收頭可另由兩側遮片或 `Region` 裁切處理。
> - `tile: "y"` 之垂直重複零件：左右留 **≥ 16 px** 透明邊；**上下兩端貼邊無縫銜接（不留上下透明邊）**，如現有 `hook_chain.png`（`98×224`）做法。
> - **絕不放大**：下表「遊戲顯示尺寸」均嚴格小於等於「切圖後原圖尺寸」。

| # | 名稱 | 檔名（置於 `godot/assets/environment/mechanisms/`） | 切圖後原圖尺寸 (px) | 遊戲顯示尺寸 (px) | 重複方式 (`tile`) | 實作對位備註 |
|---|---|---|---|---|---|---|
| 1 | 梯子（中段可延伸） | `prop_ladder_tile.png` | `160 × 320` | `112 × 224` | `tile: "y"` | 雙木柱寬約 104 px（兩側各留 ≥ 28 px 透明邊），橫檔間距固定 `112 px`（每片含 2 階橫檔），上下端切在木柱垂直線處無縫續接。 |
| 2 | 單向木板 | `prop_oneway_plank.png` | `384 × 128` | `256 × 85`（每段可重複 `192 px`） | `tile: "x"` | 上緣踏面為明亮磨損木紋（`surface_y: 28`），木板本身厚約 `32 px`，下方懸吊繩結／鐵釘不超過 `40 px`，左右接縫可水平無限續接。 |
| 3 | 地板洞收邊 | `prop_floor_hole_trim.png` | `512 × 192` | `340 × 128`（左右兩端件可拆分 `256×192` 各一） | `tile: "none"` | 內含「左缺口斷石緣」與「右缺口斷石緣」兩件（寬間隔擺放於同一張生圖紙），專門蓋在 `one_way_down` 屋頂坑洞或豎井開口兩側。 |
| 4 | 蓋板（可開合/踩踏暗門） | `prop_trapdoor_cover.png` | `360 × 140` | `240 × 94` | `tile: "none"` | 鐵箍加固的厚重木銅蓋板，左側帶圓形轉軸鉸鏈，表面微亮且有明顯板縫提示可開啟或踩落。 |
| 5 | 柵門（可開鎖／遠程看穿） | `prop_gate_grate.png` | `192 × 576` | `128 × 384` | `tile: "y"` | 垂直鍛鐵柵欄門，中間鐵條留半透明縫隙可隱約透視後方房間；上下可隨高度接長，內帶簡單鎖扣細節。 |
| 6 | 尖刺（危險物） | `prop_spikes_tile.png` | `384 × 160` | `256 × 106` | `tile: "x"` | 採用全域危險色暗朱紅鐵鏽刃尖（`#9E3A36` 混合冷鐵灰），刃尖朝上且帶石座，左右無縫銜接；暗背景上刃尖有微弱冷白邊以確保可視。 |
| 7 | 水面（可潛入星井／積水） | `prop_water_surface.png` | `512 × 192` | `340 × 128` | `tile: "x"` | 半透明霧青藍波紋水面，頂線為淺冷光 `#BFE6F0` 波浪緣，下方漸淡融入水體，左右完全無縫循環（`tile: "x"`）。 |
| 8 | 垂繩（可攀爬／擺盪導引） | `prop_hanging_rope.png` | `128 × 384` | `86 × 256` | `tile: "y"` | 粗編麻繩與每隔 `128 px` 的手握繩結，中段左右留 ≥ 36 px 透明邊供晃動空間，上下端切在直繩段上無縫延伸。 |

### 共用零件 ChatGPT 英文提示詞

1. **梯子 (`prop_ladder_tile.png`)**
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork with visible weathered wood grain and rope lashings, no black outlines, not flat vector art, no cel shading; muted palette of ash grey, dusty mauve-brown and faded ochre, soft cool moonlight from the upper left. A single vertically tileable middle section of an old wooden ladder seen straight from the front, with two dark vertical wooden side rails spaced evenly apart and two horizontal wooden rungs bound with frayed hemp cord. The vertical side rails extend cleanly all the way to the very top edge and very bottom edge of the frame so multiple copies can stack seamlessly end to end without any gap, with wide empty grey margins on the left and right sides. No ladder top caps, no bottom feet, no ground plane, no cast shadows. No text, no letters, no numbers, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Portrait canvas 1024x1536. Save the image as prop_ladder_tile.png

2. **單向木板 (`prop_oneway_plank.png`)**
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork with visible worn timber grain and iron rivets, no black outlines, not flat vector art, no cel shading; muted palette of weathered taupe-grey, faded ochre and cool slate highlights on the top walkable surface, subtle dark underside. A horizontally seamless one-way wooden platform plank seen straight from the side: a thin, sturdy, slightly uneven timber beam with brightly lit worn top edge for clear player footing, small iron brackets and short frayed rope knots underneath, extending cleanly all the way from the left edge to the right edge so copies can tile horizontally without visible seams. Wide empty grey margins above and below the plank. No background scenery, no ground plane, no cast shadow. No text, no letters, no numbers, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Landscape canvas 1536x1024. Save the image as prop_oneway_plank.png

3. **地板洞收邊 (`prop_floor_hole_trim.png`)**
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork with chipped sandstone and cracked timber trim, no black outlines, not flat vector art, no cel shading; muted palette of ash mauve-grey, dark charcoal underside and crisp pale dusty highlight along the top floor edge. Two separate stone-and-wood floor-opening edge pieces arranged side by side in one horizontal row with at least 180 pixels of empty grey space between them and at least 100 pixels from the image edges; nothing overlaps. Left piece: the right-facing broken edge of a stone floor leading into a drop-down pit, showing bright clear top paving stone, a bolted wooden lip, and dark crumbling stone underneath. Right piece: the matching left-facing broken edge of the opposite side of the floor hole. No ground fill extending below, no ladder, no cast shadows. No text, no letters, no numbers, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Landscape canvas 1536x1024. Save the image as prop_floor_hole_trim.png

4. **蓋板 (`prop_trapdoor_cover.png`)**
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork with weathered oak planks and tarnished bronze ironwork, no black outlines, not flat vector art, no cel shading; muted palette of faded ochre-brown, cool slate iron, tiny muted amber-gold latch highlight. A single closed trapdoor hatch seen straight from the side in strict 2D side-scroller perspective: thick reinforced wooden boards bound by two dark iron straps, a sturdy round hinge ring on the left end and a small tarnished metal pull-latch on the right end, with a clear bright top edge so the player recognizes it as a walkable cover plate over a shaft. Centered with wide empty grey margins on all four sides. No surrounding floor, no cast shadows, no particles. No text, no letters, no numbers, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Landscape canvas 1536x1024. Save the image as prop_trapdoor_cover.png

5. **柵門 (`prop_gate_grate.png`)**
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork with hammered iron texture and pale verdigris patina, no black outlines, not flat vector art, no cel shading; muted palette of dark slate charcoal, dusty ash grey, faint cool moonlight along the vertical bars. A vertically tileable section of a tall wrought-iron portcullis grate gate seen straight from the front: three slender vertical iron bars crossed by two horizontal riveted crossbars with wide open air gaps between the bars, extending cleanly from the top edge to the bottom edge so segments can stack seamlessly without gaps, with wide empty grey margins on both left and right sides. No stone archway, no ground plane, no cast shadows. No text, no letters, no numbers, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Portrait canvas 1024x1536. Save the image as prop_gate_grate.png

6. **尖刺 (`prop_spikes_tile.png`)**
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork with corroded iron and dried crimson-rust tips, no black outlines, not flat vector art, no cel shading; muted dark slate base with sharp hazard accents in deep dusty crimson #9E3A36 and thin cool pale edge highlights so the danger silhouette reads instantly against dark stone. A horizontally seamless strip of jagged iron floor spikes mounted on a low dark stone curb, pointing straight upward at slightly varied organic angles, extending cleanly from the left edge to the right edge for seamless horizontal tiling, with wide empty grey margins above and below. No background, no blood splatters, no cast shadows. No text, no letters, no numbers, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Landscape canvas 1536x1024. Save the image as prop_spikes_tile.png

7. **水面 (`prop_water_surface.png`)**
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork with translucent watercolor ripples, no black outlines, not flat vector art, no cel shading; muted palette of deep star-well indigo #12142A fading upward into misty slate-teal #8FC0CC and delicate pale silver-blue crest highlights #BFE6F0. A horizontally seamless water surface strip seen from a 2D side-view cross-section: a gentle undulating crest line along the top with soft moonlight glints and faint translucent water volume fading smoothly downward, extending cleanly from the left edge to the right edge so copies tile horizontally without visible seams. Wide empty grey margins above and below. No splash particles, no fish, no stonework. No text, no letters, no numbers, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Landscape canvas 1536x1024. Save the image as prop_water_surface.png

8. **垂繩 (`prop_hanging_rope.png`)**
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork with braided hemp fibers, no black outlines, not flat vector art, no cel shading; muted palette of dusty grey-ochre, ash taupe and soft cool moonlight on the left braid edge. A single vertically tileable section of a thick hanging climbing rope, hanging straight down the center with two neatly tied climbing knots spaced evenly apart. The top and bottom rope ends extend cleanly to the very top edge and very bottom edge of the frame so multiple segments can connect seamlessly end to end, with very wide empty grey margins on both left and right sides. No hooks, no ceiling, no ground, no cast shadows. No text, no letters, no numbers, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Portrait canvas 1024x1536. Save the image as prop_hanging_rope.png

---

## 四、第一切片 19 間房規劃與圖清單（城門區 17 間 + 鏡市 2 間）

### 1. 第一切片 19 間房配置總表

為讓程式部、關卡設計與美術生成對齊，依 `sunken-gate` 現存角色（禾嫂、阿梭、小禾、葛三、老秤、羅斯、艾德倫、哈希姆、斷線影偶）與 `mirror-market` 入口（面具攤街、地窖、千面商人線索）整理 19 間房之空間與美術對應：

| # | Room ID | 房名 | 格尺寸 `[w, h]` | 類型／空間調性 | 背景圖檔名 | 關鍵地形／NPC／燈臺 |
|---|---|---|---|---|---|---|
| 1 | `sg_01` | 城外門廊 | `[1, 1]` | 室外過場（接流沙道） | `bg_sg_outer_gate.jpg` | 城門前砂石斜坡、風化城垛 |
| 2 | `sg_02` | 沉沙大門下 | `[1, 1]` | 半室外拱門（主燈臺） | `bg_sg_archway.jpg` | 燈臺「沉沙門下的燈臺」、壁畫影戲 |
| 3 | `sg_03` | 崗哨前廳 | `[1, 1]` | 室內通道 | `bg_sg_guard_hall.jpg` | 羅斯崗桌 (`desk`)、單向木板 |
| 4 | `sg_04` | 避難營地 | `[2, 1]` | 半開放棚屋廣場 | `bg_sg_camp_plaza.jpg` | 禾嫂、阿梭、小禾、葛三、老秤、暖油燈 |
| 5 | `sg_05` | 城牆下井（西豎井） | `[1, 2]` | 垂直豎井（無縫 `y`） | `bg_sg_shaft_tile.jpg` | 梯子、單向木板、通往上層城垛與下層暗道 |
| 6 | `sg_06` | 西側城垛瞭望 | `[1, 1]` | 高處室外屋頂 | `bg_sg_battlement.jpg` | 風沙遠景、遠眺霧林與沙城輪廓 |
| 7 | `sg_07` | 守衛夾層 | `[1, 1]` | 室內倉庫 | `bg_sg_storage.jpg` | 蓋板、地板洞收邊、木箱堆疊 |
| 8 | `sg_08` | 乾涸蓄沙槽 | `[2, 1]` | 地下迴廊 | `bg_sg_sand_drain.jpg` | 尖刺槽、流沙池、斷線影偶巡邏 |
| 9 | `sg_09` | 艾德倫暗室 | `[1, 1]` | 密閉書桌室 | `bg_sg_aedren_room.jpg` | NPC 艾德倫、鎖住柵門 (`prop_gate_grate`) |
| 10 | `sg_10` | 懸繩鐘樓井（東豎井） | `[1, 2]` | 高挑垂直豎井（無縫 `y`） | `bg_sg_bell_shaft_tile.jpg` | 垂繩、單向木板、提燈蛾飛行路徑 |
| 11 | `sg_11` | 鐘樓上層迴廊 | `[1, 1]` | 半室外拱廊 | `bg_sg_bell_gallery.jpg` | 破窗冷月光、高處捷徑門 |
| 12 | `sg_12` | 影偶工坊 | `[1, 1]` | 室內陰暗工坊 | `bg_sg_puppet_shop.jpg` | 斷線木偶半成品牆架、斷線影偶 |
| 13 | `sg_13` | 戲台前廊 | `[1, 1]` | 室內長廊（燈臺） | `bg_sg_theater_foyer.jpg` | 燈臺「影偶戲台邊的燈」、褪色紅褐布幔 |
| 14 | `sg_14` | 斷弦戲台（頭目房） | `[2, 1]` | 挑高室內劇場 | `bg_sg_hashim_stage.jpg` | 頭目「斷弦說書人哈希姆」舞台、破琴弦背景 |
| 15 | `sg_15` | 戲台後巷 | `[1, 1]` | 窄巷通道 | `bg_sg_backstage_alley.jpg` | 地板洞通往地底、影偶能力試用梯階 |
| 16 | `sg_16` | 東城門關隘 | `[1, 1]` | 關口檢問室 | `bg_sg_east_gate.jpg` | 柵門、過渡至鏡市的潮濕青霧滲入 |
| 17 | `sg_17` | 沉沙排水秘道 | `[1, 1]` | 低矮地下夾道 | `bg_sg_secret_duct.jpg` | 連接 `sg_08` 與鏡市地窖 `mk_02` 的暗道、尖刺 |
| 18 | `mk_01` | 面具攤街 | `[2, 1]` | 鏡市主街（燈臺） | `bg_mk_mask_street.jpg` | 燈臺「面具攤的燈」、空面具攤棚架、換臉的人 |
| 19 | `mk_02` | 鏡市地窖 | `[1, 2]` | 鏡市地下豎室 | `bg_mk_cellar_tile.jpg` | 地板洞、`crack_wall` 機關、可下看棧板 |

> **共用模組資產補齊（另加 4 張全域地形與建築去背件）**：
> - `sandgate_wall_mid.png`（城門區專用直立牆塊，`tile: "y"`，取代現有橫磚疊牆）
> - `market_wall_mid.png`（鏡市專用直立牆塊，`tile: "y"`）
> - `sg_camp_tent_fg.png`（避難營地帆布棚架與提燈串剪影，去背件 `#808080`）
> - `mk_mask_stall_prop.png`（面具攤木架與木頭面具陳列，擬人化動物面具造型，去背件 `#808080`）

---

### 2. 第一切片新增圖檔清單與 ChatGPT 英文提示詞（共 23 張）

> **背景圖與去背件提示詞區分**：
> - **房間背景圖 (`bg_*.jpg` / `*.png`)**：不需去背，提示詞明寫全畫幅極暗低對比背景畫布（不留 `#808080` 邊框），且下方與中間留給程式鋪設高亮度可站地面與平台；垂直豎井背景嚴格指定「上下邊緣無縫銜接」。
> - **直立牆塊與前景建築去背件 (`*_wall_mid.png`、`*_prop.png`)**：嚴格使用 `#808080` 純灰背景去背、寬間隔不重疊、四邊/非平鋪軸留 ≥ 16 px 透明。

#### A. 城門區房間背景（15 張，覆蓋 `sg_01` ~ `sg_17`）
> 註：`sg_05` 與 `sg_10` 若需更省繪圖資源，可分別對應 `bg_sg_shaft_tile` 與 `bg_sg_bell_shaft_tile`（此處全數獨立列齊，無任何遺漏）。

1. **`bg_sg_outer_gate.jpg`**（`1536×1024` 裁至 `1296×720`，`sg_01` 城外門廊）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted low-contrast palette of dusk plum-charcoal #130F17, dusty mauve-grey #B59AA8, and fading desert sand haze #C9A7B8. Full-bleed background scene of the outer approach to an ancient sand-buried city gate at twilight: massive weathered sandstone bastions half-swallowed by drifting sand dunes in the deep background, tattered wind-torn banner poles, misty ash sky with zero harsh highlights. Keep the lower third uncluttered and softly shadowed so bright walkable foreground platforms stand out clearly. No characters, no bright light sources, no red accents. No text, no letters, no numbers, no signature, no watermark. Landscape canvas 1536x1024. Save the image as bg_sg_outer_gate.jpg

2. **`bg_sg_archway.jpg`**（`1536×1024` 裁至 `1296×720`，`sg_02` 沉沙大門下）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted low-contrast palette of dark plum-ash #130F17, weathered mauve sandstone #9D8494, and faint cool moonlight dust. Full-bleed background of the interior beneath a colossal sand-choked city archway: towering carved stone arches receding into shadow, faint weathered bas-relief murals of hooded anthropomorphic animal travelers, sand trickling down dark mortar seams, calm shadowy floor space at the bottom. Keep overall contrast low and dark so player characters and lantern light stay dominant. No characters, no glowing lamps, no text, no letters, no numbers, no signature, no watermark. Landscape canvas 1536x1024. Save the image as bg_sg_archway.jpg

3. **`bg_sg_guard_hall.jpg`**（`1536×1024` 裁至 `1296×720`，`sg_03` 崗哨前廳）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted low-contrast palette of deep slate-plum #1D161D, ash stone #9D8494, and faded dusty taupe. Full-bleed background of a dim interior watchman corridor inside a gatehouse: heavy stone piers, arched recessed alcoves holding dusty wooden pigeonholes and tally boards, a barred high slit window letting in a faint cool grey beam without bright glare. Keep the background flatly dark and subdued for clear platform readability. No characters, no desks, no red colors, no text, no letters, no numbers, no signature, no watermark. Landscape canvas 1536x1024. Save the image as bg_sg_guard_hall.jpg

4. **`bg_sg_camp_plaza.jpg`**（`1536×1024` 裁至 `1296×720`，可水平延長至 `[2,1]` 搭配前件，`sg_04` 避難營地）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted low-contrast palette of dark dusty plum #130F17, weathered ash-mauve stone #9D8494, and soft faded ochre cloth. Full-bleed background of a sheltered refugee courtyard tucked inside ancient city ramparts: patched canvas awnings stretched between crumbling stone pillars, stacked burlap sacks and water barrels deep in shadow, soft twilight mist above the walls. Keep brightness low and avoid glowing fires so foreground NPCs and warm lamp props remain the focal point. No characters, no glowing lanterns, no text, no letters, no numbers, no signature, no watermark. Landscape canvas 1536x1024. Save the image as bg_sg_camp_plaza.jpg

5. **`bg_sg_shaft_tile.jpg`**（`1536×1024` → 等比/重整為 `1280×1440` 或兩段拼合，垂直無縫 `tile: "y"`，`sg_05` 城牆下井）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted very dark palette of deep charcoal-plum #130F17 and dim ash-mauve masonry #3A2A34. Full-bleed vertically seamless interior vertical shaft wall texture: deep recessed masonry stonework with vertical iron pipe channels, narrow shadowy buttresses, and faint dust streaks running straight from the very top edge to the very bottom edge so copies tile vertically without any seam or bright horizontal bands. Keep contrast extremely low and dark with zero bright spots so bright platforms and climbing ladders pop clearly. No characters, no ladders, no bright light, no text, no letters, no numbers, no signature, no watermark. Landscape canvas 1536x1024. Save the image as bg_sg_shaft_tile.jpg

6. **`bg_sg_battlement.jpg`**（`1536×1024` 裁至 `1296×720`，`sg_06` 西側城垛瞭望）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted low-contrast palette of night indigo-plum #130F17, misty mauve #B59AA8, and distant pale slate mist. Full-bleed background from atop a high ruined city battlement overlooking an endless sea of mist and distant darkened spires: broken crenellated parapets silhouetted in the mid-ground, windblown sand haze, calm moonless dusk sky with subtle soft clouds. No bright moon glare, no foreground ground, no characters. No text, no letters, no numbers, no signature, no watermark. Landscape canvas 1536x1024. Save the image as bg_sg_battlement.jpg

7. **`bg_sg_storage.jpg`**（`1536×1024` 裁至 `1296×720`，`sg_07` 守衛夾層）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted low-contrast palette of dark umber-slate #1D161D, faded ochre wood, and dusty grey ash. Full-bleed background of a cramped dusty gatehouse storeroom: heavy timber ceiling beams, shadowed wooden shelving packed with sealed clay jars and coiled ropes in the far back, cobwebbed stone back wall. Keep lighting subdued and even so trapdoors and floor holes remain visually crisp. No characters, no glowing lights, no text, no letters, no numbers, no signature, no watermark. Landscape canvas 1536x1024. Save the image as bg_sg_storage.jpg

8. **`bg_sg_sand_drain.jpg`**（`1536×1024` 裁至 `1296×720`，可水平接續，`sg_08` 乾涸蓄沙槽）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted low-contrast palette of subterranean ash-plum #130F17, dim dry silt #6E5466, and dark wet stone. Full-bleed horizontally tileable underground aqueduct corridor background: wide low stone arches receding along a horizontal wall, dried sand-choked sluice grates carved into the rear masonry, extending cleanly left to right for seamless horizontal scrolling. Keep the scene very dark and low-contrast so floor spikes and quicksand hazards stand out unmistakably. No characters, no red spikes, no text, no letters, no numbers, no signature, no watermark. Landscape canvas 1536x1024. Save the image as bg_sg_sand_drain.jpg

9. **`bg_sg_aedren_room.jpg`**（`1536×1024` 裁至 `1296×720`，`sg_09` 艾德倫暗室）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted low-contrast palette of deep charcoal-plum #1D161D, weathered mauve stone, and muted parchment grey. Full-bleed background of a quiet hidden record-keeper chamber behind iron bars: stone walls lined with locked wooden ledger cabinets, rolled maps tied with twine, a tall arched niche in heavy shadow. Soft cool ambient darkness with zero harsh highlights. No characters, no glowing lamps, no text, no letters, no numbers, no signature, no watermark. Landscape canvas 1536x1024. Save the image as bg_sg_aedren_room.jpg

10. **`bg_sg_bell_shaft_tile.jpg`**（`1536×1024` 轉垂直無縫，`tile: "y"`，`sg_10` 懸繩鐘樓井）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted very dark palette of obsidian plum #130F17 and dark dusty mauve timber #30242C. Full-bleed vertically seamless interior background of a tall hollowed bell-tower shaft: vertical wooden scaffold beams, narrow shadow-filled stone ribs, and frayed dark rope pulleys trailing vertically from the very top edge to the very bottom edge with zero horizontal seams. Extremely dark and low-contrast to ensure clear readability of hanging ropes and flying enemies. No characters, no bright light, no text, no letters, no numbers, no signature, no watermark. Landscape canvas 1536x1024. Save the image as bg_sg_bell_shaft_tile.jpg

11. **`bg_sg_bell_gallery.jpg`**（`1536×1024` 裁至 `1296×720`，`sg_11` 鐘樓上層迴廊）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted low-contrast palette of twilight plum-indigo #130F17, dusty mauve stone #9D8494, and faint cool grey mist. Full-bleed background of an upper covered stone gallery with tall narrow lancet openings looking out into murky mist: a silent cracked bronze bell suspended high in deep shadow near the ceiling, weathered rib vaults overhead. Keep brightness low and avoid overexposed window glare. No characters, no bright rays, no text, no letters, no numbers, no signature, no watermark. Landscape canvas 1536x1024. Save the image as bg_sg_bell_gallery.jpg

12. **`bg_sg_puppet_shop.jpg`**（`1536×1024` 裁至 `1296×720`，`sg_12` 影偶工坊）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted low-contrast palette of charcoal plum #1D161D, ash grey wood, and faint dusty violet shadow #6E5466. Full-bleed background of an abandoned shadow-puppet workshop: wooden workbenches receding in soft darkness, carved anthropomorphic animal puppet silhouettes hanging motionless on rear wall pegs with snapped strings, faded cloth scraps. Keep silhouettes faint and blended into the dark wall so live enemies are never confused with background art. No live characters, no red accents, no text, no letters, no numbers, no signature, no watermark. Landscape canvas 1536x1024. Save the image as bg_sg_puppet_shop.jpg

13. **`bg_sg_theater_foyer.jpg`**（`1536×1024` 裁至 `1296×720`，`sg_13` 戲台前廊）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted low-contrast palette of shadowed plum #130F17, faded dark umber curtains #3A2A34, and weathered dusty stone. Full-bleed background of the quiet foyer leading to a crumbling shadow theater: heavy moth-eaten dark drapes parted along stone columns, empty wooden spectator benches pushed into dark corners, cold dust settling on cracked tiles. Keep all drapes dark brown-plum, never bright red. No characters, no glowing lanterns, no text, no letters, no numbers, no signature, no watermark. Landscape canvas 1536x1024. Save the image as bg_sg_theater_foyer.jpg

14. **`bg_sg_hashim_stage.jpg`**（`1536×1024` 裁至 `1296×720` 或水平對稱延伸 `[2,1]`，`sg_14` 斷弦戲台頭目房）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted low-contrast palette of deep theater charcoal #130F17, ash mauve stone #9D8494, and dim lavender mist #6E5466. Full-bleed background of a grand ruined shadow-puppet amphitheater stage: a towering tattered cloth screen frame with snapped harp strings dangling across an empty stone arch in the center, stepped gallery tiers disappearing into gloom on both sides. Very dark and clean in the lower combat zone so boss attacks and white-cat player read with crystal clarity. No characters, no bright spotlights, no text, no letters, no numbers, no signature, no watermark. Landscape canvas 1536x1024. Save the image as bg_sg_hashim_stage.jpg

15. **`bg_sg_backstage_alley.jpg`**（`1536×1024` 裁至 `1296×720`，`sg_15` 戲台後巷）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted low-contrast palette of dark slate-plum #1D161D, ash grey brick, and faint misty teal creeping from the far side. Full-bleed background of a narrow cobblestone alleyway behind a ruined theater: damp masonry walls, stacked broken stage crates, rusted iron drain pipes descending into darkness. Low contrast throughout, with quiet open floor zone at the bottom. No characters, no text, no letters, no numbers, no signature, no watermark. Landscape canvas 1536x1024. Save the image as bg_sg_backstage_alley.jpg

16. **`bg_sg_east_gate.jpg`**（`1536×1024` 裁至 `1296×720`，`sg_16` 東城門關隘，城門→鏡市過渡房）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted transitional palette shifting from gatehouse mauve-plum #9D8494 on the left toward cool misty mirror-market teal #8CB2BD on the right. Full-bleed background of an interior checkpoint archway dividing two city districts: weathered sandstone blocks on the left gradually giving way to damp slate stonework and cracked tarnished bronze mirror frames embedded in the wall on the right. Subdued darkness and low contrast throughout. No characters, no glowing signs, no text, no letters, no numbers, no signature, no watermark. Landscape canvas 1536x1024. Save the image as bg_sg_east_gate.jpg

17. **`bg_sg_secret_duct.jpg`**（`1536×1024` 裁至 `1296×720`，`sg_17` 沉沙排水秘道）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted very dark palette of cellar slate #141C20, damp ash stone, and faint cool teal mist. Full-bleed background of a low cramped subterranean drainage tunnel connecting two underground districts: rough-hewn stone ceiling arches, dripping moisture streaks, old rusted sluice wheels buried in shadow. Extremely low contrast so traps and floor openings remain unmistakable. No characters, no red objects, no text, no letters, no numbers, no signature, no watermark. Landscape canvas 1536x1024. Save the image as bg_sg_secret_duct.jpg

#### B. 鏡市第一切片 2 間房背景（2 張：`mk_01`、`mk_02`）

18. **`bg_mk_mask_street.jpg`**（`1536×1024` 裁至 `1296×720`，可水平延長，`mk_01` 面具攤街）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted low-contrast palette of mirror-market deep slate #0E1418, cool misty teal #8CB2BD, and tarnished silver-bronze #5E8692. Full-bleed horizontally tileable background of a quiet mist-shrouded market street at night: tall narrow slate storefronts with foggy glass panes, empty timber market awnings draped in pale grey-teal cloth, crooked antique bronze mirror frames leaning quietly in shadow, cool mist drifting low. Keep overall brightness dim so market stall props and enemies stand out sharply. No characters, no bright neon reflections, no text, no letters, no numbers, no signature, no watermark. Landscape canvas 1536x1024. Save the image as bg_mk_mask_street.jpg

19. **`bg_mk_cellar_tile.jpg`**（`1536×1024` 轉垂直無縫，`tile: "y"`，`mk_02` 鏡市地窖）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork, no black outlines, not flat vector art, no cel shading; muted very dark palette of damp cellar slate-black #141C20 and cold teal-grey masonry #2A3B42. Full-bleed vertically seamless underground market cellar wall texture: deep shadowed stone vault piers, wooden wine-rack recesses and wrapped mirror crates stacked vertically against dark mortar joints, continuing cleanly from the top edge to the bottom edge for seamless vertical scrolling. Very dark and subdued so bright wooden ledges and hidden cracked walls read instantly. No characters, no bright candle flames, no text, no letters, no numbers, no signature, no watermark. Landscape canvas 1536x1024. Save the image as bg_mk_cellar_tile.jpg

#### C. 第一切片補充共用建築件與去背前景（4 張，全部 `#808080` 去背）

20. **`sandgate_wall_mid.png`**（城門區專用直立牆塊，`256×384`，`tile: "y"`）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork with chiseled sandstone block texture, no black outlines, not flat vector art, no cel shading; muted dark palette of shadowed ash-plum stone #1D161D and dim mauve mortar #3A2A34, no bright highlights. A vertically tileable vertical stone wall column segment seen straight from the side: tightly fitted dark weathered sandstone blocks forming crisp straight left and right wall edges, extending cleanly all the way to the very top edge and very bottom edge so segments stack vertically into tall solid walls without gaps, with wide empty grey margins on left and right. Much darker than walkable floors. No moss on top, no cast shadows, no text, no letters, no numbers, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Portrait canvas 1024x1536. Save the image as sandgate_wall_mid.png

21. **`market_wall_mid.png`**（鏡市專用直立牆塊，`256×384`，`tile: "y"`）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork with damp slate stone and tarnished bronze trim, no black outlines, not flat vector art, no cel shading; muted dark palette of deep market slate #141C20 and dim teal-grey stone #2A3B42, no bright specular glare. A vertically tileable vertical stone wall column segment seen straight from the side: damp cut slate blocks with crisp straight vertical left and right edges, extending cleanly to the very top edge and very bottom edge for seamless vertical wall stacking, with wide empty grey margins on left and right. Much darker than walkable ledges. No cast shadows, no text, no letters, no numbers, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Portrait canvas 1024x1536. Save the image as market_wall_mid.png

22. **`sg_camp_tent_fg.png`**（避難營地帆布棚架與貨捆裝飾件，兩件橫排，`#808080` 去背）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork with rough woven canvas and dusty rope texture, no black outlines, not flat vector art, no cel shading; muted palette of ash mauve-grey, faded dusty ochre, and weathered timber, soft cool moonlight from upper left. Two separate refugee camp props arranged side by side in one horizontal row with at least 160 pixels of empty grey space between them and at least 80 pixels from the image edges; nothing overlaps. Left object: an empty patched canvas lean-to tent shelter supported by crooked wooden poles, darkened inside so NPCs standing in front remain clear. Right object: a small cluster of tied water skins, burlap grain sacks, and a wooden crate. No ground plane, no cast shadows, no bright lamps, no characters. No text, no letters, no numbers, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Landscape canvas 1536x1024. Save the image as sg_camp_tent_fg.png

23. **`mk_mask_stall_prop.png`**（面具攤街專用木攤與動物面具貨架，兩件橫排，`#808080` 去背）
> Hand-painted dark fairy-tale storybook illustration for a 2D side-scrolling game, soft painterly brushwork with painted wood and tarnished bronze mirror glass, no black outlines, not flat vector art, no cel shading; muted palette of dark teal-slate #243138, dusty bone-white carved wood, and faint bronze accents. Two separate Mirror Market props arranged side by side in one horizontal row with at least 160 pixels of empty grey space between them and at least 80 pixels from the image edges; nothing overlaps. Left object: an empty wooden mask-merchant stall with an arched slatted canopy and carved blank animal masks (fox, owl, badger, rabbit faces without eyeballs) hanging quietly on pegs. Right object: a tall cracked antique bronze standing mirror framed in tarnished filigree, reflecting only dim foggy teal mist. No characters, no ground plane, no cast shadows, no red colors. No text, no letters, no numbers, no signature, no watermark. Plain flat solid grey background #808080, no gradient, no texture, no vignette. Landscape canvas 1536x1024. Save the image as mk_mask_stall_prop.png

---

## 五、美術總監誠實審視：現有畫風對大地圖的適配風險（請總監判斷）

1. **「室外夜空遠景」不能硬套進室內與豎井**：現有 `far/night2..7.jpg` 皆帶有開放天際線與透視地平線，塞進 `gb_shaft` / `gb_cellar` 會讓玩家無法區分「室內房間」與「露天屋頂」，且鎖死垂直視差後顯得僵硬。建議從本切片起正式切分「室外開放遠景」與「室內無縫封閉牆布」。
2. **橫向苔石 `stone_mid` 硬疊牆面會破壞導引**：目前 `RoomLevel` 用橫向 `stone_mid` 去掉上 30% 後堆成垂直牆，導致牆身與地板磚紋方向一致，未來進入複雜連通豎井時會讓玩家分不清「牆」與「可踏邊緣」。引入 `*_wall_mid` 並強制牆體亮度低於 `0.50`、地板頂緣高於 `0.68`，是最立竿見影的改善。
3. **跨區相鄰換房的色溫跳變疲勞**：過去「七夜」是獨立關卡，色盤差異大（如 `sandgate` 暖紫 `#B59AA8` 接 `market` 冷青 `#9FC4CF`）不會互相干擾；但改成即時滑動/淡出連通後，若直接硬切色盤，換房瞬間會有色溫閃爍感。建議每對相鄰區之間規定**至少 1 間過渡房**（如 `sg_16` 東城門關隘），同時於 `RoomCamera` 的 `DARK_BLEND_MS (400 ms)` 內同步做環境色溫差值平滑。
4. **危險紅 `#9E3A36` 在《未眠宮》的辨識度風險**：《未眠宮》背景與地面偏暖焦金（`#B98058` / `#E0A060`），未來進到第 5 區時，暖朱紅尖刺或敵人紅光在暖背景上對比度會大幅下降。建議預先制定規則：**所有危險物與尖刺在底部/外緣保留暗冷鐵黑隔離帶**，不在純暖色面上直接疊紅色。
5. **技能圖示與地圖框架借用混搭問題**：目前地圖畫面借用 `slot.png` 與素描風格介面件，和手繪厚塗背景有輕微筆觸落差；建議切片驗證可遊玩後，緊接排入 `sprint4-eng-rooms.md` 第五節列出的 `assets/ui/map/` 羊皮紙地圖專用組（10 張 UI 小圖），讓「探索大地圖」體驗一次到位。
