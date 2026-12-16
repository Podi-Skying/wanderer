import sys, json
from PIL import Image
rigp, partdir, outpng, outjson = sys.argv[1:5]
SCALE = 0.5
rig = json.load(open(rigp))
names = sorted({b['part'] for b in rig['bones']})
ims = {}
sizes = {}
for n in names:
    im = Image.open(f'{partdir}/{n}.png').convert('RGBA')
    sizes[n] = [im.width, im.height]
    ims[n] = im.resize((round(im.width * SCALE), round(im.height * SCALE)), Image.LANCZOS)
order = sorted(names, key=lambda n: -ims[n].height)
W = 512; x = y = row = 0; pos = {}
for n in order:
    im = ims[n]
    if x + im.width + 2 > W: x = 0; y += row + 2; row = 0
    pos[n] = (x, y); x += im.width + 2; row = max(row, im.height)
H = y + row
H2 = 1
while H2 < H: H2 *= 2
sheet = Image.new('RGBA', (W, H2), (0, 0, 0, 0))
frames = {}
for n in names:
    px, py = pos[n]; im = ims[n]; sheet.paste(im, (px, py))
    frames[n] = {'frame': {'x': px, 'y': py, 'w': im.width, 'h': im.height}, 'rotated': False, 'trimmed': False,
                 'spriteSourceSize': {'x': 0, 'y': 0, 'w': im.width, 'h': im.height}, 'sourceSize': {'w': im.width, 'h': im.height}}
sheet.save(outpng, optimize=True)
json.dump({'frames': frames, 'meta': {'image': outpng.split('/')[-1], 'size': {'w': W, 'h': H2}, 'scale': str(SCALE)}}, open(outjson, 'w'), indent=1)
rig['parts'] = {n: sizes[n] for n in names}
rig['atlasScale'] = SCALE
json.dump(rig, open(rigp, 'w'), ensure_ascii=False, indent=1)
print(W, H2)
