import sys, json, numpy as np
from PIL import Image
from scipy import ndimage as ndi
sheet = sys.argv[1]; pref = sys.argv[2]; outdir = sys.argv[3]
im = np.array(Image.open(sheet).convert('RGB'))
lab = np.load(pref + '_lab.npy')
NAMES = {1:'head',2:'hood',3:'upperarmA',4:'hoodBack',5:'earR',6:'earL',7:'forearmA',8:'pawA',9:'upperarmB',10:'scarf',
 11:'forearmB',12:'pawB',13:'torso',14:'cloak',15:'cloakBack',16:'thighB',17:'thighA',18:'shinA',19:'shinB',20:'bootA',21:'bootB',
 22:'lantern',23:'tail1',24:'strap',25:'belt',26:'tail2'}
# relabel kept comps in the same order the cut script printed
sizes = ndi.sum(lab > 0, lab, range(1, lab.max() + 1))
keep = [i + 1 for i, s in enumerate(sizes) if s > 1500]
boxes = {}
for order, k in enumerate(keep, 1):
    m = lab == k
    sl = ndi.find_objects(m.astype(int))[0]
    y0, y1, x0, x1 = sl[0].start - 3, sl[0].stop + 3, sl[1].start - 3, sl[1].stop + 3
    mm = ndi.binary_erosion(m, iterations=1)[y0:y1, x0:x1]
    a = ndi.gaussian_filter(mm.astype(np.float32), 0.7)
    rgba = np.dstack([im[y0:y1, x0:x1], (a * 255).clip(0, 255).astype(np.uint8)])
    name = NAMES[order]
    Image.fromarray(rgba).save(f'{outdir}/{name}.png')
    boxes[name] = [x0, y0, x1 - x0, y1 - y0]
json.dump(boxes, open(f'{outdir}/boxes.json', 'w'), indent=1)
print(json.dumps(boxes))
