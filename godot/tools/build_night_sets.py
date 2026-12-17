"""把 ChatGPT 的平台組（P03–P07）和七夜燈柱（X02）做成各夜的地面素材。
先用 split_sheet.py 切到 /tmp/split/<編號>/，再跑：python3 godot/tools/build_night_sets.py
輸出 godot/assets/environment/<組名>/ 的 stone_left/mid/right/small、plank_mid、lamp_unlit/lit 和 <組名>.json"""
import json
import os

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "environment")
SETS = {"P03": "sandgate", "P04": "market", "P05": "well", "P06": "library", "P07": "palace"}
# X02 切出來的順序：霧林（不用）、沙路、沉沙門、鏡市、星井、墨塔、未眠宮；每組先暗後亮
LAMPS = {"desert": ("p_2", None), "sandgate": ("p_3", None), "market": ("p_4", "p_5"),
         "well": ("p_6", "p_7"), "library": ("p_8", None), "palace": ("p_9", "p_10")}
LAMP_GROW = 1.25


def load(path):
    return Image.open(path).convert("RGBA")


def half(im):
    return im.resize((im.width // 2, im.height // 2), Image.LANCZOS)


def first_rows(im):
    a = np.asarray(im)[..., 3]
    tops = []
    for x in range(a.shape[1]):
        ys = np.nonzero(a[:, x] > 128)[0]
        tops.append(int(ys[0]) if len(ys) else a.shape[0])
    return np.array(tops)


def surface(im, cols, pct=50):
    tops = first_rows(im)[cols]
    return int(np.percentile(tops, pct))


def split_pair(im):
    a = np.asarray(im)[..., 3].sum(0)
    w = im.width
    lo, hi = int(w * 0.35), int(w * 0.65)
    cut = lo + int(np.argmin(a[lo:hi]))
    return im.crop((0, 0, cut, im.height)), im.crop((cut, 0, w, im.height))


def tight(im):
    return im.crop(im.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox())


def lamp_meta(unlit, lit):
    a = np.asarray(lit).astype(float)
    bright = (a[..., 0] + a[..., 1] + a[..., 2]) * (a[..., 3] / 255.0)
    thr = np.percentile(bright[a[..., 3] > 128], 97)
    ys, xs = np.nonzero(bright >= thr)
    alpha = np.asarray(lit)[..., 3]
    bottom = np.nonzero(alpha.max(1) > 128)[0][-1]
    base_cols = np.nonzero(alpha[max(bottom - 12, 0):bottom + 1].max(0) > 128)[0]
    return {"w": lit.width, "h": lit.height, "base_x": int(base_cols.mean()), "base_y": int(bottom),
            "glow": [int(xs.mean()), int(ys.mean())]}


def write_lamps(name, meta):
    src_unlit, src_lit = LAMPS[name]
    base = load(f"/tmp/split/X02/{src_unlit}.png")
    if src_lit is None:
        unlit, lit = split_pair(base)
    else:
        unlit, lit = base, load(f"/tmp/split/X02/{src_lit}.png")
    unlit, lit = tight(unlit), tight(lit)
    # 兩張畫在同一個大小的框裡，底邊對齊，點亮時燈柱不會跳
    w, h = max(unlit.width, lit.width), max(unlit.height, lit.height)
    out = []
    for im in (unlit, lit):
        canvas = Image.new("RGBA", (w, h))
        canvas.paste(im, ((w - im.width) // 2, h - im.height))
        canvas = canvas.resize((int(w * LAMP_GROW), int(h * LAMP_GROW)), Image.LANCZOS)
        out.append(canvas)
    d = os.path.join(ROOT, name)
    out[0].save(os.path.join(d, "lamp_unlit.png"), optimize=True)
    out[1].save(os.path.join(d, "lamp_lit.png"), optimize=True)
    m = lamp_meta(out[0], out[1])
    meta["lamp_unlit"] = m
    meta["lamp_lit"] = dict(m)


def build(code, name):
    d = os.path.join(ROOT, name)
    os.makedirs(d, exist_ok=True)
    left, mid, right, small = (half(load(f"/tmp/split/{code}/p_{i}.png")) for i in range(1, 5))
    meta = {}
    pieces = {
        "stone_left": (left, surface(left, slice(left.width - 30, left.width - 4))),
        "stone_mid": (mid, surface(mid, slice(mid.width // 4, mid.width * 3 // 4))),
        "stone_right": (right, surface(right, slice(4, 30))),
        "stone_small": (small, surface(small, slice(small.width * 3 // 10, small.width * 7 // 10), 70)),
    }
    pieces["plank_mid"] = pieces["stone_small"]
    for key, (im, sy) in pieces.items():
        im.save(os.path.join(d, key + ".png"), optimize=True)
        meta[key] = {"w": im.width, "h": im.height, "surface_y": sy}
    write_lamps(name, meta)
    with open(os.path.join(d, name + ".json"), "w") as f:
        json.dump(meta, f, indent=1)
    print(name, {k: (v["w"], v["h"], v.get("surface_y")) for k, v in meta.items()})


if __name__ == "__main__":
    for code, name in SETS.items():
        build(code, name)
    # 沙路只加燈柱（平台沿用之前的 A5）
    meta = json.load(open(os.path.join(ROOT, "desert", "desert.json")))
    write_lamps("desert", meta)
    json.dump(meta, open(os.path.join(ROOT, "desert", "desert.json"), "w"), indent=1)
    print("desert lamps", meta["lamp_lit"])
