# Sprint 1 美術驗收（CI 49985832890，ac1a6c4）

截圖：`/mnt/project-files/qianye/screens/sprint1-after/`

## 1. 總評
這輪 14 項全部換成美術圖，沒看到過曝或光暈疊加；剩下的是地形機關和石門的配色、對位。完成度約 80%（上一輪約 60%）。

## 2. 問題清單
- P2｜n5/n6/n7 closeup｜night_level.gd:421｜石塊、裂牆後面有深色方框｜刪掉 draw_rect，改用直式整張圖
- P2｜n4 closeup｜裂牆只取一小段疊三層，接縫明顯、略放大、金色太亮；碎了留半透明方塊（:360）｜新圖；碎裂改 rock_chips＋impact_dust
- P2｜n7｜墨鉤光暈 draw_circle、繩子 draw_line（:385）｜光暈改 star_spark；繩子要新圖
- P2｜n6/n7｜pool.png 放大 1.7 倍，底下 draw_rect、漣漪 draw_line｜要寬版墨池圖
- P2｜n2–n7｜每一夜都是同一扇長苔蘚的森林石門｜每一夜換對應的門
- P2｜n1/n5/n7 full｜石門和守像、白色頭目顏色太接近，頭目被吃掉｜GATE_TINT 0.64→約 0.48 並偏冷
- P2｜n2/n6 full｜字幕壓到主角，頭目名字壓提示（UI 下一輪）
- P3｜n2–n4、n7｜流沙底 draw_rect、沙粒 draw_line，略放大｜沙粒改粒子圖
- P3｜各夜｜受擊整隻變正紅，跑出色盤｜改暖白閃
- P3｜n1/n3 full｜頭目崩落沉進地面約 45px｜底部對齊地面
- P3｜n5｜霧波和白貓同色｜霧波偏冷、降 alpha
- P3｜截圖｜沒拍到落石、砸地、光球、燈蛾粉｜請 QA 加拍
- P4｜血條、HUD、對話框（已知）；npc.gd 備用幾何圖；沒用到的 arena_wall_view

## 3. 要向 ChatGPT 要的新素材
- crack-wall-tall.png｜整根直立裂牆，中間發亮的裂縫｜1024×1536
- lotus-block-tall.png｜蓮花石柱｜1024×1536
- hook-chain.png｜墨鉤＋垂下的鏈子｜1024×1536
- ink-pool-wide.png｜寬墨池，兩側岩岸｜1536×1024
- terrain-particles.png｜沙粒、墨漣漪各 3 格｜1536×1024
- gate-sand／market／well／library／palace.png｜各夜石門，左右兩格：未亮／發亮｜1536×1024
- 仍在等：arena-pillar.png、rock-shadow.png（上次提示詞 A、B）
