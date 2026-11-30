# 제작 창 (C) - 마인크래프트처럼 3x3 칸에 재료를 모양대로 놓아서 만들기
#   왼쪽: 제작법 책 (고르면 칸에 놓을 모양이 흐리게 보이고, [자동으로 채우기]로 한 번에 놓을 수 있음)
#   가운데: 3x3 제작 칸 -> 결과 칸, 결과 정보(성능·숙련도), 제작 버튼
#   오른쪽: 가방 속 재료 (클릭해서 집은 뒤 칸을 클릭해 놓기)
# 조작: 재료 클릭 = 집기 / 칸 클릭 = 놓기 (누른 채 끌면 여러 칸) / 칸 오른쪽 클릭 = 빼기 / 결과 칸 클릭 = 제작 (Shift: 최대한 많이)
extends PanelContainer

const CELL := 66.0

var _cells: Array[String] = []           # 3x3 칸에 놓인 재료 ("" = 빈칸)
var _held := ""                          # 집어 든 재료
var _book_recipe: Dictionary = {}        # 제작법 책에서 고른 것
var _book_buttons := {}                  # 제작법 id -> 버튼
var _grid_cells: Array[_Cell] = []
var _result_cell: _Cell
var _result_name: Label
var _stat_row: HBoxContainer         # 성능 배지 (채굴력, 내구도 ...)
var _cost_row: HBoxContainer         # 필요한 재료 (그림 + 가진 수/필요 수)
var _mastery: Label
var _message: Label
var _craft_button: Button
var _bag_grid: GridContainer
var _cursor: _Cursor


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(1060, 600)
	offset_left = -530
	offset_right = 530
	offset_top = -320
	offset_bottom = 280
	_cells.resize(9)
	_cells.fill("")
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	# 제목 + 닫기
	var header := HBoxContainer.new()
	root.add_child(header)
	var balance := Control.new()
	balance.custom_minimum_size = Vector2(44, 0)
	header.add_child(balance)
	var title := Label.new()
	title.text = "제작"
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

	var main := HBoxContainer.new()
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 14)
	root.add_child(main)

	# ----- 왼쪽: 제작법 책 -----
	var book := VBoxContainer.new()
	book.custom_minimum_size = Vector2(250, 0)
	main.add_child(book)
	book.add_child(_title_label("제작법 책"))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	book.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 3)
	scroll.add_child(list)
	var category := ""
	for recipe in Items.recipes():
		if recipe["category"] != category:
			category = recipe["category"]
			var h := Label.new()
			h.text = category
			h.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
			h.add_theme_font_size_override("font_size", 16)
			list.add_child(h)
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 36)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 16)
		b.text = "         " + Items.recipe_name(recipe)
		b.pressed.connect(_pick_book.bind(recipe))
		var icon := _RecipeIcon.new()
		icon.recipe = recipe
		icon.position = Vector2(6, 4)
		b.add_child(icon)
		list.add_child(b)
		_book_buttons[recipe["id"]] = b

	main.add_child(VSeparator.new())

	# ----- 가운데: 제작 칸 -----
	var center := VBoxContainer.new()
	center.custom_minimum_size = Vector2(430, 0)
	center.add_theme_constant_override("separation", 8)
	main.add_child(center)
	var table := HBoxContainer.new()
	table.alignment = BoxContainer.ALIGNMENT_CENTER
	table.add_theme_constant_override("separation", 14)
	center.add_child(table)
	var grid_frame := PanelContainer.new()
	grid_frame.add_theme_stylebox_override("panel", _frame_style())
	table.add_child(grid_frame)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	grid_frame.add_child(grid)
	for i in 9:
		var c := _Cell.new()
		c.panel = self
		c.index = i
		c.custom_minimum_size = Vector2(CELL, CELL)
		grid.add_child(c)
		_grid_cells.append(c)
	var arrow := _Arrow.new()
	arrow.custom_minimum_size = Vector2(48, 40)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	table.add_child(arrow)
	var result_frame := PanelContainer.new()
	result_frame.add_theme_stylebox_override("panel", _frame_style())
	result_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	table.add_child(result_frame)
	_result_cell = _Cell.new()
	_result_cell.panel = self
	_result_cell.index = -1
	_result_cell.custom_minimum_size = Vector2(84, 84)
	result_frame.add_child(_result_cell)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	center.add_child(gap)
	_result_name = Label.new()
	_result_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_name.add_theme_font_size_override("font_size", 22)
	center.add_child(_result_name)
	_stat_row = HBoxContainer.new()
	_stat_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_stat_row.add_theme_constant_override("separation", 6)
	center.add_child(_stat_row)
	_cost_row = HBoxContainer.new()
	_cost_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_cost_row.add_theme_constant_override("separation", 10)
	center.add_child(_cost_row)
	_mastery = Label.new()
	_mastery.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mastery.add_theme_font_size_override("font_size", 15)
	center.add_child(_mastery)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(spacer)
	_message = Label.new()
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_theme_font_size_override("font_size", 15)
	center.add_child(_message)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 8)
	center.add_child(buttons)
	_craft_button = _button(buttons, "제작하기", 150, func(): _craft(Input.is_key_pressed(KEY_SHIFT)))
	_button(buttons, "자동으로 채우기", 140, _auto_fill)
	_button(buttons, "비우기", 90, _clear_grid)

	main.add_child(VSeparator.new())

	# ----- 오른쪽: 가방 재료 -----
	var bag := VBoxContainer.new()
	bag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_child(bag)
	bag.add_child(_title_label("가방 속 재료"))
	var bag_scroll := ScrollContainer.new()
	bag_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bag.add_child(bag_scroll)
	_bag_grid = GridContainer.new()
	_bag_grid.columns = 4
	_bag_grid.add_theme_constant_override("h_separation", 4)
	_bag_grid.add_theme_constant_override("v_separation", 4)
	bag_scroll.add_child(_bag_grid)

	# 아래 한 줄: 조작 안내 (왼쪽) / 창 단축키 (오른쪽)
	var footer := HBoxContainer.new()
	root.add_child(footer)
	for text in ["오른쪽 클릭: 칸 비우기   ·   Shift + 제작: 한꺼번에 만들기", "Tab 인벤토리   ·   Esc 닫기"]:
		var l := Label.new()
		l.text = text
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if footer.get_child_count() == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		l.add_theme_font_size_override("font_size", 14)
		l.add_theme_color_override("font_color", Color(0.75, 0.7, 0.62))
		footer.add_child(l)

	_cursor = _Cursor.new()
	_cursor.top_level = true
	_cursor.z_index = 100
	add_child(_cursor)

	Game.inventory_changed.connect(func(_i, _a): _refresh.call_deferred())
	Game.equipment_changed.connect(func(): _refresh.call_deferred())


func _title_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", Color(0.9, 0.82, 0.68))
	return l


func _button(parent: Control, text: String, width: float, on_pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 44)
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(on_pressed)
	parent.add_child(b)
	return b


static func _frame_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.07, 0.05, 0.04, 0.9)
	s.border_color = Color(0.5, 0.38, 0.22)
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.set_content_margin_all(8)
	return s


func open() -> void:
	show()
	Game.lock_input()
	_message.text = ""
	_held = ""
	if _book_recipe.is_empty():
		_book_recipe = Items.recipes()[0]
	_refresh()
	UiFx.pop_in(self)


func close() -> void:
	_held = ""
	hide()
	Game.unlock_input()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if _held != "":
			_held = ""            # 먼저 집은 재료를 내려놓음
			_refresh()
		else:
			close()


func _process(_delta: float) -> void:
	if not visible:
		return
	_cursor.item = _held
	_cursor.global_position = get_global_mouse_position() + Vector2(6, 6)
	_cursor.visible = _held != ""
	_cursor.queue_redraw()


# ---------- 칸 다루기 ----------

## 칸에 놓을 수 있는 남은 개수 (가방 개수 - 이미 칸에 놓은 개수)
func available(item: String) -> int:
	return Game.get_count(item) - _cells.count(item)


func cell_item(index: int) -> String:
	return _cells[index]


func ghost_item(index: int) -> String:
	if _book_recipe.is_empty() or not _cells_empty():
		return ""
	return Items.recipe_cells(_book_recipe)[index]


func _cells_empty() -> bool:
	for c in _cells:
		if c != "":
			return false
	return true


func held() -> String:
	return _held


## 칸을 왼쪽 클릭 (끌기 = true 면 누른 채 지나가는 중)
func click_cell(index: int, dragging: bool) -> void:
	if _held != "":
		if _cells[index] == _held:
			return
		if available(_held) <= 0:
			if not dragging:
				_flash("%s 더 없어요" % Game.josa(_held, "이", "가"), Color(1, 0.55, 0.45))
			return
		_cells[index] = _held
		Sound.play("ui_click", 1.2)
	elif _cells[index] != "" and not dragging:
		_held = _cells[index]           # 놓인 재료를 다시 집음
		_cells[index] = ""
	_message.text = ""
	_refresh()


func clear_cell(index: int) -> void:
	if _cells[index] != "":
		_cells[index] = ""
		_refresh()


func _clear_grid() -> void:
	_cells.fill("")
	_message.text = ""
	_refresh()


func _pick_material(item: String) -> void:
	_held = "" if _held == item else item
	_refresh()


## 제작법 책에서 고르기: 칸에 다른 물건의 모양이 남아 있으면 비우고, 새로 고른 물건의 모양을 흐리게 보여줌
## (칸의 재료는 가방에서 빠진 게 아니라 자리만 잡아 둔 것이라, 비워도 그대로 가방에 있음)
func _pick_book(recipe: Dictionary) -> void:
	_book_recipe = recipe
	var on_grid := Items.match_grid(_cells)
	if not _cells_empty() and (on_grid.is_empty() or on_grid["id"] != recipe["id"]):
		_cells.fill("")
	_held = ""
	_message.text = ""
	_refresh()


## 제작법 책에서 고른 모양대로 가방 재료를 칸에 놓음
func _auto_fill() -> void:
	if _book_recipe.is_empty():
		return
	_cells.fill("")
	var shape := Items.recipe_cells(_book_recipe)
	var missing := {}
	for i in 9:
		var item := shape[i]
		if item == "":
			continue
		if available(item) > 0:
			_cells[i] = item
		else:
			missing[item] = int(missing.get(item, 0)) + 1
	_held = ""
	if missing.is_empty():
		_message.text = ""
	else:
		var parts: Array[String] = []
		for item in missing:
			parts.append("%s %d개" % [item, missing[item]])
		_flash("재료가 모자라요: " + ", ".join(parts), Color(1, 0.55, 0.45))
	_refresh()


func _flash(text: String, color: Color) -> void:
	_message.text = text
	_message.add_theme_color_override("font_color", color)


# 지금 칸이 맞는 제작법 (재료가 가방에 충분할 때만)
func _matched() -> Dictionary:
	var recipe := Items.match_grid(_cells)
	return recipe if not recipe.is_empty() and Game.can_craft(recipe) else {}


func click_result() -> void:
	_craft(Input.is_key_pressed(KEY_SHIFT))


func _craft(as_many: bool) -> void:
	var recipe := _matched()
	if recipe.is_empty():
		if not _cells_empty():
			_flash("맞는 제작법이 없어요. 제작법 책의 모양을 참고하세요", Color(1, 0.55, 0.45))
		return
	var made := ""
	var times := 0
	while Game.can_craft(recipe) and (times == 0 or as_many) and times < 64:
		made = Game.craft(recipe)
		times += 1
	Sound.play("place")
	_flash("%s 제작 완료!%s" % [made, "  (x%d)" % times if times > 1 else ""], Color(0.6, 0.95, 0.6))
	# 재료가 모자라게 된 칸은 비움
	for i in 9:
		if _cells[i] != "" and _cells.slice(0, i + 1).count(_cells[i]) > Game.get_count(_cells[i]):
			_cells[i] = ""
	_refresh()


# ---------- 화면 갱신 ----------

func _refresh() -> void:
	if not visible:
		return
	var matched := _matched()
	# 정보: 칸 모양이 어떤 제작법과 맞으면 그것, 아니면 제작법 책에서 고른 것
	var on_grid := Items.match_grid(_cells)
	var shown: Dictionary = on_grid if not on_grid.is_empty() else _book_recipe

	# 제작법 책
	for recipe in Items.recipes():
		var b: Button = _book_buttons[recipe["id"]]
		b.modulate = Color.WHITE if Game.can_craft(recipe) else Color(1, 1, 1, 0.62)
	for id in _book_buttons:
		if not _book_recipe.is_empty() and id == _book_recipe["id"]:
			_book_buttons[id].modulate = Color(1.25, 1.18, 0.9)

	# 칸
	for c in _grid_cells:
		c.queue_redraw()
	_result_cell.queue_redraw()
	_craft_button.disabled = matched.is_empty()

	# 결과 정보
	_show_info(shown, not matched.is_empty())

	# 가방 재료
	for child in _bag_grid.get_children():
		_bag_grid.remove_child(child)
		child.queue_free()
	var names: Array[String] = []
	for item in Items.MATERIAL_ORDER:
		if Game.get_count(item) > 0:
			names.append(item)
	for item in Game.inventory:
		if not names.has(item) and Game.get_count(item) > 0 and not BuildBlocks.has_name(item) and item != Game.FURNACE_ITEM:
			names.append(item)
	for item in names:
		var slot := ItemSlot.new()
		slot.item = item
		slot.draggable = false
		slot.count_override = maxi(available(item), 0)
		slot.selected = item == _held
		if not shown.is_empty() and not shown["cost"].has(item) and item != _held:
			slot.modulate = Color(1, 1, 1, 0.35)
		slot.slot_clicked.connect(func(s): _pick_material(s.item))
		_bag_grid.add_child(slot)
	if names.is_empty():
		var empty := Label.new()
		empty.text = "재료가 없어요"
		empty.add_theme_color_override("font_color", Color(0.55, 0.5, 0.45))
		_bag_grid.add_child(empty)


## 결과 칸에 보일 것 (재료가 맞으면 진하게, 아니면 흐리게)
func result_view() -> Array:
	var recipe := Items.match_grid(_cells)
	if recipe.is_empty():
		return [{}, false]
	return [recipe, Game.can_craft(recipe)]


func _show_info(recipe: Dictionary, ready_now: bool) -> void:
	for row in [_stat_row, _cost_row]:
		for child in row.get_children():
			row.remove_child(child)
			child.queue_free()
	_mastery.text = ""
	if recipe.is_empty():
		_result_name.text = ""
		return
	var result: Dictionary = recipe["result"]
	var made: int = result.get("count", 1)
	_result_name.text = Items.recipe_name(recipe) + ("  x%d" % made if made > 1 else "")
	_result_name.add_theme_color_override("font_color", Color(1, 0.9, 0.6) if ready_now else Color(0.88, 0.82, 0.72))

	# 필요한 재료: 그림 + 가진 수 / 필요 수 (모자라면 빨갛게)
	var cost: Dictionary = recipe["cost"]
	for item in cost:
		var chip := _CostChip.new()
		chip.item = item
		chip.have = Game.get_count(item)
		chip.need = cost[item]
		chip.tooltip_text = item
		_cost_row.add_child(chip)

	# 성능 (쓸모가 분명한 것만 짧게)
	if result.has("material"):
		var item: String = result["material"]
		if Items.POTIONS.has(item):
			_stat_row.add_child(_chip("체력 +%d 회복" % Items.POTIONS[item], Color(1, 0.6, 0.6)))
		elif item == Game.LADDER_ITEM:
			_stat_row.add_child(_chip("광산에 놓고 타고 오르내리기", Color(0.9, 0.8, 0.6)))
		elif item == Game.TORCH_ITEM:
			_stat_row.add_child(_chip("밤에 주변을 밝혀 줌", Color(1, 0.85, 0.5)))
		return
	var type: String = result["type"]
	var tier: String = result["tier"]
	var count := Game.craft_count(recipe["id"])
	var bonus := Items.mastery_bonus(count)
	var probe := {"type": type, "tier": tier}
	if type == "pickaxe":
		_stat_row.add_child(_chip("채굴력 %d" % Items.mine_power(probe), Color(0.7, 0.88, 1.0)))
		_stat_row.add_child(_chip("%s" % _mineable_text(Items.power(probe)), Color(0.8, 0.8, 0.85)))
	elif type == "sword":
		_stat_row.add_child(_chip("공격력 %d" % Items.damage(probe), Color(1, 0.65, 0.55)))
	else:
		_stat_row.add_child(_chip("방어력 %d" % Items.defense(probe), Color(0.6, 0.85, 1.0)))
	_stat_row.add_child(_chip("내구도 %d" % int(round(Items.base_durability(type, tier) * (1.0 + bonus))), Color(0.65, 0.95, 0.6)))
	# 숙련도: 한 줄
	var grade := Items.grade_for(count)
	var line := "숙련도 +%d%%" % int(bonus * 100)
	for at in [3, 6, 10]:
		if count < at:
			line += "   ·   %d번 더 만들면 '%s' 등급" % [at - count, Items.GRADES[[3, 6, 10].find(at) + 1]]
			break
	if count >= 10:
		line += "   ·   최고 등급 '명품'"
	_mastery.text = line
	_mastery.add_theme_color_override("font_color", Items.GRADE_COLORS[grade].lightened(0.1) if grade > 0 else Color(0.9, 0.86, 0.78))


## 작은 둥근 배지 (성능 표시용)
func _chip(text: String, color: Color) -> PanelContainer:
	var box := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color.darkened(0.75), 0.95)
	style.border_color = Color(color, 0.7)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 4
	style.content_margin_bottom = 5
	box.add_theme_stylebox_override("panel", style)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", color.lightened(0.25))
	box.add_child(l)
	return box


## 곡괭이로 캘 수 있는 가장 단단한 광물 이름
static func _mineable_text(tier: int) -> String:
	var names := ["흙", "구리광석", "철광석", "금광석·자수정", "다이아몬드"]
	return names[clampi(tier, 0, names.size() - 1)] + "까지 캠"


# ---------- 그림 ----------

# 제작 칸 하나 (index -1 = 결과 칸)
class _Cell extends Control:
	var panel: Node
	var index := 0
	var _hover := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_entered.connect(func():
			_hover = true
			if index >= 0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and panel.held() != "":
				panel.click_cell(index, true)          # 누른 채 끌면 여러 칸에 놓기
			queue_redraw())
		mouse_exited.connect(func():
			_hover = false
			queue_redraw())

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			if index < 0:
				if event.button_index == MOUSE_BUTTON_LEFT:
					panel.click_result()
				return
			if event.button_index == MOUSE_BUTTON_LEFT:
				panel.click_cell(index, false)
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				panel.clear_cell(index)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.16, 0.12, 0.1))
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, 3)), Color(0.08, 0.06, 0.05))       # 안쪽 그림자
		draw_rect(Rect2(Vector2.ZERO, Vector2(3, size.y)), Color(0.08, 0.06, 0.05))
		var border := Color(0.85, 0.75, 0.5) if _hover else Color(0.38, 0.29, 0.18)
		draw_rect(r, border, false, 2.0)
		var icon_rect := r.grow(-size.x * 0.2)
		if index < 0:
			var view: Array = panel.result_view()
			var recipe: Dictionary = view[0]
			if recipe.is_empty():
				return
			var result: Dictionary = recipe["result"]
			if result.has("material"):
				ItemIcon.draw_material(self, icon_rect, result["material"])
			else:
				ItemIcon.draw_equipment(self, icon_rect, result["type"], result["tier"])
			if not view[1]:
				draw_rect(r.grow(-2), Color(0.1, 0.08, 0.07, 0.6))
			if result.get("count", 1) > 1:
				draw_string(ItemSlot.FONT, Vector2(size.x - 22, size.y - 8), str(result["count"]), HORIZONTAL_ALIGNMENT_RIGHT, 18, 18, Color.WHITE)
			if view[1] and _hover:
				draw_rect(r.grow(-2), Color(1, 0.9, 0.5, 0.12))
			return
		var item: String = panel.cell_item(index)
		if item != "":
			ItemIcon.draw(self, icon_rect, item)
		else:
			var ghost: String = panel.ghost_item(index)
			if ghost != "":
				ItemIcon.draw(self, icon_rect, ghost)
				draw_rect(r.grow(-2), Color(0.16, 0.12, 0.1, 0.62))      # 흐리게: 놓을 자리 안내


# 제작법 책 목록의 작은 그림
class _RecipeIcon extends Control:
	var recipe: Dictionary

	func _init() -> void:
		custom_minimum_size = Vector2(28, 28)
		size = Vector2(28, 28)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var result: Dictionary = recipe["result"]
		var rect := Rect2(Vector2(2, 2), Vector2(24, 24))
		if result.has("material"):
			ItemIcon.draw_material(self, rect, result["material"])
		else:
			ItemIcon.draw_equipment(self, rect, result["type"], result["tier"])


# 필요한 재료 배지: 그림 + "가진 수/필요 수" (충분하면 초록, 모자라면 빨강)
class _CostChip extends Control:
	var item := ""
	var have := 0
	var need := 1

	func _init() -> void:
		custom_minimum_size = Vector2(130, 56)
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		var ok := have >= need
		var accent := Color(0.55, 0.9, 0.5) if ok else Color(1, 0.5, 0.42)
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.07, 0.05, 0.04, 0.92))
		draw_rect(Rect2(r.position, Vector2(size.x, 3)), Color(accent, 0.35))
		draw_rect(r, Color(accent, 0.7), false, 2.0)
		ItemIcon.draw(self, Rect2(Vector2(7, 9), Vector2(36, 36)), item)
		_text(Vector2(50, 26), "%d개" % need, 21, accent.lightened(0.1))
		_text(Vector2(50, 46), "보유 %s" % ("999+" if have > 999 else str(have)), 15, Color(0.95, 0.92, 0.86))

	# 그림자를 깔아서 또렷하게
	func _text(pos: Vector2, text: String, font_size: int, color: Color) -> void:
		draw_string(ItemSlot.FONT, pos + Vector2(1, 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, size.x - pos.x - 2, font_size, Color(0, 0, 0, 0.7))
		draw_string(ItemSlot.FONT, pos, text, HORIZONTAL_ALIGNMENT_LEFT, size.x - pos.x - 2, font_size, color)


# 칸과 결과 사이의 화살표
class _Arrow extends Control:
	func _draw() -> void:
		var c := Color(0.75, 0.62, 0.4)
		var mid := size.y / 2.0
		draw_rect(Rect2(4, mid - 5, size.x - 22, 10), c)
		draw_colored_polygon(PackedVector2Array([Vector2(size.x - 20, mid - 14), Vector2(size.x - 2, mid), Vector2(size.x - 20, mid + 14)]), c)


# 집어 든 재료 (마우스를 따라다님)
class _Cursor extends Control:
	var item := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(40, 40)

	func _draw() -> void:
		if item != "":
			ItemIcon.draw(self, Rect2(Vector2.ZERO, size), item)
