# ASTRAL LEGENDS — Phase 1 Audit (2026-12-07)

Nguồn: astral_legends_project_loading.zip + ảnh 3 nhân vật mới. Chưa có Godot trong môi trường này,
nên mọi kiểm tra bên dưới là **tĩnh** (đọc code, quét tham chiếu). Chưa có bài test chạy thật.

## 1. Hiện trạng (đã có)
| Hệ thống | File chính | LOC | Trạng thái |
|---|---|---|---|
| Luồng UI: Loading → Title → CharacterSelect → Lobby | scenes/ui/*, scenes/lobby/* | ~460 | Viết xong, chưa chạy engine |
| Autoload GameState (chuyển cảnh, settings.cfg, tỉ lệ màn hình) | scripts/autoload/game_state.gd | 99 | Dùng được; save mới chỉ có settings |
| HeroData (3 nhân vật, mô tả, 5 kỹ năng mỗi người dạng text) | scripts/data/hero_data.gd | 54 | Chỉ là dữ liệu hiển thị |
| Luneth: controller, state machine, dash, hit scan | luneth/scripts/luneth_controller.gd | 308 | Logic xong, chưa có SpriteFrames |
| Luneth: combat 4 đòn, combo, flow, wind mark, mastery | luneth/scripts/* | ~490 | Logic xong, dữ liệu trong luneth/data/*.json |
| 4 kỹ năng Luneth theo timeline | luneth/scripts/luneth_skills.gd + skill_data.json | 106 + 89 | Xong logic, thiếu VFX/anim |
| Touch HUD: joystick, 6 nút, HP, Flow, editor layout | luneth/ui/* | ~680 | Xong; GẮN CỨNG vào Luneth |
| Training dummy + hurtbox | game/* | 28 | Dùng để test |
| Grand Marketplace (map 64x48, 10 công trình, 120+ prop, 18 điểm tương tác) | grand_marketplace/* | map .tscn 3226 dòng | Có art, chưa có NPC/menu dịch vụ |
| Ảnh nhân vật mới (3) | assets/characters/*, assets/ui/class_* | — | Mới thêm, đã tách nền |

Quét tham chiếu: 180 đường dẫn res:// trong .gd/.tscn/.json, **0 tham chiếu hỏng**.

## 2. Chưa có (so với Master Prompt)
Kaelen/Seraphyne (scene, controller, combat, skill) · cây 20 kỹ năng × 3 · cấp 1–100 · loadout 4 ô · inventory/6 ô trang bị ·
rarity/affix/socket/gem · bộ tính chỉ số trung tâm · enemy AI · loot · boss · tháp 300 tầng · 4 dungeon farm ·
endless world · NPC dịch vụ · save versioned · SpriteFrames/sprite sheet · VFX · âm thanh · Android export/test.

## 3. Mâu thuẫn & rủi ro phát hiện
1. **Số kỹ năng**: Luneth hiện có 4 skill + Wind Dance + Zephyr Step (hero_data ghi 5) + nút dash; spec chốt 4 skill chủ động/20 cây. → Giữ 4 skill hiện có làm 4 ô mặc định, đưa Zephyr Step vào cây Mobility, Wind Dance là cơ chế lõi riêng.
2. **Vũ khí vs ngoại hình**: Luneth "Song kiếm" nhưng art mới là song dao găm; Kaelen "Cung/mưa tên" nhưng art mới là súng bắn tỉa. Cần bạn chốt.
3. **Tỉ lệ art**: game chạy viewport 640x360, thân nhân vật ~16×24px; art mới cao ~720px và không phải pixel grid thật. Muốn làm sprite sheet 8 hướng phải chốt kích thước in-game (đề xuất 64px cao) và cách tạo animation.
4. **HUD/ class gắn cứng Luneth**: LunethTouchControls, LunethSkills.SLOTS, LunethHudStatus → phải tổng quát hoá thành HUD dùng chung theo nhân vật + loadout.
5. **Tài liệu lỗi thời**: PROGRESS.md nói main scene là marketplace_test; thực tế là Loading.tscn → Lobby. Đã sửa.
6. **Hai hệ độ phân giải**: UI 1280×720 (canvas_items) và game 640×360 (viewport). HUD touch nằm trong cảnh game nên chữ/nút phải kiểm tra trên máy thật.
7. **Chưa từng chạy engine**: mọi ".gd" có thể còn lỗi cú pháp/runtime. Việc đầu tiên khi bạn mở Godot: chạy F5, gửi lại Output.
8. **Điểm tương tác**: 18 điểm, trong đó 4 "Trading Counter" lặp; spec cần 10 dịch vụ → ánh xạ lại (xem §5).

## 4. Giữ / Sửa / Tạo mới
**Giữ nguyên**: grand_marketplace/*, tools/marketplace_generator, luneth/data/*.json, luneth_flow/wind_mark/combo/hit_resolver, virtual_joystick, touch_button, pixel_text, ui_style, loading.gd, title.gd.
**Sửa**: game_state.gd (thêm SaveManager, profile), hero_data.gd (đọc từ JSON, thêm class_id/weapon), luneth_controller.gd (tách BaseCharacter), luneth_skills.gd (đọc loadout thay SLOTS), touch_controls.gd + hud_status.gd (đổi sang CharacterHUD), lobby.gd (mở menu NPC), character_select.gd (bỏ khoá khi nhân vật xong).
**Tạo mới** (đề xuất thư mục):
```
scripts/core/        stat_calculator.gd, save_manager.gd, rng_service.gd, event_bus.gd
scripts/characters/  base_character.gd, character_stats.gd
characters/{luneth,kaelen,seraphyne}/   scene, scripts, data, anims
data/                skills_*.json (20×3), items.json, affixes.json, gems.json, rarity.json, drop_tables.json, enemies.json, tower.json, dungeons.json, world.json
systems/{skills,inventory,equipment,gems,loot,enemy,boss,dungeon,tower,world,npc}/
ui/{skill_tree,loadout,inventory,socket,npc_menu,dungeon,tower}/
tests/               test_*.gd (chạy bằng godot --headless -s)
```

## 5. Sơ đồ phụ thuộc (trên → dưới = phụ thuộc)
```
Save/Rng/EventBus  (core)
  └─ StatCalculator ← Equipment(Affix+Gem) + SkillLevels + Buffs + Class base
       └─ BaseCharacter (Luneth/Kaelen/Seraphyne) ← SkillLoadout → CharacterHUD
            └─ Enemy/Boss AI + Loot(Rng, DropTables) → Inventory
                 └─ Dungeon / Tower / EndlessWorld → NPC services (Shop, Smith, Socket, Storage, Quest)
```
NPC → dịch vụ: weapons/armor/rare_equipment→Equipment merchant, relics/special→Gem merchant, enchant→Socket specialist, smithing→Blacksmith, storage→Storage, potions/materials/general_goods→Merchant, auction/bank/trade/registration→ chưa cần (đánh dấu "sắp có", không để nút giả).

## 6. Lộ trình & vertical slice
Slice 1 (chơi được, test được): Luneth + Kaelen + Seraphyne chạy trong Lobby với placeholder hình tròn/đúng art tĩnh, 4 skill/ô, 1 loại quái trong training arena, rớt 1 item.
Thứ tự: P2 nhân vật → P3 skill/loadout → P4 trang bị/affix/gem + StatCalculator → P5 quái/loot/boss → P6 tháp/dungeon → P7 endless → P8 NPC/save → P9 Android.
Mỗi phase báo: đã có / đã sửa / file mới / thiếu / đã test / pass / fail / còn lại.

## 7. Cần bạn chốt trước Phase 2
A. Luneth: song dao găm (đổi tên đòn) hay giữ "song kiếm"?  B. Kaelen: súng bắn tỉa (đổi skill) hay cung?  C. Kích thước nhân vật in-game 64px + cách làm animation 8 hướng (sprite sheet tự dựng từ art tĩnh bằng biến đổi/rig, hay bạn cung cấp sheet).
