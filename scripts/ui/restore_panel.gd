# 햇살 마을 수리 창: 이름 · 한 줄 설명 · 필요한 재료(쓰면 없어짐) · 필요한 도구(가지고만 있으면 됨) · 보상
# 재료와 도구가 다 있으면 [수리하기] -> 재료를 쓰고 그곳이 고쳐짐 (마을 복구도 +1)
extends PanelContainer

const CraftingPanel := preload("res://scripts/ui/crafting_panel.gd")

var _site_id := ""
var _site: Node = null
var _name: Label
var _desc: Label
var _costs: HBoxContainer
var _tools: HBoxContainer
var _reward: Label
var _repair_button: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(700, 0)
	offset_left = -350
	offset_right = 350
	offset_top = -200
	offset_bottom = 200
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	# 제목: 수리할 곳 이름 + 닫기
	var header := HBoxContainer.new()
	root.add_child(header)
	var balance := Control.new()
	balance.custom_minimum_size = Vector2(44, 0)
	header.add_child(balance)
	_name = Label.new()
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_font_size_override("font_size", 26)
	_name.add_theme_color_override("font_color", Color(1, 0.88, 0.5))
	header.add_child(_name)
	var close_button := Button.new()
	close_button.text = "×"
	close_button.custom_minimum_size = Vector2(44, 44)
	close_button.add_theme_font_size_override("font_size", 26)
	close_button.pressed.connect(close)
	header.add_child(close_button)
	_desc = _label(root, 18, Color(0.93, 0.89, 0.8))
	_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_costs = _section(root, "재료")
	_tools = _section(root, "도구")

	# 아래: 보상 · 진행도 + 수리 버튼
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	root.add_child(bottom)
	_reward = _label(bottom, 19, Color(1, 0.86, 0.4))
	_reward.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reward.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_repair_button = Button.new()
	_repair_button.custom_minimum_size = Vector2(200, 50)
	_repair_button.add_theme_font_size_override("font_size", 19)
	_repair_button.pressed.connect(_repair)
	bottom.add_child(_repair_button)


func _label(parent: Control, size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


# 어두운 칸 안에 제목 + 가운데 정렬 줄
func _section(parent: Control, title: String) -> HBoxContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.25)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	_label(box, 16, Color(0.88, 0.82, 0.7)).text = title
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	return row


func open(id: String, site: Node) -> void:
	_site_id = id
	_site = site
	show()
	Game.lock_input()
	_refresh()
	UiFx.pop_in(self)


func close() -> void:
	hide()
	Game.unlock_input()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func _refresh() -> void:
	var site: Dictionary = SunnyData.SITES[_site_id]
	_name.text = site["name"]
	_desc.text = site["desc"]
	var cost: Dictionary = site["cost"]
	var tools: Array = site.get("tools", [])
	for row in [_costs, _tools]:
		for child in row.get_children():
			row.remove_child(child)
			child.queue_free()
	for item in cost:
		var chip = CraftingPanel._CostChip.new()
		chip.item = item
		chip.have = Game.get_count(item)
		chip.need = cost[item]
		_costs.add_child(chip)
	var ok := Game.has_all(cost)
	for tool in tools:
		var chip := _ToolChip.new()
		chip.item = tool
		chip.have = Game.get_count(tool) > 0
		_tools.add_child(chip)
		ok = ok and chip.have
	_reward.text = "보상  %s G      마을 복구  %d / %d" % [MinePanel._comma(int(site["reward"])), SunnyData.repaired_count(), SunnyData.ORDER.size()]
	_repair_button.text = "수리하기" if ok else "준비가 덜 됐어요"
	_repair_button.disabled = not ok


func _repair() -> void:
	if not Game.repair_sunny(_site_id):
		return
	var site: Dictionary = SunnyData.SITES[_site_id]
	close()
	if _site != null and is_instance_valid(_site) and _site.has_method("play_fixed"):
		_site.play_fixed()
	Game.hud.show_toast("%s 수리 완료!  +%s G   (마을 복구 %d / %d)" % [site["name"], MinePanel._comma(int(site["reward"])),
		SunnyData.repaired_count(), SunnyData.ORDER.size()], Color(0.6, 1, 0.6))
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("on_repaired"):
		scene.on_repaired(_site_id)


# 도구 칸: 그림 + 이름 (있으면 초록 ✓, 없으면 빨강 ✗ + 흐린 그림)
class _ToolChip extends Control:
	var item := ""
	var have := false

	func _init() -> void:
		custom_minimum_size = Vector2(144, 56)
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		var accent := Color(0.55, 0.9, 0.5) if have else Color(1, 0.5, 0.42)
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.07, 0.05, 0.04, 0.92))
		draw_rect(r, Color(accent, 0.7), false, 2.0)
		var icon := Rect2(Vector2(8, 9), Vector2(38, 38))
		ItemIcon.draw(self, icon, item)
		if not have:
			draw_rect(icon, Color(0.07, 0.05, 0.04, 0.55))
		_text(Vector2(54, 25), item, 19, Color(0.97, 0.94, 0.88))
		_text(Vector2(54, 46), "있음 ✓" if have else "없음 ✗", 16, accent.lightened(0.1))

	# 그림자를 깔아서 또렷하게
	func _text(pos: Vector2, text: String, font_size: int, color: Color) -> void:
		draw_string(ItemSlot.FONT, pos + Vector2(1, 1.5), text, HORIZONTAL_ALIGNMENT_LEFT, size.x - pos.x - 2, font_size, Color(0, 0, 0, 0.7))
		draw_string(ItemSlot.FONT, pos, text, HORIZONTAL_ALIGNMENT_LEFT, size.x - pos.x - 2, font_size, color)
