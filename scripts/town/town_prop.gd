# 마을 소품 (위에서 내려다보기): 나무, 덤불, 꽃, 바위, 가로등, 벤치, 통, 상자, 건초, 분수, 우물, 배, 울타리, 작물, 갈대, 등대 ...
# 위치 = 바닥에 닿는 아래 가운데 (Y 정렬: 캐릭터가 위쪽을 지나가면 가려짐)
# 부딪히는 소품은 아래쪽에 작은 충돌 상자를 만듦
class_name TownProp
extends Node2D

enum Kind { OAK, PINE, FRUIT, PALM, BUSH, FLOWERS, ROCK, LAMP, BENCH, BARREL, CRATES, HAY, FOUNTAIN, WELL,
	BOAT, FENCE_H, FENCE_V, CROPS, REEDS, LILY, LIGHTHOUSE, STUMP, LOGS, MAILBOX, POST, CART, BIG_ROCK }

var kind := Kind.OAK
var scale_k := 1.0
var length := 1                # 울타리·작물 줄 길이 (칸)
var tint := Color.WHITE        # 꽃 색 등
var seed_value := 0
var _time := 0.0
var _animated := false


static func make(k: int, pos: Vector2, s: float = 1.0) -> TownProp:
	var p := TownProp.new()
	p.kind = k
	p.position = pos
	p.scale_k = s
	p.seed_value = int(pos.x * 7 + pos.y * 13)
	return p


func _ready() -> void:
	_animated = kind in [Kind.LAMP, Kind.FOUNTAIN, Kind.BOAT, Kind.LIGHTHOUSE, Kind.REEDS]
	set_process(_animated)
	if kind == Kind.LILY:
		z_index = -1                     # 물 위에 납작하게
	_add_collision()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _add_collision() -> void:
	var r := Rect2()
	var s := scale_k
	match kind:
		Kind.OAK, Kind.FRUIT, Kind.PINE:
			r = Rect2(-3 * s, -3, 6 * s, 4)
		Kind.PALM:
			r = Rect2(-3, -3, 6, 4)
		Kind.BUSH:
			r = Rect2(-6 * s, -4, 12 * s, 5)
		Kind.ROCK:
			r = Rect2(-5 * s, -4, 10 * s, 5)
		Kind.BIG_ROCK:
			r = Rect2(-11, -8, 22, 9)
		Kind.LAMP, Kind.POST, Kind.MAILBOX:
			r = Rect2(-2, -2, 4, 3)
		Kind.BENCH:
			r = Rect2(-10, -5, 20, 5)
		Kind.BARREL:
			r = Rect2(-5, -4, 10, 5)
		Kind.CRATES, Kind.HAY, Kind.CART, Kind.LOGS:
			r = Rect2(-11, -7, 22, 8)
		Kind.STUMP:
			r = Rect2(-5, -4, 10, 5)
		Kind.FOUNTAIN:
			r = Rect2(-30, -26, 60, 28)
		Kind.WELL:
			r = Rect2(-12, -10, 24, 11)
		Kind.FENCE_H:
			r = Rect2(0, -3, length * 16, 4)
		Kind.FENCE_V:
			r = Rect2(-2, 0, 4, length * 16)
		Kind.LIGHTHOUSE:
			r = Rect2(-14, -12, 28, 13)
		_:
			return
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = r.size
	shape.shape = rect
	shape.position = r.position + r.size / 2.0
	body.add_child(shape)
	add_child(body)


func _shadow(w: float, h: float = 0.0, oy: float = 0.0) -> void:
	draw_set_transform(Vector2(0, oy), 0.0, Vector2(1.0, 0.35 if h == 0.0 else h / w))
	draw_circle(Vector2.ZERO, w, Color(0, 0, 0, 0.2))
	draw_set_transform(Vector2.ZERO)


func _blob(center: Vector2, r: float, c: Color) -> void:
	draw_circle(center, r, c)


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var s := scale_k
	match kind:
		Kind.OAK, Kind.FRUIT:
			_shadow(13 * s)
			draw_rect(Rect2(-2.5 * s, -14 * s, 5 * s, 14 * s), Color(0.42, 0.28, 0.16))
			draw_rect(Rect2(-2.5 * s, -14 * s, 1.5 * s, 14 * s), Color(0.5, 0.35, 0.2))
			var leaf := Color(0.28, 0.55, 0.25).lerp(Color(0.35, 0.6, 0.22), rng.randf())
			var top := -26.0 * s
			_blob(Vector2(0, top + 2), 13 * s, leaf.darkened(0.25))
			_blob(Vector2(-8 * s, top + 4), 8 * s, leaf.darkened(0.15))
			_blob(Vector2(8 * s, top + 4), 8 * s, leaf.darkened(0.15))
			_blob(Vector2(0, top - 1), 11 * s, leaf)
			_blob(Vector2(-5 * s, top - 6 * s), 6 * s, leaf.lightened(0.12))
			_blob(Vector2(4 * s, top - 3 * s), 5 * s, leaf.lightened(0.08))
			_blob(Vector2(-6 * s, top - 8 * s), 2.5 * s, leaf.lightened(0.25))
			if kind == Kind.FRUIT:
				for i in 7:
					var a := Vector2(rng.randf_range(-10, 10) * s, top + rng.randf_range(-8, 8) * s)
					draw_circle(a, 1.6 * s, Color(0.9, 0.2, 0.2))
					draw_rect(Rect2(a + Vector2(-0.4, -1.4) * s, Vector2(0.8, 0.8) * s), Color(1, 0.7, 0.7))
		Kind.PINE:
			_shadow(10 * s)
			draw_rect(Rect2(-2 * s, -8 * s, 4 * s, 8 * s), Color(0.4, 0.26, 0.15))
			var green := Color(0.18, 0.42, 0.26).lerp(Color(0.22, 0.48, 0.3), rng.randf())
			for i in 4:
				var y := -8.0 * s - i * 8.0 * s
				var w := (13.0 - i * 2.6) * s
				draw_colored_polygon(PackedVector2Array([Vector2(-w, y), Vector2(0, y - 14 * s), Vector2(w, y)]), green.darkened(0.1 * (3 - i)))
				draw_colored_polygon(PackedVector2Array([Vector2(-w * 0.3, y - 2 * s), Vector2(0, y - 13 * s), Vector2(w * 0.15, y - 3 * s)]), green.lightened(0.12))
		Kind.PALM:
			_shadow(11)
			var trunk := Color(0.6, 0.45, 0.28)
			var pts := PackedVector2Array()
			for i in 8:
				pts.append(Vector2(sin(i * 0.25) * 4.0, -i * 4.5))
			for i in 7:
				draw_line(pts[i], pts[i + 1], trunk.darkened(0.1 * (i % 2)), 4.0)
			var top := pts[7]
			for a in [-2.6, -1.9, -1.2, -0.5, 0.2, -3.2]:
				var tip := top + Vector2.from_angle(a) * 16.0 + Vector2(0, 6)
				var mid := top + Vector2.from_angle(a) * 8.0 + Vector2(0, -2)
				draw_polyline(PackedVector2Array([top, mid, tip]), Color(0.3, 0.6, 0.25), 3.0)
				draw_polyline(PackedVector2Array([top, mid, tip]), Color(0.4, 0.72, 0.3), 1.2)
			draw_circle(top + Vector2(-1, 2), 2.0, Color(0.45, 0.3, 0.15))
			draw_circle(top + Vector2(2, 2.5), 2.0, Color(0.5, 0.33, 0.17))
		Kind.BUSH:
			_shadow(8 * s)
			var b := Color(0.3, 0.56, 0.26)
			_blob(Vector2(-4 * s, -4 * s), 5 * s, b.darkened(0.12))
			_blob(Vector2(4 * s, -4 * s), 5 * s, b.darkened(0.12))
			_blob(Vector2(0, -7 * s), 6 * s, b)
			_blob(Vector2(-2 * s, -9 * s), 2.5 * s, b.lightened(0.15))
			if tint != Color.WHITE:
				for i in 5:
					draw_circle(Vector2(rng.randf_range(-7, 7) * s, rng.randf_range(-11, -3) * s), 1.2, tint)
		Kind.FLOWERS:
			for i in 9:
				var p := Vector2(rng.randf_range(-9, 9), rng.randf_range(-6, 2))
				draw_line(p, p + Vector2(0, 3), Color(0.25, 0.5, 0.2), 1.0)
				var c: Color = tint if tint != Color.WHITE else [Color(1, 0.45, 0.55), Color(1, 0.85, 0.3), Color(0.7, 0.55, 1), Color(1, 1, 1)][rng.randi() % 4]
				draw_circle(p, 1.6, c)
				draw_rect(Rect2(p - Vector2(0.5, 0.5), Vector2(1, 1)), Color(1, 0.95, 0.5))
		Kind.ROCK:
			_shadow(7 * s)
			var r := Color(0.58, 0.57, 0.55)
			draw_colored_polygon(PackedVector2Array([Vector2(-7, 0) * s, Vector2(-6, -6) * s, Vector2(-1, -9) * s, Vector2(5, -7) * s, Vector2(7, 0) * s]), r)
			draw_colored_polygon(PackedVector2Array([Vector2(-6, -6) * s, Vector2(-1, -9) * s, Vector2(3, -8) * s, Vector2(-2, -5) * s]), r.lightened(0.2))
		Kind.BIG_ROCK:
			_shadow(15)
			var r := Color(0.52, 0.5, 0.48)
			draw_colored_polygon(PackedVector2Array([Vector2(-14, 0), Vector2(-12, -12), Vector2(-3, -19), Vector2(8, -16), Vector2(14, -6), Vector2(13, 0)]), r)
			draw_colored_polygon(PackedVector2Array([Vector2(-12, -12), Vector2(-3, -19), Vector2(5, -16), Vector2(-4, -11)]), r.lightened(0.2))
			draw_line(Vector2(2, -12), Vector2(6, -4), r.darkened(0.3), 1.0)
			draw_rect(Rect2(-9, -5, 4, 2), Color(0.35, 0.55, 0.3))       # 이끼
		Kind.LAMP:
			_shadow(4)
			var flicker := 0.85 + 0.15 * sin(_time * 7.0 + seed_value)
			draw_circle(Vector2(0, -26), 18.0 * flicker, Color(1, 0.85, 0.45, 0.07))
			draw_rect(Rect2(-1, -24, 2, 24), Color(0.22, 0.22, 0.26))
			draw_rect(Rect2(-3, -2, 6, 2), Color(0.18, 0.18, 0.2))
			draw_rect(Rect2(-3.5, -31, 7, 7), Color(0.2, 0.2, 0.24))
			draw_rect(Rect2(-2.5, -30, 5, 5), Color(1, 0.88, 0.5, flicker))
			draw_colored_polygon(PackedVector2Array([Vector2(-4.5, -31), Vector2(0, -35), Vector2(4.5, -31)]), Color(0.2, 0.2, 0.24))
		Kind.BENCH:
			_shadow(11)
			var wood := Color(0.6, 0.42, 0.24)
			draw_rect(Rect2(-10, -13, 20, 3), wood.darkened(0.1))       # 등받이
			draw_rect(Rect2(-10, -8, 20, 4), wood)
			draw_rect(Rect2(-9, -4, 2, 4), Color(0.25, 0.25, 0.28))
			draw_rect(Rect2(7, -4, 2, 4), Color(0.25, 0.25, 0.28))
			draw_rect(Rect2(-9, -13, 1.5, 9), Color(0.25, 0.25, 0.28))
			draw_rect(Rect2(7.5, -13, 1.5, 9), Color(0.25, 0.25, 0.28))
		Kind.BARREL:
			_shadow(6)
			var wood := Color(0.55, 0.36, 0.2)
			draw_rect(Rect2(-5, -12, 10, 12), wood)
			draw_rect(Rect2(-5, -12, 10, 3), wood.lightened(0.15))
			draw_rect(Rect2(-5, -9, 10, 1), Color(0.3, 0.3, 0.32))
			draw_rect(Rect2(-5, -3, 10, 1), Color(0.3, 0.3, 0.32))
		Kind.CRATES:
			_shadow(12)
			for b in [Rect2(-11, -10, 11, 10), Rect2(0, -10, 11, 10), Rect2(-6, -19, 11, 9)]:
				draw_rect(b, Color(0.66, 0.48, 0.28))
				draw_rect(Rect2(b.position, Vector2(b.size.x, 2)), Color(0.75, 0.58, 0.36))
				draw_line(b.position, b.end, Color(0.45, 0.3, 0.16), 1.0)
				draw_rect(b, Color(0.4, 0.27, 0.14), false, 1.0)
		Kind.HAY:
			_shadow(12)
			draw_rect(Rect2(-11, -11, 22, 11), Color(0.88, 0.75, 0.38))
			draw_rect(Rect2(-11, -11, 22, 3), Color(0.95, 0.85, 0.5))
			for x in [-6, 4]:
				draw_rect(Rect2(x, -11, 1.5, 11), Color(0.6, 0.45, 0.2))
		Kind.FOUNTAIN:
			_shadow(32)
			var stone := Color(0.72, 0.7, 0.66)
			draw_set_transform(Vector2(0, -12), 0.0, Vector2(1, 0.5))
			draw_circle(Vector2.ZERO, 30, stone.darkened(0.15))
			draw_circle(Vector2.ZERO, 26, Color(0.35, 0.65, 0.8))
			for i in 6:
				draw_arc(Vector2.ZERO, 8.0 + fmod(_time * 10.0 + i * 3.0, 16.0), 0, TAU, 20, Color(1, 1, 1, 0.25 - fmod(_time * 10.0 + i * 3.0, 16.0) / 70.0), 1.0)
			draw_set_transform(Vector2.ZERO)
			draw_rect(Rect2(-30, -12, 60, 10), stone)
			draw_rect(Rect2(-30, -12, 60, 2), stone.lightened(0.15))
			draw_rect(Rect2(-4, -34, 8, 22), stone.darkened(0.05))      # 가운데 기둥
			draw_rect(Rect2(-10, -36, 20, 4), stone)
			for i in 8:                                                    # 물줄기
				var t := fmod(_time * 1.3 + i / 8.0, 1.0)
				var side := -1.0 if i % 2 else 1.0
				var p := Vector2(side * t * 16.0, -40 + t * t * 26.0 - t * 6.0)
				draw_circle(p, 1.6 - t * 0.6, Color(0.75, 0.92, 1, 0.85))
			draw_circle(Vector2(0, -40), 2.5, Color(0.8, 0.95, 1))
		Kind.WELL:
			_shadow(13)
			var stone := Color(0.62, 0.6, 0.58)
			draw_rect(Rect2(-12, -12, 24, 12), stone)
			draw_rect(Rect2(-12, -12, 24, 3), stone.lightened(0.15))
			draw_rect(Rect2(-9, -11, 18, 2), Color(0.15, 0.25, 0.35))
			draw_rect(Rect2(-12, -30, 2, 18), Color(0.45, 0.3, 0.18))
			draw_rect(Rect2(10, -30, 2, 18), Color(0.45, 0.3, 0.18))
			draw_colored_polygon(PackedVector2Array([Vector2(-16, -28), Vector2(0, -38), Vector2(16, -28)]), Color(0.65, 0.3, 0.25))
		Kind.BOAT:
			var bob := sin(_time * 1.6 + seed_value) * 1.0
			draw_set_transform(Vector2(0, bob), sin(_time * 1.2) * 0.03, Vector2.ONE)
			draw_colored_polygon(PackedVector2Array([Vector2(-22, -8), Vector2(22, -8), Vector2(16, 2), Vector2(-16, 2)]), Color(0.55, 0.35, 0.2))
			draw_rect(Rect2(-20, -9, 40, 2), Color(0.85, 0.85, 0.82))
			draw_rect(Rect2(-14, -7, 28, 5), Color(0.4, 0.25, 0.14))
			draw_rect(Rect2(-1, -40, 2, 32), Color(0.45, 0.3, 0.18))       # 돛대
			draw_colored_polygon(PackedVector2Array([Vector2(1, -38), Vector2(16, -12), Vector2(1, -12)]), Color(0.95, 0.93, 0.88))
			draw_set_transform(Vector2.ZERO)
		Kind.FENCE_H:
			var wood := Color(0.65, 0.48, 0.3)
			for i in length + 1:
				draw_rect(Rect2(i * 16 - 1.5, -12, 3, 12), wood.darkened(0.15))
			draw_rect(Rect2(0, -10, length * 16, 2), wood)
			draw_rect(Rect2(0, -5, length * 16, 2), wood)
		Kind.FENCE_V:
			var wood := Color(0.65, 0.48, 0.3)
			for i in length + 1:
				draw_rect(Rect2(-1.5, i * 16 - 12, 3, 12), wood.darkened(0.15))
			draw_rect(Rect2(-1, -10, 2, length * 16 + 2), wood)
		Kind.CROPS:
			for i in length:
				var p := Vector2(i * 10, 0)
				var kind_c := seed_value % 3
				if kind_c == 0:      # 양배추
					draw_circle(p + Vector2(0, -3), 3.5, Color(0.4, 0.7, 0.3))
					draw_circle(p + Vector2(0, -3.5), 2.0, Color(0.6, 0.85, 0.45))
				elif kind_c == 1:    # 당근
					for j in 3:
						draw_line(p + Vector2(j - 1, 0), p + Vector2((j - 1) * 2, -6), Color(0.3, 0.65, 0.25), 1.0)
					draw_rect(Rect2(p + Vector2(-1, -1), Vector2(2, 1.5)), Color(0.95, 0.55, 0.2))
				else:                # 밀
					for j in 3:
						draw_line(p + Vector2(j * 1.5 - 1.5, 0), p + Vector2(j * 1.5 - 1.5, -8), Color(0.75, 0.65, 0.3), 1.0)
						draw_rect(Rect2(p + Vector2(j * 1.5 - 2.2, -10), Vector2(1.4, 3)), Color(0.95, 0.8, 0.35))
		Kind.REEDS:
			for i in 6:
				var x := -6.0 + i * 2.4
				var sway := sin(_time * 1.5 + i + seed_value) * 1.2
				draw_line(Vector2(x, 0), Vector2(x + sway, -12 - (i % 3) * 3), Color(0.35, 0.55, 0.25), 1.0)
				if i % 2 == 0:
					draw_rect(Rect2(x + sway - 0.8, -14 - (i % 3) * 3, 1.6, 4), Color(0.45, 0.3, 0.18))
		Kind.LILY:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1, 0.6))
			draw_circle(Vector2.ZERO, 5, Color(0.3, 0.6, 0.3))
			draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(5, -1), Vector2(5, 1)]), Color(0.32, 0.62, 0.68))
			draw_set_transform(Vector2.ZERO)
			if seed_value % 2 == 0:
				draw_circle(Vector2(-1, -1), 1.6, Color(1, 0.75, 0.85))
		Kind.LIGHTHOUSE:
			_shadow(16)
			for i in 6:
				var y := -i * 12.0
				var w := 13.0 - i * 0.8
				draw_rect(Rect2(-w, y - 12, w * 2, 12), Color(0.95, 0.95, 0.92) if i % 2 == 0 else Color(0.85, 0.25, 0.25))
			draw_rect(Rect2(-8, -84, 16, 12), Color(0.3, 0.3, 0.34))
			var beam := 0.6 + 0.4 * sin(_time * 2.0)
			draw_rect(Rect2(-6, -82, 12, 8), Color(1, 0.95, 0.6, beam))
			draw_colored_polygon(PackedVector2Array([Vector2(-10, -84), Vector2(0, -94), Vector2(10, -84)]), Color(0.75, 0.2, 0.2))
			var a := _time * 1.2
			var dir := Vector2(cos(a), sin(a) * 0.35)
			draw_colored_polygon(PackedVector2Array([Vector2(0, -78), Vector2(0, -78) + dir.rotated(0.12) * 90, Vector2(0, -78) + dir.rotated(-0.12) * 90]), Color(1, 0.95, 0.6, 0.12))
		Kind.STUMP:
			_shadow(6)
			draw_rect(Rect2(-5, -6, 10, 6), Color(0.45, 0.3, 0.17))
			draw_set_transform(Vector2(0, -6), 0.0, Vector2(1, 0.45))
			draw_circle(Vector2.ZERO, 5, Color(0.78, 0.62, 0.4))
			draw_arc(Vector2.ZERO, 3, 0, TAU, 12, Color(0.6, 0.45, 0.28), 1.0)
			draw_set_transform(Vector2.ZERO)
		Kind.LOGS:
			_shadow(12)
			for i in 3:
				var y := -4.0 - i * 4.5 if i < 2 else -12.5
				var x := -6.0 + i * 8.0 if i < 2 else -2.0
				draw_rect(Rect2(x - 6, y - 2, 14, 5), Color(0.48, 0.32, 0.18))
				draw_circle(Vector2(x + 8, y + 0.5), 2.5, Color(0.8, 0.64, 0.42))
		Kind.MAILBOX:
			_shadow(4)
			draw_rect(Rect2(-1, -10, 2, 10), Color(0.45, 0.3, 0.18))
			draw_rect(Rect2(-4, -15, 8, 6), Color(0.3, 0.45, 0.75))
			draw_rect(Rect2(3, -17, 1.5, 4), Color(0.9, 0.2, 0.2))
		Kind.POST:
			_shadow(3)
			draw_rect(Rect2(-1.5, -12, 3, 12), Color(0.45, 0.3, 0.18))
		Kind.CART:
			_shadow(13)
			draw_rect(Rect2(-12, -14, 22, 8), Color(0.6, 0.42, 0.24))
			draw_rect(Rect2(-12, -14, 22, 2), Color(0.7, 0.52, 0.3))
			draw_circle(Vector2(-7, -4), 4.0, Color(0.35, 0.24, 0.14))
			draw_circle(Vector2(6, -4), 4.0, Color(0.35, 0.24, 0.14))
			draw_line(Vector2(10, -10), Vector2(18, -6), Color(0.5, 0.33, 0.18), 1.5)
			for i in 4:
				draw_circle(Vector2(-8 + i * 5, -16), 2.5, [Color(0.9, 0.3, 0.25), Color(0.95, 0.6, 0.2), Color(0.45, 0.7, 0.3)][i % 3])
