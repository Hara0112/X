class_name HeroData
## Dữ liệu 3 nhân vật. "anims" là danh sách khung hình để màn Loading tải trước (để trống cho tới khi có sprite).
## Kỹ năng chủ động: đã gỡ toàn bộ (08/12/2026), sẽ thiết kế lại ở Phase 3. "skills" để trống có chủ ý.
const ORDER := ["assassin", "mage", "archer"]
const HEROES := {
	"assassin": {
		"class": "Sát thủ", "name": "Luneth", "title": "Vũ Công Gió Tinh Tú",
		"role": "Song dao găm · Cận chiến · Combo",
		"color": Color("5be0c4"), "icon": "res://assets/ui/class_assassin.png",
		"scene": "res://luneth/scenes/luneth.tscn", "available": true, "anims": {},
		"desc": "Chiến binh song dao găm cực nhanh, điều khiển nhịp độ trận đấu bằng gió và năng lượng tinh tú. Mong manh nhưng sát thương cao nếu giữ được combo.",
		"stats": {"Sát thương": 4, "Cơ động": 5, "Phòng thủ": 1, "Độ khó": 5},
		"basic": "Chuỗi song dao 4 đòn: Fang Slash, Zephyr Cross, Twin Crescent, Astral Break.",
		"skills": [],
	},
	"mage": {
		"class": "Pháp sư", "name": "Seraphyne", "title": "Pháp Sư Nguyệt Tinh",
		"role": "Phép thuật · Tầm xa · Diện rộng",
		"color": Color("b08cff"), "icon": "res://assets/ui/class_mage.png",
		"scene": "res://characters/seraphyne/Seraphyne.tscn", "available": true, "anims": {},
		"desc": "Pháp sư điều khiển sương giá, thiên thạch và sét tinh tú từ xa. Sát thương diện rộng lớn nhưng cần giữ khoảng cách.",
		"stats": {"Sát thương": 5, "Cơ động": 2, "Phòng thủ": 2, "Độ khó": 3},
		"basic": "Astral Bolt: đạn phép tự ngắm và tự bẻ lái về kẻ địch gần nhất, hồi một ít mana khi trúng.",
		"skills": [],
	},
	"archer": {
		"class": "Xạ thủ", "name": "Kaelen", "title": "Xạ Thủ Gió Rừng",
		"role": "Súng bắn tỉa · Tầm xa · Cơ động",
		"color": Color("e8cf6a"), "icon": "res://assets/ui/class_archer.png",
		"scene": "res://characters/kaelen/Kaelen.tscn", "available": true, "anims": {},
		"desc": "Xạ thủ bắn tỉa chính xác, vừa di chuyển vừa bắn. Kiểm soát chiến trường bằng bẫy và loạt đạn.",
		"stats": {"Sát thương": 4, "Cơ động": 4, "Phòng thủ": 2, "Độ khó": 3},
		"basic": "Quick Shot: đạn tự ngắm và tự bẻ lái về kẻ địch gần nhất, vừa đi vừa bắn.",
		"skills": [],
	},
}
