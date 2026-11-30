# 땅 꾸미기: 풀잎, 들꽃, 마을 가운데 돌길, 흙 속의 돌멩이와 얼룩
# (땅의 충돌과 기본 색은 Ground의 StaticBody2D / Polygon2D 그대로 - 이 노드는 그림만 덧그림)
@tool
extends Node2D

@export var width := 1900.0:
	set(v):
		width = v
		queue_redraw()
@export var depth := 64.0
## 돌길 구간
@export var path_from := 250.0:
	set(v):
		path_from = v
		queue_redraw()
@export var path_to := 1680.0:
	set(v):
		path_to = v
		queue_redraw()
@export var seed_value := 11:
	set(v):
		seed_value = v
		queue_redraw()

const GRASS := Color(0.36, 0.63, 0.3)
const GRASS_DARK := Color(0.25, 0.48, 0.23)
const DIRT := Color(0.45, 0.3, 0.18)
const FLOWERS: Array[Color] = [Color(1, 1, 1), Color(1, 0.88, 0.3), Color(1, 0.6, 0.75), Color(0.65, 0.75, 1)]


func _on_path(x: float) -> bool:
	return x > path_from and x < path_to


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	# 흙: 아래로 갈수록 어둡게 + 얼룩 + 돌멩이
	draw_polygon(PackedVector2Array([Vector2(0, 6), Vector2(width, 6), Vector2(width, depth), Vector2(0, depth)]),
		PackedColorArray([DIRT.lightened(0.04), DIRT.lightened(0.04), DIRT.darkened(0.35), DIRT.darkened(0.35)]))
	for i in int(width / 4):
		var p := Vector2(rng.randf() * width, rng.randf_range(8, depth - 2))
		var c := DIRT.darkened(0.2) if rng.randf() < 0.6 else DIRT.lightened(0.12)
		draw_rect(Rect2(p, Vector2(rng.randi_range(1, 2), 1)), c)
	for i in int(width / 70):     # 흙에 박힌 작은 돌 (납작하고 모난 모양)
		var p := Vector2(rng.randf() * width, rng.randf_range(12, depth - 6))
		var w := rng.randf_range(2, 4)
		var c := Color(0.46, 0.43, 0.4).lerp(Color(0.55, 0.5, 0.45), rng.randf())
		draw_rect(Rect2(p, Vector2(w, 1.5)), c)
		draw_rect(Rect2(p + Vector2(0.5, -0.8), Vector2(w - 1, 0.8)), c.lightened(0.12))

	# 풀밭 (돌길 밖)
	draw_rect(Rect2(0, 0, width, 6), GRASS)
	var x := 0.0
	while x < width:
		draw_circle(Vector2(x, 6), 1.6, GRASS_DARK)      # 풀밭 아래 가장자리를 들쭉날쭉하게
		x += 3.0

	# 돌길
	draw_rect(Rect2(path_from, 0, path_to - path_from, 5), Color(0.5, 0.44, 0.38))
	x = path_from + 1
	var row_offset := false
	while x < path_to - 2:
		var w := rng.randf_range(5, 8)
		var stone := Color(0.66, 0.6, 0.53).darkened(rng.randf() * 0.18)
		draw_rect(Rect2(x, 0.5, w - 1, 2), stone)
		draw_rect(Rect2(x + (2.5 if row_offset else 0.0), 2.8, w - 1, 2), stone.darkened(0.12))
		draw_rect(Rect2(x, 0.5, w - 1, 0.6), stone.lightened(0.15))
		x += w
		row_offset = not row_offset

	# 풀잎과 들꽃 (돌길 위에는 가장자리에만 조금)
	x = 0.0
	while x < width:
		var on_path := _on_path(x)
		if not on_path or rng.randf() < 0.04:
			var h := rng.randf_range(1.5, 4.5)
			var lean := rng.randf_range(-1.2, 1.2)
			var c := GRASS.lightened(0.12) if rng.randf() < 0.5 else GRASS_DARK
			draw_line(Vector2(x, 0.5), Vector2(x + lean, -h), c, 1.0)
			if not on_path and rng.randf() < 0.05:
				draw_rect(Rect2(x + lean - 0.5, -h - 1, 2, 2), FLOWERS[rng.randi() % FLOWERS.size()])
		x += rng.randf_range(1.2, 2.6)
