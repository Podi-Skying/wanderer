# 千夜旅人

《千夜旅人》（Thousand Nights Wanderer）是一款以故事為題材的即時卡牌冒險原型。現有版本包含五場連續戰鬥、戰後卡牌選擇、角色累積生命和只保存在本機瀏覽器的夜行幣。

## 開發環境

- Phaser 3、TypeScript、Vite
- Vitest 戰鬥規則測試
- Blender 製作角色模型，輸出透明背景 PNG 供 Phaser 2.5D 戰鬥場景使用
- Node.js 22.12+（目前以 Node 26 開發）

```sh
npm install
npm run dev
```

修改角色模型或材質後，可用 Blender 重新輸出遊戲素材：

```sh
blender --background --python art/blender/generate_assets.py
```

`.blend` 是可編輯的角色場景；PNG 是網頁遊戲載入的角色圖。戰鬥、介面、卡牌和動畫由 Phaser 執行，角色模型目前以預渲染 2.5D 素材呈現。

開啟 Vite 顯示的本機網址。要用同一個 Wi-Fi 網路在手機測試，可執行 `npm run dev -- --host 0.0.0.0`，再用手機瀏覽器開啟終端機列出的區域網路網址。遊戲以橫向 16:9 操作；直向畫面會顯示旋轉提示。

## 檢查

```sh
npm run typecheck
npm run test
npm run build
npm run preview
```

## 操作

- 主選單：點擊「進入夜之書」，或按 Enter / Space。
- 冒險：共五場戰鬥，依序遇到森林哥布林、灰燼竊賊、霧影獵犬、長夜哥布林和古樹守望者。
- 戰鬥：點擊或觸碰手牌出牌。星火每秒回復 1 點，上限 10；每 4 秒自動抽一張牌，手牌上限 8 張。
- 敵人：畫面會顯示攻擊倒數與傷害預告；獵犬每三次攻擊的第三擊較重，古樹守望者半血後會蓄力施放根脈爆發。
- 戰後：第二戰可添一張卡，第三戰可強化一張牌，第四戰可選新卡、強化或恢復生命。旅人的生命和牌組會帶往下一場。
- 夜行幣：每場勝利獲得 10、10、15、15、25 枚。已取得的貨幣即使本次旅程失敗仍保留在同一瀏覽器；目前沒有雲端同步。
- 切到背景時遊戲計時暫停，回到前景後繼續。
- 切到背景時遊戲計時暫停，回到前景後繼續。

## 專案結構

```text
art/blender/generate_assets.py         Blender 角色模型與透明圖輸出流程
art/blender/thousand-nights-characters.blend   可編輯的 Blender 角色場景
public/assets/characters/               旅人、哥布林、霧影獵犬、古樹守望者素材
src/game/scenes/                       主選單、戰鬥、戰後獎勵與旅程結算
src/game/systems/combat.ts             即時戰鬥、敵人意圖與卡牌效果
src/game/systems/adventure.ts          五戰流程、戰後成長、本機貨幣保存
src/game/ui/draw.ts                    卡牌、燈籠光暈與共用繪圖元件
```

## 原型範圍

目前是單人可玩原型。夜行幣以 localStorage 保存在當前瀏覽器，不是雲端存檔；牌組強化只在當次冒險中有效。角色以 Blender 模型預渲染成透明 PNG，尚未加入即時骨架動畫、3D 場景漫遊、登入、雲端同步、分支劇情和音效。
