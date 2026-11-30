# 잡화점 창 (코드로 만듦)
#   위: [판매] [구매] 탭
#   왼쪽: 판매 = 내 가방 속 재료 / 구매 = 상점 물건  (칸을 눌러 고르기)
#   오른쪽: 고른 물건 정보 + 개수 입력(직접 적기 / - + / 1·10·절반·최대) + 판매·구매 버튼
#   아래: 모든 재료 한 번에 판매
extends PanelContainer

const COLUMNS := 6
const SELL := "sell"
const BUY := "buy"

var _mode := SELL
var _selected := ""                 # 고른 물건 이름
var _coins_label: Label
var _tabs := {}                     # 모드 -> 탭 버튼
var _grid_title: Label
var _grid: GridContainer
var _icon: ItemSlot
var _name_label: Label
var _detail_label: Label
var _amount_box: SpinBox
var _quick_buttons: Array[Button] = []
var _total_label: Label
var _confirm_button: Button
var _detail_root: VBoxContainer
var _empty_label: Label
var _sell_all_button: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(860, 630)      # 어떤 물건을 골라도 창 크기가 그대로
	offset_left = -430
	offset_right = 430
	offset_top = -315
	offset_bottom = 315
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
	title.text = "잡화점"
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

	# 판매 / 구매 탭
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 6)
	root.add_child(tabs)
	for mode in [SELL, BUY]:
		var tab := Button.new()
		tab.text = "판매" if mode == SELL else "구매"
		tab.toggle_mode = true
		tab.custom_minimum_size = Vector2(130, 38)
		tab.pressed.connect(_set_mode.bind(mode))
		tabs.add_child(tab)
		_tabs[mode] = tab

	var main := HBoxContainer.new()
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 16)
	root.add_child(main)

	# 왼쪽: 물건 칸
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_child(left)
	_grid_title = Label.new()
	_grid_title.add_theme_color_override("font_color", Color(0.9, 0.82, 0.68))
	left.add_child(_grid_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_grid)

	main.add_child(VSeparator.new())

	# 오른쪽: 고른 물건
	var right := PanelContainer.new()
	right.custom_minimum_size = Vector2(380, 0)
	var right_style := StyleBoxFlat.new()
	right_style.bg_color = Color(0, 0, 0, 0.22)
	right_style.set_corner_radius_all(6)
	right_style.set_content_margin_all(14)
	right.add_theme_stylebox_override("panel", right_style)
	main.add_child(right)
	var right_box := VBoxContainer.new()
	right.add_child(right_box)
	_empty_label = Label.new()
	_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty_label.add_theme_color_override("font_color", Color(0.6, 0.56, 0.5))
	right_box.add_child(_empty_label)
	_detail_root = VBoxContainer.new()
	_detail_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_root.add_theme_constant_override("separation", 12)
	right_box.add_child(_detail_root)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	_detail_root.add_child(top)
	_icon = ItemSlot.new()
	_icon.custom_minimum_size = Vector2(72, 72)
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.count_override = 0
	top.add_child(_icon)
	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(info)
	_name_label = Label.new()
	_name_label.add_theme_font_size_override("font_size", 24)
	_name_label.clip_text = true
	_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(_name_label)
	_detail_label = Label.new()
	_detail_label.add_theme_font_size_override("font_size", 15)
	_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART     # 긴 설명이 창 너비를 늘리지 않게
	_detail_label.custom_minimum_size = Vector2(1, 0)
	_detail_label.add_theme_color_override("font_color", Color(0.82, 0.78, 0.7))
	info.add_child(_detail_label)

	_detail_root.add_child(HSeparator.new())

	var amount_title := Label.new()
	amount_title.text = "개수 (숫자를 직접 적을 수 있어요)"
	amount_title.add_theme_font_size_override("font_size", 15)
	amount_title.add_theme_color_override("font_color", Color(0.9, 0.82, 0.68))
	_detail_root.add_child(amount_title)
	var amount_row := HBoxContainer.new()
	amount_row.add_theme_constant_override("separation", 6)
	_detail_root.add_child(amount_row)
	var minus := _small_button("-", func(): _amount_box.value -= 1)
	amount_row.add_child(minus)
	_amount_box = SpinBox.new()
	_amount_box.min_value = 1
	_amount_box.max_value = 1
	_amount_box.rounded = true
	_amount_box.select_all_on_focus = true
	_amount_box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_amount_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_amount_box.custom_minimum_size = Vector2(0, 42)
	_amount_box.get_line_edit().add_theme_font_size_override("font_size", 20)
	_amount_box.value_changed.connect(func(_v): _update_total())
	# 숫자를 적는 중에도 합계가 바로 바뀌게
	_amount_box.get_line_edit().text_changed.connect(_on_amount_typed)
	# 엔터를 누르면 바로 판매/구매
	_amount_box.get_line_edit().text_submitted.connect(func(_t): _confirm.call_deferred())
	amount_row.add_child(_amount_box)
	amount_row.add_child(_small_button("+", func(): _amount_box.value += 1))

	var quick := HBoxContainer.new()
	quick.add_theme_constant_override("separation", 6)
	_detail_root.add_child(quick)
	for q in ["1", "10", "절반", "최대"]:
		var b := _small_button(q, _quick.bind(q))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		quick.add_child(b)
		_quick_buttons.append(b)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_root.add_child(spacer)

	_total_label = Label.new()
	_total_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_total_label.add_theme_font_size_override("font_size", 20)
	_detail_root.add_child(_total_label)
	_confirm_button = Button.new()
	_confirm_button.custom_minimum_size = Vector2(0, 50)
	_confirm_button.add_theme_font_size_override("font_size", 20)
	_confirm_button.pressed.connect(_confirm)
	_detail_root.add_child(_confirm_button)

	# 아래: 모두 판매
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(bottom)
	_sell_all_button = Button.new()
	_sell_all_button.custom_minimum_size = Vector2(320, 46)
	_sell_all_button.pressed.connect(_sell_everything)
	bottom.add_child(_sell_all_button)

	# 돈이나 아이템이 바뀌면 화면 갱신 (버튼 신호 처리가 끝난 뒤에 하도록 call_deferred)
	Game.inventory_changed.connect(func(_i, _a): _refresh.call_deferred())
	Game.coins_changed.connect(func(_c): _refresh.call_deferred())


func _small_button(text: String, on_pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(46, 40)
	b.add_theme_font_size_override("font_size", 17)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_pressed)
	return b


func open() -> void:
	show()
	Game.lock_input()
	_selected = ""
	_set_mode(SELL)
	UiFx.pop_in(self)


func close() -> void:
	_amount_box.get_line_edit().release_focus()
	hide()
	Game.unlock_input()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


# ---------- 목록 ----------

## 판매할 수 있는 재료 (가방에 있는 것만, 정해진 순서)
static func sellable_items() -> Array[String]:
	var result: Array[String] = []
	for item in Items.MATERIAL_ORDER:
		if Game.get_count(item) > 0 and Game.SELL_PRICE.has(item):
			result.append(item)
	for item in Game.inventory:
		if not result.has(item) and Game.get_count(item) > 0 and Game.SELL_PRICE.has(item):
			result.append(item)
	return result


func _list() -> Array[String]:
	if _mode == SELL:
		return sellable_items()
	var result: Array[String] = []
	for item in Game.BUY_PRICE:
		result.append(item)
	return result


func _price(item: String) -> int:
	return int((Game.SELL_PRICE if _mode == SELL else Game.BUY_PRICE).get(item, 0))


## 지금 고른 물건을 최대 몇 개까지 팔거나 살 수 있는지
func _max_amount() -> int:
	if _selected == "":
		return 0
	if _mode == SELL:
		return Game.get_count(_selected)
	var price := _price(_selected)
	return Game.coins / price if price > 0 else 0


func _set_mode(mode: String) -> void:
	if mode != _mode:
		_selected = ""
	_mode = mode
	for key in _tabs:
		_tabs[key].button_pressed = key == mode
	_amount_box.value = 1
	_refresh()


func _select(item: String) -> void:
	if item != _selected:
		_selected = item
		_amount_box.value = 1
	_refresh()


func _refresh() -> void:
	if not visible:
		return
	_coins_label.text = "보유 골드: %s G" % MinePanel._comma(Game.coins)
	var items := _list()
	if not items.has(_selected):
		_selected = items[0] if not items.is_empty() else ""

	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	for item in items:
		var slot := ItemSlot.new()
		slot.item = item
		slot.draggable = false
		slot.selected = item == _selected
		if _mode == BUY:
			slot.count_override = Game.get_count(item)
		slot.slot_clicked.connect(func(s): _select(s.item))
		_grid.add_child(slot)
	_grid_title.text = "내 가방 · 팔 재료를 고르세요" if _mode == SELL else "상점 물건 · 살 물건을 고르세요"

	var has := _selected != ""
	_detail_root.visible = has
	_empty_label.visible = not has
	_empty_label.text = "팔 수 있는 재료가 없어요.\n광산에서 캐 온 돌, 석탄, 광석이나\n주괴를 팔 수 있어요." if _mode == SELL else "살 수 있는 물건이 없어요."

	var total := 0
	for item in sellable_items():
		total += Game.get_count(item) * int(Game.SELL_PRICE[item])
	_sell_all_button.text = "가방의 모든 재료 판매  (+%s G)" % MinePanel._comma(total)
	_sell_all_button.disabled = total == 0

	if not has:
		return
	var price := _price(_selected)
	_icon.item = _selected
	_icon.count_override = Game.get_count(_selected)
	_icon.queue_redraw()
	_name_label.text = _selected
	var note := "곡괭이 · 방어구 재료" if _mode == BUY else "가방에 있는 재료"
	_detail_label.text = "개당 %s G   ·   보유 %d개\n%s" %[MinePanel._comma(price), Game.get_count(_selected), note]
	var most := _max_amount()
	_amount_box.max_value = maxi(most, 1)
	_amount_box.editable = most > 0
	for b in _quick_buttons:
		b.disabled = most <= 0
	_update_total()


func _on_amount_typed(text: String) -> void:
	if text.is_valid_int():
		_amount_box.value = clampi(text.to_int(), 1, maxi(_max_amount(), 1))
		_update_total(clampi(text.to_int(), 0, _max_amount()))


func _update_total(amount: int = -1) -> void:
	if _selected == "":
		return
	if amount < 0:
		amount = int(_amount_box.value)
	var most := _max_amount()
	amount = mini(amount, most)
	var cost := amount * _price(_selected)
	if _mode == SELL:
		_total_label.text = "받을 금액:  +%s G" % MinePanel._comma(cost)
		_total_label.add_theme_color_override("font_color", Color(1, 0.85, 0.35))
		_confirm_button.text = "%d개 판매" % amount
	else:
		_total_label.text = "낼 금액:  -%s G" % MinePanel._comma(cost) if most > 0 else "골드가 부족해요"
		_total_label.add_theme_color_override("font_color", Color(1, 0.85, 0.35) if most > 0 else Color(1, 0.5, 0.4))
		_confirm_button.text = "%d개 구매" % amount
	_confirm_button.disabled = amount <= 0


func _quick(which: String) -> void:
	var most := _max_amount()
	match which:
		"1": _amount_box.value = 1
		"10": _amount_box.value = mini(10, most)
		"절반": _amount_box.value = maxi(1, most / 2)
		"최대": _amount_box.value = most
	_update_total()


# ---------- 사고 팔기 ----------

func _confirm() -> void:
	if not visible or _selected == "":
		return
	var amount := mini(int(_amount_box.value), _max_amount())
	if amount <= 0:
		return
	if _mode == SELL:
		_sell(_selected, amount)
	else:
		_buy(_selected, amount)
	_amount_box.value = 1


func _buy(item: String, amount: int) -> void:
	var cost: int = Game.BUY_PRICE[item] * amount
	if Game.coins >= cost:
		Game.add_coins(-cost)
		Game.add_item(item, amount)
		Sound.play("coin")


func _sell(item: String, amount: int) -> void:
	if amount > 0 and Game.remove_item(item, amount):
		Game.add_coins(Game.SELL_PRICE[item] * amount)
		Sound.play("coin")


func _sell_everything() -> void:
	for item in sellable_items():
		var count := Game.get_count(item)
		if Game.remove_item(item, count):
			Game.add_coins(int(Game.SELL_PRICE[item]) * count)
	Sound.play("coin")
