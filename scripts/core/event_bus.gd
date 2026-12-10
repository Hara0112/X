extends Node
## Bus sự kiện toàn cục. Chỉ khai báo tín hiệu, KHÔNG chứa logic.
## Các hệ thống (UI, combat, inventory...) giao tiếp qua đây để không phụ thuộc trực tiếp nhau.

## Các tín hiệu dưới đây chỉ được emit() từ NHỮNG FILE KHÁC (UI, combat, inventory...),
## không phải từ chính event_bus.gd này, nên Godot báo "chưa dùng" dù vẫn hoạt động bình thường.
## @warning_ignore tắt cảnh báo đó cho từng tín hiệu một cách tường minh.
@warning_ignore("unused_signal")
signal hero_selected(hero_id: String)
@warning_ignore("unused_signal")
signal stats_dirty(hero_id: String)               # cần tính lại chỉ số
@warning_ignore("unused_signal")
signal loadout_changed(hero_id: String)
@warning_ignore("unused_signal")
signal skill_level_changed(hero_id: String, skill_id: String, level: int)
@warning_ignore("unused_signal")
signal item_acquired(item_uid: int, item_id: String, count: int)
@warning_ignore("unused_signal")
signal equipment_changed(hero_id: String, slot: String)
@warning_ignore("unused_signal")
signal gold_changed(amount: int)
@warning_ignore("unused_signal")
signal tower_progress_changed(highest_floor: int)
@warning_ignore("unused_signal")
signal world_event_started(event_id: String)
@warning_ignore("unused_signal")
signal toast_requested(message: String)
