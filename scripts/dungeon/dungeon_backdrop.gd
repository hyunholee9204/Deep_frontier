# 던전 뒷벽 장식: 횃불(일렁이는 빛) + 세계마다 다른 장식 (버팀목, 버섯, 묘비, 거미줄, 용암, 고드름, 기둥, 덩굴, 수정, 깃발)
# + 방 바닥의 함정 그림 (용암, 독 웅덩이, 거미줄, 포자 안개, 가시 함정, 빙판)
extends Node2D

var _dungeon: Node
var _torches: Array[Vector2] = []
var _decor: Array = []            # [종류, 위치, 크기]
var _time := 0.0
var _world := 0


func setup(dungeon: Node) -> void:
	_dungeon = dungeon
	_world = DungeonData.world_of(dungeon.stage)
	var tile: int = dungeon.TILE
	var floor_y: float = dungeon.FLOOR_ROW * tile
	var rng := RandomNumberGenerator.new()
	rng.seed = dungeon.stage * 13 + 5
	# 입구 방
	_torches.append(Vector2((dungeon.WALL_W + 8) * tile, floor_y - 64))
	for room in dungeon.rooms:
		var x0: float = room["x0"] * tile
		var x1: float = room["x1"] * tile
		var top_y: float = room["top"] * tile
		var x := x0 + 48.0
		while x < x1 - 40.0:
			_torches.append(Vector2(x, maxf(top_y + 22.0, floor_y - 72.0 - rng.randf_range(0, 24))))
			x += 112.0
		for i in 7:
			_decor.append([_world, Vector2(rng.randf_range(x0 + 8, x1 - 8), floor_y), rng.randf_range(0.7, 1.3)])
		# 천장 장식 (고드름, 거미줄, 덩굴, 수정, 깃발)
		for i in 4:
			_decor.append([100 + _world, Vector2(rng.randf_range(x0 + 10, x1 - 10), top_y), rng.randf_range(0.7, 1.3)])



func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if _dungeon == null:
		return
	var accent: Color = _dungeon.accent
	for room in _dungeon.rooms:
		for h in room["hazard_list"]:
			_draw_hazard(h)
	for d in _decor:
		_draw_decor(d[0], d[1], d[2], accent)
	for i in _torches.size():
		var p := _torches[i]
		var flicker := 0.85 + 0.15 * sin(_time * 9.0 + i * 1.7) * sin(_time * 4.1 + i)
		draw_circle(p + Vector2(0, -6), 34.0 * flicker, Color(accent, 0.05))
		draw_circle(p + Vector2(0, -6), 20.0 * flicker, Color(accent, 0.07))
		draw_rect(Rect2(p.x - 1.5, p.y - 3, 3, 9), Color(0.35, 0.24, 0.15))                    # 손잡이
		draw_rect(Rect2(p.x - 3, p.y - 4, 6, 2), Color(0.3, 0.3, 0.32))                         # 받침
		draw_colored_polygon(PackedVector2Array([Vector2(p.x - 3, p.y - 4), Vector2(p.x, p.y - 13 * flicker), Vector2(p.x + 3, p.y - 4)]), accent)
		draw_colored_polygon(PackedVector2Array([Vector2(p.x - 1.5, p.y - 4), Vector2(p.x, p.y - 9 * flicker), Vector2(p.x + 1.5, p.y - 4)]), Color(1, 0.95, 0.75))


func _draw_decor(kind: int, p: Vector2, s: float, accent: Color) -> void:
	match kind:
		0:   # 갱도 버팀목
			var wood := Color(0.32, 0.22, 0.14)
			draw_rect(Rect2(p.x - 2, p.y - 48 * s, 3, 48 * s), wood)
			draw_rect(Rect2(p.x - 10, p.y - 48 * s, 20, 3), wood.lightened(0.1))
		1:   # 빛나는 버섯
			draw_rect(Rect2(p.x - 1, p.y - 6 * s, 2, 6 * s), Color(0.85, 0.8, 0.7))
			draw_circle(Vector2(p.x, p.y - 6 * s), 4.0 * s, Color(accent, 0.85))
			draw_circle(Vector2(p.x, p.y - 6 * s), 9.0 * s, Color(accent, 0.08))
		2:   # 묘비
			var stone := Color(0.4, 0.4, 0.44)
			draw_rect(Rect2(p.x - 4 * s, p.y - 10 * s, 8 * s, 10 * s), stone)
			draw_circle(Vector2(p.x, p.y - 10 * s), 4 * s, stone)
			draw_line(Vector2(p.x, p.y - 12 * s), Vector2(p.x, p.y - 5 * s), stone.darkened(0.4), 1.0)
			draw_line(Vector2(p.x - 2 * s, p.y - 10 * s), Vector2(p.x + 2 * s, p.y - 10 * s), stone.darkened(0.4), 1.0)
		3:   # 알 무더기
			for k in 3:
				draw_circle(Vector2(p.x + (k - 1) * 3.5 * s, p.y - 2.5 * s), 2.6 * s, Color(0.85, 0.85, 0.8, 0.8))
		4:   # 용암 웅덩이 빛
			draw_rect(Rect2(p.x - 10 * s, p.y - 1, 20 * s, 1), Color(1, 0.5, 0.1, 0.8))
			draw_circle(Vector2(p.x, p.y), 12 * s, Color(1, 0.4, 0.1, 0.08))
		5:   # 얼음 덩이
			draw_colored_polygon(PackedVector2Array([Vector2(p.x - 5 * s, p.y), Vector2(p.x - 2 * s, p.y - 9 * s), Vector2(p.x + 3 * s, p.y - 6 * s), Vector2(p.x + 5 * s, p.y)]), Color(0.7, 0.9, 1.0, 0.7))
		6:   # 부서진 기둥
			var stone := Color(0.5, 0.45, 0.35)
			draw_rect(Rect2(p.x - 4, p.y - 26 * s, 8, 26 * s), stone)
			draw_rect(Rect2(p.x - 6, p.y - 3, 12, 3), stone.darkened(0.2))
			draw_line(Vector2(p.x - 1, p.y - 26 * s), Vector2(p.x - 1, p.y), stone.darkened(0.25), 1.0)
		7:   # 늪 풀
			for k in 4:
				draw_line(Vector2(p.x + k * 2.0 - 3, p.y), Vector2(p.x + k * 3.0 - 5, p.y - (6 + k * 2) * s), Color(0.35, 0.55, 0.25), 1.0)
		8:   # 바닥 수정
			draw_colored_polygon(PackedVector2Array([Vector2(p.x - 3 * s, p.y), Vector2(p.x - 1 * s, p.y - 10 * s), Vector2(p.x + 1.5 * s, p.y - 12 * s), Vector2(p.x + 3 * s, p.y)]), Color(accent, 0.75))
			draw_circle(Vector2(p.x, p.y - 5 * s), 10 * s, Color(accent, 0.06))
		9:   # 해골 더미
			draw_circle(Vector2(p.x, p.y - 2.5), 2.5, Color(0.85, 0.82, 0.75))
			draw_rect(Rect2(p.x - 1.5, p.y - 3, 1, 1), Color(0.1, 0.05, 0.05))
		100:   # 천장 버팀 들보
			draw_rect(Rect2(p.x - 12, p.y, 24, 3), Color(0.3, 0.2, 0.12))
		101, 107:   # 덩굴
			var vine := Color(0.3, 0.5, 0.25) if kind == 107 else Color(0.5, 0.35, 0.6)
			draw_polyline(PackedVector2Array([p, p + Vector2(2, 14 * s), p + Vector2(-1, 26 * s), p + Vector2(1, 34 * s)]), vine, 1.0)
		102, 109:   # 깃발
			var cloth := Color(0.5, 0.1, 0.15) if kind == 109 else Color(0.25, 0.25, 0.3)
			draw_rect(Rect2(p.x - 6, p.y, 12, 26 * s), cloth)
			draw_colored_polygon(PackedVector2Array([Vector2(p.x - 6, p.y + 26 * s), Vector2(p.x, p.y + 21 * s), Vector2(p.x + 6, p.y + 26 * s), Vector2(p.x + 6, p.y + 30 * s), Vector2(p.x - 6, p.y + 30 * s)]), Color(0, 0, 0, 0))
			draw_rect(Rect2(p.x - 3, p.y + 8 * s, 6, 6), accent.darkened(0.2))
		103:   # 거미줄
			for k in 5:
				draw_line(p, p + Vector2.from_angle(PI * (0.1 + k * 0.2)) * 16 * s, Color(0.9, 0.9, 0.95, 0.35), 0.6)
			draw_arc(p, 8 * s, PI * 0.1, PI * 0.9, 6, Color(0.9, 0.9, 0.95, 0.3), 0.6)
		104:   # 용암 방울
			draw_circle(p + Vector2(0, 3), 2.0, Color(1, 0.5, 0.15, 0.8))
		105:   # 고드름
			draw_colored_polygon(PackedVector2Array([Vector2(p.x - 3 * s, p.y), Vector2(p.x, p.y + 14 * s), Vector2(p.x + 3 * s, p.y)]), Color(0.8, 0.95, 1.0, 0.8))
		106:   # 금 간 천장 돌
			draw_line(p, p + Vector2(6, 8 * s), Color(0, 0, 0, 0.4), 1.0)
		108:   # 천장 수정
			draw_colored_polygon(PackedVector2Array([Vector2(p.x - 3 * s, p.y), Vector2(p.x, p.y + 12 * s), Vector2(p.x + 3 * s, p.y)]), Color(accent, 0.7))


# 함정 그림 (r = 픽셀 사각형)
func _draw_hazard(h: Dictionary) -> void:
	var r: Rect2 = h["rect"]
	var t := _time
	var seed_x := r.position.x * 0.13
	match h["kind"]:
		"lava":
			draw_rect(r.grow(2), Color(0.2, 0.08, 0.05))
			draw_rect(r, Color(0.95, 0.35, 0.08))
			for i in int(r.size.x / 8.0):
				var bx := r.position.x + 4 + i * 8.0
				var by := r.position.y + r.size.y * (0.3 + 0.4 * absf(sin(t * 1.3 + i + seed_x)))
				draw_rect(Rect2(bx - 2, by, 5, 2), Color(1, 0.75, 0.25))
			draw_rect(r.grow(10), Color(1, 0.45, 0.1, 0.06 + 0.03 * sin(t * 3.0 + seed_x)))
		"poison":
			draw_rect(r.grow(1), Color(0.18, 0.28, 0.1))
			draw_rect(r, Color(0.4, 0.62, 0.15, 0.9))
			for i in 3:
				var k := fmod(t * 0.7 + i * 0.37 + seed_x, 1.0)
				var p := Vector2(r.position.x + r.size.x * (0.2 + 0.3 * i), r.end.y - r.size.y * k)
				draw_circle(p, 2.0 + k * 1.5, Color(0.75, 1, 0.4, 1.0 - k))
		"web":
			var c := r.get_center()
			var col := Color(0.92, 0.92, 0.96, 0.55)
			for i in 8:
				var a := i * TAU / 8.0
				draw_line(c, c + Vector2(cos(a) * r.size.x / 2.0, sin(a) * r.size.y / 2.0), col, 1.0)
			for k in [0.33, 0.66, 1.0]:
				var pts := PackedVector2Array()
				for i in 9:
					var a := i * TAU / 8.0
					pts.append(c + Vector2(cos(a) * r.size.x / 2.0, sin(a) * r.size.y / 2.0) * k)
				draw_polyline(pts, col, 1.0)
		"spore":
			for i in 6:
				var a := t * 0.6 + i * 1.1 + seed_x
				var p := r.get_center() + Vector2(cos(a) * r.size.x * 0.3, sin(a * 1.3) * r.size.y * 0.3)
				draw_circle(p, minf(r.size.x, r.size.y) * 0.45, Color(0.8, 0.5, 1.0, 0.09))
			for i in 8:
				var k := fmod(t * 0.25 + i * 0.125, 1.0)
				draw_rect(Rect2(r.position.x + fmod(i * 13.0 + seed_x * 10.0, r.size.x), r.end.y - r.size.y * k, 1.5, 1.5), Color(0.95, 0.75, 1, 0.8 * (1.0 - k)))
		"spikes":
			var state: int = _dungeon.spike_state(h)
			draw_rect(r, Color(0.22, 0.2, 0.22))
			draw_rect(r, Color(0.45, 0.42, 0.45), false, 1.0)
			var warn := state == 1 and int(t * 10.0) % 2 == 0
			var x := r.position.x + 4.0
			while x < r.end.x - 2.0:
				var y := r.position.y + 4.0
				while y < r.end.y - 2.0:
					if state == 2:
						draw_colored_polygon(PackedVector2Array([Vector2(x - 3, y + 3), Vector2(x, y - 6), Vector2(x + 3, y + 3)]), Color(0.88, 0.88, 0.92))
					else:
						draw_rect(Rect2(x - 1.5, y - 1, 3, 2), Color(1, 0.4, 0.3) if warn else Color(0.08, 0.07, 0.08))
					y += 8.0
				x += 8.0
		"ice":
			draw_rect(r, Color(0.75, 0.92, 1.0, 0.45))
			draw_rect(r, Color(0.9, 1.0, 1.0, 0.6), false, 1.0)
			for i in int(r.size.x / 14.0):
				var sx := r.position.x + 6 + i * 14.0
				draw_line(Vector2(sx, r.end.y - 3), Vector2(sx + 6, r.position.y + 3), Color(1, 1, 1, 0.45), 1.0)

