# 뭉게구름: 동그라미를 겹쳐 만든 구름 여러 개 (Parallax2D의 autoscroll로 천천히 흘러감)
@tool
extends Node2D

## 이 너비마다 구름 무리가 반복됨 (Parallax2D repeat_size와 같게)
@export var width := 1400.0:
	set(v):
		width = v
		queue_redraw()
@export var count := 8:
	set(v):
		count = v
		queue_redraw()
@export var top_y := -200.0
@export var bottom_y := -120.0
@export var seed_value := 3:
	set(v):
		seed_value = v
		queue_redraw()


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in count:
		var center := Vector2((i + rng.randf_range(0.1, 0.9)) * width / count, rng.randf_range(top_y, bottom_y))
		var scale := rng.randf_range(0.7, 1.3)
		var puffs: Array[Vector3] = []          # (x, y, 반지름)
		var n := rng.randi_range(4, 6)
		for j in n:
			var t := (float(j) / (n - 1)) - 0.5
			puffs.append(Vector3(t * 34 * scale, -absf(sin(t * PI + 1.6)) * 7 * scale - rng.randf() * 3, rng.randf_range(6, 10) * scale))
		# 아래쪽 그림자 -> 흰 몸통 -> 위쪽 하이라이트
		for p in puffs:
			draw_circle(center + Vector2(p.x, p.y + 2), p.z, Color(0.82, 0.87, 0.95, 0.9))
		for p in puffs:
			draw_circle(center + Vector2(p.x, p.y), p.z, Color(1, 1, 1, 0.95))
		draw_rect(Rect2(center.x - 17 * scale, center.y - 1, 34 * scale, 5 * scale), Color(1, 1, 1, 0.95))
		for p in puffs:
			draw_circle(center + Vector2(p.x - p.z * 0.25, p.y - p.z * 0.35), p.z * 0.45, Color(1, 1, 1, 0.6))
