# Progress (update as work lands)

Legend: DONE = written and consistent with the spec, UNTESTED = not yet run in Godot, TODO = not started.

| Phase | Item | Status |
|---|---|---|
| 1 | Project settings, folders, input actions | DONE, UNTESTED |
| 1 | Movement (8-dir, walk/run, accel/decel), facing | DONE, UNTESTED |
| 1 | Character scene + component nodes | DONE, UNTESTED |
| 1 | Final sprites, directional animation art | TODO (needs pixel artist) |
| 2 | State machine with validated transitions | DONE, UNTESTED |
| 2 | Hit scans, damage, hitstop, hitstun, dash i-frames | DONE, UNTESTED |
| 2 | 4-stage normal attack | DONE, UNTESTED |
| 3 | Skill timelines (all four, data-driven) | DONE, UNTESTED |
| 3 | Skill presentation (afterimages, VFX, camera, unique anims) | TODO |
| 4 | Combo transition table and chain rules | DONE, UNTESTED |
| 4 | Wind Mark, Flow Gauge, Wind Dance (core logic) | DONE, UNTESTED |
| 4 | Wind Dance alternate skill routes | TODO |
| 5 | Art, VFX, sound | TODO |
| 6 | Mastery points and ranks (cosmetic) | DONE, UNTESTED |
| 6 | Mastery trials, PvE/PvP balancing | TODO |
| 7 | Touch HUD, Android export, device profiling | TODO |

## Android export checklist (Phase 7)
1. Install Android build template, OpenJDK 17, Android SDK; set paths in Editor Settings.
2. Create a debug keystore, then Project > Export > Android; renderer is GL Compatibility.
3. Keep nearest filtering and pixel snapping as set in project.godot.
4. Profile on a real mid-range device; pool VFX nodes and use atlases.

## Grand Marketplace (res://grand_marketplace)
| Item | Status |
|---|---|
| Ground tileset (32px), 64x48 map, curbs, pond | DONE (procedural art), UNTESTED in Godot |
| 10 buildings + gate, 120+ props, stalls split back/counter for NPC placement | DONE (procedural art) |
| Shadows, sunbeams, ambient, glows, animated fountain and pond water | DONE |
| Collision rects, 18 interaction points (12 required NPCs + extras) | DONE, UNTESTED |
| Merchant NPC sprites and shop menus | TODO |
| Hand-polish pass by a pixel artist | RECOMMENDED |
Main scene is res://scenes/ui/Loading.tscn → Title → CharacterSelect → Lobby (loads grand_marketplace.tscn). marketplace_test.tscn is a standalone test only. See docs/AUDIT.md.

## Touch HUD (res://luneth/ui) - added
| Item | Status |
|---|---|
| Floating/fixed analog joystick, attack, dash, 4 skills, Wind Dance button (shows only when Flow is full) | DONE, UNTESTED in Godot |
| Cooldown wipe + seconds, ready flash, multi-touch (move + skills together), 50 ms min press so quick taps register | DONE, UNTESTED |
| HP, Flow Gauge with level label, Wind Dance badge, Wind Mark gems (HUD + above enemies), combo counter | DONE, UNTESTED |
| In-game layout editor (gear or F10): drag, size, opacity, joystick mode, reset; saved to user://hud_layout.json | DONE, UNTESTED |
| PC: keyboard hints, F9 shows touch controls (mouse acts as touch), gamepad bindings | DONE, UNTESTED |
| Safe-area/notch insets, haptics, settings menu in final art style | TODO |

## Game flow (added)
Loading (res://scenes/ui/Loading.tscn, main scene) -> Title -> CharacterSelect (offline login + 3 heroes) -> Lobby (Grand Marketplace + HUD).
- Autoload GameState: profile, settings (user://settings.cfg), fade scene changes, UI canvas 1280x720 vs game viewport 640x360.
- HeroData: assassin (Luneth, playable), mage (Seraphyne) and archer (Kaelen) are defined but locked "SẮP CÓ" until implemented.
- assets/ui/loading_bg.png and class emblems are generated placeholders-quality art; hero portraits/sprites still TODO.
- NEXT: touch rework (basic attack + 5 skill buttons, remove dash) and per-hero skill systems (design in hero_data.gd is a proposal).

---

## Phase 1 — Foundation (cập nhật 08/12/2026)

**Quyết định của chủ dự án:** (A) Luneth dùng song dao găm, đổi tên đòn/mô tả; (B) Kaelen giữ súng bắn tỉa, đổi skill; (C) chủ dự án tự cung cấp sprite sheet 8 hướng.

**Đã có sẵn, giữ nguyên:** toàn bộ combat Luneth, HUD, Marketplace, luồng màn hình.

**Đã sửa:**
- `scripts/data/hero_data.gd`: chữ "song kiếm/cung/tên" → "song dao găm/súng bắn tỉa/đạn" (chỉ text hiển thị).
- `luneth/data/mastery_data.json`: id phần thưởng `blade_trail_expert` → `dagger_trail_expert` (không nơi nào khác tham chiếu).
- `project.godot`: đăng ký autoload EventBus, DataRegistry, SaveManager; cửa sổ desktop 1280×720.

**File mới:** `scripts/core/{event_bus,rng_service,data_registry,save_manager}.gd`, `tests/{run_all,test_rng,test_save}.gd`, `tools/validate_project.py`, `data/` (rỗng, sẽ chứa JSON cấu hình).

**Đã kiểm thử:**
- `python3 tools/validate_project.py`: 287 file, 178 tham chiếu `res://`, 0 lỗi (đã chạy, PASS).
- `tests/*.gd`: **CHƯA CHẠY ENGINE.** Môi trường phát triển không có Godot. Cần chạy: `godot --headless --path . -s tests/run_all.gd`.

**Chưa làm trong Phase 1:** `BaseCharacter` (tách code chung khỏi `luneth_controller.gd`). Hoãn có chủ ý: tái cấu trúc controller khi chưa từng chạy engine là rủi ro cao. Sẽ làm sau khi F5 xác nhận Luneth chạy đúng.

**Việc cần bạn làm:** mở Godot 4.3, F5, chạy lệnh test ở trên, gửi lại Output/lỗi.

### Bản vá 08/12/2026 (sau lần chạy F5 đầu tiên của chủ dự án)

Ảnh chụp màn hình cho thấy Lobby chạy được, HUD hiển thị, nhưng **không thấy nhân vật** (đúng như đã biết: Luneth chưa có SpriteFrames) và chủ dự án báo "cảm ứng sai" (chưa rõ chi tiết).

- `luneth_animation.gd`: khi `Visuals` chưa có SpriteFrames, hiện **ảnh tĩnh stand-in** (một tư thế, lật trái/phải theo hướng, nhún nhẹ khi chạy). Đây là **placeholder**, KHÔNG phải animation. Tự tắt khi bạn gán SpriteFrames thật.
- `assets/characters/stand_in/{assassin,mage,archer}_64.png`: ảnh 64 px cao, viền alpha đã làm sạch. Hiện chỉ Luneth dùng.
- `touch_controls.gd`: nút HUD không còn dính sát mép màn hình (EDGE_MARGIN = 10).
- Chưa sửa: lỗi cảm ứng chưa xác định được nguyên nhân (cần mô tả cụ thể từ chủ dự án).
- **Chưa chạy engine** cho các thay đổi này.
- Quyết định của chủ dự án: **bỏ nút lướt** khỏi bộ cảm ứng; HUD chỉ còn joystick + đánh thường + 4 skill (+ nút Wind Dance ngữ cảnh, chỉ hiện khi Flow đầy, + bánh răng chỉnh bố cục). `touch_controls.gd` đã gỡ nút dash. Lướt vẫn dùng được bằng phím Space; trên cảm ứng chỉ dùng lại được khi dash trở thành skill nhánh Mobility có thể gắn vào ô loadout (Phase 3).

---

## Phase 2 — Kaelen và Seraphyne (08/12/2026) — CHƯA CHẠY ENGINE

**Đã có sẵn, giữ nguyên:** Luneth (controller, combat, flow, skill), lobby, hit resolver, Hurtbox.

**File mới**
- `scripts/characters/`: `hero_base.gd` (controller dùng chung), `hero_skills.gd` (chạy skill theo dữ liệu), `hero_projectile.gd`, `hero_vfx.gd`, `hero_animation.gd`, `hero_config.gd`, `sprite_sheet_loader.gd`.
- `characters/kaelen/` và `characters/seraphyne/`: controller riêng (cơ chế Focus / Cộng hưởng nguyên tố) + scene.
- `data/heroes/archer.json`, `data/heroes/mage.json`: chỉ số, tài nguyên, 4 skill + đánh thường (theo khung hình).
- 10 icon skill + 5 nhãn HUD (`luneth/ui/textures/`), sinh bởi `tools/gen_hero_ui_assets.py`.
- `tests/test_heroes.gd`, `docs/SPRITE_SHEET_SPEC.md`.

**File sửa:** `hero_data.gd` (mở khoá 2 nhân vật, scene, mô tả skill thật), HUD (`touch_controls.gd`, `touch_button.gd`, `touch_hud.gd`, `hud_status.gd` nhận mọi nhân vật; nút skill đọc từ loadout), `training_dummy.gd` (vẽ thân/máu, tự hồi), `lobby.gd` (3 hình nộm tạm gần cổng), `validate_project.py` (kiểm tra dữ liệu hero).

**Kaelen (Xạ thủ):** Quick Shot tự ngắm vừa đi vừa bắn · Piercing Round (xuyên) · Deadeye Shot (tiêu Focus) · Rolling Shot (lăn bất tử + 3 đạn) · Storm Barrage (20 đạn).
**Seraphyne (Pháp sư):** Astral Bolt tự ngắm · Frost Nova (làm chậm) · Meteor Fall (báo trước vùng) · Blink (bất tử + tăng tốc) · Astral Cataclysm (2 đợt nổ). Mana hồi dần; Cộng hưởng nguyên tố làm Astral Bolt nổ lan.

**Đã kiểm tra (tĩnh, đã chạy):** `tools/validate_project.py`: 0 lỗi (tham chiếu, JSON, frame sự kiện nằm trong total_frames, icon/nhãn tồn tại, mỗi hero đúng 4 slot).
**CHƯA CHẠY ENGINE:** toàn bộ code GDScript mới và `tests/test_heroes.gd`.

**Chưa làm / giới hạn (nói thẳng)**
- Chưa có sprite sheet: Kaelen/Seraphyne hiện **ảnh tĩnh stand-in** (không animation). Bạn cung cấp sheet theo `docs/SPRITE_SHEET_SPEC.md`.
- VFX là hình vẽ bằng code (vòng, vùng báo trước, số sát thương), chưa phải art/hạt. Chưa có âm thanh.
- Chưa có enemy AI: hình nộm là mục tiêu duy nhất. Sát thương nhận vào của hero chưa thử với kẻ địch thật.
- Đạn tạo/huỷ node, chưa dùng object pool (để Phase 5).
- Chỉ 4 skill mỗi hero; cây 20 skill, cấp 1-100, đổi loadout: Phase 3. Loadout chưa lưu.
- Chỉ số chưa qua StatCalculator (Phase 4). Luneth chưa gộp vào `HeroBase`.
- Con số cân bằng (damage_mult, cooldown, mana) là đề xuất đầu tiên, chưa chơi thử.

---

## Bản vá 08/12/2026 (lần 2): gỡ skill, tự ngắm, độ nét hình — CHƯA CHẠY ENGINE

Yêu cầu của chủ dự án: (1) xoá toàn bộ skill hiện tại của 3 nhân vật; (2) skill tự điều hướng + giảm tầm/khoảng cách ngắm; (3) hình nhân vật bị vỡ nét.

**1. Gỡ skill.** Đã xoá 12 skill khỏi game (Luneth 4, Kaelen 4, Seraphyne 4), kèm bảng combo/mastery/icon liên quan và logic riêng của chúng (Focus-Deadeye, Cộng hưởng nguyên tố, `LunethSkills.SLOTS`). **Bản sao lưu**: `docs/archive_removed_skills/` (đuôi `.txt` để Godot không nạp). Còn giữ: đòn đánh thường 4 giai đoạn + Wind Dance/Flow/Wind Mark + dash (phím Space) của Luneth; Quick Shot; Astral Bolt. Nút skill trống trên HUD bị ẩn (không để nút "trông có vẻ dùng được mà không làm gì"). Màn chọn nhân vật ghi "Đang thiết kế lại kỹ năng". Focus (Kaelen) vẫn tăng nhưng chưa có tác dụng cho tới khi có skill mới.

**2. Tự ngắm / tự điều hướng.** Hiểu là: đòn tự khoá kẻ địch gần nhất và đạn tự bẻ lái.
- Tầm tự ngắm giảm: Kaelen 230→140 px, Seraphyne 250→150 px, Luneth (cận chiến) mới thêm 70 px. Tầm bay của đạn: 190→150 và 210→160. Chỉnh trong `data/heroes/*.json` (`aim_assist.range`, `homing_deg_per_sec`, `range`) và `luneth/data/luneth_data.json`.
- Đạn tự điều hướng (homing): bẻ lái về mục tiêu đã khoá, tối đa 220°/s (Kaelen) và 260°/s (Seraphyne).
- Luneth tự quay mặt về kẻ địch gần nhất khi đánh thường.
- Dấu khoá mục tiêu (4 cung đỏ xoay) hiện trên kẻ địch đang được ngắm.

**3. Độ nét hình.** Nguyên nhân nghi ngờ (chưa xác nhận trên máy): ảnh tạm trước đây thu nhỏ bằng LANCZOS xuống 64 px nên bị nhoè và viền răng cưa; sprite bị scale 1,1x và dịch nửa pixel khi ra đòn; icon nút lớn phóng 2,5x. Đã sửa: ảnh tạm tạo lại (BOX, 40 màu, viền tối 1px, 80 px cao; `tools/make_stand_ins.py`), bỏ scale, làm tròn vị trí, icon nút luôn 2x. **Chưa sửa được:** cả game vẫn kết xuất ở 640×360 rồi phóng theo hệ số lẻ (thấy rõ trong Android editor) nên toàn cảnh có thể hơi mềm; đổi sang scale nguyên cần quyết định riêng.

**Kiểm tra:** `tools/validate_project.py` PASS (0 lỗi). `tests/test_heroes.gd` viết lại cho trạng thái không skill (có test homing); chưa chạy engine.

---

## Bản vá 09/12/2026: Seraphyne – đánh thường (Astral Bolt) có animation thật + VFX — CHƯA CHẠY ENGINE

**Làm:** thay ảnh tĩnh `attack` bằng sheet 4 khung × 8 hướng (ô 352×256), tách 29 ảnh VFX rời, nối vào Astral Bolt:
vòng phép dưới chân khi tụ phép → đạn bolt có vệt sao/tinh thể bay từ đầu gậy (điểm xuất phát theo hướng) → trúng thì chớp
sao + vòng tinh thể + tinh thể bắn ngược + sao bay lên. Tâm ngắm của Seraphyne đổi sang vòng tinh thể.

**File mới:** `assets/characters/mage/vfx/*.png`, `scripts/characters/ground_circle_fx.gd`, `tools/make_mage_attack.py`,
`tools/make_mage_vfx.py`.
**File sửa:** `assets/characters/mage/sheets/{attack.png,sheets.json}`, `data/heroes/mage.json`,
`scripts/characters/{hero_sprite_fx,hero_projectile,hero_base,hero_skills}.gd` (VFX theo bộ nhân vật; Kaelen giữ nguyên
hành vi, mặc định bộ `archer`), `tools/validate_project.py` (event `fx`), `tests/test_heroes.gd`, `docs/SPRITE_SHEET_SPEC.md`.

**Kiểm tra:** `python3 tools/validate_project.py` PASS. **Chưa chạy Godot**: GDScript mới, test mới, hình dáng thật của
vòng phép (ép dẹt) và độ khớp điểm xuất phát đạn với đầu gậy cần xem trên máy.
**Giới hạn nói thẳng:** (1) `walk/hit/death` của Seraphyne vẫn 1 khung tĩnh. (2) Điểm xuất phát đạn lấy bằng mắt từ ảnh
(sai số vài px), chỉnh trong `muzzle_dirs`. (3) Hướng chéo dùng chung khung ngang nên đạn xuất phát giống e/w. (4) Chớp sao dùng
cộng sáng, trên nền rất sáng có thể chói. (5) Mô tả Astral Bolt trong JSON vẫn nhắc "Cộng hưởng nguyên tố" (đã gỡ) – chưa sửa.

---

## Bản vá 09/12/2026 (lần 2): chiêu tự điều hướng (Crystal Pierce, Lunar Dash) kéo hướng NGAY TRÊN NÚT SKILL — CHƯA CHẠY ENGINE

**Yêu cầu của chủ dự án:** đối chiếu với Elsu (LMHT): các chiêu "tự điều hướng" (aim:"facing") phải chỉnh hướng bằng cách
kéo trực tiếp trên nút skill, không dùng chung cần di chuyển — để người chơi vẫn di chuyển tự do bằng tay còn lại trong
lúc chỉnh hướng skill.

**Đã làm:** tách hẳn nguồn input của "hướng skill" khỏi "hướng di chuyển".
- 4 action mới `skill_aim_left/right/up/down` (chỉ nút skill chạm gán, không gán phím/tay cầm).
- `LunethTouchButton`: thêm `steerable`, `aim_dir`; giữ nút rồi kéo ngón tay ra khỏi **tâm nút** (không phải điểm chạm
  đầu tiên) để chọn hướng — y hệt một joystick thu nhỏ nằm ngay trên nút đó; nhả tay thì hết kéo. Có chấm sáng + vạch kéo
  để thấy hướng đang chọn.
- `HeroBase`: thêm `skill_aim_input` (đọc 4 action trên, song song với `move_input`); `skill_is_steerable(id)` để HUD biết
  nút nào bật chế độ kéo.
- `HeroSkills._steer_input()/_steer()`: đổi nguồn đọc từ `move_input` (cần di chuyển) sang `skill_aim_input` (kéo trên
  nút skill). Cơ chế "sạc rồi chốt hướng theo `steer_until`" của Crystal Pierce giữ nguyên, chỉ đổi input.
- Mô tả Crystal Pierce/Lunar Dash trong `archer.json` sửa lại cho khớp (kéo trên nút, không còn nhắc "cần").

**File sửa:** `luneth/scripts/input_setup.gd`, `luneth/ui/touch_button.gd`, `luneth/ui/touch_controls.gd`,
`scripts/characters/hero_base.gd`, `scripts/characters/hero_skills.gd`, `data/heroes/archer.json`.

**Đã kiểm tra:** `python3 tools/validate_project.py` PASS (0 lỗi). **CHƯA CHẠY ENGINE**: toàn bộ thay đổi GDScript ở trên,
và cảm giác kéo thật trên thiết bị cảm ứng/F9-mouse-giả-touch.

**Giới hạn nói thẳng — cần quyết định của chủ dự án:** Crystal Pierce có `steer_until` (23 khung ≈0,38s) nên kéo-chỉnh-hướng
hoạt động trọn vẹn. **Lunar Dash thì không** (`steer_until` mặc định 0, sự kiện `motion` bắn ngay khung 1): trước đây nó
"ăn ké" hướng đang đẩy ở cần di chuyển (đã cầm sẵn trước khi bấm nút lướt) nên luôn có hướng tức thì; giờ hướng đọc từ
nút skill vừa bấm nên gần như luôn chưa kịp kéo — Lunar Dash sẽ lướt theo hướng đang nhìn trừ khi người chơi vuốt thật
nhanh ngay lúc chạm nút. Nếu muốn Lunar Dash cũng kéo-chọn-hướng được như Crystal Pierce, cần thêm một khung sạc ngắn
trước khi lướt (dời sự kiện `motion`/`invuln`/`trail` vài khung, có thể kéo dài nhẹ `total_frames`) — đây là thay đổi
nhịp độ/cảm giác của chiêu nên chưa tự ý làm, chờ chủ dự án chốt.

### Bản vá nhỏ (sau lần chạy F5 đầu tiên của chủ dự án): lỗi biên dịch `touch_controls.gd`

Godot báo `Parse Error: Cannot infer the type of "steer" variable because the value doesn't have a set type`,
kéo theo `touch_hud.gd` load lỗi (phụ thuộc file trên). Nguyên nhân: `var steer := ...` dùng suy luận kiểu (`:=`)
cho một biểu thức `and` mà nhánh cuối gọi `luneth.skill_is_steerable(id)` — `luneth` khai kiểu `Node`, Godot không biết
tĩnh phương thức này (chỉ `HeroBase` có) nên không suy ra được kiểu trả về, suy luận kiểu thất bại. **Đã sửa:** khai
kiểu rõ ràng `var steer: bool = ...` (giống cách `slot_skill_id`/`skill_icon_path` ở ngay trên đã làm) thay vì dùng
`:=`. Đã gdparse lại cả 5 file GDScript sửa ở bản vá trên: không còn lỗi cú pháp. **Vẫn chưa có Godot trong môi
trường này để biên dịch thật** — nhờ bạn F5 lại và gửi Output nếu còn lỗi khác.

---

## Bản vá 09/12/2026 (lần 3): TUNG CHIÊU LÚC THẢ TAY, không phải lúc bấm xuống — CHƯA CHẠY ENGINE

**Yêu cầu của chủ dự án:** đang giữ nút skill là ra chiêu luôn, phải giữ-kéo-thả mới ra chiêu (để kịp kéo chọn hướng
trước khi tung, đúng kiểu nút kỹ năng có hướng ở Elsu/LMHT).

**Đã làm:**
- `HeroBase._read_action_input()`: 4 action `skill_1..4` đổi từ `Input.is_action_just_pressed` sang
  `Input.is_action_just_released` để tung chiêu. Riêng `attack` GIỮ NGUYÊN bấm-là-ra-đòn (và giữ nút vẫn bắn
  liên tục) vì đòn thường không cần chọn hướng.
- **Lỗi suýt vỡ tính năng, đã bắt và sửa:** `LunethTouchButton.release()` cũ xoá `aim_dir`/4 action
  `skill_aim_*` NGAY khi nhả tay, nhưng lệnh nhả action thật (cái khiến `is_action_just_released` bật lên và
  tung chiêu) lại bị `touch_controls._queue_release` hoãn 0,05s (chống mất chạm nhanh). Nếu không sửa, đến lúc
  chiêu thực sự tung thì hướng đã về 0 từ trước — coi như luôn bắn theo hướng đang nhìn, mất hẳn tác dụng
  kéo-thả. **Đã sửa:** không xoá hướng trong `release()` nữa; chỉ xoá (qua `_apply_aim(Vector2.ZERO)`) ở đầu
  `press()` của MỘT NÚT CÓ `steerable=true` (tức sắp tự kéo hướng mới) — không làm vô điều kiện cho mọi nút để
  khỏi đè hướng đang kéo dở nếu người chơi chạm nhiều ngón cùng lúc (vd. vừa giữ Crystal Pierce kéo hướng, vừa
  chạm nút đánh thường bằng ngón khác).

**File sửa:** `scripts/characters/hero_base.gd`, `luneth/ui/touch_button.gd`.

**Đã kiểm tra:** `python3 tools/validate_project.py` PASS; gdparse 2 file trên không lỗi cú pháp. **CHƯA CHẠY
ENGINE.**

**Giới hạn nói thẳng:** (1) Mọi chiêu giờ có thêm ~0,05–0,08s độ trễ từ lúc thả tay tới lúc thật sự tung (do
`RELEASE_DELAY`) — thường không nhận ra được nhưng nói trước để khỏi bất ngờ. (2) Nếu người chơi chạm CÙNG LÚC
2 nút skill đều `steerable` bằng 2 ngón khác nhau (vd. vừa kéo Crystal Pierce vừa chạm Lunar Dash), 2 nút đang
ghi đè lên CHUNG 4 action `skill_aim_*` nên có thể lẫn hướng của nhau — trường hợp hiếm, chưa xử lý riêng.
