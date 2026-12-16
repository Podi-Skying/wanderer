import sys, numpy as np
from PIL import Image
from scipy import ndimage as ndi
src, out = sys.argv[1], sys.argv[2]
im = np.array(Image.open(src).convert('RGB')).astype(np.float32)
H, W, _ = im.shape
g = im.mean(2)
# rough bg: border-connected pixels near the global paper color
paper = np.median(np.concatenate([im[:8].reshape(-1,3), im[-8:].reshape(-1,3), im[:, :8].reshape(-1,3), im[:, -8:].reshape(-1,3)]), 0)
d0 = np.sqrt(((im - paper) ** 2).sum(2))
cand = d0 < 22
lab, n = ndi.label(cand)
border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
bg0 = np.isin(lab, list(border))
# local background estimate on a coarse grid
S = 32
gh, gw = (H + S - 1) // S, (W + S - 1) // S
est = np.zeros((gh, gw, 3), np.float32); cnt = np.zeros((gh, gw), np.float32)
ys, xs = np.nonzero(bg0)
np.add.at(est, (ys // S, xs // S), im[ys, xs]); np.add.at(cnt, (ys // S, xs // S), 1)
ok = cnt > 20
est[ok] /= cnt[ok][:, None]
# fill empty cells from nearest valid cell
idx = ndi.distance_transform_edt(~ok, return_distances=False, return_indices=True)
est = est[idx[0], idx[1]]
est = np.stack([ndi.gaussian_filter(est[..., c], 1.5) for c in range(3)], -1)
bgimg = np.array(Image.fromarray(est.clip(0, 255).astype(np.uint8)).resize((W, H), Image.BILINEAR)).astype(np.float32)
d = np.sqrt(((im - bgimg) ** 2).sum(2))
np.save(out + '_d.npy', d)
T = float(sys.argv[3]) if len(sys.argv) > 3 else 14
cand = d < T
lab, n = ndi.label(cand)
border = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
bg = np.isin(lab, list(border))
fg = ndi.binary_fill_holes(~bg)
fg = ndi.binary_opening(fg, iterations=2)
lab, n = ndi.label(fg)
sizes = ndi.sum(fg, lab, range(1, n + 1))
keep = [i + 1 for i, s in enumerate(sizes) if s > 1500]
print('components', len(keep))
np.save(out + '_lab.npy', lab)
for k in keep:
    sl = ndi.find_objects((lab == k).astype(int))[0]
    print(k, int(sizes[k - 1]), 'y', sl[0].start, sl[0].stop, 'x', sl[1].start, sl[1].stop)
Image.fromarray((fg * 255).astype(np.uint8)).save(out + '_mask.png')
