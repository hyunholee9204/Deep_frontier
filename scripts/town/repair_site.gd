# 햇살 마을의 수리할 곳 하나 (분수, 할머니 댁, 풍차, 시계탑, 회전목마, 대관람차, 시장 게시판)
# 부서진 모습 / 고친 모습을 둘 다 코드로 그림. 발끝이 (0, 0)
# 가까이 가면 머리 위에 필요한 재료(가진 수 / 필요 수)가 떠오르고, E를 누르면 수리 창이 열림
class_name RepairSite
extends Interactable

## 곳마다: 막히는 몸 크기, 말풍선 높이
const SHAPES := {
	"fountain": {"body": Vector2(54, 16), "top": 44.0},
	"house": {"body": Vector2(76, 14), "top": 78.0},
	"windmill": {"body": Vector2(30, 10), "top": 104.0},
	"clock": {"body": Vector2(34, 10), "top": 140.0},
	"carousel": {"body": Vector2(92, 18), "top": 92.0},
	"ferris": {"body": Vector2(76, 10), "top": 172.0},
	"market": {"body": Vector2(26, 4), "top": 44.0},
	"bridge": {"body": Vector2(4, 2), "top": 66.0},
	"greenhouse": {"body": Vector2(68, 14), "top": 62.0},
	"stage": {"body": Vector2(76, 14), "top": 70.0},
	"lighthouse": {"body": Vector2(26, 10), "top": 128.0},
}
const NEAR := 110.0            # 이만큼 가까이 오면 필요한 재료를 보여 줌

var site_id := "fountain"
var player_node: Node2D
var _time := 0.0
var _fx := 0.0                 # 고치는 중 연출 (먼지·반짝임)
var _bubble: _Bubble


static func make(id: String, pos: Vector2) -> RepairSite:
	var s := RepairSite.new()
	s.site_id = id
	s.position = pos
	return s


func _ready() -> void:
	super()
	var shape_info: Dictionary = SHAPES[site_id]
	var body_size: Vector2 = shape_info["body"]
	var area := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(120, 70) if site_id == "bridge" else Vector2(body_size.x + 34, 40)      # 다리는 개울 양쪽 둑에서 닿게
	area.shape = rect
	area.position = Vector2(0, -4)
	add_child(area)
	var body := StaticBody2D.new()
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = body_size
	s.shape = r
	s.position = Vector2(0, -body_size.y / 2.0)
	body.add_child(s)
	add_child(body)
	_bubble = _Bubble.new()
	_bubble.site = self
	_bubble.z_index = 30
	add_child(_bubble)
	_update_prompt()


func repaired() -> bool:
	return Game.sunny_repaired(site_id)


func _update_prompt() -> void:
	var info: Dictionary = SunnyData.SITES[site_id]
	prompt = ("%s 둘러보기" % info["name"]) if repaired() else ("%s 수리하기" % info["name"])


func interact(_player: Node2D) -> void:
	if repaired():
		var info: Dictionary = SunnyData.SITES[site_id]
		Game.hud.show_toast(info["done"], Color(0.6, 1, 0.6))
		return
	Game.hud.open_restore(site_id, self)


## 수리 끝: 먼지가 피어오르며 고친 모습으로 바뀜
func play_fixed() -> void:
	_fx = 1.6
	_update_prompt()
	Sound.play("place")
	for i in 3:
		await get_tree().create_timer(0.25).timeout
		Sound.play("hit_stone" if i % 2 == 0 else "place", 0.9 + i * 0.1)
	Sound.play("treasure")


func near_player() -> bool:
	return player_node != null and is_instance_valid(player_node) and player_node.global_position.distance_to(global_position + Vector2(0, -8)) < NEAR


func _process(delta: float) -> void:
	_time += delta
	_fx = maxf(0.0, _fx - delta)
	queue_redraw()
	_bubble.queue_redraw()


func _draw() -> void:
	var fixed := repaired()
	match site_id:
		"fountain":
			_draw_fountain(fixed)
		"house":
			_draw_house(fixed)
		"windmill":
			_draw_windmill(fixed)
		"clock":
			_draw_clock(fixed)
		"carousel":
			_draw_carousel(fixed)
		"ferris":
			_draw_ferris(fixed)
		"market":
			_draw_board(fixed)
		"bridge":
			_draw_bridge(fixed)
		"greenhouse":
			_draw_greenhouse(fixed)
		"stage":
			_draw_stage(fixed)
		"lighthouse":
			_draw_lighthouse(fixed)
	if not fixed and site_id != "bridge":
		_draw_rubble()
	if _fx > 0.0:             # 수리 연출: 먼지 구름 + 반짝임
		var k := 1.0 - _fx / 1.6
		var top: float = SHAPES[site_id]["top"]
		for i in 10:
			var a := i * TAU / 10.0 + k * 2.0
			var p := Vector2(cos(a) * (20.0 + k * 30.0), -top * 0.4 + sin(a) * (10.0 + k * 14.0))
			draw_circle(p, 6.0 * (1.0 - k) + 2.0, Color(0.9, 0.85, 0.75, 0.6 * (1.0 - k)))
		for i in 6:
			var p := Vector2(sin(i * 2.1 + k * 6.0) * 30.0, -top * (0.2 + 0.12 * i))
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), Color(1, 0.95, 0.5, 1.0 - k))


func _shadow(w: float) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, w, Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2.ZERO)


func _ellipse(c: Vector2, r: float, flat: float, color: Color) -> void:
	draw_set_transform(c, 0.0, Vector2(1, flat))
	draw_circle(Vector2.ZERO, r, color)
	draw_set_transform(Vector2.ZERO)


# 부서진 곳 주변 잔해: 돌 조각, 부러진 판자
func _draw_rubble() -> void:
	var w: float = SHAPES[site_id]["body"].x * 0.6 + 8.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(site_id)
	for i in 6:
		var p := Vector2(rng.randf_range(-w, w), rng.randf_range(-2, 8))
		if i % 2 == 0:
			draw_colored_polygon(PackedVector2Array([p, p + Vector2(4, -3), p + Vector2(8, 0), p + Vector2(5, 2)]), Color(0.55, 0.53, 0.5))
		else:
			draw_set_transform(p, rng.randf_range(-0.6, 0.6), Vector2.ONE)
			draw_rect(Rect2(-6, -1.5, 12, 3), Color(0.55, 0.38, 0.22))
			draw_set_transform(Vector2.ZERO)


# ----- 광장 분수 -----
func _draw_fountain(fixed: bool) -> void:
	_shadow(30)
	var stone := Color(0.72, 0.7, 0.68)
	_ellipse(Vector2(0, -4), 28, 0.45, stone.darkened(0.25))
	_ellipse(Vector2(0, -6), 27, 0.45, stone)
	_ellipse(Vector2(0, -6), 22, 0.4, Color(0.35, 0.62, 0.85) if fixed else Color(0.38, 0.34, 0.3))
	if fixed:
		for i in 5:
			var a := _time * 0.8 + i * 1.3
			draw_arc(Vector2(cos(a) * 8.0, -6 + sin(a) * 3.0), 3.0, 0, TAU, 8, Color(1, 1, 1, 0.35), 1.0)
		draw_rect(Rect2(-3, -26, 6, 20), stone.darkened(0.1))
		_ellipse(Vector2(0, -26), 9, 0.4, stone)
		_ellipse(Vector2(0, -26), 7, 0.35, Color(0.4, 0.68, 0.9))
		for i in 8:                         # 물줄기
			var side := -1.0 if i % 2 == 0 else 1.0
			var k := fmod(_time * 1.5 + i * 0.25, 1.0)
			var p := Vector2(side * (3.0 + k * 16.0), -34.0 + k * k * 30.0 - 8.0 * sin(k * PI))
			draw_rect(Rect2(p, Vector2(2, 2)), Color(0.75, 0.9, 1.0, 1.0 - k * 0.6))
		draw_rect(Rect2(-1.5, -38, 3, 12), Color(0.8, 0.93, 1.0, 0.8))
	else:
		draw_line(Vector2(-14, -8), Vector2(-4, -3), Color(0.2, 0.18, 0.16), 1.0)
		draw_line(Vector2(6, -9), Vector2(16, -4), Color(0.2, 0.18, 0.16), 1.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-3, -6), Vector2(-3, -16), Vector2(0, -19), Vector2(3, -14), Vector2(3, -6)]), stone.darkened(0.1))
		draw_set_transform(Vector2(18, 4), 0.5, Vector2(1, 0.5))       # 떨어진 물그릇
		draw_circle(Vector2.ZERO, 8, stone.darkened(0.15))
		draw_set_transform(Vector2.ZERO)


# ----- 할머니 댁 -----
func _draw_house(fixed: bool) -> void:
	_shadow(42)
	var wall := Color(0.95, 0.9, 0.78)
	var roof := Color(0.78, 0.32, 0.28)
	draw_rect(Rect2(-36, -42, 72, 42), wall)
	draw_rect(Rect2(-36, -4, 72, 4), wall.darkened(0.2))
	draw_colored_polygon(PackedVector2Array([Vector2(-42, -40), Vector2(0, -72), Vector2(42, -40)]), roof)
	draw_colored_polygon(PackedVector2Array([Vector2(-42, -40), Vector2(0, -72), Vector2(-4, -40)]), roof.lightened(0.12))
	draw_rect(Rect2(-7, -24, 14, 24), Color(0.5, 0.32, 0.2))           # 문
	draw_circle(Vector2(4, -12), 1.2, Color(1, 0.85, 0.3))
	var lit := Game.darkness("outdoor").a > 0.25 and fixed
	for x in [-28.0, 14.0]:
		draw_rect(Rect2(x, -32, 14, 12), Color(0.35, 0.25, 0.18))
		draw_rect(Rect2(x + 1, -31, 12, 10), Color(1, 0.85, 0.5) if lit else Color(0.6, 0.8, 0.95))
		if not fixed:                         # 널빤지로 막은 창문
			draw_line(Vector2(x - 1, -33), Vector2(x + 15, -19), Color(0.55, 0.38, 0.22), 2.5)
			draw_line(Vector2(x + 15, -33), Vector2(x - 1, -19), Color(0.55, 0.38, 0.22), 2.5)
		else:
			draw_rect(Rect2(x, -20, 14, 3), Color(0.5, 0.75, 0.35))       # 꽃 화분
			for i in 3:
				draw_circle(Vector2(x + 3 + i * 4, -20), 1.5, [Color(1, 0.5, 0.6), Color(1, 0.9, 0.4), Color(1, 1, 1)][i])
	if not fixed:
		# 지붕이 내려앉은 구멍 + 쓰러진 나무
		draw_colored_polygon(PackedVector2Array([Vector2(4, -62), Vector2(26, -46), Vector2(20, -40), Vector2(6, -44)]), Color(0.15, 0.1, 0.08))
		draw_set_transform(Vector2(18, -54), -0.5, Vector2.ONE)
		draw_rect(Rect2(-6, -4, 60, 8), Color(0.42, 0.28, 0.16))
		draw_set_transform(Vector2.ZERO)
		draw_circle(Vector2(-4, -66), 14, Color(0.3, 0.55, 0.28))
		draw_circle(Vector2(8, -72), 11, Color(0.35, 0.6, 0.3))
		draw_line(Vector2(-30, -38), Vector2(-24, -14), Color(0.4, 0.36, 0.3), 1.0)     # 벽 금
	else:
		draw_rect(Rect2(22, -78, 8, 14), Color(0.55, 0.3, 0.25))            # 굴뚝


# ----- 언덕 풍차 -----
func _draw_windmill(fixed: bool) -> void:
	_shadow(20)
	var stone := Color(0.85, 0.8, 0.7)
	draw_colored_polygon(PackedVector2Array([Vector2(-15, 0), Vector2(-10, -64), Vector2(10, -64), Vector2(15, 0)]), stone)
	draw_colored_polygon(PackedVector2Array([Vector2(-15, 0), Vector2(-10, -64), Vector2(-4, -64), Vector2(-7, 0)]), stone.lightened(0.08))
	draw_rect(Rect2(-5, -16, 10, 16), Color(0.45, 0.3, 0.18))
	draw_rect(Rect2(-3, -44, 6, 7), Color(0.4, 0.55, 0.7))
	var tilt := 0.0 if fixed else 0.25
	draw_set_transform(Vector2(0, -64), tilt, Vector2.ONE)
	draw_colored_polygon(PackedVector2Array([Vector2(-14, 2), Vector2(0, -14), Vector2(14, 2)]), Color(0.6, 0.3, 0.22))
	draw_set_transform(Vector2.ZERO)
	var hub := Vector2(0, -62)
	var blades := [0, 1, 2, 3] if fixed else [1]
	var spin := _time * 1.1 if fixed else 0.6
	for i in blades:
		var a: float = spin + i * PI / 2.0
		_blade(hub, a)
	if not fixed:                          # 떨어진 날개 둘
		_blade(Vector2(-30, -2), PI * 0.02)
		_blade(Vector2(26, 2), PI * 0.97)
	draw_circle(hub, 3.5, Color(0.35, 0.25, 0.18))


func _blade(hub: Vector2, a: float) -> void:
	var d := Vector2.from_angle(a)
	var n := d.orthogonal()
	var tip := hub + d * 40.0
	draw_line(hub, tip, Color(0.4, 0.28, 0.16), 2.0)
	draw_colored_polygon(PackedVector2Array([hub + d * 10.0, tip, tip + n * 9.0, hub + d * 10.0 + n * 9.0]), Color(0.95, 0.93, 0.88, 0.95))
	for k in [0.4, 0.6, 0.8]:
		draw_line(hub + d * 40.0 * k, hub + d * 40.0 * k + n * 9.0, Color(0.6, 0.5, 0.4), 1.0)


# ----- 시계탑 -----
func _draw_clock(fixed: bool) -> void:
	_shadow(22)
	var brick := Color(0.72, 0.5, 0.38)
	var h := 104.0 if fixed else 88.0
	draw_rect(Rect2(-17, -h, 34, h), brick)
	draw_rect(Rect2(-17, -h, 6, h), brick.lightened(0.08))
	var y := -h
	while y < -4:
		draw_rect(Rect2(-17, y, 34, 1), brick.darkened(0.2))
		y += 7.0
	draw_rect(Rect2(-7, -20, 14, 20), Color(0.4, 0.26, 0.18))
	var c := Vector2(0, -78)
	draw_circle(c, 12, Color(0.85, 0.7, 0.35))
	draw_circle(c, 10.5, Color(0.98, 0.95, 0.86))
	for i in 12:
		draw_rect(Rect2(c + Vector2.from_angle(i * TAU / 12.0) * 8.5 - Vector2(0.5, 0.5), Vector2(1, 1)), Color(0.3, 0.25, 0.2))
	if fixed:
		var minutes := Game.day_minutes
		var hour_a := (fmod(minutes / 60.0, 12.0) / 12.0) * TAU - PI / 2.0
		var min_a := (fmod(minutes, 60.0) / 60.0) * TAU - PI / 2.0
		draw_line(c, c + Vector2.from_angle(hour_a) * 5.5, Color(0.15, 0.12, 0.1), 1.6)
		draw_line(c, c + Vector2.from_angle(min_a) * 8.5, Color(0.15, 0.12, 0.1), 1.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-21, -h), Vector2(0, -h - 34), Vector2(21, -h)]), Color(0.32, 0.45, 0.62))
		draw_colored_polygon(PackedVector2Array([Vector2(-21, -h), Vector2(0, -h - 34), Vector2(-3, -h)]), Color(0.4, 0.55, 0.72))
		draw_line(Vector2(0, -h - 34), Vector2(0, -h - 42), Color(0.85, 0.7, 0.35), 1.0)
		draw_circle(Vector2(0, -h - 43), 2.0, Color(1, 0.85, 0.35))
	else:
		draw_line(c + Vector2(-9, -6), c + Vector2(6, 8), Color(0.3, 0.25, 0.2), 1.0)       # 금 간 시계
		draw_line(Vector2(-8, 1), Vector2(4, 3), Color(0.15, 0.12, 0.1), 1.6)               # 떨어진 시곗바늘
		draw_colored_polygon(PackedVector2Array([Vector2(-17, -h), Vector2(-10, -h - 8), Vector2(-4, -h - 2), Vector2(3, -h - 10),
			Vector2(9, -h - 3), Vector2(17, -h - 6), Vector2(17, -h)]), brick)          # 들쭉날쭉 무너진 꼭대기
		draw_colored_polygon(PackedVector2Array([Vector2(20, 2), Vector2(26, -8), Vector2(36, -4), Vector2(34, 3)]), Color(0.32, 0.45, 0.62))   # 떨어진 지붕 조각
		for k in 4:                                # 공사용 비계
			draw_line(Vector2(-22, -k * 22.0), Vector2(-22, -k * 22.0 - 22), Color(0.6, 0.45, 0.25), 1.0)
			draw_line(Vector2(-22, -k * 22.0 - 11), Vector2(-17, -k * 22.0 - 11), Color(0.6, 0.45, 0.25), 1.0)


# ----- 회전목마 -----
func _draw_carousel(fixed: bool) -> void:
	_shadow(48)
	_ellipse(Vector2(0, -4), 46, 0.32, Color(0.75, 0.55, 0.35))
	_ellipse(Vector2(0, -6), 44, 0.3, Color(0.95, 0.85, 0.65))
	var rot := _time * 0.6 if fixed else 0.0
	var horses: Array = []
	for i in 6:
		var a := rot + i * TAU / 6.0
		horses.append([sin(a), a])
	horses.sort_custom(func(p, q): return cos(p[1]) < cos(q[1]))       # 뒤쪽부터 그림
	for hinfo in horses:
		var a: float = hinfo[1]
		var x := sin(a) * 36.0
		var back := cos(a) < 0.0
		var y := -6.0 + cos(a) * -6.0
		var bob := sin(_time * 3.0 + a * 2.0) * 3.0 if fixed else 0.0
		var col: Color = [Color(1, 0.95, 0.9), Color(0.95, 0.75, 0.5), Color(0.75, 0.6, 0.95)][int(i_of(a)) % 3]
		if back:
			col = col.darkened(0.25)
		if fixed or int(i_of(a)) % 2 == 0:
			draw_line(Vector2(x, y), Vector2(x, -52), Color(0.85, 0.7, 0.35), 1.5)
			_horse(Vector2(x, y - 14 + bob), col, signf(cos(a + PI / 2.0)))
		else:                                    # 쓰러진 목마
			draw_set_transform(Vector2(x * 1.25, 6), 1.4, Vector2.ONE)
			_horse(Vector2.ZERO, col, 1.0)
			draw_set_transform(Vector2.ZERO)
	# 지붕 (빨강·흰 줄무늬 천막)
	var tilt := 0.0 if fixed else -0.12
	draw_set_transform(Vector2(0, -52), tilt, Vector2.ONE)
	for i in 8:
		var x0 := -50.0 + i * 12.5
		var col := Color(0.88, 0.25, 0.3) if i % 2 == 0 else Color(1, 0.97, 0.92)
		if not fixed and (i == 2 or i == 5):
			continue                                # 찢어진 칸
		draw_colored_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(0, -30), Vector2(x0 + 12.5, 0)]), col)
		draw_colored_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x0 + 12.5, 0), Vector2(x0 + 6.25, 5)]), col.darkened(0.1))
	draw_line(Vector2(0, -30), Vector2(0, -38), Color(0.85, 0.7, 0.35), 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -38), Vector2(8, -35), Vector2(0, -32)]), Color(1, 0.85, 0.3))
	draw_set_transform(Vector2.ZERO)
	if fixed:                                     # 반짝이는 전구
		for i in 9:
			var on := int(_time * 4.0 + i) % 2 == 0
			draw_circle(Vector2(-48 + i * 12.0, -50), 1.5, Color(1, 0.9, 0.5) if on else Color(1, 0.6, 0.4))


func i_of(a: float) -> float:
	return fposmod(round(a / (TAU / 6.0)), 6.0)


func _horse(p: Vector2, col: Color, dir: float) -> void:
	draw_rect(Rect2(p + Vector2(-6, -3), Vector2(12, 6)), col)
	draw_rect(Rect2(p + Vector2(4 * dir - 2, -9), Vector2(4, 7)), col)
	draw_rect(Rect2(p + Vector2(4 * dir - 2 + 2 * dir, -10), Vector2(4, 3)), col)
	for lx in [-5.0, 3.0]:
		draw_rect(Rect2(p + Vector2(lx, 3), Vector2(2, 5)), col.darkened(0.15))
	draw_rect(Rect2(p + Vector2(-7 * dir - 1, -3), Vector2(2, 5)), Color(0.45, 0.3, 0.2))
	draw_rect(Rect2(p + Vector2(-2, -4), Vector2(4, 2)), Color(0.85, 0.3, 0.3))


# ----- 대관람차 -----
func _draw_ferris(fixed: bool) -> void:
	_shadow(40)
	var hub := Vector2(0, -96)
	var steel := Color(0.85, 0.85, 0.9)
	for side in [-1.0, 1.0]:                        # 받침 다리
		draw_line(Vector2(side * 34, 0), hub, Color(0.55, 0.58, 0.65), 3.0)
		draw_line(Vector2(side * 22, -30), Vector2(side * 10, -30), Color(0.55, 0.58, 0.65), 1.5)
	var r := 70.0
	var rot := _time * 0.18 if fixed else 0.35
	var lit := Game.darkness("outdoor").a > 0.25
	var missing := [] if fixed else [1, 2, 6]
	for i in 10:
		var a := rot + i * TAU / 10.0
		if i in missing:
			continue
		draw_line(hub, hub + Vector2.from_angle(a) * r, steel.darkened(0.15), 1.0)
	if fixed:
		draw_arc(hub, r, 0, TAU, 48, steel, 2.0)
		draw_arc(hub, r - 6, 0, TAU, 48, steel.darkened(0.1), 1.0)
	else:
		draw_arc(hub, r, rot + 0.9, rot + TAU - 0.2, 40, steel, 2.0)        # 끊어진 바퀴
		draw_arc(hub, r - 6, rot + 1.2, rot + TAU - 0.5, 36, steel.darkened(0.1), 1.0)
	draw_circle(hub, 6, Color(0.55, 0.58, 0.65))
	var colors := [Color(1, 0.45, 0.45), Color(1, 0.85, 0.35), Color(0.45, 0.8, 1), Color(0.6, 0.9, 0.5), Color(0.85, 0.55, 1)]
	for i in 10:
		var a := rot + i * TAU / 10.0
		var col: Color = colors[i % colors.size()]
		if i in missing:
			continue
		var p := hub + Vector2.from_angle(a) * r
		var swing := 0.0 if fixed else (0.5 if i % 2 == 0 else -0.4)
		draw_set_transform(p, swing, Vector2.ONE)
		draw_line(Vector2.ZERO, Vector2(0, 5), steel, 1.0)
		draw_rect(Rect2(-6, 5, 12, 10), col)
		draw_rect(Rect2(-4.5, 7, 9, 4), Color(0.85, 0.95, 1.0) if not lit else Color(1, 0.95, 0.7))
		draw_rect(Rect2(-6, 5, 12, 2), col.darkened(0.25))
		draw_set_transform(Vector2.ZERO)
		if fixed and lit:
			draw_circle(hub + Vector2.from_angle(a + 0.3) * r, 1.5, Color(1, 0.9, 0.5) if int(_time * 3.0 + i) % 2 == 0 else Color(1, 0.5, 0.7))
	if not fixed:                                   # 떨어진 관람칸
		for k in 3:
			draw_set_transform(Vector2(-40 + k * 34, 4), [0.4, -0.3, 1.2][k], Vector2.ONE)
			draw_rect(Rect2(-6, -5, 12, 10), colors[k + 1])
			draw_set_transform(Vector2.ZERO)


# ----- 시장 게시판 -----
func _draw_board(fixed: bool) -> void:
	_shadow(16)
	var wood := Color(0.55, 0.36, 0.2)
	for x in [-11.0, 11.0]:
		draw_rect(Rect2(x - 1.5, -26, 3, 26), wood.darkened(0.15))
	draw_rect(Rect2(-14, -34, 28, 18), wood)
	draw_rect(Rect2(-12, -32, 24, 14), Color(0.8, 0.65, 0.42))
	if fixed:
		draw_rect(Rect2(-10, -30, 8, 6), Color(1, 0.95, 0.8))
		draw_rect(Rect2(1, -31, 9, 7), Color(0.9, 0.95, 1))
		draw_rect(Rect2(-6, -23, 10, 4), Color(1, 0.85, 0.85))
	else:
		draw_rect(Rect2(-10, -30, 20, 10), Color(1, 0.95, 0.85))
		draw_line(Vector2(-8, -27), Vector2(8, -27), Color(0.8, 0.2, 0.2), 1.0)
		draw_line(Vector2(-8, -24), Vector2(5, -24), Color(0.4, 0.35, 0.3), 1.0)
	WorldText.draw(self, Vector2(0, -40), "시장", Color(1, 0.95, 0.8), 18)


# ----- 개울 다리 (다리 판자는 땅 타일, 여기서는 난간 / 부서졌을 때 떠 있는 판자) -----
func _draw_bridge(fixed: bool) -> void:
	var wood := Color(0.55, 0.36, 0.2)
	if fixed:
		for y in [-50.0, -4.0]:
			draw_rect(Rect2(-30, y - 1, 60, 2), wood.lightened(0.1))
			for x in [-30.0, -15.0, 0.0, 15.0, 28.0]:
				draw_rect(Rect2(x - 1, y - 7, 3, 8), wood.darkened(0.15))
			draw_rect(Rect2(-30, y - 7, 60, 1.5), wood)
		return
	for x in [-30.0, 28.0]:                          # 부러진 기둥만 남음
		for y in [-50.0, -4.0]:
			draw_rect(Rect2(x - 1, y - 4, 3, 5), wood.darkened(0.25))
	for i in 4:                                       # 물에 떠 있는 판자
		var bob := sin(_time * 1.8 + i * 1.7) * 1.5
		draw_set_transform(Vector2(-14 + i * 9.0, -40 + i * 11.0 + bob), sin(_time * 0.7 + i) * 0.25 + i * 0.4, Vector2.ONE)
		draw_rect(Rect2(-8, -2, 16, 4), wood)
		draw_rect(Rect2(-8, -2, 16, 1), wood.lightened(0.15))
		draw_set_transform(Vector2.ZERO)
	WorldText.draw(self, Vector2(-44, -58), "통행 금지", Color(1, 0.6, 0.5), 15)


# ----- 유리 온실 -----
func _draw_greenhouse(fixed: bool) -> void:
	_shadow(38)
	var frame := Color(0.92, 0.92, 0.9)
	draw_rect(Rect2(-34, -4, 68, 4), Color(0.6, 0.5, 0.42))
	var glass := Color(0.7, 0.9, 0.95, 0.55) if fixed else Color(0.25, 0.3, 0.3, 0.6)
	draw_rect(Rect2(-32, -34, 64, 30), glass)
	draw_colored_polygon(PackedVector2Array([Vector2(-34, -34), Vector2(0, -54), Vector2(34, -34)]), glass)
	var flower_colors := [Color(1, 0.5, 0.6), Color(1, 0.9, 0.4), Color(1, 1, 1), Color(0.75, 0.6, 1)]
	for i in 7:                                       # 안쪽 식물
		var x := -26.0 + i * 8.5
		var h := 10.0 + (i * 7 % 5) * 2.0
		if fixed:
			draw_line(Vector2(x, -5), Vector2(x, -5 - h), Color(0.3, 0.55, 0.25), 1.5)
			draw_circle(Vector2(x, -5 - h), 3.5, Color(0.4, 0.7, 0.3))
			draw_circle(Vector2(x + 1, -7 - h), 1.8, flower_colors[i % 4])
		else:
			draw_line(Vector2(x, -5), Vector2(x + 3, -5 - h * 0.5), Color(0.55, 0.45, 0.25), 1.0)
	for x in [-32.0, -16.0, 0.0, 16.0, 31.0]:          # 틀
		draw_line(Vector2(x, -4), Vector2(x, -34), frame, 1.5)
	draw_line(Vector2(-34, -34), Vector2(34, -34), frame, 1.5)
	draw_line(Vector2(-34, -34), Vector2(0, -54), frame, 1.5)
	draw_line(Vector2(34, -34), Vector2(0, -54), frame, 1.5)
	draw_line(Vector2(-16, -34), Vector2(-8, -49), frame, 1.0)
	draw_line(Vector2(16, -34), Vector2(8, -49), frame, 1.0)
	draw_rect(Rect2(-6, -22, 12, 18), Color(0.6, 0.75, 0.6, 0.6) if fixed else Color(0.2, 0.2, 0.2, 0.7))
	if fixed:
		for i in 4:                                   # 유리 반짝임
			draw_line(Vector2(-28 + i * 16, -30), Vector2(-24 + i * 16, -24), Color(1, 1, 1, 0.6), 1.0)
	else:
		for p in [Vector2(-24, -26), Vector2(8, -18), Vector2(-4, -44)]:     # 깨진 구멍
			draw_colored_polygon(PackedVector2Array([p, p + Vector2(6, -4), p + Vector2(9, 3), p + Vector2(2, 6)]), Color(0.08, 0.08, 0.08, 0.8))
		for i in 6:                                   # 유리 조각
			var g := Vector2(-30 + i * 12.0, 4 + (i % 2) * 3.0)
			draw_colored_polygon(PackedVector2Array([g, g + Vector2(3, -2), g + Vector2(4, 1)]), Color(0.8, 0.95, 1.0, 0.8))


# ----- 야외 공연장 -----
func _draw_stage(fixed: bool) -> void:
	_shadow(42)
	var wood := Color(0.6, 0.42, 0.26)
	draw_rect(Rect2(-38, -12, 76, 12), wood.darkened(0.15))
	draw_rect(Rect2(-38, -14, 76, 3), wood.lightened(0.1))
	for x in range(-36, 38, 8):
		draw_line(Vector2(x, -11), Vector2(x, 0), wood.darkened(0.35), 1.0)
	draw_rect(Rect2(-36, -56, 72, 42), Color(0.35, 0.2, 0.25))          # 뒷벽
	var curtain := Color(0.8, 0.15, 0.2)
	var light_colors := [Color(1, 0.5, 0.5), Color(1, 0.9, 0.4), Color(0.5, 0.8, 1)]
	if fixed:
		draw_colored_polygon(PackedVector2Array([Vector2(-36, -56), Vector2(-20, -56), Vector2(-26, -14), Vector2(-36, -14)]), curtain)
		draw_colored_polygon(PackedVector2Array([Vector2(36, -56), Vector2(20, -56), Vector2(26, -14), Vector2(36, -14)]), curtain)
		for i in 6:                                   # 조명
			var on := int(_time * 2.0 + i) % 3 != 0
			var c: Color = light_colors[i % 3]
			draw_circle(Vector2(-25 + i * 10.0, -58), 2.2, c if on else c.darkened(0.5))
			if on:
				draw_colored_polygon(PackedVector2Array([Vector2(-25 + i * 10.0, -57), Vector2(-31 + i * 10.0, -15), Vector2(-19 + i * 10.0, -15)]), Color(c, 0.08))
		for i in 3:                                   # 떠다니는 음표
			var k := fmod(_time * 0.4 + i * 0.33, 1.0)
			var p := Vector2(-10 + i * 10.0 + sin(k * 6.0) * 4.0, -24 - k * 40.0)
			draw_circle(p, 1.8, Color(1, 1, 1, 1.0 - k))
			draw_line(p + Vector2(1.6, 0), p + Vector2(1.6, -5), Color(1, 1, 1, 1.0 - k), 0.8)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(-36, -56), Vector2(-22, -56), Vector2(-30, -34), Vector2(-36, -40)]), curtain.darkened(0.2))
		draw_colored_polygon(PackedVector2Array([Vector2(-6, -15), Vector2(10, -15), Vector2(6, -9), Vector2(-3, -10)]), Color(0.08, 0.06, 0.05))
		draw_line(Vector2(-30, -58), Vector2(30, -58), Color(0.3, 0.3, 0.32), 1.5)
		draw_set_transform(Vector2(24, 2), 0.8, Vector2.ONE)             # 떨어진 조명
		draw_rect(Rect2(-3, -3, 6, 6), Color(0.3, 0.3, 0.32))
		draw_set_transform(Vector2.ZERO)
	WorldText.draw(self, Vector2(0, -64), "햇살 무대", Color(1, 0.9, 0.6), 15)


# ----- 바닷가 등대 -----
func _draw_lighthouse(fixed: bool) -> void:
	_shadow(18)
	var tilt := 0.0 if fixed else 0.06
	draw_set_transform(Vector2.ZERO, tilt, Vector2.ONE)
	draw_colored_polygon(PackedVector2Array([Vector2(-13, 0), Vector2(-9, -92), Vector2(9, -92), Vector2(13, 0)]), Color(0.96, 0.95, 0.92))
	for k in 3:                                       # 빨간 줄무늬
		var y0 := -18.0 - k * 26.0
		var w0 := 13.0 - (-y0) / 92.0 * 4.0
		var w1 := 13.0 - (-y0 + 12.0) / 92.0 * 4.0
		draw_colored_polygon(PackedVector2Array([Vector2(-w0, y0), Vector2(-w1, y0 - 12), Vector2(w1, y0 - 12), Vector2(w0, y0)]), Color(0.85, 0.25, 0.25))
	draw_rect(Rect2(-4, -14, 8, 14), Color(0.35, 0.25, 0.2))
	draw_rect(Rect2(-12, -94, 24, 3), Color(0.3, 0.3, 0.32))
	var lit := Game.darkness("outdoor").a > 0.25
	var lamp := Color(0.15, 0.15, 0.17)
	if fixed:
		lamp = Color(1, 0.92, 0.55) if lit else Color(0.75, 0.9, 0.95)
	draw_rect(Rect2(-8, -108, 16, 14), lamp)
	for x in [-8.0, 0.0, 7.0]:
		draw_line(Vector2(x, -108), Vector2(x, -94), Color(0.3, 0.3, 0.32), 1.0)
	if fixed:
		draw_colored_polygon(PackedVector2Array([Vector2(-11, -108), Vector2(0, -120), Vector2(11, -108)]), Color(0.85, 0.25, 0.25))
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(-11, -108), Vector2(-4, -114), Vector2(3, -109)]), Color(0.85, 0.25, 0.25))
		draw_line(Vector2(-6, -106), Vector2(5, -96), Color(0.5, 0.5, 0.5), 1.0)
	draw_set_transform(Vector2.ZERO)
	if fixed and lit:                                  # 돌아가는 불빛
		var a := _time * 1.2
		var c := Vector2(0, -101)
		var d := Vector2.from_angle(a)
		var n := d.orthogonal()
		var reach := 220.0 * absf(cos(a)) + 60.0
		draw_colored_polygon(PackedVector2Array([c, c + d * reach + n * 30.0, c + d * reach - n * 30.0]), Color(1, 0.95, 0.6, 0.12))
		draw_circle(c, 14, Color(1, 0.95, 0.6, 0.25))
	if not fixed:
		draw_colored_polygon(PackedVector2Array([Vector2(16, 3), Vector2(22, -3), Vector2(28, 2)]), Color(0.85, 0.25, 0.25))


# 말풍선: 필요한 재료(가진 수/필요 수) + 필요한 도구 (가까이 왔을 때만)
# 건물 위에 띄우되, 높은 건물이라 화면 밖으로 나가면 화면 안쪽(위 가장자리 아래)으로 내려서 항상 보이게 함
class _Bubble extends Node2D:
	var site: RepairSite

	func _draw() -> void:
		if site == null or site.repaired() or not site.near_player():
			return
		var info: Dictionary = SunnyData.SITES[site.site_id]
		var cost: Dictionary = info["cost"]
		var tools: Array = info.get("tools", [])
		var k: float = site.scale.x
		var top: float = RepairSite.SHAPES[site.site_id]["top"]
		var cell := 24.0
		var w := maxf(cost.size(), tools.size()) * cell + 10.0
		var h := 50.0
		# 화면에 보이는 범위 (이 노드 기준)
		var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
		var inv := get_global_transform().affine_inverse()
		var view_top := (inv * view.position).y
		var view_left := (inv * view.position).x
		var view_right := (inv * view.end).x
		var origin := Vector2(-w / 2.0, -top - h - 12.0)
		origin.y = maxf(origin.y, view_top + 34.0 / k)               # 위로 잘리지 않게
		origin.x = clampf(origin.x, view_left + 4.0, view_right - w - 4.0)
		var box := Rect2(origin, Vector2(w, h))
		draw_rect(box.grow(1), Color(0.85, 0.66, 0.35))
		draw_rect(box, Color(0.1, 0.08, 0.07, 0.94))
		draw_rect(Rect2(origin + Vector2(4, 26), Vector2(w - 8, 0.6)), Color(0.5, 0.42, 0.3))
		WorldText.draw(self, Vector2(origin.x + w / 2.0, origin.y - 6), info["name"] + " 수리", Color(1, 0.9, 0.6), 17)
		var i := 0
		var x0 := origin.x + (w - cost.size() * cell) / 2.0
		for item in cost:
			var x := x0 + i * cell
			ItemIcon.draw(self, Rect2(Vector2(x + 6, origin.y + 2), Vector2(12, 12)), item)
			var have := Game.get_count(item)
			var need := int(cost[item])
			WorldText.draw(self, Vector2(x + cell / 2.0, origin.y + 19), "%d/%d" % [mini(have, 999), need],
				Color(0.6, 1, 0.55) if have >= need else Color(1, 0.55, 0.45), 16)
			i += 1
		i = 0
		x0 = origin.x + (w - tools.size() * cell) / 2.0
		for tool in tools:
			var x := x0 + i * cell
			var ok := Game.get_count(tool) > 0
			ItemIcon.draw(self, Rect2(Vector2(x + 6, origin.y + 29), Vector2(12, 12)), tool)
			if not ok:
				draw_rect(Rect2(Vector2(x + 6, origin.y + 29), Vector2(12, 12)), Color(0.1, 0.08, 0.07, 0.55))
			WorldText.draw(self, Vector2(x + cell / 2.0, origin.y + 45), "✓" if ok else "✗", Color(0.6, 1, 0.55) if ok else Color(1, 0.55, 0.45), 16)
			i += 1
