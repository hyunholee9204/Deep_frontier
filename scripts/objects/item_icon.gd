# 아이템 그림 그리기 도우미 (단축키 칸, 인벤토리, 제작창, 캐릭터 손, 광산 블록이 같은 색을 쓰도록 한 곳에서 관리)
class_name ItemIcon

## 블록 아이템 색: [바탕색, 광물 반점색(없으면 null)]
const BLOCK_COLORS := {
	"흙": [Color(0.48, 0.32, 0.19), null],
	"돌": [Color(0.45, 0.45, 0.48), null],
	"석탄": [Color(0.45, 0.45, 0.48), Color(0.1, 0.1, 0.1)],
	"철광석": [Color(0.45, 0.45, 0.48), Color(0.85, 0.6, 0.45)],
	"금광석": [Color(0.45, 0.45, 0.48), Color(1.0, 0.85, 0.2)],
	"구리광석": [Color(0.45, 0.45, 0.48), Color(0.3, 0.78, 0.6)],
	"자수정": [Color(0.45, 0.45, 0.48), Color(0.72, 0.42, 1.0)],
	"다이아몬드": [Color(0.45, 0.45, 0.48), Color(0.55, 0.95, 1.0)],
	"기반암": [Color(0.15, 0.15, 0.17), null],
	"보물상자": [Color(0.55, 0.33, 0.15), Color(1, 0.8, 0.28)],
}
## 주괴 색
const INGOT_COLORS := {"철 주괴": Color(0.82, 0.84, 0.88), "금 주괴": Color(1.0, 0.8, 0.22), "구리 주괴": Color(0.88, 0.52, 0.3)}


## 광산에 놓을 수 있는 블록인지
static func is_block(item: String) -> bool:
	return BLOCK_COLORS.has(item) and item != "기반암" and item != "보물상자"


static func base_color(item: String) -> Color:
	return BLOCK_COLORS[item][0]


## 광물 반점 색 (없으면 null)
static func spot_color(item: String) -> Variant:
	return BLOCK_COLORS[item][1]


## 파편 등에 쓸 대표 색 (광물이면 반점 색)
static func main_color(item: String) -> Color:
	var spot: Variant = spot_color(item)
	return spot if spot != null else base_color(item)


## rect 안에 아이템 그림을 그림 (canvas의 _draw 안에서 호출). ref = 재료 이름 또는 장비 참조("#3")
static func draw(canvas: CanvasItem, rect: Rect2, ref: String) -> void:
	if ref == "":
		return
	if Game.is_equipment_ref(ref):
		var e := Game.get_equipment(ref)
		if not e.is_empty():
			draw_equipment(canvas, rect, e["type"], e["tier"])
	else:
		draw_material(canvas, rect, ref)


static func draw_material(c: CanvasItem, r: Rect2, item: String) -> void:
	if item == "보물상자":
		_draw_chest_icon(c, r)
		return
	if item == "자수정" or item == "다이아몬드":          # 보석은 반짝이는 보석 모양
		_draw_gem(c, r, spot_color(item))
		return
	if item == "용광로":
		_draw_furnace(c, r)
		return
	if _draw_special(c, r, item):
		return
	var build_id := BuildBlocks.id_of(item)
	if build_id >= 0 and not BLOCK_COLORS.has(item):
		c.draw_texture_rect_region(BuildBlocks.texture(), r, BuildBlocks.region(build_id))
	elif BLOCK_COLORS.has(item):
		_draw_block(c, r, item)
	elif item == "나무":
		_draw_wood(c, r)
	elif item == "약초":
		_draw_herb(c, r)
	elif item == "막대기":
		_draw_stick(c, r)
	elif item == "사다리":
		_draw_ladder(c, r)
	elif item == "횃불":
		_draw_torch(c, r)
	elif item == "나무 판재":
		_draw_plank(c, r)
	elif item == "단단한 돌":
		_draw_hard_stone(c, r)
	elif item == "구리 판금":
		_draw_plate(c, r, INGOT_COLORS["구리 주괴"])
	elif item == "철 판금":
		_draw_plate(c, r, INGOT_COLORS["철 주괴"])
	elif item == "금 판금":
		_draw_plate(c, r, INGOT_COLORS["금 주괴"])
	elif item == "다이아 판금":
		_draw_plate(c, r, Color(0.55, 0.95, 1.0))
	elif item == "회복 물약":
		_draw_potion(c, r, false)
	elif item == "큰 회복 물약":
		_draw_potion(c, r, true)
	elif INGOT_COLORS.has(item):
		_draw_ingot(c, r, INGOT_COLORS[item])


static func draw_equipment(c: CanvasItem, r: Rect2, type: String, tier: String) -> void:
	var color := Items.tier_color(tier)
	match type:
		"pickaxe":
			_draw_pickaxe(c, r, color)
		"sword":
			_draw_sword(c, r, color)
		"helmet":
			_draw_helmet(c, r, color)
		"chest":
			_draw_chest(c, r, color)
		"legs":
			_draw_legs(c, r, color)
		"boots":
			_draw_boots(c, r, color)


# ---------- 그림들 (16x16 격자 기준으로 그린 뒤 rect 크기에 맞춤) ----------

static func _p(r: Rect2, x: float, y: float) -> Vector2:
	return r.position + Vector2(x, y) * (r.size.x / 16.0)


static func _box(c: CanvasItem, r: Rect2, x: float, y: float, w: float, h: float, color: Color) -> void:
	var s := r.size.x / 16.0
	c.draw_rect(Rect2(_p(r, x, y), Vector2(w, h) * s), color)


static func _draw_block(c: CanvasItem, r: Rect2, item: String) -> void:
	var base := base_color(item)
	c.draw_rect(r, base)
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.13)), base.lightened(0.15))
	c.draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.87), Vector2(r.size.x, r.size.y * 0.13)), base.darkened(0.3))
	var spot: Variant = spot_color(item)
	if spot != null:
		var dot := r.size * 0.22
		for p in [Vector2(0.16, 0.2), Vector2(0.58, 0.3), Vector2(0.3, 0.6)]:
			c.draw_rect(Rect2(r.position + r.size * p, dot), spot)


static func _draw_wood(c: CanvasItem, r: Rect2) -> void:
	var bark := Color(0.45, 0.3, 0.16)
	_box(c, r, 1, 4, 14, 8, bark)
	_box(c, r, 1, 4, 14, 1.5, bark.lightened(0.15))
	_box(c, r, 4, 7, 8, 1, bark.darkened(0.25))
	_box(c, r, 12, 4, 3, 8, Color(0.82, 0.66, 0.42))       # 나이테 단면
	_box(c, r, 13, 6.5, 1, 3, Color(0.6, 0.45, 0.26))


static func _draw_ingot(c: CanvasItem, r: Rect2, color: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([_p(r, 3, 6), _p(r, 13, 6), _p(r, 15, 12), _p(r, 1, 12)]), color)
	c.draw_colored_polygon(PackedVector2Array([_p(r, 3, 6), _p(r, 13, 6), _p(r, 12, 8), _p(r, 4, 8)]), color.lightened(0.3))
	_box(c, r, 1, 11, 14, 1, color.darkened(0.3))


static func _draw_pickaxe(c: CanvasItem, r: Rect2, head: Color) -> void:
	var s := r.size.x / 16.0
	c.draw_line(_p(r, 2.5, 14), _p(r, 11, 5), Color(0.55, 0.36, 0.2), 2.4 * s)
	c.draw_polyline(PackedVector2Array([_p(r, 3.5, 3.5), _p(r, 7.5, 1.5), _p(r, 11.5, 2.5), _p(r, 14, 5.5), _p(r, 14.5, 10)]),
		head, 2.6 * s)


static func _draw_sword(c: CanvasItem, r: Rect2, blade: Color) -> void:
	var s := r.size.x / 16.0
	c.draw_colored_polygon(PackedVector2Array([_p(r, 5.5, 9), _p(r, 13, 1.5), _p(r, 14.5, 3), _p(r, 7, 10.5)]), blade)
	c.draw_line(_p(r, 6.5, 9.2), _p(r, 13.5, 2.2), blade.lightened(0.35), 0.8 * s)
	c.draw_line(_p(r, 3.5, 7.5), _p(r, 8.5, 12.5), blade.darkened(0.35), 1.8 * s)      # 손잡이 막이
	c.draw_line(_p(r, 2, 14), _p(r, 6, 10), Color(0.5, 0.32, 0.18), 2.2 * s)             # 손잡이
	_box(c, r, 1.2, 13.4, 1.8, 1.8, blade.darkened(0.2))


static func _draw_torch(c: CanvasItem, r: Rect2) -> void:
	_box(c, r, 7, 7, 2.4, 8, Color(0.5, 0.33, 0.18))
	_box(c, r, 6, 6, 4.4, 2, Color(0.28, 0.28, 0.3))
	c.draw_colored_polygon(PackedVector2Array([_p(r, 5, 6), _p(r, 8.2, 0.5), _p(r, 11.2, 6)]), Color(1, 0.55, 0.15))
	c.draw_colored_polygon(PackedVector2Array([_p(r, 6.8, 6), _p(r, 8.2, 2.8), _p(r, 9.6, 6)]), Color(1, 0.92, 0.55))


static func _draw_gem(c: CanvasItem, r: Rect2, color: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([_p(r, 3, 6), _p(r, 6, 2.5), _p(r, 10, 2.5), _p(r, 13, 6), _p(r, 8, 14)]), color)
	c.draw_colored_polygon(PackedVector2Array([_p(r, 3, 6), _p(r, 13, 6), _p(r, 8, 14)]), color.darkened(0.2))
	c.draw_colored_polygon(PackedVector2Array([_p(r, 6, 2.5), _p(r, 8, 6), _p(r, 3, 6)]), color.lightened(0.3))
	c.draw_colored_polygon(PackedVector2Array([_p(r, 8, 6), _p(r, 10, 2.5), _p(r, 13, 6)]), color.lightened(0.1))
	_box(c, r, 5.5, 4, 1.2, 1.2, Color(1, 1, 1, 0.9))


# 보물상자: 나무 상자 + 금테 + 자물쇠 (둥근 뚜껑)
static func _draw_chest_icon(c: CanvasItem, r: Rect2) -> void:
	var wood := Color(0.6, 0.36, 0.16)
	var gold := Color(1, 0.8, 0.28)
	c.draw_colored_polygon(PackedVector2Array([_p(r, 2, 7), _p(r, 3, 4), _p(r, 6, 2.5), _p(r, 10, 2.5), _p(r, 13, 4), _p(r, 14, 7)]), wood.darkened(0.12))
	_box(c, r, 2, 7, 12, 7, wood)
	_box(c, r, 2, 13, 12, 1, wood.darkened(0.4))
	_box(c, r, 2, 7, 12, 1, wood.darkened(0.35))                 # 뚜껑 이음새
	_box(c, r, 4, 2.6, 1.4, 11.4, gold.darkened(0.1))            # 금테
	_box(c, r, 10.6, 2.6, 1.4, 11.4, gold.darkened(0.1))
	_box(c, r, 6.8, 6.5, 2.4, 3, gold)                          # 자물쇠
	_box(c, r, 7.6, 7.8, 0.8, 1, Color(0.3, 0.2, 0.1))
	_box(c, r, 5, 3.5, 1.5, 1, Color(1, 1, 0.85))                # 반짝임


static func _draw_ladder(c: CanvasItem, r: Rect2) -> void:
	var wood := Color(0.62, 0.42, 0.22)
	_box(c, r, 3, 1, 2, 14, wood.darkened(0.15))
	_box(c, r, 11, 1, 2, 14, wood.darkened(0.15))
	_box(c, r, 3, 1, 1, 14, wood.lightened(0.12))
	_box(c, r, 11, 1, 1, 14, wood.lightened(0.12))
	for y in [3.0, 7.0, 11.0]:
		_box(c, r, 5, y, 6, 1.6, wood)
		_box(c, r, 5, y + 1.6, 6, 0.5, wood.darkened(0.35))


static func _draw_stick(c: CanvasItem, r: Rect2) -> void:
	var s := r.size.x / 16.0
	c.draw_line(_p(r, 3, 13), _p(r, 13, 3), Color(0.42, 0.27, 0.14), 2.6 * s)
	c.draw_line(_p(r, 3.5, 12), _p(r, 12.5, 3), Color(0.62, 0.44, 0.26), 1.0 * s)


static func _draw_plank(c: CanvasItem, r: Rect2) -> void:
	var wood := Color(0.72, 0.52, 0.3)
	_box(c, r, 1, 4, 14, 8, wood)
	_box(c, r, 1, 4, 14, 1, wood.lightened(0.2))
	_box(c, r, 1, 7.6, 14, 0.7, wood.darkened(0.3))
	_box(c, r, 1, 11, 14, 1, wood.darkened(0.35))
	_box(c, r, 5, 5, 0.7, 2.6, wood.darkened(0.25))
	_box(c, r, 10, 8.4, 0.7, 2.6, wood.darkened(0.25))


static func _draw_hard_stone(c: CanvasItem, r: Rect2) -> void:
	var stone := Color(0.56, 0.56, 0.6)
	_box(c, r, 1.5, 1.5, 13, 13, stone)
	_box(c, r, 1.5, 1.5, 13, 1.5, stone.lightened(0.2))
	_box(c, r, 1.5, 13, 13, 1.5, stone.darkened(0.35))
	_box(c, r, 1.5, 7.5, 13, 0.8, stone.darkened(0.25))
	_box(c, r, 7.6, 1.5, 0.8, 6, stone.darkened(0.25))
	_box(c, r, 4.5, 8.3, 0.8, 4.7, stone.darkened(0.25))
	_box(c, r, 11, 8.3, 0.8, 4.7, stone.darkened(0.25))


static func _draw_plate(c: CanvasItem, r: Rect2, color: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([_p(r, 2, 5), _p(r, 14, 3), _p(r, 14, 11), _p(r, 2, 13)]), color)
	c.draw_colored_polygon(PackedVector2Array([_p(r, 2, 5), _p(r, 14, 3), _p(r, 14, 4.5), _p(r, 2, 6.5)]), color.lightened(0.35))
	c.draw_line(_p(r, 2, 13), _p(r, 14, 11), color.darkened(0.35), r.size.x / 16.0)
	for p in [Vector2(4, 7), Vector2(12, 5.5), Vector2(4, 11), Vector2(12, 9.5)]:
		_box(c, r, p.x - 0.5, p.y - 0.5, 1, 1, color.darkened(0.4))


static func _draw_herb(c: CanvasItem, r: Rect2) -> void:
	var leaf := Color(0.35, 0.75, 0.3)
	var s := r.size.x / 16.0
	c.draw_line(_p(r, 8, 15), _p(r, 8, 5), Color(0.3, 0.55, 0.2), 1.2 * s)
	for p in [[Vector2(8, 11), Vector2(3, 8)], [Vector2(8, 9), Vector2(13, 6)], [Vector2(8, 6), Vector2(5, 2)], [Vector2(8, 7), Vector2(11.5, 2.5)]]:
		var a: Vector2 = p[0]
		var b: Vector2 = p[1]
		var mid := (a + b) / 2.0
		var n := (b - a).orthogonal().normalized() * 1.6
		c.draw_colored_polygon(PackedVector2Array([_p(r, a.x, a.y), _p(r, mid.x + n.x, mid.y + n.y), _p(r, b.x, b.y), _p(r, mid.x - n.x, mid.y - n.y)]), leaf)
	c.draw_circle(_p(r, 8, 4.5), 1.3 * s, Color(1, 0.85, 0.4))


static func _draw_potion(c: CanvasItem, r: Rect2, big: bool) -> void:
	var liquid := Color(0.95, 0.22, 0.28) if not big else Color(1.0, 0.35, 0.55)
	var glass := Color(0.85, 0.92, 1.0, 0.55)
	var w := 11.0 if big else 9.0
	var x0 := 8.0 - w / 2.0
	_box(c, r, 6.5, 1.5, 3, 2, Color(0.6, 0.4, 0.22) if not big else Color(1, 0.8, 0.25))   # 마개
	_box(c, r, 6.8, 3.5, 2.4, 2.5, glass)                                                  # 병목
	c.draw_circle(_p(r, 8, 10.5), w / 2.0 * r.size.x / 16.0, glass)
	c.draw_circle(_p(r, 8, 10.8), (w / 2.0 - 0.9) * r.size.x / 16.0, liquid)
	_box(c, r, x0 + 1.5, 8, 1.4, 2.4, Color(1, 1, 1, 0.75))                               # 반짝임


static func _draw_helmet(c: CanvasItem, r: Rect2, color: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([
		_p(r, 2, 12), _p(r, 2, 7), _p(r, 4, 4), _p(r, 8, 3), _p(r, 12, 4), _p(r, 14, 7), _p(r, 14, 12),
		_p(r, 11, 12), _p(r, 11, 9), _p(r, 5, 9), _p(r, 5, 12)]), color)
	_box(c, r, 5, 4, 3, 2, color.lightened(0.3))
	_box(c, r, 2, 11, 3, 1, color.darkened(0.3))
	_box(c, r, 11, 11, 3, 1, color.darkened(0.3))


static func _draw_chest(c: CanvasItem, r: Rect2, color: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([
		_p(r, 1, 4), _p(r, 5, 2), _p(r, 11, 2), _p(r, 15, 4), _p(r, 14, 8), _p(r, 12, 7),
		_p(r, 12, 14), _p(r, 4, 14), _p(r, 4, 7), _p(r, 2, 8)]), color)
	_box(c, r, 6, 2, 4, 2, color.darkened(0.35))           # 목
	_box(c, r, 7.5, 5, 1, 8, color.darkened(0.2))
	_box(c, r, 4, 13, 8, 1, color.darkened(0.3))


static func _draw_legs(c: CanvasItem, r: Rect2, color: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([
		_p(r, 3, 2), _p(r, 13, 2), _p(r, 13, 14), _p(r, 9.5, 14), _p(r, 8, 6), _p(r, 6.5, 14), _p(r, 3, 14)]), color)
	_box(c, r, 3, 2, 10, 2, color.darkened(0.3))           # 허리띠


static func _draw_boots(c: CanvasItem, r: Rect2, color: Color) -> void:
	_box(c, r, 2, 6, 4, 6, color)
	_box(c, r, 2, 11, 6, 3, color.darkened(0.15))
	_box(c, r, 9, 6, 4, 6, color)
	_box(c, r, 9, 11, 6, 3, color.darkened(0.15))
	_box(c, r, 2, 6, 4, 1, color.lightened(0.25))
	_box(c, r, 9, 6, 4, 1, color.lightened(0.25))


static func _draw_furnace(c: CanvasItem, r: Rect2) -> void:
	var stone := Color(0.52, 0.5, 0.49)
	_box(c, r, 10, 1, 3, 4, stone.darkened(0.3))                         # 굴뚝
	c.draw_colored_polygon(PackedVector2Array([_p(r, 1, 15), _p(r, 1.5, 7), _p(r, 4, 4), _p(r, 12, 4), _p(r, 14.5, 7), _p(r, 15, 15)]), stone)
	_box(c, r, 1, 9, 14, 0.8, stone.darkened(0.2))
	_box(c, r, 1, 12, 14, 0.8, stone.darkened(0.2))
	_box(c, r, 5, 9, 6, 6, Color(0.1, 0.07, 0.06))                        # 입구
	_box(c, r, 6, 12, 4, 3, Color(1, 0.6, 0.2))                           # 불
	_box(c, r, 7, 11, 2, 2, Color(1, 0.9, 0.5))


# 햇살 마을 특수 재료 · 수리 재료 그림 (그렸으면 true)
static func _draw_special(c: CanvasItem, r: Rect2, item: String) -> bool:
	match item:
		"괴물 뼈":
			var bone := Color(0.93, 0.9, 0.8)
			c.draw_line(_p(r, 4, 12), _p(r, 12, 4), bone, r.size.x * 0.14)
			for e in [Vector2(3, 11), Vector2(5, 13.5), Vector2(11, 2.5), Vector2(13.5, 5)]:
				c.draw_circle(_p(r, e.x, e.y), r.size.x * 0.12, bone)
			c.draw_line(_p(r, 6, 11), _p(r, 11, 6), bone.darkened(0.2), r.size.x * 0.04)
		"마력 결정":
			var m := Color(0.45, 0.7, 1.0)
			c.draw_circle(_p(r, 8, 8), r.size.x * 0.42, Color(m, 0.18))
			c.draw_colored_polygon(PackedVector2Array([_p(r, 8, 1.5), _p(r, 12.5, 7), _p(r, 8, 14.5), _p(r, 3.5, 7)]), m)
			c.draw_colored_polygon(PackedVector2Array([_p(r, 8, 1.5), _p(r, 8, 14.5), _p(r, 3.5, 7)]), m.lightened(0.35))
			_box(c, r, 6.5, 4.5, 1.2, 1.2, Color(1, 1, 1, 0.9))
		"고대 부품":
			var brass := Color(0.75, 0.6, 0.3)
			c.draw_circle(_p(r, 8, 8), r.size.x * 0.36, brass.darkened(0.3))
			c.draw_circle(_p(r, 8, 8), r.size.x * 0.3, brass)
			c.draw_circle(_p(r, 8, 8), r.size.x * 0.12, Color(0.3, 0.85, 0.65))
			for i in 6:
				var a := i * TAU / 6.0
				c.draw_line(_p(r, 8, 8) + Vector2.from_angle(a) * r.size.x * 0.32, _p(r, 8, 8) + Vector2.from_angle(a) * r.size.x * 0.44, brass.darkened(0.3), r.size.x * 0.1)
		"튼튼한 목재":
			var wood := Color(0.62, 0.42, 0.22)
			_box(c, r, 1, 5, 14, 3, wood)
			_box(c, r, 1, 9, 14, 3, wood.darkened(0.1))
			_box(c, r, 1, 5, 14, 0.8, wood.lightened(0.2))
			for x in [4.0, 11.0]:
				_box(c, r, x, 4, 1.6, 9, Color(0.6, 0.62, 0.66))
				_box(c, r, x + 0.4, 6, 0.8, 0.8, Color(0.3, 0.3, 0.32))
		"보강 석재":
			var stone := Color(0.62, 0.6, 0.6)
			_box(c, r, 1.5, 3, 13, 10, stone)
			_box(c, r, 1.5, 3, 13, 1.2, stone.lightened(0.2))
			_box(c, r, 1.5, 8, 13, 0.8, Color(0.93, 0.9, 0.8))
			_box(c, r, 8, 3, 0.8, 5, stone.darkened(0.35))
			_box(c, r, 5, 8.8, 0.8, 4.2, stone.darkened(0.35))
		"청동 톱니":
			var bronze := Color(0.85, 0.55, 0.28)
			for i in 8:
				var a := i * TAU / 8.0
				c.draw_line(_p(r, 8, 8), _p(r, 8, 8) + Vector2.from_angle(a) * r.size.x * 0.46, bronze.darkened(0.15), r.size.x * 0.16)
			c.draw_circle(_p(r, 8, 8), r.size.x * 0.34, bronze)
			c.draw_circle(_p(r, 8, 8), r.size.x * 0.13, Color(0.25, 0.15, 0.08))
			c.draw_arc(_p(r, 8, 8), r.size.x * 0.25, PI * 1.1, PI * 1.6, 6, bronze.lightened(0.35), r.size.x * 0.06)
		"수정 유리":
			var frame := Color(0.45, 0.35, 0.25)
			_box(c, r, 2, 2, 12, 12, frame)
			_box(c, r, 3, 3, 4.6, 4.6, Color(0.75, 0.5, 1.0))
			_box(c, r, 8.4, 3, 4.6, 4.6, Color(0.5, 0.85, 1.0))
			_box(c, r, 3, 8.4, 4.6, 4.6, Color(1.0, 0.8, 0.4))
			_box(c, r, 8.4, 8.4, 4.6, 4.6, Color(0.6, 1.0, 0.7))
			_box(c, r, 3.5, 3.5, 1.5, 1.5, Color(1, 1, 1, 0.7))
		"마력 전지":
			var body := Color(0.3, 0.32, 0.4)
			_box(c, r, 4, 3, 8, 11, body)
			_box(c, r, 6, 1.5, 4, 1.5, Color(0.8, 0.7, 0.35))
			_box(c, r, 5, 5, 6, 7, Color(0.4, 0.75, 1.0))
			_box(c, r, 5, 5, 6, 1.5, Color(0.75, 0.92, 1.0))
			c.draw_colored_polygon(PackedVector2Array([_p(r, 8.6, 5.5), _p(r, 6.6, 9), _p(r, 8, 9), _p(r, 7.4, 11.5), _p(r, 9.6, 8), _p(r, 8.2, 8)]), Color(1, 0.95, 0.5))
		"강철 뼈대":
			var steel := Color(0.62, 0.66, 0.72)
			for x in [3.0, 11.0]:
				_box(c, r, x, 2, 2, 12, steel)
			for y in [3.0, 8.0, 12.0]:
				_box(c, r, 3, y, 10, 1.6, steel.darkened(0.15))
			c.draw_line(_p(r, 4, 4), _p(r, 12, 12), steel.lightened(0.2), r.size.x * 0.07)
			c.draw_line(_p(r, 12, 4), _p(r, 4, 12), steel.darkened(0.25), r.size.x * 0.07)
		"빛나는 전구":
			c.draw_circle(_p(r, 8, 6.5), r.size.x * 0.44, Color(1, 0.9, 0.4, 0.2))
			c.draw_circle(_p(r, 8, 6.5), r.size.x * 0.3, Color(1, 0.95, 0.6))
			c.draw_circle(_p(r, 7, 5.5), r.size.x * 0.1, Color(1, 1, 1, 0.9))
			_box(c, r, 6, 10, 4, 3.5, Color(0.6, 0.62, 0.66))
			_box(c, r, 6, 11, 4, 0.8, Color(0.4, 0.42, 0.46))
			_box(c, r, 7, 13.5, 2, 1, Color(0.3, 0.3, 0.32))
		"망치":
			_box(c, r, 7, 6, 2, 9, Color(0.6, 0.4, 0.22))
			_box(c, r, 3, 2, 10, 4.5, Color(0.6, 0.62, 0.66))
			_box(c, r, 3, 2, 10, 1.2, Color(0.8, 0.82, 0.86))
			_box(c, r, 11, 2, 2, 4.5, Color(0.45, 0.47, 0.5))
		"톱":
			c.draw_colored_polygon(PackedVector2Array([_p(r, 2, 6), _p(r, 13, 4), _p(r, 13, 9), _p(r, 2, 11)]), Color(0.78, 0.8, 0.84))
			for i in 5:
				c.draw_colored_polygon(PackedVector2Array([_p(r, 2.5 + i * 2.2, 11 - i * 0.4), _p(r, 3.6 + i * 2.2, 12.4 - i * 0.4), _p(r, 4.7 + i * 2.2, 10.6 - i * 0.4)]), Color(0.6, 0.62, 0.66))
			_box(c, r, 12, 3, 3, 7, Color(0.7, 0.45, 0.25))
		"렌치":
			var steel := Color(0.65, 0.68, 0.72)
			c.draw_line(_p(r, 4, 12), _p(r, 11, 5), steel, r.size.x * 0.16)
			c.draw_circle(_p(r, 12, 4), r.size.x * 0.2, steel)
			c.draw_circle(_p(r, 13.2, 2.8), r.size.x * 0.09, Color(0, 0, 0, 0))
			_box(c, r, 12.2, 1.6, 2.4, 2.4, Color(0.2, 0.18, 0.16))
			c.draw_circle(_p(r, 3.5, 12.5), r.size.x * 0.13, steel.darkened(0.15))
		"흙손":
			c.draw_colored_polygon(PackedVector2Array([_p(r, 2, 12), _p(r, 9, 5), _p(r, 13, 9), _p(r, 6, 14)]), Color(0.75, 0.77, 0.8))
			c.draw_line(_p(r, 8, 9), _p(r, 11, 3), Color(0.4, 0.42, 0.46), r.size.x * 0.08)
			_box(c, r, 10, 1, 4, 3, Color(0.7, 0.45, 0.25))
		"유리칼":
			_box(c, r, 7, 6, 2.2, 9, Color(0.85, 0.7, 0.3))
			c.draw_colored_polygon(PackedVector2Array([_p(r, 6, 6), _p(r, 10, 6), _p(r, 8, 1.5)]), Color(0.55, 0.95, 1.0))
			_box(c, r, 7.4, 2.8, 0.8, 0.8, Color(1, 1, 1))
		"납땜 인두":
			_box(c, r, 2, 10, 8, 3, Color(0.25, 0.25, 0.3))
			_box(c, r, 10, 10.8, 4, 1.4, Color(0.8, 0.55, 0.3))
			c.draw_circle(_p(r, 14.5, 11.5), r.size.x * 0.08, Color(1, 0.6, 0.2))
			c.draw_line(_p(r, 3, 10), _p(r, 5, 4), Color(0.45, 0.75, 1.0), r.size.x * 0.06)
			c.draw_circle(_p(r, 5, 3.5), r.size.x * 0.1, Color(0.5, 0.8, 1.0))
		"도르래":
			c.draw_circle(_p(r, 8, 6), r.size.x * 0.3, Color(0.85, 0.55, 0.28))
			c.draw_circle(_p(r, 8, 6), r.size.x * 0.12, Color(0.35, 0.22, 0.12))
			_box(c, r, 7.4, 0.5, 1.2, 2, Color(0.5, 0.5, 0.55))
			c.draw_line(_p(r, 3.3, 6), _p(r, 3.3, 14), Color(0.85, 0.78, 0.6), r.size.x * 0.06)
			c.draw_line(_p(r, 12.7, 6), _p(r, 12.7, 12), Color(0.85, 0.78, 0.6), r.size.x * 0.06)
			_box(c, r, 11, 12, 3.4, 3, Color(0.5, 0.5, 0.55))
		_:
			return false
	return true

