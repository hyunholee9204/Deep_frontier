# 마법 부여 창 (마을 마법사): 지니고 있는 장비를 골라 마법 2자리 중 하나에 골드를 내고 마법을 부여
#   이미 있는 자리에 다시 부여하면 새 마법으로 바뀜 (어떤 마법이 나올지는 무작위, 수치는 0.1 단위)
#   두 자리가 다 차 있으면 둘 중 하나만 효과가 있음 -> [이걸로 적용] 또는 인벤토리에서 오른쪽 클릭으로 바꿈
extends PanelContainer

var _selected := ""
var _list: GridContainer
var _coins: Label
var _icon: _BigIcon
var _name: Label
var _cost: Label
var _cards: Array = []            # [{panel, title, option, value, quality, roll, apply}]
var _options: Label
var _busy := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(940, 600)
	offset_left = -470
	offset_right = 470
	offset_top = -300
	offset_bottom = 300
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	var balance := Control.new()
	balance.custom_minimum_size = Vector2(44, 0)
	header.add_child(balance)
	var title := Label.new()
	title.text = "마법 부여"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.8, 0.6, 1.0))
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "×"
	close_button.custom_minimum_size = Vector2(44, 44)
	close_button.add_theme_font_size_override("font_size", 26)
	close_button.pressed.connect(close)
	header.add_child(close_button)
	_coins = Label.new()
	_coins.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coins.add_theme_color_override("font_color", Color(1, 0.85, 0.35))
	root.add_child(_coins)

	var main := HBoxContainer.new()
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 16)
	root.add_child(main)

	# 왼쪽: 장비 목록
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(300, 0)
	main.add_child(left)
	var lt := Label.new()
	lt.text = "지니고 있는 장비"
	lt.add_theme_color_override("font_color", Color(0.9, 0.82, 0.68))
	left.add_child(lt)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	_list = GridContainer.new()
	_list.columns = 5
	_list.add_theme_constant_override("h_separation", 4)
	_list.add_theme_constant_override("v_separation", 4)
	scroll.add_child(_list)

	main.add_child(VSeparator.new())

	# 오른쪽: 고른 장비
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	main.add_child(right)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	right.add_child(top)
	_icon = _BigIcon.new()
	_icon.custom_minimum_size = Vector2(96, 96)
	top.add_child(_icon)
	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(info)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 22)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.custom_minimum_size = Vector2(1, 0)
	info.add_child(_name)
	_cost = Label.new()
	_cost.add_theme_font_size_override("font_size", 15)
	_cost.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	info.add_child(_cost)

	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 10)
	right.add_child(cards)
	for i in 2:
		_cards.append(_make_card(cards, i))

	_options = Label.new()
	_options.add_theme_font_size_override("font_size", 13)
	_options.add_theme_color_override("font_color", Color(0.78, 0.74, 0.68))
	_options.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_options.custom_minimum_size = Vector2(1, 0)
	right.add_child(_options)

	Game.coins_changed.connect(func(_c): _refresh.call_deferred())
	Game.equipment_changed.connect(func(): _refresh.call_deferred())


func _make_card(parent: Control, index: int) -> Dictionary:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 170)
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var title := Label.new()
	title.add_theme_font_size_override("font_size", 14)
	box.add_child(title)
	var option := Label.new()
	option.add_theme_font_size_override("font_size", 20)
	box.add_child(option)
	var value := Label.new()
	value.add_theme_font_size_override("font_size", 14)
	value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	value.custom_minimum_size = Vector2(1, 0)
	box.add_child(value)
	var quality := Label.new()
	quality.add_theme_font_size_override("font_size", 13)
	box.add_child(quality)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	var roll := Button.new()
	roll.custom_minimum_size = Vector2(0, 40)
	roll.pressed.connect(_enchant.bind(index))
	box.add_child(roll)
	var apply := Button.new()
	apply.text = "이걸로 적용"
	apply.custom_minimum_size = Vector2(0, 34)
	apply.pressed.connect(func():
		Game.switch_enchant(_selected)
		Sound.play("pet", 1.4))
	box.add_child(apply)
	return {"panel": panel, "title": title, "option": option, "value": value, "quality": quality, "roll": roll, "apply": apply}


func open() -> void:
	show()
	Game.lock_input()
	var refs := Game.carried_refs()
	if not refs.has(_selected):
		_selected = refs[0] if not refs.is_empty() else ""
	_refresh()
	UiFx.pop_in(self)


func close() -> void:
	if _busy:
		return
	hide()
	Game.unlock_input()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func _refresh() -> void:
	if not visible:
		return
	_coins.text = "보유 골드: %s G" % MinePanel._comma(Game.coins)
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var refs := Game.carried_refs()
	for ref in refs:
		var slot := ItemSlot.new()
		slot.item = ref
		slot.draggable = false
		slot.selected = ref == _selected
		slot.slot_clicked.connect(func(s):
			if not _busy:
				_selected = s.item
				_refresh())
		_list.add_child(slot)
	if refs.is_empty():
		var empty := Label.new()
		empty.text = "장비가 없어요"
		_list.add_child(empty)

	var e := Game.get_equipment(_selected)
	_icon.ref = _selected
	_icon.queue_redraw()
	if e.is_empty():
		_name.text = "장비를 고르세요"
		_cost.text = ""
		_options.text = ""
		for card in _cards:
			card["panel"].visible = false
		return
	_name.text = Items.equipment_name(e)
	_name.add_theme_color_override("font_color", Items.GRADE_COLORS[int(e.get("grade", 0))])
	var price := Enchant.cost(e)
	_cost.text = "마법 부여 1회: %s G   (%s 장비)" % [MinePanel._comma(price), Items.TIERS[e["tier"]]["name"]]
	var slots := Enchant.slots(e)
	var act := int(e.get("active", 0))
	if slots[act].is_empty():
		act = 1 - act
	for i in 2:
		var card: Dictionary = _cards[i]
		card["panel"].visible = true
		var ench: Dictionary = slots[i]
		var is_active := not ench.is_empty() and i == act
		card["title"].text = "마법 %d%s" % [i + 1, "   ·   적용 중" if is_active else ""]
		card["title"].add_theme_color_override("font_color", Color(0.6, 1, 0.6) if is_active else Color(0.75, 0.72, 0.65))
		if ench.is_empty():
			card["option"].text = "비어 있음"
			card["option"].add_theme_color_override("font_color", Color(0.55, 0.52, 0.48))
			card["value"].text = "골드를 내면 무작위 마법이 붙어요"
			card["quality"].text = ""
			card["roll"].text = "마법 부여  %s G" % MinePanel._comma(price)
		else:
			card["option"].text = Enchant.OPTIONS[ench["id"]]["name"]
			card["option"].add_theme_color_override("font_color", Enchant.color_of(ench).lightened(0.2))
			card["value"].text = Enchant.value_text(ench)
			var q := Enchant.quality(ench, e["tier"])
			card["quality"].text = "품질: " + Enchant.QUALITY_NAMES[q]
			card["quality"].add_theme_color_override("font_color", Enchant.QUALITY_COLORS[q])
			card["roll"].text = "다시 부여  %s G" % MinePanel._comma(price)
		card["roll"].disabled = Game.coins < price or _busy
		card["apply"].visible = not ench.is_empty() and not is_active
		card["apply"].disabled = _busy

	# 이 장비 등급에서 나올 수 있는 마법과 수치 범위
	var lines: Array[String] = ["이 장비에 나올 수 있는 마법 (%s 등급 수치)" % Items.TIERS[e["tier"]]["name"]]
	for id in Enchant.options_for(e):
		var r := Enchant.range_for(id, e["tier"])
		var unit: String = Enchant.OPTIONS[id]["unit"]
		lines.append("·  %s: %s" % [Enchant.OPTIONS[id]["name"], unit % ("%.1f ~ %.1f" % [r.x, r.y])])
	_options.text = "\n".join(lines)


func _enchant(slot: int) -> void:
	if _busy or _selected == "":
		return
	var e := Game.get_equipment(_selected)
	if e.is_empty() or Game.coins < Enchant.cost(e):
		return
	_busy = true
	_refresh()
	_icon.casting = 1.0
	Sound.play("spawn", 1.4)
	await get_tree().create_timer(0.9).timeout
	var result := Game.enchant(_selected, slot)
	_icon.casting = 0.0
	_busy = false
	if not result.is_empty():
		var q := Enchant.quality(result, e["tier"])
		Sound.play("treasure" if q == 3 else "potion", 1.0 if q == 3 else 1.3)
		_icon.burst(Enchant.color_of(result))
		Game.hud.show_toast("%s  %s  (%s)" % [Enchant.OPTIONS[result["id"]]["name"], Enchant.value_text(result), Enchant.QUALITY_NAMES[q]], Enchant.color_of(result).lightened(0.3))
	_refresh()


# 고른 장비를 크게: 마법 기운 + 부여 중 마법진
class _BigIcon extends Control:
	var ref := ""
	var casting := 0.0
	var _time := 0.0
	var _burst := 0.0
	var _burst_color := Color.WHITE

	func burst(c: Color) -> void:
		_burst = 1.0
		_burst_color = c

	func _process(delta: float) -> void:
		_time += delta
		_burst = maxf(0.0, _burst - delta * 1.5)
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.08, 0.06, 0.1))
		draw_rect(r, Color(0.5, 0.35, 0.65), false, 2.0)
		var c := size / 2.0
		if casting > 0.0:
			for i in 3:
				draw_arc(c, size.x * (0.3 + i * 0.08), _time * (2.0 + i) , _time * (2.0 + i) + TAU * 0.75, 24, Color(0.75, 0.5, 1.0, 0.7), 2.0)
			for i in 8:
				var a := _time * 3.0 + i * TAU / 8.0
				draw_circle(c + Vector2.from_angle(a) * size.x * 0.42, 2.0, Color(0.9, 0.75, 1.0))
		var e := Game.get_equipment(ref)
		if e.is_empty():
			return
		var icon := r.grow(-size.x * 0.2)
		var ench := Enchant.active(e)
		if not ench.is_empty():
			Enchant.draw_aura(self, icon.grow(8), Enchant.color_of(ench), Enchant.is_dark(ench), _time, 1.2)
		ItemIcon.draw(self, icon, ref)
		if _burst > 0.0:
			draw_circle(c, size.x * 0.5 * (1.2 - _burst * 0.4), Color(_burst_color, 0.35 * _burst))
