"""Dựng attack.png cho Seraphyne (mage) từ 4 ảnh tấn công (e, w, s, n), mỗi ảnh 4 khung.
- Tách khung bằng đường cắt (seam) đi qua vùng ít pixel nhất giữa hai nhân vật, nên tia/vòng phép
  của khung này không bị chặt cụt hay dính sang khung kế bên.
- Neo chân (tâm 2 giày, đáy giày) vào điểm cố định của ô; tỉ lệ chuẩn hoá để nhân vật cao bằng idle (139 px/ô 192).
- Ô riêng W x H (chứa cả tia phép), feet_y của ô = 74 + H/2 (quy ước docs/SPRITE_SHEET_SPEC.md).
"""
import sys, json
import numpy as np, scipy.ndimage as ndi
from PIL import Image

UP = sys.argv[1] if len(sys.argv) > 1 else "/mnt/user-data/uploads"
OUT = sys.argv[2] if len(sys.argv) > 2 else "/home/claude/work/mageout"
SRC = {"e": "1000057155.png", "w": "1000057156.png", "s": "1000057157.png", "n": "1000057158.png"}
ROWS = {"e": "e", "se": "e", "s": "s", "sw": "w", "w": "w", "nw": "w", "n": "n", "ne": "e"}
ORDER = ["e", "se", "s", "sw", "w", "nw", "n", "ne"]
IDLE_H = 139.0          # chiều cao nhân vật (mũ -> giày) trong idle.png, ô 192
W, H = 352, 256         # ô attack
FEET_X = W // 2
FEET_Y = 74 + H // 2    # = 202
FRAMES = 4


def body_intervals(im):
    a = im[:, :, 3].astype(int)
    lum = im[:, :, 0] * 0.3 + im[:, :, 1] * 0.59 + im[:, :, 2] * 0.11
    dark = (a > 200) & (lum < 85)
    lab, n = ndi.label(dark)
    iv = []
    for i, sl in enumerate(ndi.find_objects(lab), 1):
        if (lab[sl] == i).sum() >= 1500:
            iv.append([sl[1].start, sl[1].stop])
    iv.sort()
    merged = []
    for l, r in iv:
        if merged and l <= merged[-1][1]:
            merged[-1][1] = max(merged[-1][1], r)
        else:
            merged.append([l, r])
    assert len(merged) == FRAMES, merged
    return merged, dark


def seam(alpha, lo, hi):
    """Đường cắt dọc (mỗi hàng 1 cột) trong [lo,hi] đi qua tổng alpha nhỏ nhất, bước ngang tối đa 1 px/hàng."""
    lo, hi = min(lo, hi), max(lo, hi)
    cost = ndi.gaussian_filter(alpha[:, lo:hi + 1].astype(np.float32), 1.0)
    h, w = cost.shape
    dp = cost.copy()
    back = np.zeros((h, w), np.int8)
    for y in range(1, h):
        prev = dp[y - 1]
        l = np.concatenate([[1e9], prev[:-1]])
        r = np.concatenate([prev[1:], [1e9]])
        stack = np.stack([l, prev, r])
        k = stack.argmin(0)
        dp[y] += stack[k, np.arange(w)]
        back[y] = k - 1
    x = int(dp[-1].argmin())
    xs = np.zeros(h, int)
    for y in range(h - 1, -1, -1):
        xs[y] = x + lo
        x += int(back[y, x])
        x = max(0, min(w - 1, x))
    return xs


def premul(a):
    a = a.astype(np.float32).copy()
    a[:, :, :3] *= a[:, :, 3:4] / 255.0
    return a


def unpremul(a):
    a = a.copy()
    al = a[:, :, 3:4]
    a[:, :, :3] = np.where(al > 0, a[:, :, :3] / np.maximum(al, 1e-6) * 255.0, 0)
    return np.clip(a, 0, 255).astype(np.uint8)


def split(key):
    im = np.array(Image.open(f"{UP}/{SRC[key]}").convert("RGBA"))
    Hh, Ww = im.shape[:2]
    iv, dark = body_intervals(im)
    xs_cols = np.arange(Ww)[None, :]
    seams = [np.full(Hh, -1)]
    for k in range(FRAMES - 1):
        seams.append(seam(im[:, :, 3], iv[k][1], iv[k + 1][0]))
    seams.append(np.full(Hh, Ww))
    frames = []
    for k in range(FRAMES):
        mask = (xs_cols > seams[k][:, None]) & (xs_cols <= seams[k + 1][:, None])
        f = im.copy()
        f[:, :, 3] = np.where(mask, f[:, :, 3], 0)
        d = dark & mask
        ys, xs = np.where(d)
        bottom = ys.max()
        sole = ys > bottom - 20
        cx = (xs[sole].min() + xs[sole].max()) / 2.0
        frames.append({"img": f, "cx": cx, "fy": int(bottom), "top": int(ys.min())})
    return frames


def render(fr, s):
    """Cắt vùng quanh chân, thu nhỏ hệ số s bằng LANCZOS trên alpha nhân sẵn -> ô W x H."""
    pm = premul(fr["img"])
    box = (fr["cx"] - FEET_X / s, fr["fy"] + 1 - FEET_Y / s, fr["cx"] + (W - FEET_X) / s, fr["fy"] + 1 + (H - FEET_Y) / s)
    pad = int(max(W, H) / s)
    pm = np.pad(pm, ((pad, pad), (pad, pad), (0, 0)))
    box = tuple(v + pad for v in box)
    chans = [np.array(Image.fromarray(pm[:, :, c], mode="F").resize((W, H), Image.LANCZOS, box=box)) for c in range(4)]
    return Image.fromarray(unpremul(np.stack(chans, 2)), "RGBA")


def main():
    cells = {}
    info = {}
    for key in SRC:
        frs = split(key)
        s = IDLE_H / (frs[0]["fy"] - frs[0]["top"])   # chuẩn hoá theo khung 1 (tư thế đứng, không VFX)
        info[key] = {"scale": s, "frames": [(round(f["cx"]), f["fy"], f["top"]) for f in frs]}
        cells[key] = [render(f, s) for f in frs]
        print(key, "scale", round(s, 4), info[key]["frames"])
    sheet = Image.new("RGBA", (W * FRAMES, H * 8), (0, 0, 0, 0))
    for r, d in enumerate(ORDER):
        for f in range(FRAMES):
            sheet.paste(cells[ROWS[d]][f], (f * W, r * H))
    sheet.save(f"{OUT}/attack.png", optimize=True)
    a = np.array(sheet)[:, :, 3]
    for r, d in enumerate(ORDER[:1] + ORDER[2:3] + ORDER[4:5] + ORDER[6:7]):
        rr = ORDER.index(d)
        for f in range(FRAMES):
            t = a[rr * H:(rr + 1) * H, f * W:(f + 1) * W] > 8
            ys, xs = np.where(t)
            print(d, f, "bbox x", xs.min(), xs.max(), "y", ys.min(), ys.max())
    json.dump(info, open(f"{OUT}/attack_info.json", "w"), indent=1)
    for tag, col in (("dark", (58, 62, 74, 255)), ("light", (205, 190, 150, 255))):
        bg = Image.new("RGBA", sheet.size, col)
        bg.alpha_composite(sheet)
        bg.convert("RGB").save(f"{OUT}/attack_preview_{tag}.png")


main()
