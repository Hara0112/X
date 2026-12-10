extends RefCounted
## Kiểm thử Kaelen, Seraphyne (và cấu hình tự ngắm của Luneth) ở mức logic, không cần chạy vật lý.
## Toàn bộ skill chủ động đã được gỡ (08/12/2026): chỉ còn đòn đánh thường.


func _spawn(t, path: String) -> HeroBase:
    var scene := load(path) as PackedScene
    t.check(scene != null, "nạp được scene %s" % path.get_file())
    var hero := scene.instantiate() as HeroBase
    t.root.add_child(hero)
    return hero


func run(t) -> void:
    # ---- Kaelen ----
    var k := _spawn(t, "res://characters/kaelen/Kaelen.tscn") as KaelenController
    t.check(k.loadout.size() == 4, "Kaelen có 4 ô loadout")
    t.check(k.slot_skill_id(0) == "star_shot" and k.slot_skill_id(3) == "celestial_nova", "Kaelen có 4 skill trong loadout")
    t.check(k.skills.def_of("star_shot").has("events") and k.skills.def_of("lunar_dash").get("aim", "") == "facing" and k.skills.def_of("crystal_pierce").get("aim", "") == "facing" and int(k.skills.def_of("crystal_pierce").get("steer_until", 0)) > 0, "dữ liệu skill nạp đủ")
    t.check(k._execute_action("skill_1") and k.state == HeroBase.State.SKILL_CASTING, "Star Shot vào trạng thái SKILL_CASTING")
    t.check(k.skills.cooldown_left("star_shot") > 5.0, "Star Shot bắt đầu hồi chiêu 6 giây")
    k.skills.cancel()
    k.return_to_neutral()
    k._on_hit_dealt(null, {}, {"crystal_gain": 1})
    t.check(k.crystals == 1 and k.hud_extra()["count"] == 1, "trúng Star Shot cộng 1 Tinh Thể")
    for i in 8:
        k._on_hit_dealt(null, {}, {"crystal_gain": 1})
    t.check(k.crystals == k.crystals_max, "Tinh Thể không vượt mức tối đa")
    var fr := SpriteSheetLoader.build("archer")
    t.check(fr != null and fr.has_animation("attack_e") and not fr.has_animation("star_shot_e"), "skill Kaelen dùng khung attack + chuyển động bằng code (không có sheet skill)")
    var m: Vector2 = k.muzzle_offset(k.skills.def_of("crystal_pierce")["events"][1], Vector2.RIGHT)
    var m2: Vector2 = k.muzzle_offset(k.skills.def_of("star_shot")["events"][1], Vector2.RIGHT)
    t.check(m == m2 and m != Vector2.ZERO, "tia và đạn xuất phát cùng một điểm nòng")
    t.check(k.skills.try_cast("basic"), "Quick Shot bắn được")
    t.check(k.state == HeroBase.State.ATTACKING, "bắn xong vào trạng thái ATTACKING")
    t.check(not k.skills.try_cast("basic"), "không bắn chồng khi đang bắn")
    t.check(k.aim_target == null, "không có kẻ địch thì không khoá mục tiêu")
    t.check(k.aim_direction() == k.facing, "không có mục tiêu thì ngắm theo hướng nhìn")
    var aim: Dictionary = k.cfg["aim_assist"]
    t.check(float(aim["range"]) <= 150.0, "tầm tự ngắm của Kaelen đã giảm (<=150px)")
    k.add_resource(30.0)
    t.check(is_equal_approx(k.resource, 30.0), "Focus cộng được")
    k.take_hit({"damage": 50.0})
    t.check(k.hp < k.max_hp and k.state == HeroBase.State.HITSTUN, "Kaelen nhận sát thương và bị choáng")
    var hp_after := k.hp
    k.take_hit({"damage": 50.0})
    t.check(k.hp == hp_after, "khung bất tử sau khi trúng đòn chặn sát thương liên tiếp")

    # ---- Tự điều hướng (homing) của đạn ----
    var ev := {"speed": 300.0, "range": 150.0, "damage_mult": 0.7, "radius": 5.0, "pierce": 0, "color": "e8cf6a"}
    var p := HeroProjectile.new()
    p.setup(k, ev, "basic", Vector2.RIGHT)
    t.check(p.homing_deg_per_sec > 0.0, "đạn nhận tốc độ bẻ lái từ cấu hình nhân vật")
    var target := Node2D.new()
    target.position = Vector2(0.0, 100.0)    # vuông góc 90 độ so với hướng bay
    p._target = target
    p._steer(0.1)
    var turned := rad_to_deg(p.dir.angle())
    var max_turn := p.homing_deg_per_sec * 0.1
    t.check(turned > 1.0 and absf(turned - max_turn) < 0.5, "đạn bẻ lái đúng tốc độ tối đa (%.1f độ)" % turned)
    for i in 30:
        p._steer(0.1)
    t.check(absf(rad_to_deg(p.dir.angle()) - 90.0) < 0.5, "đạn bẻ lái hết về phía mục tiêu rồi dừng quay")
    p.free()
    target.free()

    # ---- Seraphyne ----
    var s := _spawn(t, "res://characters/seraphyne/Seraphyne.tscn") as SeraphyneController
    t.check(s.slot_skill_id(0) == "" and s.slot_skill_id(2) == "", "Seraphyne: các ô skill trống")
    t.check(s.resource == 100.0, "Seraphyne bắt đầu với 100 mana")
    t.check(s.skills.try_cast("basic"), "Astral Bolt bắn được")
    s.resource = 50.0
    s._on_hit_dealt(null, {}, {"hit_gain": 2.0})
    t.check(is_equal_approx(s.resource, 52.0), "Astral Bolt trúng hồi 2 mana")
    t.check(float(s.cfg["aim_assist"]["range"]) <= 150.0, "tầm tự ngắm của Seraphyne đã giảm (<=150px)")
    var basic_range := float(s.cfg["basic"]["events"][0]["range"])
    t.check(basic_range >= float(s.cfg["aim_assist"]["range"]), "tầm đạn không nhỏ hơn tầm tự ngắm")

    # ---- Seraphyne: sheet tấn công + VFX ----
    var frames := SpriteSheetLoader.build("mage")
    t.check(frames != null and frames.has_animation("attack_e") and frames.get_frame_count("attack_e") == 4, "Seraphyne có animation attack 4 khung")
    t.check(frames != null and frames.has_animation("attack_n") and frames.has_animation("attack_sw"), "attack có đủ 8 hướng")
    var ev0: Dictionary = s.cfg["basic"]["events"][1]
    t.check(str(ev0["type"]) == "projectile" and str(ev0["sprite"]) == "bolt", "Astral Bolt dùng ảnh đạn bolt")
    t.check(HeroSpriteFx.tex("bolt", "mage") != null and HeroSpriteFx.tex("starburst", "mage") != null, "nạp được VFX bộ mage")
    t.check(HeroSpriteFx.tex("reticle", "mage") != null, "nạp được tâm ngắm của mage")
    s.facing_index = 0
    var proj_ev: Dictionary = ev0.duplicate()
    s.spawn_projectile(proj_ev, "basic", Vector2.RIGHT)
    var spawned: Node2D = null
    for c in s.get_parent().get_children():
        if c is HeroProjectile:
            spawned = c
    t.check(spawned != null and spawned.global_position.is_equal_approx(s.global_position + Vector2(18.0, -38.0)), "đạn xuất phát đúng đầu gậy theo hướng e (muzzle_dirs)")
    if spawned != null:
        spawned.free()

    # ---- Luneth: cấu hình tự ngắm cận chiến ----
    var luneth_cfg := LunethData.character()
    t.check(float(luneth_cfg["aim_assist"]["range"]) == 70.0, "Luneth có tầm tự ngắm cận chiến 70px")
    t.check(LunethSkills.SLOTS.is_empty(), "Luneth không còn skill nào được gắn vào ô")
    t.check(LunethData.skills()["skills"].is_empty(), "skill_data.json của Luneth không còn skill")

    k.queue_free()
    s.queue_free()
