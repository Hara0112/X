extends SceneTree
## Chạy:  godot --headless --path . -s tests/run_all.gd
## Thoát với mã 0 nếu tất cả pass, 1 nếu có lỗi.

var passed := 0
var failed := 0
var _current := ""

const SUITES := [
	"res://tests/test_rng.gd",
	"res://tests/test_save.gd",
]


func _initialize() -> void:
	for path in SUITES:
		_current = path.get_file()
		print("== %s" % _current)
		var suite: Object = load(path).new()
		suite.run(self)
	print("\nKẾT QUẢ: %d pass, %d fail" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(cond: bool, message: String) -> void:
	if cond:
		passed += 1
		print("  PASS  %s" % message)
	else:
		failed += 1
		print("  FAIL  [%s] %s" % [_current, message])
