# 千夜旅人

**▶ [在瀏覽器直接玩](https://podi-skying.github.io/wanderer/godot/)**（電腦版 Chrome、Edge、Safari、Firefox；支援手把；手機、平板會自動顯示觸控按鍵）

《千夜旅人》（Thousand Nights Wanderer）是一款哥德童話風格的橫向卷軸動作冒險。你是提著燈的白貓旅人，走過沙城的七個夜晚，把被說書人藏起來的故事一夜一夜點亮。

## 燈靈試玩版

**[直接在瀏覽器玩燈靈試玩版](https://podi-skying.github.io/wanderer/godot/?demo=lantern)**

Mac 安裝 Godot 4.5 後，雙擊 [Lantern Spirits.command](Lantern%20Spirits.command)，或在 Godot 開啟 [demo.tscn](godot/demo.tscn) 按 F6。這個版本只玩第一夜，進度獨立，設定與正式旅程共用。按 Q 切換燈蛾和暖燈，按 F 使用。連擊最後一段會多飛出一隻燈蛾。到燈臺按 E 補滿燈靈，普通敵人也會回來。

試玩數值與教學放在 [lantern.json](godot/data/profiles/lantern.json)，修改後重開生效。[操作、設計與測試說明](docs/lantern-spirits.md) 包含新增燈靈、換數值及延長試玩範圍的做法。

## 七個夜晚

| 夜 | 地點 | 守夜的頭目 | 得到的能力 |
|---|---|---|---|
| 一 | 霧林邊境 | 石門守像 | 霧行（空中閃避） |
| 二 | 流沙古道 | 鈴駝之主 | 沙行（走過流沙不下陷） |
| 三 | 沉沙門 | 斷弦說書人哈希姆 | 影偶（閃避撞碎裂牆） |
| 四 | 鏡市 | 千面商人瑪菈 | 紙鳶（二段跳） |
| 五 | 星井 | 井底的歌者奈拉 | 星潛（潛水游過去） |
| 六 | 墨塔書院 | 老墨師 | 墨線（空中拉向墨鉤） |
| 七 | 未眠宮 | 未眠之王 | 結局 |

- 倒下時，身上的星沙會留在原地，走回去就能撿回來；再倒一次，上一堆就散掉。
- 在點亮的燈臺前按 E（燈火和生命都滿時），可以用星沙升級燈芯、燈身和篇章墨。
- 每個頭目有三個階段，出招前都有明顯預兆（最少 400 ms）。
- 你的選擇會累積七罪；罪越重，白貓身上的懲罰越明顯。

## 操作

| 動作 | 鍵盤 | 手把 |
|---|---|---|
| 移動 | A / D 或方向鍵 | 左搖桿、十字鍵 |
| 跳躍 | Space / W / ↑ | A |
| 閃避 | Shift | 左肩鍵（LB） |
| 提燈斬（三段連擊） | X / J | X |
| 星火 | C / K | Y |
| 舉燈（照出隱藏的路） | 按住 V / L | 右扳機（RT） |
| 開始對話、燈臺、墨線 | E | 十字鍵上 |
| 對話下一句 | Enter | A |
| 篇章 | Q | B |
| 暫停／設定 | Esc / P | Start |

選單和技能欄都可以用滑鼠點。第三夜（沉沙門）在城裡的房間走，一般玩到第三夜就會進城；想直接跳到第三夜：網址後面加 `?night=3`（會蓋掉第三夜的存檔）。設定裡有主音量、音效、全螢幕、畫面震動和字幕速度。

## 自己在電腦上跑

需要 [Godot 4.5.1](https://godotengine.org/download/archive/4.5.1-stable/)（和 CI 同版本，避免匯入檔跑掉）。

```sh
godot --path godot            # 直接開遊戲
godot -e --path godot         # 用編輯器開
```

## 檢查

```sh
godot --headless --path godot --import
godot --headless --path godot -s res://tests/run_tests.gd                         # 邏輯測試
godot --headless --path godot --fixed-fps 60 -- --smoke-frames=5400                # 第一夜自動試玩
godot --headless --path godot --fixed-fps 60 -- --smoke-frames=4200 --night=2      # 第 2–7 夜
godot --headless --path godot --fixed-fps 60 -- --smoke-frames=3000 --pause-check
godot --headless --path godot --fixed-fps 60 -- --smoke-frames=1500 --force-death
```

其他參數：`--via-title`、`--resume-outro`、`--terrain-tour`、`--touch-ui`（強制顯示觸控按鍵）、`--shot-dir=<資料夾>`（截圖）。

## 網頁版怎麼更新

推上 `main` 後，`.github/workflows/deploy-pages.yml` 匯出 Godot 網頁版並部署到 GitHub Pages 的 `/godot/`；網址根目錄只轉址到 `/godot/`。`godot.yml` 在每個 PR 跑邏輯測試、七夜自動試玩與截圖。

## 專案結構

```text
godot/                    遊戲本體（Godot 4.5，GDScript）
  scripts/main.gd         每一夜的總指揮
  scripts/systems/        頭目、敵人、七罪、事件、存檔、音效、選單流程
  scripts/player/ · enemies/ · boss/ · level/ · ui/
  data/                   七夜關卡、劇本、七罪規則、房間
  assets/                 遊戲用的 WebP 素材
  tests/run_tests.gd      邏輯測試
  tools/                  切圖、WebP 轉檔、字型子集工具
art/                      美術原稿（不打包）：source/godot-assets 是遊戲素材的原始 PNG／JPG
docs/studio/              工作室章程、品質標準、Sprint 任務與交接單
```

## 美術與音效

- 白貓由部件組成骨架動畫（`godot/scripts/systems/cat_rig.gd`），`art/scripts/` 是去背、切部件和預覽姿勢的腳本。
- 新素材先把原稿放進 `art/source/godot-assets/`，再用 `godot/tools/convert_assets_webp.py` 轉成 WebP 放進 `godot/assets/`。
- 音效全部用程式即時合成（`godot/scripts/systems/sfx.gd`），沒有外部音檔。
