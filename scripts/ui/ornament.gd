# 장식선: 가운데 마름모 + 양쪽으로 옅어지는 금색 선 (제목 아래 등에 사용)
@tool
extends Control

@export var color := Color(0.85, 0.65, 0.32):
	set(v):
		color = v
		queue_redraw()
## 가운데 마름모 없이 선만
@export var line_only := false:
	set(v):
		line_only = v
		queue_redraw()
## 선이 옅어지는 방향 (0 양쪽, -1 왼쪽으로, 1 오른쪽으로)
@export_range(-1, 1) var fade_direction := 0:
	set(v):
		fade_direction = v
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(0, 14)
	resized.connect(queue_redraw)


func _draw() -> void:
	var y := size.y / 2.0
	var mid := size.x / 2.0
	var clear := Color(color, 0.0)
	var left_far := clear if fade_direction <= 0 else color
	var right_far := clear if fade_direction >= 0 else color
	var gap := 0.0 if line_only else 10.0
	_line(Vector2(0, y), Vector2(mid - gap, y), left_far, color)
	_line(Vector2(mid + gap, y), Vector2(size.x, y), color, right_far)
	if not line_only:
		draw_colored_polygon(PackedVector2Array([Vector2(mid, y - 5), Vector2(mid + 5, y), Vector2(mid, y + 5), Vector2(mid - 5, y)]), color)
		draw_colored_polygon(PackedVector2Array([Vector2(mid, y - 2), Vector2(mid + 2, y), Vector2(mid, y + 2), Vector2(mid - 2, y)]), color.lightened(0.4))


func _line(a: Vector2, b: Vector2, ca: Color, cb: Color) -> void:
	draw_polygon(PackedVector2Array([a + Vector2(0, -1), b + Vector2(0, -1), b + Vector2(0, 1), a + Vector2(0, 1)]),
		PackedColorArray([ca, cb, cb, ca]))
