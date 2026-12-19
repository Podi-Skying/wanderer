"""產生全城切片的房間資料 godot/data/rooms/city.json（城門區 17 間＋鏡市 2 間）。

座標都是世界 px：方格一格 1080 × 600，第 r 列的 y 是 120 + 600r 到 720 + 600r，地面在 600 + 600r。
跑一次：python3 tools/city_rooms.py（會順便做一次和 Godot 一樣的資料檢查，有問題就印出來、不寫檔）。
"""
import json
import sys
from pathlib import Path

CW, CH, OY = 1080, 600, 120
OUT = Path(__file__).resolve().parent.parent / "godot/data/rooms/city.json"


def ground(row):
    return 600 + 600 * row


BG_TOWN = [
    {"art": "far/night3.jpg", "scroll": [0.15, 0.0], "z": -20},
    {"art": "mid.png", "scroll": [0.4, 0.0], "z": -19, "tint": [0.55, 0.5, 0.45], "alpha": 0.7},
]
BG_UNDER = [
    {"art": "far/night3.jpg", "scroll": [0.1, 0.0], "z": -20, "tint": [0.45, 0.42, 0.42]},
]
BG_MARKET = [
    {"art": "far/night4.jpg", "scroll": [0.15, 0.0], "z": -20},
    {"art": "mid.png", "scroll": [0.4, 0.0], "z": -19, "tint": [0.6, 0.5, 0.5], "alpha": 0.7},
]

rooms = []


def room(rid, name, cell, size, solids=(), ledges=(), exits=(), hazards=(), lamps=(), mechs=(), darkness=None, bg=None):
    under = cell[1] >= 1
    r = {"id": rid, "name": name, "cell": list(cell), "size": list(size), "camera": "follow",
         "darkness": darkness if darkness is not None else (0.62 if under else 0.58),
         "bg": bg if bg is not None else (BG_UNDER if under else BG_TOWN),
         "solids": [list(s) for s in solids], "ledges": [list(l) for l in ledges], "exits": list(exits)}
    if hazards:
        r["hazards"] = list(hazards)
    if lamps:
        r["lamps"] = list(lamps)
    if mechs:
        r["mechanisms"] = list(mechs)
    rooms.append(r)


def ex(side, to, span, **kw):
    e = {"side": side, "to": to, "span": list(span)}
    e.update(kw)
    return e


WALK0 = (360, 600)        # 第 0 列走道
WALK1 = (960, 1200)       # 第 1 列（地下）走道
WALKU = (-480, 0)         # 第 -1 列（城牆上）走道

# ---- 城門區 ----
room("G01", "城門營地", (0, 0), (2, 1),
     solids=[(0, 600, 2160, 120), (0, 120, 40, 480)],
     exits=[ex("right", "G02", WALK0)],
     lamps=[{"id": "camp_fire", "x": 1300, "y": 600}])
room("G02", "沉沙盆地", (2, 0), (2, 1),
     solids=[(2160, 600, 140, 120), (2540, 600, 1780, 120)],
     ledges=[(2460, 700, 80)],
     exits=[ex("left", "G01", WALK0), ex("right", "G03", WALK0, requires="sandWalk"),
            ex("bottom", "G09", (2300, 2540), requires="flag:S1")],
     hazards=[{"kind": "spikes", "rect": [3100, 570, 100, 30]}, {"kind": "deep_sand", "rect": [3400, 590, 500, 10]}],
     mechs=[{"id": "S1", "kind": "grate", "rect": [2300, 600, 240, 20], "from": "G09", "side": "below"}])
room("G03", "前哨", (4, 0), (1, 1),
     solids=[(4320, 600, 780, 120), (5340, 600, 60, 120)],
     exits=[ex("left", "G02", WALK0), ex("right", "G04", WALK0),
            ex("bottom", "G08", (5100, 5340), kind="one_way_down", requires="flag:hatch", transition="fade")],
     lamps=[{"id": "gate-lamp-3", "x": 4480, "y": 600}],
     mechs=[{"id": "hatch", "kind": "hatch", "rect": [5100, 600, 240, 20], "requires": "flag:ross_warned", "side": "above"}])
room("G15", "倉庫", (4, -1), (1, 1),
     solids=[(4320, 0, 1080, 120), (4320, -480, 40, 480)],
     exits=[ex("right", "G04", (-240, 0), requires="flag:g04_crack")])
room("G04", "城牆豎井", (5, -1), (1, 2),
     solids=[(5400, 600, 1080, 120), (5400, -480, 40, 240), (5400, 0, 40, 360),
             (6440, 120, 40, 480), (5960, 0, 520, 120)],
     ledges=[(5480, 500, 200), (5760, 400, 200), (5480, 300, 200), (5760, 200, 200), (5480, 100, 200), (5440, 0, 220)],
     exits=[ex("left", "G03", WALK0), ex("left", "G15", (-240, 0), requires="flag:g04_crack"),
            ex("right", "G05", WALKU, requires="mistStep")],
     mechs=[{"id": "g04_crack", "kind": "crack", "rect": [5400, -240, 40, 240], "requires": "puppetThrust", "side": "right"}])
room("G05", "城牆頂", (6, -1), (2, 1),
     solids=[(6480, 0, 970, 120), (8050, 0, 590, 120)],
     ledges=[(7520, -70, 130), (7710, -120, 130), (7900, -80, 130)],
     exits=[ex("left", "G04", WALKU), ex("right", "G06", WALKU, kind="one_way")],
     hazards=[{"kind": "spikes", "rect": [6750, -30, 90, 30]}, {"kind": "pit", "rect": [7450, 60, 600, 60]}])
room("G06", "落沙井", (8, -1), (1, 2),
     solids=[(8640, 600, 240, 120), (9120, 600, 600, 120), (8640, 0, 40, 600), (9680, -480, 40, 720)],
     ledges=[(8880, 700, 80)],
     exits=[ex("left", "G05", WALKU, requires="inkLine"), ex("right", "G07", (240, 600)),
            ex("bottom", "G11", (8880, 9120))])
room("G07", "說書台", (9, 0), (2, 1),
     solids=[(9720, 600, 2160, 120)],
     exits=[ex("left", "G06", (240, 600)), ex("right", "G12", WALK0)],
     lamps=[{"id": "stage-lamp", "x": 9880, "y": 600}])
room("G12", "後台", (11, 0), (1, 1),
     solids=[(11880, 600, 1080, 120)],
     exits=[ex("left", "G07", WALK0), ex("right", "G13", WALK0)])
room("G13", "門前競技場", (12, 0), (2, 1),
     solids=[(12960, 600, 2160, 120)],
     exits=[ex("left", "G12", WALK0), ex("right", "G14", WALK0, requires="flag:boss_door")],
     mechs=[{"id": "boss_door", "kind": "boss_door", "rect": [15040, 120, 40, 480], "requires": "flag:boss_down"}],
     darkness=0.6)
room("G14", "內城門", (14, 0), (1, 1),
     solids=[(15120, 600, 1080, 120)],
     exits=[ex("left", "G13", WALK0, requires="flag:boss_door"),
            ex("right", "M01", WALK0, requires="flag:g14_crack", transition="fade")],
     mechs=[{"id": "g14_crack", "kind": "crack", "rect": [16120, 120, 60, 480], "requires": "puppetThrust", "side": "left"}])
# 地下水道
room("G08", "排水口", (4, 1), (1, 1),
     solids=[(4320, 1200, 1080, 120)],
     exits=[ex("left", "G09", WALK1), ex("right", "G10", WALK1)])
room("G09", "西水道", (2, 1), (2, 1),
     solids=[(2160, 1200, 2160, 120), (2160, 720, 40, 480)],
     ledges=[(2560, 1100, 180), (2320, 1000, 180), (2560, 900, 180), (2320, 800, 180)],
     exits=[ex("right", "G08", WALK1), ex("top", "G02", (2300, 2540), requires="flag:S1")])
room("G10", "東水道", (5, 1), (3, 1),
     solids=[(5400, 1200, 3240, 120)],
     exits=[ex("left", "G08", WALK1), ex("right", "G11", WALK1, requires="sandWalk")],
     hazards=[{"kind": "deep_sand", "rect": [7300, 1190, 500, 10]}])
room("G11", "豎坑", (8, 1), (1, 1),
     solids=[(8640, 1200, 1080, 120)],
     ledges=[(8680, 1100, 180), (8920, 1000, 180), (8680, 900, 180), (8920, 800, 180)],
     exits=[ex("left", "G10", WALK1, requires="sandWalk"), ex("right", "G18", WALK1), ex("top", "G06", (8880, 9120))])
room("G18", "西暗渠", (9, 1), (3, 1),
     solids=[(9720, 1200, 3240, 120)],
     exits=[ex("left", "G11", WALK1), ex("right", "G19", WALK1)])
room("G19", "東暗渠", (12, 1), (3, 1),
     solids=[(12960, 1200, 2260, 120), (15520, 1200, 680, 120), (15220, 1260, 300, 60)],
     exits=[ex("left", "G18", WALK1, requires="mistStep"), ex("right", "M12", (840, 1200), requires="flag:S2")],
     hazards=[{"kind": "water", "rect": [15220, 1210, 300, 50]}],
     mechs=[{"id": "S2", "kind": "grate", "rect": [16160, 840, 40, 360], "from": "M12", "side": "right"}])
# ---- 鏡市 ----
room("M01", "面具街", (15, 0), (2, 1),
     solids=[(16200, 600, 1300, 120), (17740, 600, 620, 120), (18300, 120, 60, 480)],
     ledges=[(17660, 700, 80)],
     exits=[ex("left", "G14", WALK0, requires="flag:g14_crack", transition="fade"), ex("bottom", "M12", (17500, 17740))],
     lamps=[{"id": "mask_street", "x": 16500, "y": 600}], bg=BG_MARKET)
room("M12", "鏡市地窖", (15, 1), (2, 1),
     solids=[(16200, 1200, 2160, 120), (18320, 720, 40, 480)],
     ledges=[(17300, 1100, 180), (17540, 1000, 180), (17300, 900, 180), (17540, 800, 180)],
     exits=[ex("top", "M01", (17500, 17740)), ex("left", "G19", (840, 1200), requires="flag:S2")])


def step(act, x=None, y=None, **kw):
    s = {"act": act}
    if x is not None:
        s["x"] = x
    if y is not None:
        s["y"] = y
    s.update(kw)
    return s


def climb_g04():
    return [
        step("jump", 5600, 500, from_x=5560, note="城牆豎井第 1 階"),
        step("jump", 5820, 400, from_x=5640, note="第 2 階"),
        step("jump", 5620, 300, from_x=5800, note="第 3 階"),
        step("jump", 5820, 200, from_x=5640, note="第 4 階"),
        step("jump", 5620, 100, from_x=5800, note="第 5 階"),
        step("jump", 5560, 0, from_x=5620, note="井口平台"),
    ]


MAIN = [
    step("walk", 2900, 600, note="營地 → 沉沙盆地（走過關著的鐵柵）"),
    step("hazard", 3150, 600, note="故意碰荊棘：回到安全點、扣血"),
    step("jump", 3250, 600, from_x=3060, note="跳過荊棘"),
    step("walk", 4900, 600, note="走過深流沙（沙行）→ 前哨（走過關著的活門）"),
    step("walk", 5560, 600, note="前哨 → 城牆豎井"),
] + climb_g04() + [
    step("jump_dash", 6040, 0, from_x=5650, note="井口跳起來空中閃避上城牆（霧行）"),
    step("walk", 6680, 0, note="城牆頂"),
    step("jump", 6880, 0, from_x=6690, note="跳過城牆上的荊棘"),
    step("walk", 7430, 0),
    step("jump", 7585, -70, from_x=7430, note="斷牆第 1 塊"),
    step("jump", 7775, -120, from_x=7600, note="第 2 塊"),
    step("jump", 7965, -80, from_x=7790, note="第 3 塊"),
    step("jump", 8150, 0, from_x=7990, note="回到城牆"),
    step("fall", 8760, 600, note="跳下落沙井（單向）"),
    step("jump_dash", 9200, 600, from_x=8840, note="跳過井底的洞"),
    step("walk", 10000, 600, note="說書台"),
    step("walk", 12200, 600, note="後台"),
    step("walk", 13600, 600, note="門前競技場"),
    step("flag", flag="boss_down", note="（頭目戰之後接）打倒頭目：頭目門打開"),
    step("grant", ability="puppetThrust", note="（頭目獎勵）影偶突進"),
    step("walk", 15900, 600, note="內城門"),
    step("dash", 16500, 600, from_x=16080, mech="g14_crack", note="突進撞開裂牆 → 面具街（淡出淡入）"),
    step("fall", 17600, 800, note="跳進面具街的井"),
    step("drop", 17600, 1000, note="往下穿平台"),
    step("drop", 17600, 1200, note="再往下穿 → 鏡市地窖"),
    step("walk", 16240, 1200),
    step("interact", 16240, 1200, mech="S2", note="從地窖這邊打開鐵柵 S2"),
    step("walk", 15560, 1200, note="東暗渠"),
    step("jump_dash", 15160, 1200, from_x=15540, note="跳過積水的坑"),
    step("walk", 12000, 1200, note="西暗渠"),
    step("walk", 9200, 1200, note="豎坑"),
    step("walk", 7000, 1200, note="東水道（深流沙，沙行）"),
    step("walk", 4900, 1200, note="排水口"),
    step("walk", 2700, 1200, note="西水道"),
    step("jump", 2650, 1100, from_x=2700, note="井下第 1 階"),
    step("jump", 2420, 1000, from_x=2600),
    step("jump", 2620, 900, from_x=2440),
    step("jump", 2440, 800, from_x=2620),
    step("jump", 2500, 700, from_x=2480, note="鐵柵正下方"),
    step("interact", 2500, 700, mech="S1", note="從下面打開鐵柵 S1（捷徑）"),
    step("jump", 2620, 600, from_x=2520, note="爬回沉沙盆地"),
    step("walk", 3060, 600),
    step("jump", 3250, 600, from_x=3060, note="再跳過荊棘"),
    step("walk", 5560, 600, note="回到城牆豎井"),
] + climb_g04() + [
    step("walk", 5470, 0),
    step("dash", 5000, 0, from_x=5470, mech="g04_crack", note="突進撞開裂牆 → 倉庫"),
    step("map", note="打開地圖"),
]

LOW = [
    step("walk", 5060, 600),
    step("interact", 5060, 600, mech="hatch", note="（羅斯提醒過）從上面打開活門"),
    step("fall", 5220, 1200, note="掉進排水口（單向、淡出淡入）"),
    step("walk", 7000, 1200, note="東水道"),
    step("walk", 8770, 1200, note="豎坑"),
    step("jump", 8770, 1100, from_x=8740),
    step("jump", 9010, 1000, from_x=8840),
    step("jump", 8770, 900, from_x=8940),
    step("jump", 9010, 800, from_x=8840),
    step("jump", 8920, 700, from_x=8940, note="井口下"),
    step("jump", 9150, 600, from_x=8955, note="爬上落沙井"),
    step("walk", 10000, 600, note="說書台"),
]

# ---- 第三夜進城（sprint4）：第三夜的人、怪、燈、頭目放進城市房間 ----
# 設計依據：world-map-v2-city.md §4.2 的配置表（設計文件不進 repo）。主遊戲加 --city 時讀這一段（CityNight）。
# enemies 的 from 是 nights.json 第三夜 enemies 的第幾隻（拿牠的種類、外觀、大小），x、y、home 換成城市座標。
# 頭目區靠著 G13 右邊的頭目門（15040），寬 1280、頭目離左牆 700，和直線版第三夜一樣。
CAST3 = {
    "start": {"room": "G01", "x": 160, "y": 600},
    "lamps": {"camp_fire": {"name": "城門營地的營火", "lines": ["營火還暖著。沙城的城門就在前面。"]}},
    "npcs": {"ross": 4750, "aedren": 10760},
    "talks": {"camp": {"room": "G01"}, "ross": {"x": 4655, "room": "G03"}, "desk": {"x": 10640, "room": "G07"}},
    "triggers": {"left_camp": {"room": "G02", "drop": ["x_gt"]}, "deadline_med": {"room": "G07", "drop": ["x_gt"]},
                 "pouch_deliver": {"room": "G01"}, "late_visit": {"room": "G01"}, "camp_amends": {"room": "G01"}},
    "hints": [{"from": 0, "x": 3300, "y": 600, "room": "G02"}],
    "enemies": [
        {"from": 0, "room": "G02", "x": 2850, "y": 600, "home": [2700, 3000]},
        {"from": 1, "room": "G04", "x": 5950, "y": 600, "home": [5600, 6300]},
        {"from": 2, "room": "G05", "x": 7120, "y": 0, "home": [6940, 7300]},
        {"from": 0, "room": "G10", "x": 6100, "y": 1200, "home": [5800, 6400]},
        {"from": 1, "room": "G18", "x": 10800, "y": 1200, "home": [10500, 11100]},
        {"from": 3, "room": "G12", "x": 12400, "y": 600, "home": [12100, 12700]},
    ],
    "moths": [[6000, 250], [7700, -270], [6900, 950]],
    "arena": {"room": "G13", "left": 13760, "right": 15040, "gate_x": 13820, "boss_x": 14460, "exit_x": 14890},
    # 自動試玩的停靠點：依序送到這些地方（站在地上），附近有怪就打倒、有對話就開；最後進頭目區打頭目
    "stops": [[1300, 600], [2600, 600], [4480, 600], [4700, 600], [5500, 600], [6640, 0], [7775, -120],
              [9880, 600], [10660, 600], [11950, 600], [5500, 1200], [10300, 1200], [13600, 600]],
}


data = {
    "format": 1, "area": "city", "name": "沙城　城門區・鏡市", "art_set": "sandgate",
    "grid": {"cell_w": CW, "cell_h": CH, "origin_x": 0, "origin_y": OY},
    "start": {"room": "G01", "x": 300, "y": 600},
    "events": [{"flag": "boss_down", "room": "G13"}, {"flag": "ross_warned", "room": "G03"}],
    "routes": {
        "main": {"start": {"room": "G01", "x": 300, "y": 600}, "abilities": ["mistStep", "sandWalk"], "flags": [],
                 "map_hover": "G04", "steps": MAIN,
                 "checks": {"all_rooms": True, "min_slides": 14, "min_fades": 1, "min_drops": 2, "hazard_resets": 1,
                            "revisit": ["G02", "G04"], "flags": ["S1", "S2", "g04_crack", "g14_crack", "boss_door"], "map": True}},
        "low": {"start": {"room": "G03", "x": 4560, "y": 600}, "abilities": ["mistStep", "sandWalk"], "flags": ["ross_warned"],
                "steps": LOW,
                "checks": {"rooms": ["G03", "G08", "G10", "G11", "G06", "G07"], "min_fades": 1, "hazard_resets": 0,
                           "flags": ["hatch"]}},
    },
    "rooms": rooms,
    "casts": {"2": CAST3},
}


# ---- 和 Godot 的 RoomMap.validate 一樣的檢查（簡化版）----
def rect(r):
    return (r[0], r[1], r[0] + r[2], r[1] + r[3])


def inter(a, b):
    return min(a[2], b[2]) - max(a[0], b[0]) > 0.5 and min(a[3], b[3]) - max(a[1], b[1]) > 0.5


def contains(a, x, y):
    return a[0] <= x < a[2] and a[1] <= y < a[3]


def check():
    errs = []
    rr = {}
    for r in rooms:
        c, s = r["cell"], r["size"]
        rr[r["id"]] = (c[0] * CW, OY + c[1] * CH, (c[0] + s[0]) * CW, OY + (c[1] + s[1]) * CH)
    ids = list(rr)
    for i in range(len(ids)):
        for j in range(i + 1, len(ids)):
            if inter(rr[ids[i]], rr[ids[j]]):
                errs.append(f"{ids[i]} {ids[j]} 重疊")
    solids = []
    for r in rooms:
        R = rr[r["id"]]
        things = [rect(s) for s in r["solids"]] + [rect(l + [18]) for l in r["ledges"]]
        things += [rect(h["rect"]) for h in r.get("hazards", [])] + [rect(m["rect"]) for m in r.get("mechanisms", [])]
        for t in things:
            if not (t[0] >= R[0] - 0.5 and t[1] >= R[1] - 0.5 and t[2] <= R[2] + 0.5 and t[3] <= R[3] + 0.5):
                errs.append(f"{r['id']} 的 {t} 超出房間 {R}")
        solids += [rect(s) for s in r["solids"]]
    for i in range(len(solids)):
        for j in range(i + 1, len(solids)):
            if inter(solids[i], solids[j]):
                errs.append(f"地形重疊 {solids[i]} {solids[j]}")
    ledges = [rect(l + [18]) for r in rooms for l in r["ledges"]]
    mechs = [rect(m["rect"]) for r in rooms for m in r.get("mechanisms", [])]
    for l in ledges + mechs:
        for s in solids:
            if inter(l, s):
                errs.append(f"平台／機關 {l} 壓到地形 {s}")

    def in_solid(x, y):
        return any(contains(s, x, y) for s in solids)

    opp = {"left": "right", "right": "left", "top": "bottom", "bottom": "top"}

    def probe(R, side, span, inset):
        if side == "left":
            return R[0] + inset, span[1] - 32
        if side == "right":
            return R[2] - inset, span[1] - 32
        if side == "top":
            return (span[0] + span[1]) / 2, R[1] + inset
        return (span[0] + span[1]) / 2, R[3] - inset

    for r in rooms:
        R = rr[r["id"]]
        for e in r["exits"]:
            O = rr[e["to"]]
            sp = sorted(e["span"])
            side = e["side"]
            if side == "right":
                ok = abs(O[0] - R[2]) < 0.5 and sp[0] >= max(R[1], O[1]) - 0.5 and sp[1] <= min(R[3], O[3]) + 0.5
            elif side == "left":
                ok = abs(O[2] - R[0]) < 0.5 and sp[0] >= max(R[1], O[1]) - 0.5 and sp[1] <= min(R[3], O[3]) + 0.5
            elif side == "bottom":
                ok = abs(O[1] - R[3]) < 0.5 and sp[0] >= max(R[0], O[0]) - 0.5 and sp[1] <= min(R[2], O[2]) + 0.5
            else:
                ok = abs(O[3] - R[1]) < 0.5 and sp[0] >= max(R[0], O[0]) - 0.5 and sp[1] <= min(R[2], O[2]) + 0.5
            if not ok or sp[1] - sp[0] < 64:
                errs.append(f"{r['id']}→{e['to']} 出口對不上")
            if e.get("kind", "open") not in ("one_way_down", "one_way"):
                back = [e2 for e2 in next(x for x in rooms if x["id"] == e["to"])["exits"]
                        if e2["to"] == r["id"] and e2["side"] == opp[side] and sorted(e2["span"])[0] < sp[1] and sorted(e2["span"])[1] > sp[0]]
                if not back:
                    errs.append(f"{r['id']}→{e['to']} 沒有回來的出口")
            if in_solid(*probe(R, side, sp, 2)) or in_solid(*probe(O, opp[side], sp, 2)):
                errs.append(f"{r['id']}→{e['to']} 出口被地形擋住 {probe(R, side, sp, 2)} {probe(O, opp[side], sp, 2)}")
    # 可達性（開機關、拿事件旗標）
    def met(req, ab, fl):
        for part in [p for p in req.split("+") if p]:
            if part.startswith("flag:"):
                if part[5:] not in fl:
                    return False
            elif part not in ab:
                return False
        return True

    def reach(frm, ab, fl):
        seen = {frm}
        todo = [frm]
        while todo:
            cur = todo.pop()
            for e in next(x for x in rooms if x["id"] == cur)["exits"]:
                if e["to"] not in seen and met(e.get("requires", ""), ab, fl):
                    seen.add(e["to"])
                    todo.append(e["to"])
        return seen

    def closure(frm, ab, fl):
        fl = set(fl)
        while True:
            seen = reach(frm, ab, fl)
            new = set()
            for r in rooms:
                for m in r.get("mechanisms", []):
                    if m.get("flag", m["id"]) not in fl and m.get("from", r["id"]) in seen and met(m.get("requires", ""), ab, fl):
                        new.add(m.get("flag", m["id"]))
            for ev in data["events"]:
                if ev["flag"] not in fl and ev["room"] in seen:
                    new.add(ev["flag"])
            if not new:
                return seen, fl
            fl |= new

    full = ["mistStep", "sandWalk", "puppetThrust"]
    seen, fl = closure("G01", full, set())
    if len(seen) != len(rooms):
        errs.append(f"從 G01 走不到：{set(rr) - seen}")
    for rid in rr:
        if "G01" not in reach(rid, full, fl):
            errs.append(f"{rid} 回不到 G01")
    seen2, _ = closure("G01", ["mistStep", "sandWalk"], set())
    if seen2 != set(rr) - {"G15", "M01", "M12"}:
        errs.append(f"沒有影偶突進時走得到的房間不對：{sorted(seen2)}")
    # 路線每一跳
    for name, rd in data["routes"].items():
        x, y = rd["start"]["x"], rd["start"]["y"]
        for s in rd["steps"]:
            tx, ty = s.get("x", x), s.get("y", y)
            fx = s.get("from_x", x)
            if s["act"] == "jump" and (y - ty > 110 or abs(tx - fx) > 200):
                errs.append(f"{name} 跳不上：{s} 高 {y - ty} 寬 {abs(tx - fx)}")
            if s["act"] == "jump_dash" and (y - ty > 110 or abs(tx - fx) > 400):
                errs.append(f"{name} 跳閃跳不到：{s}")
            if in_solid(tx, ty - 10):
                errs.append(f"{name} 路點在牆裡：{s}")
            x, y = tx, ty

    errs += check_cast(rr, solids)
    return errs


def _floor_at(solids, x, y):
    """(x, y) 正下方是不是一塊地形的上緣"""
    return any(s[0] <= x <= s[2] and abs(s[1] - y) < 0.5 for s in solids)


def check_cast(rr, solids):
    errs = []
    c = CAST3
    hazards = [rect(h["rect"]) for r in rooms for h in r.get("hazards", [])]
    lamps = [(l["x"], l["y"]) for r in rooms for l in r.get("lamps", [])]
    room_of = {}

    def in_room(rid, x, y):
        R = rr[rid]
        return R[0] <= x < R[2] and R[1] <= y - 32 < R[3]

    st = c["start"]
    if not in_room(st["room"], st["x"], st["y"]) or not _floor_at(solids, st["x"], st["y"]):
        errs.append(f"第三夜起點不在 {st['room']} 的地上")
    patrols = []
    for e in c["enemies"]:
        hl, hr = e["home"]
        if not (hl <= e["x"] <= hr):
            errs.append(f"第三夜敵人 {e} 起點不在巡邏範圍裡")
        for x in range(hl - 40, hr + 41, 20):
            if not in_room(e["room"], x, e["y"]):
                errs.append(f"第三夜敵人 {e['room']} 巡邏到房間外 x {x}")
                break
            if not _floor_at(solids, x, e["y"]):
                errs.append(f"第三夜敵人 {e['room']} 巡邏範圍 x {x} 腳下沒有地")
                break
        zone = (hl - 80, e["y"] - 200, hr + 80, e["y"])
        for h in hazards:
            if inter(zone, h):
                errs.append(f"第三夜敵人 {e['room']} 巡邏範圍離危險區不到 80 px")
        for lx, ly in lamps:
            if ly == e["y"] and hl - 80 < lx < hr + 80:
                errs.append(f"第三夜敵人 {e['room']} 巡邏範圍離燈臺 {lx} 不到 80 px")
        if st["y"] == e["y"] and hl - 80 < st["x"] < hr + 80:
            errs.append("第三夜敵人離起點不到 80 px")
        patrols.append((hl, hr, e["y"]))
    npc_x = dict(c["npcs"])
    for nid, x in npc_x.items():
        for hl, hr, y in patrols:
            if y == 600 and hl - 150 < x < hr + 150:
                errs.append(f"第三夜 NPC {nid} 離巡邏範圍不到 150 px")
    for tid, t in c["talks"].items():
        if "x" in t and not in_room(t["room"], t["x"], 600):
            errs.append(f"第三夜對話 {tid} 不在 {t['room']}")
    for m in c["moths"]:
        if not any(R[0] <= m[0] < R[2] and R[1] <= m[1] < R[3] for R in rr.values()):
            errs.append(f"第三夜飛蛾 {m} 不在任何房間")
        if any(contains(s, m[0], m[1]) for s in solids):
            errs.append(f"第三夜飛蛾 {m} 在牆裡")
    a = c["arena"]
    if not (a["left"] < a["gate_x"] < a["boss_x"] < a["exit_x"] < a["right"]):
        errs.append("第三夜頭目區的左牆、閘門、頭目、出口順序不對")
    for x in (a["left"], a["boss_x"], a["right"] - 1):
        if not in_room(a["room"], x, 600) or not _floor_at(solids, x, 600):
            errs.append(f"第三夜頭目區 x {x} 不在 {a['room']} 的地上")
    door = [m for r in rooms for m in r.get("mechanisms", []) if m["kind"] == "boss_door"]
    if not door or door[0]["rect"][0] != a["right"]:
        errs.append("第三夜頭目區右牆要貼著頭目門")
    for sx, sy in c["stops"]:
        if not _floor_at(solids, sx, sy) and not any(abs(l[1] - sy) < 0.5 and l[0] <= sx <= l[0] + l[2] for r in rooms for l in r["ledges"]):
            errs.append(f"第三夜自動試玩停靠點 {sx},{sy} 腳下沒有地")
        if any(inter((sx - 40, sy - 64, sx + 40, sy), h) for h in hazards):
            errs.append(f"第三夜自動試玩停靠點 {sx},{sy} 在危險區旁")
    return errs


errs = check()
for e in errs:
    print("BAD", e)
if errs:
    sys.exit(1)
OUT.write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print("寫好", OUT, len(rooms), "間")
