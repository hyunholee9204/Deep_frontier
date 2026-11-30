# 블록 목록 (건축 부지에서 B): 가지고 있는 건축 블록을 모두 보여줌
# - 클릭: 지금 고른 단축키 칸에 넣기 / 마우스를 올리고 1~0: 그 번호 칸에 넣기 / 끌어서 단축키 칸에 놓기
extends PanelContainer

const COLUMNS := 12

var _grid: GridContainer
var _info: Label
var _hovered: ItemSlot = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -400
	offset_right = 400
	offset_top = -300
	offset_bottom = 150
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	var balance := Control.new()
	balance.custom_minimum_size = Vector2(44, 0)
	header.add_child(balance)
	var title := Label.new()
	title.text = "블록 목록"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "×"
	close_button.custom_minimum_size = Vector2(44, 44)
	close_button.add_theme_font_size_override("font_size", 26)
	close_button.pressed.connect(close)
	header.add_child(close_button)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 250)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 4)
	_grid.add_theme_constant_override("v_separation", 4)
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	scroll.add_child(_grid)

	_info = Label.new()
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.add_theme_font_size_override("font_size", 15)
	_info.add_theme_color_override("font_color", Color(0.85, 0.82, 0.75))
	root.add_child(_info)

	Game.inventory_changed.connect(func(_i, _a): _refresh.call_deferred())
	Game.hotbar_changed.connect(func(): _refresh.call_deferred())


func open() -> void:
	show()
	Game.lock_input()
	_refresh()
	UiFx.pop_in(self)


func close() -> void:
	hide()
	Game.unlock_input()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("palette"):
		get_viewport().set_input_as_handled()
		close()
		return
	for i in Game.HOTBAR_SIZE:
		if event.is_action_pressed("hotbar_%d" % (i + 1)):
			get_viewport().set_input_as_handled()
			if _hovered != null and _hovered.item != "":
				Game.set_hotbar_slot(i, _hovered.item)
			return


func _on_hovered(slot: ItemSlot) -> void:
	_hovered = slot
	_info.text = "%s  x %d" % [slot.item, Game.get_count(slot.item)]


func _refresh() -> void:
	if not visible:
		return
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	var owned := 0
	var names: Array[String] = []
	if Game.get_count(Game.FURNACE_ITEM) > 0:
		names.append(Game.FURNACE_ITEM)                 # 설비
	for id in BuildBlocks.count():
		var n: String = BuildBlocks.get_info(id)["name"]
		if BuildBlocks.has_name(n) and Game.get_count(n) > 0:
			names.append(n)
	for block_name in names:
		owned += 1
		var slot := ItemSlot.new()
		slot.item = block_name
		var index := Game.hotbar.find(block_name)
		slot.key_text = str((index + 1) % 10) if index >= 0 else ""
		slot.slot_hovered.connect(_on_hovered)
		slot.slot_unhovered.connect(func(s): if _hovered == s: _hovered = null)
		slot.slot_clicked.connect(func(s): Game.set_hotbar_slot(Game.selected_slot, s.item))
		_grid.add_child(slot)
	_info.text = "클릭: 지금 고른 단축키 칸에 넣기   ·   마우스를 올리고 1~0: 그 칸에 넣기   ·   끌어서 단축키 칸에 놓기" \
		if owned > 0 else "가진 건축 블록이 없어요. 입구의 건축 자재 상인에게서 살 수 있어요."
