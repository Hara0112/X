extends RefCounted
## Kiểm thử RngService: tính tái lập, trọng số, xác suất hiếm, seed dẫn xuất.


func run(t) -> void:
	# 1) Cùng seed => cùng chuỗi
	var a := RngService.new(12345)
	var b := RngService.new(12345)
	var same := true
	for i in 200:
		if a.range_int(0, 1000000) != b.range_int(0, 1000000):
			same = false
	t.check(same, "cùng seed cho cùng chuỗi số nguyên")

	var c := RngService.new(12346)
	var d := RngService.new(12345)
	var diff := false
	for i in 50:
		if c.range_int(0, 1000000) != d.range_int(0, 1000000):
			diff = true
	t.check(diff, "khác seed cho chuỗi khác")

	# 2) Chọn theo trọng số 70/30 (100k lần, sai số cho phép ~7 sigma = 1000)
	var r := RngService.new(777)
	var entries := [{"id": "A", "weight": 70.0}, {"id": "B", "weight": 30.0}, {"id": "Z", "weight": 0.0}]
	var count_a := 0
	var count_z := 0
	for i in 100000:
		var e: Dictionary = r.weighted_pick(entries)
		if e["id"] == "A":
			count_a += 1
		elif e["id"] == "Z":
			count_z += 1
	t.check(abs(count_a - 70000) <= 1000, "weighted_pick 70/30 (A=%d, mong đợi ~70000)" % count_a)
	t.check(count_z == 0, "trọng số 0 không bao giờ được chọn")

	# 3) Xác suất hiếm 0,1% (500k lần: mong đợi 500, sigma ~22, cho phép +-140)
	var r2 := RngService.new(2026)
	var hits := 0
	for i in 500000:
		if r2.chance(0.1):
			hits += 1
	t.check(abs(hits - 500) <= 140, "chance(0.1%%) trúng %d/500000 (mong đợi ~500)" % hits)

	# 4) Biên của chance()
	var r3 := RngService.new(1)
	t.check(not r3.chance(0.0) and not r3.chance(-5.0), "chance(<=0) luôn false")
	t.check(r3.chance(100.0) and r3.chance(250.0), "chance(>=100) luôn true")

	# 5) Danh sách rỗng / toàn 0
	t.check(r3.weighted_pick([]) == null, "weighted_pick danh sách rỗng trả null")
	t.check(r3.weighted_pick([{"weight": 0}]) == null, "weighted_pick toàn trọng số 0 trả null")

	# 6) derive_seed ổn định và phân biệt
	var s1 := RngService.derive_seed(99, 3, 4)
	var s2 := RngService.derive_seed(99, 3, 4)
	var s3 := RngService.derive_seed(99, 4, 3)
	t.check(s1 == s2, "derive_seed lặp lại được")
	t.check(s1 != s3, "derive_seed phân biệt (a,b) khác nhau")
	t.check(s1 > 0, "derive_seed luôn dương")
