#!/usr/bin/env python3
"""把 Animate Atlas 角色重打成多张 <=MAX 的贴图页。

只改 spritemap*.json / spritemap*.png；Animation.json 通过精灵名引用，无需改动。
用法:
    python3 tools/web/repack_atlas.py assets/images/characters/kyoko-base -o /tmp/out --max 2048
    python3 tools/web/repack_atlas.py <dir> -o <out> --max 2048 --scale 0.5 --validate
"""
import argparse, json, os, sys
from PIL import Image

PAD = 2


def load_json(path):
    raw = open(path, 'rb').read()
    if raw[:3] == b'\xef\xbb\xbf':
        raw = raw[3:]
    return json.loads(raw.decode('utf-8'))


def find_pages(d):
    pages = []
    for f in sorted(os.listdir(d)):
        if f.startswith('spritemap') and f.endswith('.json'):
            idx = f[len('spritemap'):-len('.json')]
            png = None
            for cand in (f'spritemap{idx}.png', f'spritemap{idx}.jpg'):
                if os.path.exists(os.path.join(d, cand)):
                    png = cand
                    break
            if png:
                pages.append((f, png, idx))
    return pages


def maxrects_pack(items, max_size, pad=PAD, scale=1.0):
    """MaxRects(BSSF)：按面积降序放进自由矩形，切分后剪枝。"""
    sized = [(n, max(1, int(round(w * scale))), max(1, int(round(h * scale)))) for n, w, h in items]
    for n, w, h in sized:
        if w + 2 * pad > max_size or h + 2 * pad > max_size:
            raise SystemExit(f'精灵 {n} 尺寸 {w}x{h} 超过页上限 {max_size}')
    order = sorted(sized, key=lambda t: (-t[1] * t[2], -max(t[1], t[2])))
    pages = []
    while order:
        free = [(0, 0, max_size, max_size)]
        page, rest = [], []
        for n, w, h in order:
            bw, bh = w + 2 * pad, h + 2 * pad
            best, best_score = None, None
            for fr in free:
                fx, fy, fw, fh = fr
                if bw <= fw and bh <= fh:
                    score = (fw - bw) * (fh - bh)
                    if best_score is None or score < best_score:
                        best, best_score = fr, score
            if best is None:
                rest.append((n, w, h))
                continue
            fx, fy, fw, fh = best
            page.append((n, fx + pad, fy + pad, w, h))
            new = []
            for fr in free:
                x, y, ww, hh = fr
                if x >= fx + bw or x + ww <= fx or y >= fy + bh or y + hh <= fy:
                    new.append(fr)
                    continue
                if fx > x:
                    new.append((x, y, fx - x, hh))
                if fx + bw < x + ww:
                    new.append((fx + bw, y, x + ww - fx - bw, hh))
                if fy > y:
                    new.append((x, y, ww, fy - y))
                if fy + bh < y + hh:
                    new.append((x, fy + bh, ww, y + hh - fy - bh))
            # 去掉被包含的碎片
            pruned = []
            for i, r1 in enumerate(new):
                contained = False
                for j, r2 in enumerate(new):
                    if i != j and r2[0] <= r1[0] and r2[1] <= r1[1] \
                            and r2[0] + r2[2] >= r1[0] + r1[2] and r2[1] + r2[3] >= r1[1] + r1[3]:
                        if not (r1 == r2 and j > i):
                            contained = True
                            break
                if not contained:
                    pruned.append(r1)
            free = [r for r in pruned if r[2] > 0 and r[3] > 0]
        pages.append(page)
        order = rest
    return pages


def shelf_pack(items, max_size, pad=PAD, scale=1.0):
    """items: [(name, w, h)] -> pages: list of list of (name, x, y, w, h)"""
    ordered = sorted(items, key=lambda t: (-t[2], -t[1]))
    pages, cur = [], []
    x = y = shelf_h = 0
    for name, w, h in ordered:
        w2 = max(1, int(round(w * scale)))
        h2 = max(1, int(round(h * scale)))
        if w2 + 2 * pad > max_size or h2 + 2 * pad > max_size:
            raise SystemExit(f'精灵 {name} 尺寸 {w2}x{h2} 超过页上限 {max_size}')
        if x + w2 + 2 * pad > max_size:
            x, y, shelf_h = 0, y + shelf_h, 0
        if y + h2 + 2 * pad > max_size:
            pages.append(cur)
            cur, x, y, shelf_h = [], 0, 0, 0
        cur.append((name, x + pad, y + pad, w2, h2))
        x += w2 + 2 * pad
        shelf_h = max(shelf_h, h2 + 2 * pad)
    if cur:
        pages.append(cur)
    return pages


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('src')
    ap.add_argument('-o', '--out', required=True)
    ap.add_argument('--max', type=int, default=2048)
    ap.add_argument('--scale', type=float, default=1.0)
    ap.add_argument('--packer', choices=['maxrects', 'shelf'], default='maxrects')
    ap.add_argument('--validate', action='store_true')
    a = ap.parse_args()

    pages = find_pages(a.src)
    if not pages:
        raise SystemExit('没找到 spritemap*.json')

    sprites, images, src_size = [], {}, None
    for jf, png, idx in pages:
        data = load_json(os.path.join(a.src, jf))
        img = Image.open(os.path.join(a.src, png)).convert('RGBA')
        images[idx] = img
        src_size = img.size
        for e in data['ATLAS']['SPRITES']:
            s = e['SPRITE']
            rec = dict(s)
            rec['_page'] = idx
            sprites.append(rec)

    area = sum(s['w'] * s['h'] for s in sprites)
    sheet_area = sum(im.size[0] * im.size[1] for im in images.values())
    print(f'页数 {len(pages)} 精灵 {len(sprites)}  源贴图 {src_size[0]}x{src_size[1]} '
          f'占用 {sheet_area/1048576:.1f}M px，精灵实际 {area/1048576:.1f}M px '
          f'（{area/sheet_area*100:.0f}%）')

    packer = maxrects_pack if a.packer == 'maxrects' else shelf_pack
    packed = packer([(s['name'], s['w'], s['h']) for s in sprites], a.max, PAD, a.scale)
    os.makedirs(a.out, exist_ok=True)
    by_name = {s['name']: s for s in sprites}

    placed = {}
    for i, page in enumerate(packed, 1):
        canvas = Image.new('RGBA', (a.max, a.max), (0, 0, 0, 0))
        entries = []
        for name, x, y, w, h in page:
            s = by_name[name]
            src = images[s['_page']]
            crop = src.crop((s['x'], s['y'], s['x'] + s['w'], s['y'] + s['h']))
            if (w, h) != crop.size:
                crop = crop.resize((w, h), Image.LANCZOS)
            canvas.paste(crop, (x, y))
            rec = {k: s[k] for k in s if not k.startswith('_')}
            rec['x'], rec['y'], rec['w'], rec['h'] = x, y, w, h
            entries.append({'SPRITE': rec})
            placed[name] = (i, x, y, w, h)
        png = f'spritemap{i}.png'
        canvas.save(os.path.join(a.out, png))
        doc = {
            'ATLAS': {'SPRITES': entries},
            'meta': {'app': 'Adobe Animate', 'version': '24.0.11.4', 'image': png,
                     'format': 'RGBA8888', 'size': {'w': a.max, 'h': a.max}, 'resolution': '1'},
        }
        with open(os.path.join(a.out, f'spritemap{i}.json'), 'w', encoding='utf-8') as f:
            json.dump(doc, f, ensure_ascii=False)
        print(f'  页 {i}: {len(entries)} 个精灵 -> {png}')

    # 复制 Animation.json（内容不需要改，但统一去掉 BOM 便于解析）
    anim = os.path.join(a.src, 'Animation.json')
    if os.path.exists(anim):
        with open(os.path.join(a.out, 'Animation.json'), 'w', encoding='utf-8') as f:
            json.dump(load_json(anim), f, ensure_ascii=False)

    decoded = len(packed) * a.max * a.max * 4 / 1048576
    print(f'重打后 {len(packed)} 页 @{a.max}²，显存上限 {decoded:.0f}MB；'
          f'原始单页 {src_size[0]*src_size[1]*4/1048576:.0f}MB')

    if a.validate:
        bad = 0
        for i, page in enumerate(packed, 1):
            out = Image.open(os.path.join(a.out, f'spritemap{i}.png')).convert('RGBA')
            for name, x, y, w, h in page:
                s = by_name[name]
                ref = images[s['_page']].crop((s['x'], s['y'], s['x'] + s['w'], s['y'] + s['h']))
                if (w, h) != ref.size:
                    ref = ref.resize((w, h), Image.LANCZOS)
                if out.crop((x, y, x + w, y + h)).tobytes() != ref.tobytes():
                    bad += 1
        print('校验：', '全部像素一致' if bad == 0 else f'{bad} 个精灵不一致')
        return 0 if bad == 0 else 1


if __name__ == '__main__':
    sys.exit(main())