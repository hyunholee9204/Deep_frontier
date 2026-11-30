# 마을 땅 모양 (위에서 내려다보기): 칸마다 지형 종류를 정하고, 타일 그림과 충돌을 코드로 만듦
#   북쪽: 숲과 절벽 (서쪽 절벽에 광산 입구, 동쪽 절벽에 던전 동굴)
#   가운데: 분수 광장과 가게들, 아래 거리에 집들
#   서쪽: 숲 속 연못 / 동쪽: 울타리 목장과 밭 / 남쪽: 모래사장, 나무 부두, 바다
class_name TownTerrain

const TILE := 16
const W := 120
const H := 84

enum T { GRASS, FOREST, PATH, PLAZA, SAND, SHALLOW, SEA, POND, FARM, CLIFF, DOCK, MEADOW }

const COLORS := {
	T.GRASS: Color(0.45, 0.7, 0.33), T.FOREST: Color(0.33, 0.55, 0.27), T.PATH: Color(0.76, 0.62, 0.43),
	T.PLAZA: Color(0.7, 0.68, 0.64), T.SAND: Color(0.94, 0.86, 0.64), T.SHALLOW: Color(0.45, 0.78, 0.86),
	T.SEA: Color(0.22, 0.5, 0.74), T.POND: Color(0.32, 0.62, 0.68), T.FARM: Color(0.52, 0.36, 0.22),
	T.CLIFF: Color(0.56, 0.54, 0.5), T.DOCK: Color(0.62, 0.44, 0.26), T.MEADOW: Color(0.47, 0.72, 0.35),
}
const VARIANTS := 4

## 분수 광장 중심과 반지름 (칸)
const PLAZA_CENTER := Vector2i(60, 36)
const PLAZA_R := 7
const POND_CENTER := Vector2(17, 46)
## 햇살 마을로 가는 다리 (x 40 ~ 42)
const SUNNY_BRIDGE_X := 40
const POND_RADIUS := Vector2(8.5, 5.5)


static func walkable(t: int) -> bool:
	return not (t == T.SHALLOW or t == T.SEA or t == T.POND or t == T.CLIFF)


static func is_water(t: int) -> bool:
	return t == T.SHALLOW or t == T.SEA or t == T.POND


## 모래사장이 시작되는 줄 / 바다가 시작되는 줄 (x마다 물결 모양)
static func sand_top(x: int) -> int:
	return 64 + int(round(sin(x * 0.15) * 1.5))


static func sea_top(x: int) -> int:
	return 69 + int(round(sin(x * 0.1 + 1.0) * 1.5 + sin(x * 0.27) * 0.8))


## 지형 만들기 -> 칸마다 종류 (y * W + x)
static func build() -> PackedByteArray:
	var g := PackedByteArray()
	g.resize(W * H)
	g.fill(T.GRASS)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024

	# 북쪽 숲
	for y in 9:
		for x in W:
			g[y * W + x] = T.FOREST
	# 서쪽·동쪽 가장자리 숲 띠
	for y in range(9, 66):
		for x in W:
			if x < 3 or x > W - 4:
				g[y * W + x] = T.FOREST
	# 큰길 동쪽 끝: 건축 부지 길안내판이 잘 보이도록 숲을 걷어 낸 빈터
	for y in range(29, 42):
		for x in range(113, W):
			if Vector2((x - 117.0) / 5.0, (y - 35.5) / 6.5).length() <= 1.0:
				g[y * W + x] = T.GRASS
	# 서쪽 숲 (연못 주변)
	for y in range(26, 64):
		for x in range(3, 31):
			if rng.randf() < 0.9:
				g[y * W + x] = T.FOREST
	# 절벽 (아래 가장자리를 들쭉날쭉하게)
	for x in range(6, 34):
		var bottom := 9 + int(round(sin(x * 0.7) * 0.8))
		for y in range(3, bottom + 1):
			g[y * W + x] = T.CLIFF
	for x in range(87, 116):
		var bottom := 9 + int(round(sin(x * 0.6 + 2.0) * 0.8))
		for y in range(3, bottom + 1):
			g[y * W + x] = T.CLIFF
	# 꽃밭 (군데군데)
	for i in 26:
		var c := Vector2i(rng.randi_range(32, 86), rng.randi_range(16, 62))
		var r := rng.randi_range(1, 3)
		for y in range(c.y - r, c.y + r + 1):
			for x in range(c.x - r - 1, c.x + r + 2):
				if Vector2(x - c.x, (y - c.y) * 1.3).length() <= r + 0.3 and g[y * W + x] == T.GRASS:
					g[y * W + x] = T.MEADOW
	# 연못
	for y in range(38, 54):
		for x in range(6, 30):
			var d := Vector2((x - POND_CENTER.x) / POND_RADIUS.x, (y - POND_CENTER.y) / POND_RADIUS.y)
			if d.length() <= 1.0 + sin(x * 1.3 + y) * 0.06:
				g[y * W + x] = T.POND
			elif d.length() <= 1.35:
				g[y * W + x] = T.GRASS                    # 연못가 풀밭
	# 마법사의 탑 앞마당 (큰길 북쪽 숲속 빈터)
	for y in range(26, 35):
		for x in range(19, 31):
			if Vector2((x - 24.5) / 6.5, (y - 31.0) / 5.0).length() <= 1.0 + sin(x * 1.7 + y) * 0.08:
				g[y * W + x] = T.GRASS
	# 밭
	for y in range(57, 62):
		for x in range(76, 87):
			g[y * W + x] = T.FARM
	# 길 (흙길)
	_road(g, 8, 35, W - 1, 37)                  # 큰길 (동서)
	_road(g, 18, 14, 103, 15)                   # 북쪽 길
	_road(g, 59, 14, 61, 64)                    # 남북 큰길 (북쪽 길 -> 광장 -> 바닷가)
	_road(g, 18, 10, 20, 15)                    # 광산 입구로
	_road(g, 101, 10, 103, 15)                  # 던전 동굴로
	_road(g, 30, 53, 92, 54)                    # 아랫거리 (집들 앞)
	_road(g, 29, 36, 30, 53)                    # 연못 쪽 샛길
	_road(g, 24, 44, 30, 45)
	_road(g, 24, 32, 24, 34)                    # 마법사의 탑 문 앞
	_road(g, 80, 41, 87, 42)                    # 목장 문으로
	# 광장 (분수 둘레 돌바닥)
	for y in range(PLAZA_CENTER.y - PLAZA_R, PLAZA_CENTER.y + PLAZA_R + 1):
		for x in range(PLAZA_CENTER.x - PLAZA_R - 1, PLAZA_CENTER.x + PLAZA_R + 2):
			if Vector2(x - PLAZA_CENTER.x, y - PLAZA_CENTER.y).length() <= PLAZA_R + 0.4:
				g[y * W + x] = T.PLAZA
	# 모래사장 + 바다
	for x in W:
		for y in range(sand_top(x), H):
			g[y * W + x] = T.SEA if y >= sea_top(x) else T.SAND
	for y in H:
		for x in W:
			if g[y * W + x] == T.SEA:
				for d in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -2)]:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx >= 0 and nx < W and ny >= 0 and g[ny * W + nx] == T.SAND:
						g[y * W + x] = T.SHALLOW
						break
	# 햇살 마을로 가는 다리 (모래사장에서 남쪽 바다 위로 맵 끝까지)
	for y in range(sand_top(41) + 1, H):
		for x in range(SUNNY_BRIDGE_X, SUNNY_BRIDGE_X + 3):
			g[y * W + x] = T.DOCK
	# 나무 부두 (바다 위로 뻗음)
	for y in range(sand_top(67) + 1, 78):
		for x in range(66, 69):
			g[y * W + x] = T.DOCK
	for x in range(63, 72):
		for y in range(75, 78):
			g[y * W + x] = T.DOCK
	return g


static func _road(g: PackedByteArray, x0: int, y0: int, x1: int, y1: int) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if x >= 0 and x < W and y >= 0 and y < H and g[y * W + x] != T.CLIFF:
				g[y * W + x] = T.PATH


static func at(g: PackedByteArray, x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= W or y >= H:
		return T.FOREST
	return g[y * W + x]


# ---------- 타일 그림 ----------

static func make_tileset() -> TileSet:
	var img := Image.create_empty(TILE * VARIANTS, TILE * T.size(), false, Image.FORMAT_RGBA8)
	for t in T.size():
		for v in VARIANTS:
			_paint(img, t, v)
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE, TILE)
	tile_set.add_physics_layer()
	tile_set.set_physics_layer_collision_layer(0, 1)
	var source := TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(img)
	source.texture_region_size = Vector2i(TILE, TILE)
	tile_set.add_source(source, 0)
	var h := TILE / 2.0
	var square := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	for t in T.size():
		for v in VARIANTS:
			source.create_tile(Vector2i(v, t))
			if not walkable(t):
				var data := source.get_tile_data(Vector2i(v, t), 0)
				data.add_collision_polygon(0)
				data.set_collision_polygon_points(0, 0, square)
	return tile_set


static func _paint(img: Image, t: int, v: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = t * 97 + v * 13 + 5
	var ox := v * TILE
	var oy := t * TILE
	var base: Color = COLORS[t]
	for y in TILE:
		for x in TILE:
			var c := base.darkened(rng.randf() * 0.06).lightened(rng.randf() * 0.04)
			match t:
				T.PLAZA:
					var row := y / 5
					var off := 3 if row % 2 else 0
					if y % 5 == 4 or (x + off + v) % 7 == 6:
						c = base.darkened(0.22)
					elif y % 5 == 0:
						c = base.lightened(0.08)
				T.FARM:
					if y % 4 == 3:
						c = base.darkened(0.3)
					elif y % 4 == 0:
						c = base.lightened(0.1)
				T.DOCK:
					if x % 5 == 4:
						c = base.darkened(0.45)
					elif (x / 5 + v) % 2 == 0 and y == (x * 3 + v * 5) % TILE:
						c = base.darkened(0.25)
					elif x % 5 == 0:
						c = base.lightened(0.1)
				T.SEA, T.SHALLOW, T.POND:
					if (y + v * 3) % 8 == 0 and x % 7 < 3:
						c = base.lightened(0.12)
				T.CLIFF:
					if (x * 7 + y * 3 + v) % 23 == 0:
						c = base.darkened(0.3)
			img.set_pixel(ox + x, oy + y, c)
	# 잔무늬
	match t:
		T.GRASS, T.FOREST, T.MEADOW:
			for i in 5:
				var bx := rng.randi_range(1, 14)
				var by := rng.randi_range(2, 14)
				img.set_pixel(ox + bx, oy + by, base.darkened(0.25))
				img.set_pixel(ox + bx, oy + by - 1, base.darkened(0.15))
			img.set_pixel(ox + rng.randi_range(1, 14), oy + rng.randi_range(1, 14), base.lightened(0.18))
			if t == T.FOREST:
				for i in 2:
					img.set_pixel(ox + rng.randi_range(1, 14), oy + rng.randi_range(1, 14), Color(0.5, 0.38, 0.2))
			if t == T.MEADOW:
				var flowers := [Color(1, 1, 1), Color(1, 0.88, 0.3), Color(1, 0.55, 0.7), Color(0.7, 0.6, 1)]
				for i in 3:
					var fx := rng.randi_range(1, 13)
					var fy := rng.randi_range(1, 13)
					var fc: Color = flowers[rng.randi() % flowers.size()]
					img.set_pixel(ox + fx, oy + fy, fc)
					img.set_pixel(ox + fx + 1, oy + fy, fc)
					img.set_pixel(ox + fx, oy + fy + 1, fc.darkened(0.15))
		T.PATH, T.SAND:
			for i in 4:
				var px := rng.randi_range(1, 14)
				var py := rng.randi_range(1, 14)
				img.set_pixel(ox + px, oy + py, base.darkened(0.2))
				img.set_pixel(ox + px + 1, oy + py, base.lightened(0.15))


# ---------- 가장자리 장식 (한 번만 그림) ----------
# 길·광장·밭·모래 가장자리의 풀 테두리, 절벽 앞면과 그림자, 광장 테두리돌, 물가 진한 테두리
class Edges extends Node2D:
	var grid: PackedByteArray

	func _draw() -> void:
		var t := TILE
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for y in H:
			for x in W:
				var k := TownTerrain.at(grid, x, y)
				var p := Vector2(x * t, y * t)
				if k == T.PATH or k == T.PLAZA or k == T.FARM or k == T.SAND or k == T.DOCK:
					for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
						var n := TownTerrain.at(grid, x + d.x, y + d.y)
						if n == T.GRASS or n == T.MEADOW or n == T.FOREST:
							_fringe(p, d, COLORS[n], rng)
				if k == T.PLAZA:
					for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
						if TownTerrain.at(grid, x + d.x, y + d.y) != T.PLAZA:
							var a := p + Vector2(maxi(d.x, 0) * (t - 2), maxi(d.y, 0) * (t - 2))
							draw_rect(Rect2(a, Vector2(t if d.x == 0 else 2, t if d.y == 0 else 2)), Color(0.5, 0.48, 0.45))
				if k == T.CLIFF and TownTerrain.at(grid, x, y + 1) != T.CLIFF:
					# 절벽 앞면 (아래로 깎인 바위) + 아래 그림자
					var face := Color(0.42, 0.4, 0.38)
					draw_rect(Rect2(p + Vector2(0, 5), Vector2(t, 11)), face)
					for i in 4:
						draw_rect(Rect2(p + Vector2(rng.randi_range(0, 13), rng.randi_range(6, 14)), Vector2(1, rng.randi_range(2, 5))), face.darkened(0.3))
					draw_rect(Rect2(p + Vector2(0, 5), Vector2(t, 1)), Color(0.66, 0.64, 0.6))
					draw_rect(Rect2(p + Vector2(0, 16), Vector2(t, 4)), Color(0, 0, 0, 0.18))
				if TownTerrain.is_water(k):
					for d in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0)]:
						var n := TownTerrain.at(grid, x + d.x, y + d.y)
						if not TownTerrain.is_water(n) and n != T.DOCK:
							var a := p + Vector2(maxi(d.x, 0) * (t - 2), 0)
							draw_rect(Rect2(a, Vector2(t if d.x == 0 else 2, t if d.y == 0 else 2)), COLORS[k].darkened(0.25))

	func _fringe(p: Vector2, d: Vector2i, c: Color, rng: RandomNumberGenerator) -> void:
		var t := float(TILE)
		for i in 5:
			var s := rng.randf_range(1.0, 3.0)
			var along := rng.randf_range(0, t - 2)
			var r: Rect2
			match d:
				Vector2i(0, -1):
					r = Rect2(p + Vector2(along, 0), Vector2(2, s))
				Vector2i(0, 1):
					r = Rect2(p + Vector2(along, t - s), Vector2(2, s))
				Vector2i(-1, 0):
					r = Rect2(p + Vector2(0, along), Vector2(s, 2))
				_:
					r = Rect2(p + Vector2(t - s, along), Vector2(s, 2))
			draw_rect(r, c.darkened(rng.randf() * 0.1))
