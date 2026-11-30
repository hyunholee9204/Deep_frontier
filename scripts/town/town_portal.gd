# 마을 입구 (위에서 내려다보기): 광산 입구(절벽에 뚫린 갱도), 던전 동굴, 표지판, 건물 문(보이지 않음)
# 동작(이동·광산 선택·던전 선택·잠긴 메시지)은 Portal 그대로
class_name TownPortal
extends Portal

## 큰 길안내판 (기둥 두 개 + 넓은 판자 + 랜턴). 멀리서도 잘 보이게
var big := false


func _ready() -> void:
	super()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(70, 44) if big else Vector2(30, 24)
	shape.shape = rect
	shape.position = Vector2(0, 12) if big else Vector2(0, -4)
	add_child(shape)
	if big:
		set_process(true)
		for x in [-26.0, 26.0]:
			var body := StaticBody2D.new()
			var s := CollisionShape2D.new()
			var r := RectangleShape2D.new()
			r.size = Vector2(5, 3)
			s.shape = r
			s.position = Vector2(x, -1.5)
			body.add_child(s)
			add_child(body)
	elif style == Style.SIGN:
		var body := StaticBody2D.new()
		var s := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(4, 3)
		s.shape = r
		s.position = Vector2(0, -1.5)
		body.add_child(s)
		add_child(body)


func _process(delta: float) -> void:
	if big:
		_time += delta
		queue_redraw()
	else:
		super(delta)


func _draw() -> void:
	match style:
		Style.MINE:
			_draw_mine_mouth()
		Style.CAVE:
			_draw_cave_mouth()
		Style.SIGN:
			if big:
				_draw_big_sign()
			else:
				_draw_signpost()


# 큰 길안내판: 굵은 기둥 두 개 + 지붕 달린 넓은 판자 + 화살표 + 양쪽 랜턴 (밤에 빛남)
func _draw_big_sign() -> void:
	var wood := Color(0.5, 0.32, 0.17)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, 34, Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2.ZERO)
	for x in [-26.0, 26.0]:
		draw_rect(Rect2(x - 2.5, -40, 5, 40), wood.darkened(0.15))
		draw_rect(Rect2(x - 2.5, -40, 1.5, 40), wood.lightened(0.1))
	var board := Rect2(-34, -44, 68, 22)
	draw_rect(board.grow(1.5), wood.darkened(0.5))
	draw_rect(board, Color(0.72, 0.5, 0.28))
	for i in 3:
		draw_rect(Rect2(board.position.x, board.position.y + 7 + i * 7, board.size.x, 0.8), Color(0.55, 0.36, 0.2))
	# 작은 지붕
	draw_colored_polygon(PackedVector2Array([Vector2(-38, -45), Vector2(0, -53), Vector2(38, -45), Vector2(38, -43), Vector2(-38, -43)]), Color(0.42, 0.22, 0.14))
	WorldText.draw(self, Vector2(-4, -36.5), label_text.trim_suffix(" →"), Color(1, 0.96, 0.85), 22)
	draw_colored_polygon(PackedVector2Array([Vector2(22, -29.5), Vector2(29, -33), Vector2(22, -36.5)]), Color(1, 0.85, 0.35))
	draw_rect(Rect2(16, -34, 6, 2), Color(1, 0.85, 0.35))
	# 랜턴
	var lit := Game.darkness("outdoor").a > 0.2
	var flicker := 0.85 + 0.15 * sin(_time * 7.0)
	for x in [-26.0, 26.0]:
		var p := Vector2(x, -18)
		draw_line(p + Vector2(0, -4), p + Vector2(0, -1), Color(0.2, 0.2, 0.22), 1.0)
		if lit:
			draw_circle(p + Vector2(0, 3), 11.0 * flicker, Color(1, 0.75, 0.35, 0.18))
		draw_rect(Rect2(p.x - 2.5, p.y - 1, 5, 7), Color(0.2, 0.2, 0.22))
		draw_rect(Rect2(p.x - 1.5, p.y, 3, 5), Color(1, 0.85, 0.45, flicker) if lit else Color(0.75, 0.65, 0.45))


# 절벽 앞면에 뚫린 갱도: 나무 버팀목, 어두운 입구, 밖으로 나온 레일, 랜턴
func _draw_mine_mouth() -> void:
	var flicker := 0.85 + 0.15 * sin(_time * 8.0) * sin(_time * 3.3)
	draw_rect(Rect2(-12, -26, 24, 24), Color(0.08, 0.06, 0.05))
	draw_rect(Rect2(-9, -22, 18, 20), Color(0.03, 0.02, 0.02))
	var wood := Color(0.5, 0.32, 0.17)
	draw_rect(Rect2(-14, -28, 4, 28), wood)
	draw_rect(Rect2(10, -28, 4, 28), wood)
	draw_rect(Rect2(-16, -31, 32, 5), wood.lightened(0.1))
	draw_rect(Rect2(-16, -31, 32, 1), wood.lightened(0.3))
	# 레일
	for x in [-5.0, 4.0]:
		draw_line(Vector2(x, -6), Vector2(x * 1.4, 10), Color(0.45, 0.42, 0.4), 1.2)
	for i in 4:
		var y := -4.0 + i * 4.0
		draw_rect(Rect2(-8 - i, y, 16 + i * 2, 1.5), Color(0.4, 0.27, 0.15))
	# 랜턴
	draw_circle(Vector2(-14, -20), 12.0 * flicker, Color(1, 0.75, 0.3, 0.1))
	draw_rect(Rect2(-16.5, -23, 5, 6), Color(1, 0.8, 0.35, flicker))
	draw_rect(Rect2(-16.5, -23, 5, 1), Color(0.25, 0.25, 0.28))
	WorldText.draw(self, Vector2(0, -40), label_text, Color(1, 0.92, 0.7), 20)


# 바위 절벽의 어두운 동굴: 들쭉날쭉한 입구, 횃불, 안쪽에서 빛나는 눈
func _draw_cave_mouth() -> void:
	var flicker := 0.8 + 0.2 * sin(_time * 11.0) * sin(_time * 4.1)
	var rock := Color(0.34, 0.31, 0.36)
	draw_colored_polygon(PackedVector2Array([Vector2(-18, 0), Vector2(-16, -18), Vector2(-9, -30), Vector2(0, -33),
		Vector2(9, -30), Vector2(16, -18), Vector2(18, 0)]), rock)
	draw_colored_polygon(PackedVector2Array([Vector2(-12, 0), Vector2(-11, -15), Vector2(-5, -24), Vector2(3, -25),
		Vector2(10, -16), Vector2(12, 0)]), Color(0.04, 0.03, 0.05))
	var eye := Color(1, 0.25, 0.15, 0.6 + 0.4 * absf(sin(_time * 0.8)))
	draw_rect(Rect2(-4, -14, 2, 1.5), eye)
	draw_rect(Rect2(2, -14, 2, 1.5), eye)
	for side in [-1.0, 1.0]:
		var p := Vector2(side * 22.0, -14)
		draw_circle(p + Vector2(0, -6), 10.0 * flicker, Color(1, 0.5, 0.2, 0.12))
		draw_rect(Rect2(p.x - 1, p.y, 2, 12), Color(0.35, 0.24, 0.15))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-3, 0), p + Vector2(0, -8 * flicker), p + Vector2(3, 0)]), Color(1, 0.55, 0.2))
	# 해골 표지
	draw_circle(Vector2(0, -38), 3.5, Color(0.9, 0.88, 0.8))
	draw_rect(Rect2(-1.8, -39, 1.2, 1.2), Color(0.1, 0.05, 0.05))
	draw_rect(Rect2(0.6, -39, 1.2, 1.2), Color(0.1, 0.05, 0.05))
	WorldText.draw(self, Vector2(0, -48), label_text, Color(1, 0.6, 0.5), 20)


func _draw_signpost() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 5, Color(0, 0, 0, 0.2))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-1.5, -22, 3, 22), Color(0.45, 0.3, 0.18))
	var w := maxf(34.0, label_text.length() * 9.0 + 10.0)
	draw_rect(Rect2(-w / 2.0, -30, w, 12), Color(0.42, 0.27, 0.15))
	draw_rect(Rect2(-w / 2.0 + 1, -29, w - 2, 10), Color(0.6, 0.4, 0.22))
	WorldText.draw(self, Vector2(0, -24), label_text, Color(1, 0.95, 0.8), 20)
