# 건축 자재점: 카테고리별 건축 블록을 골드로 구입 (1개 / 16개 / 64개)
# 화면 구성은 코드로 만듦: 제목 + X 버튼 / 보유 골드 / 카테고리 탭 / 블록 칸 / 고른 블록 정보와 구입 버튼
extends PanelContainer

const AMOUNTS: Array[int] = [1, 16, 64]

var _category := BuildBlocks.CATEGORIES[0]
var _items: Array[Dictionary] = []    # 지금 탭의 상품: {"name", "price", "kind"}
var _selected := -1                   # _items 안의 번호
var _tabs := {}                    # 카테고리 -> 탭 버튼
var _coins_label: Label
var _grid: GridContainer
var _icon: ItemSlot
var _name_label: Label
var _detail_label: Label
var _buy_buttons: Array[Button] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(820, 590)
	offset_left = -410
	offset_right = 410
	offset_top = -295
	offset_bottom = 295
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	# 제목 + 닫기
	var header := HBoxContainer.new()
	root.add_child(header)
	var balance := Control.new()
	balance.custom_minimum_size = Vector2(44, 0)
	header.add_child(balance)
	var title := Label.new()
	title.text = "건축 자재점"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "×"
	close_button.custom_minimum_size = Vector2(44, 44)
	close_button.add_theme_font_size_override("font_size", 26)
	close_button.add_theme_color_override("font_hover_color", Color(1, 0.55, 0.45))
	close_button.pressed.connect(close)
	header.add_child(close_button)

	_coins_label = Label.new()
	_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coins_label.add_theme_color_override("font_color", Color(1, 0.85, 0.35))
	root.add_child(_coins_label)

	# 카테고리 탭
	var tabs := HFlowContainer.new()           # 카테고리가 많으면 다음 줄로
	tabs.alignment = FlowContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("h_separation", 4)
	tabs.add_theme_constant_override("v_separation", 4)
	root.add_child(tabs)
	for category in BuildBlocks.CATEGORIES + BuildBlocks.SHOP_EXTRAS.keys():
		var tab := Button.new()
		tab.text = category
		tab.toggle_mode = true
		tab.add_theme_font_size_override("font_size", 15)
		tab.custom_minimum_size = Vector2(0, 36)
		tab.pressed.connect(_select_category.bind(category))
		tabs.add_child(tab)
		_tabs[category] = tab

	# 블록 칸
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 11
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	scroll.add_child(_grid)

	root.add_child(HSeparator.new())

	# 고른 블록 정보 + 구입
	var detail := HBoxContainer.new()
	detail.add_theme_constant_override("separation", 16)
	root.add_child(detail)
	_icon = ItemSlot.new()
	_icon.custom_minimum_size = Vector2(72, 72)
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail.add_child(_icon)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	detail.add_child(info)
	_name_label = Label.new()
	_name_label.add_theme_font_size_override("font_size", 22)
	_name_label.clip_text = true                    # 긴 이름이 창 너비를 늘리지 않게
	_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(_name_label)
	_detail_label = Label.new()
	_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # 긴 설명은 줄을 바꿔서 표시
	_detail_label.custom_minimum_size = Vector2(1, 0)
	_detail_label.add_theme_font_size_override("font_size", 15)
	_detail_label.add_theme_color_override("font_color", Color(0.82, 0.78, 0.7))
	info.add_child(_detail_label)
	for i in AMOUNTS.size():
		var button := Button.new()
		button.custom_minimum_size = Vector2(118, 50)
		button.add_theme_font_size_override("font_size", 15)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(_buy.bind(i))
		detail.add_child(button)
		_buy_buttons.append(button)

	Game.coins_changed.connect(func(_c): _refresh.call_deferred())
	Game.inventory_changed.connect(func(_i, _a): _refresh.call_deferred())


func open() -> void:
	show()
	Game.lock_input()
	_select_category(_category)
	UiFx.pop_in(self)


func close() -> void:
	hide()
	Game.unlock_input()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


## 탭의 상품 목록 (블록 카테고리 또는 설비)
static func _items_in(category: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if BuildBlocks.SHOP_EXTRAS.has(category):
		for extra in BuildBlocks.SHOP_EXTRAS[category]:
			result.append(extra)
		return result
	for id in BuildBlocks.ids_in(category):
		var info := BuildBlocks.get_info(id)
		result.append({"name": info["name"], "price": info["price"],
			"kind": "부딪히는 블록" if BuildBlocks.is_solid(id) else "통과할 수 있는 장식"})
	return result


func _select_category(category: String) -> void:
	_category = category
	for key in _tabs:
		_tabs[key].button_pressed = key == category
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_items = _items_in(category)
	for i in _items.size():
		var slot := ItemSlot.new()
		slot.item = _items[i]["name"]
		slot.draggable = false
		slot.slot_clicked.connect(func(_s): _select(i))
		_grid.add_child(slot)
	_select(0 if not _items.is_empty() else -1)


func _select(index: int) -> void:
	_selected = index
	_refresh()


func _refresh() -> void:
	if not visible:
		return
	_coins_label.text = "보유 골드: %s G" % MinePanel._comma(Game.coins)
	for i in _grid.get_child_count():
		var slot: ItemSlot = _grid.get_child(i)
		slot.selected = i == _selected
		slot.queue_redraw()
	if _selected < 0:
		return
	var item: Dictionary = _items[_selected]
	var price: int = item["price"]
	_icon.item = item["name"]
	_icon.queue_redraw()
	_name_label.text = item["name"]
	_detail_label.text = "개당 %s G   ·   보유 %d개\n%s" % [MinePanel._comma(price), Game.get_count(item["name"]), item["kind"]]
	var amounts := [1, 2, 3] if BuildBlocks.SHOP_EXTRAS.has(_category) else AMOUNTS     # 설비는 적게
	for i in _buy_buttons.size():
		var cost := price * int(amounts[i])
		_buy_buttons[i].set_meta("amount", amounts[i])
		_buy_buttons[i].text = "%d개\n%s G" % [amounts[i], MinePanel._comma(cost)]
		_buy_buttons[i].disabled = Game.coins < cost


func _buy(slot_index: int) -> void:
	if _selected < 0:
		return
	var amount: int = _buy_buttons[slot_index].get_meta("amount", AMOUNTS[slot_index])
	var item: Dictionary = _items[_selected]
	var cost: int = int(item["price"]) * amount
	if Game.coins < cost:
		return
	Game.add_coins(-cost)
	Game.add_item(item["name"], amount)
	Sound.play("place")
