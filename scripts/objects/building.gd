# 마을 건물: 돌 기초, 벽(판자·나무 골조·돌벽), 기와 지붕, 굴뚝 연기, 덧문과 화분이 있는 창문, 문, 걸이 간판
# style 에 따라 가게마다 특징이 다름 (잡화점: 줄무늬 차양 / 대장간: 돌벽과 화덕 불빛 / 수리점: 걸린 공구 / 창고: 큰 이중문)
# 인스펙터에서 크기, 색, 간판 글자, 스타일을 바꾸면 에디터에서 바로 보임
@tool
extends Node2D

enum Style { HOUSE, SHOP, SMITHY, WORKSHOP, WAREHOUSE }

@export var size := Vector2(100, 64):
	set(value):
		size = value
		queue_redraw()
@export var wall_color := Color(0.86, 0.76, 0.6):
	set(value):
		wall_color = value
		queue_redraw()
@export var roof_color := Color(0.6, 0.26, 0.2):
	set(value):
		roof_color = value
		queue_redraw()
@export var sign_text := "":
	set(value):
		sign_text = value
		queue_redraw()
@export var has_chimney := false:
	set(value):
		has_chimney = value
		queue_redraw()
@export var style: Style = Style.HOUSE:
	set(value):
		style = value
		queue_redraw()
## 잡화점 차양 색
@export var accent_color := Color(0.85, 0.3, 0.3):
	set(value):
		accent_color = value
		queue_redraw()

const TIMBER := Color(0.4, 0.27, 0.16)
const FOUNDATION := Color(0.52, 0.5, 0.48)

var _time := 0.0


func _process(delta: float) -> void:
	# 굴뚝 연기와 화덕 불빛만 움직이므로 그런 건물만 다시 그림
	if Engine.is_editor_hint() or not (has_chimney or style == Style.SMITHY):
		return
	_time += delta
	queue_redraw()


# 바닥 중앙이 (0, 0)
func _draw() -> void:
	var w := size.x
	var h := size.y
	var half := w / 2.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x)

	# 땅에 지는 그림자
	draw_rect(Rect2(-half - 6, -1, w + 12, 3), Color(0, 0, 0, 0.18))

	if has_chimney:
		_draw_chimney(half, h)

	_draw_walls(w, h, half, rng)
	_draw_roof(w, h, half)

	if style == Style.WAREHOUSE:
		_draw_warehouse(w, h, half)
		if sign_text != "":
			_draw_sign(h)
		return

	# 창문
	if w >= 80:
		var win_y := -h + 16
		var spots := [-half + 9] if style == Style.WORKSHOP else [-half + 9, half - 27]   # 수리점 오른쪽은 공구 자리
		for wx in spots:
			_draw_window(Vector2(wx, win_y))
	if style == Style.SMITHY:
		_draw_forge(Vector2(-half + 8, -26))

	_draw_door()
	if style == Style.SHOP:
		_draw_awning(half, h)
	if style == Style.WORKSHOP:
		_draw_tools(half)
	if sign_text != "":
		_draw_sign(h)


func _draw_walls(w: float, h: float, half: float, rng: RandomNumberGenerator) -> void:
	# 돌 기초
	draw_rect(Rect2(-half - 2, -7, w + 4, 7), FOUNDATION)
	var x := -half - 2
	var row := 0
	while x < half + 2:
		var sw := rng.randf_range(6, 10)
		draw_rect(Rect2(x + 0.5, -6.5, sw - 1, 3), FOUNDATION.lightened(rng.randf() * 0.12))
		draw_rect(Rect2(x + 3.5, -3.2, sw - 1, 3), FOUNDATION.darkened(rng.randf() * 0.12))
		x += sw
		row += 1

	var wall := Rect2(-half, -h, w, h - 7)
	if style == Style.SMITHY:
		# 돌벽: 엇갈린 벽돌
		draw_rect(wall, wall_color.darkened(0.15))
		var y := -h
		var offset := false
		while y < -7:
			var bx := -half + (5.0 if offset else 0.0)
			while bx < half:
				var bw := minf(10.0, half - bx)
				draw_rect(Rect2(bx + 0.5, y + 0.5, bw - 1, 4), wall_color.darkened(rng.randf() * 0.1))
				bx += 10.0
			y += 5.0
			offset = not offset
		draw_rect(Rect2(-half, -h, 3, h - 7), wall_color.darkened(0.3))
		draw_rect(Rect2(half - 3, -h, 3, h - 7), wall_color.darkened(0.3))
	else:
		# 판자 벽 + 나무 골조
		draw_rect(wall, wall_color)
		var y := -h + 6.0
		while y < -7:
			draw_line(Vector2(-half, y), Vector2(half, y), wall_color.darkened(0.07), 1.0)
			y += 6.0
		draw_rect(Rect2(-half, -h, w, 3), TIMBER)                   # 윗 들보
		draw_rect(Rect2(-half, -10, w, 3), TIMBER)                  # 아랫 들보
		for px in [-half, half - 3, -1.5]:
			draw_rect(Rect2(px, -h, 3, h - 7), TIMBER)              # 기둥
		if style == Style.HOUSE:   # 대각선 버팀목
			draw_line(Vector2(-half + 3, -h + 3), Vector2(-half + 14, -h + 14), TIMBER, 2.0)
			draw_line(Vector2(half - 3, -h + 3), Vector2(half - 14, -h + 14), TIMBER, 2.0)


func _draw_roof(w: float, h: float, half: float) -> void:
	var peak := Vector2(0, -h - h * 0.55)
	var left := Vector2(-half - 9, -h + 1)
	var right := Vector2(half + 9, -h + 1)
	draw_colored_polygon(PackedVector2Array([left, peak, right]), roof_color)
	# 기와 줄 (아래로 갈수록 넓어짐)
	var rows := int((left.y - peak.y) / 4.0)
	for i in range(1, rows + 1):
		var t := float(i) / (rows + 1)
		var y := lerpf(peak.y, left.y, t)
		var span := lerpf(0.0, half + 9, t)
		draw_line(Vector2(-span, y), Vector2(span, y), roof_color.darkened(0.2), 1.0)
		var sx := -span + (2.0 if i % 2 == 0 else 0.0)
		while sx < span:
			draw_line(Vector2(sx, y - 3.5), Vector2(sx, y), roof_color.darkened(0.12), 1.0)
			sx += 4.0
	# 빛 받는 왼쪽 면, 테두리, 용마루
	draw_colored_polygon(PackedVector2Array([left, peak, peak + Vector2(0, 6), left + Vector2(6, 0)]), Color(1, 1, 1, 0.08))
	draw_line(left, peak, roof_color.darkened(0.4), 2.0)
	draw_line(peak, right, roof_color.darkened(0.4), 2.0)
	draw_line(left, right, roof_color.darkened(0.45), 2.0)
	draw_rect(Rect2(left.x, left.y, right.x - left.x, 2), Color(0, 0, 0, 0.2))   # 처마 그림자
	# 다락 창
	if w >= 90:
		draw_circle(Vector2(0, peak.y + (left.y - peak.y) * 0.55), 4.0, TIMBER)
		draw_circle(Vector2(0, peak.y + (left.y - peak.y) * 0.55), 3.0, Color(0.98, 0.86, 0.5))


func _draw_chimney(half: float, h: float) -> void:
	var cx := half - 24
	var top := -h - 34
	draw_rect(Rect2(cx, top, 12, 34), Color(0.55, 0.32, 0.25))
	for i in 6:                                                       # 벽돌 줄
		draw_line(Vector2(cx, top + 5 + i * 5), Vector2(cx + 12, top + 5 + i * 5), Color(0.42, 0.24, 0.18), 1.0)
	draw_rect(Rect2(cx - 2, top - 3, 16, 4), Color(0.38, 0.36, 0.36))
	# 연기 (위로 올라가며 커지고 옅어짐)
	for i in 4:
		var t := fposmod(_time * 0.35 + i * 0.25, 1.0)
		var p := Vector2(cx + 6 + sin(t * 5.0 + i) * 4 + t * 10, top - 6 - t * 34)
		draw_circle(p, 3.0 + t * 6.0, Color(0.85, 0.85, 0.88, 0.55 * (1.0 - t)))


func _draw_window(p: Vector2) -> void:
	var size_w := Vector2(18, 15)
	# 덧문
	draw_rect(Rect2(p + Vector2(-5, 0), Vector2(5, size_w.y)), accent_color.darkened(0.25) if style == Style.SHOP else TIMBER.lightened(0.15))
	draw_rect(Rect2(p + Vector2(size_w.x, 0), Vector2(5, size_w.y)), accent_color.darkened(0.25) if style == Style.SHOP else TIMBER.lightened(0.15))
	# 유리 (위는 하늘 반사, 아래는 따뜻한 실내 불빛)
	draw_rect(Rect2(p, size_w), TIMBER)
	draw_polygon(PackedVector2Array([p + Vector2(1, 1), p + Vector2(17, 1), p + Vector2(17, 14), p + Vector2(1, 14)]),
		PackedColorArray([Color(0.75, 0.88, 0.98), Color(0.75, 0.88, 0.98), Color(1, 0.86, 0.52), Color(1, 0.86, 0.52)]))
	draw_line(p + Vector2(3, 3), p + Vector2(7, 3), Color(1, 1, 1, 0.7), 1.0)
	draw_rect(Rect2(p + Vector2(8.5, 1), Vector2(1, 13)), TIMBER)
	draw_rect(Rect2(p + Vector2(1, 7), Vector2(16, 1)), TIMBER)
	# 화분
	draw_rect(Rect2(p + Vector2(-2, size_w.y), Vector2(22, 3)), Color(0.5, 0.32, 0.2))
	var colors := [Color(1, 0.45, 0.5), Color(1, 0.85, 0.3), Color(1, 1, 1), Color(0.7, 0.5, 1)]
	for i in 5:
		draw_circle(p + Vector2(1 + i * 4, size_w.y - 0.5), 1.8, Color(0.3, 0.6, 0.3))
		draw_circle(p + Vector2(1 + i * 4, size_w.y - 1.5), 1.1, colors[(i + int(position.x)) % colors.size()])


func _draw_door() -> void:
	draw_rect(Rect2(-11, -29, 22, 22), TIMBER.darkened(0.2))           # 문틀
	draw_rect(Rect2(-9, -27, 18, 20), Color(0.5, 0.33, 0.2))
	for i in 3:
		draw_line(Vector2(-9 + 6 * (i + 1), -27), Vector2(-9 + 6 * (i + 1), -7), Color(0.42, 0.27, 0.16), 1.0)
	draw_rect(Rect2(-9, -27, 18, 3), Color(0.42, 0.27, 0.16))
	draw_circle(Vector2(5, -16), 1.2, Color(1, 0.85, 0.35))
	draw_rect(Rect2(-12, -7, 24, 2), FOUNDATION.lightened(0.15))        # 문턱 돌


func _draw_sign(h: float) -> void:
	var y := -h + 4
	if style == Style.SHOP:
		y -= 1
	draw_line(Vector2(-22, y - 3), Vector2(22, y - 3), Color(0.25, 0.22, 0.2), 1.5)   # 걸이
	draw_line(Vector2(-18, y - 3), Vector2(-18, y), Color(0.25, 0.22, 0.2), 1.0)
	draw_line(Vector2(18, y - 3), Vector2(18, y), Color(0.25, 0.22, 0.2), 1.0)
	draw_rect(Rect2(-25, y, 50, 12), Color(0.36, 0.23, 0.13))
	draw_rect(Rect2(-24, y + 1, 48, 10), Color(0.48, 0.32, 0.18))
	draw_rect(Rect2(-24, y + 1, 48, 1), Color(0.6, 0.42, 0.25))
	WorldText.draw(self, Vector2(0, y + 6), sign_text, Color(1, 0.92, 0.65), 18)


func _draw_awning(half: float, h: float) -> void:
	# 문 위의 줄무늬 차양
	var y := -34.0
	var left := -half + 4
	var right := half - 4
	var stripe := 8.0
	var x := left
	var i := 0
	while x < right:
		var c := accent_color if i % 2 == 0 else Color(0.97, 0.95, 0.9)
		draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(minf(x + stripe, right), y),
			Vector2(minf(x + stripe, right) + 2, y + 6), Vector2(x + 2, y + 6)]), c)
		draw_circle(Vector2(x + stripe / 2 + 2, y + 6), stripe / 2, c)   # 물결 끝단
		x += stripe
		i += 1
	draw_rect(Rect2(left, y - 1, right - left, 2), accent_color.darkened(0.35))


func _draw_forge(p: Vector2) -> void:
	# 대장간 화덕: 아치형 구멍 + 일렁이는 불빛
	var flicker := 0.85 + 0.15 * sin(_time * 9.0) * sin(_time * 5.3)
	draw_rect(Rect2(p + Vector2(-1, -1), Vector2(22, 19)), Color(0.3, 0.28, 0.27))
	draw_rect(Rect2(p, Vector2(20, 18)), Color(0.12, 0.06, 0.04))
	draw_circle(p + Vector2(10, 12), 9.0 * flicker, Color(1, 0.45, 0.1, 0.35))
	draw_rect(Rect2(p + Vector2(3, 10), Vector2(14, 8)), Color(1, 0.55, 0.15).lerp(Color(1, 0.85, 0.3), flicker - 0.85))
	draw_rect(Rect2(p + Vector2(6, 13), Vector2(8, 5)), Color(1, 0.9, 0.5))
	draw_circle(p + Vector2(10, 8), 18.0, Color(1, 0.5, 0.15, 0.06 * flicker))


func _draw_tools(half: float) -> void:
	# 수리점 벽에 걸린 공구 (망치, 렌치, 톱)
	var base := Vector2(half - 22, -38)
	draw_line(base, base + Vector2(0, 12), Color(0.5, 0.33, 0.2), 1.5)
	draw_rect(Rect2(base + Vector2(-3, -1), Vector2(6, 3)), Color(0.55, 0.55, 0.6))
	draw_line(base + Vector2(8, 0), base + Vector2(8, 12), Color(0.6, 0.6, 0.65), 1.5)
	draw_circle(base + Vector2(8, 0), 2.0, Color(0.6, 0.6, 0.65))
	draw_circle(base + Vector2(8, 0), 0.8, wall_color)
	draw_rect(Rect2(base + Vector2(13, 0), Vector2(4, 12)), Color(0.75, 0.75, 0.8))
	draw_rect(Rect2(base + Vector2(13, -2), Vector2(4, 3)), Color(0.5, 0.33, 0.2))


# 창고: 세로 판자 X자 버팀목이 있는 큰 이중문 + 높은 채광창
func _draw_warehouse(w: float, h: float, half: float) -> void:
	var door_w := 44.0
	var door_h := 38.0
	var frame := TIMBER.darkened(0.15)
	# 채광창 (양쪽 위)
	for wx in [-half + 10, half - 26]:
		draw_rect(Rect2(wx, -h + 8, 16, 8), TIMBER)
		draw_polygon(PackedVector2Array([Vector2(wx + 1, -h + 9), Vector2(wx + 15, -h + 9), Vector2(wx + 15, -h + 15), Vector2(wx + 1, -h + 15)]),
			PackedColorArray([Color(0.75, 0.88, 0.98), Color(0.75, 0.88, 0.98), Color(1, 0.86, 0.52), Color(1, 0.86, 0.52)]))
		for i in 3:
			draw_line(Vector2(wx + 4 + i * 4, -h + 9), Vector2(wx + 4 + i * 4, -h + 15), TIMBER, 1.0)
	# 이중문
	var left := -door_w / 2.0
	var top := -7.0 - door_h
	draw_rect(Rect2(left - 3, top - 3, door_w + 6, door_h + 3), frame)
	var door_color := wall_color.darkened(0.3)
	for side in 2:
		var dx := left + side * door_w / 2.0
		draw_rect(Rect2(dx, top, door_w / 2.0, door_h), door_color)
		for i in range(1, 4):
			draw_line(Vector2(dx + i * door_w / 8.0, top), Vector2(dx + i * door_w / 8.0, top + door_h), door_color.darkened(0.2), 1.0)
		var brace := Color(0.85, 0.82, 0.75)
		draw_rect(Rect2(dx, top, door_w / 2.0, door_h), brace, false, 1.5)
		draw_line(Vector2(dx, top), Vector2(dx + door_w / 2.0, top + door_h), brace, 1.5)
		draw_line(Vector2(dx + door_w / 2.0, top), Vector2(dx, top + door_h), brace, 1.5)
	draw_rect(Rect2(-2, top + door_h / 2.0 - 2, 4, 4), Color(0.3, 0.3, 0.32))        # 빗장
	draw_rect(Rect2(-door_w / 2.0 - 4, -7, door_w + 8, 2), FOUNDATION.lightened(0.15))   # 문턱
