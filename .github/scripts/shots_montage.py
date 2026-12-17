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
# 右上（x 1000–1280）：設定按鈕（齒輪）在 (1204, 22, 48, 48)，檢查七夜都不和別的東西重疊（sprint3 選單）
if "hud" in flags:
    tl = (0, 0, 500, 140)
    tr = (1000, 0, 1280, 140)
    bottom = (0, 560, 1280, 720)
    row_h = bottom[3] - bottom[1]
    tr_w = tr[2] - tr[0]
    hud = Image.new("RGB", (tl[2] + tr_w + bottom[2], row_h * len(frames)))
    for i, f in enumerate(frames):
        hud.paste(f.crop(tl), (0, i * row_h))
        hud.paste(f.crop(tr), (tl[2], i * row_h))
        hud.paste(f.crop(bottom), (tl[2] + tr_w, i * row_h))
    outputs.append(("hud", hud))
# 夜殼藍光（main.gd 在夜殼長出來 150 毫秒後另外存 nightshell.png）：原尺寸整張，
# 另外印出頭目條那一帶（x 320–960、y 660–690）的平均顏色和碰到上限（≥ 250）的像素比例，檢查看得到藍、沒有過曝
shell_path = Path(sys.argv[1]) / "nightshell.png"
if shell_path.exists():
    shell = Image.open(shell_path).convert("RGB")
    outputs.append(("nightshell", shell))
    band = shell.crop((320, 660, 960, 690))
    px = list(band.getdata())
    n = len(px)
    mean = [round(sum(p[i] for p in px) / n, 1) for i in range(3)]
    hot = sum(1 for p in px if max(p) >= 250) / n
    print(f"NIGHTSHELL_STATS {prefix}nightshell mean_rgb={mean} clipped={hot:.4f}")
else:
    print(f"NIGHTSHELL_STATS {prefix}nightshell 沒有拍到")
# 對話框長句（#32）：main.gd 第一次出現兩行以上的台詞時存的原尺寸 dialogue.png，檢查換行、不超出面板
dialogue_path = Path(sys.argv[1]) / "dialogue.png"
if dialogue_path.exists():
    outputs.append(("dialogue", Image.open(dialogue_path).convert("RGB")))
# 特效原尺寸截圖（main.gd 的 NAMED_FX_SHOTS）：頭目倒下 0.6／1.5／1.8 秒、小怪出手第 80 毫秒、小怪死亡中段，
# 檢查沒有斜切、壓扁、橫滑拖影，面具確實裂開（Sprint 3 第二輪 #33 #34 #35）
for fx_path in sorted(Path(sys.argv[1]).glob("fx_*.png")):
    outputs.append((fx_path.stem, Image.open(fx_path).convert("RGB")))
for name, img in outputs:
    buf = io.BytesIO()
    img.save(buf, "JPEG", quality=72)
    name = prefix + name
    print(f"SHOT_BEGIN {name}")
    print(base64.b64encode(buf.getvalue()).decode())
    print(f"SHOT_END {name}")
