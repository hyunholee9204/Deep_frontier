# 광산 창 (코드로 만듦)
#   왼쪽: 광산 10곳 (등급 색 번호, 이름, 진행률 / 새 광산 / 잠김)
#   오른쪽: 지형 미리보기(광물은 숨김) + 핵심 정보 3칸(나오는 광물 · 채굴 진행 · 보물상자)
#           처음 들어가는 광산이면 입장 조건, 재개발 모드면 비용
# SELECT 모드: 마을의 광산 입구에서 들어갈 광산 고르기 / REDEVELOP 모드: 광산 관리인에게 큰돈을 내고 새 지형으로 바꾸기
class_name MinePanel
extends PanelContainer

enum Mode { SELECT, REDEVELOP }

signal _answered(yes: bool)

var mode := Mode.SELECT
var _selected := 0
var _preview_cache := {}             # 광산 번호 -> {"key", "texture"}
var _rows: Array[_Row] = []
var _title: Label
var _preview: TextureRect
var _preview_name: Label
var _preview_desc: Label
var _stage_chip: Label
var _ores_box: HBoxContainer
var _progress_value: Label
var _progress_bar: ProgressBar
var _chest_value: Label
var _req_title: Label
var _req_list: VBoxContainer
var _action: Button
var _content: HBoxContainer
var _confirm_box: VBoxContainer
var _confirm_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(920, 600)
	offset_left = -460
	offset_right = 460
	offset_top = -300
	offset_bottom = 300
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	var balance := Control.new()
	balance.custom_minimum_size = Vector2(44, 0)
	header.add_child(balance)
	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 28)
	_title.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	header.add_child(_title)
	var close_button := Button.new()
	close_button.text = "×"
	close_button.custom_minimum_size = Vector2(44, 44)
	close_button.add_theme_font_size_override("font_size", 26)
	close_button.add_theme_color_override("font_hover_color", Color(1, 0.55, 0.45))
	close_button.pressed.connect(close)
	header.add_child(close_button)

	_content = HBoxContainer.new()
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 16)
	root.add_child(_content)

	# ----- 왼쪽: 광산 목록 -----
	var list := VBoxContainer.new()
	list.custom_minimum_size = Vector2(270, 0)
	list.add_theme_constant_override("separation", 4)
	_content.add_child(list)
	for i in Mines.count():
		var row := _Row.new()
		row.index = i
		row.pressed.connect(_select.bind(i))
		list.add_child(row)
		_rows.append(row)

	# ----- 오른쪽 -----
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	_content.add_child(right)

	var frame := PanelContainer.new()
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.1, 0.08, 0.07)
	frame_style.border_color = Color(0.5, 0.38, 0.22)
	frame_style.set_border_width_all(2)
	frame_style.set_corner_radius_all(6)
	frame.add_theme_stylebox_override("panel", frame_style)
	right.add_child(frame)
	var preview_holder := Control.new()
	preview_holder.custom_minimum_size = Vector2(0, 210)
	preview_holder.clip_contents = true
	frame.add_child(preview_holder)
	_preview = TextureRect.new()
	_preview.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_SCALE              # 광산 전체가 한눈에 보이도록
	_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview_holder.add_child(_preview)
	var shade := ColorRect.new()                 # 아래쪽 글자가 잘 보이도록 어둡게
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	shade.offset_top = -60
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_holder.add_child(shade)
	_preview_desc = Label.new()
	_preview_desc.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_preview_desc.offset_left = 16
	_preview_desc.offset_top = -26
	_preview_desc.offset_bottom = -6
	_preview_desc.add_theme_font_size_override("font_size", 13)
	_preview_desc.add_theme_color_override("font_color", Color(0.92, 0.9, 0.85))
	_preview_desc.add_theme_constant_override("outline_size", 4)
	_preview_desc.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	preview_holder.add_child(_preview_desc)
	_preview_name = Label.new()
	_preview_name.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_preview_name.offset_left = 14
	_preview_name.offset_top = -56
	_preview_name.offset_bottom = -24
	_preview_name.add_theme_font_size_override("font_size", 22)
	_preview_name.add_theme_constant_override("outline_size", 6)
	_preview_name.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	preview_holder.add_child(_preview_name)
	_stage_chip = Label.new()
	_stage_chip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_stage_chip.offset_left = -130
	_stage_chip.offset_right = -10
	_stage_chip.offset_top = 8
	_stage_chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_chip.add_theme_font_size_override("font_size", 14)
	var chip := StyleBoxFlat.new()
	chip.bg_color = Color(0, 0, 0, 0.55)
	chip.set_corner_radius_all(10)
	chip.set_content_margin_all(4)
	_stage_chip.add_theme_stylebox_override("normal", chip)
	preview_holder.add_child(_stage_chip)

	# 핵심 정보 3칸
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 10)
	right.add_child(stats)
	var ores_tile := _tile(stats, "나오는 광물")
	_ores_box = HBoxContainer.new()
	_ores_box.add_theme_constant_override("separation", 6)
	ores_tile.add_child(_ores_box)
	var progress_tile := _tile(stats, "채굴 진행")
	_progress_value = Label.new()
	_progress_value.add_theme_font_size_override("font_size", 20)
	progress_tile.add_child(_progress_value)
	_progress_bar = ProgressBar.new()
	_progress_bar.custom_minimum_size = Vector2(0, 8)
	_progress_bar.show_percentage = false
	progress_tile.add_child(_progress_bar)
	var chest_tile := _tile(stats, "보물상자")
	var chest_row := HBoxContainer.new()
	chest_row.add_theme_constant_override("separation", 8)
	chest_tile.add_child(chest_row)
	var chest_icon := _Icon.new()
	chest_icon.item = "보물상자"
	chest_icon.custom_minimum_size = Vector2(30, 30)
	chest_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chest_row.add_child(chest_icon)
	_chest_value = Label.new()
	_chest_value.add_theme_font_size_override("font_size", 20)
	_chest_value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chest_row.add_child(_chest_value)

	# 입장 조건 / 재개발 비용
	_req_title = Label.new()
	_req_title.add_theme_font_size_override("font_size", 16)
	_req_title.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	right.add_child(_req_title)
	_req_list = VBoxContainer.new()
	_req_list.add_theme_constant_override("separation", 4)
	right.add_child(_req_list)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(spacer)
	_action = Button.new()
	_action.custom_minimum_size = Vector2(300, 54)
	_action.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_action.add_theme_font_size_override("font_size", 21)
	_action.pressed.connect(_on_action)
	right.add_child(_action)

	# 재개발 확인
	_confirm_box = VBoxContainer.new()
	_confirm_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_confirm_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_confirm_box.add_theme_constant_override("separation", 18)
	_confirm_box.hide()
	root.add_child(_confirm_box)
	_confirm_label = Label.new()
	_confirm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_label.add_theme_font_size_override("font_size", 20)
	_confirm_box.add_child(_confirm_label)
	var answers := HBoxContainer.new()
	answers.alignment = BoxContainer.ALIGNMENT_CENTER
	answers.add_theme_constant_override("separation", 16)
	_confirm_box.add_child(answers)
	for pair in [["재개발하기", true], ["그만두기", false]]:
		var b := Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(180, 50)
		b.pressed.connect(func(): _answered.emit(pair[1]))
		answers.add_child(b)

	Game.coins_changed.connect(func(_c): _refresh.call_deferred())


func _tile(parent: Control, title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.25)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color(0.72, 0.68, 0.6))
	box.add_child(label)
	return box


func open(new_mode: Mode) -> void:
	mode = new_mode
	_title.text = "광산 선택" if mode == Mode.SELECT else "광산 재개발"
	_content.show()
	_confirm_box.hide()
	show()
	Game.lock_input()
	_select(Game.current_mine)
	UiFx.pop_in(self)


func close() -> void:
	hide()
	Game.unlock_input()


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if _confirm_box.visible:
			_answered.emit(false)
		else:
			close()


func _select(index: int) -> void:
	_selected = index
	_refresh()


func _refresh() -> void:
	if not visible:
		return
	for row in _rows:
		row.selected = row.index == _selected
		row.queue_redraw()

	var index := _selected
	var info := Mines.get_info(index)
	var stage_color: Color = Mines.STAGE_COLORS[info["stage"]]
	_preview.texture = _preview_texture(index)
	_preview_name.text = Mines.title(index)
	_preview_desc.text = Mines.look(index)["desc"]
	_preview_name.add_theme_color_override("font_color", stage_color)
	_stage_chip.text = Mines.STAGE_NAMES[info["stage"]]
	_stage_chip.add_theme_color_override("font_color", stage_color)

	# 나오는 광물 (아이콘 + 많음/조금)
	for child in _ores_box.get_children():
		_ores_box.remove_child(child)
		child.queue_free()
	_ore(_ores_box, "석탄", "많음" if info["coal"] >= 0.1 else "보통")
	if info["copper"] > 0.0:
		_ore(_ores_box, "구리광석", "많음" if info["copper"] >= 0.04 else "조금")
	if info["iron"] > 0.0:
		_ore(_ores_box, "철광석", "많음" if info["iron"] >= 0.03 else "조금")
	if info["gold"] > 0.0:
		_ore(_ores_box, "금광석", "많음" if info["gold"] >= 0.03 else "조금")
	if info["amethyst"] > 0.0:
		_ore(_ores_box, "자수정", "많음" if info["amethyst"] >= 0.02 else "조금")
	if info["diamond"] > 0.0:
		_ore(_ores_box, "다이아몬드", "희귀")

	var progress := Game.mine_progress(index)
	var visited := Game.mine_visited(index)
	_progress_value.text = "%d%%" % int(progress * 100) if visited else "아직 안 캠"
	_progress_value.add_theme_font_size_override("font_size", 20 if visited else 16)
	_progress_bar.value = progress * 100.0
	_chest_value.text = "%d / %d" % [Game.mine_chests_found(index), World.CHEST_COUNT]

	# 입장 조건 (처음 들어가는 광산만) / 재개발 비용
	for child in _req_list.get_children():
		_req_list.remove_child(child)
		child.queue_free()
	if mode == Mode.SELECT:
		var reqs := Game.mine_requirements(index)
		var show_reqs := not visited and not reqs.is_empty()
		_req_title.visible = show_reqs
		_req_title.text = "입장 조건"
		if show_reqs:
			for req in reqs:
				var text: String = ("✓  " if req["done"] else "✗  ") + req["text"]
				if int(req["need"]) >= 0:
					var unit := "%" if req.get("percent", false) else "개"
					text += "   %d / %d%s" % [mini(int(req["have"]), int(req["need"])), req["need"], unit]
				_req_line(text, req["done"])
		var can_enter := Game.can_enter_mine(index)
		_action.text = "입장하기" if can_enter else "조건을 채우면 열려요"
		_action.disabled = not can_enter
	else:
		_req_title.visible = true
		_req_title.text = "재개발 비용"
		var cost := int(info["cost"])
		_req_line("%s G   (보유 %s G)" % [_comma(cost), _comma(Game.coins)], Game.coins >= cost)
		_req_line("지형과 광물이 완전히 새로 만들어지고, 캔 자리와 쌓은 블록은 사라져요.", true, Color(0.8, 0.76, 0.68))
		_action.text = "재개발하기" if visited else "아직 개발 전"
		_action.disabled = not visited or Game.coins < cost


func _ore(parent: Control, item: String, amount: String) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	parent.add_child(box)
	var icon := _Icon.new()
	icon.item = item
	icon.custom_minimum_size = Vector2(30, 30)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.tooltip_text = item
	box.add_child(icon)
	var label := Label.new()
	label.text = amount
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", Color(0.75, 0.72, 0.65))
	box.add_child(label)


func _req_line(text: String, done: bool, color: Variant = null) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(1, 0)
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", color if color != null else (Color(0.6, 0.95, 0.6) if done else Color(1, 0.55, 0.5)))
	_req_list.add_child(label)


# 광산 지형 미리보기 (광물은 숨기고 형태만, 캔 자리 반영, 하늘은 조금만). 지형이 바뀌지 않았으면 이전 그림 재사용
func _preview_texture(index: int) -> ImageTexture:
	var state := Game.mine_state(index)
	var changes: Dictionary = state["changes"]
	var key := "%d/%d/%d/%d" % [state["seed"], changes.size(), state["mined"], int(state.get("gen", 1))]
	if _preview_cache.has(index) and _preview_cache[index]["key"] == key:
		return _preview_cache[index]["texture"]

	var grid := World.build_grid(Mines.get_info(index), state["seed"])
	var w: int = grid["width"]
	var h: int = grid["height"]
	var blocks: PackedInt32Array = grid["blocks"]
	if state["size"] == [w, h] and int(state.get("gen", 1)) == Mines.GEN_VERSION:      # 예전 지형의 기록은 적용하지 않음
		for cell_key in changes:
			var parts: PackedStringArray = cell_key.split(",")
			var x := int(parts[0])
			var y := int(parts[1])
			if x >= 0 and y >= 0 and x < w and y < h:
				var id := int(changes[cell_key])
				blocks[y * w + x] = id if id < 0 else id % Game.PLACED_OFFSET
	var top := maxi(0, World.SURFACE - 5)
	var img := Image.create_empty(w, h - top, false, Image.FORMAT_RGBA8)
	for y in range(top, h):
		for x in w:
			img.set_pixel(x, y - top, World.map_color(blocks[y * w + x], y, Mines.look(index)))
	var texture := ImageTexture.create_from_image(img)
	_preview_cache[index] = {"key": key, "texture": texture}
	return texture


func _on_action() -> void:
	if mode == Mode.SELECT:
		if Game.can_enter_mine(_selected):
			hide()          # 화면 전환 동안 입력은 Game.go_to 가 잠금
			Game.enter_mine(_selected)
	else:
		_redevelop(_selected)


func _redevelop(index: int) -> void:
	var cost: int = Mines.get_info(index)["cost"]
	var question := "%s 재개발할까요?\n%s G가 들고, 캔 자리와 쌓은 블록이 모두 사라집니다." % [
		Game.josa(Mines.title(index), "을", "를"), _comma(cost)]
	if await _ask(question):
		if Game.redevelop_mine(index):
			Sound.play("break")
			if Game.hud:
				Game.hud.show_toast(Game.josa(Mines.title(index), "이", "가") + " 새 지형으로 바뀌었다!")
	_refresh()


func _ask(question: String) -> bool:
	_confirm_label.text = question
	_content.hide()
	_confirm_box.show()
	var yes: bool = await _answered
	_confirm_box.hide()
	_content.show()
	return yes


## 1234567 -> "1,234,567"
static func _comma(value: int) -> String:
	var text := str(value)
	var result := ""
	while text.length() > 3:
		result = "," + text.substr(text.length() - 3) + result
		text = text.substr(0, text.length() - 3)
	return text + result


# 아이템 그림만 (개수 없이)
class _Icon extends Control:
	var item := ""

	func _draw() -> void:
		ItemIcon.draw(self, Rect2(Vector2.ZERO, size), item)


# 왼쪽 목록 한 줄: 등급 색 번호 배지 + 이름 + 상태 (진행률 / 새 광산 / 잠김)
class _Row extends Button:
	var index := 0
	var selected := false

	func _init() -> void:
		custom_minimum_size = Vector2(0, 46)
		focus_mode = Control.FOCUS_NONE

	func _draw() -> void:
		var info := Mines.get_info(index)
		var open := Game.can_enter_mine(index)
		var color: Color = Mines.STAGE_COLORS[info["stage"]]
		if selected:
			draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color(1, 0.85, 0.4, 0.12))
			draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color(1, 0.85, 0.4), false, 2.0)
		var font := get_theme_default_font()
		var c := Vector2(24, size.y / 2.0)
		draw_circle(c, 13, color.darkened(0.35) if open else Color(0.3, 0.28, 0.26))
		draw_circle(c, 11, color if open else Color(0.42, 0.4, 0.37))
		draw_string(font, c + Vector2(-12, 6), str(index + 1), HORIZONTAL_ALIGNMENT_CENTER, 24, 16, Color(0.12, 0.1, 0.08))
		draw_string(font, Vector2(46, size.y / 2.0 + 6), info["name"], HORIZONTAL_ALIGNMENT_LEFT, size.x - 120, 17,
			Color(0.95, 0.92, 0.85) if open else Color(0.55, 0.52, 0.48))
		var status := ""
		var status_color := Color(0.75, 0.72, 0.65)
		if not open:
			status = "잠김"
			status_color = Color(0.55, 0.5, 0.45)
		elif not Game.mine_visited(index):
			status = "새 광산"
			status_color = Color(0.6, 0.95, 0.6)
		else:
			status = "%d%%" % int(Game.mine_progress(index) * 100)
		draw_string(font, Vector2(size.x - 82, size.y / 2.0 + 5), status, HORIZONTAL_ALIGNMENT_RIGHT, 72, 14, status_color)
