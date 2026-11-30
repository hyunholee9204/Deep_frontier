# 타이틀 문양: 엇갈린 곡괭이 두 자루 + 가운데 반짝이는 보석
@tool
extends Control

## 문양 크기 배율
@export var draw_scale := 1.5:
	set(v):
		draw_scale = v
		queue_redraw()

var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	queue_redraw()


func _pickaxe(c: Vector2, angle: float) -> void:
	draw_set_transform(c, angle, Vector2(draw_scale, draw_scale))
	draw_rect(Rect2(-3, -6, 6, 58), Color(0.25, 0.14, 0.07))          # 자루 테두리
	draw_rect(Rect2(-2, -5, 4, 56), Color(0.62, 0.4, 0.2))
	draw_rect(Rect2(-2, -5, 1.5, 56), Color(0.75, 0.52, 0.3))
	var head := PackedVector2Array([Vector2(-30, 8), Vector2(-14, -6), Vector2(0, -10), Vector2(14, -6), Vector2(30, 8),
		Vector2(26, 10), Vector2(12, 0), Vector2(0, -3), Vector2(-12, 0), Vector2(-26, 10)])
	draw_colored_polygon(head, Color(0.28, 0.27, 0.3))
	var inner := PackedVector2Array()
	for p in head:
		inner.append(p * 0.86 + Vector2(0, -0.5))
	draw_colored_polygon(inner, Color(0.72, 0.74, 0.8))
	draw_line(Vector2(-20, 1), Vector2(0, -6), Color(0.92, 0.94, 1), 1.5)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	var c := size / 2.0 + Vector2(0, -6) * draw_scale
	var k := draw_scale
	_pickaxe(c + Vector2(-10, 4) * k, -0.65)
	_pickaxe(c + Vector2(10, 4) * k, 0.65)
	# 보석 + 반짝임
	var glow := 0.6 + 0.4 * sin(_time * 2.2)
	draw_circle(c + Vector2(0, 14) * k, 16.0 * k, Color(1, 0.8, 0.3, 0.15 * glow))
	var gem := PackedVector2Array([c + Vector2(0, 4) * k, c + Vector2(9, 12) * k, c + Vector2(0, 26) * k, c + Vector2(-9, 12) * k])
	draw_colored_polygon(gem, Color(0.95, 0.7, 0.15))
	draw_colored_polygon(PackedVector2Array([gem[0], gem[1], c + Vector2(0, 14) * k, gem[3]]), Color(1, 0.9, 0.5))
	draw_polyline(PackedVector2Array([gem[0], gem[1], gem[2], gem[3], gem[0]]), Color(0.45, 0.25, 0.05), 1.5 * k)
	var star := c + Vector2(6, 8) * k
	var s := 4.0 * glow * k
	draw_line(star + Vector2(-s, 0), star + Vector2(s, 0), Color(1, 1, 0.9, glow), 1.5 * k)
	draw_line(star + Vector2(0, -s), star + Vector2(0, s), Color(1, 1, 0.9, glow), 1.5 * k)
