import sys, os
from PIL import Image
src, outdir = sys.argv[1], sys.argv[2]
os.makedirs(outdir, exist_ok=True)
im = Image.open(src)
boxes = {
    'cat-front': (40, 0, 500, 715), 'cat-side': (540, 0, 980, 715), 'cat-back': (1020, 0, 1480, 715),
    'lantern-front': (60, 730, 215, 1010), 'lantern-side': (225, 730, 340, 1010),
    'satchel': (390, 760, 620, 990), 'boot': (630, 760, 830, 990), 'hood': (850, 740, 1110, 1000),
}
for name, box in boxes.items():
    piece = im.crop(box)
    a = piece.getchannel('A').point(lambda v: 255 if v > 128 else 0)
    bbox = a.getbbox()
    piece = piece.crop(bbox)
    pad = Image.new('RGBA', (piece.width + 8, piece.height + 8), (0, 0, 0, 0))
    pad.alpha_composite(piece, (4, 4))
    pad.save(os.path.join(outdir, f'{name}.png'), optimize=True)
    print(name, pad.size, os.path.getsize(os.path.join(outdir, f'{name}.png')))
