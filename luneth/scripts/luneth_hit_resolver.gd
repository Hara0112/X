class_name LunethHitResolver
extends RefCounted
## Finds hurtbox owners inside an arc. Shared by normal attacks and skills.

static func query_arc(space: PhysicsDirectSpaceState2D, origin: Vector2, facing: Vector2, radius: float, arc_deg: float, mask: int) -> Array:
    var shape := CircleShape2D.new()
    shape.radius = radius
    var params := PhysicsShapeQueryParameters2D.new()
    params.shape = shape
    params.transform = Transform2D(0.0, origin)
    params.collision_mask = mask
    params.collide_with_areas = true
    params.collide_with_bodies = false
    var out: Array = []
    var half := deg_to_rad(arc_deg) * 0.5
    for r in space.intersect_shape(params, 32):
        var area: Object = r["collider"]
        if area == null or not area.has_method("get_hurtbox_owner"):
            continue
        var target: Node2D = area.get_hurtbox_owner()
        if target == null or out.has(target):
            continue
        var to_t := target.global_position - origin
        if arc_deg >= 360.0 or to_t.length() < 8.0 or absf(facing.angle_to(to_t)) <= half:
            out.append(target)
    return out
