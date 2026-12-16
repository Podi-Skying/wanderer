import sys, json, math
from PIL import Image, ImageDraw
rig = json.load(open(sys.argv[1])); partdir = sys.argv[2]; out = sys.argv[3]
clip = sys.argv[4] if len(sys.argv) > 4 else None
times = [float(t) for t in sys.argv[5].split(',')] if len(sys.argv) > 5 else [0]
S = float(sys.argv[6]) if len(sys.argv) > 6 else 0.5
parts = {}
def part(n):
    if n not in parts: parts[n] = Image.open(f'{partdir}/{n}.png').convert('RGBA')
    return parts[n]
bones = {b['name']: b for b in rig['bones']}
def ease(t): return 0.5 - 0.5 * math.cos(math.pi * t)
def sample(clipname, t):
    if not clipname: return {}, 0, 0
    c = rig['clips'][clipname]; keys = c['keys']
    t = t % 1 if c.get('loop', True) else min(t, 1)
    for a, b in zip(keys, keys[1:]):
        if a['t'] <= t <= b['t']:
            u = ease((t - a['t']) / max(1e-6, b['t'] - a['t'])); break
    else:
        a = b = keys[-1]; u = 0
    names = set(a.get('r', {})) | set(b.get('r', {}))
    rot = {n: a.get('r', {}).get(n, 0) * (1 - u) + b.get('r', {}).get(n, 0) * u for n in names}
    y = a.get('y', 0) * (1 - u) + b.get('y', 0) * u
    x = a.get('x', 0) * (1 - u) + b.get('x', 0) * u
    return rot, x, y
def solve(rot, hx, hy):
    W = {}
    for b in rig['bones']:
        s = b.get('scale', 1) * (W[b['parent']]['s'] if b['parent'] else 1)
        if b['parent'] is None:
            P = (hx, -rig['hipHeight'] + hy); r = rot.get(b['name'], 0)
        else:
            p = W[b['parent']]; pb = bones[b['parent']]
            qx, qy = b['at'][0] - pb['pivot'][0], b['at'][1] - pb['pivot'][1]
            c, sn = math.cos(math.radians(p['r'])), math.sin(math.radians(p['r']))
            P = (p['P'][0] + (qx * c - qy * sn) * p['s'], p['P'][1] + (qx * sn + qy * c) * p['s'])
            r = rot.get(b['name'], 0) + (0 if b.get('hang') else p['r'])
        W[b['name']] = {'P': P, 'r': r, 's': s}
    return W
def render(rot, hx, hy, size=(560, 760), origin=(280, 720)):
    can = Image.new('RGBA', size, (40, 44, 58, 255))
    W = solve(rot, hx, hy)
    for n in rig['drawOrder']:
        b = bones[n]; w = W[n]; im = part(b['part'])
        if b.get('back'):
            px = im.split(); im = Image.merge('RGBA', [p.point(lambda v: int(v * 0.68)) for p in px[:3]] + [px[3]])
        s = w['s'] * S; r = math.radians(w['r'])
        c, sn = math.cos(r), math.sin(r)
        # world(screen) = O + P*S + R*(q - pivot)*s ; inverse for transform
        ox = origin[0] + w['P'][0] * S; oy = origin[1] + w['P'][1] * S
        # q = pivot + R^-1 * (X - O')/s
        a = c / s; bb = sn / s; d = -sn / s; e = c / s
        px0, py0 = b['pivot']
        cx = px0 - (a * ox + bb * oy); cy = py0 - (d * ox + e * oy)
        layer = im.transform(size, Image.AFFINE, (a, bb, cx, d, e, cy), resample=Image.BILINEAR)
        can.alpha_composite(layer)
    dr = ImageDraw.Draw(can); dr.line([(0, origin[1]), (size[0], origin[1])], fill=(200, 160, 90, 255))
    return can
frames = [render(*sample(clip, t)) for t in times]
w, h = frames[0].size
sheet = Image.new('RGBA', (w * len(frames), h))
for i, f in enumerate(frames): sheet.paste(f, (i * w, 0))
sheet.convert('RGB').save(out)
