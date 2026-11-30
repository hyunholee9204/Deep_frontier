# 햇살 마을 장식 (발끝이 (0, 0))
#   stall    : 시장 노점 (줄무늬 천막 + 진열대). 시장을 고치기 전에는 천막이 찢기고 물건이 쏟아져 있음
#   gate     : 놀이공원 정문 아치 (회전목마·대관람차를 다 고치기 전에는 "복구 중" 띠)
#   booth    : 매표소 / balloons : 풍선 수레 / bunting : 줄에 매단 삼각 깃발 / rubble : 쓰러진 나무와 돌무더기 (site를 고치면 사라짐)
class_name SunnyDecor
extends Node2D

var kind := "stall"
var color := Color(0.9, 0.3, 0.3)
var goods := 0                 # 노점 물건 종류 (0 과일, 1 빵, 2 생선, 3 꽃)
var length := 64.0             # 깃발 줄 길이
var site := ""                 # rubble: 이곳을 고치면 사라짐
var _time := 0.0


static func make(k: String, pos: Vector2) -> SunnyDecor:
	var d := SunnyDecor.new()
	d.kind = k
	d.position = pos
	return d


func _ready() -> void:
	_time = randf() * 10.0
	add_to_group("sunny_decor")
	var sizes := {"stall": Vector2(34, 8), "booth": Vector2(22, 8), "balloons": Vector2(18, 6)}
	if sizes.has(kind):
		_body(Vector2.ZERO, sizes[kind])
	elif kind == "gate":
		_body(Vector2(-27, 0), Vector2(8, 6))
		_body(Vector2(27, 0), Vector2(8, 6))


func _body(at: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	s.shape = r
	s.position = at + Vector2(0, -size.y / 2.0)
	body.add_child(s)
	add_child(body)


func _process(delta: float) -> void:
	_time += delta
	if kind != "rubble" and kind != "stall":
		queue_redraw()
	elif kind == "rubble" and visible and Game.sunny_repaired(site):
		visible = false


func _draw() -> void:
	match kind:
		"stall":
			_draw_stall(Game.sunny_repaired("market"))
		"gate":
			_draw_gate()
		"booth":
			_draw_booth()
		"balloons":
			_draw_balloons()
		"bunting":
			_draw_bunting()
		"rubble":
			_draw_rubble()


func _shadow(w: float) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, w, Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2.ZERO)


func _draw_stall(fixed: bool) -> void:
	_shadow(20)
	var wood := Color(0.6, 0.4, 0.22)
	draw_rect(Rect2(-17, -12, 34, 12), wood)
	draw_rect(Rect2(-17, -12, 34, 2), wood.lightened(0.15))
	draw_rect(Rect2(-17, -4, 34, 1), wood.darkened(0.3))
	var goods_colors := [[Color(0.95, 0.3, 0.25), Color(1, 0.75, 0.2), Color(0.5, 0.85, 0.3)], [Color(0.85, 0.6, 0.3), Color(0.95, 0.8, 0.5)],
		[Color(0.55, 0.7, 0.85), Color(0.75, 0.82, 0.9)], [Color(1, 0.5, 0.7), Color(1, 0.9, 0.4), Color(0.75, 0.55, 1)]]
	var gc: Array = goods_colors[goods % 4]
	if fixed:
		for side in [-1.0, 1.0]:
			draw_rect(Rect2(side * 16 - 1, -32, 2, 22), wood.darkened(0.2))
		for i in 6:                                    # 줄무늬 천막
			var x := -19.0 + i * 6.4
			draw_colored_polygon(PackedVector2Array([Vector2(x, -36), Vector2(x + 6.4, -36), Vector2(x + 6.4, -28), Vector2(x, -28)]),
				color if i % 2 == 0 else Color(1, 0.97, 0.92))
			draw_colored_polygon(PackedVector2Array([Vector2(x, -28), Vector2(x + 6.4, -28), Vector2(x + 3.2, -25)]),
				color.darkened(0.1) if i % 2 == 0 else Color(0.92, 0.88, 0.82))
		for i in 7:                                    # 진열된 물건
			draw_circle(Vector2(-13 + i * 4.3, -13.5), 2.2, gc[i % gc.size()])
	else:
		draw_rect(Rect2(-17, -30, 2, 18), wood.darkened(0.2))
		draw_set_transform(Vector2(15, -10), 0.6, Vector2.ONE)            # 쓰러진 기둥
		draw_rect(Rect2(-1, -20, 2, 20), wood.darkened(0.2))
		draw_set_transform(Vector2.ZERO)
		draw_colored_polygon(PackedVector2Array([Vector2(-18, -30), Vector2(-4, -27), Vector2(6, -16), Vector2(2, -12), Vector2(-8, -20), Vector2(-17, -22)]),
			color.darkened(0.15))                        # 찢겨 늘어진 천막
		draw_line(Vector2(-6, -25), Vector2(-2, -18), Color(1, 0.97, 0.92), 1.0)
		for i in 5:                                    # 쏟아진 물건
			draw_circle(Vector2(-14 + i * 7.0, 3 + (i % 2) * 2.0), 2.0, gc[i % gc.size()].darkened(0.1))


func _draw_gate() -> void:
	var rides_ok := Game.sunny_repaired("carousel") and Game.sunny_repaired("ferris")
	var pillar := Color(0.95, 0.9, 0.82)
	for x in [-27.0, 27.0]:
		draw_rect(Rect2(x - 4, -48, 8, 48), pillar)
		draw_rect(Rect2(x - 4, -48, 3, 48), pillar.lightened(0.05))
		for k in 4:
			draw_rect(Rect2(x - 4, -40 + k * 10, 8, 2), Color(0.9, 0.4, 0.45))
		draw_circle(Vector2(x, -52), 5, Color(1, 0.8, 0.3))
	# 아치 + 간판
	draw_arc(Vector2(0, -44), 30, PI, TAU, 24, Color(0.9, 0.4, 0.45), 5.0)
	draw_rect(Rect2(-30, -68, 60, 14), Color(0.3, 0.55, 0.85))
	draw_rect(Rect2(-30, -68, 60, 14), Color(1, 0.85, 0.35), false, 1.5)
	WorldText.draw(self, Vector2(0, -61), "햇살 놀이공원", Color(1, 0.97, 0.8), 19)
	for i in 9:                                         # 전구
		var a := PI + i * PI / 8.0
		var on := rides_ok and int(_time * 3.0 + i) % 2 == 0
		draw_circle(Vector2(0, -44) + Vector2.from_angle(a) * 30.0, 1.5, Color(1, 0.95, 0.6) if on else Color(0.6, 0.55, 0.5))
	if not rides_ok:                                    # 복구 중 띠
		draw_set_transform(Vector2(0, -30), -0.08, Vector2.ONE)
		draw_rect(Rect2(-28, -4, 56, 8), Color(1, 0.85, 0.2))
		for i in 7:
			draw_colored_polygon(PackedVector2Array([Vector2(-28 + i * 8, 4), Vector2(-24 + i * 8, -4), Vector2(-20 + i * 8, -4), Vector2(-24 + i * 8, 4)]), Color(0.15, 0.15, 0.15))
		draw_set_transform(Vector2.ZERO)
		WorldText.draw(self, Vector2(0, -38), "복구 중", Color(1, 0.9, 0.5), 15)


func _draw_booth() -> void:
	_shadow(14)
	draw_rect(Rect2(-11, -26, 22, 26), Color(0.95, 0.88, 0.7))
	draw_rect(Rect2(-8, -22, 16, 9), Color(0.55, 0.75, 0.95))
	draw_rect(Rect2(-11, -12, 22, 2), Color(0.7, 0.5, 0.3))
	for i in 4:
		draw_colored_polygon(PackedVector2Array([Vector2(-13 + i * 6.5, -26), Vector2(-6.5 + i * 6.5, -26), Vector2(-9.75 + i * 6.5, -34)]),
			Color(0.9, 0.35, 0.4) if i % 2 == 0 else Color(1, 0.97, 0.92))
	WorldText.draw(self, Vector2(0, -6), "매표소", Color(0.3, 0.2, 0.15), 13)


func _draw_balloons() -> void:
	_shadow(12)
	draw_rect(Rect2(-9, -10, 18, 8), Color(0.9, 0.4, 0.45))
	for x in [-6.0, 6.0]:
		draw_circle(Vector2(x, -1), 2.5, Color(0.3, 0.25, 0.2))
	var cols := [Color(1, 0.4, 0.4), Color(1, 0.85, 0.3), Color(0.45, 0.75, 1), Color(0.6, 0.9, 0.5), Color(0.85, 0.6, 1)]
	for i in 5:
		var top := Vector2(-8 + i * 4.0 + sin(_time * 1.5 + i) * 1.5, -34 - (i % 2) * 6.0)
		draw_line(Vector2(0, -10), top, Color(0.9, 0.9, 0.9, 0.7), 0.6)
		draw_circle(top, 4.0, cols[i])
		draw_rect(Rect2(top + Vector2(-1.5, -2.5), Vector2(1.2, 1.2)), Color(1, 1, 1, 0.7))


func _draw_bunting() -> void:
	var cols := [Color(1, 0.4, 0.4), Color(1, 0.85, 0.3), Color(0.45, 0.75, 1), Color(0.6, 0.9, 0.5)]
	for x in [0.0, length]:
		draw_rect(Rect2(x - 1, -40, 2, 40), Color(0.5, 0.35, 0.2))
	var n := int(length / 8.0)
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var sag := func(t: float) -> float: return -38.0 + sin(t * PI) * 8.0
		var p0 := Vector2(length * t0, sag.call(t0))
		var p1 := Vector2(length * t1, sag.call(t1))
		draw_line(p0, p1, Color(0.9, 0.9, 0.85), 0.6)
		var mid := (p0 + p1) / 2.0
		var wave := sin(_time * 3.0 + i) * 1.0
		draw_colored_polygon(PackedVector2Array([p0 + Vector2(1, 0), p1 - Vector2(1, 0), mid + Vector2(wave, 6)]), cols[i % cols.size()])


func _draw_rubble() -> void:
	if Game.sunny_repaired(site):
		return
	_shadow(18)
	draw_set_transform(Vector2(0, -4), -0.15, Vector2.ONE)            # 쓰러진 나무
	draw_rect(Rect2(-22, -4, 40, 8), Color(0.42, 0.28, 0.16))
	draw_circle(Vector2(-22, 0), 4, Color(0.75, 0.6, 0.4))
	draw_set_transform(Vector2.ZERO)
	draw_circle(Vector2(18, -8), 9, Color(0.3, 0.52, 0.27))
	draw_circle(Vector2(24, -4), 7, Color(0.35, 0.58, 0.3))
	for p in [Vector2(-12, 4), Vector2(-4, 6), Vector2(6, 5)]:
		draw_colored_polygon(PackedVector2Array([p, p + Vector2(4, -3), p + Vector2(7, 0), p + Vector2(4, 2)]), Color(0.55, 0.53, 0.5))


# 모든 곳을 고치면 밤마다 놀이공원 위로 불꽃놀이
class Fireworks extends Node2D:
	var center := Vector2.ZERO
	var _bursts: Array = []       # [위치, 시간, 색]
	var _wait := 0.5

	func _process(delta: float) -> void:
		var night := Game.darkness("outdoor").a > 0.3
		_wait -= delta
		if night and _wait <= 0.0:
			_wait = randf_range(0.6, 1.4)
			var cols := [Color(1, 0.5, 0.5), Color(1, 0.9, 0.4), Color(0.5, 0.8, 1), Color(0.7, 1, 0.6), Color(1, 0.6, 1)]
			_bursts.append([center + Vector2(randf_range(-260, 260), randf_range(-140, -40)), 0.0, cols[randi() % cols.size()]])
			Sound.play("pet", randf_range(0.4, 0.6))
		for b in _bursts:
			b[1] += delta
		_bursts = _bursts.filter(func(b): return b[1] < 1.6)
		queue_redraw()

	func _draw() -> void:
		for b in _bursts:
			var t: float = b[1]
			var p: Vector2 = b[0]
			var c: Color = b[2]
			if t < 0.4:                       # 올라가는 불꽃
				draw_circle(p + Vector2(0, (0.4 - t) * 220.0), 1.5, Color(1, 0.95, 0.8))
				continue
			var k := (t - 0.4) / 1.2
			for i in 14:
				var d := Vector2.from_angle(i * TAU / 14.0) * (8.0 + k * 46.0) + Vector2(0, k * k * 20.0)
				draw_circle(p + d, 1.8 * (1.0 - k) + 0.5, Color(c, 1.0 - k))
			draw_circle(p, 18.0 * (1.0 - k), Color(c, 0.12 * (1.0 - k)))
