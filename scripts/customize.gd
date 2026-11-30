# 캐릭터 만들기: 이름, 머리 모양, 머리 색, 피부, 상의, 하의
extends Control

const PREVIEW_SCALE := 16.0

@onready var preview_area: Control = %PreviewArea
@onready var preview_look: CharacterLook = %PreviewLook
@onready var preview_name: Label = %PreviewName
@onready var name_edit: LineEdit = %NameEdit
@onready var hair_style_label: Label = %HairStyleLabel

var _look := CharacterLook.default_appearance()
var _swatches := {}   # 항목 이름 -> 색 버튼 목록


func _ready() -> void:
	Sound.play_music("title")
	%HairPrev.pressed.connect(_change_hair_style.bind(-1))
	%HairNext.pressed.connect(_change_hair_style.bind(1))
	%RandomButton.pressed.connect(_randomize)
	%BackButton.pressed.connect(func(): Game.go_to(Game.TITLE_SCENE))
	%StartButton.pressed.connect(_start)
	name_edit.text_changed.connect(func(_t): _refresh())
	name_edit.text_submitted.connect(func(_t): name_edit.release_focus())
	preview_area.resized.connect(_place_preview)

	_build_swatches(%HairColors, CharacterLook.HAIR_COLORS, "hair_color")
	_build_swatches(%SkinColors, CharacterLook.SKIN_COLORS, "skin")
	_build_swatches(%ShirtColors, CharacterLook.SHIRT_COLORS, "shirt")
	_build_swatches(%PantsColors, CharacterLook.PANTS_COLORS, "pants")

	preview_look.scale = Vector2(PREVIEW_SCALE, PREVIEW_SCALE)
	_place_preview()
	_refresh()
	name_edit.grab_focus()


func _place_preview() -> void:
	# 캐릭터 그림(높이 약 -14 ~ 7)이 미리보기 칸 가운데 오도록
	preview_look.position = Vector2(preview_area.size.x / 2.0, preview_area.size.y / 2.0 + 3.5 * PREVIEW_SCALE)


func _change_hair_style(step: int) -> void:
	_look["hair_style"] = posmod(_look["hair_style"] + step, CharacterLook.HAIR_STYLES.size())
	_refresh()


func _randomize() -> void:
	_look = CharacterLook.random_appearance()
	_refresh()


func _start() -> void:
	var player_name := name_edit.text.strip_edges()
	if player_name == "":
		player_name = "광부"
	Game.start_new_game(Game.pending_slot, player_name, _look)


func _refresh() -> void:
	preview_look.apply(_look)
	hair_style_label.text = CharacterLook.HAIR_STYLES[_look["hair_style"]]
	var shown_name := name_edit.text.strip_edges()
	preview_name.text = shown_name if shown_name != "" else "광부"

	# 선택된 색에 흰 테두리
	for key in _swatches:
		var buttons: Array = _swatches[key]
		for i in buttons.size():
			var selected: bool = i == _look[key]
			for state in ["normal", "hover", "pressed", "focus"]:
				var box := buttons[i].get_theme_stylebox(state) as StyleBoxFlat
				box.border_color = Color.WHITE if selected else Color(0, 0, 0, 0.6)
				if state == "hover" and not selected:
					box.border_color = Color(1, 0.85, 0.4)
				box.set_border_width_all(3 if selected else 2)


func _build_swatches(container: HBoxContainer, colors: Array[Color], key: String) -> void:
	var buttons: Array = []
	for i in colors.size():
		var button := Button.new()
		button.custom_minimum_size = Vector2(38, 38)
		button.tooltip_text = ""
		for state in ["normal", "hover", "pressed", "focus"]:
			var box := StyleBoxFlat.new()
			box.bg_color = colors[i]
			box.set_corner_radius_all(6)
			box.set_border_width_all(2)
			box.border_color = Color(0, 0, 0, 0.6)
			button.add_theme_stylebox_override(state, box)
		button.pressed.connect(func():
			_look[key] = i
			_refresh())
		container.add_child(button)
		buttons.append(button)
	_swatches[key] = buttons
