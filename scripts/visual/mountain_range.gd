# 산맥: 사인파를 겹쳐 만든 능선 + 아래로 갈수록 옅어지는 색(대기 원근감) + 높은 봉우리의 눈
# 시차 스크롤(Parallax2D) 안에 두면 멀리 있는 것처럼 천천히 움직임
@tool
extends Node2D

@export var from_x := -400.0
@export var to_x := 2200.0
@export var height := 140.0:
	set(v):
		height = v
		queue_redraw()
@export var color := Color(0.55, 0.65, 0.8):
	set(v):
		color = v
		queue_redraw()
## 아래쪽이 섞여 들어갈 안개 색 (보통 지평선 하늘색)
@export var fog_color := Color(0.82, 0.91, 0.98)
@export var snow_color := Color(0.95, 0.97, 1.0, 0.95):
	set(v):
		snow_color = v
		queue_redraw()
@export var snow := true:
	set(v):
		snow = v
		queue_redraw()
## 능선 모양을 바꾸는 번호
@export var seed_value := 1:
	set(v):
		seed_value = v
		queue_redraw()
## 클수록 봉우리가 촘촘함
@export var frequency := 1.0:
	set(v):
		frequency = v
		queue_redraw()


func _ridge(x: float, phase: Vector3) -> float:
	var f := frequency
	var n := 0.6 * sin(x * 0.009 * f + phase.x) + 0.3 * sin(x * 0.023 * f + phase.y) + 0.12 * sin(x * 0.061 * f + phase.z)
	var n01 := clampf((n + 1.02) / 2.04, 0.0, 1.0)
	return -height * (0.3 + 0.7 * n01 * n01)


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var phase := Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)

	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var bottom := 30.0
	points.append(Vector2(from_x, bottom))
	colors.append(color.lerp(fog_color, 0.55))
	var x := from_x
	while x <= to_x:
		var y := _ridge(x, phase)
		points.append(Vector2(x, y))
		colors.append(color.lerp(Color.WHITE, 0.06 * (-y / height)))
		x += 6.0
	points.append(Vector2(to_x, bottom))
	colors.append(color.lerp(fog_color, 0.55))
	draw_polygon(points, colors)

	# 눈 덮인 봉우리
	if snow:
		var line := -height * 0.66
		var cut := PackedVector2Array([Vector2(from_x, -height * 2), Vector2(to_x, -height * 2), Vector2(to_x, line), Vector2(from_x, line)])
		for piece in Geometry2D.intersect_polygons(points, cut):
			draw_colored_polygon(piece, snow_color)
