# 수리점 창: 위쪽은 수리공의 작업장 (수리하는 장면이 나옴), 아래쪽은 닳은 장비 목록
# [수리]를 누르면 바로 고쳐지지 않고, 수리공이 망치질 -> 숫돌 갈기(방어구는 광 내기) -> 마무리를 보여준 뒤 고쳐짐
# 골드는 수리가 끝날 때 냄. 작업장을 클릭하면 빨리 넘어감
extends PanelContainer

var _coins_label: Label
var _stage: RepairStage
var _list: VBoxContainer
var _repair_all_button: Button
var _queue: Array[String] = []
var _busy := false
var _hurry := false                 # 창을 닫으면 남은 수리는 장면 없이 바로 끝냄


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(780, 640)
	offset_left = -390
	offset_right = 390
	offset_top = -330
	offset_bottom = 310
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	var balance := Control.new()
	balance.custom_minimum_size = Vector2(44, 0)
	header.add_child(balance)
	var title := Label.new()
	title.text = "수리점"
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

	_stage = RepairStage.new()
	_stage.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root.add_child(_stage)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)

	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 16)
	root.add_child(bottom)
	_repair_all_button = Button.new()
	_repair_all_button.custom_minimum_size = Vector2(260, 46)
	_repair_all_button.pressed.connect(_repair_all)
	bottom.add_child(_repair_all_button)
	var leave := Button.new()
	leave.text = "나가기 (Esc)"
	leave.custom_minimum_size = Vector2(160, 46)
	leave.pressed.connect(close)
	bottom.add_child(leave)

	Game.equipment_changed.connect(func(): _refresh.call_deferred())
	Game.coins_changed.connect(func(_c): _refresh.call_deferred())


func open() -> void:
	show()
	Game.lock_input()
	_hurry = false
	_refresh()
	UiFx.pop_in(self)


func close() -> void:
	if _busy:
		_hurry = true               # 남은 수리는 바로 끝냄 (골드도 그때 냄)
		_stage.skip()
	hide()
	Game.unlock_input()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if _busy:
			_stage.skip()           # 작업 중이면 먼저 빨리 넘기기
		else:
			close()


func _refresh() -> void:
	if not visible:
		return
	_coins_label.text = "보유 골드: %s G" % MinePanel._comma(Game.coins)
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()

	var total := 0
	for ref in Game.carried_refs():
		var e := Game.get_equipment(ref)
		var cost := Items.repair_cost(e)
		if cost <= 0:
			continue
		total += cost
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var icon := ItemSlot.new()
		icon.item = ref
		icon.custom_minimum_size = Vector2(48, 48)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		var name_label := Label.new()
		name_label.text = Items.equipment_name(e) + ("   (장착 중)" if not Game.unequipped_refs().has(ref) else "")
		name_label.add_theme_color_override("font_color", Items.GRADE_COLORS[int(e["grade"])])
		info.add_child(name_label)
		var dur := HBoxContainer.new()
		dur.add_theme_constant_override("separation", 8)
		info.add_child(dur)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(160, 10)
		bar.show_percentage = false
		bar.max_value = float(e["max_durability"])
		bar.value = float(e["durability"])
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dur.add_child(bar)
		var dur_label := Label.new()
		dur_label.text = "%d / %d" % [e["durability"], e["max_durability"]]
		dur_label.add_theme_font_size_override("font_size", 14)
		dur_label.add_theme_color_override("font_color", Color(0.8, 0.78, 0.72))
		dur.add_child(dur_label)
		row.add_child(info)

		var queued := _queue.has(ref) or (_busy and _stage.is_playing() and _stage._ref == ref)
		var button := Button.new()
		button.text = "작업 중..." if queued else "수리  %s G" % MinePanel._comma(cost)
		button.custom_minimum_size = Vector2(140, 42)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.disabled = _busy or Game.coins < cost
		button.pressed.connect(_repair_one.bind(ref))
		row.add_child(button)
		_list.add_child(row)

	if total == 0:
		var empty := Label.new()
		empty.text = "수리할 장비가 없어요. 모두 튼튼하네요!"
		empty.add_theme_color_override("font_color", Color(0.65, 0.6, 0.55))
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_list.add_child(empty)
	_repair_all_button.text = "모두 수리  (%s G)" % MinePanel._comma(total)
	_repair_all_button.disabled = _busy or total == 0 or Game.coins < total


func _repair_one(ref: String) -> void:
	if _busy or Game.coins < Items.repair_cost(Game.get_equipment(ref)):
		return
	_queue = [ref]
	_run(false)


func _repair_all() -> void:
	if _busy:
		return
	_queue.clear()
	var total := 0
	for ref in Game.carried_refs():
		var cost := Items.repair_cost(Game.get_equipment(ref))
		if cost > 0:
			_queue.append(ref)
			total += cost
	if _queue.is_empty() or Game.coins < total:
		_queue.clear()
		return
	_run(_queue.size() > 1)


# 줄 선 장비를 하나씩: 작업 장면 -> 끝나면 골드를 내고 내구도 회복
func _run(quick: bool) -> void:
	_busy = true
	_refresh()
	while not _queue.is_empty():
		var ref: String = _queue.pop_front()
		if Game.get_equipment(ref).is_empty():
			continue
		_stage.play(ref, quick)
		if _hurry:
			_stage.skip()
		await _stage.finished
		Game.repair(ref)
		_refresh()
	_busy = false
	_refresh()
