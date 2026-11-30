# 광산: 고른 광산의 지형을 만들고(저장된 변화 적용), 플레이어와 출구 표지판 배치, 카메라 설정
# 블록을 캐거나 쌓으면 Game에 기록해서 다음에 들어와도 그대로 남아 있음
extends Node2D

@onready var world: World = $World
@onready var player: CharacterBody2D = $Player
@onready var exit_sign: Node2D = $ExitSign
@onready var cave_background: ColorRect = $CaveBackground

var _index := 0
var ladders: TileMapLayer                 # 사다리 (부딪히지 않음, 캐릭터 뒤에 그림)
var _ladder_cells := {}                   # "x,y" -> 1 (Game 광산 상태와 같은 딕셔너리)
var torches: MineTorches                  # 놓은 횃불
var night: MineNight                      # 밤 몬스터 · 체력
var decor: MineDecor                      # 광산마다 다른 동굴 장식


func _ready() -> void:
	Sound.play_music("mine")
	_index = Game.current_mine
	var info := Mines.get_info(_index)
	var state := Game.mine_state(_index)
	world.generate(info, state["seed"])
	# 광산 크기가 바뀌었으면(업데이트) 예전 기록이 맞지 않으므로 정리
	var size := [world.width, world.height]
	# 지형 생성 방식이 바뀐 예전 기록(광산 모습 업데이트 전)도 새 지형으로
	var old_gen := int(state.get("gen", 1)) != Mines.GEN_VERSION
	var resized: bool = state["size"] != size or old_gen
	if resized:
		if old_gen and state["visited"] and state["changes"].size() > 0 and Game.hud:
			Game.hud.show_toast.call_deferred("광산이 새로운 모습으로 바뀌었어요! (놓아 둔 사다리·횃불은 가방으로 돌려받았어요)", Color(1, 0.85, 0.5))
		state["changes"].clear()
		state["mined"] = 0
		state["size"] = size
		state["gen"] = Mines.GEN_VERSION
		if old_gen:
			state["chests"] = 0
		if state["ladders"].size() > 0:
			Game.add_item(Game.LADDER_ITEM, state["ladders"].size())     # 지형이 바뀌면 사다리는 돌려받음
			state["ladders"].clear()
		if state["torches"].size() > 0:
			Game.add_item(Game.TORCH_ITEM, state["torches"].size())
			state["torches"].clear()
	state["total"] = world.solid_total
	state["visited"] = true
	world.apply_changes(state["changes"])
	world.block_changed.connect(_on_block_changed)
	# 광산 모습: 캐낸 자리 뒤 동굴 벽 색, 하늘 색, 동굴 장식
	cave_background.color = world.look.get("cave", World.CAVE_COLOR)
	if world.look.has("sky"):
		var sky := ColorRect.new()
		sky.color = world.look["sky"]
		sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sky.position = Vector2(-400, -600)
		sky.size = Vector2(world.width * World.TILE + 800, (World.SURFACE + 3) * World.TILE + 600)
		add_child(sky)
		move_child(sky, 0)
	decor = MineDecor.new()
	decor.name = "Decor"
	add_child(decor)
	move_child(decor, world.get_index())          # 블록 뒤가 아니라 동굴 벽 위, 블록보다 먼저 그림
	decor.setup(world)
	_setup_ladders(state["ladders"])
	player.ladder_check = is_ladder_at
	# 횃불 (사다리 위, 캐릭터 뒤)
	torches = MineTorches.new()
	torches.name = "Torches"
	torches.world = world
	torches.cells = state["torches"]
	add_child(torches)
	move_child(torches, ladders.get_index() + 1)
	# 낮과 밤: 어둠 + 밤 몬스터. 플레이어는 몬스터와 몸이 부딪히지 않는 충돌층으로
	player.collision_layer = 4
	add_child(NightOverlay.create("mine"))
	night = MineNight.new()
	night.name = "MineNight"
	add_child(night)
	night.setup(self, world, player)

	# 입구: "마을로" 표지판과 그 바로 오른쪽 시작 자리 (처음 땅 표면 기준, 판 굴이나 쌓은 블록은 피함)
	var sign_x := world.entrance_column(world.width / 2 - 2)
	exit_sign.global_position = world.entrance_ground(sign_x)
	var spawn_x := world.entrance_column(sign_x + 2)
	# 불러온 게임이면 광산 안 서 있던 자리, 아니면 표지판 옆
	var saved_position: Variant = Game.take_load_position()
	if resized:
		saved_position = null       # 지형이 새로 만들어졌으면 예전 위치는 쓰지 않음
	player.global_position = saved_position if saved_position != null else world.entrance_spawn(spawn_x)
	player.set_mine_gear(true)

	# 땅속 배경 (캐낸 자리 뒤로 하늘 대신 어두운 흙벽이 보이도록)
	var top := (World.SURFACE + 3) * World.TILE
	cave_background.position = Vector2(0, top)
	cave_background.size = Vector2(world.width * World.TILE, world.height * World.TILE - top)

	# 카메라가 맵 밖을 비추지 않도록 제한
	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_left = 0
	camera.limit_right = world.width * World.TILE
	camera.limit_bottom = world.height * World.TILE
	await get_tree().process_frame
	camera.reset_smoothing()


func _on_block_changed(cell: Vector2i, _color: Color) -> void:
	var original := world.original_block(cell)
	var original_name := world.get_block_name(original) if original >= 0 else ""
	Game.record_mine_change(_index, cell, original, world.get_block(cell), original_name)


# ---------- 사다리 ----------

func _setup_ladders(saved: Dictionary) -> void:
	_ladder_cells = saved
	ladders = TileMapLayer.new()
	ladders.name = "Ladders"
	ladders.tile_set = _ladder_tileset()
	add_child(ladders)
	move_child(ladders, world.get_index() + 1)
	ladders.position = world.position
	for key in saved:
		var parts: PackedStringArray = key.split(",")
		var cell := Vector2i(int(parts[0]), int(parts[1]))
		if world.get_block(cell) >= 0:            # 블록과 겹치면 (예전 기록) 정리
			continue
		ladders.set_cell(cell, 0, Vector2i.ZERO)


func has_ladder(cell: Vector2i) -> bool:
	return ladders != null and ladders.get_cell_source_id(cell) != -1


## 그 위치(전역 좌표)에 사다리가 있는지 (플레이어가 씀)
func is_ladder_at(pos: Vector2) -> bool:
	return has_ladder(world.local_to_map(world.to_local(pos)))


func place_ladder(cell: Vector2i) -> void:
	ladders.set_cell(cell, 0, Vector2i.ZERO)
	_ladder_cells["%d,%d" % [cell.x, cell.y]] = 1


func remove_ladder(cell: Vector2i) -> void:
	ladders.erase_cell(cell)
	_ladder_cells.erase("%d,%d" % [cell.x, cell.y])


# 사다리 그림: 양쪽 기둥 + 가로대 3개 (뒤가 비쳐 보임)
static func _ladder_tileset() -> TileSet:
	var t := World.TILE
	var img := Image.create_empty(t, t, false, Image.FORMAT_RGBA8)
	var wood := Color(0.62, 0.42, 0.22)
	for y in t:
		for x in [2, 3, 12, 13]:
			img.set_pixel(x, y, wood.lightened(0.12) if x == 2 or x == 12 else wood.darkened(0.2))
		if y % 5 == 2 or y % 5 == 3:
			for x in range(4, 12):
				img.set_pixel(x, y, wood if y % 5 == 2 else wood.darkened(0.35))
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(t, t)
	var source := TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(img)
	source.texture_region_size = Vector2i(t, t)
	tile_set.add_source(source, 0)
	source.create_tile(Vector2i.ZERO)
	return tile_set


# ---------- 낮과 밤 ----------

## 불빛: 놓은 횃불 + 안전모 불빛 (NightOverlay 가 씀)
func light_sources() -> Array:
	var result: Array = torches.lights()
	result.append_array(decor.lights())
	result.append(Vector4(player.global_position.x, player.global_position.y - 6.0, 56.0 * (1.0 + Enchant.held("eye") / 100.0), 0.95))     # 광부의 눈
	return result


func has_torch(cell: Vector2i) -> bool:
	return torches.has_torch(cell)


# ---------- 보물상자 ----------

## 보물상자를 열었을 때: 내용물을 정해 바로 가방에 넣고, 화려한 연출을 보여줌
func open_treasure(cell: Vector2i) -> void:
	var loot := Mines.roll_treasure(_index)
	Game.add_coins(loot["coins"])
	var items: Dictionary = loot["items"]
	for item in items:
		Game.add_item(item, items[item])

	var fx := TreasureFx.new()
	fx.loot = loot
	fx.position = world.to_global(world.map_to_local(cell))
	add_child(fx)
	Sound.play("treasure")

	var parts: Array[String] = ["+%s G" % MinePanel._comma(loot["coins"])]
	for item in items:
		parts.append("%s x%d" % [item, items[item]])
	var found := Game.mine_chests_found(_index)
	var title := "대박 보물상자!" if loot["jackpot"] else "보물상자 발견!"
	Game.hud.show_toast("%s (%d / %d)   %s" % [title, found, World.CHEST_COUNT, "  ·  ".join(parts)], Color(1, 0.88, 0.4))


# ---------- 미니맵 ----------

func minimap_data() -> Dictionary:
	return {"image": world.build_minimap_image(), "origin": world.global_position, "cell": World.TILE, "zoom": 3.0, "world": world}


func minimap_title() -> String:
	var c := world.coords_at(player.global_position)
	return "%d번 광산  (X %d, Y %d)" % [_index + 1, c.x, c.y]
