## 把 ChatGPT 的灰底圖譜去背、切開：燈蛾振翅、草偶走路、介面框、技能圖示、能力圖示
## python3 godot/tools/cut_ui.py <incoming 資料夾> <godot 資料夾>
import sys, json
import numpy as np
from PIL import Image
from scipy import ndimage

src_dir, godot = sys.argv[1], sys.argv[2]


def key(path, lo=14.0, hi=34.0, seed_thr=8.0, min_area=800):
    """跟 key_background.py 同一套：從圖邊的平灰往外長，柔邊扣掉灰色溢色，不裁切"""
    im = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    edge = np.concatenate([im[:4].reshape(-1, 3), im[-4:].reshape(-1, 3), im[:, :4].reshape(-1, 3), im[:, -4:].reshape(-1, 3)])
    bg = np.median(edge, axis=0)
    dist = np.sqrt(((im - bg) ** 2).sum(-1))
    flat = dist < seed_thr
    lab, n = ndimage.label(flat)
    sizes = ndimage.sum(flat, lab, range(1, n + 1))
    border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    keep = [i + 1 for i, s in enumerate(sizes) if s >= min_area or (i + 1) in border]
    region = ndimage.binary_propagation(np.isin(lab, keep), mask=dist <= hi)
    alpha = np.ones(dist.shape, np.float32)
    ramp = np.clip((dist - lo) / (hi - lo), 0, 1)
    alpha[region] = ramp[region]
    a3 = alpha[..., None]
    rgb = np.where(a3 < 1, np.clip((im - bg * (1 - a3)) / np.maximum(a3, 1e-3), 0, 255), im)
    return Image.fromarray(np.dstack([rgb, alpha * 255]).astype(np.uint8), 'RGBA')


def slots(img, n):
    w = img.width / n
    return [img.crop((round(i * w), 0, round((i + 1) * w), img.height)) for i in range(n)]


def strip(img, n, scale, out, extra=None):
    """等寬切 n 格，所有格子用同一個外框（保住原圖每格的相對位置），橫排成一張"""
    cells = slots(img, n)
    boxes = [c.getbbox() for c in cells]
    box = (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))
    cells = [c.crop(box) for c in cells]
    fw, fh = round(cells[0].width * scale), round(cells[0].height * scale)
    sheet = Image.new('RGBA', (fw * n, fh))
    for i, c in enumerate(cells):
        sheet.paste(c.resize((fw, fh), Image.LANCZOS), (i * fw, 0))
    sheet.save(out, optimize=True)
    meta = {'frames': n, 'w': fw, 'h': fh}
    a = np.asarray(sheet)[:, :, 3]
    # 腳底：每格最下面 6% 有顏色的欄位中心，取平均（草偶用來對齊腳）
    feet = []
    for i in range(n):
        cell = a[:, i * fw:(i + 1) * fw]
        ys = np.where(cell.max(1) > 128)[0]
        bottom = cell[max(ys.max() - int(fh * 0.06), 0):ys.max() + 1]
        xs = np.where(bottom.max(0) > 128)[0]
        feet.append(float(xs.mean()) / fw)
        meta.setdefault('base_y', 0)
        meta['base_y'] = max(meta['base_y'], int(ys.max()))
    meta['foot_x'] = round(sum(feet) / n, 3)
    if extra:
        meta.update(extra)
    json.dump(meta, open(out.replace('.png', '.json'), 'w'), indent=1)
    print(out, meta)


def icons(img, n, size, out_fmt):
    for i, c in enumerate(slots(img, n)):
        c = c.crop(c.getbbox())
        side = max(c.size)
        sq = Image.new('RGBA', (side, side))
        sq.paste(c, ((side - c.width) // 2, (side - c.height) // 2))
        sq.resize((size, size), Image.LANCZOS).save(out_fmt % (i + 1), optimize=True)
    print(out_fmt, n)


# 翅膀上的眼紋是灰的，不能當成被圍住的背景挖掉，只從圖邊往裡去背
moth = key(src_dir + '/A10-moth.png', lo=8.0, hi=18.0, seed_thr=5.0, min_area=10 ** 9)
strip(moth, 6, 0.45, godot + '/assets/enemies/lantern-moth-flap.png')
walk = key(src_dir + '/A13-straw-walk.png')
strip(walk, 8, 0.6, godot + '/assets/enemies/straw-doll-walk.png')
icons(key(src_dir + '/A12-skill-icons.png', lo=6.0, hi=26.0), 4, 128, godot + '/assets/ui/skill_%d.png')
icons(key(src_dir + '/X04.png'), 6, 96, godot + '/assets/ui/ability_%d.png')

# 介面框：去背後把相連的部分（加 14px 合併）當一件，依位置命名
ui = key(src_dir + '/A11-ui-frames.png')
a = np.asarray(ui)[:, :, 3] > 40
lab, n = ndimage.label(ndimage.binary_dilation(a, iterations=14))
objs = ndimage.find_objects(lab)
parts = sorted([(s[0].start, s[1].start, s[0].stop, s[1].stop) for s in objs], key=lambda b: -(b[2] - b[0]) * (b[3] - b[1]))[:5]
meta = {}
lab_of = {}
for k, s_ in enumerate(objs):
    lab_of[(s_[0].start, s_[1].start, s_[0].stop, s_[1].stop)] = k + 1
for y0, x0, y1, x1 in parts:
    # 只留這一件自己的像素，旁邊別件伸進外框的部分不要
    own = np.asarray(ui).copy()
    own[lab != lab_of[(y0, x0, y1, x1)]] = 0
    piece = Image.fromarray(own, 'RGBA').crop((x0, y0, x1, y1))
    piece = piece.crop(piece.getbbox())
    w, h = piece.size
    if w < 1.4 * h:
        name = 'medallion' if y0 < ui.height * 0.3 else 'slot'
    elif w > ui.width * 0.7:
        name = 'boss_frame'
    elif w > ui.width * 0.45:
        name = 'bar_long'
    else:
        name = 'bar_short'
    piece = piece.resize((w // 2, h // 2), Image.LANCZOS)
    piece.save(godot + '/assets/ui/%s.png' % name, optimize=True)
    # 長條框：中間欄位裡，上下兩條橫桿之間的空隙就是條的位置
    col = np.asarray(piece)[:, piece.width // 4 - 10:piece.width // 4 + 10, 3].max(1) > 100
    rows = np.where(col)[0]
    gaps = [(rows[i] + 1, rows[i + 1]) for i in range(len(rows) - 1) if rows[i + 1] - rows[i] > 2]
    gap = [int(g) for g in max(gaps, key=lambda g: g[1] - g[0])] if gaps else None
    meta[name] = {'w': piece.width, 'h': piece.height, 'gap': gap}
    if gap and name != 'slot':
        # 兩端收尾之間的空隙：條的左右邊界
        row = np.asarray(piece)[(gap[0] + gap[1]) // 2, :, 3] < 60
        cx = piece.width // 2
        x0 = cx
        while x0 > 0 and row[x0 - 1]:
            x0 -= 1
        x1 = cx
        while x1 < piece.width - 1 and row[x1]:
            x1 += 1
        meta[name]['inner'] = [int(x0), int(x1)]
json.dump(meta, open(godot + '/assets/ui/frames.json', 'w'), indent=1)
print(meta)
