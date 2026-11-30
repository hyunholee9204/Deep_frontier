# 장식물
# 마을: 나무, 가로등, 우물, 통, 울타리, 모루, 덤불, 꽃밭, 벤치, 상자, 우편함, 광산 수레, 바위, 소나무
# 집 안: 창문, 액자, 선반, 화분, 러그, 벽등
# 같은 종류라도 위치에 따라 모양이 조금씩 달라짐 (나무 크기, 꽃 색 등)
@tool
extends Node2D

enum Kind {
	TREE, LAMP, WELL, BARREL, FENCE, ANVIL, WINDOW, PICTURE, SHELF, PLANT, RUG, WALL_LAMP,
	BUSH, FLOWERS, BENCH, CRATES, MAILBOX, CART, ROCK, PINE,
}

@export var kind: Kind = Kind.TREE:
	set(value):
		kind = value
		queue_redraw()

const WOOD := Color(0.5, 0.33, 0.2)
const SHADOW := Color(0, 0, 0, 0.18)

var _time := 0.0


func _ready() -> void:
	_time = randf() * 10.0


func _process(delta: float) -> void:
	# 불빛이 있는 것만 깜빡이도록 다시 그림
	if Engine.is_editor_hint() or not (kind == Kind.LAMP or kind == Kind.WALL_LAMP):
		return
	_time += delta
	queue_redraw()


func _ground_shadow(half_width: float) -> void:
	draw_set_transform(Vector2(0, 0), 0.0, Vector2(1, 0.3))
	draw_circle(Vector2.ZERO, half_width, SHADOW)
	draw_set_transform(Vector2.ZERO)


# 바닥이 (0, 0)
func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x * 7 + position.y)
	match kind:
		Kind.TREE:
			_draw_tree(rng)
		Kind.PINE:
			_draw_pine(rng)
		Kind.LAMP:
			_draw_lamp()
		Kind.WELL:
			_draw_well()
		Kind.BARREL:
			_ground_shadow(7)
			draw_rect(Rect2(-6, -14, 12, 14), Color(0.55, 0.35, 0.18))
			draw_rect(Rect2(-6, -14, 3, 14), Color(0.62, 0.42, 0.24))
			draw_rect(Rect2(3, -14, 3, 14), Color(0.46, 0.28, 0.14))
			draw_rect(Rect2(-6, -12, 12, 1.5), Color(0.32, 0.32, 0.34))
			draw_rect(Rect2(-6, -4, 12, 1.5), Color(0.32, 0.32, 0.34))
			draw_rect(Rect2(-5, -15, 10, 1.5), Color(0.42, 0.26, 0.14))
		Kind.FENCE:
			for x in range(-24, 25, 8):
				draw_rect(Rect2(x - 1, -13, 3, 13), Color(0.62, 0.47, 0.3))
				draw_colored_polygon(PackedVector2Array([Vector2(x - 1, -13), Vector2(x + 0.5, -15), Vector2(x + 2, -13)]), Color(0.62, 0.47, 0.3))
				draw_rect(Rect2(x + 1, -13, 1, 13), Color(0.5, 0.36, 0.22))
			draw_rect(Rect2(-24, -10, 49, 2), Color(0.56, 0.41, 0.25))
			draw_rect(Rect2(-24, -5, 49, 2), Color(0.56, 0.41, 0.25))
		Kind.ANVIL:
			_ground_shadow(11)
			draw_rect(Rect2(-6, -3, 12, 3), Color(0.35, 0.25, 0.18))       # 나무 받침
			draw_rect(Rect2(-3.5, -7, 7, 4), Color(0.3, 0.3, 0.33))
			draw_colored_polygon(PackedVector2Array([Vector2(-11, -12), Vector2(7, -12), Vector2(11, -10), Vector2(5, -7), Vector2(-7, -7)]), Color(0.38, 0.38, 0.42))
			draw_rect(Rect2(-11, -12, 18, 1), Color(0.65, 0.65, 0.7))
		Kind.BUSH:
			_ground_shadow(12)
			var g := Color(0.28, 0.52, 0.27).lerp(Color(0.35, 0.6, 0.3), rng.randf())
			draw_circle(Vector2(-7, -5), 6, g.darkened(0.15))
			draw_circle(Vector2(7, -5), 6, g.darkened(0.15))
			draw_circle(Vector2(0, -8), 8, g)
			draw_circle(Vector2(-3, -11), 3.5, g.lightened(0.15))
			if rng.randf() < 0.6:
				for i in 4:
					draw_circle(Vector2(rng.randf_range(-9, 9), rng.randf_range(-12, -3)), 1.1, Color(0.9, 0.2, 0.25))
		Kind.FLOWERS:
			var palette := [Color(1, 0.45, 0.55), Color(1, 0.85, 0.3), Color(0.95, 0.95, 1), Color(0.65, 0.5, 1), Color(1, 0.6, 0.3)]
			for i in 9:
				var x := rng.randf_range(-12, 12)
				var hgt := rng.randf_range(4, 8)
				draw_line(Vector2(x, 0), Vector2(x + rng.randf_range(-1, 1), -hgt), Color(0.3, 0.55, 0.28), 1.0)
				draw_rect(Rect2(x - 1, -hgt - 1.5, 3, 3), palette[rng.randi() % palette.size()])
				draw_rect(Rect2(x - 0.5, -hgt - 1, 1, 1), Color(1, 0.95, 0.5))
		Kind.BENCH:
			_ground_shadow(12)
			draw_rect(Rect2(-11, -6, 2, 6), WOOD.darkened(0.2))
			draw_rect(Rect2(9, -6, 2, 6), WOOD.darkened(0.2))
			draw_rect(Rect2(-13, -7, 26, 2), WOOD)
			draw_rect(Rect2(-12, -13, 2, 6), WOOD.darkened(0.2))
			draw_rect(Rect2(10, -13, 2, 6), WOOD.darkened(0.2))
			draw_rect(Rect2(-13, -13, 26, 2), WOOD.lightened(0.08))
		Kind.CRATES:
			_ground_shadow(13)
			_crate(Rect2(-12, -11, 11, 11))
			_crate(Rect2(0, -9, 9, 9))
			_crate(Rect2(-8, -20, 9, 9))
		Kind.MAILBOX:
			draw_rect(Rect2(-1, -11, 2, 11), WOOD.darkened(0.2))
			draw_rect(Rect2(-5, -17, 10, 7), Color(0.3, 0.45, 0.75))
			draw_circle(Vector2(0, -17), 5.0, Color(0.3, 0.45, 0.75))
			draw_rect(Rect2(-5, -17, 10, 1), Color(0.45, 0.6, 0.9))
			draw_rect(Rect2(4, -21, 1.5, 6), Color(0.9, 0.25, 0.2))        # 깃발
			draw_rect(Rect2(4, -21, 4, 2), Color(0.9, 0.25, 0.2))
		Kind.CART:
			_draw_cart()
		Kind.ROCK:
			_ground_shadow(10)
			var c := Color(0.5, 0.49, 0.48)
			draw_colored_polygon(PackedVector2Array([Vector2(-10, 0), Vector2(-8, -6), Vector2(-2, -9), Vector2(5, -7), Vector2(9, -2), Vector2(10, 0)]), c)
			draw_colored_polygon(PackedVector2Array([Vector2(-8, -6), Vector2(-2, -9), Vector2(1, -6), Vector2(-5, -4)]), c.lightened(0.15))
			draw_colored_polygon(PackedVector2Array([Vector2(4, 0), Vector2(6, -4), Vector2(10, -3), Vector2(12, 0)]), c.darkened(0.1))
			draw_circle(Vector2(-6, -1), 1.0, Color(0.4, 0.6, 0.35))        # 이끼
		Kind.WINDOW:   # 벽에 거는 창문 (아래쪽 끝이 (0, 0))
			draw_rect(Rect2(-14, -26, 28, 26), Color(0.4, 0.28, 0.16))
			draw_polygon(PackedVector2Array([Vector2(-12, -24), Vector2(12, -24), Vector2(12, -2), Vector2(-12, -2)]),
				PackedColorArray([Color(0.6, 0.82, 0.97), Color(0.6, 0.82, 0.97), Color(0.85, 0.94, 1), Color(0.85, 0.94, 1)]))
			draw_line(Vector2(-10, -21), Vector2(-5, -21), Color(1, 1, 1, 0.7), 1.0)
			draw_rect(Rect2(-1, -24, 2, 22), Color(0.4, 0.28, 0.16))
			draw_rect(Rect2(-12, -14, 24, 2), Color(0.4, 0.28, 0.16))
			draw_rect(Rect2(-16, -1, 32, 2), Color(0.5, 0.35, 0.2))         # 창턱
		Kind.PICTURE:
			draw_rect(Rect2(-9, -14, 18, 14), Color(0.65, 0.5, 0.2))
			draw_rect(Rect2(-7, -12, 14, 10), Color(0.55, 0.75, 0.9))
			draw_colored_polygon(PackedVector2Array([Vector2(-7, -2), Vector2(-2, -8), Vector2(2, -4), Vector2(4, -6), Vector2(7, -2)]), Color(0.35, 0.55, 0.3))
			draw_circle(Vector2(4, -9), 1.3, Color(1, 0.9, 0.5))
		Kind.SHELF:
			draw_rect(Rect2(-16, -3, 32, 3), Color(0.5, 0.34, 0.2))
			draw_rect(Rect2(-13, -11, 5, 8), Color(0.7, 0.3, 0.25))      # 책
			draw_rect(Rect2(-8, -10, 4, 7), Color(0.3, 0.45, 0.7))
			draw_rect(Rect2(-4, -12, 4, 9), Color(0.35, 0.6, 0.35))
			draw_circle(Vector2(9, -7), 4.0, Color(0.9, 0.85, 0.75))         # 항아리
		Kind.PLANT:
			draw_rect(Rect2(-5, -8, 10, 8), Color(0.65, 0.38, 0.25))
			draw_rect(Rect2(-6, -9, 12, 2), Color(0.72, 0.44, 0.3))
			draw_circle(Vector2(-3, -12), 4.0, Color(0.3, 0.6, 0.3))
			draw_circle(Vector2(3, -13), 4.5, Color(0.35, 0.68, 0.35))
			draw_circle(Vector2(0, -17), 4.0, Color(0.3, 0.62, 0.32))
		Kind.RUG:
			draw_rect(Rect2(-36, -2, 72, 2), Color(0.65, 0.25, 0.25))
			draw_rect(Rect2(-30, -2, 60, 1), Color(0.9, 0.75, 0.4))
		Kind.WALL_LAMP:
			var glow := 0.15 + 0.03 * sin(_time * 7.0)
			draw_circle(Vector2(0, -6), 12.0, Color(1, 0.9, 0.5, glow))
			draw_rect(Rect2(-1, -2, 2, 2), Color(0.25, 0.22, 0.2))
			draw_rect(Rect2(-3, -9, 6, 7), Color(1, 0.9, 0.55))


func _draw_tree(rng: RandomNumberGenerator) -> void:
	var s := rng.randf_range(0.9, 1.15)
	var leaf := Color(0.27, 0.53, 0.27).lerp(Color(0.38, 0.6, 0.28), rng.randf())
	_ground_shadow(16 * s)
	# 줄기와 뿌리
	var trunk := Color(0.42, 0.28, 0.16)
	draw_colored_polygon(PackedVector2Array([Vector2(-6 * s, 0), Vector2(-3 * s, -4), Vector2(-3 * s, -24 * s),
		Vector2(3 * s, -24 * s), Vector2(3 * s, -4), Vector2(6 * s, 0)]), trunk)
	draw_rect(Rect2(-3 * s, -24 * s, 2 * s, 20 * s), trunk.lightened(0.12))
	draw_line(Vector2(1 * s, -8 * s), Vector2(1 * s, -16 * s), trunk.darkened(0.25), 1.0)
	# 잎: 어두운 아래층 -> 중간 -> 밝은 윗부분
	var blobs := [Vector3(-11, -28, 10), Vector3(11, -28, 10), Vector3(0, -32, 12), Vector3(-6, -40, 9), Vector3(7, -39, 9), Vector3(0, -46, 8)]
	for b in blobs:
		draw_circle(Vector2(b.x, b.y + 2) * s, b.z * s, leaf.darkened(0.25))
	for b in blobs:
		draw_circle(Vector2(b.x, b.y) * s, b.z * s * 0.92, leaf)
	for b in blobs.slice(3):
		draw_circle(Vector2(b.x - 2, b.y - 3) * s, b.z * s * 0.5, leaf.lightened(0.14))
	for i in 10:   # 잎사귀 결
		draw_rect(Rect2(Vector2(rng.randf_range(-16, 16), rng.randf_range(-50, -22)) * s, Vector2(1.5, 1.5)), leaf.lightened(0.25))


func _draw_pine(rng: RandomNumberGenerator) -> void:
	var s := rng.randf_range(0.9, 1.2)
	var green := Color(0.2, 0.42, 0.28)
	_ground_shadow(12 * s)
	draw_rect(Rect2(-2 * s, -10 * s, 4 * s, 10 * s), Color(0.38, 0.25, 0.15))
	for i in 4:
		var y := -10.0 * s - i * 9.0 * s
		var wdt := (16.0 - i * 3.0) * s
		draw_colored_polygon(PackedVector2Array([Vector2(-wdt, y), Vector2(0, y - 14 * s), Vector2(wdt, y)]), green.darkened(0.05 * (3 - i)))
		draw_colored_polygon(PackedVector2Array([Vector2(-wdt, y), Vector2(0, y - 14 * s), Vector2(-wdt * 0.2, y)]), green.lightened(0.1))


func _draw_lamp() -> void:
	var flicker := 0.85 + 0.15 * sin(_time * 8.0) * sin(_time * 3.7)
	draw_circle(Vector2(0, -36), 16.0, Color(1, 0.88, 0.5, 0.1 * flicker))
	draw_circle(Vector2(0, -36), 9.0, Color(1, 0.9, 0.55, 0.15 * flicker))
	draw_rect(Rect2(-3, -3, 6, 3), Color(0.2, 0.2, 0.22))                 # 받침
	draw_rect(Rect2(-1, -32, 2, 30), Color(0.22, 0.22, 0.25))
	draw_rect(Rect2(-1, -32, 1, 30), Color(0.35, 0.35, 0.38))
	draw_rect(Rect2(-4.5, -40, 9, 2), Color(0.2, 0.2, 0.22))              # 갓
	draw_colored_polygon(PackedVector2Array([Vector2(-4.5, -40), Vector2(0, -43), Vector2(4.5, -40)]), Color(0.2, 0.2, 0.22))
	draw_rect(Rect2(-3.5, -38, 7, 6), Color(1, 0.88, 0.5).lerp(Color(1, 0.97, 0.75), flicker - 0.85))
	draw_rect(Rect2(-0.5, -38, 1, 6), Color(0.2, 0.2, 0.22))
	draw_rect(Rect2(-4.5, -32, 9, 1.5), Color(0.2, 0.2, 0.22))


func _draw_well() -> void:
	_ground_shadow(17)
	var stone := Color(0.56, 0.55, 0.58)
	draw_rect(Rect2(-11, -32, 2, 20), WOOD)
	draw_rect(Rect2(9, -32, 2, 20), WOOD)
	draw_rect(Rect2(-10, -28, 20, 1.5), WOOD.darkened(0.2))                # 도르래 막대
	draw_line(Vector2(0, -27), Vector2(0, -19), Color(0.3, 0.25, 0.2), 1.0)
	draw_rect(Rect2(-2.5, -19, 5, 4), Color(0.5, 0.35, 0.2))                 # 두레박
	draw_colored_polygon(PackedVector2Array([Vector2(-17, -31), Vector2(0, -41), Vector2(17, -31)]), Color(0.6, 0.27, 0.2))
	draw_line(Vector2(-17, -31), Vector2(17, -31), Color(0.42, 0.18, 0.14), 2.0)
	draw_rect(Rect2(-14, -13, 28, 13), stone)
	for row in 3:
		var off := 3.5 if row % 2 else 0.0
		for i in 5:
			draw_rect(Rect2(-14 + off + i * 7 + 0.5, -13 + row * 4.3 + 0.5, 6, 3.5), stone.lightened(0.06) if (i + row) % 2 else stone.darkened(0.06))
	draw_rect(Rect2(-15, -14, 30, 2), stone.lightened(0.15))


func _draw_cart() -> void:
	# 레일 위의 광물 수레
	draw_rect(Rect2(-22, -1.5, 44, 1.5), Color(0.4, 0.38, 0.38))
	for x in range(-20, 22, 6):
		draw_rect(Rect2(x, -1, 3, 1), WOOD.darkened(0.3))
	draw_circle(Vector2(-6, -3.5), 3.0, Color(0.25, 0.25, 0.27))
	draw_circle(Vector2(6, -3.5), 3.0, Color(0.25, 0.25, 0.27))
	draw_circle(Vector2(-6, -3.5), 1.0, Color(0.5, 0.5, 0.52))
	draw_circle(Vector2(6, -3.5), 1.0, Color(0.5, 0.5, 0.52))
	draw_colored_polygon(PackedVector2Array([Vector2(-12, -14), Vector2(12, -14), Vector2(10, -5), Vector2(-10, -5)]), Color(0.45, 0.4, 0.38))
	draw_rect(Rect2(-12, -14, 24, 2), Color(0.6, 0.55, 0.52))
	for p in [Vector2(-7, -15), Vector2(-2, -17), Vector2(4, -16), Vector2(8, -15)]:   # 실린 광석
		draw_circle(p, 3.0, Color(0.48, 0.47, 0.5))
	draw_circle(Vector2(-2, -17), 1.2, Color(1, 0.85, 0.25))
	draw_circle(Vector2(5, -16), 1.0, Color(0.85, 0.6, 0.45))


func _crate(r: Rect2) -> void:
	var c := Color(0.62, 0.45, 0.27)
	draw_rect(r, c)
	draw_rect(r, c.darkened(0.35), false, 1.0)
	draw_line(r.position, r.end, c.darkened(0.25), 1.0)
	draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), c.darkened(0.25), 1.0)
