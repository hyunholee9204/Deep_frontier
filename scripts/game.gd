# 게임 전체에서 공유하는 상태 (자동 로드: 어디서든 Game.xxx 로 접근)
# 인벤토리(재료 + 장비), 장착, 제작, 수리, 집 창고, 광산 10곳의 상태, 단축키 칸, 돈, 저장/불러오기, 설정, 씬 이동을 담당
#
# 아이템을 가리키는 "참조(ref)" 문자열:
#   - 재료: 이름 그대로 (예: "흙", "철 주괴")
#   - 장비: "#" + 번호 (예: "#3")  -> equipment[3] 에 내구도 등 정보가 있음
extends Node

signal inventory_changed(item: String, amount: int)
signal coins_changed(coins: int)
signal equipment_changed            # 장비를 얻거나 잃거나, 장착/해제하거나, 내구도가 바뀜
signal hotbar_changed
signal selected_slot_changed(index: int)
signal settings_changed
signal tool_broken(tool_name: String)
signal crafted(item_name: String)
signal furnace_changed
signal minute_changed(minute: int)      # 게임 시계가 1분 지날 때 (하루 0~1439분)
signal hour_changed(hour: int)

const TITLE_SCENE := "res://scenes/title.tscn"
const CUSTOMIZE_SCENE := "res://scenes/customize.tscn"
const VILLAGE_SCENE := "res://scenes/village.tscn"
const HOUSE_SCENE := "res://scenes/house.tscn"
const MINE_SCENE := "res://scenes/mine.tscn"
const BUILD_SCENE := "res://scenes/build_area.tscn"
const DUNGEON_SCENE := "res://scenes/dungeon.tscn"
const SUNNY_SCENE := "res://scenes/sunny_town.tscn"        # 옆 동네 햇살 마을 (다리 건너)
const SETTINGS_PATH := "user://settings.cfg"
const SAVE_DIR := "user://saves"
const SLOT_COUNT := 3
const SAVE_VERSION := 2

## 상점 가격
const SELL_PRICE := {
	"흙": 1, "돌": 2, "석탄": 5, "철광석": 15, "금광석": 40, "나무": 2, "철 주괴": 40, "금 주괴": 100,
	"약초": 2, "사다리": 2, "횃불": 1,
	"구리광석": 8, "구리 주괴": 28, "구리 판금": 60,
	"괴물 뼈": 6, "마력 결정": 25, "고대 부품": 20, "튼튼한 목재": 30, "보강 석재": 30, "청동 톱니": 120, "수정 유리": 110, "마력 전지": 220, "강철 뼈대": 400, "빛나는 전구": 450,
	"망치": 60, "톱": 200, "렌치": 250, "흙손": 220, "유리칼": 400, "납땜 인두": 500, "도르래": 900, "자수정": 45, "다이아몬드": 150,
}
const BUY_PRICE := {"나무": 4, "약초": 6, "사다리": 5, "횃불": 3}
## 광산에 놓는 횃불 (밤에 주변을 밝혀 줌)
const TORCH_ITEM := "횃불"
## 광산에 놓는 사다리 (타고 오르내릴 수 있음)
const LADDER_ITEM := "사다리"

## 단축키 칸 (1~0번 키)
const HOTBAR_SIZE := 10
## 광산 변화 기록에서 "내가 놓은 블록"을 구분하는 값 (블록 종류 + 100)
const PLACED_OFFSET := 100

var inventory := {}                 # 재료 이름 -> 개수
var equipment := {}                 # 장비 번호 -> 장비 정보 (Items.create_equipment 결과, 창고에 있으면 "stored": true)
var storage := {}                   # 집 창고에 넣어 둔 재료 이름 -> 개수
var block_storage := {}             # 건축 부지 블록 창고에 넣어 둔 블록 이름 -> 개수
var next_equipment_id := 1
var equipped := {"helmet": -1, "chest": -1, "legs": -1, "boots": -1}   # 부위 -> 장비 번호
var craft_counts := {}              # 제작법 id -> 지금까지 만든 횟수 (숙련도)
## 광산별 상태: 번호 -> {"seed": 지형 번호, "changes": {"x,y": 블록}, "mined": 캔 블록 수, "total": 처음 블록 수,
##                     "visited": 들어가 본 적 있는지, "size": [가로, 세로]}
var mines := {}
## 지금까지 광산에서 캔 블록 수 (원래 광산에 있던 블록만, 내가 놓은 블록은 제외) - 광산 입장 조건에 사용
var mined_stats := {}
## 건축 부지: {"front": {"x,y": 블록 번호}, "back": {...}} (front = 부딪히는 앞 층, back = 배경벽)
var build_data := {"front": {}, "back": {}, "objects": {}}
## 용광로마다 따로 굽는 작업: 용광로 이름 -> 작업 (집 용광로 = "house", 건축 부지에 설치한 것 = "b:x,y")
## 작업: {"recipe": 레시피 번호, "total": 묶음 수, "done": 다 구운 묶음, "ready": 꺼낼 수 있는 블록 수, "progress": 지금 묶음 경과 초}
var furnaces := {}
const FURNACE_ITEM := "용광로"
## 지금 들어가 있는(또는 들어갈) 광산 번호
var current_mine := 0
## 던전: 난이도별 깬 스테이지 수 (0 = 아직 없음, 1 = 1-1 클리어 ... 100 = 10-10 클리어)
var dungeon_progress := {"easy": 0, "hard": 0, "very_hard": 0}
## 햇살 마을에서 수리를 끝낸 곳 (곳 id -> true)
var sunny_repairs := {}
## 마지막으로 저장(또는 불러오기)한 시각 (유닉스 초, 0 = 이번 판은 아직 저장 안 함)
var last_saved_at := 0
## 지금 고른 난이도
var dungeon_difficulty := "easy"
## 지금 난이도에서 깬 스테이지 수
var dungeon_cleared: int:
	get:
		return int(dungeon_progress.get(dungeon_difficulty, 0))
	set(value):
		dungeon_progress[dungeon_difficulty] = value
## 지금 들어가는(들어가 있는) 스테이지 번호 (0 = 1-1 ... 99 = 10-10)
var dungeon_stage := 0
var coins := 0
var hotbar: Array[String] = []      # 칸마다 아이템 참조 ("" = 빈칸)
var selected_slot := 0              # 손에 든 칸
var player_name := "광부"
var appearance := CharacterLook.default_appearance()
var play_time := 0.0                # 총 플레이 시간 (초)
## 게임 시계: 하루 중 몇 분째인지 (0 = 자정, 420 = 오전 7시). 게임 1시간 = 현실 3분
var day_minutes := 420.0
## 며칠째인지 (1일째부터)
var day := 1
const REAL_SECONDS_PER_GAME_MINUTE := 3.0
const NIGHT_START := 20 * 60            # 밤: 오후 8시 ~ 오전 5시 (광산에 몬스터가 나옴)
const NIGHT_END := 5 * 60
const WAKE_TIME := 7 * 60

## 지금 플레이 중인 저장 슬롯 (0~2, 없으면 -1)
var current_slot := -1
## 새 게임에서 고른 슬롯 (캐릭터 만들기 화면으로 넘겨줌)
var pending_slot := 0
var _load_position: Variant = null

## 다음 씬에서 플레이어가 나타날 위치 이름 (예: "mine_entrance")
var spawn_id := ""
## 현재 씬의 HUD (HUD가 스스로 등록)
var hud: Node = null

## hotbar_size: 단축키 칸 크기 (1~10, 기본 5)
## 창 크기 선택지 (마지막은 최대화). window_size: -1이면 처음 실행 때 모니터에 맞게 자동 선택
const WINDOW_SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
const WINDOW_MAXIMIZED := 3

var settings := {"fullscreen": false, "window_size": -1, "volume": 80, "music_volume": 70, "sfx_volume": 80, "hotbar_size": 5, "minimap": true}

var _input_locked := false
var _unlock_at := 0
var _changing_scene := false
var _fade: ColorRect
var _applied_window := -2           # 마지막으로 적용한 창 크기 (같으면 다시 적용하지 않음)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # 일시정지 중에도 동작
	settings["keybinds"] = default_keybinds()
	_reset_progress()
	_setup_input()
	_setup_fade()
	load_settings()


func _process(delta: float) -> void:
	# 게임 중일 때만 플레이 시간 누적 (타이틀, 일시정지, 화면 전환 중 제외)
	var scene := get_tree().current_scene
	if current_slot >= 0 and not get_tree().paused and not _changing_scene \
			and scene != null and scene.scene_file_path != TITLE_SCENE and scene.scene_file_path != CUSTOMIZE_SCENE:
		play_time += delta
		_tick_furnace(delta)
		_tick_clock(delta)


func _reset_progress() -> void:
	inventory.clear()
	equipment.clear()
	storage.clear()
	block_storage.clear()
	next_equipment_id = 1
	for slot in equipped:
		equipped[slot] = -1
	craft_counts.clear()
	mines.clear()
	mined_stats.clear()
	build_data = {"front": {}, "back": {}, "objects": {}}
	furnaces = {}
	current_mine = 0
	dungeon_progress = {"easy": 0, "hard": 0, "very_hard": 0}
	sunny_repairs = {}
	dungeon_difficulty = "easy"
	dungeon_stage = 0
	coins = 0
	play_time = 0.0
	day_minutes = WAKE_TIME
	day = 1
	hotbar.clear()
	hotbar.resize(HOTBAR_SIZE)
	hotbar.fill("")
	selected_slot = 0


# ---------- 새 게임 / 불러오기 / 저장 ----------

## 캐릭터 만들기를 마치고 새 게임 시작 (나무 곡괭이 하나를 들고 시작, 바로 자동 저장)
func start_new_game(slot: int, new_name: String, look: Dictionary) -> void:
	current_slot = slot
	player_name = new_name
	appearance = look.duplicate()
	_reset_progress()
	last_saved_at = 0
	add_equipment(Items.create_equipment("pickaxe", "wood", 0))
	await go_to(VILLAGE_SCENE, "start")
	save_game()


## 타이틀로 나갈 때 진행 중인 게임 정리
func leave_game() -> void:
	current_slot = -1


func save_game() -> bool:
	if current_slot < 0:
		return false
	# 마을이면 서 있던 위치, 집이면 집 안, 광산이면 다음에 광산 입구 앞에서 시작
	var location := "mine"
	var position: Variant = null
	var scene := get_tree().current_scene
	if scene != null and scene.scene_file_path == HOUSE_SCENE:
		location = "house"
	elif scene != null and scene.scene_file_path == DUNGEON_SCENE:
		location = "dungeon"          # 던전 안에서 저장하면 다음에 던전 입구 앞에서 시작
	elif scene != null and scene.scene_file_path == BUILD_SCENE:
		location = "build"
		var builder_player := scene.get_node_or_null("Player") as Node2D
		if builder_player != null:
			position = [builder_player.global_position.x, builder_player.global_position.y]
	elif scene != null and scene.scene_file_path == MINE_SCENE:
		var miner_player := scene.get_node_or_null("Player") as Node2D
		if miner_player != null:
			position = [miner_player.global_position.x, miner_player.global_position.y]
	elif scene != null and scene.scene_file_path == SUNNY_SCENE:
		location = "sunny"
		var sunny_player := scene.get("player") as Node2D
		if sunny_player != null:
			position = [sunny_player.global_position.x, sunny_player.global_position.y]
	elif scene != null and scene.scene_file_path == VILLAGE_SCENE:
		location = "village"
		var player := scene.get("player") as Node2D              # 마을 플레이어 (Objects 아래)
		if player != null:
			position = [player.global_position.x, player.global_position.y]

	var data := {
		"version": SAVE_VERSION,
		"saved_at": int(Time.get_unix_time_from_system()),
		"play_time": play_time,
		"day": day,
		"day_minutes": day_minutes,
		"name": player_name,
		"appearance": appearance,
		"coins": coins,
		"inventory": inventory,
		"equipment": equipment,
		"storage": storage,
		"block_storage": block_storage,
		"next_equipment_id": next_equipment_id,
		"equipped": equipped,
		"craft_counts": craft_counts,
		"mines": mines,
		"mined_stats": mined_stats,
		"build_data": build_data,
		"furnaces": furnaces,
		"mine_index": current_mine,
		"dungeon_progress": dungeon_progress,
		"sunny_repairs": sunny_repairs,
		"dungeon_difficulty": dungeon_difficulty,
		"hotbar": hotbar,
		"selected_slot": selected_slot,
		"tool_summary": best_pickaxe_name(),   # 저장 슬롯 화면 표시용
		"location": location,
		"position": position,
		"town": 2,                              # 마을이 위에서 내려다보는 지도로 바뀐 뒤의 저장 (마을 위치 좌표 형식)
	}
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var file := FileAccess.open(_slot_path(current_slot), FileAccess.WRITE)
	if file == null:
		push_error("저장 실패: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(data, "\t"))
	last_saved_at = int(Time.get_unix_time_from_system())
	return true


func load_slot(slot: int) -> void:
	var data := read_slot(slot)
	if data.is_empty():
		return
	current_slot = slot
	_reset_progress()
	last_saved_at = int(Time.get_unix_time_from_system())
	player_name = data.get("name", "광부")
	appearance = data.get("appearance", CharacterLook.default_appearance())
	coins = int(data.get("coins", 0))
	play_time = float(data.get("play_time", 0.0))
	day = maxi(1, int(data.get("day", 1)))
	day_minutes = clampf(float(data.get("day_minutes", WAKE_TIME)), 0.0, 1439.0)

	var saved_inventory: Dictionary = data.get("inventory", {})
	for item in saved_inventory:
		if int(saved_inventory[item]) > 0:
			inventory[item] = int(saved_inventory[item])

	# 장비 (JSON에서는 번호가 문자열, 숫자가 실수로 돌아오므로 변환)
	var saved_equipment: Dictionary = data.get("equipment", {})
	for key in saved_equipment:
		var e: Dictionary = saved_equipment[key]
		equipment[int(key)] = {
			"type": e["type"], "tier": e["tier"], "grade": int(e.get("grade", 0)),
			"durability": int(e["durability"]), "max_durability": int(e["max_durability"]),
			"stored": bool(e.get("stored", false)),
			"enchants": _load_enchants(e.get("enchants", [])), "active": int(e.get("active", 0)),
		}
	var saved_blocks: Dictionary = data.get("block_storage", {})
	for item in saved_blocks:
		if int(saved_blocks[item]) > 0:
			block_storage[item] = int(saved_blocks[item])
	var saved_storage: Dictionary = data.get("storage", {})
	for item in saved_storage:
		if int(saved_storage[item]) > 0:
			storage[item] = int(saved_storage[item])
	next_equipment_id = int(data.get("next_equipment_id", 1))
	for key in equipment:
		next_equipment_id = maxi(next_equipment_id, key + 1)
	var saved_equipped: Dictionary = data.get("equipped", {})
	for part in equipped:
		var id := int(saved_equipped.get(part, -1))
		equipped[part] = id if equipment.has(id) else -1
	var saved_counts: Dictionary = data.get("craft_counts", {})
	for key in saved_counts:
		craft_counts[key] = int(saved_counts[key])

	var saved_mines: Dictionary = data.get("mines", {})
	for key in saved_mines:
		var m: Dictionary = saved_mines[key]
		var changes := {}
		var saved_changes: Dictionary = m.get("changes", {})
		for cell_key in saved_changes:
			changes[cell_key] = int(saved_changes[cell_key])
		var size: Array = m.get("size", [0, 0])
		var ladders := {}
		var saved_ladders: Dictionary = m.get("ladders", {})
		for cell_key in saved_ladders:
			ladders[cell_key] = 1
		var torches := {}
		var saved_torches: Dictionary = m.get("torches", {})
		for cell_key in saved_torches:
			torches[cell_key] = 1
		mines[int(key)] = {"seed": int(m.get("seed", 0)), "changes": changes, "ladders": ladders, "torches": torches,
			"mined": int(m.get("mined", 0)), "total": int(m.get("total", 0)), "chests": int(m.get("chests", 0)),
			"visited": bool(m.get("visited", true)), "size": [int(size[0]), int(size[1])], "gen": int(m.get("gen", 1))}
	var saved_build: Dictionary = data.get("build_data", {})
	for layer in ["front", "back"]:
		var cells: Dictionary = saved_build.get(layer, {})
		for key in cells:
			build_data[layer][key] = int(cells[key])
	var saved_furnaces: Dictionary = data.get("furnaces", {})
	if data.has("furnace") and Dictionary(data["furnace"]).has("recipe"):
		saved_furnaces = {"house": data["furnace"]}        # 예전 저장 파일: 하나뿐이던 용광로 -> 집 용광로
	for key in saved_furnaces:
		var job: Dictionary = saved_furnaces[key]
		if job.has("recipe"):
			furnaces[key] = {"recipe": int(job["recipe"]), "total": int(job["total"]), "done": int(job["done"]),
				"ready": int(job["ready"]), "progress": float(job["progress"])}
	var saved_objects: Dictionary = saved_build.get("objects", {})
	for key in saved_objects:
		build_data["objects"][key] = {"type": str(saved_objects[key].get("type", FURNACE_ITEM))}
	var saved_stats: Dictionary = data.get("mined_stats", {})
	for item in saved_stats:
		mined_stats[item] = int(saved_stats[item])
	current_mine = clampi(int(data.get("mine_index", 0)), 0, Mines.count() - 1)
	sunny_repairs = {}
	for key in Dictionary(data.get("sunny_repairs", {})):
		sunny_repairs[str(key)] = true
	var saved_progress: Dictionary = data.get("dungeon_progress", {"easy": data.get("dungeon_cleared", 0)})   # 예전 저장: 쉬움 기록으로
	for diff in DungeonData.DIFFICULTY_ORDER:
		dungeon_progress[diff] = clampi(int(saved_progress.get(diff, 0)), 0, DungeonData.STAGE_COUNT)
	dungeon_difficulty = str(data.get("dungeon_difficulty", "easy"))
	if not DungeonData.DIFFICULTIES.has(dungeon_difficulty):
		dungeon_difficulty = "easy"

	var saved_hotbar: Variant = data.get("hotbar")
	if saved_hotbar is Array:
		for i in mini(saved_hotbar.size(), HOTBAR_SIZE):
			hotbar[i] = str(saved_hotbar[i])

	# 예전(1번째 버전) 저장 파일: 곡괭이 등급을 실제 곡괭이 장비로 바꿔 줌
	if int(data.get("version", 1)) < 2:
		var tiers := ["wood", "wood", "stone", "iron", "gold"]
		var level := clampi(int(data.get("pickaxe_level", 1)), 1, 4)
		var ref := add_equipment(Items.create_equipment("pickaxe", tiers[level], 0))
		var old_index := hotbar.find("곡괭이")
		if old_index >= 0:
			hotbar[old_index] = ""
			set_hotbar_slot(old_index, ref)
	# 없어진 아이템을 가리키는 칸 정리
	for i in HOTBAR_SIZE:
		if hotbar[i] != "" and ref_count(hotbar[i]) <= 0:
			hotbar[i] = ""
	selected_slot = clampi(int(data.get("selected_slot", 0)), 0, HOTBAR_SIZE - 1)

	var position: Variant = data.get("position")
	if data.get("location") == "house":
		go_to(HOUSE_SCENE, "bed")
	elif data.get("location") == "dungeon":
		go_to(VILLAGE_SCENE, "dungeon")
	elif data.get("location") == "build" and position is Array and position.size() == 2:
		_load_position = Vector2(position[0], position[1])
		go_to(BUILD_SCENE)
	elif data.get("location") == "mine" and data.has("mine_index") and position is Array and position.size() == 2:
		_load_position = Vector2(position[0], position[1])     # 광산 안 서 있던 자리에서 이어하기
		go_to(MINE_SCENE)
	elif data.get("location") == "sunny" and position is Array and position.size() == 2:
		_load_position = Vector2(position[0], position[1])
		go_to(SUNNY_SCENE, "bridge")
	elif data.get("location") == "village" and position is Array and position.size() == 2 and int(data.get("town", 0)) == 2:
		_load_position = Vector2(position[0], position[1])
		go_to(VILLAGE_SCENE, "start")
	elif data.get("location") == "village":
		go_to(VILLAGE_SCENE, "start")           # 예전(옆모습 마을) 저장: 광장에서 시작
	else:
		go_to(VILLAGE_SCENE, "mine_entrance")


## 저장 슬롯 내용 읽기 (비어 있거나 손상됐으면 빈 딕셔너리)
func read_slot(slot: int) -> Dictionary:
	var path := _slot_path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


func has_any_save() -> bool:
	for slot in SLOT_COUNT:
		if not read_slot(slot).is_empty():
			return true
	return false


func delete_slot(slot: int) -> void:
	if FileAccess.file_exists(_slot_path(slot)):
		DirAccess.remove_absolute(_slot_path(slot))


## 불러온 위치를 한 번만 꺼내 씀 (마을 씬이 호출)
func take_load_position() -> Variant:
	var position: Variant = _load_position
	_load_position = null
	return position


func _slot_path(slot: int) -> String:
	return "%s/slot_%d.json" % [SAVE_DIR, slot + 1]


## 저장 슬롯 화면에 보여줄 문구들
static func format_datetime(unix_time: int) -> String:
	var bias_minutes: int = Time.get_time_zone_from_system().get("bias", 0)
	var t := Time.get_datetime_dict_from_unix_time(unix_time + bias_minutes * 60)
	return "%04d.%02d.%02d  %02d:%02d" % [t.year, t.month, t.day, t.hour, t.minute]


## 한국어 조사 붙이기: 받침이 있으면 with_final, 없으면 without_final (예: 곡괭이"가", 갑옷"이")
static func josa(word: String, with_final: String, without_final: String) -> String:
	if word.is_empty():
		return word
	var code := word.unicode_at(word.length() - 1)
	var has_final := code >= 0xAC00 and code <= 0xD7A3 and (code - 0xAC00) % 28 != 0
	return word + (with_final if has_final else without_final)


static func format_play_time(seconds: float) -> String:
	var minutes := int(seconds) / 60
	if minutes < 60:
		return "%d분" % minutes
	return "%d시간 %d분" % [minutes / 60, minutes % 60]


# ---------- 재료 ----------

func add_item(item: String, amount: int = 1) -> void:
	inventory[item] = get_count(item) + amount
	if ItemIcon.is_block(item) or BuildBlocks.has_name(item) or item == FURNACE_ITEM or item == LADDER_ITEM or item == TORCH_ITEM:     # 놓을 수 있는 블록은 처음 얻으면 단축키 칸에 자동으로
		_auto_assign(item)
	inventory_changed.emit(item, inventory[item])


func remove_item(item: String, amount: int = 1) -> bool:
	if get_count(item) < amount:
		return false
	inventory[item] = get_count(item) - amount
	if inventory[item] == 0:                # 다 쓰면 단축키 칸에서도 빠짐
		inventory.erase(item)
		_remove_from_hotbar(item)
	inventory_changed.emit(item, get_count(item))
	return true


func get_count(item: String) -> int:
	return inventory.get(item, 0)


func add_coins(amount: int) -> void:
	coins += amount
	coins_changed.emit(coins)


# ---------- 아이템 참조 ----------

static func is_equipment_ref(ref: String) -> bool:
	return ref.begins_with("#")


static func equipment_ref(id: int) -> String:
	return "#%d" % id


static func ref_id(ref: String) -> int:
	return int(ref.substr(1)) if is_equipment_ref(ref) else -1


## 장비 정보 (재료이거나 없으면 빈 딕셔너리)
func get_equipment(ref: String) -> Dictionary:
	return equipment.get(ref_id(ref), {})


func ref_name(ref: String) -> String:
	if ref == "":
		return ""
	if is_equipment_ref(ref):
		var e := get_equipment(ref)
		return Items.equipment_name(e) if not e.is_empty() else ""
	return ref


## 칸에 표시할 개수 (장비는 1개)
func ref_count(ref: String) -> int:
	if ref == "":
		return 0
	if is_equipment_ref(ref):
		return 1 if equipment.has(ref_id(ref)) else 0
	return get_count(ref)


# ---------- 장비 ----------

## 장비를 인벤토리에 추가하고 참조를 돌려줌 (곡괭이는 단축키 칸에 자동으로)
func add_equipment(e: Dictionary) -> String:
	var id := next_equipment_id
	next_equipment_id += 1
	equipment[id] = e
	var ref := equipment_ref(id)
	if e["type"] == "pickaxe" or e["type"] == "sword":
		_auto_assign(ref)
	equipment_changed.emit()
	inventory_changed.emit("", 0)
	return ref


func remove_equipment(ref: String) -> void:
	var id := ref_id(ref)
	if not equipment.has(id):
		return
	for part in equipped:
		if equipped[part] == id:
			equipped[part] = -1
	equipment.erase(id)
	_remove_from_hotbar(ref)
	equipment_changed.emit()
	inventory_changed.emit("", 0)


## 장착하지 않은 장비 목록 (인벤토리 칸 표시용, 종류·등급 순)
func unequipped_refs() -> Array[String]:
	var ids: Array = equipment.keys()
	var type_order := ["pickaxe", "sword", "helmet", "chest", "legs", "boots"]
	var tier_order := ["wood", "stone", "copper", "iron", "gold", "diamond"]
	ids.sort_custom(func(a, b):
		var ea: Dictionary = equipment[a]
		var eb: Dictionary = equipment[b]
		var ka := type_order.find(ea["type"]) * 100 + tier_order.find(ea["tier"]) * 10 + int(ea["grade"])
		var kb := type_order.find(eb["type"]) * 100 + tier_order.find(eb["tier"]) * 10 + int(eb["grade"])
		return ka > kb if ea["type"] == eb["type"] else ka < kb)
	var refs: Array[String] = []
	for id in ids:
		if not equipped.values().has(id) and not equipment[id].get("stored", false):
			refs.append(equipment_ref(id))
	return refs


## 지금 몸에 지닌 장비 전부 (장착 중 + 가방, 창고 제외) - 수리 목록용
func carried_refs() -> Array[String]:
	var refs: Array[String] = []
	for part in Items.ARMOR_SLOTS:
		if equipped[part] >= 0:
			refs.append(equipment_ref(equipped[part]))
	refs.append_array(unequipped_refs())
	return refs


## 방어구 장착 (같은 부위에 끼고 있던 건 인벤토리로)
func equip(ref: String) -> bool:
	var e := get_equipment(ref)
	if e.is_empty() or not Items.is_armor(e["type"]):
		return false
	equipped[e["type"]] = ref_id(ref)
	_remove_from_hotbar(ref)
	equipment_changed.emit()
	inventory_changed.emit("", 0)
	return true


func unequip(part: String) -> void:
	if equipped.get(part, -1) == -1:
		return
	equipped[part] = -1
	equipment_changed.emit()
	inventory_changed.emit("", 0)


## 부위별 장착 장비 참조 ("" = 없음)
func equipped_ref(part: String) -> String:
	var id: int = equipped.get(part, -1)
	return equipment_ref(id) if id >= 0 else ""


## 캐릭터 그림용: 부위 -> 재료 등급 ("" = 없음)
func equipped_tiers() -> Dictionary:
	var result := {}
	for part in equipped:
		var e := get_equipment(equipped_ref(part))
		result[part] = e["tier"] if not e.is_empty() else ""
	return result


func total_defense() -> int:
	var total := 0.0
	for part in equipped:
		var e := get_equipment(equipped_ref(part))
		if not e.is_empty():
			total += Items.defense(e)
	total += Enchant.armor("protect")              # 마법 부여: 보호
	return int(round(total))


# ---------- 마법 부여 ----------

static func _load_enchants(saved: Variant) -> Array:
	var result: Array = [{}, {}]
	if saved is Array:
		for i in mini(saved.size(), 2):
			var s: Variant = saved[i]
			if s is Dictionary and s.has("id") and Enchant.OPTIONS.has(s["id"]):
				result[i] = {"id": str(s["id"]), "value": float(s["value"])}
	return result


## 장비의 slot(0/1)번 자리에 마법 부여 (골드를 내고 무작위 옵션). 성공하면 새 마법, 실패하면 {}
func enchant(ref: String, slot: int) -> Dictionary:
	var e := get_equipment(ref)
	if e.is_empty():
		return {}
	var price := Enchant.cost(e)
	if coins < price:
		return {}
	add_coins(-price)
	var slots := Enchant.slots(e)
	var was_empty := Enchant.active(e).is_empty()
	slots[slot] = Enchant.roll(e)
	e["enchants"] = slots
	if was_empty or slots[1 - slot].is_empty():
		e["active"] = slot                      # 처음 붙인 마법은 바로 적용
	equipment_changed.emit()
	inventory_changed.emit("", 0)
	return slots[slot]


## 두 마법 중 적용할 것 바꾸기 (둘 다 있어야 바뀜). 바뀌면 true
func switch_enchant(ref: String) -> bool:
	var e := get_equipment(ref)
	if e.is_empty():
		return false
	var slots := Enchant.slots(e)
	if slots[0].is_empty() or slots[1].is_empty():
		return false
	e["active"] = 1 - int(e.get("active", 0))
	equipment_changed.emit()
	inventory_changed.emit("", 0)
	return true


## 가진 곡괭이 중 가장 좋은 것의 이름 (저장 슬롯 표시용)
func best_pickaxe_name() -> String:
	var best: Dictionary = {}
	for id in equipment:
		var e: Dictionary = equipment[id]
		if e["type"] != "pickaxe":
			continue
		if best.is_empty() or Items.power(e) * 10 + int(e["grade"]) > Items.power(best) * 10 + int(best["grade"]):
			best = e
	return Items.equipment_name(best) if not best.is_empty() else "곡괭이 없음"


# ---------- 광산 ----------

## 광산 상태 (처음이면 새 지형 번호를 정해서 만듦)
func mine_state(index: int) -> Dictionary:
	if not mines.has(index):
		mines[index] = {"seed": randi(), "changes": {}, "ladders": {}, "mined": 0, "total": 0, "chests": 0, "visited": false, "size": [0, 0], "gen": Mines.GEN_VERSION}
	if not mines[index].has("ladders"):
		mines[index]["ladders"] = {}
	if not mines[index].has("torches"):
		mines[index]["torches"] = {}
	return mines[index]


func mine_visited(index: int) -> bool:
	return mines.has(index) and bool(mines[index].get("visited", false))


## 채굴 진행도 (0.0 ~ 1.0, 한 번도 안 들어간 광산은 0)
func mine_progress(index: int) -> float:
	if not mines.has(index) or int(mines[index]["total"]) <= 0:
		return 0.0
	return clampf(float(mines[index]["mined"]) / float(mines[index]["total"]), 0.0, 1.0)


## 가진 곡괭이 중 가장 높은 단계 (창고에 있는 것 포함, 없으면 0)
func best_pickaxe_tier() -> int:
	var best := 0
	for id in equipment:
		var e: Dictionary = equipment[id]
		if e["type"] == "pickaxe":
			best = maxi(best, Items.power(e))
	return best


## 입장 조건 하나하나의 상태: [{"text": 설명, "have": 현재, "need": 목표, "done": 달성 여부}]
func mine_requirements(index: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for req in Mines.get_info(index)["requires"]:
		if req.has("pickaxe"):
			var need: int = req["pickaxe"]
			result.append({"text": "%s 이상 보유" % Mines.PICKAXE_NAMES[need],
				"have": -1, "need": -1, "done": best_pickaxe_tier() >= need})
		elif req.has("mined"):
			var have := int(mined_stats.get(req["mined"], 0))
			result.append({"text": "%s 캐기" % req["mined"], "have": have, "need": req["count"],
				"done": have >= int(req["count"])})
		elif req.has("mine"):
			var have := int(floor(mine_progress(req["mine"]) * 100))
			result.append({"text": "%d번 광산 채굴" % (int(req["mine"]) + 1), "have": have, "need": req["percent"],
				"done": have >= int(req["percent"]), "percent": true})
	return result


## 들어가 본 광산은 언제든 입장 가능, 처음이면 조건을 모두 채워야 함
func can_enter_mine(index: int) -> bool:
	if mine_visited(index):
		return true
	for req in mine_requirements(index):
		if not req["done"]:
			return false
	return true


func enter_mine(index: int) -> void:
	current_mine = index
	go_to(MINE_SCENE)


## 광산에서 블록이 바뀔 때 기록 (처음 모습과 같아지면 기록을 지움)
## original_name: 그 칸에 원래 있던 블록 이름 (원래 블록을 처음 캐면 채굴 기록에 더함)
func record_mine_change(index: int, cell: Vector2i, original: int, now: int, original_name: String = "") -> void:
	var state := mine_state(index)
	var changes: Dictionary = state["changes"]
	var key := "%d,%d" % [cell.x, cell.y]
	var before: int = changes.get(key, original)
	var was_mined := original >= 0 and before == -1
	var is_mined := original >= 0 and now == -1
	# 내가 놓은 블록은 PLACED_OFFSET을 더해 "놓은 블록"으로 기록
	# -> 원래 블록과 같은 종류여도 다시 캤을 때 채굴 기록에 들어가지 않음
	var stored := now if now < 0 else now + PLACED_OFFSET
	if stored == original:
		changes.erase(key)
	else:
		changes[key] = stored
	state["mined"] = int(state["mined"]) + int(is_mined) - int(was_mined)
	if is_mined and before == original and original_name != "":
		mined_stats[original_name] = int(mined_stats.get(original_name, 0)) + 1
		if original_name == "보물상자":
			state["chests"] = int(state.get("chests", 0)) + 1


## 그 광산에서 찾은 보물상자 수
func mine_chests_found(index: int) -> int:
	return int(mines[index].get("chests", 0)) if mines.has(index) else 0


## 재개발: 큰돈을 내고 광산을 완전히 새 지형으로 바꿈
func redevelop_mine(index: int) -> bool:
	var cost: int = Mines.get_info(index)["cost"]
	if coins < cost:
		return false
	add_coins(-cost)
	var old_ladders: int = mines.get(index, {}).get("ladders", {}).size()
	if old_ladders > 0:
		add_item(LADDER_ITEM, old_ladders)              # 놓아 둔 사다리는 돌려받음
	var old_torches: int = mines.get(index, {}).get("torches", {}).size()
	if old_torches > 0:
		add_item(TORCH_ITEM, old_torches)
	mines[index] = {"seed": randi(), "changes": {}, "ladders": {}, "mined": 0, "total": 0, "chests": 0, "visited": true, "size": [0, 0], "gen": Mines.GEN_VERSION}
	return true


# ---------- 용광로 (용광로마다 따로) ----------

func furnace_job(id: String) -> Dictionary:
	return furnaces.get(id, {})


func furnace_recipe(id: String) -> Dictionary:
	var job := furnace_job(id)
	return BuildBlocks.FURNACE_RECIPES[job["recipe"]] if job.has("recipe") else {}


## 굽는 중인지 (다 구워서 꺼내기만 남은 상태는 false)
func furnace_busy(id: String) -> bool:
	var job := furnace_job(id)
	return job.has("recipe") and int(job["done"]) < int(job["total"])


## 꺼낼 블록이 있는지
func furnace_has_output(id: String) -> bool:
	return int(furnace_job(id).get("ready", 0)) > 0


## 이 레시피를 몇 묶음까지 구울 수 있는지 (가진 재료 기준)
func furnace_max_batches(recipe: Dictionary) -> int:
	var best := 999
	var cost := BuildBlocks.furnace_cost(recipe)
	for item in cost:
		best = mini(best, get_count(item) / int(cost[item]))
	return best


## 굽기 시작: 재료와 석탄을 한 번에 넣음
func furnace_start(id: String, recipe_index: int, batches: int) -> bool:
	if furnaces.has(id) or batches <= 0:
		return false
	var recipe: Dictionary = BuildBlocks.FURNACE_RECIPES[recipe_index]
	if furnace_max_batches(recipe) < batches:
		return false
	var cost := BuildBlocks.furnace_cost(recipe, batches)
	for item in cost:
		remove_item(item, cost[item])
	furnaces[id] = {"recipe": recipe_index, "total": batches, "done": 0, "ready": 0, "progress": 0.0}
	furnace_changed.emit()
	return true


## 다 구운 블록 꺼내기 (모두 끝났으면 용광로가 비워짐)
func furnace_collect(id: String) -> int:
	var job := furnace_job(id)
	if not job.has("recipe") or int(job["ready"]) <= 0:
		return 0
	var amount := int(job["ready"])
	add_item(furnace_recipe(id)["output"], amount)
	job["ready"] = 0
	if not furnace_busy(id):
		furnaces.erase(id)
	furnace_changed.emit()
	return amount


## 취소: 다 구운 것은 꺼내 주고, 아직 안 구운 묶음의 재료와 석탄은 돌려줌
func furnace_cancel(id: String) -> void:
	var job := furnace_job(id)
	if not job.has("recipe"):
		return
	var left := int(job["total"]) - int(job["done"])
	var refund := BuildBlocks.furnace_cost(furnace_recipe(id), left)
	for item in refund:
		add_item(item, refund[item])
	job["total"] = job["done"]
	furnace_collect(id)
	furnaces.erase(id)
	furnace_changed.emit()


func _tick_furnace(delta: float) -> void:
	for id in furnaces.keys():
		if not furnace_busy(id):
			continue
		var job: Dictionary = furnaces[id]
		var recipe := furnace_recipe(id)
		job["progress"] = float(job["progress"]) + delta
		if job["progress"] < float(recipe["time"]):
			continue
		job["progress"] = 0.0
		job["done"] = int(job["done"]) + 1
		job["ready"] = int(job["ready"]) + int(recipe["count"])
		furnace_changed.emit()
		if not furnace_busy(id):
			Sound.play("treasure", 1.2, -6.0)
			if hud:
				var where := "집" if id == "house" else "건축 부지"
				hud.show_toast("용광로(%s): %s x%d 완성! 용광로에서 꺼내세요" % [where, recipe["output"], job["ready"]], Color(1, 0.75, 0.4))


# ---------- 수리 ----------

# ---------- 게임 시계 (낮과 밤) ----------

func _tick_clock(delta: float) -> void:
	var before := int(day_minutes)
	day_minutes += delta / REAL_SECONDS_PER_GAME_MINUTE
	if day_minutes >= 1440.0:
		day_minutes -= 1440.0
		day += 1
	var now := int(day_minutes)
	if now != before:
		minute_changed.emit(now)
		if now / 60 != before / 60:
			hour_changed.emit(now / 60)


func hour() -> int:
	return int(day_minutes) / 60


func is_night() -> bool:
	var m := int(day_minutes)
	return m >= NIGHT_START or m < NIGHT_END


## 시계 글자 ("3일째  오후 7:30")
func time_text() -> String:
	var m := int(day_minutes)
	var h := m / 60
	var ampm := "오전" if h < 12 else "오후"
	var h12 := h % 12
	if h12 == 0:
		h12 = 12
	return "%d일째  %s %d:%02d" % [day, ampm, h12, m % 60]


## 목표 시각(하루 중 몇 분)까지 시간을 보냄 (자기). 지금보다 이르면 다음 날 그 시각. 지난 시간만큼 용광로도 구워짐
func advance_to(target_minute: int) -> int:
	var now := day_minutes
	var passed := float(target_minute) - now
	if passed <= 0.0:
		passed += 1440.0
	day_minutes = float(target_minute)
	if float(target_minute) < now:
		day += 1
	_tick_furnace(passed * REAL_SECONDS_PER_GAME_MINUTE)
	minute_changed.emit(int(day_minutes))
	hour_changed.emit(hour())
	return int(passed)


## 하늘(어둠) 색: 새벽 분홍 -> 낮 -> 노을 주황 -> 밤 남색. a = 어둠의 진하기
## 장소: "outdoor" (마을·건축 부지), "mine" (밤에 훨씬 캄캄), "indoor" (집 안: 살짝만)
const SKY_KEYS := [
	[0, Color(0.02, 0.04, 0.12, 0.74)], [270, Color(0.02, 0.04, 0.12, 0.74)], [345, Color(0.32, 0.18, 0.28, 0.32)],
	[420, Color(0.4, 0.25, 0.2, 0.06)], [450, Color(0, 0, 0, 0)], [990, Color(0, 0, 0, 0)],
	[1080, Color(0.55, 0.25, 0.08, 0.22)], [1170, Color(0.06, 0.06, 0.2, 0.58)], [1260, Color(0.02, 0.04, 0.12, 0.74)],
	[1440, Color(0.02, 0.04, 0.12, 0.74)],
]


func darkness(place: String = "outdoor") -> Color:
	var m := day_minutes
	var c := Color(0, 0, 0, 0)
	for i in SKY_KEYS.size() - 1:
		var a: Array = SKY_KEYS[i]
		var b: Array = SKY_KEYS[i + 1]
		if m >= float(a[0]) and m <= float(b[0]):
			var t := (m - float(a[0])) / maxf(1.0, float(b[0]) - float(a[0]))
			c = (a[1] as Color).lerp(b[1], t)
			break
	match place:
		"mine":
			# 광산은 밤이 되면 거의 캄캄 (횃불·안전모 불빛이 없으면 잘 안 보임)
			var night := clampf(c.a / 0.74, 0.0, 1.0)
			return Color(0.01, 0.01, 0.03, night * 0.93)
		"indoor":
			return Color(c.r, c.g, c.b, c.a * 0.45)
	return c


func repair(ref: String) -> bool:
	var e := get_equipment(ref)
	if e.is_empty():
		return false
	var cost := Items.repair_cost(e)
	if cost <= 0 or coins < cost:
		return false
	add_coins(-cost)
	e["durability"] = e["max_durability"]
	equipment_changed.emit()
	return true


# ---------- 집 창고 ----------

func storage_count(item: String) -> int:
	return storage.get(item, 0)


## 재료를 창고에 넣기
func store_item(item: String, amount: int) -> void:
	amount = mini(amount, get_count(item))
	if amount > 0 and remove_item(item, amount):
		storage[item] = storage_count(item) + amount
		inventory_changed.emit(item, get_count(item))


## 재료를 창고에서 꺼내기
func take_item(item: String, amount: int) -> void:
	amount = mini(amount, storage_count(item))
	if amount <= 0:
		return
	storage[item] = storage_count(item) - amount
	if storage[item] == 0:
		storage.erase(item)
	add_item(item, amount)


## 블록 창고에 넣기 / 꺼내기 (건축 부지)
func store_block(item: String, amount: int) -> void:
	amount = mini(amount, get_count(item))
	if amount > 0 and remove_item(item, amount):
		block_storage[item] = int(block_storage.get(item, 0)) + amount
		inventory_changed.emit(item, get_count(item))


func take_block(item: String, amount: int) -> void:
	amount = mini(amount, int(block_storage.get(item, 0)))
	if amount <= 0:
		return
	block_storage[item] = int(block_storage[item]) - amount
	if block_storage[item] == 0:
		block_storage.erase(item)
	add_item(item, amount)


## 장비를 창고에 넣기 (장착 중이면 해제, 단축키 칸에서도 뺌)
func store_equipment(ref: String) -> void:
	var e := get_equipment(ref)
	if e.is_empty():
		return
	for part in equipped:
		if equipped[part] == ref_id(ref):
			equipped[part] = -1
	_remove_from_hotbar(ref)
	e["stored"] = true
	equipment_changed.emit()
	inventory_changed.emit("", 0)


func take_equipment(ref: String) -> void:
	var e := get_equipment(ref)
	if e.is_empty():
		return
	e["stored"] = false
	if e["type"] == "pickaxe":
		_auto_assign(ref)
	equipment_changed.emit()
	inventory_changed.emit("", 0)


## 창고에 있는 장비 목록
func stored_refs() -> Array[String]:
	var refs: Array[String] = []
	for id in equipment:
		if equipment[id].get("stored", false):
			refs.append(equipment_ref(id))
	return refs


# ---------- 손에 든 도구 ----------

## 손에 든 아이템 참조 ("" = 맨손)
func held_item() -> String:
	return hotbar[selected_slot]


## 손에 든 곡괭이 정보 (곡괭이가 아니면 빈 딕셔너리)
func held_pickaxe() -> Dictionary:
	var e := get_equipment(held_item())
	return e if not e.is_empty() and e["type"] == "pickaxe" else {}


## 한 번 휘두를 때 깎는 블록 체력 (마법 부여: 효율)
func mining_power() -> float:
	var pickaxe := held_pickaxe()
	if pickaxe.is_empty():
		return Items.HAND_MINE_POWER
	return Items.mine_power(pickaxe) + Enchant.held("efficiency")


## 캘 수 있는 블록 단계 (맨손 = 0: 흙만)
func mining_tier() -> int:
	var pickaxe := held_pickaxe()
	return Items.power(pickaxe) if not pickaxe.is_empty() else 0


## 블록을 부술 때 손에 든 곡괭이의 내구도를 깎음. 0이 되면 부서짐
func wear_held_pickaxe(amount: int = 1) -> void:
	var ref := held_item()
	var pickaxe := held_pickaxe()
	if pickaxe.is_empty():
		return
	var sturdy := Enchant.active(pickaxe)
	if not sturdy.is_empty() and sturdy["id"] == "sturdy" and randf() * 100.0 < float(sturdy["value"]):
		return                                   # 마법 부여: 견고함 (닳지 않음)
	pickaxe["durability"] = int(pickaxe["durability"]) - amount
	if pickaxe["durability"] <= 0:
		var broken_name := Items.equipment_name(pickaxe)
		remove_equipment(ref)
		tool_broken.emit(broken_name)
	else:
		equipment_changed.emit()


## 곡괭이로 블록 하나를 캤을 때 닳는 내구도: 기본 1 + (광물이 곡괭이보다 단단한 만큼)
## 예) 돌 곡괭이: 돌·석탄 1, 구리광석 2, 철광석 3 / 구리 곡괭이: 철광석 2 / 다이아몬드 곡괭이: 항상 1
func pickaxe_wear(block_rank: int) -> int:
	var pickaxe := held_pickaxe()
	if pickaxe.is_empty():
		return 0
	return 1 + maxi(0, block_rank - int(Items.TIERS[pickaxe["tier"]]["rank"]))


## 손에 든 검 (검이 아니면 빈 딕셔너리)
func held_sword() -> Dictionary:
	var e := get_equipment(held_item())
	return e if not e.is_empty() and e["type"] == "sword" else {}


## 가방에 있는 검 중 가장 좋은 것의 참조 ("" = 없음)
func best_sword_ref() -> String:
	var best := ""
	var best_score := -1
	for ref in unequipped_refs():
		var e := get_equipment(ref)
		if e["type"] == "sword":
			var score := Items.damage(e) * 10 + int(e["grade"])
			if score > best_score:
				best = ref
				best_score = score
	return best


func has_sword() -> bool:
	return best_sword_ref() != ""


## 장비 내구도를 깎음. 0이 되면 부서짐 (검, 방어구)
func wear_equipment(ref: String, amount: int = 1) -> void:
	var e := get_equipment(ref)
	if e.is_empty():
		return
	var sturdy := Enchant.active(e)
	if not sturdy.is_empty() and sturdy["id"] == "sturdy" and randf() * 100.0 < float(sturdy["value"]):
		return                                   # 마법 부여: 견고함 (닳지 않음)
	e["durability"] = int(e["durability"]) - amount
	if e["durability"] <= 0:
		var broken_name := Items.equipment_name(e)
		remove_equipment(ref)
		tool_broken.emit(broken_name)
	else:
		equipment_changed.emit()


## 맞았을 때 장착한 방어구 중 하나가 닳음
func wear_random_armor() -> void:
	var worn: Array[String] = []
	for part in equipped:
		if equipped[part] >= 0:
			worn.append(equipment_ref(equipped[part]))
	if not worn.is_empty():
		wear_equipment(worn.pick_random())


# ---------- 던전 ----------

func dungeon_progress_of(diff: String) -> int:
	return int(dungeon_progress.get(diff, 0))


## 지금 난이도에서 그 스테이지에 들어갈 수 있는지
func dungeon_unlocked(stage: int, diff: String = "") -> bool:
	var d := diff if diff != "" else dungeon_difficulty
	return DungeonData.difficulty_unlocked(d) and stage <= dungeon_progress_of(d)


func enter_dungeon(stage: int, diff: String = "") -> void:
	if diff != "":
		dungeon_difficulty = diff
	dungeon_stage = stage
	go_to(DUNGEON_SCENE)


## 스테이지를 깼을 때 기록 (처음 깼으면 true)
func clear_dungeon_stage(stage: int) -> bool:
	if stage + 1 > dungeon_cleared:
		dungeon_cleared = stage + 1
		return true
	return false


# ---------- 제작 ----------

func craft_count(recipe_id: String) -> int:
	return craft_counts.get(recipe_id, 0)


func can_craft(recipe: Dictionary) -> bool:
	var cost: Dictionary = recipe["cost"]
	for item in cost:
		if get_count(item) < cost[item]:
			return false
	return true


## 제작하고 만든 아이템 이름을 돌려줌 (재료가 모자라면 "")
func craft(recipe: Dictionary) -> String:
	if not can_craft(recipe):
		return ""
	var cost: Dictionary = recipe["cost"]
	for item in cost:
		remove_item(item, cost[item])
	var result: Dictionary = recipe["result"]
	var made_name := ""
	if result.has("material"):
		add_item(result["material"], result.get("count", 1))
		made_name = result["material"]
	else:
		var mastery := craft_count(recipe["id"])
		var e := Items.create_equipment(result["type"], result["tier"], mastery)
		add_equipment(e)
		made_name = Items.equipment_name(e)
	craft_counts[recipe["id"]] = craft_count(recipe["id"]) + 1
	crafted.emit(made_name)
	return made_name


# ---------- 단축키 칸 ----------

func select_slot(index: int) -> void:
	selected_slot = posmod(index, HOTBAR_SIZE)
	selected_slot_changed.emit(selected_slot)


## 칸에 아이템 배치. 이미 다른 칸에 있으면 두 칸의 자리를 바꿈. 장착 중인 방어구면 장착 해제
func set_hotbar_slot(index: int, ref: String) -> void:
	for part in equipped:
		if equipment_ref(equipped[part]) == ref:
			equipped[part] = -1
			equipment_changed.emit()
	var current := hotbar.find(ref)
	if current == index:
		return
	if current >= 0:
		hotbar[current] = hotbar[index]
	hotbar[index] = ref
	hotbar_changed.emit()


func clear_hotbar_slot(index: int) -> void:
	hotbar[index] = ""
	hotbar_changed.emit()


func _remove_from_hotbar(ref: String) -> void:
	var index := hotbar.find(ref)
	if index >= 0:
		hotbar[index] = ""
		hotbar_changed.emit()


# 처음 얻은 아이템은 비어 있는 첫 칸에 자동으로 넣음
func _auto_assign(ref: String) -> void:
	if hotbar.has(ref):
		return
	var empty := hotbar.find("")
	if empty >= 0:
		hotbar[empty] = ref
		hotbar_changed.emit()


# ---------- 입력 잠금 (대화창, 상점이 열려 있을 때 캐릭터가 움직이지 않도록) ----------

func lock_input() -> void:
	_input_locked = true


func unlock_input() -> void:
	_input_locked = false
	_unlock_at = Time.get_ticks_msec() + 150   # 창을 닫은 키가 바로 다른 행동으로 이어지지 않게


func can_act() -> bool:
	return not _input_locked and Time.get_ticks_msec() >= _unlock_at


# ---------- 씬 이동 (화면을 어둡게 했다가 밝히며 전환) ----------

func go_to(scene_path: String, spawn: String = "") -> void:
	if _changing_scene:
		return
	_changing_scene = true
	spawn_id = spawn
	lock_input()

	var fade_out := create_tween()
	fade_out.tween_property(_fade, "color:a", 1.0, 0.3)
	await fade_out.finished

	get_tree().paused = false
	hud = null
	get_tree().change_scene_to_file(scene_path)
	await get_tree().process_frame
	await get_tree().process_frame

	unlock_input()
	_changing_scene = false
	var fade_in := create_tween()
	fade_in.tween_property(_fade, "color:a", 0.0, 0.3)


func _setup_fade() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)


# ---------- 설정 (user://settings.cfg 에 저장) ----------

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		for key in settings:
			settings[key] = cfg.get_value("settings", key, settings[key])
		if not settings["keybinds"] is Dictionary:
			settings["keybinds"] = default_keybinds()
	apply_settings()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for key in settings:
		cfg.set_value("settings", key, settings[key])
	cfg.save(SETTINGS_PATH)


func apply_settings() -> void:
	var mode := DisplayServer.window_get_mode()
	var is_full := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if settings["fullscreen"] != is_full and not Engine.is_embedded_in_editor():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED)
		_applied_window = -2          # 전체 화면을 끄면 창 크기를 다시 적용
	_apply_window_size()

	apply_keybinds()
	_set_bus_volume("Master", settings["volume"])
	_set_bus_volume("Music", settings["music_volume"])
	_set_bus_volume("SFX", settings["sfx_volume"])
	settings_changed.emit()


## 모니터에 들어가는 가장 큰 창 크기 번호
func best_window_size() -> int:
	var screen := DisplayServer.screen_get_usable_rect().size
	var best := 0
	for i in WINDOW_SIZES.size():
		if WINDOW_SIZES[i].x <= screen.x and WINDOW_SIZES[i].y <= screen.y - 40:   # 제목 표시줄 여유
			best = i
	return best


func _apply_window_size() -> void:
	if int(settings["window_size"]) < 0:
		settings["window_size"] = best_window_size()
	var choice := int(settings["window_size"])
	if settings["fullscreen"] or choice == _applied_window or DisplayServer.get_name() == "headless" \
			or Engine.is_embedded_in_editor():
		return
	_applied_window = choice
	if choice == WINDOW_MAXIMIZED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var window_size := WINDOW_SIZES[clampi(choice, 0, WINDOW_SIZES.size() - 1)]
	DisplayServer.window_set_size(window_size)
	# 화면 가운데로
	var screen := DisplayServer.screen_get_usable_rect()
	DisplayServer.window_set_position(screen.position + (screen.size - window_size) / 2)


## 음량(0~100)을 오디오 버스에 적용 (버스가 아직 없으면 건너뜀)
func _set_bus_volume(bus_name: String, percent: float) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus == -1:
		return
	var volume := percent / 100.0
	AudioServer.set_bus_mute(bus, volume <= 0.0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.001)))


func toggle_minimap() -> void:
	settings["minimap"] = not bool(settings["minimap"])
	apply_settings()
	save_settings()


## 단축키 칸 크기 배율 (설정값 1 -> 0.6배, 5 -> 1배, 10 -> 1.5배)
func hotbar_scale() -> float:
	return 0.5 + 0.1 * clampi(int(settings["hotbar_size"]), 1, 10)


# ---------- 키 설정 ----------

func _setup_input() -> void:
	_bind("move_left", [KEY_A, KEY_LEFT])
	_bind("move_right", [KEY_D, KEY_RIGHT])
	_bind("jump", [KEY_SPACE, KEY_W, KEY_UP])
	_bind("interact", [KEY_E])
	_bind("pause", [KEY_ESCAPE])
	_bind("inventory", [KEY_TAB])
	_bind("craft", [KEY_C])
	_bind("minimap", [KEY_M])
	# 던전 조작 (공격·구르기·물약)은 설정에서 바꿀 수 있음 -> apply_keybinds()
	# 건축 부지
	_bind("move_down", [KEY_S, KEY_DOWN])
	_bind("fly", [KEY_F])
	_bind("build_layer", [KEY_X])
	_bind("palette", [KEY_B])
	_bind("zoom_in", [KEY_EQUAL, KEY_KP_ADD])
	_bind("zoom_out", [KEY_MINUS, KEY_KP_SUBTRACT])
	var number_keys := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0]
	for i in HOTBAR_SIZE:
		_bind("hotbar_%d" % (i + 1), [number_keys[i]])


# ---------- 바꿀 수 있는 키 (던전 조작) ----------
# 키 하나를 글자로 저장: "k:키 번호" (키보드), "m:버튼 번호" (마우스), "" (없음). 동작마다 2칸 (주 키 / 보조 키)

const REBINDABLE := [["attack", "공격"], ["dodge", "구르기"], ["potion", "회복 물약"]]
const MOUSE_NAMES := {1: "좌클릭", 2: "우클릭", 3: "휠 클릭", 8: "마우스 옆1", 9: "마우스 옆2"}
## 겹치는지 검사할 다른 동작 이름
const ACTION_NAMES := {"move_left": "왼쪽 이동", "move_right": "오른쪽 이동", "jump": "점프 / 위로 이동", "move_down": "아래로 이동",
	"interact": "상호작용", "inventory": "인벤토리", "craft": "제작", "minimap": "미니맵", "pause": "메뉴"}


static func default_keybinds() -> Dictionary:
	return {
		"attack": ["m:%d" % MOUSE_BUTTON_LEFT, ""],
		"dodge": ["m:%d" % MOUSE_BUTTON_RIGHT, "k:%d" % KEY_SHIFT],
		"potion": ["k:%d" % KEY_Q, ""],
	}


func apply_keybinds() -> void:
	var binds: Dictionary = settings.get("keybinds", {})
	var defaults := default_keybinds()
	for pair in REBINDABLE:
		var action: String = pair[0]
		var codes: Array = binds.get(action, defaults[action])
		if not codes is Array or codes.size() != 2:
			codes = defaults[action]
		binds[action] = codes
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		for code in codes:
			var event := event_from_code(str(code))
			if event != null:
				InputMap.action_add_event(action, event)
	settings["keybinds"] = binds


## 키 바꾸기 (같은 키가 다른 던전 동작에 있으면 거기서는 뺌)
func set_keybind(action: String, slot: int, code: String) -> void:
	var binds: Dictionary = settings["keybinds"]
	if code != "":
		for other in binds:
			for i in 2:
				if binds[other][i] == code:
					binds[other][i] = ""
	binds[action][slot] = code
	apply_keybinds()
	save_settings()


func reset_keybinds() -> void:
	settings["keybinds"] = default_keybinds()
	apply_keybinds()
	save_settings()


static func event_from_code(code: String) -> InputEvent:
	if code.begins_with("k:"):
		var key := InputEventKey.new()
		key.physical_keycode = int(code.substr(2)) as Key
		return key
	if code.begins_with("m:"):
		var mouse := InputEventMouseButton.new()
		mouse.button_index = int(code.substr(2)) as MouseButton
		return mouse
	return null


static func code_from_event(event: InputEvent) -> String:
	if event is InputEventKey:
		var key := event as InputEventKey
		return "k:%d" % (key.physical_keycode if key.physical_keycode != 0 else key.keycode)
	if event is InputEventMouseButton:
		return "m:%d" % (event as InputEventMouseButton).button_index
	return ""


static func code_label(code: String) -> String:
	if code == "":
		return "없음"
	if code.begins_with("m:"):
		return MOUSE_NAMES.get(int(code.substr(2)), "마우스 %s" % code.substr(2))
	var physical := int(code.substr(2)) as Key
	var shown := DisplayServer.keyboard_get_keycode_from_physical(physical)
	return OS.get_keycode_string(shown if shown != KEY_NONE else physical)


## 동작에 정해진 키 이름 ("마우스 오른쪽 / Shift")
func binding_text(action: String) -> String:
	var names: Array[String] = []
	for code in settings["keybinds"].get(action, []):
		if code != "":
			names.append(code_label(code))
	return " / ".join(names) if not names.is_empty() else "없음"


## 그 키가 다른(던전 조작이 아닌) 동작과 겹치면 그 동작 이름
func keybind_conflict(code: String) -> String:
	var event := event_from_code(code)
	if event == null:
		return ""
	for action in ACTION_NAMES:
		for other in InputMap.action_get_events(action):
			if event is InputEventKey and other is InputEventKey and (other as InputEventKey).physical_keycode == (event as InputEventKey).physical_keycode:
				return ACTION_NAMES[action]
	for i in HOTBAR_SIZE:
		for other in InputMap.action_get_events("hotbar_%d" % (i + 1)):
			if event is InputEventKey and other is InputEventKey and (other as InputEventKey).physical_keycode == (event as InputEventKey).physical_keycode:
				return "단축키 칸 %d" % ((i + 1) % 10)
	return ""


func _bind(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)


# ---------- 햇살 마을 복구 ----------

func sunny_repaired(id: String) -> bool:
	return sunny_repairs.has(id)


## 수리하기: 재료가 다 있으면 쓰고 보상을 받음 (성공하면 true)
func repair_sunny(id: String) -> bool:
	var site: Dictionary = SunnyData.SITES[id]
	if sunny_repaired(id) or not has_all(site["cost"]):
		return false
	for tool in site.get("tools", []):
		if get_count(tool) <= 0:
			return false
	for item in site["cost"]:
		remove_item(item, int(site["cost"][item]))
	sunny_repairs[id] = true
	add_coins(int(site["reward"]))
	save_game()
	return true


func has_all(cost: Dictionary) -> bool:
	for item in cost:
		if get_count(item) < int(cost[item]):
			return false
	return true

