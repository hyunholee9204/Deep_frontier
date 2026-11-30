# 던전 스테이지 하나 (예: 1-3)
# 왼쪽 입구 방 -> 전투 방 여러 개가 옆으로 이어짐 (보스 스테이지는 마지막이 보스 방)
# 세계마다 방 크기·모양(기둥, 지그재그 벽, 가운데 섬, 긴 통로 ...)·장애물 모습·함정(용암, 독, 거미줄, 빙판 ...)이 다름
# 중력 없이 WASD로 상하좌우 자유롭게 움직임 (몬스터도 마찬가지)
# 방에 들어가면 양쪽 문이 잠기고 몬스터가 무리(웨이브)로 나타남. 다 잡으면 문이 열림
# 모든 방을 깨면 클리어 -> 이번 판 전리품 + 클리어 보상. 쓰러지면 이번 판 전리품은 잃음
extends Node2D

const TILE := 16
const ROOM_H := 16                 # 방 안쪽 최대 높이 (칸). 방마다 이보다 낮을 수 있음 (위쪽이 막힘)
const FLOOR_ROW := ROOM_H + 1      # 바닥 첫 줄
const MAP_ROWS := ROOM_H + 3
const ENTRANCE_W := 12
const ENTRANCE_H := 10
const WALL_W := 2
const DOOR_H := 4
## 문 위치: 바닥에서 조금 위 (가장 낮은 방에도 들어가도록)
const DOOR_TOP := FLOOR_ROW - 7

enum Tile { WALL, PLATFORM, DOOR, BACK, OBSTACLE }

@onready var map: TileMapLayer = $Map
@onready var back: TileMapLayer = $Back
@onready var backdrop: Node2D = $Backdrop
@onready var player: CharacterBody2D = $Player
@onready var fighter: Fighter = $Fighter
@onready var monsters_root: Node2D = $Monsters
@onready var dungeon_hud: CanvasLayer = $DungeonHud
@onready var exit_sign: Node2D = $ExitSign

var stage := 0
var difficulty := "easy"
var world := {}
var accent := Color.WHITE
var rooms: Array[Dictionary] = []
var map_width := 0
var run_coins := 0                 # 이번 판에서 모은 골드 (클리어해야 받음)
var run_items := {}                # 이번 판에서 모은 재료
var boss: Monster = null

var _current := -1                 # 지금 싸우는 방 번호 (-1 = 없음)
var _wave := 0
var _alive := 0
var _waiting := false              # 다음 웨이브를 기다리는 중
var _finished := false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	Sound.play_music("mine")
	stage = Game.dungeon_stage
	difficulty = Game.dungeon_difficulty
	world = DungeonData.world_info(stage)
	accent = world["accent"]
	_rng.randomize()
	$Background.color = world["bg"]
	var tile_set := _make_tileset()
	map.tile_set = tile_set
	back.tile_set = tile_set
	_build_layout()
	$Background.position = Vector2(-200, -200)
	$Background.size = Vector2(map_width * TILE + 400, MAP_ROWS * TILE + 400)
	backdrop.setup(self)

	# 플레이어: 몬스터와 몸이 부딪히지 않도록 다른 충돌층 사용 (지형하고만 부딪힘)
	player.collision_layer = 4
	player.collision_mask = 1
	player.free_move = true
	player.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	player.velocity = Vector2.ZERO
	player.pickaxe_pivot.visible = true          # 손에 든 검이 보이도록 (광부 안전모는 쓰지 않음)
	player.global_position = Vector2((WALL_W + 4) * TILE, mid_y())
	exit_sign.global_position = Vector2((WALL_W + 1.2) * TILE, FLOOR_ROW * TILE)
	_hold_best_sword()

	fighter.setup(player, self)
	fighter.died.connect(_on_player_died)
	dungeon_hud.setup(self)

	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = map_width * TILE
	camera.limit_bottom = MAP_ROWS * TILE
	await get_tree().process_frame
	camera.reset_smoothing()
	dungeon_hud.banner("%s   %s" % [DungeonData.stage_name(stage), world["name"]], accent)


# 가방에서 가장 좋은 검을 손에 듦
func _hold_best_sword() -> void:
	if not Game.held_sword().is_empty():
		return
	var sword := Game.best_sword_ref()
	if sword == "":
		return
	var index := Game.hotbar.find(sword)
	if index < 0:
		index = Game.hotbar.find("")
		if index < 0:
			index = Game.selected_slot
		Game.set_hotbar_slot(index, sword)
	Game.select_slot(index)


func stage_name() -> String:
	return DungeonData.stage_name(stage)


func level() -> int:
	return DungeonData.level(stage)


# ---------- 지형 ----------

func _make_tileset() -> TileSet:
	var img := Image.create(TILE * 5, TILE, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = stage * 7 + 3
	var wall: Color = world["wall"]
	var bg: Color = world["bg"]
	for y in TILE:
		for x in TILE:
			# 벽: 돌 벽돌
			var row := y / 4
			var off := 4 if row % 2 else 0
			var mortar := y % 4 == 3 or (x + off) % 8 == 7
			var c := wall.darkened(0.35) if mortar else wall.darkened(rng.randf() * 0.12).lightened(0.06 if y % 4 == 0 else 0.0)
			img.set_pixel(x, y, c)
			# 발판: 위쪽 5픽셀만 나무 판자
			if y < 5:
				var plank := Color(0.5, 0.34, 0.2)
				img.set_pixel(TILE + x, y, plank.lightened(0.15) if y == 0 else (plank.darkened(0.35) if y == 4 or x % 8 == 0 else plank.darkened(rng.randf() * 0.1)))
			else:
				img.set_pixel(TILE + x, y, Color(0, 0, 0, 0))
			# 잠긴 문: 쇠창살
			var bar := x % 4 == 1 or y == 2 or y == 13
			img.set_pixel(TILE * 2 + x, y, Color(0.55, 0.55, 0.6) if bar else Color(0.05, 0.04, 0.05, 0.55))
			if bar and x % 4 == 1:
				img.set_pixel(TILE * 2 + x + 1, y, Color(0.3, 0.3, 0.34))
			# 뒷벽: 어두운 벽돌
			var back_mortar := y % 8 == 7 or (x + (8 if (y / 8) % 2 else 0)) % 16 == 15
			img.set_pixel(TILE * 3 + x, y, bg.lightened(0.04) if back_mortar else bg.lightened(0.09 + rng.randf() * 0.03))
			# 장애물: 세계마다 다른 모습 (상자, 버섯, 묘비, 거미줄 고치, 흑요석, 얼음, 유적 돌, 이끼 통나무, 수정, 쇠블록)
			img.set_pixel(TILE * 4 + x, y, _obstacle_pixel(DungeonData.world_of(stage), x, y, rng))
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE, TILE)
	tile_set.add_physics_layer()
	var source := TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(img)
	source.texture_region_size = Vector2i(TILE, TILE)
	tile_set.add_source(source, 0)
	var h := TILE / 2.0
	var square := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	for i in 5:
		source.create_tile(Vector2i(i, 0))
	for i in [Tile.WALL, Tile.DOOR, Tile.OBSTACLE]:
		var data := source.get_tile_data(Vector2i(i, 0), 0)
		data.add_collision_polygon(0)
		data.set_collision_polygon_points(0, 0, square)
	var plat := source.get_tile_data(Vector2i(Tile.PLATFORM, 0), 0)      # 위에서만 밟히는 발판
	plat.add_collision_polygon(0)
	plat.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, -h + 5), Vector2(-h, -h + 5)]))
	plat.set_collision_polygon_one_way(0, 0, true)
	return tile_set


func _set_tile(cell: Vector2i, tile: int) -> void:
	map.set_cell(cell, 0, Vector2i(tile, 0))


func _build_layout() -> void:
	var defs := DungeonData.stage_rooms(stage, _rng, difficulty)
	# 방 위치 정하기: [입구] 벽 [방1] 벽 [방2] ... 벽
	var x := WALL_W + ENTRANCE_W
	for d in defs:
		var w: int = d["w"]
		var h: int = d["h"]
		rooms.append({"x0": x + WALL_W, "x1": x + WALL_W + w, "top": FLOOR_ROW - h, "waves": d["waves"], "boss": d["boss"],
			"type": d["type"], "state": "idle", "wall_left": x, "wall_right": x + WALL_W + w, "hazard_list": []})
		x += WALL_W + w
	map_width = x + WALL_W
	# 전부 벽으로 채운 뒤 방 안쪽을 파냄
	for cx in map_width:
		for r in MAP_ROWS:
			_set_tile(Vector2i(cx, r), Tile.WALL)
	_carve(WALL_W, WALL_W + ENTRANCE_W, FLOOR_ROW - ENTRANCE_H)
	for i in rooms.size():
		var room := rooms[i]
		_carve(room["x0"], room["x1"], room["top"])
		_carve_door(room["wall_left"])
		_place_obstacles(room)
		_place_hazards(room, defs[i]["hazards"])


# 방 안쪽 파기 (뒷벽 그림 깔기)
func _carve(x0: int, x1: int, top: int) -> void:
	for cx in range(x0, x1):
		for r in range(top, FLOOR_ROW):
			map.erase_cell(Vector2i(cx, r))
			back.set_cell(Vector2i(cx, r), 0, Vector2i(Tile.BACK, 0))


func _block(room: Dictionary, c: int, r: int) -> void:
	var cell := Vector2i(room["x0"] + c, room["top"] + r)
	if cell.y >= room["top"] and cell.y < FLOOR_ROW and cell.x >= room["x0"] and cell.x < room["x1"]:
		_set_tile(cell, Tile.OBSTACLE)


## 방 모양에 따라 장애물 놓기 (양쪽 문 앞 4칸은 항상 비워 둠)
##   pillars: 2x2 기둥 몇 개 / columns: 천장·바닥에서 번갈아 내려온 벽 (지그재그 길) / split: 가운데 가로막 (틈 2곳)
##   ring: 가운데 큰 섬 / corridor: 낮고 긴 통로에 상자 몇 개 / boss: 네 귀퉁이 엄폐물
func _place_obstacles(room: Dictionary) -> void:
	var w: int = room["x1"] - room["x0"]
	var h: int = FLOOR_ROW - int(room["top"])
	match room["type"]:
		"pillars":
			var placed: Array[Rect2i] = []
			for i in 2 + _rng.randi() % 3:
				for tries in 12:
					var r := Rect2i(_rng.randi_range(5, w - 7), _rng.randi_range(1, h - 3), 2, 2)
					var ok := true
					for other in placed:
						if other.grow(2).intersects(r):
							ok = false
					if ok:
						placed.append(r)
						break
			for r in placed:
				for dx in 2:
					for dy in 2:
						_block(room, r.position.x + dx, r.position.y + dy)
		"columns":
			var k := clampi(h / 2, 3, h - 5)
			var from_top := _rng.randf() < 0.5
			var c := 6
			while c < w - 6:
				for dy in k:
					_block(room, c, dy if from_top else h - 1 - dy)
				from_top = not from_top
				c += _rng.randi_range(5, 7)
		"split":
			var row := h / 2
			var gap_a := _rng.randi_range(6, maxi(6, w / 2 - 4))
			var gap_b := _rng.randi_range(w / 2 + 1, maxi(w / 2 + 1, w - 10))
			for c in range(4, w - 4):
				if (c >= gap_a and c < gap_a + 4) or (c >= gap_b and c < gap_b + 4):
					continue
				_block(room, c, row)
		"ring":
			var bw := maxi(3, w / 4)
			var bh := maxi(2, h / 3)
			var c0 := (w - bw) / 2
			var r0 := (h - bh) / 2
			for dx in bw:
				for dy in bh:
					_block(room, c0 + dx, r0 + dy)
		"corridor":
			for i in 3 + _rng.randi() % 3:
				_block(room, _rng.randi_range(6, w - 7), _rng.randi_range(0, h - 1))
		"boss":
			for spot in [Vector2i(7, 3), Vector2i(w - 9, 3), Vector2i(7, h - 5), Vector2i(w - 9, h - 5)]:
				for dx in 2:
					for dy in 2:
						_block(room, spot.x + dx, spot.y + dy)


## 함정 깔기 (장애물과 겹치지 않는 바닥에). 위치는 픽셀 Rect2
func _place_hazards(room: Dictionary, kinds: Array) -> void:
	if kinds.is_empty():
		return
	var w: int = room["x1"] - room["x0"]
	var h: int = FLOOR_ROW - int(room["top"])
	var count := 3 if room["boss"] else 2 + _rng.randi() % 3
	for i in count:
		var kind: String = kinds[_rng.randi() % kinds.size()]
		var size := Vector2i(_rng.randi_range(3, 5), _rng.randi_range(2, 3))
		match kind:
			"ice":
				size = Vector2i(_rng.randi_range(6, 10), _rng.randi_range(3, 5))
			"spore", "web":
				size = Vector2i(_rng.randi_range(3, 5), _rng.randi_range(3, 4))
			"spikes":
				size = Vector2i(_rng.randi_range(2, 4), 2)
		size.y = mini(size.y, h - 1)
		for tries in 15:
			var c := _rng.randi_range(5, maxi(5, w - 5 - size.x))
			var r := _rng.randi_range(0, maxi(0, h - size.y))
			var free := true
			for dx in size.x:
				for dy in size.y:
					if map.get_cell_source_id(Vector2i(room["x0"] + c + dx, room["top"] + r + dy)) != -1:
						free = false
			for other in room["hazard_list"]:
				if (other["rect"] as Rect2).grow(TILE).intersects(Rect2(Vector2(room["x0"] + c, room["top"] + r) * TILE, Vector2(size) * TILE)):
					free = false
			if free:
				room["hazard_list"].append({"kind": kind, "rect": Rect2(Vector2(room["x0"] + c, room["top"] + r) * TILE, Vector2(size) * TILE),
					"phase": _rng.randf() * DungeonData.SPIKE_CYCLE})
				break


# 장애물 그림 (16x16 한 칸)
func _obstacle_pixel(w: int, x: int, y: int, rng: RandomNumberGenerator) -> Color:
	var edge := x == 0 or y == 0 or x == TILE - 1 or y == TILE - 1
	var n := rng.randf() * 0.08
	match w:
		0:   # 나무 상자
			var wood := Color(0.58, 0.4, 0.22)
			if edge or x == y or x == TILE - 1 - y:
				return wood.darkened(0.4)
			return wood.darkened(n + (0.12 if y % 5 == 0 else 0.0))
		1:   # 거대 버섯 살 (점박이)
			var cap := Color(0.75, 0.3, 0.45)
			if edge:
				return cap.darkened(0.4)
			return Color(0.95, 0.88, 0.8) if (x * 7 + y * 3) % 11 == 0 else cap.darkened(n)
		2:   # 묘비 돌 (십자가)
			var stone := Color(0.45, 0.45, 0.5)
			if edge:
				return stone.darkened(0.45)
			if (x == 7 or x == 8) and y > 3 and y < 12 or (y == 6 or y == 7) and x > 4 and x < 11:
				return stone.darkened(0.3)
			return stone.lightened(n)
		3:   # 거미줄 고치
			var silk := Color(0.82, 0.8, 0.78)
			if edge:
				return silk.darkened(0.45)
			return silk.darkened(0.2) if (x + y) % 4 == 0 or (x - y + 16) % 5 == 0 else silk.darkened(n)
		4:   # 흑요석 (주황 금)
			if edge:
				return Color(0.08, 0.05, 0.06)
			if (x * 3 + y * 5) % 13 == 0 or (x == y and x % 3 == 0):
				return Color(1.0, 0.45, 0.12)
			return Color(0.18, 0.12, 0.14).lightened(n)
		5:   # 얼음 덩이
			var ice := Color(0.7, 0.88, 1.0)
			if edge:
				return ice.darkened(0.35)
			return Color(0.95, 1, 1) if x + y == 6 or x + y == 7 else ice.darkened(n + y * 0.012)
		6:   # 유적 돌 (새긴 무늬)
			var sand := Color(0.68, 0.6, 0.42)
			if edge:
				return sand.darkened(0.4)
			if (x == 4 or x == 11) and y > 3 and y < 12 or (y == 4 or y == 11) and x > 3 and x < 12:
				return Color(0.35, 0.85, 0.65)
			return sand.darkened(n)
		7:   # 이끼 낀 통나무
			var trunk := Color(0.4, 0.3, 0.18)
			if edge:
				return trunk.darkened(0.4)
			if y < 4:
				return Color(0.35, 0.55, 0.22).darkened(n)
			return trunk.darkened(n + (0.15 if x % 4 == 0 else 0.0))
		8:   # 수정 덩어리
			var crystal := Color(0.5, 0.9, 0.95)
			if edge:
				return crystal.darkened(0.45)
			return crystal.lightened(0.35) if absi(x - y) < 2 else crystal.darkened(n + (0.2 if x > y else 0.0))
		_:   # 쇠블록 (리벳)
			var iron := Color(0.25, 0.22, 0.28)
			if edge:
				return iron.darkened(0.5)
			if (x == 3 or x == 12) and (y == 3 or y == 12):
				return Color(0.6, 0.55, 0.6)
			return iron.lightened(n)


func _carve_door(wall_x: int) -> void:
	for cx in range(wall_x, wall_x + WALL_W):
		for r in range(DOOR_TOP, DOOR_TOP + DOOR_H):
			map.erase_cell(Vector2i(cx, r))


## 방 가운데 높이 (픽셀)
func mid_y() -> float:
	return (DOOR_TOP + DOOR_H / 2.0) * TILE


# 방의 양쪽 문 잠그기 / 열기 (마지막 방의 오른쪽은 원래 막힌 벽)
func _set_doors(index: int, closed: bool) -> void:
	var room := rooms[index]
	var walls: Array[int] = [room["wall_left"]]
	if index < rooms.size() - 1:
		walls.append(room["wall_right"])
	for wall_x in walls:
		for cx in range(wall_x, wall_x + WALL_W):
			for r in range(DOOR_TOP, DOOR_TOP + DOOR_H):
				if closed:
					_set_tile(Vector2i(cx, r), Tile.DOOR)
				else:
					map.erase_cell(Vector2i(cx, r))
	Sound.play("door")
	fighter.shake(0.08)


## 그 위치가 벽(또는 잠긴 문)인지 (투사체용)
func is_solid_at(pos: Vector2) -> bool:
	var cell := map.local_to_map(map.to_local(pos))
	if map.get_cell_source_id(cell) == -1:
		return false
	var tile := map.get_cell_atlas_coords(cell).x
	return tile == Tile.WALL or tile == Tile.DOOR or tile == Tile.OBSTACLE


# ---------- 방 진행 ----------

var _hazard_time := 0.0
var _hazard_tick := 0.0
var hazard_here := ""              # 지금 밟고 있는 함정 (화면 표시용)
var _seen_hazards := {}


func _physics_process(delta: float) -> void:
	_hazard_time += delta
	_apply_hazards(delta)
	if _finished or fighter.dead or _current >= 0:
		return
	var px := player.global_position.x / TILE
	for i in rooms.size():
		var room := rooms[i]
		if room["state"] == "idle" and px > room["x0"] + 1.5 and px < room["x1"] - 0.5:
			_start_room(i)
			return


## 가시 함정이 솟아 있는지 / 곧 솟는지 (그림용)
func spike_state(h: Dictionary) -> int:
	var t := fmod(_hazard_time + float(h["phase"]), DungeonData.SPIKE_CYCLE)
	if t > DungeonData.SPIKE_CYCLE - DungeonData.SPIKE_UP:
		return 2
	if t > DungeonData.SPIKE_CYCLE - DungeonData.SPIKE_UP - DungeonData.SPIKE_WARN:
		return 1
	return 0


func hazard_time() -> float:
	return _hazard_time


# 플레이어 발밑의 함정 효과: 느려짐 / 미끄러움 / 화상·독 (구르는 중에는 바닥 함정을 밟지 않음)
func _apply_hazards(delta: float) -> void:
	var slow := 1.0
	var slip := 1.0
	var dps := 0.0
	hazard_here = ""
	if not fighter.dead and not _finished:
		var foot := player.global_position + Vector2(0, 5)
		for room in rooms:
			if foot.x < room["x0"] * TILE or foot.x > room["x1"] * TILE:
				continue
			for h in room["hazard_list"]:
				if not (h["rect"] as Rect2).has_point(foot):
					continue
				var info: Dictionary = DungeonData.HAZARDS[h["kind"]]
				hazard_here = info["name"]
				if not _seen_hazards.has(h["kind"]):        # 처음 밟으면 어떤 함정인지 알려 줌
					_seen_hazards[h["kind"]] = true
					dungeon_hud.banner("%s  ·  %s" % [info["name"], info["desc"]], info["color"], true)
				slow = minf(slow, float(info.get("slow", 1.0)))
				slip = minf(slip, float(info.get("slip", 1.0)))
				dps = maxf(dps, float(info.get("dps", 0.0)))
				if h["kind"] == "spikes" and spike_state(h) == 2 and player.dash_time <= 0.0:
					fighter.take_hit(maxi(1, int(round(fighter.max_hp * float(info["hit"])))), foot.x - 1.0)
	player.terrain_slow = slow
	player.terrain_slip = slip
	_hazard_tick -= delta
	if dps > 0.0 and player.dash_time <= 0.0 and _hazard_tick <= 0.0:
		_hazard_tick = 0.5
		fighter.hazard_hurt(maxi(1, int(round(fighter.max_hp * dps * 0.5))))


func _start_room(index: int) -> void:
	_current = index
	var room := rooms[index]
	room["state"] = "fighting"
	_set_doors(index, true)
	if room["boss"]:
		var stats := DungeonData.boss_stats(stage, difficulty)
		dungeon_hud.banner("보스 등장!   %s" % stats["name"], Color(1, 0.45, 0.35))
		var pos := Vector2((room["x1"] - 8) * TILE, mid_y())
		boss = _spawn_monster(stats, pos)
		Sound.play("spawn", 0.5)
	else:
		_wave = 0
		_spawn_wave()
	dungeon_hud.refresh_info()


func _spawn_wave() -> void:
	var room := rooms[_current]
	var wave: Array = room["waves"][_wave]
	for id in wave:
		var elite := _rng.randf() < float(DungeonData.difficulty(difficulty)["elite"])
		var stats := DungeonData.monster_stats(id, stage, difficulty, elite)
		_spawn_monster(stats, _pick_spawn(stats, room))
	Sound.play("spawn")
	if room["waves"].size() > 1:
		dungeon_hud.banner("몬스터 무리 %d / %d" % [_wave + 1, room["waves"].size()], Color(1, 0.8, 0.5), true)
	dungeon_hud.refresh_info()


# 방 안 아무 곳 (플레이어와 너무 가깝거나 기둥 안이면 다시 고름)
func _pick_spawn(_stats: Dictionary, room: Dictionary) -> Vector2:
	for tries in 40:
		var pos := Vector2(_rng.randf_range((room["x0"] + 1.5) * TILE, (room["x1"] - 1.5) * TILE),
			_rng.randf_range((room["top"] + 1.0) * TILE, (FLOOR_ROW - 1.0) * TILE))
		if (pos.distance_to(player.global_position) < 90.0 and tries < 35) or _blocked(pos):
			continue
		return pos
	return Vector2((room["x1"] - 3) * TILE, mid_y())


func _blocked(pos: Vector2) -> bool:
	for offset in [Vector2(-10, -10), Vector2(10, -10), Vector2(-10, 10), Vector2(10, 10), Vector2.ZERO]:
		if is_solid_at(pos + offset):
			return true
	return false


func _spawn_monster(stats: Dictionary, pos: Vector2) -> Monster:
	var m := Monster.new()
	m.setup(stats, self)
	m.position = pos
	m.died.connect(_on_monster_died)
	monsters_root.add_child(m)
	_alive += 1
	return m


## 보스가 부하를 부름
func summon_minions(pos: Vector2, count: int) -> void:
	if _current < 0:
		return
	var room := rooms[_current]
	for i in count:
		var id: String = world["monsters"][_rng.randi() % world["monsters"].size()]
		var stats := DungeonData.monster_stats(id, stage, difficulty)
		var x := clampf(pos.x + _rng.randf_range(-60.0, 60.0), (room["x0"] + 1.5) * TILE, (room["x1"] - 1.5) * TILE)
		var y := clampf(pos.y + _rng.randf_range(-60.0, 60.0), (room["top"] + 1.0) * TILE, (FLOOR_ROW - 1.0) * TILE)
		_spawn_monster(stats, Vector2(x, y))
	Sound.play("spawn", 0.8)
	dungeon_hud.refresh_info()


func monster_count() -> int:
	return get_tree().get_nodes_in_group("monsters").size()


func _on_monster_died(m: Monster) -> void:
	_alive -= 1
	var lv := level()
	if m.boss:
		var coins := int(round((30 + lv * 2) * float(DungeonData.difficulty(difficulty)["reward"]) * (1.0 + Enchant.weapon(fighter.weapon_ref(), "luck") / 100.0)))
		run_coins += coins
		DungeonFx.float_text(self, m.global_position + Vector2(0, -20), "+%d G" % coins, Color(1, 0.85, 0.3), 30)
		boss = null
		for other in get_tree().get_nodes_in_group("monsters"):       # 보스가 쓰러지면 부하도 사라짐
			(other as Monster).kill()
	else:
		var coins := DungeonData.kill_coins(lv, _rng, difficulty, m.elite)
		coins = int(round(coins * (1.0 + Enchant.weapon(fighter.weapon_ref(), "luck") / 100.0)))      # 행운
		run_coins += coins
		DungeonFx.float_text(self, m.global_position + Vector2(0, -10), "+%d G" % coins, Color(1, 0.85, 0.3), 20)
		if _rng.randf() < (0.5 if m.elite else 0.12):
			run_items["약초"] = int(run_items.get("약초", 0)) + 1
			DungeonFx.float_text(self, m.global_position + Vector2(0, -18), "약초 +1", Color(0.55, 1, 0.5), 20)
		elif _rng.randf() < (0.4 if m.elite else 0.06):
			run_items["괴물 뼈"] = int(run_items.get("괴물 뼈", 0)) + 1
			DungeonFx.float_text(self, m.global_position + Vector2(0, -18), "괴물 뼈 +1", Color(0.95, 0.9, 0.8), 20)
	dungeon_hud.refresh_info()
	if _alive > 0 or _current < 0 or _waiting or _finished:
		return
	var room := rooms[_current]
	if not room["boss"] and _wave + 1 < room["waves"].size():
		_waiting = true
		await get_tree().create_timer(0.9).timeout
		_waiting = false
		if fighter.dead or _finished:
			return
		_wave += 1
		_spawn_wave()
	else:
		_room_cleared()


func _room_cleared() -> void:
	var index := _current
	rooms[index]["state"] = "cleared"
	_current = -1
	_set_doors(index, false)
	var all_clear := true
	for room in rooms:
		if room["state"] != "cleared":
			all_clear = false
	dungeon_hud.refresh_info()
	if all_clear:
		_stage_clear()
	else:
		dungeon_hud.banner("방 클리어!  다음 방으로 →", Color(0.6, 1, 0.6))


# ---------- 끝 ----------

func _stage_clear() -> void:
	_finished = true
	var first := Game.clear_dungeon_stage(stage)
	var reward := DungeonData.clear_reward(stage, first, _rng, difficulty)
	var total_items := run_items.duplicate()
	for item in reward["items"]:
		total_items[item] = int(total_items.get(item, 0)) + int(reward["items"][item])
	Game.add_coins(run_coins + int(reward["coins"]))
	for item in total_items:
		Game.add_item(item, total_items[item])
	Sound.play("treasure")
	dungeon_hud.banner("스테이지 클리어!", Color(1, 0.85, 0.35))
	Game.save_game()
	await get_tree().create_timer(1.4).timeout
	dungeon_hud.show_result(true, {"run_coins": run_coins, "reward_coins": reward["coins"], "items": total_items, "first": first})


func _on_player_died() -> void:
	_finished = true
	dungeon_hud.banner("쓰러졌다...", Color(1, 0.4, 0.35))
	Game.save_game()
	await get_tree().create_timer(1.5).timeout
	dungeon_hud.show_result(false, {"run_coins": run_coins, "items": run_items})


func room_progress() -> Vector2i:
	var cleared := 0
	for room in rooms:
		if room["state"] == "cleared":
			cleared += 1
	return Vector2i(cleared, rooms.size())


func fighting() -> bool:
	return _current >= 0


func banner(text: String, color: Color = Color.WHITE) -> void:
	dungeon_hud.banner(text, color)
