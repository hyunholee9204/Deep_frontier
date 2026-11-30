# 하늘 배경: 위는 진한 파랑에서 지평선은 밝은 하늘색으로 변하는 그라데이션 + 해와 햇무리
# 화면에 고정된 CanvasLayer(맨 뒤) 안에 두고 화면 전체를 채움
@tool
extends Control

@export var top_color := Color(0.32, 0.56, 0.9):
	set(v):
		top_color = v
		queue_redraw()
@export var horizon_color := Color(0.82, 0.91, 0.98):
	set(v):
		horizon_color = v
		queue_redraw()
@export var sun_color := Color(1, 0.95, 0.75):
	set(v):
		sun_color = v
		queue_redraw()
@export var glow_color := Color(1, 0.97, 0.85, 0.035):
	set(v):
		glow_color = v
		queue_redraw()
@export var sun_radius := 34.0:
	set(v):
		sun_radius = v
		queue_redraw()
## 해 위치 (화면 비율)
@export var sun_position := Vector2(0.8, 0.17):
	set(v):
		sun_position = v
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var s := size
	var mid := s.y * 0.65
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), Vector2(s.x, mid), Vector2(0, mid)]),
		PackedColorArray([top_color, top_color, horizon_color, horizon_color]))
	draw_rect(Rect2(0, mid, s.x, s.y - mid), horizon_color)

	var sun := Vector2(s.x * sun_position.x, s.y * sun_position.y)
	for i in range(7, 0, -1):          # 햇무리
		draw_circle(sun, sun_radius + i * 20, glow_color)
	draw_circle(sun, sun_radius, sun_color)
	draw_circle(sun, sun_radius * 0.8, sun_color.lightened(0.5))
