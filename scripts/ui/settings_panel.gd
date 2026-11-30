# 설정 창: 전체 화면, 음량(전체 · 배경음악 · 효과음), 단축키 칸 크기, 조작법 안내, 던전 키 바꾸기
# (타이틀 화면과 일시정지 메뉴에서 같이 사용)
extends PanelContainer

signal closed

## 조작법: [키 목록, 설명]
const CONTROLS := [
	[["A", "D"], "좌우 이동"],
	[["Space"], "점프"],
	[["W", "S"], "던전: 위·아래 이동"],
	[["좌클릭"], "곡괭이질 · 블록 놓기"],
	[["우클릭"], "블록 쌓기 (점프하며)"],
	[["1~0", "휠"], "단축키 칸 선택"],
	[["Tab"], "인벤토리 · 장비"],
	[["C"], "제작"],
	[["M"], "미니맵 켜기 / 끄기"],
	[["E"], "대화 · 상호작용"],
	[["Esc"], "메뉴 열기 / 닫기"],
]

@onready var fullscreen_toggle: Button = %FullscreenToggle
@onready var window_option: OptionButton = %WindowOption
@onready var volume_slider: HSlider = %VolumeSlider
@onready var volume_value: Label = %VolumeValue
@onready var music_slider: HSlider = %MusicSlider
@onready var music_value: Label = %MusicValue
@onready var sfx_slider: HSlider = %SfxSlider
@onready var sfx_value: Label = %SfxValue
@onready var hotbar_slider: HSlider = %HotbarSlider
@onready var hotbar_value: Label = %HotbarValue
@onready var controls_list: VBoxContainer = %ControlsList
@onready var back_button: Button = %BackButton

var _bind_buttons := {}          # "동작/칸" -> 버튼
var _capture: Array = []         # 키를 기다리는 중: [동작, 칸]
var _bind_note: Label


func _ready() -> void:
	for row in CONTROLS:
		controls_list.add_child(_control_row(row[0], row[1]))
	_build_keybinds()

	fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)
	for size in Game.WINDOW_SIZES:
		window_option.add_item("%d × %d" % [size.x, size.y])
	window_option.add_item("최대화")
	window_option.item_selected.connect(_on_window_size_selected)
	%EmbedNote.visible = Engine.is_embedded_in_editor()     # 에디터 게임 탭 안에서는 창을 바꿀 수 없음
	volume_slider.value_changed.connect(_on_volume_changed)
	hotbar_slider.value_changed.connect(_on_hotbar_size_changed)
	music_slider.value_changed.connect(func(v): _set_volume("music_volume", v, music_value))
	sfx_slider.value_changed.connect(func(v):
		_set_volume("sfx_volume", v, sfx_value)
		Sound.play("hit_stone"))       # 효과음 크기를 바로 들어볼 수 있게
	back_button.pressed.connect(close)
	_sync()


func open() -> void:
	_sync()
	_capture = []
	if _bind_note != null:
		_bind_note.text = "Backspace: 지우기  ·  Esc: 취소"
		_update_bind_buttons()
	show()
	UiFx.pop_in(self)
	back_button.grab_focus()


func close() -> void:
	Game.save_settings()
	hide()
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if not _capture.is_empty():
		_capture_input(event)
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


# ---------- 던전 키 바꾸기 ----------

func _build_keybinds() -> void:
	var header := Label.new()
	header.text = "던전 조작  (눌러서 바꾸기)"
	header.add_theme_font_size_override("font_size", 18)
	header.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	controls_list.add_child(header)
	for pair in Game.REBINDABLE:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var label := Label.new()
		label.text = pair[1]
		label.custom_minimum_size = Vector2(84, 0)
		label.add_theme_font_size_override("font_size", 15)
		label.add_theme_color_override("font_color", Color(0.9, 0.87, 0.8))
		row.add_child(label)
		for slot in 2:
			var b := Button.new()
			b.custom_minimum_size = Vector2(118, 30)
			b.add_theme_font_size_override("font_size", 13)
			b.clip_text = true
			b.pressed.connect(_start_capture.bind(pair[0], slot))
			row.add_child(b)
			_bind_buttons["%s/%d" % [pair[0], slot]] = b
		controls_list.add_child(row)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 8)
	controls_list.add_child(bottom)
	var reset := Button.new()
	reset.text = "기본값으로"
	reset.custom_minimum_size = Vector2(100, 28)
	reset.add_theme_font_size_override("font_size", 13)
	reset.pressed.connect(func():
		Game.reset_keybinds()
		_bind_note.text = "기본 키로 되돌렸어요"
		_update_bind_buttons())
	bottom.add_child(reset)
	_bind_note = Label.new()
	_bind_note.add_theme_font_size_override("font_size", 12)
	_bind_note.add_theme_color_override("font_color", Color(0.75, 0.7, 0.62))
	_bind_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bind_note.custom_minimum_size = Vector2(210, 0)
	_bind_note.text = "Backspace: 지우기  ·  Esc: 취소"
	bottom.add_child(_bind_note)
	_update_bind_buttons()


func _update_bind_buttons() -> void:
	for pair in Game.REBINDABLE:
		for slot in 2:
			var b: Button = _bind_buttons["%s/%d" % [pair[0], slot]]
			var code: String = Game.settings["keybinds"][pair[0]][slot]
			b.text = Game.code_label(code) if code != "" else "-"
			b.modulate = Color.WHITE


func _start_capture(action: String, slot: int) -> void:
	_update_bind_buttons()
	_capture = [action, slot]
	var b: Button = _bind_buttons["%s/%d" % [action, slot]]
	b.text = "키를 누르세요"
	b.modulate = Color(1.3, 1.2, 0.8)
	_bind_note.text = "키보드 키나 마우스 버튼을 누르세요  (Backspace: 지우기 · Esc: 취소)"


func _capture_input(event: InputEvent) -> void:
	var code := ""
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).physical_keycode
		get_viewport().set_input_as_handled()
		if key == KEY_ESCAPE:
			_end_capture("바꾸지 않았어요")
			return
		if key == KEY_BACKSPACE or key == KEY_DELETE:
			Game.set_keybind(_capture[0], _capture[1], "")
			_end_capture("키를 지웠어요")
			return
		code = Game.code_from_event(event)
	elif event is InputEventMouseButton and event.pressed:
		var button := (event as InputEventMouseButton).button_index
		if button in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
			return            # 휠은 단축키 칸 바꾸기에 씀
		get_viewport().set_input_as_handled()
		code = Game.code_from_event(event)
	if code == "":
		return
	Game.set_keybind(_capture[0], _capture[1], code)
	var conflict := Game.keybind_conflict(code)
	var note := "%s: %s" % [_action_label(_capture[0]), Game.code_label(code)]
	if conflict != "":
		note += "\n주의: '%s' 키와 겹쳐요" % conflict
	_end_capture(note)


func _end_capture(note: String) -> void:
	_capture = []
	_bind_note.text = note
	_update_bind_buttons()


static func _action_label(action: String) -> String:
	for pair in Game.REBINDABLE:
		if pair[0] == action:
			return pair[1]
	return action


func _sync() -> void:
	fullscreen_toggle.set_pressed_no_signal(Game.settings["fullscreen"])
	window_option.select(clampi(int(Game.settings["window_size"]), 0, window_option.item_count - 1))
	window_option.disabled = Game.settings["fullscreen"]
	_update_toggle_text()
	volume_slider.set_value_no_signal(Game.settings["volume"])
	volume_value.text = str(int(Game.settings["volume"]))
	music_slider.set_value_no_signal(Game.settings["music_volume"])
	music_value.text = str(int(Game.settings["music_volume"]))
	sfx_slider.set_value_no_signal(Game.settings["sfx_volume"])
	sfx_value.text = str(int(Game.settings["sfx_volume"]))
	hotbar_slider.set_value_no_signal(Game.settings["hotbar_size"])
	hotbar_value.text = str(int(Game.settings["hotbar_size"]))


func _on_fullscreen_toggled(on: bool) -> void:
	Game.settings["fullscreen"] = on
	_update_toggle_text()
	Game.apply_settings()


func _on_window_size_selected(index: int) -> void:
	Game.settings["window_size"] = index
	Game.apply_settings()


func _update_toggle_text() -> void:
	window_option.disabled = fullscreen_toggle.button_pressed     # 전체 화면일 때는 창 크기 선택 불가
	var on := fullscreen_toggle.button_pressed
	fullscreen_toggle.text = "켜짐" if on else "꺼짐"
	fullscreen_toggle.add_theme_color_override("font_color", Color(0.6, 0.95, 0.55) if on else Color(0.75, 0.7, 0.62))
	fullscreen_toggle.add_theme_color_override("font_pressed_color", Color(0.6, 0.95, 0.55))
	fullscreen_toggle.add_theme_color_override("font_hover_pressed_color", Color(0.7, 1, 0.65))


# 조작법 한 줄: 키보드 키 모양 + 설명
func _control_row(keys: Array, description: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	var key_box := HBoxContainer.new()
	key_box.custom_minimum_size = Vector2(118, 0)
	key_box.add_theme_constant_override("separation", 4)
	for key in keys:
		key_box.add_child(_keycap(key))
	row.add_child(key_box)
	var label := Label.new()
	label.text = description
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color(0.9, 0.87, 0.8))
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	return row


func _keycap(text: String) -> Control:
	var cap := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.26, 0.2, 0.15)
	box.border_color = Color(0.12, 0.08, 0.05)
	box.set_border_width_all(1)
	box.border_width_bottom = 3
	box.set_corner_radius_all(4)
	box.content_margin_left = 7
	box.content_margin_right = 7
	box.content_margin_top = 1
	box.content_margin_bottom = 2
	cap.add_theme_stylebox_override("panel", box)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(1, 0.86, 0.5))
	cap.add_child(label)
	return cap


func _on_volume_changed(value: float) -> void:
	Game.settings["volume"] = int(value)
	volume_value.text = str(int(value))
	Game.apply_settings()


func _set_volume(key: String, value: float, label: Label) -> void:
	Game.settings[key] = int(value)
	label.text = str(int(value))
	Game.apply_settings()


func _on_hotbar_size_changed(value: float) -> void:
	Game.settings["hotbar_size"] = int(value)
	hotbar_value.text = str(int(value))
	Game.apply_settings()
