# Quy ước sprite sheet nhân vật (bạn cung cấp, game tự nạp)

Game nạp sprite sheet **lúc chạy** (`scripts/characters/sprite_sheet_loader.gd`), không cần dựng SpriteFrames
trong editor. Chỉ cần đặt đúng thư mục, tên file và một file `sheets.json`.

## Thư mục

```
res://assets/characters/<thư_mục>/sheets/
    sheets.json
    idle.png  walk.png  run.png  attack.png  cast.png  hit.png  death.png  ...
```

`<thư_mục>`: `archer` (Kaelen), `mage` (Seraphyne). `assassin` (Luneth, nạp qua `luneth_animation.gd`).

## Mỗi file PNG = 1 hành động

- **8 hàng = 8 hướng**, từ trên xuống: `e, se, s, sw, w, nw, n, ne`.
- **Các cột = khung hình** theo thứ tự thời gian.
- Mọi ô cùng kích thước `frame_size` (đề xuất **96×96**). Nhân vật cao khoảng **80 px** (cùng cỡ ảnh tạm hiện tại).
- **Chân đứng tại cùng một điểm** trong mọi ô (đề xuất giữa ô theo chiều ngang, `feet_y` = 84 từ mép trên).
- Nền trong suốt, pixel-art không làm mờ (không anti-alias).

## sheets.json

```json
{
  "frame_size": [96, 96],
  "feet_y": 84,
  "scale": 1.0,
  "actions": {
    "idle":   {"file": "idle.png",   "frames": 6,  "fps": 6,  "loop": true},
    "walk":   {"file": "walk.png",   "frames": 8,  "fps": 10, "loop": true},
    "run":    {"file": "run.png",    "frames": 8,  "fps": 14, "loop": true},
    "attack": {"file": "attack.png", "frames": 6,  "fps": 20, "loop": false},
    "cast":   {"file": "cast.png",   "frames": 8,  "fps": 16, "loop": false},
    "hit":    {"file": "hit.png",    "frames": 3,  "fps": 12, "loop": false},
    "death":  {"file": "death.png",  "frames": 8,  "fps": 10, "loop": false}
  }
}
```

Game tạo animation tên `<hành_động>_<hướng>` (ví dụ `walk_se`).

`scale` (tuỳ chọn, mặc định 1.0): hệ số vẽ thu nhỏ. Ví dụ sheet độ phân giải cao ô 192×192, `scale` 0.5 → hiển thị như
ô 96×96 nhưng nét gấp đôi (Kaelen dùng cách này; không pixel-art nên dùng lọc mượt thay vì nearest).

## Hành động bắt buộc và tuỳ chọn

| Tên | Khi nào dùng | Bắt buộc |
|---|---|---|
| `idle`, `walk`, `run` | đứng, đi, chạy | có |
| `attack` | đánh thường (Quick Shot / Astral Bolt) | có |
| `cast` | mọi skill (khi có), nếu skill chưa có animation riêng | sau |
| `hit`, `death` | bị đánh, bị hạ | có |
| `<id_skill>` | animation riêng của từng skill (khi có skill mới) | tuỳ chọn |
| `victory` | thắng | sau |

Hiện chưa có skill chủ động nào (đã gỡ ngày 08/12/2026). Khi skill mới được thiết kế, mỗi skill sẽ có id riêng
để đặt tên animation; nếu thiếu animation riêng, game dùng `cast_<hướng>`.

## Khi có sheet

Chỉ cần thả file vào thư mục trên. Game tự dùng sheet và **tắt ảnh stand-in**. Nếu `sheets.json` có lỗi,
game báo trong Output và quay về stand-in.

Thời điểm gây sát thương/bắn đạn do `data/heroes/*.json` quyết định (theo khung hình game, 60/giây), không
phụ thuộc số khung của animation. Thiết kế animation để cú ra đòn rơi vào khoảng:
Quick Shot ~khung 6/18, Astral Bolt ~khung 10/24 (đã tính theo 60 FPS, chỉnh `fps` cho khớp).

Ảnh tạm hiện tại cao ~80 px (có viền tối 1px). Sheet thật nên cùng tỉ lệ nhân vật ~80 px cao trong ô 96x96.

## Kaelen (archer) – hiện trạng sheet

Sheet nằm ở `assets/characters/archer/sheets/` (ô 192×192, `scale` 0.5).
- **Vẽ thật (4 khung/hướng):** `walk`, `run` từ ảnh chạy 4 hướng (phải, trái, trước, sau). Hướng chéo (se, ne) dùng
  khung nhìn phải; (sw, nw) dùng khung nhìn trái.
- **`idle` (cập nhật 08/12/2026):** trước (s) và sau (n) dùng tranh đứng yên thật (4 khung, nhịp thở lên/xuống nhẹ
  ±1-2px). Phải/trái (e/w) **vẫn tạm**: lấy 1 khung từ `run` (dáng co chân gần đứng nhất) rồi thêm nhịp thở — vì
  chưa có tranh đứng yên nhìn nghiêng thật. Khi có tranh đứng yên phải/trái, thay đúng 2 vùng đó (hàng e/se/w/sw/nw/ne
  dùng chung khung e hoặc w, xem bảng DIRS).
- **Dựng từ ảnh đứng (stand-in):** `attack` (giật lùi khi bắn), `hit`, `death` vẫn đang là tạo bằng nghiêng/dịch/nháy
  trắng từ một tư thế → chỉ là tạm. Khi có tranh vẽ thật, thay đúng file PNG cùng tên.
- Chưa có: `cast`, animation riêng cho từng skill.

### Kaelen – cập nhật `attack` + VFX bắn
- `attack.png` là tranh vẽ thật 4 khung/hướng (sẵn sàng → ngắm → **bắn** → giật/khói), ô riêng **320×224** (`frame_size` theo
  hành động trong sheets.json; chân neo cố định, tia lửa nòng súng và khói đã nằm trong khung). Khung bắn rơi đúng lúc phát
  đạn (khung game 12, fps 10; cả đòn dài 42 khung ≈ 0,7 giây vì là súng bắn tỉa). Hướng chéo dùng khung ngang; sheet trái trong ảnh gốc xếp ngược nên đã đảo thứ tự.
- VFX rời ở `assets/characters/archer/vfx/` do `HeroSpriteFx` dùng: `bullet` (đạn), `impact_burst/smoke/dust` + `shard_*`
  (trúng mục tiêu/tường), `reticle` (tâm ngắm, bật bằng `"aim_reticle": true` trong data/heroes/archer.json).
  Sự kiện đạn đọc thêm `sprite`, `impact`, `muzzle`, `muzzle_y` từ JSON.

## Seraphyne (mage) – hiện trạng sheet

Sheet mới tạo lần đầu ở `assets/characters/mage/sheets/` (ô 192×192, `scale` 0.5, `feet_y` 170 — **giống hệt archer**
để cỡ nhân vật đồng bộ khi đứng cạnh nhau).
- **`run` (tạo 08/12/2026) — vẽ thật 4 khung/hướng:** trái (w) lấy từ ảnh chạy trái, phải (e) là **lật ngang** của
  trái (ảnh gốc không có góc phải, nhưng đây là dáng nhìn nghiêng thật nên lật ngang cho kết quả đúng, không như
  lật ảnh 3/4 góc trước). Trước (s), sau (n) dùng đúng ảnh chạy trước/sau. Hướng chéo theo đúng quy ước:
  se/ne dùng khung e, sw/nw dùng khung w.
- **Tạm thời (bắt buộc phải có để không vỡ fallback):** `idle`, `walk`, `attack`, `hit`, `death` mỗi cái chỉ 1 khung
  tĩnh (lấy 1 dáng trước/s từ chính ảnh `run` mới, dùng chung cho cả 8 hướng — **chưa đổi hướng được**). Đây là
  bước bắt buộc: `SpriteSheetLoader` một khi đã tạo được `SpriteFrames` (dù chỉ 1 hành động) sẽ **tắt vĩnh viễn**
  ảnh tĩnh stand-in cũ của `HeroBase` (xem `hero_animation.gd::setup()`), nên nếu chỉ thêm `run` mà bỏ qua các hành
  động còn lại, nhân vật sẽ "biến mất" (không có animation) mỗi khi đứng yên/đi bộ/ra đòn. Khi có tranh thật cho
  từng hành động, thay đúng file PNG cùng tên (và tăng `frames`/sửa `fps` nếu nhiều khung) — không cần sửa code.
- Chưa có: `cast`, animation riêng cho từng skill.

### Seraphyne – `attack` + VFX phép (cập nhật 09/12/2026)
- `attack.png` là tranh vẽ thật 4 khung/hướng (**vung gậy lên → tụ phép → bắn → thu gậy**), ô riêng **352×256**
  (`frame_size` theo hành động; `feet_y` của ô = 74 + 256/2 = 202; chân neo cố định ở giữa ô). Khung bắn có sẵn vòng phép
  + tia chớp ở đầu gậy. Dựng bằng `tools/make_mage_attack.py` từ 4 ảnh (e, w, s, n): tách khung bằng đường cắt đi qua
  vùng ít pixel nhất nên tia/vòng phép không bị chặt cụt; nhân vật chuẩn hoá cao bằng idle (139 px/ô 192).
  Hướng chéo theo quy ước: se/ne dùng khung e, sw/nw dùng khung w.
- `fps` = 12 → khung bắn (khung 3) bắt đầu đúng khung game 10, trùng lúc Astral Bolt phát đạn (`frame` 10 trong
  data/heroes/mage.json). Đòn dài 24 khung game, khung cuối giữ 4 khung game.
- VFX rời ở `assets/characters/mage/vfx/` (bộ `"mage"`, tách từ ảnh sheet VFX bằng `tools/make_mage_vfx.py`):
  `bolt` (đạn), `starburst` (chớp khi trúng), `circle_ring` (vòng nở khi trúng), `circle_runic` (vòng phép dưới chân),
  `shard_0..7` (tinh thể), `spark_0..3` (sao lấp lánh), `dust` (tường), `reticle` (tâm ngắm, từ `circle_ring`), và các
  hình chưa dùng cho skill sau này: `beam, portal, pillars, ground_burst, swirl_s, swirl_wind, swirl_small, slash,
  crescent, cloud, orbit, circle_orbit`.
- Khoá dữ liệu mới: `"fx_set": "mage"` (gốc JSON, chọn bộ VFX cho tâm ngắm / event fx), `"fx": "mage"`, `"sprite_w"`,
  `"sprite_tip"`, `"trail"`, `"muzzle_dirs"` (điểm đạn xuất phát theo 8 hướng, px logic so với tâm nhân vật, khớp đầu
  gậy trong tranh) trong event `projectile`; event mới `{"type":"fx","name":"cast_circle","frame":N}` = vòng phép dưới chân.

## Luneth (assassin) – `idle`
- `idle.png`: 4 khung/hướng, ô 192×192, `scale` 0.5, `feet_y` 170. Dựng bằng `tools/make_assassin_idle.py`.
- s, n, w từ tranh gốc; se từ tranh 3/4; e, sw là lật ngang; ne dùng e, nw dùng w (chưa có tranh 3/4 sau).
- Chưa có `hit/death`: game tạm giữ `idle` đúng hướng.

### Luneth – `run`
- `run.png` dựng bằng `tools/make_assassin_run.py` (4 khung/hướng, 12 fps). `walk` dùng chung ở 8 fps.
- e, w, s, n từ tranh gốc; se dùng khung s (hơi chéo phải), sw lật; ne dùng khung n (hơi chéo phải), nw lật.


### Luneth – đòn đánh thường + VFX
- `attack.png` (ô 256×224) dựng bằng `tools/make_assassin_attack.py`. `attack_1..4` dùng chung 4 khung, khác nhịp
  (`durations`, tính theo khung game 60 FPS; khung chém rơi vào `hit_frames`).
- Hướng: e/se = tranh phải; s = tranh trước; sw/w = tranh trái; n/ne = tranh sau; nw = tranh sau lật.
- VFX: `assets/characters/assassin/vfx/`, điều khiển bởi `luneth/scripts/luneth_slash_fx.gd`.


## Kaelen (archer) – hoạt ảnh skill
- KHÔNG có sheet riêng cho skill (bản vẽ sẵn bị dính khung thừa nên đã bỏ). `HeroAnimation._drive_skill` dựng chuyển động bằng code
  từ khung `attack` 0..3 + dịch chuyển/nén giãn/bóng mờ theo khung skill. Muốn đổi cảm giác chỉnh số ở hàm đó.
- Icon: `assets/characters/archer/skills/skill_1..4.png` (bản gốc 256px) và `luneth/ui/textures/icon_<id>.png` (128px).

## Cơ chế skill Kaelen (data/heroes/archer.json)
| Skill | Hồi | Cơ chế |
|---|---|---|
| Star Shot | 6s | ngắm 0,35s, đạn 150% ATK, trúng +1 Tinh Thể (tối đa 5) |
| Crystal Pierce | 9s | TỰ ĐỊNH HƯỚNG (`aim: facing`): sạc 0,4s, tia xuyên dài 220px theo hướng nhìn, 3 đợt x 100% ATK |
| Lunar Dash | 7s | TỰ ĐỊNH HƯỚNG (`aim: facing`): lướt 90px theo hướng nhìn, bất tử 0,25s, vệt 80% ATK (event `trail`) |
| Celestial Nova | 20s | vòng ma pháp 56px, mưa tinh thể, nổ 500% ATK + làm chậm 2s (event `crystals`, `aoe`) |
Chưa có: tác dụng của Tinh Thể, chi phí Focus, kẻ địch thật phản ứng với `slow` (hiện chỉ hình nộm in ra).

### VFX skill Kaelen
- `tools/make_archer_skill_vfx.py` tách lưới 4x4 thành `assets/characters/archer/vfx/{star_lock_0..1, star_bullet, star_impact, pierce_0..3, dash_0..2, nova_0..4}.png`.
- `scripts/characters/archer_skill_fx.gd` phát các ảnh này: tâm khoá + đạn + nổ (Star Shot), tia kéo dài theo chiều dài thật (Crystal Pierce),
  vệt cong (Lunar Dash), vòng đất + cột tinh thể + nổ (Celestial Nova). `pierce_0` (cổng) chưa dùng vì đã vẽ sẵn trong tranh nhân vật.

Đạn, tia đều xuất phát từ `muzzle_dirs` (đo từ chớp nòng trong tranh attack) nên cùng một điểm. `aim: facing` = KHÔNG tự ngắm: hướng = cần đang đẩy (tự do) hoặc hướng đang nhìn. `steer_until: N` = còn xoay hướng được đến khung N (Crystal Pierce, có vạch hướng bám theo). Bỏ `aim` để skill tự ngắm.
