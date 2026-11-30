# 마을 건물 (위에서 비스듬히 내려다본 모습): 앞벽 + 기와지붕 + 창문·문·간판
# 위치 = 건물 바닥 앞쪽 가운데. 건물이 차지하는 바닥(가로 w칸, 깊이 d칸)에 충돌 상자를 만듦
class_name TownBuilding
extends Node2D

var w := 8                       # 가로 칸
var d := 5                       # 깊이 칸
var wall_color := Color(0.9, 0.85, 0.72)
var roof_color := Color(0.7, 0.3, 0.25)
var wall_style := "plank"        # plank / stone / brick / log
var kind := "house"              # shop / smithy / repair / house / chief / barn / coop / hut
var sign_text := ""
var door_offset := 0.0           # 문 위치 (가운데에서 칸 단위)
var chimney := false
var _time := 0.0
var _smoke: Array = []


static func make(pos: Vector2, k: String, tiles_w: int, tiles_d: int, wall: Color, roof: Color, style: String, text: String) -> TownBuilding:
	var b := TownBuilding.new()
	b.position = pos
	b.kind = k
	b.w = tiles_w
	b.d = tiles_d
	b.wall_color = wall
	b.roof_color = roof
	b.wall_style = style
	b.sign_text = text
	return b


func _ready() -> void:
	Game.hour_changed.connect(func(_h): queue_redraw())      # 저녁이 되면 창문에 불이 켜짐
	chimney = chimney or kind == "smithy" or kind == "house" or kind == "chief"
	set_process(chimney or kind == "smithy" or kind == "tower")
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w * 16 - 4, d * 16 - 2)
	shape.shape = rect
	shape.position = Vector2(0, -rect.size.y / 2.0 - 1)
	body.add_child(shape)
	add_child(body)


## 문 앞 위치 (입구·NPC를 놓을 자리)
func door_position() -> Vector2:
	return position + Vector2(door_offset * 16.0, 4)


func _front_height() -> float:
	match kind:
		"barn":
			return 42.0
		"coop":
			return 18.0
		"hut":
			return 26.0
	return 34.0


func _process(delta: float) -> void:
	_time += delta
	if chimney:
		if randf() < delta * 3.0:
			_smoke.append([Vector2(_chimney_x() + randf_range(-1, 1), _roof_top() - 6), 0.0])
		for p in _smoke:
			p[1] += delta
			p[0] += Vector2(sin(p[1] * 2.0 + p[0].y) * 6.0 + 3.0, -12.0) * delta
		_smoke = _smoke.filter(func(p): return p[1] < 2.6)
	queue_redraw()


func _chimney_x() -> float:
	return w * 16 * 0.28


func _roof_top() -> float:
	return -_front_height() - d * 16 * 0.78


func _draw() -> void:
	if kind == "tower":
		_draw_tower()
		return
	var W := w * 16.0
	var D := d * 16.0
	var FH := _front_height()
	var left := -W / 2.0
	# 그림자 (건물 오른쪽 아래)
	draw_colored_polygon(PackedVector2Array([Vector2(left + 6, 0), Vector2(-left + 6, 0), Vector2(-left + 10, 6), Vector2(left + 10, 6)]), Color(0, 0, 0, 0.16))

	# ----- 앞벽 -----
	var wall := wall_color
	draw_rect(Rect2(left, -FH, W, FH), wall)
	match wall_style:
		"plank":
			var y := -FH + 5.0
			while y < 0:
				draw_rect(Rect2(left, y, W, 1), wall.darkened(0.15))
				y += 6.0
		"log":
			var y := -FH
			while y < 0:
				draw_rect(Rect2(left, y, W, 5), wall.darkened(0.05))
				draw_rect(Rect2(left, y + 5, W, 1), wall.darkened(0.3))
				draw_circle(Vector2(left + 2, y + 3), 2.5, wall.lightened(0.15))
				draw_circle(Vector2(-left - 2, y + 3), 2.5, wall.lightened(0.15))
				y += 6.0
		"stone", "brick":
			var bh := 5.0 if wall_style == "stone" else 4.0
			var bw := 10.0 if wall_style == "stone" else 7.0
			var row := 0
			var y := -FH
			while y < 0:
				var off := (bw / 2.0) if row % 2 else 0.0
				var x := left - off
				while x < -left:
					draw_rect(Rect2(maxf(x, left), y, minf(bw - 1, -left - maxf(x, left)), bh - 1), wall.darkened(randf_from(x, y) * 0.12))
					x += bw
				draw_rect(Rect2(left, y + bh - 1, W, 1), wall.darkened(0.35))
				y += bh
				row += 1
	# 벽 아래 돌 띠 + 모서리 기둥
	draw_rect(Rect2(left, -4, W, 4), Color(0.5, 0.48, 0.45))
	if wall_style == "plank":
		draw_rect(Rect2(left, -FH, 3, FH), wall.darkened(0.3))
		draw_rect(Rect2(-left - 3, -FH, 3, FH), wall.darkened(0.3))

	# ----- 창문 · 문 -----
	var door_x := door_offset * 16.0
	match kind:
		"barn":
			_barn_door(door_x, FH)
			_window(Vector2(door_x - 4, -FH + 4), Vector2(8, 7), false)
		"coop":
			draw_rect(Rect2(door_x - 4, -10, 8, 10), Color(0.2, 0.14, 0.1))
			draw_colored_polygon(PackedVector2Array([Vector2(door_x - 4, 0), Vector2(door_x + 4, 0), Vector2(door_x + 6, 6), Vector2(door_x - 6, 6)]), Color(0.6, 0.45, 0.28))
		_:
			_door(door_x, FH)
			var wy := -FH + 9.0
			var gap := 22.0
			for side in [-1.0, 1.0]:
				var count := int((W / 2.0 - absf(door_x) - 16.0) / 22.0)
				for i in maxi(count, 1):
					var wx: float = door_x + side * (gap + i * 22.0)
					if absf(wx) + 7 < W / 2.0 - 2:
						_window(Vector2(wx - 7, wy), Vector2(14, 11), kind != "smithy" and kind != "hut")
	if kind == "smithy":
		# 화덕 불빛이 새어 나오는 큰 창
		var flicker := 0.75 + 0.25 * sin(_time * 9.0) * sin(_time * 3.7)
		draw_rect(Rect2(left + 10, -FH + 10, 20, 16), Color(0.15, 0.1, 0.08))
		draw_rect(Rect2(left + 12, -FH + 18, 16, 8), Color(1, 0.5, 0.15, flicker))
		draw_rect(Rect2(left + 15, -FH + 15, 10, 4), Color(1, 0.8, 0.35, flicker))
		draw_circle(Vector2(left + 20, -FH + 20), 16, Color(1, 0.5, 0.2, 0.08 * flicker))
	if kind == "shop":
		# 줄무늬 차양
		var aw_y := -FH + 6.0
		var x := left + 4
		var i := 0
		while x < -left - 4:
			draw_rect(Rect2(x, aw_y - 6, 8, 7), Color(0.85, 0.25, 0.25) if i % 2 == 0 else Color(0.97, 0.95, 0.9))
			draw_colored_polygon(PackedVector2Array([Vector2(x, aw_y + 1), Vector2(x + 8, aw_y + 1), Vector2(x + 4, aw_y + 4)]), Color(0.85, 0.25, 0.25) if i % 2 == 0 else Color(0.97, 0.95, 0.9))
			x += 8
			i += 1
	if kind == "hut":
		# 그물
		for gx in 5:
			draw_line(Vector2(left + 6 + gx * 4, -FH + 6), Vector2(left + 4 + gx * 4, -6), Color(0.85, 0.8, 0.65, 0.7), 1.0)
		for gy in 4:
			draw_line(Vector2(left + 5, -FH + 8 + gy * 4), Vector2(left + 24, -FH + 8 + gy * 4), Color(0.85, 0.8, 0.65, 0.7), 1.0)

	# ----- 지붕 -----
	var eave := -FH + 3.0
	var ridge := -FH - D * 0.42
	var top := _roof_top()
	var over := 6.0
	var roof := roof_color
	draw_rect(Rect2(left - over, top, W + over * 2, ridge - top), roof.lightened(0.12))           # 뒤쪽 경사
	draw_rect(Rect2(left - over, ridge, W + over * 2, eave - ridge), roof)                       # 앞쪽 경사
	var y := ridge + 4.0
	var row := 0
	while y < eave - 1:
		draw_rect(Rect2(left - over, y, W + over * 2, 1), roof.darkened(0.25))
		var x := left - over + (5.0 if row % 2 else 0.0)
		while x < -left + over:
			draw_rect(Rect2(x, y - 4, 1, 4), roof.darkened(0.18))
			x += 10.0
		y += 5.0
		row += 1
	y = top + 4.0
	while y < ridge - 1:
		draw_rect(Rect2(left - over, y, W + over * 2, 1), roof.darkened(0.08))
		y += 5.0
	draw_rect(Rect2(left - over, ridge - 1.5, W + over * 2, 3), roof.darkened(0.35))           # 용마루
	draw_rect(Rect2(left - over, eave - 2, W + over * 2, 3), roof.darkened(0.45))              # 처마
	draw_rect(Rect2(left - over, top, 2, eave - top), roof.darkened(0.3))
	draw_rect(Rect2(-left + over - 2, top, 2, eave - top), roof.darkened(0.3))
	if kind == "barn":
		draw_rect(Rect2(-6, ridge - 10, 12, 10), roof.darkened(0.2))                               # 환기창
		draw_rect(Rect2(-4, ridge - 8, 8, 6), Color(0.2, 0.15, 0.1))
	# 굴뚝 + 연기
	if chimney:
		var cx := _chimney_x()
		var stone := Color(0.55, 0.45, 0.42) if kind != "smithy" else Color(0.45, 0.43, 0.42)
		draw_rect(Rect2(cx - 5, top - 8, 10, ridge - top + 4), stone)
		draw_rect(Rect2(cx - 6, top - 10, 12, 3), stone.darkened(0.25))
		for p in _smoke:
			var a: float = 1.0 - p[1] / 2.6
			draw_circle(p[0], 2.5 + p[1] * 2.2, Color(0.85, 0.85, 0.88, 0.35 * a))

	# ----- 간판 -----
	if sign_text != "":
		var sy := -FH - 2.0 if kind != "shop" else -FH - 1.0
		var sw := maxf(38.0, sign_text.length() * 9.0 + 10.0)
		var sx := door_x - sw / 2.0
		draw_rect(Rect2(sx, sy - 11, sw, 11), Color(0.42, 0.27, 0.15))
		draw_rect(Rect2(sx + 1, sy - 10, sw - 2, 9), Color(0.55, 0.37, 0.2))
		draw_rect(Rect2(sx + 4, sy - 14, 1, 3), Color(0.3, 0.3, 0.32))
		draw_rect(Rect2(sx + sw - 5, sy - 14, 1, 3), Color(0.3, 0.3, 0.32))
		WorldText.draw(self, Vector2(door_x, sy - 5.5), sign_text, Color(1, 0.93, 0.75), 20)


# 마법사의 탑: 둥근 돌탑 + 뾰족한 보라 지붕 + 별 깃발 + 보랏빛 창문
func _draw_tower() -> void:
	var W := w * 16.0 * 0.8
	var left := -W / 2.0
	var H := 74.0
	draw_colored_polygon(PackedVector2Array([Vector2(left + 6, 0), Vector2(-left + 6, 0), Vector2(-left + 12, 6), Vector2(left + 12, 6)]), Color(0, 0, 0, 0.16))
	var stone := wall_color
	draw_rect(Rect2(left, -H, W, H), stone)
	for i in 6:                                        # 둥근 몸통 음영
		var x := left + i * W / 6.0
		draw_rect(Rect2(x, -H, W / 6.0, H), stone.darkened(absf(i - 2.5) * 0.06))
	var row := 0
	var y := -H
	while y < 0:
		var off := 5.0 if row % 2 else 0.0
		var x := left - off
		while x < -left:
			draw_rect(Rect2(maxf(x, left), y + 5, minf(10.0, -left - maxf(x, left)), 1), stone.darkened(0.25))
			draw_rect(Rect2(maxf(x, left), y, 1, 5), stone.darkened(0.2))
			x += 10.0
		y += 6.0
		row += 1
	draw_rect(Rect2(left, -5, W, 5), Color(0.45, 0.43, 0.42))
	var lit := Game.darkness("outdoor").a > 0.3
	for wy in [-60.0, -38.0]:
		draw_rect(Rect2(-5, wy, 10, 12), Color(0.25, 0.2, 0.3))
		draw_rect(Rect2(-4, wy + 1, 8, 10), Color(0.85, 0.65, 1.0) if lit else Color(0.6, 0.5, 0.85))
		draw_rect(Rect2(-0.5, wy + 1, 1, 10), Color(0.25, 0.2, 0.3))
	_door(0.0, H)
	# 뾰족 지붕
	var roof := roof_color
	draw_colored_polygon(PackedVector2Array([Vector2(left - 8, -H + 2), Vector2(0, -H - 52), Vector2(-left + 8, -H + 2)]), roof)
	draw_colored_polygon(PackedVector2Array([Vector2(left - 8, -H + 2), Vector2(0, -H - 52), Vector2(-6, -H + 2)]), roof.lightened(0.12))
	for i in 4:
		var yy := -H - 6 - i * 11.0
		var half := (W / 2.0 + 8) * (1.0 - (i * 11.0 + 6) / 54.0)
		draw_line(Vector2(-half, yy), Vector2(half, yy), roof.darkened(0.25), 1.0)
	draw_rect(Rect2(left - 8, -H, W + 16, 3), roof.darkened(0.4))
	# 깃발 + 별
	draw_line(Vector2(0, -H - 52), Vector2(0, -H - 66), Color(0.4, 0.3, 0.2), 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(0, -H - 66), Vector2(10, -H - 62), Vector2(0, -H - 58)]), Color(1, 0.85, 0.3))
	var t := Time.get_ticks_msec() / 1000.0
	for i in 3:                                         # 탑 둘레 마법 반짝임
		var a := t * 0.8 + i * TAU / 3.0
		var p := Vector2(cos(a) * (W * 0.7), -H * 0.6 + sin(a) * 10.0)
		draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), Color(0.85, 0.7, 1.0, 0.8))
	if sign_text != "":
		WorldText.draw(self, Vector2(0, -H - 76), sign_text, Color(0.9, 0.8, 1.0), 20)


static func randf_from(x: float, y: float) -> float:
	return fposmod(sin(x * 12.9898 + y * 78.233) * 43758.5453, 1.0)


func _door(x: float, fh: float) -> void:
	var door := Color(0.45, 0.28, 0.15)
	draw_rect(Rect2(x - 7, -21, 14, 21), door.darkened(0.35))
	draw_rect(Rect2(x - 6, -20, 12, 20), door)
	draw_rect(Rect2(x - 0.5, -20, 1, 20), door.darkened(0.25))
	draw_rect(Rect2(x - 6, -13, 12, 1), door.darkened(0.25))
	draw_circle(Vector2(x + 3.5, -10), 1.0, Color(1, 0.85, 0.35))
	draw_rect(Rect2(x - 9, 0, 18, 3), Color(0.62, 0.6, 0.57))           # 문 앞 디딤돌


func _barn_door(x: float, fh: float) -> void:
	var door := Color(0.55, 0.2, 0.18)
	var r := Rect2(x - 14, -28, 28, 28)
	draw_rect(r, Color(0.95, 0.93, 0.88))
	draw_rect(r.grow(-2), door)
	draw_line(r.position + Vector2(2, 2), r.end - Vector2(2, 2), Color(0.95, 0.93, 0.88), 2.0)
	draw_line(Vector2(r.end.x - 2, r.position.y + 2), Vector2(r.position.x + 2, r.end.y - 2), Color(0.95, 0.93, 0.88), 2.0)
	draw_rect(Rect2(x - 0.5, -28, 1, 28), Color(0.95, 0.93, 0.88))


func _window(p: Vector2, size: Vector2, flowers: bool) -> void:
	var lit := Game.darkness("outdoor").a > 0.3           # 저녁·밤: 창문에 따뜻한 불빛
	draw_rect(Rect2(p - Vector2(1.5, 1.5), size + Vector2(3, 3)), Color(0.4, 0.26, 0.15))
	draw_rect(Rect2(p, size), Color(1, 0.82, 0.42) if lit else Color(0.62, 0.82, 0.95))
	draw_rect(Rect2(p, Vector2(size.x, size.y * 0.4)), Color(1, 0.92, 0.6) if lit else Color(0.78, 0.9, 1.0))
	draw_rect(Rect2(p + Vector2(size.x / 2.0 - 0.5, 0), Vector2(1, size.y)), Color(0.4, 0.26, 0.15))
	draw_rect(Rect2(p + Vector2(0, size.y / 2.0 - 0.5), Vector2(size.x, 1)), Color(0.4, 0.26, 0.15))
	if flowers:
		draw_rect(Rect2(p + Vector2(-2, size.y + 1), Vector2(size.x + 4, 3)), Color(0.5, 0.32, 0.18))
		for i in 4:
			var c: Color = [Color(1, 0.45, 0.55), Color(1, 0.85, 0.3), Color(1, 1, 1), Color(0.75, 0.55, 1)][i]
			draw_circle(p + Vector2(1.5 + i * (size.x - 3) / 3.0, size.y + 0.5), 1.5, c)
