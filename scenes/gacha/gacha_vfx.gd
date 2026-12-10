class_name GachaVfx
extends RefCounted
## Bộ hiệu ứng vẽ trực tiếp (không cần ảnh) cho màn Triệu hồi: sao nền, vòng triệu hồi, quả cầu năng lượng,
## tia sáng, sóng xung kích, tia lửa. Mọi hiệu ứng là Node2D độc lập, màn gacha chỉ việc điều khiển bằng Tween.

## Sao lấp lánh trôi lên ở nền.
class StarField extends Node2D:
	var area := Vector2(640, 360)
	var _stars: Array = []
	var _t := 0.0

	func setup(p_area: Vector2, count := 70) -> void:
		area = p_area
		_stars.clear()
		for i in count:
			_stars.append({"p": Vector2(randf() * area.x, randf() * area.y), "v": randf_range(4.0, 18.0), "s": randf_range(0.8, 2.2), "ph": randf() * TAU})

	func _process(delta: float) -> void:
		_t += delta
		for st in _stars:
			var p: Vector2 = st["p"]
			p.y -= float(st["v"]) * delta
			if p.y < -4.0:
				p = Vector2(randf() * area.x, area.y + 4.0)
			st["p"] = p
		queue_redraw()

	func _draw() -> void:
		for st in _stars:
			var a := 0.25 + 0.45 * (0.5 + 0.5 * sin(_t * 2.0 + float(st["ph"])))
			draw_circle(st["p"], float(st["s"]), Color(0.85, 0.9, 1.0, a))


## Vòng ma pháp: vòng ngoài, vành răng cưa xoay, hai tam giác ngược chiều. power 0..1 = độ "nạp" (sáng + xoay nhanh).
class SummonCircle extends Node2D:
	var color := Color.WHITE:
		set(v):
			color = v
			queue_redraw()
	var power := 0.0:
		set(v):
			power = v
			queue_redraw()
	var radius := 110.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta * (0.6 + power * 2.4)
		queue_redraw()

	func _draw() -> void:
		var a := 0.25 + 0.75 * power
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 96, Color(color, a), 2.0 + power * 2.0, true)
		draw_arc(Vector2.ZERO, radius * 0.82, 0.0, TAU, 96, Color(color, a * 0.7), 1.5, true)
		for i in 24:
			var ang := _t + float(i) * TAU / 24.0
			var r1 := radius * (0.97 if i % 2 == 0 else 0.93)
			draw_line(Vector2.from_angle(ang) * radius * 0.88, Vector2.from_angle(ang) * r1, Color(color, a), 1.5)
		var r := radius * 0.7
		for k in 2:
			var pts := PackedVector2Array()
			for i in 4:
				pts.append(Vector2.from_angle(-_t * 0.8 + float(k) * PI / 3.0 + float(i) * TAU / 3.0) * r)
			draw_polyline(pts, Color(color, a * 0.9), 1.5, true)
		for i in 4:
			draw_circle(Vector2.ZERO, radius * (0.30 - float(i) * 0.05) * (0.6 + 0.6 * power), Color(color, 0.05 + 0.07 * power))


## Quả cầu năng lượng nhiều lớp phát sáng ở tâm.
class Orb extends Node2D:
	var color := Color.WHITE:
		set(v):
			color = v
			queue_redraw()
	var radius := 0.0:
		set(v):
			radius = v
			queue_redraw()

	func _draw() -> void:
		if radius <= 0.5:
			return
		for i in 6:
			var f := float(i) / 5.0
			draw_circle(Vector2.ZERO, radius * (1.0 - f * 0.7), Color(color, 0.08 + 0.12 * f))
		draw_circle(Vector2.ZERO, radius * 0.32, Color(1, 1, 1, 0.95))


## Chùm tia sáng xoay chậm (điều khiển độ hiện bằng modulate.a).
class LightRays extends Node2D:
	var color := Color.WHITE:
		set(v):
			color = v
			queue_redraw()
	var count := 14
	var length := 760.0

	func _process(delta: float) -> void:
		rotation += delta * 0.35

	func _draw() -> void:
		for i in count:
			var a := float(i) * TAU / float(count)
			var w := TAU / float(count) * (0.30 if i % 2 == 0 else 0.16)
			draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a - w) * length, Vector2.from_angle(a + w) * length]), Color(color, 0.24))


## Vòng sóng xung kích lan ra rồi mờ dần.
class Shockwave extends Node2D:
	var color := Color.WHITE
	var width := 6.0
	var radius := 0.0:
		set(v):
			radius = v
			queue_redraw()

	func _draw() -> void:
		if radius > 0.5:
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 72, color, width, true)

	func fire(at: Vector2, to_radius: float, dur: float, p_color: Color, p_width := 6.0) -> void:
		position = at
		color = p_color
		width = p_width
		radius = 0.0
		modulate.a = 1.0
		var tw := create_tween().set_parallel(true)
		tw.tween_property(self, "radius", to_radius, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(self, "modulate:a", 0.0, dur)


## Hạt: burst = nổ tỏa ra (rơi nhẹ theo trọng lực); converge = hút từ vòng ngoài vào tâm.
class Sparks extends Node2D:
	var _p: Array = []

	func burst(origin: Vector2, count: int, speed: float, color: Color, life := 0.9, gravity := 140.0) -> void:
		for i in count:
			var v := Vector2.from_angle(randf() * TAU) * speed * randf_range(0.25, 1.0)
			_p.append({"p": origin, "v": v, "t": 0.0, "life": life * randf_range(0.6, 1.2), "g": gravity, "s": randf_range(1.2, 3.2), "c": color.lerp(Color.WHITE, randf() * 0.5)})

	func converge(center: Vector2, ring_radius: float, color: Color, life := 0.7) -> void:
		var start := center + Vector2.from_angle(randf() * TAU) * ring_radius * randf_range(0.7, 1.3)
		_p.append({"p": start, "v": (center - start) / life, "t": 0.0, "life": life, "g": 0.0, "s": randf_range(1.2, 2.6), "c": color})

	func _process(delta: float) -> void:
		var i := _p.size() - 1
		while i >= 0:
			var q: Dictionary = _p[i]
			q["t"] = float(q["t"]) + delta
			if float(q["t"]) >= float(q["life"]):
				_p.remove_at(i)
			else:
				var v: Vector2 = q["v"]
				v.y += float(q["g"]) * delta
				q["v"] = v
				q["p"] = (q["p"] as Vector2) + v * delta
			i -= 1
		queue_redraw()

	func _draw() -> void:
		for q in _p:
			var f := 1.0 - float(q["t"]) / float(q["life"])
			var c: Color = q["c"]
			draw_circle(q["p"], float(q["s"]) * (0.4 + 0.6 * f), Color(c, f))
