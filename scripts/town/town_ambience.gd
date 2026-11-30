# 마을 분위기 효과 (화면에 보이는 곳만 그림)
#   Water  : 바다·연못 물결, 모래사장에 밀려오는 하얀 파도 거품, 반짝임, 연못에서 튀어 오르는 물고기 (땅 바로 위)
#   Air    : 꽃 주변 나비·벌, 연못 잠자리, 바다 위 갈매기(물에 그림자), 숲에서 떨어지는 나뭇잎, 지나가는 구름 그림자 (모든 것 위)
class_name TownAmbience


class Water extends Node2D:
	var grid: PackedByteArray
	var pond_c: Vector2 = TownTerrain.POND_CENTER         # 물고기가 튀어 오르는 연못 (칸)
	var pond_r: Vector2 = TownTerrain.POND_RADIUS
	var _time := 0.0
	var _fish: Array = []        # [위치, 시간]
	var _fish_wait := 2.0

	func _process(delta: float) -> void:
		_time += delta
		_fish_wait -= delta
		if _fish_wait <= 0.0:
			_fish_wait = randf_range(3.0, 7.0)
			var c := pond_c
			var r := pond_r
			_fish.append([Vector2((c.x + randf_range(-0.6, 0.6) * r.x) * 16 + 8, (c.y + randf_range(-0.5, 0.5) * r.y) * 16 + 8), 0.0])
		for f in _fish:
			f[1] += delta
		_fish = _fish.filter(func(f): return f[1] < 1.6)
		queue_redraw()

	func _view() -> Rect2i:
		var canvas := get_viewport().get_canvas_transform()
		var rect := canvas.affine_inverse() * get_viewport().get_visible_rect()
		return Rect2i(Vector2i(rect.position / 16.0) - Vector2i(1, 1), Vector2i(rect.size / 16.0) + Vector2i(3, 3))

	func _draw() -> void:
		var view := _view()
		for y in range(maxi(view.position.y, 0), mini(view.end.y, TownTerrain.H)):
			for x in range(maxi(view.position.x, 0), mini(view.end.x, TownTerrain.W)):
				var k := TownTerrain.at(grid, x, y)
				if not TownTerrain.is_water(k):
					continue
				var p := Vector2(x * 16, y * 16)
				# 물결 줄
				var ph: float = _time * (1.2 if k == TownTerrain.T.POND else 1.8) + x * 0.7 + y * 1.3
				var wx: float = fposmod(ph * 4.0, 20.0) - 4.0
				draw_rect(Rect2(p + Vector2(wx, 5 + fposmod(x * 5.0, 7.0)), Vector2(5, 1)), Color(1, 1, 1, 0.18 + 0.1 * sin(ph)))
				# 반짝임
				if (x * 31 + y * 17) % 11 == 0:
					var a := maxf(0.0, sin(_time * 3.0 + x + y * 2.0))
					draw_rect(Rect2(p + Vector2(fposmod(x * 7.0, 13.0), fposmod(y * 5.0, 13.0)), Vector2(1.5, 1.5)), Color(1, 1, 1, 0.7 * a))
				# 모래사장으로 밀려오는 파도
				if k == TownTerrain.T.SHALLOW and TownTerrain.at(grid, x, y - 1) == TownTerrain.T.SAND:
					var wave := (sin(_time * 1.4 + x * 0.35) + 1.0) * 0.5
					draw_rect(Rect2(p + Vector2(0, -2 - wave * 3.0), Vector2(16, 2.5)), Color(1, 1, 1, 0.55 + 0.3 * wave))
					draw_rect(Rect2(p + Vector2(0, 1 - wave * 2.0), Vector2(16, 1.5)), Color(1, 1, 1, 0.25))
		# 물고기
		for f in _fish:
			var t: float = f[1]
			var base: Vector2 = f[0]
			if t < 1.0:
				var arc := Vector2(t * 14.0 - 7.0, -sin(t * PI) * 12.0)
				draw_set_transform(base + arc, (t - 0.5) * 2.0, Vector2.ONE)
				draw_colored_polygon(PackedVector2Array([Vector2(-4, 0), Vector2(0, -2), Vector2(4, 0), Vector2(0, 2)]), Color(0.95, 0.6, 0.3))
				draw_colored_polygon(PackedVector2Array([Vector2(-4, 0), Vector2(-7, -2), Vector2(-7, 2)]), Color(0.9, 0.5, 0.25))
				draw_set_transform(Vector2.ZERO)
			for side in [-7.0, 7.0]:
				var rt := t if side < 0 else t - 1.0
				if rt >= 0.0 and rt < 0.6:
					draw_set_transform(base + Vector2(side, 0), 0.0, Vector2(1, 0.4))
					draw_arc(Vector2.ZERO, 2.0 + rt * 12.0, 0, TAU, 16, Color(1, 1, 1, 0.6 * (1.0 - rt / 0.6)), 1.0)
					draw_set_transform(Vector2.ZERO)


class Air extends Node2D:
	var flower_spots: Array[Vector2] = []
	var pond_center := Vector2.ZERO
	var sea_y := 0.0
	var forest_spots: Array[Vector2] = []
	var map_size := Vector2.ZERO
	var _time := 0.0
	var _butterflies: Array = []      # [중심, 위상, 색]
	var _bees: Array = []
	var _dragonflies: Array = []
	var _gulls: Array = []            # [위치, 속도, 위상]
	var _leaves: Array = []           # [위치, 시간, 색]
	var _clouds: Array = []           # [위치, 크기]
	var _fireflies: Array = []        # [중심, 위상]

	func setup() -> void:
		var colors := [Color(1, 0.85, 0.3), Color(1, 1, 1), Color(0.6, 0.75, 1), Color(1, 0.6, 0.75), Color(1, 0.6, 0.25)]
		for i in flower_spots.size():
			_butterflies.append([flower_spots[i], randf() * TAU, colors[i % colors.size()]])
			if i % 2 == 0:
				_bees.append([flower_spots[i] + Vector2(randf_range(-10, 10), 0), randf() * TAU])
		for i in 4:
			_dragonflies.append([pond_center, randf() * TAU, randf_range(0.6, 1.0)])
		for i in 5:
			_gulls.append([Vector2(randf_range(0, map_size.x), sea_y + randf_range(10, 120)), randf_range(14, 24) * (1.0 if randf() < 0.5 else -1.0), randf() * TAU])
		for i in 18:
			var home: Vector2 = flower_spots[i % flower_spots.size()] if i % 3 != 0 and not flower_spots.is_empty() else pond_center + Vector2(randf_range(-120, 120), randf_range(-70, 70))
			_fireflies.append([home + Vector2(randf_range(-30, 30), randf_range(-20, 10)), randf() * TAU])
		for i in 5:
			_clouds.append([Vector2(randf_range(0, map_size.x), randf_range(0, map_size.y)), randf_range(40, 80)])

	func _process(delta: float) -> void:
		_time += delta
		for g in _gulls:
			g[0].x += g[1] * delta
			g[0].y += sin(_time * 0.5 + g[2]) * 4.0 * delta
			if g[0].x < -40.0:
				g[0].x = map_size.x + 30.0
			elif g[0].x > map_size.x + 40.0:
				g[0].x = -30.0
		for c in _clouds:
			c[0].x += 6.0 * delta
			if c[0].x > map_size.x + 120.0:
				c[0] = Vector2(-120.0, randf_range(0, map_size.y))
		if not forest_spots.is_empty() and randf() < delta * 2.5:
			var colors := [Color(0.85, 0.55, 0.2), Color(0.75, 0.75, 0.25), Color(0.4, 0.65, 0.25)]
			_leaves.append([forest_spots.pick_random() + Vector2(randf_range(-20, 20), -30), 0.0, colors.pick_random()])
		for l in _leaves:
			l[1] += delta
			l[0] += Vector2(sin(l[1] * 2.5) * 10.0, 9.0) * delta
		_leaves = _leaves.filter(func(l): return l[1] < 4.0)
		queue_redraw()

	## 반딧불이 위치 (밤에만, NightOverlay 불빛)
	func firefly_lights() -> Array:
		var result: Array = []
		if Game.darkness("outdoor").a < 0.4:
			return result
		for f in _fireflies:
			var p := _firefly_pos(f)
			result.append(Vector4(p.x, p.y, 9.0, 0.5 + 0.5 * absf(sin(_time * 2.0 + f[1]))))
		return result

	func _firefly_pos(f: Array) -> Vector2:
		var t: float = _time * 0.5 + f[1]
		return f[0] + Vector2(sin(t) * 18.0 + sin(t * 2.7) * 5.0, cos(t * 0.8) * 10.0 - 10.0)

	func _draw() -> void:
		var canvas := get_viewport().get_canvas_transform()
		var view := (canvas.affine_inverse() * get_viewport().get_visible_rect()).grow(40)
		var dark := Game.darkness("outdoor").a
		# 반딧불이 (밤)
		if dark > 0.4:
			for f in _fireflies:
				var p := _firefly_pos(f)
				if view.has_point(p):
					var glow := 0.4 + 0.6 * absf(sin(_time * 2.0 + f[1]))
					draw_circle(p, 2.5, Color(0.9, 1, 0.5, 0.25 * glow))
					draw_rect(Rect2(p - Vector2(0.7, 0.7), Vector2(1.4, 1.4)), Color(0.95, 1, 0.6, glow))
		var daytime := dark < 0.3
		# 구름 그림자 (땅 위를 천천히 지나감)
		for c in _clouds:
			if view.grow(c[1]).has_point(c[0]):
				draw_set_transform(c[0], 0.0, Vector2(1, 0.55))
				draw_circle(Vector2.ZERO, c[1], Color(0.05, 0.1, 0.2, 0.08))
				draw_circle(Vector2(c[1] * 0.6, -c[1] * 0.2), c[1] * 0.7, Color(0.05, 0.1, 0.2, 0.06))
				draw_set_transform(Vector2.ZERO)
		# 나비 (낮)
		for b in (_butterflies if daytime else []):
			var t: float = _time * 0.7 + b[1]
			var p: Vector2 = b[0] + Vector2(sin(t) * 22.0 + sin(t * 2.3) * 6.0, cos(t * 0.8) * 10.0 - 14.0 + sin(t * 3.1) * 3.0)
			if not view.has_point(p):
				continue
			var flap := absf(sin(_time * 14.0 + b[1])) * 2.2
			var col: Color = b[2]
			draw_rect(Rect2(p + Vector2(-flap - 0.5, -1.5), Vector2(flap, 2.5)), col)
			draw_rect(Rect2(p + Vector2(0.5, -1.5), Vector2(flap, 2.5)), col)
			draw_rect(Rect2(p + Vector2(-0.5, -1.5), Vector2(1, 3)), Color(0.2, 0.15, 0.1))
		# 벌 (낮)
		for b in (_bees if daytime else []):
			var t: float = _time * 2.0 + b[1]
			var p: Vector2 = b[0] + Vector2(sin(t) * 8.0 + sin(t * 3.7) * 3.0, sin(t * 1.7) * 4.0 - 8.0)
			if not view.has_point(p):
				continue
			draw_rect(Rect2(p - Vector2(1.5, 1), Vector2(3, 2)), Color(1, 0.8, 0.15))
			draw_rect(Rect2(p - Vector2(0.3, 1), Vector2(0.8, 2)), Color(0.15, 0.1, 0.05))
			var wing := absf(sin(_time * 40.0)) * 1.5
			draw_rect(Rect2(p + Vector2(-1, -1 - wing), Vector2(2, wing)), Color(1, 1, 1, 0.7))
		# 잠자리 (연못 위를 휙휙)
		for d in _dragonflies:
			var t: float = _time * d[2] + d[1]
			var dart := floorf(t) + smoothstep(0.0, 0.3, fmod(t, 1.0))
			var p := pond_center + Vector2(sin(dart * 2.1 + d[1]) * 90.0, cos(dart * 1.3 + d[1]) * 50.0 - 12.0)
			if not view.has_point(p):
				continue
			draw_rect(Rect2(p - Vector2(3, 0.5), Vector2(6, 1)), Color(0.25, 0.55, 0.85))
			var w := absf(sin(_time * 50.0)) * 2.0
			draw_rect(Rect2(p + Vector2(-0.5, -w - 0.5), Vector2(3, w)), Color(0.85, 0.95, 1, 0.6))
			draw_rect(Rect2(p + Vector2(-0.5, 0.5), Vector2(3, w)), Color(0.85, 0.95, 1, 0.6))
		# 갈매기 (물 위에 그림자)
		for g in _gulls:
			var p: Vector2 = g[0]
			if not view.has_point(p):
				continue
			var flap := sin(_time * 6.0 + g[2]) * 3.0
			draw_set_transform(p + Vector2(0, 26), 0.0, Vector2(1, 0.5))
			draw_circle(Vector2.ZERO, 3.0, Color(0, 0, 0, 0.12))
			draw_set_transform(Vector2.ZERO)
			draw_polyline(PackedVector2Array([p + Vector2(-6, flap), p + Vector2(-2, -1), p, p + Vector2(2, -1), p + Vector2(6, flap)]), Color(1, 1, 1), 1.5)
			draw_rect(Rect2(p - Vector2(0.8, 0.5), Vector2(1.6, 2)), Color(0.9, 0.9, 0.9))
		# 나뭇잎
		for l in _leaves:
			var p: Vector2 = l[0]
			if not view.has_point(p):
				continue
			var a := clampf(4.0 - float(l[1]), 0.0, 1.0)
			draw_set_transform(p, sin(float(l[1]) * 3.0), Vector2.ONE)
			draw_rect(Rect2(-1.5, -1, 3, 2), Color(l[2], a))
			draw_set_transform(Vector2.ZERO)
