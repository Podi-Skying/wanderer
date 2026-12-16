# 千夜旅人

《千夜旅人》（Thousand Nights Wanderer）是一款以故事為題材的回合制卡牌冒險原型。現有版本包含五場連續戰鬥、戰後卡牌選擇、角色累積生命和只保存在本機瀏覽器的夜行幣。

## 開發環境

- Phaser 3、TypeScript、Vite
- Vitest 戰鬥規則測試
- Blender 製作角色模型、正側背三視圖與 15 秒開場動畫；Phaser 載入預渲染的 2.5D 素材
- Node.js 22.12+（目前以 Node 26 開發）

```sh
npm install
npm run dev
```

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
- 冒險：共五場戰鬥，依序遇到森林哥布林、灰燼竊賊、霧影獵犬、長夜哥布林和古樹守望者。
- 探索：使用方向鍵或 WASD 沿霧林小徑移動，走近石門後按 E 進入戰鬥。角色會依移動方向切換正面、側面與背面圖。
- 戰鬥：每回合抽 5 張牌並恢復 10 點星火；點擊、觸碰、拖曳至合法目標或按 1–8 出牌。按 Space / Enter 結束回合；剩餘手牌會棄置。手牌上限 8 張。
- 敵人：HUD 會顯示下一個行動與傷害；霧影獵犬每三次行動的第三擊較重，古樹守望者半血後會蓄力施放根脈爆發。
- 戰後：第二戰可添一張卡，第三戰可強化一張牌，第四戰可選新卡、強化或恢復生命；可用數字鍵選擇、方向鍵移動焦點、Enter / Space 確認。旅人的生命和牌組會帶往下一場。
- 夜行幣：每場勝利獲得 10、10、15、15、25 枚。已取得的貨幣即使本次旅程失敗仍保留在同一瀏覽器；目前沒有雲端同步。
- 切到背景時遊戲計時暫停，回到前景後繼續；系統偏好減少動態效果時會停用漂浮、視差和閃爍動畫。

## 專案結構

```text
art/blender/generate_assets.py         Blender 角色模型與透明圖輸出流程
art/blender/thousand-nights-characters.blend   可編輯的 Blender 角色場景
art/blender/thousand-nights-opening.blend       可編輯的 Blender VSE 開場動畫
public/assets/characters/               四名角色遊戲圖與正側背三視圖
public/assets/opening-cinematic.mp4      15 秒主選單序章影片
src/game/scenes/                       主選單、方向鍵探索、戰鬥、戰後獎勵與旅程結算
src/game/systems/combat.ts             回合制戰鬥、敵人意圖與卡牌效果
src/game/systems/exploration.ts        方向鍵移動、森林路徑邊界與視角朝向
src/game/systems/adventure.ts          五戰流程、戰後成長、本機貨幣保存
src/game/ui/draw.ts                    卡牌、燈籠光暈與共用繪圖元件
```

## 原型範圍

目前是單人可玩原型。夜行幣以 localStorage 保存在當前瀏覽器，不是雲端存檔；牌組強化只在當次冒險中有效。角色以 Blender 模型預渲染成透明 PNG，尚未加入即時骨架動畫、3D 場景漫遊、登入、雲端同步、分支劇情和音效。

## 角色三視圖

| 角色 | 正面 | 側面 | 背面 |
| --- | --- | --- | --- |
| 提燈旅人 | [PNG](public/assets/characters/turnarounds/traveler-front.png) | [PNG](public/assets/characters/turnarounds/traveler-side.png) | [PNG](public/assets/characters/turnarounds/traveler-back.png) |
| 森林哥布林 | [PNG](public/assets/characters/turnarounds/forest-goblin-front.png) | [PNG](public/assets/characters/turnarounds/forest-goblin-side.png) | [PNG](public/assets/characters/turnarounds/forest-goblin-back.png) |
| 霧影獵犬 | [PNG](public/assets/characters/turnarounds/mist-hound-front.png) | [PNG](public/assets/characters/turnarounds/mist-hound-side.png) | [PNG](public/assets/characters/turnarounds/mist-hound-back.png) |
| 古樹守望者 | [PNG](public/assets/characters/turnarounds/ancient-guardian-front.png) | [PNG](public/assets/characters/turnarounds/ancient-guardian-side.png) | [PNG](public/assets/characters/turnarounds/ancient-guardian-back.png) |
