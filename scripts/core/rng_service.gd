class_name RngService
extends RefCounted
## Bộ sinh ngẫu nhiên có seed, dùng chung cho loot / affix / world generation.
## - Cùng seed => cùng chuỗi kết quả (để debug và test).
## - Xác suất tính theo PHẦN TRĂM (0.01 nghĩa là 0,01%).
## - Mọi cấu hình xác suất nằm trong data/*.json, KHÔNG viết cứng trong script.

var seed_value: int = 0
var _rng := RandomNumberGenerator.new()


func _init(p_seed: int = 0) -> void:
	if p_seed == 0:
		_rng.randomize()
		seed_value = _rng.seed
	else:
		seed_value = p_seed
		_rng.seed = p_seed


## true với xác suất percent (%). percent <= 0 luôn false, >= 100 luôn true.
func chance(percent: float) -> bool:
	if percent <= 0.0:
		return false
	if percent >= 100.0:
		return true
	return _rng.randf() * 100.0 < percent


func randf_unit() -> float:
	return _rng.randf()


func range_int(from: int, to: int) -> int:
	return _rng.randi_range(from, to)


func range_float(from: float, to: float) -> float:
	return _rng.randf_range(from, to)


## Chọn 1 phần tử theo trọng số. entries là Array<Dictionary>, mỗi phần tử có khoá weight_key.
## Trọng số <= 0 bị bỏ qua. Trả về null nếu không có phần tử hợp lệ.
func weighted_pick(entries: Array, weight_key: String = "weight") -> Variant:
	var total := 0.0
	for e in entries:
		var w := float(e.get(weight_key, 0.0))
		if w > 0.0:
			total += w
	if total <= 0.0:
		return null
	var roll := _rng.randf() * total
	var last: Variant = null
	for e in entries:
		var w := float(e.get(weight_key, 0.0))
		if w <= 0.0:
			continue
		last = e
		if roll < w:
			return e
		roll -= w
	return last  # phòng sai số số thực


## Seed dẫn xuất ổn định từ (base, a, b), dùng cho chunk thế giới / tầng tháp.
## Chỉ dùng phép số nguyên 64-bit nên cho kết quả giống nhau trên mọi nền tảng.
static func derive_seed(base: int, a: int, b: int = 0) -> int:
	var h: int = base
	h = (h ^ (a * 0x9E3779B1)) * 0x85EBCA6B
	h = h ^ (h >> 15)
	h = (h ^ (b * 0xC2B2AE35)) * 0x27D4EB2F
	h = h ^ (h >> 13)
	h = h & 0x7FFFFFFFFFFFFFFF
	if h == 0:
		h = 1  # 0 nghĩa là "random" trong _init
	return h
