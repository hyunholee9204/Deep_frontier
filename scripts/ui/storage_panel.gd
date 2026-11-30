# 집 창고 창: 왼쪽 가방 <-> 오른쪽 창고
# 클릭: 한 묶음(장비는 1개) 전체 옮기기 / 오른쪽 클릭: 재료 1개씩 옮기기
extends PanelContainer

const COLUMNS := 6
const ROWS := 5

@onready var bag_grid: GridContainer = %BagGrid
@onready var storage_grid: GridContainer = %StorageGrid
@onready var info_label: Label = %StorageInfo
@onready var store_all_button: Button = %StoreAllButton
@onready var close_button: Button = %StorageCloseButton

var _bag_slots: Array[ItemSlot] = []
var _storage_slots: Array[ItemSlot] = []


func _ready() -> void:
	for grid in [bag_grid, storage_grid]:
		grid.columns = COLUMNS
		for i in COLUMNS * ROWS:
			var slot := ItemSlot.new()
			slot.draggable = false
			slot.slot_hovered.connect(func(s): info_label.text = _describe(s))
			slot.slot_unhovered.connect(func(_s): info_label.text = _hint())
			if grid == bag_grid:
				slot.slot_clicked.connect(_on_bag_clicked.bind(false))
				slot.slot_right_clicked.connect(_on_bag_clicked.bind(true))
				_bag_slots.append(slot)
			else:
				slot.slot_clicked.connect(_on_storage_clicked.bind(false))
				slot.slot_right_clicked.connect(_on_storage_clicked.bind(true))
				_storage_slots.append(slot)
			grid.add_child(slot)
	store_all_button.pressed.connect(_store_all_materials)
	close_button.pressed.connect(close)
	Game.inventory_changed.connect(func(_i, _a): _refresh.call_deferred())
	Game.equipment_changed.connect(func(): _refresh.call_deferred())


func open() -> void:
	show()
	Game.lock_input()
	info_label.text = _hint()
	_refresh()


func close() -> void:
	hide()
	Game.unlock_input()


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		close()


static func _hint() -> String:
	return "클릭: 전부 옮기기     오른쪽 클릭: 1개씩 옮기기"


func _on_bag_clicked(slot: ItemSlot, one: bool) -> void:
	if slot.item == "":
		return
	if Game.is_equipment_ref(slot.item):
		Game.store_equipment(slot.item)
	else:
		Game.store_item(slot.item, 1 if one else Game.get_count(slot.item))


func _on_storage_clicked(slot: ItemSlot, one: bool) -> void:
	if slot.item == "":
		return
	if Game.is_equipment_ref(slot.item):
		Game.take_equipment(slot.item)
	else:
		Game.take_item(slot.item, 1 if one else Game.storage_count(slot.item))


func _store_all_materials() -> void:
	for item in Game.inventory.keys():
		Game.store_item(item, Game.get_count(item))


func _refresh() -> void:
	if not visible:
		return
	# 가방: 재료 + 장착하지 않은 장비
	var bag: Array[String] = []
	for item in Items.MATERIAL_ORDER:
		if Game.get_count(item) > 0:
			bag.append(item)
	for item in Game.inventory:
		if not bag.has(item):
			bag.append(item)
	bag.append_array(Game.unequipped_refs())
	_fill(_bag_slots, bag, false)

	# 창고: 재료 + 장비
	var stored: Array[String] = []
	for item in Items.MATERIAL_ORDER:
		if Game.storage_count(item) > 0:
			stored.append(item)
	for item in Game.storage:
		if not stored.has(item):
			stored.append(item)
	stored.append_array(Game.stored_refs())
	_fill(_storage_slots, stored, true)
	store_all_button.disabled = Game.inventory.is_empty()


func _fill(slots: Array[ItemSlot], refs: Array[String], from_storage: bool) -> void:
	for i in slots.size():
		var ref := refs[i] if i < refs.size() else ""
		slots[i].item = ref
		slots[i].count_override = Game.storage_count(ref) if from_storage and ref != "" and not Game.is_equipment_ref(ref) else -1
		slots[i].queue_redraw()


# 칸 설명 문구 (이름, 개수 / 내구도, 성능)
static func _describe(slot: ItemSlot) -> String:
	if slot.item == "":
		return _hint()
	if not Game.is_equipment_ref(slot.item):
		var count := slot.count_override if slot.count_override >= 0 else Game.ref_count(slot.item)
		return "%s  x %d" % [slot.item, count]
	return InventoryPanel.describe(slot.item)
