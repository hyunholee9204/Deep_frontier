# 블록으로 이루어진 지형: 생성, 조회, 파괴를 담당
# 광산마다 정해진 지형 번호(seed)로 만들기 때문에, 같은 번호면 항상 같은 지형이 나옴
# -> 처음 모습은 다시 만들고, 캐거나 쌓아서 바뀐 칸만 따로 저장하면 광산이 그대로 유지됨
class_name World
extends TileMapLayer

const TILE := 16      # 블록 한 칸의 픽셀 크기
const SURFACE := 12   # 평균 지표면 높이 (위에서부터 칸 수)

var width := 80       # 맵 가로 칸 수 (광산마다 다름)
var height := 60      # 맵 세로 칸 수
## 처음 만들어졌을 때 캘 수 있는 블록 수 (채굴 진행도 계산용)
var solid_total := 0

enum Block { DIRT, STONE, COAL, IRON, GOLD, BEDROCK, CHEST, COPPER, AMETHYST, DIAMOND }

## 광산마다 숨겨지는 보물상자 수
const CHEST_COUNT := 10

## 블록이 캐지거나 놓일 때 (미니맵이 해당 점의 색을 고침)
signal block_changed(cell: Vector2i, minimap_color: Color)

const SKY_COLOR := Color(0.53, 0.78, 0.95)
const CAVE_COLOR := Color(0.17, 0.12, 0.09)

# 블록 정보: 이름, 체력(곡괭이로 때려야 하는 양, -1은 파괴 불가),
#            tier(캐려면 필요한 곡괭이 단계: 0 맨손, 1 나무, 2 돌, 3 철, 4 금)
# 블록 색은 ItemIcon.BLOCK_COLORS 에서 관리 (인벤토리 그림과 같은 색)
var block_info := {
	Block.DIRT:    {"name": "흙",     "hp": 12, "tier": 0, "rank": 0},
	Block.STONE:   {"name": "돌",     "hp": 30, "tier": 1, "rank": 1},
	Block.COAL:    {"name": "석탄",   "hp": 40, "tier": 1, "rank": 1},
	Block.IRON:    {"name": "철광석", "hp": 72, "tier": 2, "rank": 3},
	Block.GOLD:    {"name": "금광석", "hp": 108, "tier": 3, "rank": 4},
	Block.BEDROCK: {"name": "기반암", "hp": -1, "tier": 99, "rank": 0},
	Block.CHEST:   {"name": "보물상자", "hp": 1, "tier": 0, "rank": 0},    # 맨손으로도 한 번에 열림
	Block.COPPER:  {"name": "구리광석", "hp": 56, "tier": 1, "rank": 2},
	Block.AMETHYST: {"name": "자수정", "hp": 126, "tier": 3, "rank": 4},
	Block.DIAMOND: {"name": "다이아몬드", "hp": 170, "tier": 4, "rank": 5},
}

var _surface: Array[int] = []   # x 좌표별 실제 지표면 높이
## 이 광산의 모습 (Mines.LOOKS): 흙·돌 색, 무늬, 동굴 벽 색 등
var look: Dictionary = {}
var _original := PackedInt32Array()   # 처음 만들어졌을 때의 블록 (칸마다, -1 = 빈칸)


func _ready() -> void:
	_build_tileset()


# ---------- 외부에서 쓰는 함수 ----------

## 해당 칸의 블록 종류. 비어 있으면 -1
func get_block(cell: Vector2i) -> int:
	if get_cell_source_id(cell) == -1:
		return -1
	return get_cell_atlas_coords(cell).x


func get_block_name(id: int) -> String:
	return block_info[id]["name"]


func get_hp(id: int) -> int:
	return block_info[id]["hp"]


## 광물의 단단함: 곡괭이보다 단단하면 캘 때 내구도가 더 닳음
func get_rank(id: int) -> int:
	return int(block_info[id].get("rank", 0))


## 캐려면 필요한 곡괭이 단계
func get_required_tier(id: int) -> int:
	return block_info[id]["tier"]


## 파편 효과에 쓸 대표 색 (광물이면 반점 색)
func get_color(id: int) -> Color:
	return ItemIcon.main_color(get_block_name(id))


func remove_block(cell: Vector2i) -> void:
	erase_cell(cell)
	block_changed.emit(cell, minimap_color(cell))


func place_block(cell: Vector2i, id: int) -> void:
	set_cell(cell, 0, Vector2i(id, 0))
	block_changed.emit(cell, minimap_color(cell))


## 미니맵에서 이 칸의 색 (빈칸이면 지표면 위는 하늘, 아래는 동굴 배경)
func minimap_color(cell: Vector2i) -> Color:
	return map_color(get_block(cell), cell.y, look)


## 광산 전체를 칸 1개 = 픽셀 1개인 미니맵 이미지로
func build_minimap_image() -> Image:
	var img := Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	for y in height:
		for x in width:
			img.set_pixel(x, y, minimap_color(Vector2i(x, y)))
	return img


## 캐릭터가 지표면에서 몇 칸 아래에 있는지
func depth_at(world_pos: Vector2) -> int:
	var cell := local_to_map(to_local(world_pos))
	var x := clampi(cell.x, 0, width - 1)
	return maxi(0, cell.y - _surface[x] + 1)


## 좌표 (X: 왼쪽 끝부터 몇 번째 칸, Y: 평균 지표면 기준 높이 - 아래로 갈수록 음수)
func coords_at(world_pos: Vector2) -> Vector2i:
	var cell := local_to_map(to_local(world_pos))
	return Vector2i(cell.x, SURFACE - 1 - cell.y)


## 아이템 이름으로 블록 종류 찾기 (없으면 -1)
func get_block_id(item_name: String) -> int:
	for id in block_info:
		if block_info[id]["name"] == item_name:
			return id
	return -1


## 처음 만들어졌을 때의 블록 (-1 = 빈칸)
func original_block(cell: Vector2i) -> int:
	if cell.x < 0 or cell.y < 0 or cell.x >= width or cell.y >= height:
		return -1
	return _original[cell.y * width + cell.x]


## x 칸에서 위에서부터 처음 만나는 블록의 높이 (지금 모습 기준 - 캐거나 쌓은 것 반영)
func top_solid_y(x: int) -> int:
	for y in height:
		if get_block(Vector2i(x, y)) >= 0:
			return y
	return height - 1


## 플레이어가 들어왔을 때 설 위치 (맵 가운데, 지금 지형의 땅 바로 위)
func get_spawn_position() -> Vector2:
	var x := width / 2
	return to_global(map_to_local(Vector2i(x, top_solid_y(x) - 1)))


## 입구 자리: near_x 에서 가장 가까운, 처음 땅 표면이 그대로 남아 있는 칸 (아래로 판 굴이나 쌓은 블록은 피함)
## 처음 지형 기준이라, 플레이어가 가운데를 깊이 파 내려가도 입구는 항상 땅 위에 있음
func entrance_column(near_x: int) -> int:
	for d in width:
		for x in [near_x + d, near_x - d]:
			if x < 1 or x > width - 2:
				continue
			var top := _surface[x]
			if get_block(Vector2i(x, top)) >= 0 and get_block(Vector2i(x, top - 1)) < 0 and get_block(Vector2i(x, top - 2)) < 0:
				return x
	return clampi(near_x, 1, width - 2)


## 입구 칸의 땅 윗면 위치 (표지판)
func entrance_ground(x: int) -> Vector2:
	return to_global(map_to_local(Vector2i(x, _surface[x]))) - Vector2(0, TILE / 2.0)


## 입구 칸 위에 캐릭터가 설 위치 (몸 가운데)
func entrance_spawn(x: int) -> Vector2:
	return to_global(map_to_local(Vector2i(x, _surface[x] - 1)))


## 특정 x 칸의 땅 윗면 위치 (표지판 등을 땅 위에 세울 때 사용)
func get_ground_position(x: int) -> Vector2:
	return to_global(map_to_local(Vector2i(x, top_solid_y(x)))) - Vector2(0, TILE / 2.0)


# ---------- 지형 생성 ----------

## 광산 정보(Mines.LIST 중 하나)와 지형 번호로 지형 생성
func generate(info: Dictionary, seed_value: int) -> void:
	clear()
	look = Mines.look_of(info)
	_build_tileset()                     # 이 광산의 색·무늬로 블록 그림을 다시 만듦
	var grid := build_grid(info, seed_value)
	width = grid["width"]
	height = grid["height"]
	_surface = grid["surface"]
	_original = grid["blocks"]
	solid_total = grid["solid"]
	for y in height:
		for x in width:
			var id := _original[y * width + x]
			if id >= 0:
				set_cell(Vector2i(x, y), 0, Vector2i(id, 0))


## 지형 데이터만 계산 (타일을 실제로 놓지 않음 -> 광산 선택 화면 미리보기에도 사용)
## 같은 광산 정보와 지형 번호면 항상 같은 결과
static func build_grid(info: Dictionary, seed_value: int) -> Dictionary:
	var w: int = info["width"]
	var h: int = info["height"]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var height_noise := FastNoiseLite.new()
	height_noise.seed = rng.randi()
	height_noise.frequency = 0.05

	var cave_noise := FastNoiseLite.new()
	cave_noise.seed = rng.randi()
	cave_noise.frequency = 0.08

	var lk := Mines.look_of(info)
	var cave_mode: String = lk.get("caves", "normal")
	if cave_mode == "caverns":
		cave_noise.frequency = 0.045
	var surface: Array[int] = []
	surface.resize(w)
	var blocks := PackedInt32Array()
	blocks.resize(w * h)
	blocks.fill(-1)
	for x in w:
		var top := SURFACE + int(round(height_noise.get_noise_1d(x) * float(lk.get("hills", 3.0))))
		if lk.has("valley"):                       # 가운데가 깊게 파인 계곡
			var d := (x - w / 2.0) / (w * 0.2)
			top += int(round(float(lk["valley"]) * exp(-d * d)))
		surface[x] = top
		for y in h:
			var id := -1
			if x == 0 or x == w - 1 or y == h - 1:
				id = Block.BEDROCK                     # 맵 테두리는 부술 수 없는 벽
			elif y >= top:
				if y - top > 6 and _is_cave(x, y, cave_mode, cave_noise, info["caves"]):
					id = -1                            # 동굴 (빈 공간)
				else:
					id = _pick_block(x, y, y - top, info, rng)
			blocks[y * w + x] = id
	_carve_shape(blocks, w, h, surface, String(lk.get("shape", "")), rng)
	var solid := 0
	for i in blocks.size():
		if blocks[i] >= 0 and blocks[i] != Block.BEDROCK:
			solid += 1
	_hide_chests(blocks, w, h, surface, rng)
	return {"width": w, "height": h, "surface": surface, "blocks": blocks, "solid": solid}


## 보물상자 숨기기: 맵을 가로로 10구역으로 나눠 구역마다 하나씩,
## 가능하면 사방이 막힌 바위 속(동굴에서 보이지 않는 곳)에 둠. 지형 번호가 같으면 항상 같은 자리
static func _hide_chests(blocks: PackedInt32Array, w: int, h: int, surface: Array[int], rng: RandomNumberGenerator) -> void:
	var zone := float(w - 2) / CHEST_COUNT
	for i in CHEST_COUNT:
		var fallback := -1
		for attempt in 40:
			var x := 1 + int(zone * i + rng.randf() * zone)
			x = clampi(x, 1, w - 2)
			var y := rng.randi_range(surface[x] + 8, h - 3)
			if y >= h - 2:
				continue
			var index := y * w + x
			if blocks[index] != Block.STONE and blocks[index] != Block.COAL:
				continue
			if fallback < 0:
				fallback = index
			var enclosed := true
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if blocks[(y + d.y) * w + (x + d.x)] < 0:
					enclosed = false
			if enclosed:
				fallback = index
				break
		if fallback >= 0:
			blocks[fallback] = Block.CHEST


## 지도·미리보기에서 칸의 색 (광물 위치가 드러나지 않도록 석탄·철·금은 돌과 같은 색). lk = 광산 모습
static func map_color(id: int, y: int, lk: Dictionary = {}) -> Color:
	match id:
		-1:
			if y < SURFACE + 3:
				return lk.get("sky", SKY_COLOR)
			return lk.get("cave", CAVE_COLOR)
		Block.DIRT:
			return lk.get("dirt", ItemIcon.base_color("흙"))
		Block.BEDROCK:
			return ItemIcon.base_color("기반암")
		_:
			return lk.get("stone", ItemIcon.base_color("돌"))


## 저장해 둔 바뀐 칸들을 적용 ("x,y" -> 블록 종류, -1은 캐낸 칸)
func apply_changes(changes: Dictionary) -> void:
	for key in changes:
		var parts: PackedStringArray = key.split(",")
		var cell := Vector2i(int(parts[0]), int(parts[1]))
		var id := int(changes[key])
		if id < 0:
			erase_cell(cell)
		else:
			set_cell(cell, 0, Vector2i(id % Game.PLACED_OFFSET, 0))   # 내가 놓은 블록은 +100으로 기록돼 있음


## 동굴인지 (광산마다 동굴 모양이 다름)
static func _is_cave(x: int, y: int, mode: String, noise: FastNoiseLite, threshold: float) -> bool:
	match mode:
		"wind":       # 옆으로 길게 뚫린 굴
			return noise.get_noise_2d(x * 0.45, y * 1.8) > threshold - 0.04
		"caverns":    # 거대한 동굴
			return noise.get_noise_2d(x, y) > threshold - 0.1
		"worms":      # 구불구불 이어진 좁은 굴
			return absf(noise.get_noise_2d(x * 0.8, y * 0.8)) < 0.055
	return noise.get_noise_2d(x, y) > threshold


## 미리 파여 있는 구조물
##   trail: 입구 옆에서 비스듬히 내려가는 오솔길 / rusty: 층층이 뚫린 버려진 갱도와 수직 갱도
##   hall: 기둥이 늘어선 대리석 회랑 / abyss: 땅 위에서 바닥 가까이까지 뚫린 낭떠러지
static func _carve_shape(b: PackedInt32Array, w: int, h: int, surface: Array[int], shape: String, rng: RandomNumberGenerator) -> void:
	var dig := func(x: int, y: int) -> void:
		if x > 0 and x < w - 1 and y >= 0 and y < h - 1:
			b[y * w + x] = -1
	match shape:
		"trail":
			var x0 := w / 2 + 5
			var y0 := surface[x0]
			for i in 46:
				var x := x0 + i
				var y := y0 + mini(i / 2, 20)
				for k in 3:
					dig.call(x, y - k)
		"rusty":
			var depths := [12, 26, 40]
			for d in depths:
				var y := SURFACE + int(d)
				if y > h - 6:
					continue
				for x in range(int(w * 0.12), int(w * 0.88)):
					if absi(x - w / 2) > 3 or d > 12:
						for k in 3:
							dig.call(x, y - k)
			for sx in [int(w * 0.28), int(w * 0.72)]:
				for y in range(surface[sx], mini(SURFACE + 41, h - 2)):
					dig.call(sx, y)
					dig.call(sx + 1, y)
		"hall":
			var cy := SURFACE + int(h * 0.42)
			var x0 := w / 2 - 16
			for x in range(x0, x0 + 32):
				for y in range(cy - 8, cy + 1):
					if (x - x0) % 7 in [3, 4] and y < cy and y > cy - 8:
						continue                           # 기둥
					dig.call(x, y)
			for y in range(surface[w / 2 - 12], cy - 7):     # 회랑으로 내려가는 계단 굴
				dig.call(w / 2 - 12, y)
				dig.call(w / 2 - 11, y)
		"abyss":
			var cx := w / 2 + 14
			for y in range(surface[cx] - 1, h - 9):
				var half := 2 + int(round(sin(y * 0.21) * 1.2 + (rng.randf() - 0.5)))
				for x in range(cx - half, cx + half + 1):
					dig.call(x, y)


# 깊이와 광산 특징에 따라 어떤 블록을 놓을지 결정
static func _pick_block(x: int, y: int, depth: int, info: Dictionary, rng: RandomNumberGenerator) -> int:
	if depth < 4:
		return Block.DIRT
	var roll := rng.randf()
	var limit := 0.0
	if depth >= int(info.get("diamond_depth", 99)):
		limit += float(info.get("diamond", 0.0))
		if roll < limit:
			return Block.DIAMOND
	if depth >= int(info.get("amethyst_depth", 99)):
		limit += float(info.get("amethyst", 0.0))
		if roll < limit:
			return Block.AMETHYST
	if depth >= info["gold_depth"]:
		limit += info["gold"]
		if roll < limit:
			return Block.GOLD
	if depth >= info["iron_depth"]:
		limit += info["iron"]
		if roll < limit:
			return Block.IRON
	if depth >= int(info.get("copper_depth", 99)):
		limit += float(info.get("copper", 0.0))
		if roll < limit:
			return Block.COPPER
	limit += info["coal"]
	if roll < limit:
		return Block.COAL
	return Block.STONE


# ---------- 블록 그림과 충돌 정보를 코드로 생성 ----------
# (나중에 픽셀아트 이미지로 교체할 예정인 임시 그래픽)

func _build_tileset() -> void:
	var count := block_info.size()
	var img := Image.create_empty(TILE * count, TILE, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234

	var pattern: String = look.get("pattern", "plain")
	var accent: Color = look.get("accent", Color(1, 0.8, 0.4))
	for id in block_info:
		var block_name := get_block_name(id)
		var base := ItemIcon.base_color(block_name)
		if id == Block.DIRT:
			base = look.get("dirt", base)
		elif id != Block.BEDROCK:
			base = look.get("stone", base)               # 돌과 광석 바탕은 광산마다 다른 색
		var stony: bool = id != Block.DIRT and id != Block.BEDROCK
		var ox: int = id * TILE
		# 바탕색 + 광산 무늬 + 테두리 음영
		for x in TILE:
			for y in TILE:
				var c := base.darkened(rng.randf() * 0.15)
				if stony or (id == Block.DIRT and pattern == "layers"):
					match pattern:
						"rough":
							if rng.randf() < 0.12:
								c = c.darkened(0.25)
						"layers":
							if y % 5 == 0:
								c = c.lightened(0.1)
							elif y % 5 == 4:
								c = c.darkened(0.12)
						"strata":
							if (x + y) % 7 < 2:
								c = c.lerp(accent.darkened(0.4), 0.35)
						"marble":
							if absf(sin(x * 0.55 + y * 0.35) * 4.0 - float(y % 6)) < 0.7:
								c = c.lightened(0.25)
				if x == 0 or y == 0:
					c = c.lightened(0.1)
				elif x == TILE - 1 or y == TILE - 1:
					c = c.darkened(0.25)
				img.set_pixel(ox + x, y, c)
		if stony and (pattern == "crystal" or pattern == "marble") and id == Block.STONE:
			for i in 2:                                      # 박힌 수정 / 금 조각
				var px := rng.randi_range(2, TILE - 3)
				var py := rng.randi_range(2, TILE - 3)
				img.set_pixel(ox + px, py, accent)
				img.set_pixel(ox + px + 1, py, accent.darkened(0.25))
		if id == Block.CHEST:
			_draw_chest_tile(img, ox)
			continue
		# 광물 반점
		var spot_value: Variant = ItemIcon.spot_color(block_name)
		if spot_value != null:
			var spot: Color = spot_value
			for i in 5:
				var sx := rng.randi_range(2, TILE - 5)
				var sy := rng.randi_range(2, TILE - 5)
				for dx in 3:
					for dy in 3:
						if (dx == 0 or dx == 2) and (dy == 0 or dy == 2):
							continue                   # 모서리를 빼서 둥글게
						img.set_pixel(ox + sx + dx, sy + dy, spot.darkened(0.1 * dy))

	tile_set = _make_tileset(img)


# 바위에 박힌 보물상자 칸 (돌 바탕 위에 나무 상자 + 금테 + 자물쇠)
func _draw_chest_tile(img: Image, ox: int) -> void:
	var stone := ItemIcon.base_color("돌")
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for x in TILE:
		for y in TILE:
			img.set_pixel(ox + x, y, stone.darkened(0.15 + rng.randf() * 0.12))
	var wood := Color(0.55, 0.33, 0.15)
	var gold := Color(1, 0.8, 0.28)
	for x in range(2, 14):
		for y in range(4, 14):
			var c := wood if y > 7 else wood.darkened(0.18)        # 위쪽은 뚜껑
			if x == 2 or x == 13 or y == 4 or y == 13:
				c = Color(0.25, 0.14, 0.06)                          # 테두리
			elif x == 4 or x == 11:
				c = gold.darkened(0.15)                              # 금테
			elif y == 7:
				c = Color(0.3, 0.17, 0.08)                           # 뚜껑 이음새
			img.set_pixel(ox + x, y, c)
	for p in [Vector2i(7, 8), Vector2i(8, 8), Vector2i(7, 9), Vector2i(8, 9)]:
		img.set_pixel(ox + p.x, p.y, gold)                           # 자물쇠
	img.set_pixel(ox + 5, 5, gold.lightened(0.4))                    # 반짝임


func _make_tileset(img: Image) -> TileSet:
	var tile_set_res := TileSet.new()
	tile_set_res.tile_size = Vector2i(TILE, TILE)
	tile_set_res.add_physics_layer()

	var source := TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(img)
	source.texture_region_size = Vector2i(TILE, TILE)
	tile_set_res.add_source(source, 0)

	# 모든 블록에 꽉 찬 사각형 충돌 영역 부여
	var h := TILE / 2.0
	var square := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	for id in block_info:
		var coords := Vector2i(id, 0)
		source.create_tile(coords)
		var data := source.get_tile_data(coords, 0)
		data.add_collision_polygon(0)
		data.set_collision_polygon_points(0, 0, square)
	return tile_set_res
