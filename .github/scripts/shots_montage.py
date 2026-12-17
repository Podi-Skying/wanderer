"""把自動建置截的畫面拼成縮圖和白貓特寫，用 base64 印在記錄裡。"""
import base64
import io
import sys
from pathlib import Path

from PIL import Image

shots = sorted(Path(sys.argv[1]).glob("f_*.png"))
prefix = sys.argv[2] if len(sys.argv) > 2 else ""
if not shots:
    print("沒有截到圖")
    sys.exit(0)
frames = [Image.open(p).convert("RGB") for p in shots]
w, h = 480, 270
cols = 2
rows = (len(frames) + cols - 1) // cols
montage = Image.new("RGB", (w * cols, h * rows))
for i, f in enumerate(frames):
    montage.paste(f.resize((w, h)), ((i % cols) * w, (i // cols) * h))
# 特寫：主角在畫面中間偏左、地面附近
cw, ch = 420, 300
close = Image.new("RGB", (cw * 4, ch * ((len(frames) + 3) // 4)))
for i, f in enumerate(frames):
    fx, fy = f.size
    left = int(fx * 0.5 - cw * 0.75)
    top = int(fy * 0.83 - ch)
    close.paste(f.crop((left, top, left + cw, top + ch)), ((i % 4) * cw, (i // 4) * ch))
# 最後一張用原始 1280x720 輸出，檢查字幕和結局文字有沒有被切到
outputs = [("montage", montage), ("closeup", close), ("full", frames[-1])]
# 第三個參數 band：每一張的地面帶（y 540–700，字幕、提示、頭目名字那幾行）用原始解析度疊起來，檢查字和字底
flags = sys.argv[3:]
if "band" in flags:
    top, bottom = 540, 700
    band = Image.new("RGB", (frames[0].size[0], (bottom - top) * len(frames)))
    for i, f in enumerate(frames):
        band.paste(f.crop((0, top, f.size[0], bottom)), (0, i * (bottom - top)))
    outputs.append(("band", band))
# hud：每一張的左上（生命、燈火、徽章）和最下面一帶（技能欄、頭目條）原始解析度並排，檢查 HUD 不放大、不重疊
if "hud" in flags:
    tl = (0, 0, 460, 140)
    bottom = (0, 560, 1280, 720)
    row_h = bottom[3] - bottom[1]
    hud = Image.new("RGB", (tl[2] + bottom[2], row_h * len(frames)))
    for i, f in enumerate(frames):
        hud.paste(f.crop(tl), (0, i * row_h))
        hud.paste(f.crop(bottom), (tl[2], i * row_h))
    outputs.append(("hud", hud))
for name, img in outputs:
    buf = io.BytesIO()
    img.save(buf, "JPEG", quality=72)
    name = prefix + name
    print(f"SHOT_BEGIN {name}")
    print(base64.b64encode(buf.getvalue()).decode())
    print(f"SHOT_END {name}")
