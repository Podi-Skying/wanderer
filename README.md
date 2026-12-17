# 千夜旅人

**▶ [點這裡直接在瀏覽器玩](https://podi-skying.github.io/wanderer/)**（電腦版 Chrome、Edge、Safari、Firefox 都可以，也支援手把）

🌙 [Godot 4 新版：七夜都能玩，換上 ChatGPT 新美術](https://podi-skying.github.io/wanderer/godot/)

《千夜旅人》（Thousand Nights Wanderer）是一款哥德童話風格的橫向卷軸動作冒險遊戲。你是提著燈的白貓旅人，走過沙城的七個夜晚，把被說書人藏起來的故事一夜一夜點亮。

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

- 倒下時，身上的星沙會留在原地，走回去就能撿回來。
- 在點亮的燈臺前按 E（燈火和燈油都滿時），可以用星沙升級燈芯、燈身和篇章墨。
- 每個頭目有三個階段，出招前都有明顯的預兆。

## 操作

| 動作 | 鍵盤 | 手把 |
|---|---|---|
| 移動 | A / D | 左搖桿、十字鍵 |
| 跳躍 | Space | A |
| 閃避 | Shift | 左肩鍵（LB） |
| 提燈斬（三段連擊） | X | X |
| 星火 | C | Y |
| 舉燈（照出隱藏的路） | 按住 V | 右扳機（RT） |
| 燈臺、墨線 | E | 十字鍵上 |
| 篇章 | Q | B |
| 暫停 | Esc | Start |
| 音效開關 | 暫停時按 N | |

## 自己在電腦上跑

需要 Node.js 22 以上。

```sh
npm install
npm run dev
```

開啟 Vite 顯示的本機網址。要用同一個 Wi-Fi 在手機測試，可執行 `npm run dev -- --host 0.0.0.0`，再用手機開終端機列出的網址。遊戲以橫向 16:9 操作。

## 檢查

```sh
npm run typecheck
npm run test
npm run build
npm run preview
```

## 網頁版怎麼更新

`main` 分支每次推上新版本，GitHub Actions 會先跑測試，再建好網頁版並直接部署到 GitHub Pages（Settings → Pages 的來源設成 GitHub Actions）。PR 只會檢查測試和建置能不能過。

## 製作流程與文件

- `docs/studio/`：工作室章程。各部門（製作、設計、程式、美術動畫、QA、音效、發行）的職責、交付物、驗收標準、品質規定與每個 Sprint 的任務表
- `docs/production-pipeline.md`：前期製作、垂直切片、Alpha、Beta 的檢查清單與數值平衡表
- `src/game/data/nights.ts`：七夜的地形、敵人、頭目
- `src/game/systems/`：戰鬥、移動能力、遺沙、燈臺修繕、音效等規則（都有測試）

## 美術與工具

- Phaser 3、TypeScript、Vite、Vitest
- 白貓的設定圖與部件圖由 Kai 繪製，遊戲裡用部件組成骨架動畫；`art/scripts/` 是去背、切部件、打包和預覽姿勢的腳本
- 音效與環境底音全部在瀏覽器裡即時合成，沒有外部音檔

修改角色模型或材質後，可用 Blender 重新輸出四名角色素材與正側背三視圖：

```sh
blender --background --python art/blender/generate_assets.py
```

`.blend` 是可編輯的角色場景；PNG 是網頁遊戲載入的角色圖。戰鬥、介面、卡牌和場景動態由 Phaser 執行，角色模型目前以預渲染 2.5D 素材呈現。主選單的「重播序章」會播放 Blender VSE 製作的開場影片；按 Esc、Space 或「略過序章」可返回主選單。

重新製作序章影片（需安裝 Blender 與 FFmpeg）：

    blender --background --python art/blender/create_opening_sequence.py

[開場影片 MP4](public/assets/opening-cinematic.mp4)｜[可編輯的 VSE 工程](art/blender/thousand-nights-opening.blend)

開啟 Vite 顯示的本機網址。要用同一個 Wi-Fi 網路在手機測試，可執行 `npm run dev -- --host 0.0.0.0`，再用手機瀏覽器開啟終端機列出的區域網路網址。遊戲以橫向 16:9 操作；直向畫面會顯示旋轉提示。

## 檢查

```sh
npm run typecheck
npm run test
npm run build
npm run preview
```

## 操作

- 主選單：點擊「踏上五夜旅程」，或按 Enter / Space；點擊「重播序章」可觀看開場動畫。
- 冒險：開始旅程後直接進入橫向捲軸關卡，五夜依序遇到森林哥布林、灰燼竊賊、霧影獵犬、長夜哥布林和古樹守望者。
- 操作：A / D 或方向鍵移動，Space / W / ↑ 跳躍（可二段跳），Shift 閃避，X 提燈斬擊，C 消耗燈火施法，E 開啟石門，Esc 暫停；生命歸零後按 R 重新開始。畫面左下角的技能圖示會以環形倒數顯示冷卻時間。
- 戰鬥：玩家與敵人即時移動。哥布林近身重擊、灰燼竊賊遠程投射、霧影獵犬迅速撲擊，守望者攻擊範圍較廣；蓄力時會在 HUD 與地面顯示危險提示。近戰與星火會實際扣除敵方生命，受擊會扣除生命並附帶短暫無敵時間。
- 關卡：在哥德式彩窗遺跡、石柱與森林裂隙間移動；可跳上單向石台，越過地面缺口，擊退守衛後前往石門。每夜戰後保留剩餘生命並取得夜行幣；第五夜完成後進入旅程結算。
- 卡牌：卡牌戰鬥系統及其單元測試仍保留，暫不在開始旅程的主流程中使用；未來可將卡牌效果改成被動符文、技能或一次性道具。
- 夜行幣：擊敗守衛會掉落可拾取的金幣，拾取後立即更新旅人 HUD、旅程收入與本機存檔。每場勝利另獲得 10、10、15、15、25 枚。已取得的貨幣即使本次旅程失敗仍保留在同一瀏覽器；目前沒有雲端同步。
- 切到背景時遊戲計時暫停，回到前景後繼續；系統偏好減少動態效果時會停用漂浮、視差和閃爍動畫。

## 專案結構

```text
art/blender/generate_assets.py         Blender 角色模型與透明圖輸出流程
art/blender/thousand-nights-characters.blend   可編輯的 Blender 角色場景
art/blender/thousand-nights-opening.blend       可編輯的 Blender VSE 開場動畫
public/assets/characters/               遊戲裡用到的角色圖與白貓骨架部件
public/assets/opening-cinematic.mp4      15 秒主選單序章影片
art/concepts/white-cat-wanderer/         新白貓旅人三視圖、動作稿與遊戲精靈圖
art/legacy/                              舊版三視圖與白貓單張圖，只留作參考
src/game/scenes/                       開機、主選單、序章、七夜旅程（NightScene）與旅程結算
src/game/data/nights.ts                七夜的地形、怪物、頭目與燈臺
src/game/systems/                      敵人與頭目 AI、連段、移動能力、星沙、修繕、音效、白貓骨架
src/game/systems/adventure.ts          本機存檔與星沙
src/game/ui/draw.ts                    文字、面板與按鈕
```

## 原型範圍

目前是單人可玩原型。夜行幣以 localStorage 保存在當前瀏覽器，不是雲端存檔。新角色精靈圖含待機、兩格跑步、跳躍、斬擊與施法六格；跑步循環仍是早期姿勢驗證，尚未完成多格逐幀動畫、受擊／死亡動畫、關卡地圖編輯器、音效、登入或雲端同步。

新角色美術板位於 `art/concepts/white-cat-wanderer/`；附圖風格分析與玩法轉型方向見 `docs/side-scroller-art-direction.md`。

## 角色三視圖（舊版參考圖，不會打包進網頁版）

| 角色 | 正面 | 側面 | 背面 |
| --- | --- | --- | --- |
| 提燈旅人 | [PNG](art/legacy/turnarounds/traveler-front.png) | [PNG](art/legacy/turnarounds/traveler-side.png) | [PNG](art/legacy/turnarounds/traveler-back.png) |
| 森林哥布林 | [PNG](art/legacy/turnarounds/forest-goblin-front.png) | [PNG](art/legacy/turnarounds/forest-goblin-side.png) | [PNG](art/legacy/turnarounds/forest-goblin-back.png) |
| 霧影獵犬 | [PNG](art/legacy/turnarounds/mist-hound-front.png) | [PNG](art/legacy/turnarounds/mist-hound-side.png) | [PNG](art/legacy/turnarounds/mist-hound-back.png) |
| 古樹守望者 | [PNG](art/legacy/turnarounds/ancient-guardian-front.png) | [PNG](art/legacy/turnarounds/ancient-guardian-side.png) | [PNG](art/legacy/turnarounds/ancient-guardian-back.png) |
