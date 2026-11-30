# 블록 창고 (건축 부지 입구의 창고 건물): 왼쪽 가방 속 블록 <-> 오른쪽 창고 속 블록
# 클릭: 한 묶음 전체 / 오른쪽 클릭: 1개 / Shift+클릭: 16개
extends PanelContainer

const COLUMNS := 8

var _bag_grid: GridContainer
var _store_grid: GridContainer
var _bag_title: Label
var _store_title: Label
var _info: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -470
	offset_right = 470
	offset_top = -300
	offset_bottom = 270
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	var balance := Control.new()
	balance.custom_minimum_size = Vector2(44, 0)
	header.add_child(balance)
	var title := Label.new()
	title.text = "블록 창고"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "×"
	close_button.custom_minimum_size = Vector2(44, 44)
	close_button.add_theme_font_size_override("font_size", 26)
	close_button.pressed.connect(close)
	header.add_child(close_button)

	var main := HBoxContainer.new()
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 14)
	root.add_child(main)
	var bag := _make_side(main)
	_bag_title = bag[0]
	_bag_grid = bag[1]
	main.add_child(VSeparator.new())
	var store := _make_side(main)
	_store_title = store[0]
	_store_grid = store[1]

	_info = Label.new()
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.add_theme_font_size_override("font_size", 15)
	_info.add_theme_color_override("font_color", Color(0.85, 0.82, 0.75))
	root.add_child(_info)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	root.add_child(buttons)
	var store_all := Button.new()
	store_all.text = "가방 블록 모두 넣기"
	store_all.custom_minimum_size = Vector2(220, 46)
	store_all.pressed.connect(_store_all)
	buttons.add_child(store_all)
	var take_all := Button.new()
	take_all.text = "모두 꺼내기"
	take_all.custom_minimum_size = Vector2(180, 46)
	take_all.pressed.connect(_take_all)
	buttons.add_child(take_all)

	Game.inventory_changed.connect(func(_i, _a): _refresh.call_deferred())


func _make_side(parent: Control) -> Array:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(box)
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color(0.9, 0.82, 0.68))
	box.add_child(label)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, 340)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	scroll.add_child(grid)
	return [label, grid]


func open() -> void:
	show()
	Game.lock_input()
	_info.text = _hint()
	_refresh()
	UiFx.pop_in(self)


func close() -> void:
	hide()
	Game.unlock_input()


func _input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		close()


static func _hint() -> String:
	return "클릭: 전부 옮기기     Shift+클릭: 16개씩     오른쪽 클릭: 1개씩"


## 이 창고에 넣을 수 있는 것: 건축 블록, 용광로 전용 블록, 용광로(설비)
static func storable(item: String) -> bool:
	return BuildBlocks.has_name(item) or item == Game.FURNACE_ITEM


# 표시 순서: 용광로 -> 블록 목록 순서
static func _ordered(source: Dictionary) -> Array[String]:
	var result: Array[String] = []
	if int(source.get(Game.FURNACE_ITEM, 0)) > 0:
		result.append(Game.FURNACE_ITEM)
	for id in BuildBlocks.count():
		var n: String = BuildBlocks.get_info(id)["name"]
		if BuildBlocks.has_name(n) and int(source.get(n, 0)) > 0:
			result.append(n)
	return result


func _amount(slot: ItemSlot, one: bool, available: int) -> int:
	if one:
		return 1
	if Input.is_key_pressed(KEY_SHIFT):
		return mini(16, available)
	return available


func _refresh() -> void:
	if not visible:
		return
	var bag := _ordered(Game.inventory)
	var stored := _ordered(Game.block_storage)
	_fill(_bag_grid, bag, false)
	_fill(_store_grid, stored, true)
	var bag_total := 0
	for n in bag:
		bag_total += Game.get_count(n)
	var store_total := 0
	for n in stored:
		store_total += int(Game.block_storage[n])
	_bag_title.text = "가방   (%d종 · %d개)" % [bag.size(), bag_total]
	_store_title.text = "창고   (%d종 · %d개)" % [stored.size(), store_total]


func _fill(grid: GridContainer, names: Array[String], from_storage: bool) -> void:
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	for n in names:
		var slot := ItemSlot.new()
		slot.item = n
		slot.draggable = false
		if from_storage:
			slot.count_override = int(Game.block_storage[n])
			slot.slot_clicked.connect(func(s): Game.take_block(s.item, _amount(s, false, int(Game.block_storage.get(s.item, 0)))))
			slot.slot_right_clicked.connect(func(s): Game.take_block(s.item, 1))
		else:
			slot.slot_clicked.connect(func(s): Game.store_block(s.item, _amount(s, false, Game.get_count(s.item))))
			slot.slot_right_clicked.connect(func(s): Game.store_block(s.item, 1))
		slot.slot_hovered.connect(func(s): _info.text = "%s  x %d" % [s.item, s.count_override if s.count_override >= 0 else Game.get_count(s.item)])
		slot.slot_unhovered.connect(func(_s): _info.text = _hint())
		grid.add_child(slot)
	if names.is_empty():
		var empty := Label.new()
		empty.text = "비어 있음"
		empty.add_theme_color_override("font_color", Color(0.55, 0.5, 0.45))
		grid.add_child(empty)


func _store_all() -> void:
	for n in _ordered(Game.inventory):
		Game.store_block(n, Game.get_count(n))


func _take_all() -> void:
	for n in _ordered(Game.block_storage):
		Game.take_block(n, int(Game.block_storage[n]))
