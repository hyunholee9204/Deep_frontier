# 숲이 있는 언덕: 부드럽게 굽이치는 언덕 + 능선을 따라 늘어선 나무 실루엣
@tool
extends Node2D

@export var from_x := -400.0
@export var to_x := 2400.0
@export var height := 46.0:
	set(v):
		height = v
		queue_redraw()
@export var hill_color := Color(0.46, 0.67, 0.43):
	set(v):
		hill_color = v
		queue_redraw()
@export var tree_color := Color(0.33, 0.53, 0.35):
	set(v):
		tree_color = v
		queue_redraw()
@export var seed_value := 7:
	set(v):
		seed_value = v
		queue_redraw()


func _hill(x: float, phase: Vector2) -> float:
	return -height * (0.55 + 0.3 * sin(x * 0.012 + phase.x) + 0.15 * sin(x * 0.031 + phase.y))


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var phase := Vector2(rng.randf() * TAU, rng.randf() * TAU)

	# 나무 (언덕보다 먼저 그려서 언덕 능선 뒤에서 솟아 보이게)
	var x := from_x
	while x < to_x:
		var y := _hill(x, phase) + 3
		var r := rng.randf_range(6, 11)
		if rng.randf() < 0.35:     # 뾰족한 침엽수
			draw_colored_polygon(PackedVector2Array([Vector2(x - r * 0.7, y), Vector2(x, y - r * 2.4), Vector2(x + r * 0.7, y)]), tree_color.darkened(0.08))
		else:                      # 둥근 활엽수
			draw_circle(Vector2(x, y - r * 0.8), r, tree_color)
			draw_circle(Vector2(x - r * 0.3, y - r * 1.1), r * 0.55, tree_color.lightened(0.07))
		x += rng.randf_range(9, 22)

	var points := PackedVector2Array([Vector2(from_x, 40)])
	var colors := PackedColorArray([hill_color.darkened(0.15)])
	x = from_x
	while x <= to_x:
		points.append(Vector2(x, _hill(x, phase)))
		colors.append(hill_color.lightened(0.05))
		x += 6.0
	points.append(Vector2(to_x, 40))
	colors.append(hill_color.darkened(0.15))
	draw_polygon(points, colors)
