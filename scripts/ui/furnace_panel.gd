# 용광로 창: 블록을 구워 용광로 전용 블록으로 바꾸기
# 왼쪽: 레시피 목록 / 오른쪽: 고른 레시피의 재료·연료·결과·시간, 묶음 수 정하기, 굽기 시작
# 굽는 중에는 진행 막대, 남은 시간, 꺼내기·취소 버튼
extends PanelContainer

var _selected := 0
var _id := "house"           # 지금 열어 본 용광로
var _batches := 1
var _list_buttons: Array[Button] = []
var _out_icon: ItemSlot
var _out_name: Label
var _cost_box: VBoxContainer
var _time_label: Label
var _count_label: Label
var _start_button: Button
var _status_box: VBoxContainer
var _status_label: Label
var _progress: ProgressBar
var _collect_button: Button
var _cancel_button: Button
var _setup_box: VBoxContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -420
	offset_right = 420
	offset_top = -290
	offset_bottom = 290
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	var balance := Control.new()
	balance.custom_minimum_size = Vector2(44, 0)
	header.add_child(balance)
	var title := Label.new()
	title.text = "용광로"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1, 0.7, 0.4))
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "×"
	close_button.custom_minimum_size = Vector2(44, 44)
	close_button.add_theme_font_size_override("font_size", 26)
	close_button.pressed.connect(close)
	header.add_child(close_button)

	var sub := Label.new()
	sub.text = "블록을 구워 용광로에서만 얻을 수 있는 블록으로 바꿉니다. 창을 닫아도 계속 구워져요."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color(0.8, 0.76, 0.68))
	root.add_child(sub)
	root.add_child(HSeparator.new())

	var main := HBoxContainer.new()
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 16)
	root.add_child(main)

	# 레시피 목록
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(300, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	for i in BuildBlocks.FURNACE_RECIPES.size():
		var recipe: Dictionary = BuildBlocks.FURNACE_RECIPES[i]
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 42)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 15)
		button.text = "          " + recipe["output"]
		button.pressed.connect(_select.bind(i))
		var icon := ItemSlot.new()
		icon.item = recipe["output"]
		icon.custom_minimum_size = Vector2(32, 32)
		icon.size = Vector2(32, 32)
		icon.position = Vector2(6, 5)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.count_override = int(recipe["count"])
		button.add_child(icon)
		list.add_child(button)
		_list_buttons.append(button)
	main.add_child(VSeparator.new())

	# 오른쪽: 고른 레시피
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 8)
	main.add_child(detail)

	_setup_box = VBoxContainer.new()
	_setup_box.add_theme_constant_override("separation", 8)
	detail.add_child(_setup_box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	_setup_box.add_child(top)
	_out_icon = ItemSlot.new()
	_out_icon.custom_minimum_size = Vector2(64, 64)
	_out_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_out_icon)
	var name_box := VBoxContainer.new()
	name_box.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(name_box)
	_out_name = Label.new()
	_out_name.add_theme_font_size_override("font_size", 22)
	_out_name.add_theme_color_override("font_color", Color(1, 0.88, 0.6))
	name_box.add_child(_out_name)
	_time_label = Label.new()
	_time_label.add_theme_font_size_override("font_size", 15)
	_time_label.add_theme_color_override("font_color", Color(0.8, 0.78, 0.72))
	name_box.add_child(_time_label)

	var cost_title := Label.new()
	cost_title.text = "넣을 재료"
	cost_title.add_theme_color_override("font_color", Color(1, 0.75, 0.45))
	_setup_box.add_child(cost_title)
	_cost_box = VBoxContainer.new()
	_cost_box.add_theme_constant_override("separation", 4)
	_setup_box.add_child(_cost_box)

	# 묶음 수
	var count_row := HBoxContainer.new()
	count_row.add_theme_constant_override("separation", 8)
	_setup_box.add_child(count_row)
	var count_title := Label.new()
	count_title.text = "묶음 수"
	count_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count_row.add_child(count_title)
	for spec in [["-", -1], ["+", 1], ["최대", 0]]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(52 if spec[1] != 0 else 70, 38)
		b.pressed.connect(_change_batches.bind(spec[1]))
		count_row.add_child(b)
		if spec[0] == "-":
			_count_label = Label.new()
			_count_label.custom_minimum_size = Vector2(44, 0)
			_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_count_label.add_theme_font_size_override("font_size", 20)
			count_row.add_child(_count_label)
	_start_button = Button.new()
	_start_button.custom_minimum_size = Vector2(240, 50)
	_start_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_start_button.add_theme_font_size_override("font_size", 20)
	_start_button.pressed.connect(_start)
	_setup_box.add_child(_start_button)

	# 굽는 중 / 완성
	_status_box = VBoxContainer.new()
	_status_box.add_theme_constant_override("separation", 10)
	detail.add_child(_status_box)
	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", 18)
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_box.add_child(_status_label)
	_progress = ProgressBar.new()
	_progress.custom_minimum_size = Vector2(0, 24)
	_progress.show_percentage = false
	_status_box.add_child(_progress)
	var status_buttons := HBoxContainer.new()
	status_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	status_buttons.add_theme_constant_override("separation", 12)
	_status_box.add_child(status_buttons)
	_collect_button = Button.new()
	_collect_button.custom_minimum_size = Vector2(180, 48)
	_collect_button.pressed.connect(func(): Game.furnace_collect(_id))
	status_buttons.add_child(_collect_button)
	_cancel_button = Button.new()
	_cancel_button.text = "취소 (재료 돌려받기)"
	_cancel_button.custom_minimum_size = Vector2(190, 48)
	_cancel_button.add_theme_color_override("font_color", Color(1, 0.6, 0.5))
	_cancel_button.pressed.connect(func(): Game.furnace_cancel(_id))
	status_buttons.add_child(_cancel_button)

	Game.furnace_changed.connect(func(): _refresh.call_deferred())
	Game.inventory_changed.connect(func(_i, _a): _refresh.call_deferred())


func open(id: String = "house") -> void:
	_id = id
	show()
	Game.lock_input()
	var job := Game.furnace_job(_id)
	_select(job["recipe"] if job.has("recipe") else _selected)
	UiFx.pop_in(self)


func close() -> void:
	hide()
	Game.unlock_input()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func _process(_delta: float) -> void:
	if visible and Game.furnace_busy(_id):
		_update_status()        # 진행 막대는 매 프레임


func _select(index: int) -> void:
	_selected = index
	_batches = clampi(_batches, 1, maxi(1, Game.furnace_max_batches(BuildBlocks.FURNACE_RECIPES[index])))
	_refresh()


func _change_batches(step: int) -> void:
	var most := maxi(1, Game.furnace_max_batches(BuildBlocks.FURNACE_RECIPES[_selected]))
	_batches = most if step == 0 else clampi(_batches + step, 1, most)
	_refresh()


func _start() -> void:
	if Game.furnace_start(_id, _selected, _batches):
		Sound.play("place")


func _refresh() -> void:
	if not visible:
		return
	var working := not Game.furnace_job(_id).is_empty()
	for i in _list_buttons.size():
		var recipe: Dictionary = BuildBlocks.FURNACE_RECIPES[i]
		_list_buttons[i].modulate = Color.WHITE if Game.furnace_max_batches(recipe) > 0 else Color(1, 1, 1, 0.5)
		_list_buttons[i].disabled = working
		if i == _selected:
			_list_buttons[i].modulate = Color(1.2, 1.1, 0.9)
	_setup_box.visible = not working
	_status_box.visible = working
	if working:
		_update_status()
		return

	var recipe: Dictionary = BuildBlocks.FURNACE_RECIPES[_selected]
	_out_icon.item = recipe["output"]
	_out_icon.count_override = int(recipe["count"]) * _batches
	_out_icon.queue_redraw()
	_out_name.text = "%s  x%d" % [recipe["output"], int(recipe["count"]) * _batches]
	_time_label.text = "한 묶음 %d초   ·   총 %d초" % [int(recipe["time"]), int(recipe["time"]) * _batches]
	for child in _cost_box.get_children():
		_cost_box.remove_child(child)
		child.queue_free()
	var cost := BuildBlocks.furnace_cost(recipe, _batches)
	if cost.is_empty():
		_add_cost_line("", "필요한 재료 없음", true)
	for item in cost:
		var have := Game.get_count(item)
		var tag := "  (연료)" if item == BuildBlocks.FUEL else ""
		_add_cost_line(item, "%s%s   %d / %d" % [item, tag, have, cost[item]], have >= int(cost[item]))
	_count_label.text = str(_batches)
	var can := Game.furnace_max_batches(recipe) >= _batches
	_start_button.text = "굽기 시작" if can else "재료가 부족해요"
	_start_button.disabled = not can


func _add_cost_line(item: String, text: String, ok: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	if item != "":
		var icon := ItemSlot.new()
		icon.item = item
		icon.custom_minimum_size = Vector2(36, 36)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
	var label := Label.new()
	label.text = text
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.add_theme_color_override("font_color", Color(0.6, 0.95, 0.6) if ok else Color(1, 0.5, 0.45))
	row.add_child(label)
	_cost_box.add_child(row)


func _update_status() -> void:
	var job := Game.furnace_job(_id)
	if job.is_empty():
		return
	var recipe := Game.furnace_recipe(_id)
	var done := int(job["done"])
	var total := int(job["total"])
	var out_ready := int(job["ready"])
	if Game.furnace_busy(_id):
		var per := float(recipe["time"])
		var left := (total - done) * per - float(job["progress"])
		_status_label.text = "%s 굽는 중...   %d / %d 묶음\n남은 시간 약 %d초" % [recipe["output"], done, total, ceili(left)]
		_progress.max_value = per
		_progress.value = float(job["progress"])
		_cancel_button.visible = true
	else:
		_status_label.text = "완성!  %s x%d 가 다 구워졌어요." % [recipe["output"], out_ready]
		_progress.max_value = 1.0
		_progress.value = 1.0
		_cancel_button.visible = false
	_collect_button.text = "꺼내기 (%d개)" % out_ready
	_collect_button.disabled = out_ready <= 0
