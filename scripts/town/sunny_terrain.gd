# 햇살 마을 땅 모양 (광산 마을과 같은 크기·타일 종류를 씀)
#   북쪽: 바다와 모래 (광산 마을에서 오는 다리가 닿는 곳)
#   가운데: 분수 광장 + 시계탑, 서쪽 시장 거리, 남쪽 마을회관
#   동쪽 위: 햇살 놀이공원 (회전목마 · 대관람차) / 동쪽 아래: 꽃 언덕과 풍차
#   남서쪽: 주택가 / 남쪽 가운데: 호수 / 남서쪽 끝: 과수원
class_name SunnyTerrain

const W := TownTerrain.W
const H := TownTerrain.H
const T := TownTerrain.T

const PLAZA_CENTER := Vector2i(41, 32)
const PLAZA_R := 6
const LAKE_CENTER := Vector2(62, 57)
const LAKE_RADIUS := Vector2(10.5, 6.0)
const MARKET := Rect2i(11, 26, 23, 13)          # 시장 거리 (돌바닥)
const PARK := Rect2i(74, 12, 37, 17)            # 놀이공원 (돌바닥, 울타리)
const BRIDGE_X := 40                             # 다리 (x 40 ~ 42)
const ROAD_Y := 31                               # 동서 큰길 (y 31 ~ 33)
const PIER_X := 100                              # 동쪽 낚시 부두 (x 100 ~ 101)


## 개울 가운데 x (y마다 굽이침). 큰길을 지나는 곳은 곧게
static func river_x(y: int) -> int:
	if y >= ROAD_Y - 3 and y <= ROAD_Y + 5:
		return 68
	return 67 + int(round(sin(y * 0.22) * 1.6))


## 개울 다리 칸들 (고치면 나무 다리가 됨)
static func bridge_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(ROAD_Y, ROAD_Y + 3):
		for x in range(river_x(y) - 1, river_x(y) + 2):
			cells.append(Vector2i(x, y))
	return cells


static func sea_bottom(x: int) -> int:
	return 6 + int(round(sin(x * 0.18) * 1.0))


static func build() -> PackedByteArray:
	var g := PackedByteArray()
	g.resize(W * H)
	g.fill(T.GRASS)
	# 북쪽 바다 + 모래사장
	for x in W:
		var sb := sea_bottom(x)
		for y in sb + 3:
			g[y * W + x] = T.SEA if y < sb else (T.SHALLOW if y == sb else T.SAND)
	# 가장자리 숲 (서·동·남)
	for y in range(9, H):
		for x in W:
			if x < 3 or x > W - 4 or y > H - 6:
				g[y * W + x] = T.FOREST
	# 꽃 언덕 (풍차 둘레)
	for y in range(38, 74):
		for x in range(66, 116):
			if Vector2((x - 92.0) / 24.0, (y - 56.0) / 17.0).length() <= 1.0 + sin(x * 0.9 + y) * 0.05:
				g[y * W + x] = T.MEADOW
	# 호수
	for y in range(48, 68):
		for x in range(48, 76):
			var d := Vector2((x - LAKE_CENTER.x) / LAKE_RADIUS.x, (y - LAKE_CENTER.y) / LAKE_RADIUS.y)
			if d.length() <= 1.0 + sin(x * 1.1 + y) * 0.05:
				g[y * W + x] = T.POND
	# 과수원 밭고랑 (남서쪽)
	for y in range(62, 76, 2):
		for x in range(7, 34):
			g[y * W + x] = T.FARM
	# 길
	_road(g, BRIDGE_X, 9, BRIDGE_X + 2, 74)          # 다리에서 남쪽으로 이어지는 큰길
	_road(g, 5, 31, W - 5, 33)                       # 동서 큰길
	_road(g, 6, 47, BRIDGE_X, 48)                    # 주택가 길
	_road(g, 91, 29, 93, 30)                         # 놀이공원 정문으로
	_road(g, 91, 34, 92, 50)                         # 풍차 언덕으로
	_road(g, 20, 49, 21, 60)                         # 과수원으로
	# 시장 거리 (길까지 돌바닥)
	for y in range(MARKET.position.y, MARKET.end.y):
		for x in range(MARKET.position.x, MARKET.end.x):
			g[y * W + x] = T.PLAZA
	# 분수 광장 + 시계탑 받침
	for y in range(PLAZA_CENTER.y - PLAZA_R, PLAZA_CENTER.y + PLAZA_R + 1):
		for x in range(PLAZA_CENTER.x - PLAZA_R - 1, PLAZA_CENTER.x + PLAZA_R + 2):
			if Vector2(x - PLAZA_CENTER.x, y - PLAZA_CENTER.y).length() <= PLAZA_R + 0.4:
				g[y * W + x] = T.PLAZA
	for y in range(23, 29):
		for x in range(45, 52):
			g[y * W + x] = T.PLAZA
	# 놀이공원
	for y in range(PARK.position.y, PARK.end.y):
		for x in range(PARK.position.x, PARK.end.x):
			g[y * W + x] = T.PLAZA
	# 개울: 바다에서 호수를 지나 남쪽 숲까지 마을을 가름 (큰길 위는 다리 - 고치기 전에는 물)
	for y in range(sea_bottom(68), H):
		var rx := river_x(y)
		for x in range(rx - 1, rx + 2):
			g[y * W + x] = T.POND
	if Game.sunny_repaired("bridge"):
		for c in bridge_cells():
			g[c.y * W + c.x] = T.DOCK
	# 동쪽 낚시 부두
	for y in range(0, sea_bottom(PIER_X) + 2):
		for x in range(PIER_X, PIER_X + 2):
			g[y * W + x] = T.DOCK
	# 광산 마을에서 오는 다리 (바다 위)
	for y in range(0, sea_bottom(BRIDGE_X + 1) + 2):
		for x in range(BRIDGE_X, BRIDGE_X + 3):
			g[y * W + x] = T.DOCK
	return g


static func _road(g: PackedByteArray, x0: int, y0: int, x1: int, y1: int) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if x >= 0 and x < W and y >= 0 and y < H and g[y * W + x] != T.POND:
				g[y * W + x] = T.PATH
