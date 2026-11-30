# Esc 일시정지 메뉴: 계속하기, 저장하기, 설정, 타이틀로
# 타이틀로: 바로 나가지 않고 "마지막 저장 후 진행이 사라진다"는 확인 창을 먼저 보여 줌
#   [저장하고 나가기] / [저장하지 않고 나가기] / [취소]
extends CanvasLayer

@onready var root: Control = %Root
@onready var menu: Control = %Menu
@onready var settings_panel: PanelContainer = %SettingsPanel
@onready var resume_button: Button = %ResumeButton
@onready var save_message: Label = %SaveMessage

var _confirm: PanelContainer
var _confirm_text: Label
var _save_exit: Button


func _ready() -> void:
	root.hide()
	resume_button.pressed.connect(resume)
	%SaveButton.pressed.connect(_save)
	%SettingsButton.pressed.connect(_open_settings)
	%TitleButton.pressed.connect(_to_title)
	settings_panel.closed.connect(_on_settings_closed)
	_build_confirm()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	if Game.hud and Game.hud.is_busy():   # 대화창·상점이 먼저 Esc를 처리
		return
	get_viewport().set_input_as_handled()
	if _confirm.visible:
		_cancel_exit()
	elif root.visible:
		resume()
	else:
		open()


func open() -> void:
	root.show()
	menu.show()
	_confirm.hide()
	settings_panel.hide()
	save_message.text = ""
	get_tree().paused = true
	resume_button.grab_focus()


func resume() -> void:
	root.hide()
	get_tree().paused = false


func _save() -> void:
	if Game.save_game():
		var now := int(Time.get_unix_time_from_system())
		save_message.add_theme_color_override("font_color", Color(0.6, 0.95, 0.6))
		save_message.text = "슬롯 %d에 저장했습니다  (%s)" % [Game.current_slot + 1, Game.format_datetime(now).substr(12)]
	else:
		save_message.add_theme_color_override("font_color", Color(1, 0.5, 0.45))
		save_message.text = "저장에 실패했습니다"


func _open_settings() -> void:
	menu.hide()
	settings_panel.open()


func _on_settings_closed() -> void:
	menu.show()
	resume_button.grab_focus()


func _to_title() -> void:
	menu.hide()
	_confirm_text.text = _save_warning()
	_save_exit.visible = Game.current_slot >= 0
	_confirm.show()
	UiFx.pop_in(_confirm)
	(_save_exit if _save_exit.visible else _confirm.get_meta("cancel") as Button).grab_focus()


## 마지막 저장이 언제였는지에 따라 경고 문구
static func _save_warning() -> String:
	if Game.last_saved_at <= 0:
		return "이번 게임은 아직 한 번도 저장하지 않았어요!\n저장하지 않고 나가면 지금까지의 진행이 모두 사라져요."
	var minutes := int((Time.get_unix_time_from_system() - Game.last_saved_at) / 60.0)
	var ago := "방금" if minutes < 1 else ("%d분 전" % minutes if minutes < 60 else "%d시간 %d분 전" % [minutes / 60, minutes % 60])
	return "마지막 저장: %s\n저장하지 않고 나가면 그 뒤의 진행은 사라져요." % ago


func _exit(save_first: bool) -> void:
	if save_first and not Game.save_game():
		_confirm_text.text = "저장에 실패했어요. 다시 시도하거나 저장하지 않고 나가세요."
		return
	Game.go_to(Game.TITLE_SCENE)


func _cancel_exit() -> void:
	_confirm.hide()
	menu.show()
	resume_button.grab_focus()


# 타이틀로 나가기 확인 창 (코드로 만듦)
func _build_confirm() -> void:
	_confirm = PanelContainer.new()
	_confirm.set_anchors_preset(Control.PRESET_CENTER)
	_confirm.custom_minimum_size = Vector2(460, 0)
	_confirm.offset_left = -230
	_confirm.offset_right = 230
	_confirm.offset_top = -150
	_confirm.offset_bottom = 150
	_confirm.hide()
	root.add_child(_confirm)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_confirm.add_child(box)
	var title := Label.new()
	title.text = "타이틀로 나갈까요?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	box.add_child(title)
	_confirm_text = Label.new()
	_confirm_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_text.add_theme_font_size_override("font_size", 17)
	_confirm_text.add_theme_color_override("font_color", Color(1, 0.72, 0.6))
	_confirm_text.add_theme_constant_override("line_spacing", 6)
	box.add_child(_confirm_text)
	_save_exit = _confirm_button(box, "저장하고 나가기", func(): _exit(true))
	_save_exit.add_theme_color_override("font_color", Color(0.65, 1, 0.65))
	var quit := _confirm_button(box, "저장하지 않고 나가기", func(): _exit(false))
	quit.add_theme_color_override("font_color", Color(1, 0.6, 0.5))
	var cancel := _confirm_button(box, "취소", _cancel_exit)
	_confirm.set_meta("cancel", cancel)


func _confirm_button(parent: Control, text: String, on_pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 48)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 19)
	b.pressed.connect(on_pressed)
	parent.add_child(b)
	return b
