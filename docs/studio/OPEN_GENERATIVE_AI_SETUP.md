# Open Generative AI 本地圖片與角色動作生成指南

Kai 2026-12-18 提供。目標是零 API 費用，在本機用 AI 生成遊戲圖片，並實驗用 AI 生成角色動作參考。

- **設備**：Apple Silicon MacBook（實測 2026-12-18：Apple M4、16 GB 統一記憶體、arm64、macOS 27.2.1、磁碟可用約 463 GB）
- **遊戲引擎**：Godot 4.5（CI 用 4.5.1）
- **角色**：白貓主角，已有 19 個骨架部件；待支援 idle、run、jump、fall、dodge、三段攻擊、lantern cast、hurt
- **原則**：先驗證免費本地圖片生成，再測影片生成。不預設這台 Mac 跑得動大型影片模型，不使用付費 API

本地生成只是補充工具。正式生圖流程仍照 [ai-pipeline.md](ai-pipeline.md)（ChatGPT 生圖），本地圖要進遊戲一樣要過 [quality.md](quality.md) 的美術硬性規定。

## 1. 最終架構

```
MacBook（Apple Silicon，16 GB）
│
├── Open Generative AI
│   └── sd.cpp 本地圖片引擎
│       ├── DreamShaper 8：奇幻場景概念圖
│       └── Anything v5：角色造型探索
│
├── ComfyUI Desktop（獨立實驗環境）
│   └── 嘗試相容的本地影片模型
│       └── 圖片轉影片、角色動作參考
│
├── Godot 4.5
│   ├── Skeleton2D / Bone2D
│   ├── AnimationPlayer
│   └── 正式遊戲角色動畫
│
└── 輸出
    ├── PNG：場景、角色參考圖
    ├── MP4：動作參考影片（如成功生成）
    └── Sprite frames / 骨架動畫：遊戲實際使用
```

**重要區別**：本地生成圖片與本地生成影片是兩個不同流程。Open Generative AI 的本地圖片引擎不等於本地影片引擎；影片模型要另外確認 Mac 相容性、記憶體需求和執行方式。

## 2. 安裝前準備

### 2.1 確認 MacBook 規格

「Apple 選單 → 關於這台 Mac」確認晶片（M1 以上）、記憶體 16 GB、可用空間至少預留 100 GB、記下 macOS 版本。終端機：

```bash
uname -m      # 應顯示 arm64
sw_vers
df -h /
```

### 2.2 建立工作資料夾

```bash
mkdir -p ~/AI-Game-Art/{models,images,video,logs,reference}
```

| 資料夾 | 用途 |
|---|---|
| models | 模型檔案與模型管理 |
| images | AI 生成的 PNG |
| video | AI 生成的影片 |
| logs | 測試紀錄與錯誤日誌 |
| reference | 白貓角色參考圖、動作參考影片、遊戲截圖 |

Open Generative AI 可能把模型下載到自己的應用程式資料目錄，所以這些資料夾不一定是軟體實際使用的模型位置。

把畫風基準截圖 [art-reference/game-night1-village.png](art-reference/game-night1-village.png) 複製一份到 `~/AI-Game-Art/reference/`，做圖生圖（img2img）或比對畫風用。

## 3. 安裝 Open Generative AI

官方來源：<https://github.com/Anil-matcha/Open-Generative-AI/releases>（MIT 授權）。2026-12-18 最新穩定版為 v2.1.0。

1. 打開官方 Releases 頁，下載 Apple Silicon 版 `Open.Generative.AI-2.1.0-arm64.dmg`（約 206 MB）。版本不同時，選官方標示 arm64 的 dmg，不要下載 Intel 版（檔名沒有 arm64 的那個）。
2. 雙擊 dmg，把程式拖進 Applications。
3. 首次啟動若被 macOS 阻擋：先確認檔案來自上面的官方 Releases，再照 Apple 說明，只對這一個 App 放行（「系統設定 → 隱私權與安全性 → 強制打開」）。**不要為了啟動程式而關閉整個系統的安全防護（例如 `spctl --master-disable`）。**
4. 設定本地圖片引擎：Settings → Local Models → sd.cpp → 安裝或初始化，等下載完成，確認沒有顯示初始化失敗。sd.cpp 在 Apple Silicon 上用 Metal GPU 加速。

這個 App 也整合大量雲端模型（要 API Key、會扣額度）。本指南只用 Local 模式，**不填任何 API Key**。

## 4. 第一個圖片模型：DreamShaper 8

先用 DreamShaper 8（SD 1.5，約 2.1 GB），不要一開始就下載大型模型。

1. Settings → Local Models，找 DreamShaper 8，下載並確認狀態為可使用。清單裡沒有就先停，確認 App 版本與官方模型清單，不要從其他網站隨意下載模型。
2. Image Studio 設定：

| 設定 | 測試值 |
|---|---|
| 模型 | DreamShaper 8 |
| 模式 | Local |
| 寬 × 高 | 512 × 512 |
| Steps | 12 |
| Batch size | 1 |
| API Key | 不使用 |

3. 提示詞（照專案畫風基準改寫：淡彩水洗、不描黑邊，見 [ai-pipeline.md](ai-pipeline.md) 與 [templates/chatgpt-image-card.md](templates/chatgpt-image-card.md)）：

```
dark gothic fantasy 2D side-scrolling game background, an ancient stone gate
at the edge of a misty forest, hand-painted with muted gouache and watercolor
washes, no black outlines, edges from value and colour, at most very thin dark
slate line accents, heavily desaturated ash grey, bone white, charcoal, cold slate teal,
green-black shadows, layered fog pushing the distance pale, tiny dim amber
lantern glow as the only warm accent, asymmetrical composition, no characters
```

Negative prompt：

```
pixel art, 3d render, glossy, cartoon, anime cel shading, black outlines, thick ink lines, lineart,
saturated colors, text, ui, watermark, signature
```

這是初始測試值，不保證生成時間。出現記憶體不足或引擎錯誤時，先降解析度與步數，不要立刻換大型模型。

4. 確認真的在本地生成：圖存到 `~/AI-Game-Art/images/`，關掉 App，暫時斷網，再開 App 生一張新圖。已下載模型與引擎、又不需帳號驗證時，應能離線成功。離線失敗就記錄錯誤訊息到 `~/AI-Game-Art/logs/`，不要直接認定所有功能都要 API。

## 5. 第二個圖片模型：Anything v5

DreamShaper 8 成功後再裝。Settings → Local Models → Anything v5 → 下載，回 Image Studio 切模型，確認仍是 Local 模式。

白貓角色概念圖提示詞：

```
a small anthropomorphic white cat adventurer for a dark gothic fantasy 2D
side-scrolling game, full body, side view, neutral standing pose, simple
readable silhouette, holding a small lantern, hand-painted with muted
gouache and watercolor washes, no black outlines, edges from value and colour,
heavily desaturated ash grey, bone white, charcoal, cold slate teal, dim amber
lantern glow as the only warm accent, consistent proportions, flat solid gray
#808080 background, no floor shadow
```

Negative prompt 同第 4 節。存成 `~/AI-Game-Art/reference/white_cat_concept.png`。

**注意**：Anything v5 偏動漫賽璐珞風，很可能不符合本專案不描黑邊的淡彩水洗方向。這一步只用來測模型、探索造型，不直接取代正式角色素材。

## 6. ComfyUI Desktop：獨立的影片實驗環境

ComfyUI 和 Open Generative AI 是兩套獨立工具。它支援 Apple Silicon，但影片模型能不能跑，取決於模型、記憶體和執行後端。

1. 官方網站 <https://www.comfy.org/download> 下載 macOS（Apple Silicon）版，拖進 Applications，照首次啟動指示完成設定。先用 Desktop 版，不要一開始手動裝 Python、PyTorch 和自訂節點。
2. 確認工作流程介面能開、沒有依賴安裝錯誤，先跑一般圖片工作流程。暫時不裝大型影片模型。
3. 確認模型目錄。常見資料夾：

```
ComfyUI/
└── models/
    ├── checkpoints/
    ├── diffusion_models/
    ├── text_encoders/
    ├── vae/
    ├── loras/
    └── controlnet/
```

不要把所有模型都丟進 checkpoints，照各模型官方工作流程放。

## 7. Wan 2.2 影片生成（實驗，有退出條件）

這是相容性測試，不是保證能在 16 GB Mac 上運作的安裝流程。Wan 2.2 官方有 TI2V-5B、I2V-14B、Animate-14B 等模型。

| 路線 | 是否適合這台 Mac |
|---|---|
| Open Generative AI + Wan2GP | 桌面程式能在 Mac 開，但 Wan2GP 推理伺服器要 NVIDIA CUDA 或 AMD ROCm GPU，不能假設可在 Mac 本地運作 |
| ComfyUI + Apple Silicon 相容的影片工作流程 | 可以嘗試，但要確認指定模型與節點支援 Mac；不保證 16 GB 能成功 |

- **先不要下載 Wan 2.2 Animate-14B**：權重本身很大，還要文字編碼器、VAE 等元件，生成時另外吃記憶體，載得進也不代表能在合理時間內生完。
- **TI2V-5B**：先讀官方 GitHub 的執行說明，確認有沒有明確支援 Apple Silicon 的流程、量化與記憶體需求、能不能完全用本地權重。確認前不下載整套模型。官方只給 CUDA 流程時，不要把 Linux／NVIDIA 指令硬搬到 Mac。
- **退出條件**：找不到官方或社群驗證過的 Apple Silicon＋16 GB 流程，就停在這一步，動作參考改用真貓影片或手繪草稿。

## 8. 把 AI 動作參考整合進 Godot 4.5

AI 影片只當動畫參考，不直接當遊戲角色。

### 8.1 動作規格

| 動作 | 用途 |
|---|---|
| Idle | 待機呼吸、耳朵或尾巴輕擺 |
| Run | 地面移動 |
| Jump | 起跳 |
| Fall | 空中下落 |
| Dodge | 閃避 |
| Attack 1–3 | 三段攻擊 |
| Lantern Cast | 提燈施法 |
| Hurt | 受擊反應 |

### 8.2 生成動作參考影片

只在影片模型確定能本地跑時做。短片、單一角色、單一動作、固定鏡頭、簡單背景，不要求模型同時改服裝、外型與鏡頭。跑步範例：

```
a small anthropomorphic white cat adventurer running in place, side view,
full body visible, consistent character design, fixed camera, muted gouache
and watercolor washes, no black outlines, desaturated ash grey and
cold slate teal, clear readable leg movement, stable silhouette, flat gray
background, no camera movement, no scene transition
```

輸出存到 `~/AI-Game-Art/video/`。

### 8.3 在 Godot 重建正式動畫

- 匯入白貓正式素材，保留既有 19 個部件的骨架、樞紐點與掛點。
- 用 Skeleton2D、Bone2D、AnimationPlayer 建正式動畫，照參考影片調骨骼旋轉、位移與時間。
- 用 CharacterBody2D 的移動狀態切換動畫。
- 動畫和碰撞箱、攻擊判定、閃避無敵時間分開處理。
- 在實際遊戲中測動畫與移動是否同步。

**不要把生成影片直接切成逐格素材當正式動畫**：生成影片常有比例漂移、肢體變形、輪廓不一致，會直接傷害角色辨識度與手感。

## 9. 零 API 費用驗證清單

- [ ] Open Generative AI 已安裝
- [ ] sd.cpp 本地圖片引擎已安裝
- [ ] DreamShaper 8 可以生成圖片
- [ ] Anything v5 可以生成圖片
- [ ] 斷網後仍可生成新圖片
- [ ] ComfyUI Desktop 已安裝並可開啟
- [ ] 已確認影片工作流程用本地模型，不是雲端服務
- [ ] 已確認沒有用付費 API Key 或扣雲端額度
- [ ] 已測影片模型能否在 16 GB 記憶體下完成生成
- [ ] 已確認模型授權符合商業用途（DreamShaper、Anything 各自的模型授權要另外查）
- [ ] 成功的角色動作已轉成 Godot 可控制的動畫

## 10. 儲存空間與預算

| 項目 | 額外成本 |
|---|---|
| Open Generative AI | A$0 |
| DreamShaper 8 | A$0 |
| Anything v5 | A$0 |
| ComfyUI Desktop | A$0 |
| 本地模型推理 | A$0 API 費用 |
| 額外 GPU | 暫不購買 |
| 合計 | A$0 軟體支出 |

影片模型、模型快取與輸出會很快吃掉空間。先裝小型圖片模型，整套流程確認後再考慮影片模型。

## 執行順序

1. Open Generative AI + DreamShaper 8
2. Open Generative AI + Anything v5
3. ComfyUI Desktop
4. 確認本地影片模型與 16 GB 記憶體的相容性
5. AI 動作參考影片
6. Godot 骨架動畫正式整合

先拿到真正可用的免費圖片生成能力，再把影片生成當成有明確退出條件的實驗。
