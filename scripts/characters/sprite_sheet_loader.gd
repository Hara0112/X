class_name SpriteSheetLoader
extends RefCounted
## Dựng SpriteFrames lúc chạy từ sprite sheet theo quy ước (xem docs/SPRITE_SHEET_SPEC.md).
## Thư mục: res://assets/characters/<sheet_dir>/sheets/  gồm sheets.json + các PNG.
## Mỗi PNG = 1 hành động: 8 hàng (hướng e, se, s, sw, w, nw, n, ne) x N cột (khung hình).
## Tạo animation tên "<hành_động>_<hướng>", ví dụ "walk_se".
## sheets.json có thể có "scale" (vd 0.5: ô 192px vẽ thành 96px logic, nét hơn trên màn hình độ phân giải cao).
## Trả về null nếu chưa có sheet; khi đó nhân vật dùng ảnh tĩnh stand-in.

const DIRS := ["e", "se", "s", "sw", "w", "nw", "n", "ne"]


static func build(sheet_dir: String) -> SpriteFrames:
    var base := "res://assets/characters/%s/sheets/" % sheet_dir
    var meta_path := base + "sheets.json"
    if not FileAccess.file_exists(meta_path):
        return null
    var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(meta_path))
    if not (meta is Dictionary) or not meta.has("actions"):
        push_error("SpriteSheetLoader: %s không hợp lệ" % meta_path)
        return null
    var fsize: Array = meta.get("frame_size", [96, 96])
    var fh := int(fsize[1])
    var frames := SpriteFrames.new()
    frames.remove_animation("default")
    var made := 0
    var actions: Dictionary = meta["actions"]
    for action in actions:
        var a: Dictionary = actions[action]
        var tex := load(base + str(a.get("file", ""))) as Texture2D
        if tex == null:
            push_warning("SpriteSheetLoader: thiếu ảnh %s%s" % [base, a.get("file", "")])
            continue
        var count := int(a.get("frames", 1))
        # Ô riêng cho hành động có VFX/pose rộng (vd attack 320x224). Quy ước căn chân: feet_y của ô đó phải là
        # (feet_y chung - frame_h chung / 2 + chiều cao ô / 2) để nhân vật không nhảy khi đổi animation.
        var afs: Array = a.get("frame_size", fsize)
        var cw := int(afs[0])
        var ch := int(afs[1])
        for d in 8:
            var anim_name := "%s_%s" % [action, DIRS[d]]
            frames.add_animation(anim_name)
            frames.set_animation_speed(anim_name, float(a.get("fps", 10)))
            frames.set_animation_loop(anim_name, bool(a.get("loop", true)))
            var durs: Array = a.get("durations", [])
            for i in count:
                var at := AtlasTexture.new()
                at.atlas = tex
                at.region = Rect2(i * cw, d * ch, cw, ch)
                frames.add_frame(anim_name, at, float(durs[i]) if i < durs.size() else 1.0)
            made += 1
    if made == 0:
        return null
    frames.set_meta("frame_h", float(fh))
    frames.set_meta("scale", float(meta.get("scale", 1.0)))   # sheet độ phân giải cao: vẽ thu nhỏ về kích thước logic
    frames.set_meta("feet_y", float(meta.get("feet_y", fh * 0.875)))
    return frames
