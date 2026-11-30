# 건축 부지: 300칸 x 100칸의 넓은 빈 땅에 원하는 블록으로 자유롭게 건축
# - 앞 층(Front): 부딪히는 블록 / 뒤 층(Back): 배경벽 (통과, 조금 어둡게 보임)
# - F: 비행 모드 켜기/끄기, X: 앞/뒤 층 바꾸기, B: 블록 목록, - / =: 확대·축소
# - 설비(용광로)는 2x2칸을 차지하는 물건으로 설치 (Game.build_data["objects"], 왼쪽 아래 칸 기준)
# 지은 블록은 Game.build_data 에 저장
extends Node2D

signal block_changed(cell: Vector2i, minimap_color: Color)

const WIDTH := 300
const GROUND_ROW := 100      # 땅 윗면 줄 (이 줄부터 아래는 부술 수 없는 땅)
const HEIGHT := 106
const SKY := Color(0.53, 0.78, 0.95)
const ZOOMS: Array[float] = [3.0, 2.0, 1.5, 1.0, 0.7]
const LAYER_KEYS: Array[String] = ["front", "back"]
const OBJECT_SCENE := preload("res://scenes/objects/house_object.tscn")
## 입구의 블록 창고 건물 자리 (여기에는 블록을 놓을 수 없음)
const WAREHOUSE_AREA := Rect2i(15, 92, 9, 8)

@onready var front: TileMapLayer = $Front
@onready var back: TileMapLayer = $Back
@onready var player: CharacterBody2D = $Player
@onready var camera: Camera2D = $Player/Camera2D
@onready var info_label: Label = %BuildInfo
@onready var spawns: Node2D = $Spawns

## 지금 블록을 놓는 층 (0 앞, 1 뒤)
var layer := 0
var _zoom_index := 0
var _objects := {}       # 설비 칸(왼쪽 아래) -> 노드
var _occupied := {}      # 설비가 차지한 모든 칸 -> 설비 칸 이름


func _ready() -> void:
	Sound.play_music("village")
	front.tile_set = BuildBlocks.make_tileset(true)
	back.tile_set = BuildBlocks.make_tileset(false)
	back.collision_enabled = false
	_make_ground()
	for i in 2:
		var cells: Dictionary = Game.build_data[LAYER_KEYS[i]]
		for key in cells:
			var parts: PackedStringArray = key.split(",")
			_layer_node(i).set_cell(Vector2i(int(parts[0]), int(parts[1])), 0, Vector2i(int(cells[key]), 0))
	for key in Game.build_data["objects"]:
		_spawn_object(key)
	add_child(NightOverlay.create("outdoor"))           # 낮과 밤
	_clear_warehouse_area()

	var saved: Variant = Game.take_load_position()
	var spawn: Node2D = spawns.get_node_or_null(Game.spawn_id) if Game.spawn_id != "" else null
	if spawn == null:
		spawn = spawns.get_node("entrance")
	player.global_position = saved if saved != null else spawn.global_position
	player.set_mine_gear(true)          # 손에 든 블록이 보이도록
	player.look.helmet = false
	player.fly_mode = true

	camera.limit_left = 0
	camera.limit_right = WIDTH * BuildBlocks.TILE
	camera.limit_top = 0
	camera.limit_bottom = HEIGHT * BuildBlocks.TILE
	_update_info()
	await get_tree().process_frame
	camera.reset_smoothing()


## 이 장면이 건축 부지인지 (HUD가 블록 목록 키를 받을지 판단)
## 밤 불빛: 플레이어 주변 + 설치한 용광로
func light_sources() -> Array:
	var result: Array = []
	var p := get_node_or_null("Player") as Node2D
	if p != null:
		result.append(Vector4(p.global_position.x, p.global_position.y - 6.0, 40.0, 0.55))
	for key in _objects:
		var node: Node2D = _objects[key]
		result.append(Vector4(node.global_position.x, node.global_position.y - 14.0, 64.0, 0.9))
	return result


func is_build_area() -> bool:
	return true


func _make_ground() -> void:
	var grass := BuildBlocks.id_of("부지 잔디")
	var dirt := BuildBlocks.id_of("부지 흙")
	var bedrock := BuildBlocks.id_of("부지 기반암")
	for x in WIDTH:
		front.set_cell(Vector2i(x, GROUND_ROW), 0, Vector2i(grass, 0))
		for y in range(GROUND_ROW + 1, HEIGHT - 1):
			front.set_cell(Vector2i(x, y), 0, Vector2i(dirt, 0))
		front.set_cell(Vector2i(x, HEIGHT - 1), 0, Vector2i(bedrock, 0))


func _layer_node(index: int) -> TileMapLayer:
	return front if index == 0 else back


## 블록을 놓을 수 있는 칸인지 (땅 위, 부지 안, 창고 자리가 아님)
func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < WIDTH and cell.y >= 0 and cell.y < GROUND_ROW and not WAREHOUSE_AREA.has_point(cell)


# 창고가 생기기 전에 그 자리에 지어 둔 블록·설비는 가방으로 돌려줌
func _clear_warehouse_area() -> void:
	var returned := 0
	for x in range(WAREHOUSE_AREA.position.x, WAREHOUSE_AREA.end.x):
		for y in range(WAREHOUSE_AREA.position.y, WAREHOUSE_AREA.end.y):
			var cell := Vector2i(x, y)
			for i in 2:
				var id := get_block(i, cell)
				if id >= 0:
					set_block(i, cell, -1)
					Game.add_item(BuildBlocks.get_info(id)["name"], 1)
					returned += 1
			var key := object_at(cell)
			if key != "":
				Game.furnace_cancel("b:" + key)
				remove_object(key)
				returned += 1
	if returned > 0:
		Game.hud.show_toast("블록 창고 자리에 있던 블록 %d개를 가방으로 돌려받았어요" % returned, Color(1, 0.85, 0.5))


func get_block(index: int, cell: Vector2i) -> int:
	var node := _layer_node(index)
	return node.get_cell_atlas_coords(cell).x if node.get_cell_source_id(cell) != -1 else -1


## 블록 놓기(-1이면 없애기) + 저장 + 미니맵 갱신
func set_block(index: int, cell: Vector2i, id: int) -> void:
	var node := _layer_node(index)
	var cells: Dictionary = Game.build_data[LAYER_KEYS[index]]
	var key := "%d,%d" % [cell.x, cell.y]
	if id < 0:
		node.erase_cell(cell)
		cells.erase(key)
	else:
		node.set_cell(cell, 0, Vector2i(id, 0))
		cells[key] = id
	block_changed.emit(cell, minimap_color(cell))


# ---------- 설비 (용광로) ----------

static func _origin_of(key: String) -> Vector2i:
	var parts := key.split(",")
	return Vector2i(int(parts[0]), int(parts[1]))


## 설비가 차지하는 칸 (왼쪽 아래 칸 기준 2x2)
static func object_cells(origin: Vector2i) -> Array[Vector2i]:
	return [origin, origin + Vector2i(1, 0), origin + Vector2i(0, -1), origin + Vector2i(1, -1)]


## 그 칸에 있는 설비 이름 ("" = 없음)
func object_at(cell: Vector2i) -> String:
	return _occupied.get(cell, "")


func can_place_object(origin: Vector2i) -> bool:
	for cell in object_cells(origin):
		if not in_bounds(cell) or get_block(0, cell) >= 0 or object_at(cell) != "":
			return false
	return true


func place_object(origin: Vector2i) -> bool:
	if not can_place_object(origin) or not Game.remove_item(Game.FURNACE_ITEM, 1):
		return false
	var key := "%d,%d" % [origin.x, origin.y]
	Game.build_data["objects"][key] = {"type": Game.FURNACE_ITEM}
	_spawn_object(key)
	for cell in object_cells(origin):
		block_changed.emit(cell, minimap_color(cell))
	return true


## 설비 회수 (굽는 중이거나 꺼내지 않은 블록이 있으면 회수하지 않음)
func remove_object(key: String) -> bool:
	if Game.furnaces.has("b:" + key):
		Game.hud.show_toast("굽는 중이거나 꺼내지 않은 블록이 있는 용광로는 회수할 수 없어요", Color(1, 0.6, 0.5))
		return false
	Game.build_data["objects"].erase(key)
	if _objects.has(key):
		_objects[key].queue_free()
		_objects.erase(key)
	for cell in object_cells(_origin_of(key)):
		_occupied.erase(cell)
		block_changed.emit(cell, minimap_color(cell))
	Game.add_item(Game.FURNACE_ITEM, 1)
	return true


func _spawn_object(key: String) -> void:
	var origin := _origin_of(key)
	var node: HouseObject = OBJECT_SCENE.instantiate()
	node.kind = HouseObject.Kind.FURNACE
	node.furnace_id = "b:" + key
	node.prompt = "용광로 사용하기"
	node.position = Vector2((origin.x + 1) * BuildBlocks.TILE, (origin.y + 1) * BuildBlocks.TILE)   # 2칸 너비의 가운데 바닥
	add_child(node)
	move_child(node, $Builder.get_index())      # 캐릭터보다 뒤에 그려지도록
	_objects[key] = node
	for cell in object_cells(origin):
		_occupied[cell] = key


## 캐릭터 몸과 겹치는 칸인지 (걸을 때 몸 안에 블록을 놓지 않도록)
func overlaps_player(cell: Vector2i) -> bool:
	var t := BuildBlocks.TILE
	var cell_rect := Rect2(Vector2(cell) * t, Vector2(t, t)).grow(-0.5)
	return cell_rect.intersects(Rect2(player.global_position - Vector2(6, 7), Vector2(12, 14)))


func _player_in_solid() -> bool:
	var t := BuildBlocks.TILE
	var body := Rect2(player.global_position - Vector2(6, 7), Vector2(12, 14))
	for x in range(floori(body.position.x / t), floori(body.end.x / t) + 1):
		for y in range(floori(body.position.y / t), floori(body.end.y / t) + 1):
			var id := get_block(0, Vector2i(x, y))
			if id >= 0 and BuildBlocks.is_solid(id) and overlaps_player(Vector2i(x, y)):
				return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if not Game.can_act():
		return
	if event.is_action_pressed("fly"):
		if player.fly_mode and _player_in_solid():
			Game.hud.show_toast("블록 안에서는 걷기 모드로 바꿀 수 없어요", Color(1, 0.6, 0.5))
		else:
			player.fly_mode = not player.fly_mode
			player.velocity = Vector2.ZERO
		_update_info()
	elif event.is_action_pressed("build_layer"):
		layer = 1 - layer
		_update_info()
	elif event.is_action_pressed("zoom_in") or event.is_action_pressed("zoom_out"):
		_zoom_index = clampi(_zoom_index + (1 if event.is_action_pressed("zoom_out") else -1), 0, ZOOMS.size() - 1)
		var z := ZOOMS[_zoom_index]
		camera.create_tween().tween_property(camera, "zoom", Vector2(z, z), 0.15)
		_update_info()


func _update_info() -> void:
	info_label.text = "건축 모드     [X] %s     [F] %s     [B] 블록 목록     [- =] 확대 %d%%" % [
		"앞 층 (부딪힘)" if layer == 0 else "뒤 층 (배경벽)",
		"비행 중" if player.fly_mode else "걷는 중",
		int(round(ZOOMS[_zoom_index] / ZOOMS[0] * 100))]


# ---------- 미니맵 ----------

func minimap_color(cell: Vector2i) -> Color:
	if WAREHOUSE_AREA.has_point(cell):
		return Color(0.62, 0.3, 0.24) if cell.y > WAREHOUSE_AREA.position.y + 2 else Color(0.45, 0.22, 0.18)
	if _occupied.has(cell):
		return Color(0.5, 0.48, 0.47)
	var id := get_block(0, cell)
	if id >= 0:
		return BuildBlocks.map_color(id)
	id = get_block(1, cell)
	if id >= 0:
		return BuildBlocks.map_color(id).darkened(0.35)
	return SKY


func minimap_data() -> Dictionary:
	var img := Image.create_empty(WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
	for y in HEIGHT:
		for x in WIDTH:
			img.set_pixel(x, y, minimap_color(Vector2i(x, y)))
	return {"image": img, "origin": Vector2.ZERO, "cell": BuildBlocks.TILE, "zoom": 1.6, "world": self}


func minimap_title() -> String:
	var cell := front.local_to_map(player.global_position)
	return "건축 부지  (X %d, Y %d)" % [cell.x, GROUND_ROW - 1 - cell.y]
