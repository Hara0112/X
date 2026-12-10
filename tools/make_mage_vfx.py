"""Tách VFX của Seraphyne từ ảnh sheet hiệu ứng (1536x1024) thành từng PNG riêng trong assets/characters/mage/vfx/.
Mỗi phần tử = một cụm pixel liên thông (ngưỡng alpha + giãn nở), lấy alpha gốc trong vùng cụm (có làm mềm mép) rồi cắt sát."""
import sys, os
import numpy as np, scipy.ndimage as ndi
from PIL import Image

SRC = sys.argv[1] if len(sys.argv) > 1 else "/mnt/user-data/uploads/1000057159.png"
OUT = sys.argv[2] if len(sys.argv) > 2 else "/home/claude/work/mageout/vfx"
os.makedirs(OUT, exist_ok=True)
im = Image.open(SRC).convert("RGBA")
A = np.array(im)
alpha = A[:, :, 3]

_cache = {}
def labels(th, dil):
    k = (th, dil)
    if k not in _cache:
        d = ndi.binary_dilation(alpha > th, iterations=dil)
        _cache[k] = ndi.label(d)[0]
    return _cache[k]

def pick(th, dil, cx, cy):
    """Cụm chứa điểm (cx, cy) (nếu rơi vào nền, lấy cụm gần nhất trong 40 px)."""
    lab = labels(th, dil)
    v = lab[cy, cx]
    if v == 0:
        ys, xs = np.where(lab[max(0, cy - 40):cy + 40, max(0, cx - 40):cx + 40] > 0)
        assert len(ys), (cx, cy)
        j = np.argmin((ys - 40) ** 2 + (xs - 40) ** 2)
        v = lab[max(0, cy - 40) + ys[j], max(0, cx - 40) + xs[j]]
    return lab == v

def save(name, region, grow=10, pad=2):
    reg = ndi.binary_dilation(region, iterations=grow)
    w = ndi.gaussian_filter(reg.astype(np.float32), 3.0)
    out = A.copy()
    out[:, :, 3] = (alpha.astype(np.float32) * np.clip(w * 1.6, 0, 1)).astype(np.uint8)
    ys, xs = np.where(out[:, :, 3] > 6)
    x0, x1, y0, y1 = max(0, xs.min() - pad), xs.max() + 1 + pad, max(0, ys.min() - pad), ys.max() + 1 + pad
    Image.fromarray(out[y0:y1, x0:x1], "RGBA").save(f"{OUT}/{name}.png", optimize=True)
    print(f"{name:14s} {x1 - x0}x{y1 - y0}")

# (tên, ngưỡng, giãn, điểm thuộc phần tử)
BIG = [
    ("circle_runic", 90, 14, 200, 180), ("circle_orbit", 90, 14, 590, 190), ("circle_ring", 90, 14, 940, 190),
    ("starburst", 90, 14, 1330, 190), ("beam", 90, 14, 300, 455), ("portal", 90, 14, 1400, 460),
    ("pillars", 90, 14, 150, 900), ("ground_burst", 90, 14, 440, 900), ("swirl_s", 90, 14, 820, 880),
    ("dust", 90, 14, 1100, 870), ("crescent", 90, 14, 1360, 860),
]
FINE = [
    ("bolt", 90, 5, 800, 470), ("slash", 90, 5, 1130, 470), ("swirl_wind", 90, 5, 800, 660),
    ("swirl_small", 90, 5, 990, 650), ("cloud", 90, 5, 1170, 700), ("orbit", 90, 5, 1420, 650),
]
for n, th, dil, x, y in BIG + FINE:
    save(n, pick(th, dil, x, y), grow=10 if dil > 5 else 6)

# tinh thể (shard_*) và sao lấp lánh (spark_*): cụm rất nhỏ, nhận bằng ngưỡng 80, giãn 2
SHARDS = [(170, 660), (220, 660), (282, 707), (388, 680), (366, 612), (298, 612), (145, 706), (86, 600)]
SPARKS = [(615, 660), (540, 683), (488, 647), (428, 620)]
for i, (x, y) in enumerate(SHARDS):
    save(f"shard_{i}", pick(80, 2, x, y), grow=3, pad=1)
for i, (x, y) in enumerate(SPARKS):
    save(f"spark_{i}", pick(80, 2, x, y), grow=3, pad=1)

# tâm ngắm: vòng tinh thể (circle_ring) cắt vuông quanh tâm vòng
r = np.array(Image.open(f"{OUT}/circle_ring.png"))
h, w = r.shape[:2]; s = max(h, w)
sq = np.zeros((s, s, 4), np.uint8); sq[(s - h) // 2:(s - h) // 2 + h, (s - w) // 2:(s - w) // 2 + w] = r
Image.fromarray(sq, "RGBA").save(f"{OUT}/reticle.png", optimize=True)
print("reticle", s)

# bảng xem trước
names = sorted(f[:-4] for f in os.listdir(OUT))
cols = 6; cell = 240
sheet = Image.new("RGBA", (cols * cell, ((len(names) + cols - 1) // cols) * cell), (40, 44, 58, 255))
from PIL import ImageDraw
dr = ImageDraw.Draw(sheet)
for i, n in enumerate(names):
    t = Image.open(f"{OUT}/{n}.png"); t.thumbnail((cell - 20, cell - 30))
    ox, oy = (i % cols) * cell, (i // cols) * cell
    sheet.alpha_composite(t, (ox + (cell - t.width) // 2, oy + 6 + (cell - 30 - t.height) // 2))
    dr.text((ox + 6, oy + cell - 16), n, fill=(255, 255, 0, 255))
sheet.convert("RGB").save(OUT + "/../vfx_contact.png")
