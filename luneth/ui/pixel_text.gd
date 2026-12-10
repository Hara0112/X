class_name LunethPixelText
extends RefCounted
## Draws numbers and a few symbols from textures/digits.png (3x5 pixel glyphs). Crisp at any integer scale.

const KEYS := "0123456789x.s"
static var _atlas: Texture2D

static func width(text: String, scale: int = 2) -> int:
    return maxi(0, text.length() * 4 * scale - scale)

static func draw(ci: CanvasItem, text: String, pos: Vector2, scale: int = 2, color: Color = Color.WHITE, center: bool = false, shadow: bool = true) -> void:
    if _atlas == null:
        _atlas = load("res://luneth/ui/textures/digits.png")
    var x := pos.x - (width(text, scale) * 0.5 if center else 0.0)
    var y := pos.y - (5 * scale * 0.5 if center else 0.0)
    for ch in text:
        var i := KEYS.find(ch)
        if i >= 0:
            var dst := Rect2(Vector2(x, y), Vector2(3, 5) * scale)
            var src := Rect2(i * 4, 0, 3, 5)
            if shadow:
                ci.draw_texture_rect_region(_atlas, Rect2(dst.position + Vector2(scale, scale) * 0.5, dst.size), src, Color(0, 0.05, 0.07, 0.85))
            ci.draw_texture_rect_region(_atlas, dst, src, color)
        x += 4 * scale
